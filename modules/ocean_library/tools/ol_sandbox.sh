#!/usr/bin/env bash
# Lepus: Abyss ocean library - isolated test project.
#
# Creates a throw-away Godot project OUTSIDE the repository that links to this module, so the
# library can be imported, tested and rendered without touching the game's project.godot.
#
#   modules/ocean_library/tools/ol_sandbox.sh <sandbox_dir> [test|demo|demo_shots|gallery]
#
#   test        headless test suite (default)
#   demo        open the demo scene in a window
#   demo_shots  render all eight territories + close-ups and dive views to <sandbox_dir>/shots (needs a display or xvfb-run)
#   gallery     render one gallery per category to <sandbox_dir>/shots
#
# Environment: GODOT=<path to the Godot 4.4+ binary> (default: godot on PATH), QUALITY=0..3 (2).
# Software rendering on a headless Linux box: prefix the command with `xvfb-run -a`.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo="$(cd "$here/../.." && pwd)"
dir="${1:?usage: ol_sandbox.sh <sandbox_dir> [test|demo|demo_shots|gallery]}"
mode="${2:-test}"
godot="${GODOT:-godot}"

case "$(mkdir -p "$dir" && cd "$dir" && pwd)/" in
	"$repo/"*) echo "refusing to create the sandbox inside the repository" >&2; exit 2 ;;
esac

mkdir -p "$dir/modules" "$dir/shots"
if [ ! -f "$dir/project.godot" ]; then
	cat > "$dir/project.godot" <<'PRJ'
config_version=5

[application]
config/name="OL Sandbox"
config/features=PackedStringArray("4.4")
run/main_scene="res://modules/ocean_library/demo/ol_demo.tscn"

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
PRJ
fi
ln -sfn "$here" "$dir/modules/ocean_library"

"$godot" --headless --path "$dir" --import >/dev/null 2>&1 || true
case "$mode" in
	test)       "$godot" --headless --path "$dir" --script res://modules/ocean_library/tests/ol_test_runner.gd ;;
	demo)       "$godot" --path "$dir" res://modules/ocean_library/demo/ol_demo.tscn ;;
	demo_shots) "$godot" --path "$dir" --rendering-driver opengl3 --resolution 1280x720 --script res://modules/ocean_library/tests/ol_demo_shot.gd -- "$dir/shots" "${QUALITY:-2}" ;;
	gallery)
		# group:sea:columns:spacing
		for c in rock+shore:tropical:3:10 flora:tropical:5:4 coral+shell:coral:4:3 creature:tropical:5:2.6 \
		         wreck+ruin:temperate:3:8 treasure+artifact:tropical:3:2.6 boat:temperate:3:13 harbor:temperate:5:9; do
			IFS=: read -r grp sea cols spacing <<< "$c"
			"$godot" --path "$dir" --rendering-driver opengl3 --resolution 1280x800 --script res://modules/ocean_library/tests/ol_gallery_shot.gd -- "$grp" "$sea" "$dir/shots/gallery_${grp//+/_}.png" "$cols" -1 "$spacing"
		done ;;
	*) echo "unknown mode $mode" >&2; exit 2 ;;
esac
