# NexChat Handoff

Updated: 2026-11-29

## Current branch and PR
- Branch: `phase-1-auth-first-foundation`
- Draft PR #3: https://github.com/techwithrakibofficial/NexChat/pull/3
- Base: `main`
- Keep the PR unmerged until hosted Supabase migration/RLS checks and owner device acceptance pass.

## Phase 0 — completed CI/build verification
- PR #1 was merged into `main`; merge commit: `8268ae7431aeadd4327ea65bc69be97b8409f51c`.
- Phase 0 Actions run #33 (`46235873990`) passed formatting, analysis, tests, signing-secret validation, universal/ABI APK build and artifact upload.
- Phase 0 artifact SHA-256 checksums and JAR/v1 signatures were verified with `jarsigner`; this was not a full Android `apksigner` v2/v3 verification.
- Physical-device install/update and app-data retention checks remain owner actions.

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

## CI verification
- Run #56 (ID `46243477427`, commit `8f996adb2556ea6564c5a6665338dcbc4d47df15`) passed migration static validation, Dart formatting, `flutter analyze --fatal-infos --fatal-warnings`, unit/widget tests, signing-secret/keytool validation, universal release APK and three ABI APK builds, and artifact upload.
- Run #57 (ID `46244611908`, commit `e9236dd1f58cb2a39953ab86bdd41988a9ba11d5`) also passed all of those steps.
- Run #57 artifact: `NexChat-APKs`, artifact ID `15303408507`, expires 2026-12-13.
- Run #57 confirmed NDK `27.0.12077973` is installed and used by the Android build.
- The workflow's preparation step made a formatting/wrapper commit after each successful run. The current branch HEAD was updated by this automation; its own exact HEAD must still be checked for a fresh CI run because bot-authored pushes do not trigger another run.
- Non-fatal Flutter watcher messages (`Already watching path`) and GitHub action Node 20 deprecation warnings appeared; APK builds still succeeded.

## Backend owner action
The migration `supabase/migrations/202611290001_phase1_social_messaging.sql` is committed but has NOT been applied to the hosted Supabase project. Use a disposable staging project first. Follow `PHASE1_BACKEND_SETUP.md`. Never put service_role keys in the client, GitHub files or chat.

## Not complete / do not claim
- Hosted database migration and execution of pgTAP tests against staging.
- Real two-account end-to-end verification.
- Offline cache/outbox, delivery/read receipts, typing/presence, media UI, push, groups, calls and E2EE.
- Independent security review or production readiness.
- Android apksigner v2/v3 verification of the current Phase 1 artifact and physical-device install/update.

## Owner device verification
After a new signed APK is available, install/update without uninstalling and test:
1. Create two distinct accounts and verify both emails.
2. Sign in/out and restart to verify secure session behavior.
3. Search users; send, accept and decline friend requests.
4. Open a direct chat only after accepted friendship; send/receive in real time on two devices.
5. Verify non-members and blocked users cannot access conversations or media.
