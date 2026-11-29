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
- Latest PR head at this handoff: `2e2668024361df9b52dcac7b6f8f9940fd1b230c`.
- The associated Actions run #25 (run ID `46233709794`) completed with conclusion `action_required`; no jobs were returned for that run. This is not a green CI result. The run needs investigation/approval in GitHub Actions before build verification can continue.
- Android project files exist on the phase branch, but `android/gradlew`, `android/gradlew.bat` and `android/gradle/wrapper/gradle-wrapper.jar` are not tracked. The Android .gitignore currently excludes them. Verify/fix wrapper availability before claiming the runner is fully reproducible.
- Release APK compilation, artifact upload, checksum verification and install-over-update have not been verified.
- The app structure is not yet fully feature-first; refactor incrementally with tests.

## Next steps
1. Resolve the Actions `action_required` gate and inspect the resulting job logs.
2. Ensure the Android Gradle wrapper scripts/JAR are available to CI and committed reproducibly.
3. Run strict formatting, analysis and tests; fix genuine failures without weakening checks.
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
