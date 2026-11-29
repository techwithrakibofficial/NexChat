# NexChat Phase 1 backend setup

This branch removes the onboarding/demo entry route, connects the authenticated app to cloud inbox/people/profile/text-chat UI, and adds the first RLS-protected Supabase social-messaging schema. **The migration is not applied to the hosted Supabase project by this repository change.** Do not treat cloud messaging as live until the database setup and two-account tests below pass.

## 1. Apply the database migration

In the Supabase project configured in `lib/core/auth/supabase_config.dart`:

1. Open **SQL Editor**.
2. Open `supabase/migrations/202611290001_phase1_social_messaging.sql` from this repository.
3. Review it, then run it in the intended project.
4. Confirm the tables exist: `profiles`, `friend_requests`, `user_blocks`, `conversations`, `conversation_members`, and `messages`.
5. Confirm RLS is enabled on all six tables and the private `chat-media` bucket exists.

Never paste a Supabase `service_role` key into the Flutter app, GitHub source, screenshots, or chat.

## 2. Authentication settings

In **Authentication → URL Configuration**, add this mobile redirect URL:

```
com.nexchat.app://auth/callback
```

In **Authentication → Providers → Email**, keep email/password enabled. For production, enable email confirmation and configure a verified sender/domain with appropriate rate limits and abuse protection. The app's configured callback is `com.nexchat.app://auth/callback`.

The app currently supports email/password sign-up, sign-in, confirmation resend, password reset, and secure session persistence. Provider-side SMTP, redirect allow-list and deep-link behavior still require project/device verification.

## 3. Security model in the migration

- Profile reads are limited to authenticated users; users can update only their own profile.
- Friend requests are visible to their sender/recipient; request creation checks self-targeting, pending-only initial state and blocks. A canonical pair index prevents reversed duplicates.
- Blocks are controlled by the blocking user.
- Conversation and message reads are scoped to conversation membership.
- Message inserts require the authenticated sender to be a member and reject sends after a mutual block. Direct message UPDATE is revoked until a constrained edit RPC exists.
- Direct conversations are created through the authenticated `create_direct_conversation(uuid)` RPC only after an accepted friend request and mutual block check.
- Friend request decisions use `respond_to_friend_request(uuid, boolean)`; authenticated clients have direct UPDATE revoked on the request table.
- The block-check helper only evaluates pairs containing the authenticated caller, avoiding arbitrary block-status lookups.
- Media is stored in a private bucket and object access is checked against the conversation UUID in the first path segment.

This is a first backend schema, not a completed security certification. Before production, add automated SQL/RLS tests for cross-user reads/writes, friendship state transitions, block behavior, membership changes, media MIME/size validation and abuse/rate limits. Review SQL against the deployed Supabase/Postgres version.

## 4. What is not implemented yet

The cloud inbox, user search/friend request UI, profile edit UI and real-time text chat UI are now connected in Flutter source. They will work only after this migration is applied to the same Supabase project configured in the app. The legacy local chat implementation remains in source but is no longer reachable from the app's authenticated route. Offline cache/outbox, delivery/read receipts, typing/presence, media picker/upload UI, push notifications, group chat, calls and end-to-end encryption remain pending. Do not advertise these as available.

## 5. Required acceptance tests

- Create two distinct test accounts and verify email confirmation on real Android devices.
- Verify sign-in, sign-out, password reset and app restart/session restoration.
- Confirm user A cannot read or modify user B's private conversation or messages using the anon client.
- Confirm a non-member cannot read a conversation or its media.
- Confirm a blocked pair cannot create a direct conversation.
- Confirm a direct conversation cannot be created before friendship acceptance; after acceptance, confirm both members can exchange real-time messages.
- Confirm a user cannot use the block-check helper to inspect relationships between two unrelated third-party accounts.
- Verify all migrations and tests against a disposable staging Supabase project before production.

## Current delivery status

- [x] App entry now opens the account screen; no Explore Demo action is exposed.
- [x] Offline demo shortcut removed from the account screen.
- [x] Initial profile, friendship, block, conversation, membership, message and private-media schema added.
- [x] Static migration-safety checks and pgTAP schema/RLS smoke tests added.
- [ ] Hosted Supabase migration applied and verified.
- [x] Flutter cloud inbox, people/friend request, profile edit and real-time text chat integration added to source (backend execution pending).
- [ ] Two-account acceptance tests.
- [ ] Independent security review and production release approval.
