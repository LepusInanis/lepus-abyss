#!/usr/bin/env bash
# Lepus: Abyss visual library - isolated test project.
#
# Creates a throw-away Godot project OUTSIDE the repository that links to this module, so the
# library can be imported, tested and rendered without touching the game's project.godot.
#
#   modules/visual_library/tools/vl_sandbox.sh <sandbox_dir> [test|demo|gallery|shots|game] [quality]
#
#   test     headless test-suite (default)
#   demo     open the demo scene in a window
#   gallery  render category galleries to <sandbox_dir>/shots (needs a display or xvfb-run)
#   shots    render demo screenshots to <sandbox_dir>/shots (needs a display or xvfb-run)
#
# Environment: GODOT=<path to the Godot 4.4+ binary> (default: godot on PATH).
# Software rendering on a headless Linux box: prefix the command with `xvfb-run -a`.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dir="${1:?usage: vl_sandbox.sh <sandbox_dir> [test|demo|gallery|shots] [quality 0-3]}"
mode="${2:-test}"
quality="${3:-2}"
godot="${GODOT:-godot}"

case "$(cd "$(dirname "$dir")" 2>/dev/null && pwd)/" in
	"$(cd "$here/../.." && pwd)/"*) echo "refusing to create the sandbox inside the repository" >&2; exit 2 ;;
esac

mkdir -p "$dir/modules" "$dir/shots"
if [ ! -f "$dir/project.godot" ]; then
	cat > "$dir/project.godot" <<'EOF'
config_version=5

[application]
config/name="VL Sandbox"
config/features=PackedStringArray("4.4")
run/main_scene="res://modules/visual_library/demo/vl_demo.tscn"

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
EOF
fi
ln -sfn "$here" "$dir/modules/visual_library"

"$godot" --headless --path "$dir" --import >/dev/null 2>&1 || true
case "$mode" in
	test)    "$godot" --headless --path "$dir" --script res://modules/visual_library/tests/vl_test_runner.gd ;;
	demo)    "$godot" --path "$dir" res://modules/visual_library/demo/vl_demo.tscn ;;
	gallery) "$godot" --path "$dir" --script res://modules/visual_library/tests/vl_gallery_shot.gd -- "$dir/shots" meadow ;;
	shots)   "$godot" --path "$dir" --script res://modules/visual_library/tests/vl_demo_shot.gd -- "$dir/shots" "$quality" ;;
	*) echo "unknown mode $mode" >&2; exit 2 ;;
esac
