-- NexChat Phase 1: authenticated social messaging foundation.
-- Apply with Supabase CLI or SQL Editor. Never expose service_role keys in the app.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique,
  display_name text not null default '',
  avatar_path text,
  bio text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_username_format check (
    username is null or username ~ '^[a-z0-9_]{3,24}$'
  ),
  constraint profiles_bio_length check (char_length(bio) <= 160)
);

create table if not exists public.friend_requests (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles(id) on delete cascade,
  receiver_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','declined','cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint friend_request_not_self check (sender_id <> receiver_id),
  constraint friend_request_unique_pair unique (sender_id, receiver_id)
);

create table if not exists public.user_blocks (
  blocker_id uuid not null references public.profiles(id) on delete cascade,
  blocked_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint user_block_not_self check (blocker_id <> blocked_id)
);

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  kind text not null default 'direct' check (kind in ('direct','group')),
  direct_key text unique,
  created_by uuid not null references public.profiles(id) on delete restrict,
  title text,
  created_at timestamptz not null default now(),
  constraint direct_key_kind check ((kind = 'direct' and direct_key is not null) or kind = 'group')
);

create table if not exists public.conversation_members (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','admin','member')),
  joined_at timestamptz not null default now(),
  last_read_at timestamptz,
  primary key (conversation_id, user_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete restrict,
  body text not null,
  message_type text not null default 'text' check (message_type in ('text','image','video','file','voice')),
  media_path text,
  reply_to uuid references public.messages(id) on delete set null,
  created_at timestamptz not null default now(),
  edited_at timestamptz,
  deleted_at timestamptz,
  constraint message_body_length check (char_length(body) <= 4000),
  constraint message_payload check (
    (message_type = 'text' and media_path is null) or
    (message_type <> 'text' and media_path is not null)
  )
);

create index if not exists messages_conversation_created_idx
  on public.messages(conversation_id, created_at desc);
create index if not exists friend_requests_receiver_status_idx
  on public.friend_requests(receiver_id, status, created_at desc);
create index if not exists profiles_username_search_idx
  on public.profiles using btree(username);

create or replace function public.set_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at before update on public.profiles
for each row execute function public.set_updated_at();

drop trigger if exists friend_requests_set_updated_at on public.friend_requests;
create trigger friend_requests_set_updated_at before update on public.friend_requests
for each row execute function public.set_updated_at();

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  chosen_name text;
begin
  chosen_name := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''),
    split_part(coalesce(new.email, 'NexChat user'), '@', 1)
  );
  insert into public.profiles(id, display_name)
  values (new.id, left(chosen_name, 60))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.friend_requests enable row level security;
alter table public.user_blocks enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;

-- Authenticated users may discover public profile fields only.
drop policy if exists "profiles readable by authenticated users" on public.profiles;
create policy "profiles readable by authenticated users" on public.profiles
for select to authenticated using (true);
drop policy if exists "users update own profile" on public.profiles;
create policy "users update own profile" on public.profiles
for update to authenticated using (id = (select auth.uid()))
with check (id = (select auth.uid()));

drop policy if exists "friend request participants read" on public.friend_requests;
create policy "friend request participants read" on public.friend_requests
for select to authenticated using (
  sender_id = (select auth.uid()) or receiver_id = (select auth.uid())
);
create or replace function public.is_blocked_between(user_a uuid, user_b uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select case
    when auth.uid() is null or (user_a <> auth.uid() and user_b <> auth.uid()) then false
    else exists (
      select 1 from public.user_blocks b
      where (b.blocker_id = user_a and b.blocked_id = user_b)
         or (b.blocker_id = user_b and b.blocked_id = user_a)
    )
  end;
$$;
revoke all on function public.is_blocked_between(uuid, uuid) from public;
grant execute on function public.is_blocked_between(uuid, uuid) to authenticated;

drop policy if exists "users send own friend requests" on public.friend_requests;
create policy "users send own friend requests" on public.friend_requests
for insert to authenticated with check (
  sender_id = (select auth.uid()) and receiver_id <> (select auth.uid())
  and not public.is_blocked_between((select auth.uid()), receiver_id)
);
drop policy if exists "request recipient responds" on public.friend_requests;
create policy "request recipient responds" on public.friend_requests
for update to authenticated using (receiver_id = (select auth.uid()) or sender_id = (select auth.uid()))
with check (
  (receiver_id = (select auth.uid()) and status in ('accepted','declined'))
  or (sender_id = (select auth.uid()) and status = 'cancelled')
);

drop policy if exists "users manage own blocks" on public.user_blocks;
create policy "users manage own blocks" on public.user_blocks
for all to authenticated using (blocker_id = (select auth.uid()))
with check (blocker_id = (select auth.uid()) and blocked_id <> (select auth.uid()));

drop policy if exists "members read conversations" on public.conversations;
create policy "members read conversations" on public.conversations
for select to authenticated using (
  exists (select 1 from public.conversation_members m
          where m.conversation_id = id and m.user_id = (select auth.uid()))
);
create or replace function public.is_conversation_member(target_conversation_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.conversation_members m
    where m.conversation_id = target_conversation_id and m.user_id = auth.uid()
  );
$$;
revoke all on function public.is_conversation_member(uuid) from public;
grant execute on function public.is_conversation_member(uuid) to authenticated;

drop policy if exists "members read participants" on public.conversation_members;
create policy "members read participants" on public.conversation_members
for select to authenticated using (public.is_conversation_member(conversation_id));
drop policy if exists "members read messages" on public.messages;
create policy "members read messages" on public.messages
for select to authenticated using (public.is_conversation_member(conversation_id));
drop policy if exists "members send as self" on public.messages;
create policy "members send as self" on public.messages
for insert to authenticated with check (
  sender_id = (select auth.uid())
  and public.is_conversation_member(conversation_id)
);
drop policy if exists "sender edits own messages" on public.messages;
create policy "sender edits own messages" on public.messages
for update to authenticated using (
  sender_id = (select auth.uid()) and public.is_conversation_member(conversation_id)
)
with check (
  sender_id = (select auth.uid()) and public.is_conversation_member(conversation_id)
);

-- Friend-request decisions are made through a constrained RPC so a client
-- cannot rewrite participants or other immutable request fields.
create or replace function public.respond_to_friend_request(request_id uuid, accept_request boolean)
returns void language plpgsql security definer set search_path = '' as $
declare
  request_row public.friend_requests%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into request_row from public.friend_requests
    where id = request_id and receiver_id = auth.uid() and status = 'pending'
    for update;
  if not found then raise exception 'Request unavailable'; end if;
  if public.is_blocked_between(auth.uid(), request_row.sender_id) then
    raise exception 'Request unavailable';
  end if;
  update public.friend_requests
    set status = case when accept_request then 'accepted' else 'declined' end
    where id = request_id;
end;
$;
revoke all on function public.respond_to_friend_request(uuid, boolean) from public;
grant execute on function public.respond_to_friend_request(uuid, boolean) to authenticated;
revoke update on public.friend_requests from authenticated;

-- The RPC is the only client path for creating a direct conversation.
create or replace function public.create_direct_conversation(target_user_id uuid)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  caller uuid := auth.uid();
  first_id uuid;
  second_id uuid;
  conversation_id uuid;
  pair_key text;
begin
  if caller is null then raise exception 'Authentication required'; end if;
  if target_user_id is null or target_user_id = caller then
    raise exception 'Invalid recipient';
  end if;
  if public.is_blocked_between(caller, target_user_id) then
    raise exception 'Conversation is unavailable';
  end if;
  if not exists (
    select 1 from public.friend_requests f
    where ((f.sender_id = caller and f.receiver_id = target_user_id)
        or (f.sender_id = target_user_id and f.receiver_id = caller))
      and f.status = 'accepted'
  ) then raise exception 'Accept a friend request before starting a conversation'; end if;

  first_id := least(caller, target_user_id);
  second_id := greatest(caller, target_user_id);
  pair_key := first_id::text || ':' || second_id::text;

  insert into public.conversations(kind, direct_key, created_by)
  values ('direct', pair_key, caller)
  on conflict (direct_key) do update set direct_key = excluded.direct_key
  returning id into conversation_id;

  insert into public.conversation_members(conversation_id, user_id, role)
  values (conversation_id, first_id, case when first_id = caller then 'owner' else 'member' end),
         (conversation_id, second_id, case when second_id = caller then 'owner' else 'member' end)
  on conflict do nothing;

  return conversation_id;
end;
$$;

revoke all on function public.create_direct_conversation(uuid) from public;
grant execute on function public.create_direct_conversation(uuid) to authenticated;

-- Private bucket. Object paths must be <conversation UUID>/<random filename>.
insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values ('chat-media', 'chat-media', false, 52428800,
        array['image/jpeg','image/png','image/webp','video/mp4','audio/mp4','audio/mpeg','application/pdf'])
on conflict (id) do nothing;

drop policy if exists "conversation members read media" on storage.objects;
create policy "conversation members read media" on storage.objects
for select to authenticated using (
  bucket_id = 'chat-media'
  and exists (
    select 1 from public.conversation_members m
    where m.conversation_id::text = (storage.foldername(name))[1]
      and m.user_id = (select auth.uid())
  )
);
drop policy if exists "conversation members upload media" on storage.objects;
create policy "conversation members upload media" on storage.objects
for insert to authenticated with check (
  bucket_id = 'chat-media'
  and exists (
    select 1 from public.conversation_members m
    where m.conversation_id::text = (storage.foldername(name))[1]
      and m.user_id = (select auth.uid())
  )
);

-- Enable realtime for message updates without assuming the table is absent.
do $$
begin
  alter publication supabase_realtime add table public.messages;
exception when duplicate_object then null;
when undefined_object then null;
end;
$$;
