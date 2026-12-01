# Deployment and owner setup
Nothing below is done yet and no account was created by the assistant.
1. Supabase: use a NEW project dedicated to this app (existing account OK); give URL + anon key when Phase 2 starts; keep service-role key private.
2. Firebase: NEW project for this app only; add Android app `com.abdulrahmanalsaeed.talabatalbeit`; config goes to GitHub secrets, not Git.
3. Signing keystore: generated later together with the owner; back up in two offline places.
4. GitHub: enable Actions, secret scanning, Dependabot, branch protection; set `RELEASE_ENABLED=true` only when signing secrets exist.
5. Phones (Samsung Galaxy A16): install via Obtainium; allow notifications; exempt app from battery optimization.
Release: tag vX.Y.Z -> workflow -> signed APK on GitHub Releases.
