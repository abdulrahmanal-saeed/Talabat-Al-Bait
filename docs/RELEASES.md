# Releases

How installable Android builds are published and updated on phones.

## Scheme

- Tag `v<versionName>` from `pubspec.yaml` (`1.0.0+1` becomes tag `v1.0.0`).
- Pushing the tag runs `.github/workflows/release.yml`: it builds the APK
  (`flutter build apk --release --target-platform android-arm64`) and creates a
  GitHub Release with the APK attached directly as
  `talabat-al-bait-v<version>.apk` (never zipped, so Obtainium can fetch it).
- Every release needs a higher `versionCode`: bump the `+N` in
  `version: X.Y.Z+N` in `pubspec.yaml` before tagging the next release.

## Signing (current state)

- Builds are signed with the Android **debug key** until the production
  keystore exists (Phase 9, see DEPLOYMENT.md).
- The debug key is generated fresh on each CI run, so Android refuses to
  install one test build over another. Uninstall the old build before
  installing a new one.
- No keystore or credential is committed to this repository.

## Updating on the phone (Obtainium)

1. Install Obtainium: https://github.com/ImranR98/Obtainium
2. Add app, source URL: https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait
3. Each new `v*` release shows up as an update there (subject to the uninstall
   caveat above while builds are debug-signed).
