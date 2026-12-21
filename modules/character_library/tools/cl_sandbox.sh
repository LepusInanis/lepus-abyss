#!/usr/bin/env bash
# Lepus: Abyss character library - isolated test project.
#
# Creates a throw-away Godot project OUTSIDE the repository that links to this module (and to
# modules/visual_library/ when it exists, for the demo props and CLFieldProvider), so the library
# can be imported, tested and rendered without touching the game's project.godot.
#
#   modules/character_library/tools/cl_sandbox.sh <sandbox_dir> [test|demo|shots|demo_shot]
#
#   test       headless test-suite (default)
#   demo       open the demo scene in a window
#   shots      render model / animation sheets to <sandbox_dir>/shots (needs a display or xvfb-run)
#   demo_shot  render the demo scene to <sandbox_dir>/shots/cl_demo.png
#
# Environment: GODOT=<path to the Godot 4.4+ binary> (default: godot on PATH).
# Software rendering on a headless Linux box: prefix the command with `xvfb-run -a`.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo="$(cd "$here/../.." && pwd)"
dir="${1:?usage: cl_sandbox.sh <sandbox_dir> [test|demo|shots|demo_shot]}"
mode="${2:-test}"
godot="${GODOT:-godot}"

case "$(cd "$(dirname "$dir")" 2>/dev/null && pwd)/" in
	"$repo/"*) echo "refusing to create the sandbox inside the repository" >&2; exit 2 ;;
esac

mkdir -p "$dir/modules" "$dir/shots"
if [ ! -f "$dir/project.godot" ]; then
	cat > "$dir/project.godot" <<'PRJ'
config_version=5

[application]
config/name="CL Sandbox"
config/features=PackedStringArray("4.4")
run/main_scene="res://modules/character_library/demo/cl_demo.tscn"

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
PRJ
fi
ln -sfn "$here" "$dir/modules/character_library"
if [ -d "$repo/modules/visual_library" ]; then
	ln -sfn "$repo/modules/visual_library" "$dir/modules/visual_library"
fi

"$godot" --headless --path "$dir" --import >/dev/null 2>&1 || true
case "$mode" in
	test)      "$godot" --headless --path "$dir" --script res://modules/character_library/tests/cl_test_runner.gd ;;
	demo)      "$godot" --path "$dir" res://modules/character_library/demo/cl_demo.tscn ;;
	shots)     "$godot" --path "$dir" --script res://modules/character_library/tests/cl_shot.gd -- "$dir/shots" ;;
	demo_shot) "$godot" --path "$dir" --script res://modules/character_library/tests/cl_demo_shot.gd -- "$dir/shots/cl_demo.png" 5 ;;
	*) echo "unknown mode $mode" >&2; exit 2 ;;
esac
