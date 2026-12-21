#!/bin/bash
# Verify the provider against the original game dispatcher in an empty project.
set -eu
base=$(mktemp -d)
mkdir -p "$base/studio/glb"
git -C .. show "${1:-59e9bb59d1abe7ae5dd16a991a9306c0eaa62229}:modules/art/arms.gd" > "$base/arms.gd"
cp studio_view.gd "$base/studio/"
cp glb/spear.glb "$base/studio/glb/"
echo config_version=5 > "$base/project.godot"
cat > "$base/test.gd" <<'GD'
extends SceneTree
const Arms = preload("res://arms.gd")
const View = preload("res://studio/studio_view.gd")
func _initialize() -> void:
	Arms.provider = View.new()
	var item := Arms.prop("spear")
	assert(item.scene_file_path == "res://studio/glb/spear.glb")
	item.free()
	var fallback := Arms.prop("club")
	assert(fallback.scene_file_path.is_empty())
	fallback.free()
	Arms.provider = null
	print("C03 ARMS PASS")
	quit()
GD
export HOME="$base"
godot --headless --path "$base" --import > "$base/import.log"
timeout 15 godot --headless --path "$base" -s test.gd
