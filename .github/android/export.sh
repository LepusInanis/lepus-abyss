#!/usr/bin/env bash
# Run inside a clean checkout with no signing secrets. Never run the full test suite here.
set -euo pipefail
export JAVA_HOME="${JAVA_HOME_21_X64:?}"
export ANDROID_HOME="$RUNNER_TEMP/sdk"
export PATH="$RUNNER_TEMP:$PATH"
(
  cd "$RUNNER_TEMP"
  for file in Godot_v4.7.2-stable_linux.x86_64.zip Godot_v4.7.2-stable_export_templates.tpz; do
    curl -fsSL --retry 3 "https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/$file" -o "$file"
  done
  sha512sum -c - <<'SUMS'
ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079  Godot_v4.7.2-stable_export_templates.tpz
9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65  Godot_v4.7.2-stable_linux.x86_64.zip
SUMS
  unzip -q Godot_v4.7.2-stable_linux.x86_64.zip
  mv Godot_v4.7.2-stable_linux.x86_64 godot
  mkdir -p "$HOME/.local/share/godot/export_templates/4.7.2.stable"
  unzip -qj Godot_v4.7.2-stable_export_templates.tpz templates/android_debug.apk -d "$HOME/.local/share/godot/export_templates/4.7.2.stable"
  curl -fsSL --retry 3 https://dl.google.com/android/repository/build-tools_r36_linux.zip -o tools.zip
  curl -fsSL --retry 3 https://dl.google.com/android/repository/platform-tools_r35.0.2-linux.zip -o adb.zip
  echo "5d9ac77fb6ff43d9da518a337b4fcf8f9097113df531d99ccefe80ef7ce8250b  tools.zip" | sha256sum -c -
  echo "acfdcccb123a8718c46c46c059b2f621140194e5ec1ac9d81715be3d6ab6cd0a  adb.zip" | sha256sum -c -
  mkdir -p sdk/build-tools
  unzip -q tools.zip -d sdk/build-tools
  mv sdk/build-tools/android-16 sdk/build-tools/36.0.0
  unzip -q adb.zip -d sdk
)
if grep -Eq '^version/code=(13|14|15|16|17|18|19|20|21|22|23|24)$' export_presets.cfg; then
  sha256sum -c ../.github/android/0.5.0-dev.5.inputs --quiet
elif grep -qx 'version/code=12' export_presets.cfg; then
  sha256sum -c ../.github/android/0.5.0-dev.4.inputs --quiet
elif grep -qx 'version/code=11' export_presets.cfg; then
  sha256sum -c ../.github/android/0.5.0-dev.3.inputs --quiet
elif grep -qx 'version/code=10' export_presets.cfg; then
  sha256sum -c ../.github/android/0.5.0-dev.2.inputs --quiet
elif grep -qx 'version/code=9' export_presets.cfg; then
  sha256sum -c ../.github/android/0.5.0-dev.inputs
fi
godot --headless --import
bash scripts/export-android.sh
