#!/usr/bin/env bash
set -euo pipefail
# Each scenario starts with its own graphics session and save slots.
profile=$(mktemp -d)
export XDG_DATA_HOME="$profile/import"
log=$(mktemp)
trap 'rm -f "$log"; rm -rf -- "$profile"' EXIT
run_scenario() {
  local data
  data=$(mktemp -d "$profile/game.XXXXXX")
  XDG_DATA_HOME="$data" "$@"
}
godot --headless --import 2>&1 | tee "$log"
run_scenario godot --headless --script tests/run.gd 2>&1 | tee -a "$log"
run_scenario timeout 45 godot --headless --script tests/phase.gd 2>&1 | tee -a "$log"
run_scenario timeout 90 godot --headless --script tests/stability.gd 2>&1 | tee -a "$log"
run_scenario timeout 45 godot --headless --script tests/book.gd 2>&1 | tee -a "$log"
run_scenario timeout 60 godot --headless --script tests/layout.gd 2>&1 | tee -a "$log"
run_scenario timeout 45 godot --headless --script tests/play.gd 2>&1 | tee -a "$log"
run_scenario timeout 45 godot --headless --script tests/worlds.gd 2>&1 | tee -a "$log"
run_scenario timeout 60 godot --headless --script tests/visuals.gd 2>&1 | tee -a "$log"
run_scenario timeout 60 godot --headless --script tests/characters.gd 2>&1 | tee -a "$log"
run_scenario timeout 60 godot --headless --script tests/ecology.gd 2>&1 | tee -a "$log"
run_scenario timeout 60 godot --headless --script tests/survival.gd 2>&1 | tee -a "$log"
run_scenario timeout 60 godot --headless --script tests/encounters.gd 2>&1 | tee -a "$log"
run_scenario godot --headless --quit-after 5 2>&1 | tee -a "$log"
run_scenario timeout 90 godot --headless --script tests/quality.gd 2>&1 | tee -a "$log"
run_scenario timeout 90 godot --headless --script tests/mobile.gd 2>&1 | tee -a "$log"
run_scenario timeout 60 godot --headless --script tests/balance.gd 2>&1 | tee -a "$log"
for suite in lessons15 journey15 field_ui production weathering creator fitting clearance15 g012 graphics42 regions42 economy42 site42 field42 guide42 workshops property identity progression integration5 architecture_contract inn district studio fauna; do
  run_scenario timeout 120 godot --headless --script "tests/$suite.gd" 2>&1 | tee -a "$log"
done
if grep -Eq 'SCRIPT ERROR|ERROR:|Failed to load' "$log"; then exit 1; fi
