#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo 'Usage: bash tool/verify_android_apk.sh APK VERSION_NAME VERSION_CODE' >&2
  exit 2
fi

apk=$1
version_name=$2
version_code=$3
tools_dir="${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK}/build-tools/36.0.0"
expected_cert='8b46001d5083135b895224e4fd3416dfb9e674b60942400261eb0738aa296fed'
app_id='com.abdulrahmanalsaeed.talabatalbeit'

if ! verification=$("$tools_dir/apksigner" verify --verbose --print-certs "$apk" 2>&1); then
  printf '%s\n' "$verification" >&2
  echo '::error::APK signature verification failed' >&2
  exit 1
fi

signer_count=$(sed -nE 's/^Number of signers: ([0-9]+)$/\1/p' <<< "$verification")
actual_cert=$(sed -nE 's/^Signer #1 certificate SHA-256 digest: ([0-9a-fA-F]{64})$/\1/p' <<< "$verification" | tr '[:upper:]' '[:lower:]')
if [[ "$signer_count" != '1' || "$actual_cert" != "$expected_cert" ]]; then
  printf '%s\n' "$verification" >&2
  echo "::error::Expected one signer with the permanent certificate $expected_cert" >&2
  exit 1
fi

badging=$("$tools_dir/aapt" dump badging "$apk")
package_line=${badging%%$'\n'*}
expected_package="package: name='$app_id' versionCode='$version_code' versionName='$version_name'"
if [[ "$package_line" != "$expected_package" && "$package_line" != "$expected_package "* ]]; then
  echo "::error::Expected $expected_package. Found $package_line" >&2
  exit 1
fi

printf 'Application ID: %s\nVersion: %s (%s)\nSigning certificate SHA-256: %s\n' \
  "$app_id" "$version_name" "$version_code" "$actual_cert"
