# Phase 2 external service setup checklist

Everything here is done by the owner in his existing Supabase and Firebase
accounts; the assistant creates no accounts and no paid resources. Phase 2
implementation starts only after this checklist and the owner's go-ahead.

## Projects (dedicated to this app)

- [ ] New Supabase project, used by Talabat Al Beit only. Region: the closest
      available to the UAE. Save the project URL and the anon public key. The
      service-role key stays server-side forever: never in the app, never in
      Git, never in chat.
- [ ] New Firebase project, used by Talabat Al Beit only.

## Supabase Auth

- [ ] Enable the email/password provider (phone OTP later if wanted).
- [ ] Decide email confirmation policy and password rules.
- [ ] Add the app's deep-link redirect for auth callbacks
      (`talabatalbeit://auth/callback`) to the allowed redirect URLs.

## Firebase / FCM

- [ ] Register the Android app with package id
      `com.abdulrahmanalsaeed.talabatalbeit` (exactly this id).
- [ ] Download `google-services.json`; store it as the GitHub secret
      `GOOGLE_SERVICES_JSON` (base64). Never commit it.
- [ ] Add the release keystore SHA-1 (docs/SIGNING.md) to the Firebase app.
- [ ] Enable Firebase Cloud Messaging; note the sender ID.

## Secrets and environment

- [ ] GitHub secrets for CI/release: `SUPABASE_URL`, `SUPABASE_ANON_KEY`,
      `GOOGLE_SERVICES_JSON`. Injected at build time via `--dart-define`
      and generated files; no `.env` in Git.
- [ ] `.env` and `google-services.json` stay gitignored; gitleaks keeps
      scanning every PR.

## Data model and security

- [ ] Migrations live in `supabase/migrations/` in this repo, applied in
      order; every schema change ships as a migration, never console edits.
- [ ] Row Level Security enabled on every table from day one; policies scoped
      to household membership (no cross-household reads, no public tables).
- [ ] Local data is account-scoped: the Drift database file is namespaced per
      signed-in account, and session tokens live in `flutter_secure_storage`
      (already a dependency).

## Household and invitations

- [ ] Household creation on first sign-in (name, currency, timezone defaults
      from the existing settings).
- [ ] Invitations: single-household, expiring invite codes or deep links;
      no public household listing or search.

## Android permissions

- [x] `INTERNET` and `POST_NOTIFICATIONS` added to the release manifest
      (done in the Phase 1 corrections round). Phase 2 wires the runtime
      notification permission prompt on Android 13+.
