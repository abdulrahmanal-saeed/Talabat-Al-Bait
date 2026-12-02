# Releases

How installable Android builds are published and updated on phones.

## Scheme

- Tag `v<versionName>` from `pubspec.yaml` (`1.0.1+2` becomes tag `v1.0.1`).
- Pushing the tag runs `.github/workflows/release.yml`: it builds the APK
  (`flutter build apk --release --target-platform android-arm64`) and creates a
  GitHub Release with the APK attached directly as
  `talabat-al-bait-v<version>.apk` (never zipped, so Obtainium can fetch it).
- Every release needs a higher `versionCode`: bump the `+N` in
  `version: X.Y.Z+N` in `pubspec.yaml` before tagging the next release.
- The Flutter SDK is pinned (3.50.1) in both workflows for reproducible
  builds; bump it deliberately and regenerate goldens.

## Signing

- Target state (before Phase 2, owner decision 2026-12-02): every release is
  signed with the owner-controlled release keystore, delivered to CI through
  the GitHub secrets in docs/SIGNING.md. In-place updates work between
  keystore-signed releases.
- Until those secrets exist, the workflow falls back to the Android debug
  key, which is generated fresh on each CI run: Android refuses to install
  one debug-signed build over another, so uninstall the old build first. The
  release notes of each build say which key signed it.
- No keystore, password, or credential is ever committed to this repository.

## Updating on the phone (Obtainium)

1. Install Obtainium: https://github.com/ImranR98/Obtainium
2. Add app, source URL: https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait
3. Each new `v*` release shows up as an update there (subject to the
   debug-signing caveat above until the keystore exists).

## If the repository ever becomes private

Obtainium supports private GitHub repos without exposing any credential in
this repository:

1. Create a fine-grained GitHub personal access token with access to this
   repository only and permission `Contents: Read-only`. Nothing more.
2. In Obtainium on the phone, add the token (Obtainium keeps it on-device in
   its own settings). It is used only by Obtainium to read releases and
   download the APK asset.
3. The token never enters Git, CI, or chat. Revoke and reissue it from
   GitHub settings if the phone is lost.

Direct browser downloads of release assets also require a GitHub login while
the repo is private.
