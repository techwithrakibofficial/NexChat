-- NexChat Phase 2 foundation: recipient receipts and short-lived typing state.
-- Additive migration. Client writes are restricted to authenticated RPCs.
-- Apply to a staging project first; do not run against an unverified production project.

create table if not exists public.message_receipts (
  message_id uuid not null references public.messages(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  status text not null check (status in ('delivered', 'read')),
  updated_at timestamptz not null default now(),
  primary key (message_id, user_id)
);

create index if not exists message_receipts_user_updated_idx
  on public.message_receipts(user_id, updated_at desc);

alter table public.message_receipts enable row level security;

drop policy if exists "conversation members read message receipts"
  on public.message_receipts;
create policy "conversation members read message receipts"
  on public.message_receipts
  for select to authenticated
  using (
    exists (
      select 1
      from public.messages msg
      where msg.id = message_id
        and public.is_conversation_member(msg.conversation_id)
    )
  );

revoke all on public.message_receipts from anon, authenticated;
grant select on public.message_receipts to authenticated;

-- A recipient can acknowledge only messages authored by another member.
-- Receipt state is monotonic: read cannot be downgraded to delivered.
create or replace function public.set_message_receipt(
  target_message_id uuid,
  receipt_status text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  message_row public.messages%rowtype;
begin
  if caller is null then
    raise exception 'Authentication required';
  end if;
  if receipt_status not in ('delivered', 'read') then
    raise exception 'Invalid receipt status';
  end if;

  select * into message_row
  from public.messages
  where id = target_message_id;

  if not found
     or message_row.sender_id = caller
     or not public.is_conversation_member(message_row.conversation_id) then
    raise exception 'Message unavailable';
  end if;

  insert into public.message_receipts(message_id, user_id, status)
  values (target_message_id, caller, receipt_status)
  on conflict (message_id, user_id) do update
    set status = case
      when public.message_receipts.status = 'read' then 'read'
      when excluded.status = 'read' then 'read'
      else 'delivered'
    end,
    updated_at = now();
end;
$$;

revoke all on function public.set_message_receipt(uuid, text) from public;
grant execute on function public.set_message_receipt(uuid, text) to authenticated;

-- Typing state is ephemeral and expires automatically at read time.
create table if not exists public.conversation_typing (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  expires_at timestamptz not null,
  primary key (conversation_id, user_id)
);

create index if not exists conversation_typing_expiry_idx
  on public.conversation_typing(expires_at);

alter table public.conversation_typing enable row level security;

drop policy if exists "members read active typing state"
  on public.conversation_typing;
create policy "members read active typing state"
  on public.conversation_typing
  for select to authenticated
  using (
    expires_at > now()
    and public.is_conversation_member(conversation_id)
  );

revoke all on public.conversation_typing from anon, authenticated;
grant select on public.conversation_typing to authenticated;

-- Clients cannot choose arbitrary expiry times. A typing lease lasts at most
-- eight seconds and must be renewed while the user continues typing.
create or replace function public.set_conversation_typing(
  target_conversation_id uuid,
  is_typing boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
begin
  if caller is null then
    raise exception 'Authentication required';
  end if;
  if not public.is_conversation_member(target_conversation_id) then
    raise exception 'Conversation unavailable';
  end if;

  if is_typing then
    insert into public.conversation_typing(conversation_id, user_id, expires_at)
    values (target_conversation_id, caller, now() + interval '8 seconds')
    on conflict (conversation_id, user_id) do update
      set expires_at = excluded.expires_at;
  else
    delete from public.conversation_typing
    where conversation_id = target_conversation_id
      and user_id = caller;
  end if;

  -- Opportunistic cleanup keeps the ephemeral table bounded without a
  -- privileged scheduled job. Expired rows are never visible to clients.
  delete from public.conversation_typing
  where expires_at <= now();
end;
$$;

revoke all on function public.set_conversation_typing(uuid, boolean) from public;
grant execute on function public.set_conversation_typing(uuid, boolean) to authenticated;

-- Enable Realtime for the two new tables when the publication exists.
do $$
begin
  alter publication supabase_realtime add table public.message_receipts;
exception when duplicate_object then null;
when undefined_object then null;
end;
$$;

do $$
begin
  alter publication supabase_realtime add table public.conversation_typing;
exception when duplicate_object then null;
when undefined_object then null;
end;
$$;
