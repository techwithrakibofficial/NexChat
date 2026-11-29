# NexChat Roadmap

## Phase 0 — Foundation
- [x] Flutter Android runner and Gradle wrapper tracked.
- [x] Persistent release-signing secrets configured by owner; CI key validation passed.
- [x] Strict Dart format, analyze and unit/widget test CI gates.
- [x] Design tokens and project handoff documentation.
- [x] Phase 0 CI/build verification and PR #1 merge into `main` (merge commit `8268ae7431aeadd4327ea65bc69be97b8409f51c`).
- [x] Universal and ABI APK build plus SHA-256 checksum and JAR/v1 signature checks.
- [ ] Physical-device install/update and app-data retention test.
- [ ] Full Android apksigner v2/v3 verification for the current Phase 1 artifact.

## Phase 1 — Account-first cloud foundation
- [x] Replace onboarding/demo start route with Supabase account entry.
- [x] Secure auth session storage, sign-up/sign-in, confirmation resend, reset and logout.
- [x] Profiles table, unique username constraint, editable display name/username/bio.
- [x] User search and friend request send/accept/decline UI.
- [x] Block-aware friendship checks and accepted-friend-only direct conversation RPC.
- [x] Conversation membership RLS, message RLS and private media bucket policies.
- [x] Cloud inbox, realtime text message stream and send UI.
- [x] Static SQL migration validation and pgTAP schema/RLS smoke tests.
- [ ] Apply migration to staging Supabase and run SQL/RLS negative tests.
- [ ] Two-account device test for signup, confirmation, friends, direct messages and logout.
- [ ] Execute pgTAP and negative cross-user tests against staging; add abuse/rate controls.

## Phase 2 — Reliable messaging
- [ ] SQLite cache, retryable offline outbox and reconnect sync.
- [ ] Sent/delivered/read receipts, typing and presence.
- [ ] Message edit/delete, reply, reactions, forwarding, search and pagination.
- [ ] Group conversations and role management.

## Phase 3 — Media and notifications
- [ ] Photo/video/file/voice upload, compression, progress, retry and secure viewers.
- [ ] FCM through a trusted server/Edge Function and notification channels.
- [ ] Private avatar/media storage validation and signed URL lifecycle.

## Phase 4 — Calls
- [ ] WebRTC voice/video, authenticated signaling, STUN/TURN and call history.
- [ ] Verify calls across mobile data and Wi-Fi.

## Phase 5 — Security and production hardening
- [ ] End-to-end encryption protocol design, key verification, multi-device lifecycle and independent review.
- [ ] App lock, MFA/provider selection, crash reporting and abuse monitoring.
- [ ] Full Bangla localization, accessibility, low-end performance and tablet layout.
- [ ] Complete release and privacy review.

## Guardrails
- Supabase is the server source of truth; SQLite becomes cache/outbox only.
- UUID identifiers, RLS on every user-data table, private storage and server-authorized operations.
- No service-role key in client apps.
- No fake release data or unsupported security claims.
- Paid providers/quotas require owner approval.
