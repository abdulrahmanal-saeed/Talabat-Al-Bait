# Deployment and owner setup
Nothing below is done yet and no account was created by the assistant.
1. Supabase: use a NEW project dedicated to this app (existing account OK); give URL + anon key when Phase 2 starts; keep service-role key private.
2. Firebase: NEW project for this app only; add Android app `com.abdulrahmanalsaeed.talabatalbeit`; config goes to GitHub secrets, not Git.
3. Signing keystore: BEFORE Phase 2 (owner decision 2026-12-02). The owner generates and owns it; the assistant never sees it. Exact steps: docs/SIGNING.md. Backed up by the owner in two offline places.
4. GitHub: enable Actions, secret scanning, Dependabot, branch protection. Every pushed `vX.Y.Z` tag builds and publishes an APK (docs/RELEASES.md); once the keystore secrets from docs/SIGNING.md exist, releases are signed with the owner's key automatically.
5. Phones (Samsung Galaxy A16): install via Obtainium; allow notifications; exempt app from battery optimization.
Release: tag vX.Y.Z -> workflow -> APK attached to a GitHub Release (debug-signed until the keystore exists).
