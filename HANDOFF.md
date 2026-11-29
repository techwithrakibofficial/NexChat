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
- Run #56 (ID `46243477427`, commit `8f996adb2556ea6564c5a6665338dcbc4d47df15`) completed successfully: migration static validation, Dart formatting, `flutter analyze --fatal-infos --fatal-warnings`, unit/widget tests, signing-secret/keytool validation, universal release APK and three ABI APK builds, and artifact upload all passed. Artifact: `NexChat-APKs` (14-day retention).
- The workflow's preparation step created a follow-up formatting/wrapper commit `fa42fb2fb900d28e4e26db5952957bf7b6230c93` while Run #56 was executing. GitHub Actions did not start another run for that bot-authored push, so the latest branch HEAD still needs its own CI verification.
- Run #56 logged non-fatal Android NDK mismatch warnings: plugins require NDK `27.0.12077973`, while the project was using Flutter's default NDK `26.3.11579264`. `tool/configure_android.py` now pins the required NDK version before build.
- The workflow also logged non-fatal `Already watching path` messages; APK builds still completed. Investigate only if they recur as build failures.
- Release APK signature verification with Android `apksigner` and physical device install/update remain pending.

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
