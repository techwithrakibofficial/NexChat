# NexChat Handoff

Updated: 2026-11-29

## Done (verified from repository or owner-provided confirmation)
- Supabase email/password authentication and encrypted auth-session storage are present.
- Local SQLite demo chat and existing glass primitives are present; chats are local-only, not cloud messaging.
- Phase 0 branch exists from main commit `704896694a977d813d99c98e3d207b7d0380ca26`.
- PR #1 is open: https://github.com/techwithrakibofficial/NexChat/pull/1
- Centralized design tokens, README updates, HANDOFF.md and ROADMAP.md are committed.
- CI workflow defines strict Dart format, Flutter analyze and test gates, and signed universal/ABI APK artifact steps.
- Owner reports all four repository Actions secrets were successfully configured: KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS and KEY_PASSWORD. Secret values must never be copied into repository files, logs or chat.

## In progress / verified blockers
- Latest PR head at this handoff: `7a5545689849e13905c760181dc54dd02a623c5f`.
- Actions run #25 (run ID `46233709794`) completed with `action_required`. Run #28 (run ID `46235618290`) then failed at strict Dart formatting: nine existing Dart files needed formatting. Flutter setup and dependency installation succeeded; analysis, tests, signing and APK build were skipped. The workflow has now been updated to format sources and ensure the Android Gradle wrapper scripts/JAR are tracked before strict checks. This fix is committed as `7a5545689849e13905c760181dc54dd02a623c5f`, but its execution and outcome are not yet verified.
- Android project files exist on the phase branch. Gradle wrapper scripts/JAR were absent and ignored. The latest workflow change now generates these from Flutter 3.32.8 when missing, removes the ignore rules and force-adds the wrapper files; this bootstrap is pending execution.
- Release APK compilation, artifact upload, checksum verification and install-over-update have not been verified.
- The app structure is not yet fully feature-first; refactor incrementally with tests.

## Next steps
1. Run the updated workflow and verify it formats Dart sources and commits the complete Android Gradle wrapper.
2. Run strict formatting, analysis and tests; fix genuine failures without weakening checks.
4. Verify the keystore secrets by observing the CI keystore validation step (never print secret values).
5. Build and download the signed universal and ABI APK artifacts; verify SHA-256 checksums.
6. Have the owner install the APK over the prior app build and test auth deep links and core flows on a physical Android device.
7. Merge PR #1 only after green required checks and successful install-over-update verification.

## Decisions
- No service-role key or other privileged Supabase secret belongs in the app or repository.
- Release signing is mandatory; CI must fail rather than silently fall back to a transient debug certificate.
- Android application ID is `com.nexchat.app`, minSdk 23; Flutter is pinned to 3.32.8 and Java 17.
- No backend schema, fake realtime behavior, or unverified product capability is added in Phase 0.
- Low-end hardware auto-detection is deferred until a reliable supported signal can be validated; Reduce Effects remains user-controlled.

## Known limitations
- Auth callback and release update installation still require real-device checks.
- `lib/main.dart` remains the existing composition root and needs incremental feature-first extraction in a separately testable change.
- Existing demo data remains local-only and must not be mistaken for cloud messaging.
- Secrets are configured per owner confirmation, but their successful use by CI is not yet verified.

## Owner actions still required
- Approve/authorize the blocked GitHub Actions run if GitHub presents an approval control.
- Perform physical-device install-over-update and auth deep-link tests; report results.
- Do not share keystore files, passwords, or GitHub access tokens in chat.


## Phase 1 — auth-first and backend foundation (2026-11-29)

Branch: `phase-1-auth-first-foundation`

- Removed the onboarding/demo entry route from the app's initial navigation; the app now opens the Supabase account screen.
- Removed the offline-demo shortcut from the account screen and removed the misleading offline-demo startup fallback.
- Added `supabase/migrations/202611290001_phase1_social_messaging.sql` with profiles, friend requests, blocks, direct conversations, membership, messages, private media storage, membership-aware RLS and a direct-conversation RPC.
- Added `PHASE1_BACKEND_SETUP.md` with manual Supabase setup and acceptance gates.

Important: the hosted Supabase database has NOT been migrated by this GitHub change. Flutter chat still uses the old local store in unreachable legacy screens; real cloud chat UI, profile/friend flows, media UI, notifications, calls and E2EE are NOT complete. Do not claim production-ready messaging or security certification. CI and SQL/RLS verification are pending.
