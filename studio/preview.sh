#!/bin/bash
# Run from studio with Claude's preview commit available locally.
set -euo pipefail
base=$(mktemp -d)
git -C .. archive "${1:-bcf6e16e35a53ad67717ec0e464e5d6edd2d4fb6}" -- modules | tar -xf - -C "$base"
bash "$base/modules/visual_direction/tools/vd_assemble.sh" "$base/demo"
mkdir "$base/demo/studio"
cp -r glb studio_view.gd "$base/demo/studio"
sed 's/var spear := View.create_weapon(.*)/var spear := WeaponLibrary.create(\&"spear")/' smoke.gd > "$base/demo/studio/smoke.gd"
cp scene_probe.gd "$base/demo/studio/"
export HOME="$base"
godot --headless --path "$base/demo" --import > "$base/import.log"
timeout 60 godot --headless --path "$base/demo" -s studio/smoke.gd
timeout 60 godot --headless --path "$base/demo" -s studio/scene_probe.gd
timeout 90 godot --headless --path "$base/demo" -s modules/visual_direction/tests/vd_test_runner.gd
