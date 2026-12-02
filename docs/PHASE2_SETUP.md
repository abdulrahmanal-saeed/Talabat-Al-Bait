# Phase 2 external service setup checklist

Everything here is done by the owner in his existing Supabase and Firebase
accounts; the assistant creates no accounts and no paid resources. Phase 2
implementation starts only after this checklist and the owner's go-ahead.

## Projects (dedicated to this app)

- [x] New Supabase project, used by Talabat Al Beit only (created by the
      owner 2026-12-02). Project URL and publishable key delivered via the
      vault. New projects issue the key as `sb_publishable_...`; the app and
      CI accept both that and the legacy anon JWT (verified live against
      /auth/v1/settings on 2026-12-02). The service-role key stays
      server-side forever: never in the app, never in Git, never in chat.
- [x] New Firebase project, used by Talabat Al Beit only (owner,
      2026-12-02; `google-services.json` delivered via the vault and stored
      as the `GOOGLE_SERVICES_JSON` GitHub secret).

## Supabase Auth

- [x] Enable the email/password provider (phone OTP later if wanted);
      verified live via /auth/v1/settings on 2026-12-02.
- [x] Decide email confirmation policy: owner disabled email
      confirmation for the testing phase (2026-12-02). Revisit before open
      beta.
- [x] Add the app's deep-link redirect for auth callbacks
      (`talabatalbeit://auth/callback`) to the allowed redirect URLs
      (owner, 2026-12-02).

## Firebase / FCM

- [x] Register the Android app with package id
      `com.abdulrahmanalsaeed.talabatalbeit` (exactly this id).
- [x] Download `google-services.json`; store it as the GitHub secret
      `GOOGLE_SERVICES_JSON` (base64). Never commit it.
- [ ] Add the release keystore SHA-1 (docs/SIGNING.md) to the Firebase app.
- [ ] Enable Firebase Cloud Messaging; note the sender ID.

## Secrets and environment

- [x] GitHub secrets for CI/release (all present 2026-12-02):
      `SUPABASE_URL` and `SUPABASE_ANON_KEY` (assistant, via the API),
      `GOOGLE_SERVICES_JSON` and the four signing secrets (owner).
      Injected at build time via `--dart-define` and generated files; no
      `.env` in Git. Still to add for the push worker:
      `NOTIFICATION_FUNCTION_URL` and `WORKER_SECRET` (a dedicated secret
      the owner generates; the service-role key never goes to GitHub).
      See supabase/README.md.
- [x] `.env` and `google-services.json` stay gitignored; gitleaks keeps
      scanning every PR.

## Data model and security

- [x] Migrations live in `supabase/migrations/` in this repo, applied in
      order; every schema change ships as a migration, never console edits.
      Production application is pending the owner's review gate
      (2026-12-02); until then the schema is validated on a local stack
      with the pgTAP suite (supabase/tests/).
- [x] Row Level Security enabled on every table from day one; policies
      scoped to household membership (no cross-household reads, no public
      tables). Covered by the pgTAP suite.
- [x] Local data is account-scoped: the Drift database file is namespaced
      per signed-in account (scoped swap on login/logout), and session
      tokens live in `flutter_secure_storage`.

## Household and invitations

- [x] Household creation on first sign-in (name, currency, timezone
      defaults from the existing settings).
- [x] Invitations: single-household, expiring invite codes; no public
      household listing or search. Codes are stored sha256-only, single
      use, rate limited.

## Android permissions

- [x] `INTERNET` and `POST_NOTIFICATIONS` added to the release manifest
      (done in the Phase 1 corrections round). Phase 2 wires the runtime
      notification permission prompt on Android 13+.
