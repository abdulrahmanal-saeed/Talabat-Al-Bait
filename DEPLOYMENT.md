# Deployment

- The existing Supabase project serves accounts, households, shopping and
  notifications. The owner reported applying the Phase 3 migration and
  deploying the updated worker. Read-only dashboard verification confirmed the
  seven expected tables, RLS on each table and four shopping RPCs. Handle any
  schema correction with a forward-only migration after approval.
- Firebase serves the Android app `com.abdulrahmanalsaeed.talabatalbeit`.
  The service account stays on Supabase and CI injects the app configuration.
- The owner controls the permanent signing key. GitHub Actions uses the
  configured signing secrets. See [signing](docs/SIGNING.md).
- Run the manual `CI` workflow on `main` for a Phase 3 test artifact.
  Follow the [two-device checklist](docs/PHASE3_ACCEPTANCE.md).
- An approved `vX.Y.Z` tag starts the release pipeline, which publishes
  the verified APK directly on GitHub Releases for Obtainium. See
  [releases](docs/RELEASES.md).
