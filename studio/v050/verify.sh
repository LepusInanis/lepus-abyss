#!/bin/bash
set -euo pipefail
base=$(mktemp -d)
echo "project $base"
if [[ ${1:-} == core ]]; then
    git -C ../.. archive "${2:-f32e7a3289c0990e2281030296ad68b74312f0f8}" | tar -xf - -C "$base"
    cp core.gd "$base/"
else
    echo config_version=5 >"$base/project.godot"
fi
mkdir -p "$base/studio"
cp -r runtime "$base/studio/"
cp validate.gd inspect.gd "$base/"
export HOME="$base"
godot --headless --path "$base" --import >"$base/import.log"
run_test() {
    timeout 90 godot --headless --path "$base" -s "$1" >"$base/test.log" 2>&1 || { cat "$base/test.log"; exit 1; }
    cat "$base/test.log"
    grep -q "$2" "$base/test.log"
    if grep -q 'SCRIPT ERROR' "$base/test.log"; then exit 1; fi
}
run_test validate.gd "C03 PASS"
run_test inspect.gd "C03 LOOK PASS"
if [[ ${1:-} == core ]]; then
    run_test core.gd "C03 CORE PASS"
    run_test tests/integration5.gd "eight style budgets OK"
fi
