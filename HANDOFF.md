# NexChat Handoff

Updated: 2026-11-29

## Phase 0 — completed CI/build verification

- PR #1 was merged into `main` on 2026-11-29. Merge commit: `8268ae7431aeadd4327ea65bc69be97b8409f51c`.
- The repository default branch is `main`; its current head was verified as the merge commit above.
- GitHub Actions run #33 (`46235873990`) completed successfully for commit `b83cec8a3dbe6b9bc7045326660b0f4a644b6955`.
- Successful job steps: Android runner/Gradle wrapper preparation, Flutter dependency installation, Dart format verification, `flutter analyze`, unit/widget tests, required release-signing secret validation, universal and ABI APK builds, and artifact upload.
- The run produced artifact `NexChat-APKs` (artifact ID `15300695503`, about 49.4 MB; expires 2026-12-13 07:09 UTC).
- Downloaded artifact contents: universal `NexChat-v0.1.0-33.apk`, ABI APKs for arm64-v8a, armeabi-v7a and x86_64, and `SHA256SUMS.txt`.
- All four APK SHA-256 entries matched the supplied checksum file. `jarsigner -verify` reported each APK as verified. This confirms the JAR/v1 signature check; do not represent it as a full `apksigner` v2/v3 verification.
- The workflow's release-signing secret validation step passed. Secret values are never to be copied into source, documentation, logs or chat.

## Remaining acceptance work

1. Install the universal APK on the owner's Android phone. Do not uninstall an existing build if the goal is an update test.
2. If a prior compatible NexChat build is installed, install this APK over it and verify app data is retained. If no prior build exists, perform a clean install and record that update verification remains pending.
3. Smoke-test launch, sign-in/auth callback, navigation and existing local demo chat. Report crashes or errors with sanitized logs only.
4. Verify the merged `main` build independently in CI when a push-triggered or manually dispatched workflow is available. Run #33 was a pull-request event on the pre-merge head; no Actions run was found for the merge commit itself.
5. Continue Phase 1 only after recording the device test outcome.

## Project status and guardrails

- Supabase email/password authentication and encrypted auth-session storage are present.
- Local SQLite demo chat is local-only; it is not cloud messaging or realtime multi-device chat.
- The app is not yet fully feature-first; refactor incrementally with tests.
- No service-role key or other privileged Supabase secret belongs in the app or repository.
- Release signing is mandatory; CI must fail rather than silently fall back to a transient debug certificate.
- Android application ID is `com.nexchat.app`, minSdk 23; Flutter is pinned to 3.32.8 and Java 17.
- No backend schema, fake realtime behavior, or unverified product capability is added in Phase 0.
- Low-end hardware auto-detection is deferred until a reliable supported signal can be validated; Reduce Effects remains user-controlled.

## Owner actions

- Install the universal APK and perform the device checks above.
- Do not share keystore files, passwords, or GitHub access tokens in chat.
