# NexChat Handoff

Updated: 2026-11-29

## Done (verified from repository)
- Supabase email/password authentication and encrypted auth-session storage are present.
- Local SQLite demo chat and existing glass primitives are present.
- Phase 0 branch created from main commit `704896694a977d813d99c98e3d207b7d0380ca26`.
- CI workflow updated for strict formatting, analysis and tests; Android release builds now require stable signing secrets.

## In progress
- Phase 0 PR #1 is open: https://github.com/techwithrakibofficial/NexChat/pull/1
- Centralized design tokens and the Phase 0 roadmap/handoff documents are committed.
- CI now runs formatting, analysis and tests before checking signing secrets; the Android runner is generated and committed only if absent.
- CI/APK verification is pending the active GitHub Actions run and owner-provided signing secrets.
- Existing application structure is not yet fully feature-first; this will be refactored incrementally with tests.

## Next step
1. Add the four release-signing repository Actions secrets listed in README.md.
2. Open Actions for the Phase 0 PR and confirm the CI job commits `android/` on this branch.
3. Confirm format, analyze and tests pass; then add signing secrets and rerun for signed universal/ABI APKs.
4. Install the new APK over the previous build on a device before merging.

## Decisions
- No service-role key or other privileged Supabase secret belongs in the app or repository.
- Release signing is mandatory; CI must fail rather than silently fall back to a per-run debug certificate.
- Android runner uses Flutter 3.32.8 and application ID `com.nexchat.app`, minSdk 23.
- No backend schema, fake realtime behavior, or unverified product capability is added in Phase 0.
- Low-end hardware auto-detection is deferred until a reliable supported signal can be validated; Reduce Effects remains user-controlled.

## Known bugs / limitations
- Android folder is not yet tracked on the current main commit; CI bootstrap is intended to add it on the phase branch.
- No stable signing secrets have been verified in repository settings.
- Auth callback, release update installation, and visuals still require real-device checks.
- `lib/main.dart` remains the existing composition root and needs incremental feature-first extraction in a separately testable change.
- Existing demo data remains local-only and must not be mistaken for cloud messaging.

## Owner pending actions
- Generate and configure a persistent Android upload/release keystore, then add four GitHub Actions secrets.
- Test installation-over-update and auth deep links on a physical Android device.
- Merge PR only after all checks are green and device update test passes.
