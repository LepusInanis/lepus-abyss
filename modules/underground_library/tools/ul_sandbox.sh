#!/usr/bin/env bash
# Lepus: Abyss underground library - isolated test project.
#
# Creates a throw-away Godot project OUTSIDE the repository that links to this module, so the
# library can be imported, tested and rendered without touching the game's project.godot.
#
#   modules/underground_library/tools/ul_sandbox.sh <sandbox_dir> [test|demo|demo_shots|gallery]
#
#   test        headless test suite (default)
#   demo        open the demo scene in a window
#   demo_shots  render all nine zones + overview to <sandbox_dir>/shots (needs a display or xvfb-run)
#   gallery     render one gallery per category to <sandbox_dir>/shots
#
# Environment: GODOT=<path to the Godot 4.4+ binary> (default: godot on PATH), QUALITY=0..3 (2).
# Software rendering on a headless Linux box: prefix the command with `xvfb-run -a`.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo="$(cd "$here/../.." && pwd)"
dir="${1:?usage: ul_sandbox.sh <sandbox_dir> [test|demo|demo_shots|gallery]}"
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
config/name="UL Sandbox"
config/features=PackedStringArray("4.4")
run/main_scene="res://modules/underground_library/demo/ul_demo.tscn"

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
PRJ
fi
ln -sfn "$here" "$dir/modules/underground_library"

"$godot" --headless --path "$dir" --import >/dev/null 2>&1 || true
case "$mode" in
	test)       "$godot" --headless --path "$dir" --script res://modules/underground_library/tests/ul_test_runner.gd ;;
	demo)       "$godot" --path "$dir" res://modules/underground_library/demo/ul_demo.tscn ;;
	demo_shots) "$godot" --path "$dir" --rendering-driver opengl3 --resolution 1280x720 --script res://modules/underground_library/tests/ul_demo_shot.gd -- "$dir/shots" "${QUALITY:-2}" all 1 ;;
	gallery)
		for c in rock:stone crystal:crystal mineral:stone flora:fungal water:lake lava:lava ice:ice ruins:ruins mechanism:ruins mine:mine abyss:abyss artifact:abyss; do
			"$godot" --path "$dir" --rendering-driver opengl3 --resolution 1280x800 --script res://modules/underground_library/tests/ul_gallery_shot.gd -- "${c%%:*}" "${c##*:}" "$dir/shots/gallery_${c%%:*}.png" 5
		done ;;
	*) echo "unknown mode $mode" >&2; exit 2 ;;
esac
