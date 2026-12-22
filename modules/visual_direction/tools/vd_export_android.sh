#!/usr/bin/env bash
# Export the Visual Preview APK (debug, disposable signing key) from an assembled build folder.
#
#   ANDROID_HOME=... JAVA_HOME=... modules/visual_direction/tools/vd_export_android.sh <build_dir>
#
# Uses a private, throw-away Godot config dir: the developer's editor settings are never changed.
# Signing: if GODOT_ANDROID_KEYSTORE_DEBUG_PATH / _USER / _PASSWORD are set (CI: from repository
# secrets) that key is used, so every build has the same signature and updates install over each
# other. Otherwise Godot creates a disposable debug key on this machine: each such build has a
# different signature. Keys are never read from or written to the repository.
set -euo pipefail
: "${ANDROID_HOME:?point to the Android SDK}" "${JAVA_HOME:?point to Java 17+}"
dir="$(cd "${1:?usage: vd_export_android.sh <build_dir>}" && pwd)"
godot="${GODOT:-godot}"
v="$("$godot" --version | cut -d. -f1,2)"
export XDG_CONFIG_HOME="$(mktemp -d)"
mkdir -p "$XDG_CONFIG_HOME/godot" "$dir/build"
cat > "$XDG_CONFIG_HOME/godot/editor_settings-$v.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$ANDROID_HOME"
SETTINGS
apk="$dir/build/lepus-abyss-visual-preview-debug.apk"
package=org.lepusinanis.abyss.preview
if [[ "${G01:-false}" == true ]]; then
	package=org.lepusinanis.abyss.g012
	apk="$dir/build/Lepus-Abyss-G01.2.apk"
fi
"$godot" --headless --path "$dir" --export-debug "Android Preview" "$apk"
tools="$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)"
"$tools/apksigner" verify --verbose --print-certs "$apk" > "$dir/build/verify.log"
grep '^Verified using' "$dir/build/verify.log"
# public certificate fingerprint, shipped next to the APK to compare builds (not a secret)
cert="$(grep -m1 'certificate SHA-256 digest' "$dir/build/verify.log" | sed 's/.*digest: //')"
if [[ -n "${GODOT_ANDROID_KEYSTORE_DEBUG_PATH:-}" ]]; then kind="persistent debug key (repository secret)"; else kind="disposable debug key created on this build machine"; fi
printf 'Signing: %s\nCertificate SHA-256: %s\n' "$kind" "$cert" | tee "$dir/build/signing.txt"
"$tools/aapt" dump badging "$apk" > "$dir/build/manifest.log"
grep -F "package: name='$package'" "$dir/build/manifest.log"
if grep -q 'android.permission.INTERNET' "$dir/build/manifest.log"; then echo "unexpected INTERNET permission" >&2; exit 1; fi
(cd "$dir/build" && sha256sum "$(basename "$apk")" | tee SHA256SUMS.txt)
