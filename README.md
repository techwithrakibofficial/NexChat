# NexChat — Android social messaging foundation

NexChat is a Flutter Android messaging app with a dark liquid-glass interface and Supabase authentication. The Phase 1 branch replaces the offline-demo entry path with an account-first experience and adds the first cloud messaging UI/backend integration.

## Current Phase 1 scope

- Supabase email/password sign-up and sign-in, email confirmation resend, password reset and secure session persistence.
- Authenticated app routing: signed-out users see account entry; signed-in users see cloud inbox, people search/friend requests and profile.
- Supabase profile editing with display name, unique username and short bio.
- Friend request send/accept/decline flows.
- Direct conversation creation is server-side and requires an accepted friend request.
- Realtime text message stream and authenticated message send.
- Supabase SQL migration defines profiles, friend requests, blocks, direct conversations, memberships, messages, private chat media bucket and RLS policies.
- Android release CI builds signed universal and ABI APKs when all checks pass.

## Backend setup is required

The migration is source-controlled at [supabase/migrations/202611290001_phase1_social_messaging.sql](supabase/migrations/202611290001_phase1_social_messaging.sql). It is **not automatically applied** to the hosted Supabase project by a GitHub commit. Follow [PHASE1_BACKEND_SETUP.md](PHASE1_BACKEND_SETUP.md) and run it first in a disposable staging project. Configure the mobile redirect URL `com.nexchat.app://auth/callback`, email confirmation and production SMTP.

Never put a Supabase `service_role` key in the app. The publishable key is public client configuration and must be paired with RLS. Keep the storage bucket private.

## Not yet production complete

- Hosted migration execution, SQL/RLS negative tests and two-account Android verification.
- Offline cache/outbox, retry, message edit/delete/reactions, read/delivery receipts, pagination and typing indicators.
- Media picker/upload/viewer, push notifications, online presence, group chat and voice/video calls.
- End-to-end encryption and independent security review.
- Provider-side SMTP, rate limits, abuse controls and production operational monitoring.

Do not claim E2EE, delivered/read status, push delivery, calls or production security certification. Existing legacy local demo source remains in the repository for incremental migration but is no longer the signed-in app route.

## Build and CI

Flutter 3.32.8, Java 17. CI enforces Dart format, `flutter analyze --fatal-infos --fatal-warnings`, `flutter test`, persistent release signing secrets and universal/ABI APK builds. Required repository secrets: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`. Never print or commit secret values.

Local checks:

```sh
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos --fatal-warnings
flutter test
```

See [HANDOFF.md](HANDOFF.md) for current verified status and [ROADMAP.md](ROADMAP.md) for remaining acceptance gates.
