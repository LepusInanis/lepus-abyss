# Character library progress: Lepus: Abyss (TASK-ART-003)

**Branch:** `claude/character-library`. It was created from `claude/adoring-goldberg-6mcs5d`, the
visual library branch in PR #2.

**Scope rule:** every tracked file of this task lives in `modules/character_library/`. The task does
not touch `modules/visual_library/`, `project.godot`, `README.md`, `AGENTS.md`, shared docs, GitHub
Actions or Codex's game code.

**Status:** all items of the brief are done and verified (see §1 and §4). The next work is
device profiling and the game-side adoption (§6).

This file does not rely on chat history. Everything needed to continue is here, in `README.md`
and in the code.

## 1. Completed

**Core.**
- `core/`:
  - `CLMeshBuilder`: skinned flat-shaded primitives with per-ring tube skinning.
  - `CLRig`: skeleton and shared `Skin`.
  - `CLAnim`: procedural clips baked from GDScript lambdas, plus gait helpers.
  - `CLMaterials`: one shared material, plus the fish-school material.
- Shaders: `cl_body`, and `cl_fish_school` (a MultiMesh school animated in the vertex shader).
  Colours are linearised on the Mobile and Forward+ renderers.

**Player character.**
- The lepus traveller (`humanoid/`). Appearance options:
  - 7 furs, 4 eye colours, 3 ear styles, proportions;
  - 5 outfit presets: `traveler`, `farmer`, `miner`, `fisher`, `abyss`;
  - headwear, a scarf in Lepus colours, cloak, backpack with bedroll, pouch, overalls and apron;
  - `from_seed()` for endless variants.
- Clothing and equipment are listed above. Tools (`equipment/`) are the axe, pickaxe, shovel, hoe,
  fishing rod, hammer, watering can and seed pouch, in 5 tiers (stone, copper, iron, gold,
  abyssite with a glowing gem).
- Character clips:
  - `idle`, `walk`, `run`;
  - `chop` (wood), `mine` (ore), `build`, `plant`, `water`, plus `dig` and `hoe`;
  - `fish_cast` → `fish_wait` → `fish_reel` (fishing);
  - `sit`, `rest`, `sleep`;
  - `interact` and `wave`.

  Actions auto-equip their tool. Gameplay events are `hit`, `plant`, `cast` and `use`.

**Wildlife** (`animals/`). Each species has colour and size variants and 3 LODs.
- **Quadrupeds** with species gaits (walk; the fox, deer and wolf gallop, the boar trots, the rabbit hops):
  - rabbit, fox, deer (antlers or spots), wolf (mane), boar (tusks, bristles);
  - clips `idle, walk, run, eat, sleep, alert`.
- **Birds:** sparrow, robin, crow, gull. Clips `idle, walk` (hop), `run`/`fly`, `glide, eat` (peck), `sleep`.
- **Fish:**
  - perch, trout, carp, catfish, and the abyss lanternfish with a glowing lure;
  - clips `idle, walk` (swim), `run`, `eat`, `flop` (for the catch display).

**Nodes.**
- `CLActor` gives shared mesh LODs and animation LOD (throttled and off-screen-paused manual updates).
- `CLCharacter` covers locomotion, actions, tools and the fishing line.
- `CLAnimal` uses the same state names for every family.
- `CLFishSchool` draws a school in one draw call.

**Facade.** `CharacterLibrary` (`core/character_library.gd`) offers create, info, cache and
`prewarm` functions.

**Integration.**
- `CLProvider` implements the game's `create_visual` contract (`traveler`, `animal:<s>`,
  `fish_school:<s>`) and chains a fallback provider.
- `CLFieldProvider` is a drop-in subclass of `VLFieldProvider`.
- `CLHeroRoot` is a 1.7 m hero that cancels the host's roll.

**Demo, tests and docs.**
- `demo/cl_demo.tscn` is an independent demo scene with an iso camera and touch controls.
- `tests/cl_test_runner.gd` is the headless suite. `tests/cl_shot.gd` and `tests/cl_demo_shot.gd`
  render screenshots.
- `tools/cl_sandbox.sh` creates an isolated test project outside the repository.
- Docs: `README.md` (API, conventions, integration, performance), `LICENSES.md`,
  `docs/test_report.txt` and 12 screenshots in `docs/screenshots/`.

## 2. Not done yet

- **Real-device profiling (Android, Windows).** It needs hardware, and no FPS claims are made without it.
- **Game-side adoption.** Codex owns this. The steps are in README §6: provider line, skip the hero
  bob, call `do_action` for player actions, update `tests/visuals.gd:41`, and include the module in
  the export presets.
- **Wildlife AI.** Codex's task by the brief. The demo has only a non-AI choreography.
- **Nice to have:**
  - blending of upper-body actions with walking (needs an `AnimationTree` with bone filters);
  - more species (bear, owl, crab), seasonal fur, more headwear;
  - foot IK on slopes.

## 3. Changed files (all in `modules/character_library/`)

```
core/        character_library.gd  cl_anim.gd  cl_materials.gd  cl_mesh_builder.gd  cl_rig.gd
shaders/     cl_body.gdshader  cl_fish_school.gdshader
humanoid/    cl_appearance.gd  cl_humanoid.gd  cl_humanoid_anims.gd
equipment/   cl_tools.gd
animals/     cl_quadruped.gd  cl_bird.gd  cl_fish.gd
nodes/       cl_actor.gd  cl_character.gd  cl_animal.gd  cl_fish_school.gd
integration/ cl_provider.gd  cl_field_provider.gd  cl_hero_root.gd
demo/        cl_demo.gd  cl_demo.tscn
tests/       cl_test_runner.gd  cl_shot.gd  cl_demo_shot.gd
tools/       cl_sandbox.sh
docs/        .gdignore  test_report.txt  screenshots/*.jpg (12)
README.md  LICENSES.md  PROGRESS.md
```

Godot also generates a `*.gd.uid` file next to each script, and those are committed.

## 4. Real test results (2026-12-21, Linux container, no GPU)

The full output is in `docs/test_report.txt`.

**Headless suite** (`tests/cl_test_runner.gd`): **5865 checks, 0 failures** on Godot **4.7.2**,
**4.8** and **4.5.1**. It covers:
- meshes: skin validity, determinism, LOD order, triangle budgets, ground contact;
- clips: every track targets a bone, no bone goes below ground in any clip;
- node behaviour: locomotion switching, actions, tools, events, chained clips, shared meshes and material;
- the fish school;
- the provider contract, including `CLFieldProvider` with the visual library present.

**Renders.**
- All screenshots were rendered on Compatibility (llvmpipe). Mobile/Vulkan (lavapipe) also renders
  correctly with no shader errors.

**Game integration.**
- A temporary copy of `origin/codex/integration-0.3.0` at `12ecec1` was run with `CLFieldProvider`.
  `scripts/test.sh` passed every suite: 29 + 93 + 39 + 12 + 41 + 31 + 20 checks, 0 failures.
- The one exception is `visuals.gd`: 4 of its 42 checks fail on `scene.hero is MeshInstance3D`,
  which expects the old FieldKit hero. That failure is expected.
- `tests/capture.gd` rendered the game with the new hero (`docs/screenshots/cl_in_game.jpg`).

**Measurements** (software rendering, for comparison only, **not device FPS**):

| Scene | Draw calls | Primitives |
|---|---|---|
| Demo overview | 175 | 61k |
| Demo close-up | 85 | 41k |
| 11 characters (lineup) | 48 | 52k |

Static memory is 53.8 MiB with the demo running.

**Bugs found by the tests and fixed:**
- Tube bone bindings were applied per segment, so joints tore apart: elbows and knees bent only
  halfway, and animal legs detached in the gallop.
- LOD visibility margins acted as hysteresis and could hide every LOD at a boundary (foxes vanished).
- The Compatibility renderer multiplies MultiMesh vertex colour by the instance colour, so the fish
  schools rendered black.
- The hero was 1.64 m instead of 1.70 m. It is now normalised by the real mesh height.
- Animation events were delivered deferred. They are now immediate.

## 5. Known issues

- Deer sleeping pose: the hind legs stretch backwards rather than folding under the body.
- Actions are full-body clips, so the character cannot chop while walking. Moving cancels the action.
- The game's own hero bob doubles the walking bounce until the one-line change in README §6.1 is made.
- Bird flight altitude, fish depth and the animals' route-finding belong to the game.
  The demo's wandering is choreography only.
- The test scene's lighting is not the game's. Colours in `cl_*` sheets look a little more saturated
  than in-game (compare `cl_in_game.jpg`).
- No real-device performance numbers yet.

## 6. Next subtask

1. Profile the demo and the game with `CLFieldProvider` on a mid-range Android phone (Compatibility).
   Then tune `CLCharacter.LOD_RANGES`, `species_info().lod_ranges`, `anim_*_distance` and the wildlife count.
2. Help Codex adopt the hero (README §6 steps 1 to 5) and wire the player actions to `do_action`.
3. Optional: an upper-body action layer (`AnimationTree` with a bone filter from `spine` up), a deer
   sleep pose fix, and more species.

## 7. How to continue (Codex or Claude)

1. `git fetch origin claude/character-library && git checkout claude/character-library`.
2. Install Godot 4.7.2 (the game's pinned version), then run
   `GODOT=<godot> modules/character_library/tools/cl_sandbox.sh /tmp/cl_sb test`.
   It must print `5865 checks, 0 failures` (the count grows as checks are added).
3. Visual check: `xvfb-run -a env GODOT=<godot> modules/character_library/tools/cl_sandbox.sh /tmp/cl_sb shots`.
   The shots go to `/tmp/cl_sb/shots`.
4. To add a species, add an entry to `SPECIES` in `animals/cl_quadruped.gd`, `cl_bird.gd` or
   `cl_fish.gd` (parameters plus palettes). The facade, nodes, provider and tests pick it up automatically.
5. To add a character clip, add it to `CLHumanoidAnims.CLIPS` and to the `match` in `_clip_for()`.
   The bone conventions are in the header of `humanoid/cl_humanoid_anims.gd` and in README §5.
6. Keep all files inside `modules/character_library/`. Commit small steps, push to `claude/character-library`,
   and update this file (sections 1 to 6) with real test output.
