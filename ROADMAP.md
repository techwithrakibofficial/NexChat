# NexChat Roadmap

## Phase 0 — Foundation

- [x] Establish centralized design tokens and project handoff/roadmap documentation.
- [x] Configure persistent release-signing repository Actions secrets (owner confirmed all four names are set; CI validation passed).
- [x] Add strict Dart formatting, Flutter analysis and unit/widget test gates.
- [x] Generate and track the Android runner/Gradle wrapper in CI when missing.
- [x] Obtain a green CI run: GitHub Actions run #33 (`46235873990`) passed formatting, analysis, tests, signing-secret validation and APK build.
- [x] Produce universal and ABI APKs and verify their SHA-256 checksums.
- [x] Verify APK JAR/v1 signatures using `jarsigner -verify`.
- [x] Merge Phase 0 PR #1 into `main` (merge commit `8268ae7431aeadd4327ea65bc69be97b8409f51c`).
- [ ] Install the signed APK on a physical Android device and complete smoke tests.
- [ ] Verify install-over-update without uninstalling, including app-data retention.
- [ ] Obtain a separate successful CI run against the merged `main` commit.
- Done-check: CI/build gates green, signed APKs and checksums verified, and physical-device install/update checklist passed.

## Phase 1 — Accounts and profiles

- [ ] Auth gate; profiles table and membership-safe RLS.
- [ ] Editable username, display name, bio and avatar.
- [ ] Private avatar storage and unique username constraint.
- Done-check: two real accounts with profile photos.

## Phase 2 — Friends and direct chat

- [ ] User search and friend request lifecycle, including block.
- [ ] Conversations, UUID messages, membership RLS and Realtime.
- [ ] SQLite cache, migrations and retryable outbox.
- [ ] Sent/delivered/read state and typing groundwork.
- Done-check: two devices chat live; queued offline messages send after reconnect.

## Phase 3 — Message power

- [ ] Unbounded edit, delete-for-everyone and delete-for-me.
- [ ] Reply by message ID, reactions, forwarding, search and pagination.
- [ ] Date separators and unread counts.
- Done-check: deleting an old message removes it on both devices.

## Phase 4 — Media

- [ ] Photos, files, voice notes and video with compression, progress and retry.
- [ ] Private storage, thumbnails and viewers.
- Done-check: every media type sends and plays on the other phone.

## Phase 5 — Push and presence

- [ ] FCM via Supabase Edge Function, notification channels, typing, online and last seen.
- Done-check: message notification arrives with app closed.

## Phase 6 — Sign-in and groups

- [ ] Google sign-in.
- [ ] Choose and approve an SMS provider before phone auth.
- [ ] Group conversations and admin roles.
- Done-check: Google account and three-person group chat.

## Phase 7 — Calls

- [ ] WebRTC voice/video, Supabase signaling, STUN/TURN and call log.
- Done-check: call connects across mobile data and Wi-Fi.

## Phase 8 — Hardening

- [ ] Complete Bangla, low-end performance, app lock and RLS review.
- [ ] Crash handling and release checklist.
- Done-check: real-device checklist passes.

## Guardrails

- Server is source of truth; SQLite is cache/outbox.
- UUID identifiers, RLS on every backend table, private storage and signed URLs.
- No fake release data or unsupported security claims.
- Ask for owner approval before any paid service or quota-expanding action.
