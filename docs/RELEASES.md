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

- Releases starting with v1.1.0 use the owner-controlled signing key.
  Android accepts an in-place update when the package ID and signer match
  the installed app and the new version code is higher.
- The tag workflow requires all four signing secrets and verifies the APK
  against the permanent certificate, application ID and `pubspec.yaml`
  version before publishing. The tag must match the version name.
- Follow [the signing setup](SIGNING.md) to supply secret values to CI.
- Test v1.2.0 through the manual `CI` artifact on `main`. Obtain the owner's
  [Phase 3 acceptance](PHASE3_ACCEPTANCE.md) before pushing its release tag.

## Updating on the phone (Obtainium)

1. Install Obtainium: https://github.com/ImranR98/Obtainium
2. Add app, source URL: https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait
3. Each new permanently signed `v*` release shows up as an update there.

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
