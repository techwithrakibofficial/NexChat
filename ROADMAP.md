# NexChat Roadmap

## Phase 0 — Foundation (current)
- [ ] Verify the updated workflow generates and tracks the complete Flutter Android runner, including Gradle wrapper scripts/JAR.
- [x] Configure stable release-signing repository Actions secrets (owner confirmed all four names are set; CI validation pending).
- [x] Enforce formatting, static analysis and tests as blocking CI workflow steps (passing status not yet verified).
- [x] Establish centralized design tokens for color, spacing, radii, motion and typography.
- [x] Maintain HANDOFF.md and this roadmap.
- [ ] Resolve the observed Actions gate/formatting failures and obtain a green CI run.
- [ ] Produce signed universal and ABI APKs and verify checksums.
- [ ] Install the signed APK over the previous build without uninstalling; verify app data remains.
- Done-check: CI green; signed APK installs over the previous build without uninstall.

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
