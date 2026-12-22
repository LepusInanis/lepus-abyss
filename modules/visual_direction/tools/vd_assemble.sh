#!/usr/bin/env bash
# Lepus: Abyss Visual Preview - assemble the standalone preview project.
#
#   modules/visual_direction/tools/vd_assemble.sh <build_dir>
#
# Creates <build_dir> OUTSIDE the repository's game project with its own project.godot and
# export_presets.cfg (from modules/visual_direction/export/*.in) and a COPY of the libraries the preview uses
# (character, interface, weapon, visual) plus visual_direction under <build_dir>/modules/. The game's project.godot, saves and
# export presets are never touched. The game's saves are never read (own user data folder).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
modules="$(cd "$here/.." && pwd)"
dir="${1:?usage: vd_assemble.sh <build_dir>}"
mkdir -p "$dir"
dir="$(cd "$dir" && pwd)"
case "$dir/" in
	"$modules/"*) echo "refusing to build inside modules/" >&2; exit 2 ;;
esac

rm -rf "$dir/modules"
mkdir -p "$dir/modules" "$dir/build"
for lib in visual_library character_library interface_library weapon_library visual_direction; do
	[ -d "$modules/$lib" ] || { echo "missing modules/$lib" >&2; exit 1; }
	# copy without screenshots and docs (not needed at runtime)
	mkdir -p "$dir/modules/$lib"
	(cd "$modules/$lib" && tar --exclude='./docs' --exclude='./.godot' -cf - .) | (cd "$dir/modules/$lib" && tar -xf -)
done
sed '/^;/d' "$here/export/project.godot.in" > "$dir/project.godot"
sed '/^;/d' "$here/export/export_presets.cfg.in" > "$dir/export_presets.cfg"
# G01 uses a disposable key and an independent app sandbox. Keep the production
# preview templates unchanged, including on Claude's branches.
if [[ "${G01:-false}" == true ]]; then
	sed -i 's/^config\/version=.*/config\/version="0.4.0-g01.2"/; s/LepusAbyssVisualPreview"/LepusAbyssG012"/; s/Lepus Abyss Visual Preview"/Lepus Abyss G01.2"/' "$dir/project.godot"
	sed -i 's/^package\/unique_name=.*/package\/unique_name="org.lepusinanis.abyss.g012"/; s/^package\/name=.*/package\/name="Lepus Abyss G01.2"/; s/^version\/name=.*/version\/name="0.4.0-g01.2"/' "$dir/export_presets.cfg"
fi
echo "assembled $dir"
