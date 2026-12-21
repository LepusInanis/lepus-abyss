#!/bin/sh
set -eu
base=$(mktemp -d)
mkdir "$base/studio"
cp -r glb smoke.gd studio_view.gd "$base/studio/"
echo 'config_version=5' > "$base/project.godot"
export HOME="$base"
godot --headless --path "$base" --import > "$base/import.log"
timeout 30 godot --headless --path "$base" -s studio/smoke.gd
