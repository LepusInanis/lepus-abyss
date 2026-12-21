#!/usr/bin/env bash
# One isolated ARM64 installation for owner testing. Never use a game signing key.
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:?output directory}"
mkdir -p "$out"
out="$(realpath "$out")"
scratch="$(mktemp -d)"
trap 'rm -rf -- "$scratch"' EXIT
export XDG_CONFIG_HOME="$scratch/config"
tools="${ANDROID_HOME:?}/build-tools/36.0.0"
mkdir -p "$XDG_CONFIG_HOME/godot"
cat > "$XDG_CONFIG_HOME/godot/editor_settings-4.7.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "${JAVA_HOME:?}"
SETTINGS

godot --headless --export-release "Architecture APK" "$scratch/plain.apk"
"$tools/zipalign" -f -P 16 4 "$scratch/plain.apk" "$scratch/aligned.apk"
apk="$out/Lepus-Architecture-Preview.apk"
export SIGN_PASS="$(openssl rand -hex 24)"
keytool -genkeypair -keystore "$scratch/test.p12" -storetype PKCS12 -alias c01 \
    -storepass:env SIGN_PASS -keyalg RSA -keysize 3072 -validity 3650 -dname "CN=Architecture Preview"
"$tools/apksigner" sign --ks "$scratch/test.p12" --ks-pass env:SIGN_PASS --ks-key-alias c01 \
    --out "$apk" "$scratch/aligned.apk"
unset SIGN_PASS
"$tools/zipalign" -c -P 16 4 "$apk"
"$tools/apksigner" verify --verbose --print-certs "$apk" | tee "$out/signature.txt"
"$tools/aapt" dump badging "$apk" > "$out/manifest.txt"
grep "^package: name='org.lepusinanis.abyss.architecture' versionCode='3' versionName='0.3.0'" "$out/manifest.txt"
grep -F "application-label:'Lepus: Abyss — Architecture Preview'" "$out/manifest.txt"
grep "native-code: 'arm64-v8a'" "$out/manifest.txt"
if grep -q 'android.permission.INTERNET' "$out/manifest.txt"; then exit 1; fi
unzip -Z1 "$apk" > "$scratch/files.txt"
test "$(grep -c '^assets/models/.*\.glb.import$' "$scratch/files.txt")" -eq 54
test "$(grep -c '^assets/rooms/.*\.glb.import$' "$scratch/files.txt")" -eq 22
for data in manifest district exteriors; do grep -Fxq "assets/rooms/$data.json" "$scratch/files.txt"; done
if grep -E '^assets/(source|review|android)/' "$scratch/files.txt"; then exit 1; fi
(cd "$out" && sha256sum Lepus-Architecture-Preview.apk | tee SHA256SUMS.txt)
