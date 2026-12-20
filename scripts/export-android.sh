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
godot --headless --export-debug Android "$apk"
tools="$ANDROID_HOME/build-tools/36.0.0"
"$tools/apksigner" verify --verbose "$apk"
"$tools/aapt" dump badging "$apk" > build/manifest.log
grep "^package: name='org.lepusinanis.abyss'" build/manifest.log
grep "^native-code:" build/manifest.log
if grep -q 'android.permission.INTERNET' build/manifest.log; then exit 1; fi
sha256sum "$apk"
