#!/usr/bin/env bash
# Opt-in only. The protected job never checks out or executes the selected game code.
set -euo pipefail
umask 077
: "${ANDROID_DEBUG_KEYSTORE_B64:?Configure the protected android-updates environment}"
: "${ANDROID_KEYSTORE_PASSWORD:?Missing Godot test keystore password}"
key="$(mktemp "$RUNNER_TEMP/lepus.XXXXXX")"
trap 'rm -f "$key"' EXIT
printf '%s' "$ANDROID_DEBUG_KEYSTORE_B64" | base64 -d > "$key"
unset ANDROID_DEBUG_KEYSTORE_B64
"$ANDROID_HOME/build-tools/36.0.0/apksigner" sign --ks "$key" \
  --ks-key-alias androiddebugkey --ks-pass env:ANDROID_KEYSTORE_PASSWORD \
  --key-pass env:ANDROID_KEYSTORE_PASSWORD --v4-signing-enabled false \
  --out lepus-update.apk incoming/game.bin
