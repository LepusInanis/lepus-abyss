#!/usr/bin/env bash
# Use a private, disposable XDG config directory for CI. Never change the developer's editor.
set -euo pipefail
: "${ANDROID_HOME:?point to the Android SDK}" "${JAVA_HOME:?point to Java 21}"
export XDG_CONFIG_HOME="$(mktemp -d)"
mkdir -p "$XDG_CONFIG_HOME/godot" build
cat > "$XDG_CONFIG_HOME/godot/editor_settings-4.7.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$ANDROID_HOME"
SETTINGS
apk=build/lepus-debug.apk
if [[ "${LEPUS_UPDATE:-0}" == 1 ]]; then
  key="${XDG_DATA_HOME:-$HOME/.local/share}/godot/keystores/debug.keystore"
  [[ -s "$key" ]] || { echo "Missing persistent Godot debug key" >&2; exit 1; }
  apk=build/lepus-0.5.0-dev.12.apk
fi
godot --headless --export-debug Android "$apk"
tools="$ANDROID_HOME/build-tools/36.0.0"
"$tools/apksigner" verify --verbose --print-certs "$apk" > build/verify.log
grep '^Verified using' build/verify.log
if [[ "${LEPUS_UPDATE:-0}" == 1 ]]; then
  expected=569b3c7f7749f5367d4bb557c1943280054cb7cf87d9c7445c37572ac5d5a410
  grep -Fxq "Signer #1 certificate SHA-256 digest: $expected" build/verify.log || {
    echo "Wrong test certificate. Do not install this file." >&2
    mv "$apk" "$apk.rejected"
    exit 1
  }
fi
"$tools/zipalign" -c -P 16 4 "$apk"
"$tools/aapt" dump badging "$apk" > build/manifest.log
grep "^package: name='org.lepusinanis.abyss'" build/manifest.log
grep "^native-code:" build/manifest.log
if grep -q 'android.permission.INTERNET' build/manifest.log; then exit 1; fi
sha256sum "$apk"
