# NexChat Handoff

Updated: 2026-11-29

## Current branch and PR
- Branch: `phase-1-auth-first-foundation`
- Draft PR #3: https://github.com/techwithrakibofficial/NexChat/pull/3
- Base: `main`
- Keep the PR unmerged until CI, SQL/RLS tests and owner device verification pass.

## Implemented in Phase 1 branch
- App starts at Supabase account entry; signed-in users are routed to CloudHomeScreen.
- Account screen retains sign-up/sign-in, confirmation resend, password reset and logout.
- Added Supabase data service for profile, user search, friend requests, conversation creation and text messages.
- Added cloud inbox, people search/friend requests, profile edit and realtime text chat UI.
- Added migration for profiles, friend requests, blocks, conversations, membership, messages and private chat-media bucket.
- RLS scopes conversation and message access to members. Direct conversation RPC checks for an accepted friend request and mutual block status.
- Friend request response uses a constrained RPC; direct table updates are revoked for authenticated clients.
- Migration hardening limits new requests to pending state, prevents reversed duplicate friend pairs, blocks sends after a mutual block and revokes unrestricted message updates.
- Static migration validation and pgTAP schema/RLS smoke tests are included.
- README, ROADMAP and backend setup documentation updated.

## CI
- Run #51 failed on the initial account-routing compile/lint pass. Run #52 was a successful push build of the Phase 0 merge on `main`, not this Phase 1 branch. Phase 1 has a dedicated push trigger. Run #53 passed migration static checks, dependency install and formatting, but analyze failed on 10 `curly_braces_in_flow_control_structures` infos in cloud_home_screen.dart. Run #54 failed because `dart fix` was invoked before dependencies were installed and was passed multiple paths; run #55 then exposed 10 unchanged curly-brace infos because `flutter_lints` could not resolve at that point. The workflow now installs Flutter dependencies before its auto-fix/format preparation step. Run #56 is the next verification; analyze, tests and APK build remain unverified.
- Cloud chat integration commits after Run #40 require a fresh CI run. Do not infer those commits are built or tested from the earlier run.
- Release APK signature verification with Android apksigner and physical device install/update remain pending.

## Backend owner action
The migration `supabase/migrations/202611290001_phase1_social_messaging.sql` is committed but has NOT been applied to the hosted Supabase project. Use a disposable staging project first. Follow `PHASE1_BACKEND_SETUP.md`. Never put service_role keys in the client, GitHub files or chat.

## Not complete / do not claim
- Hosted database migration and execution of pgTAP tests against staging.
- Real two-account end-to-end verification.
- Offline cache/outbox, delivery/read receipts, typing/presence, media UI, push, groups, calls and E2EE.
- Independent security review or production readiness.

## Owner device verification
After a new signed APK is available, install/update without uninstalling and test:
1. Create two distinct accounts and verify both emails.
2. Sign in/out and restart to verify secure session behavior.
3. Search users; send, accept and decline friend requests.
4. Open a direct chat only after accepted friendship; send/receive in real time on two devices.
5. Verify non-members and blocked users cannot access conversations or media.
