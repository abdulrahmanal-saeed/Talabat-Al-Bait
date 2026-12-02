# Release signing

Owner decision (2026-12-02): the permanent, owner-controlled signing keystore
is set up BEFORE Phase 2 (moved forward from Phase 9), because debug-signed CI
builds change key on every run and force uninstall + local data loss on update.

Rules that never change:

- The keystore and its passwords belong to the owner. The assistant never
  generates, sees, or stores them, and they are never sent in any chat.
- Nothing signing-related is ever committed to Git (`.gitignore` covers
  `key.properties`, `*.keystore`, `*.jks`; gitleaks scans every PR).
- If the keystore is lost, the app can never be updated again under the same
  application id. Back it up in two separate safe places.

## 1. Generate the keystore (owner, once)

On any computer with Java installed:

```sh
keytool -genkeypair -v \
  -keystore talabat-release.keystore \
  -alias talabat \
  -keyalg RSA -keysize 4096 \
  -validity 10950
```

Phone-only alternative (Termux from F-Droid): `pkg install openjdk-17`, then
the same `keytool` command, then `base64 talabat-release.keystore | tr -d '\n' > keystore.b64`
and open `keystore.b64` to copy its contents.

- Choose a strong store password and key password (they may be equal) and save
  them in a password manager.
- Remember the alias: `talabat`.
- Keep the `talabat-release.keystore` file in two safe places (for example
  your Google Drive plus a USB stick). Do not put it in the repo.

## 2. Add the four GitHub secrets (owner, once)

Repo -> Settings -> Secrets and variables -> Actions -> New repository secret:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 talabat-release.keystore` output (macOS/Linux: `base64 -i talabat-release.keystore | tr -d '\n'`) |
| `ANDROID_KEYSTORE_PASSWORD` | the store password |
| `ANDROID_KEY_ALIAS` | `talabat` |
| `ANDROID_KEY_PASSWORD` | the key password |

## 3. What changes after that

- The release workflow (.github/workflows/release.yml) decodes the keystore
  into the runner, signs the APK with it, and the release notes say which key
  signed the build.
- The first keystore-signed release cannot update the debug-signed v1.0.x
  builds in place: uninstall those one last time.
- Every release after that updates in place via Obtainium. No data loss.
- Add the keystore's SHA-1 fingerprint to the Firebase Android app settings
  during Phase 2 setup (docs/PHASE2_SETUP.md); print it with
  `keytool -list -v -keystore talabat-release.keystore -alias talabat`.
