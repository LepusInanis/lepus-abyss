#!/usr/bin/env bash
set -euo pipefail
apk="${1:?APK filename}"
tools="${2:?Android build-tools path}"
"$tools/apksigner" verify --verbose --print-certs "$apk" > "$RUNNER_TEMP/lepus-signature.txt"
grep -Fx 'Signer #1 certificate SHA-256 digest: 569b3c7f7749f5367d4bb557c1943280054cb7cf87d9c7445c37572ac5d5a410' "$RUNNER_TEMP/lepus-signature.txt"
grep -Fx 'Number of signers: 1' "$RUNNER_TEMP/lepus-signature.txt"
"$tools/zipalign" -c -P 16 4 "$apk"
"$tools/aapt" dump badging "$apk" > "$RUNNER_TEMP/lepus-badging.txt"
grep "^package: name='org.lepusinanis.abyss' " "$RUNNER_TEMP/lepus-badging.txt"
if grep -q 'android.permission.INTERNET' "$RUNNER_TEMP/lepus-badging.txt"; then exit 1; fi
sha256sum "$apk" | tee SHA256SUMS
