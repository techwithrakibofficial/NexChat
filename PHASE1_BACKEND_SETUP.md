# NexChat Phase 1 backend setup

This branch provides an account-first Flutter client and the first RLS-protected Supabase social-messaging schema. The migration is **not applied automatically** to the hosted Supabase project. Do not treat cloud messaging as live until backend setup and two-account tests pass.

## 1. Apply the database migration

In the Supabase project configured in \`lib/core/auth/supabase_config.dart\`:

1. Open **SQL Editor**.
2. Open \`supabase/migrations/202611290001_phase1_social_messaging.sql\` from this repository.
3. Review it, then run it in the intended project.
4. Confirm the tables exist: \`profiles\`, \`friend_requests\`, \`user_blocks\`, \`conversations\`, \`conversation_members\`, and \`messages\`.
5. Confirm RLS is enabled on all six tables and the private \`chat-media\` bucket exists.

Never paste a Supabase \`service_role\` key into the Flutter app, GitHub source, screenshots, or chat.

## 2. Authentication settings

In **Authentication → URL Configuration**, add this mobile redirect URL:

\`\`\`
com.nexchat.app://auth/callback
\`\`\`

In **Authentication → Providers → Email**, keep email/password enabled. Email confirmation should remain enabled. The app sends first name, last name and a display name as auth metadata; the existing profile trigger stores the display name. Date of birth and gender are deliberately not collected because they are not required for account security or messaging.

The app provides a guided three-step sign-up (name, email, password), email confirmation, sign-in, confirmation resend, password reset, password visibility controls, validation, progress feedback and secure session persistence. Provider-side SMTP, redirect allow-list and deep-link behavior still require project/device verification. Supabase's built-in email delivery has provider rate and deliverability limits; configure a verified custom SMTP sender only if needed and available on a free plan.

## 3. Supabase client configuration and connectivity

The Flutter client uses only a public/publishable client key. Never add a service-role key to the app. The configured Project URL must exactly match the Supabase project's API URL. A \`Failed host lookup\` error occurs before Supabase can process signup: check the device's internet/DNS first, then verify the Project URL in **Project Settings → API**. The URL is public configuration, not a secret.

## 4. Security model in the migration

- Profile reads are limited to authenticated users; users can update only their own profile.
- Friend requests are visible to their sender/recipient; request creation checks self-targeting, pending-only initial state and blocks. A canonical pair index prevents reversed duplicates.
- Blocks are controlled by the blocking user.
- Conversation and message reads are scoped to conversation membership.
- Message inserts require the authenticated sender to be a member and reject sends after a mutual block. Direct message UPDATE is revoked until a constrained edit RPC exists.
- Direct conversations are created through the authenticated \`create_direct_conversation(uuid)\` RPC only after an accepted friend request and mutual block check.
- Friend request decisions use \`respond_to_friend_request(uuid, boolean)\`; authenticated clients have direct UPDATE revoked on the request table.
- Media is stored in a private bucket and object access is checked against the conversation UUID in the first path segment.

This is a first backend schema, not a completed security certification. Before production, add automated SQL/RLS tests for cross-user reads/writes, friendship state transitions, block behavior, membership changes, media MIME/size validation and abuse/rate limits. Review SQL against the deployed Supabase/Postgres version.

## 5. What is not implemented yet

Offline cache/outbox, delivery/read receipts, typing/presence, media picker/upload UI, push notifications, group chat, calls and end-to-end encryption remain pending. Do not advertise these as available.

## 6. Required acceptance tests

- Create two distinct test accounts and verify email confirmation on real Android devices.
- Verify sign-in, sign-out, password reset and app restart/session restoration.
- Confirm user A cannot read or modify user B's private conversation or messages using the anon client.
- Confirm a non-member cannot read a conversation or its media.
- Confirm a blocked pair cannot create a direct conversation.
- Confirm a direct conversation cannot be created before friendship acceptance; after acceptance, confirm both members can exchange real-time messages.
- Verify all migrations and tests against a disposable staging Supabase project before production.

## Current delivery status

- [x] Account-first entry and guided three-step email/password registration in source.
- [x] Secure session persistence, sign-in, email confirmation resend and password reset in source.
- [x] Static migration-safety checks and pgTAP schema/RLS smoke tests added.
- [ ] Hosted Supabase URL confirmed and migration applied.
- [ ] Two-account Android acceptance tests.
- [ ] Independent security review and production release approval.
