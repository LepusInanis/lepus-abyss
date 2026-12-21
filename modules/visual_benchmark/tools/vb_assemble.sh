#!/usr/bin/env bash
# Lepus: Abyss Visual Benchmark - assemble the standalone benchmark project.
#
#   modules/visual_benchmark/tools/vb_assemble.sh <build_dir>
#
# Creates <build_dir> OUTSIDE the repository's game project with its own project.godot and
# export_presets.cfg (from modules/visual_benchmark/export/*.in) and a COPY of the four visual
# libraries plus the benchmark under <build_dir>/modules/. The game's project.godot, saves and
# export presets are never touched. Then: godot --headless --path <build_dir> --import
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
modules="$(cd "$here/.." && pwd)"
dir="${1:?usage: vb_assemble.sh <build_dir>}"
mkdir -p "$dir"
dir="$(cd "$dir" && pwd)"
case "$dir/" in
	"$modules/"*) echo "refusing to build inside modules/" >&2; exit 2 ;;
esac

rm -rf "$dir/modules"
mkdir -p "$dir/modules" "$dir/build"
for lib in visual_library character_library underground_library ocean_library visual_benchmark; do
	[ -d "$modules/$lib" ] || { echo "missing modules/$lib" >&2; exit 1; }
	# copy without screenshots and docs (not needed at runtime)
	mkdir -p "$dir/modules/$lib"
	(cd "$modules/$lib" && tar --exclude='./docs' --exclude='./.godot' -cf - .) | (cd "$dir/modules/$lib" && tar -xf -)
done
sed '/^;/d' "$here/export/project.godot.in" > "$dir/project.godot"
sed '/^;/d' "$here/export/export_presets.cfg.in" > "$dir/export_presets.cfg"
echo "assembled $dir"
