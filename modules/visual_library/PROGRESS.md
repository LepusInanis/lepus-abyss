# Visual library progress: Lepus: Abyss (TASK-ART-001 / ART-002)

- **Owner:** Claude, working in parallel with Codex.
- **Branch:** `claude/adoring-goldberg-6mcs5d`, based on `main` at `2adde49`.
- **Scope:** every tracked file is in `modules/visual_library/`. Nothing else in the repository was changed.
- **Last updated:** 2026-12-21, checkpoint 4.

> **Publishing status:** `git push` to `origin` fails with **HTTP 403**: "Claude doesn't have GitHub
> access to LepusInanis/lepus-abyss". `git fetch` works. All work is in **local commits** on the
> branch. To publish it, the repository owner must grant the Claude GitHub App access to the repository (or
> reconnect GitHub in claude.ai settings), and then run `git push -u origin claude/adoring-goldberg-6mcs5d`
> from a session that holds these commits. No pull request could be opened while the branch is unpublished.

## 1. Completed

**TASK-ART-001: Natural environment.** Each item is procedural and seed-deterministic, with variants and LODs.
- Trees: oak, fruit, pine, birch, palm, dead, abyss and giant mushroom. Sizes are seeded.
- Bushes (round, berry, flowering), fern, three grass types, five flower types, three mushroom types, reeds, cactus and lily pad.
- Rocks (boulder, small, slab, spire), a crystal cluster and seven ore deposits:
  copper, iron, gold, silver, coal, crystal and abyssite. The nuggets are readable and carry no moss.
- Fallen log, stump with shelf fungus, branch pile, driftwood, seashells and bones.
- Ground material with grass, soil, sand, stone, snow and an Abyss layer, plus slope cliffs, wetness and snow cover.
  Single-layer surface materials are also available.
- Water: high quality (depth tint, foam, ripples, rain rings) and an opaque fallback.
- Eight biome palettes (meadow, forest, autumn, beach, desert, tundra, swamp, abyss), with Lepus
  ink, bone and violet accents.

**TASK-ART-002: Building and atmosphere.**
- Wood and stone walls, each as plain, window and door variants. The wall height is set with `opts.height`.
- Wood and stone floors.
- Roofs: thatch and shingle slopes, ridge pieces, single-tile hip roofs and wood gables.
- Doors, windows with shutters, fences, fence posts, a gate, stairs and pillars.
- Campfire with animated flame cards, embers and a flickering light, plus torches.
- Lantern post and hanging lantern, both with a violet option.
- Chest with an openable lid, workbench, lean-to shelter, crate, barrel, bedroll and a Lepus banner.
- Vegetation motion: shader wind with sway and flutter, grass push by an interactor, and grass fade by distance.
- Atmosphere (sky, sun and moon, day-night cycle, depth fog for isometric cameras).
- Weather: rain, storm with lightning, snow and fog, with wetness and snow accumulation on every material.
- Standalone demo island (`demo/vl_demo.tscn`) with an isometric camera and UI for view, quality, weather and time.
  The demo label shows measured statistics.

**Optimisation.**
- Shared materials per biome, vertex colours instead of textures, and one shared noise texture.
- `VLScatter` builds chunked MultiMesh with LOD visibility ranges.
- Four quality tiers that scale density, LOD distances, number of variants, shadows, water, particles, fog, glow and SSAO.
- `lod_camera_offset` handles orthographic cameras. Triangle budgets are enforced by tests.

**Integration.**
- `integration/vl_field_provider.gd` (`VLFieldProvider`) implements the game's `create_visual(kind, style)`
  provider contract from the game branch's `docs/ARCHITECTURE.md`. It covers `tree`, `stone`, `camp`, building pieces,
  `chest`, `bench`, `fire` and `crystal`. It returns `null` for `traveler`, so FieldKit is used for it.

**Documentation and tools.**
- `README.md`: API, asset catalogue, conventions, integration guide and performance notes.
- `LICENSES.md`: no third-party material.
- `docs/screenshots/`: 23 images.
- `docs/test_report.txt`: the triangle table.
- `tools/vl_sandbox.sh`: isolated test project.

## 2. Not done yet

- **No measurement on real devices** (Android or Windows). No FPS is claimed anywhere.
- The game owner still has to wire the provider: one line in `main.gd`, plus removing the export exclusion. See README section 6.
- Missing art for other dimensions and dungeons: cave walls, dungeon tiles, underwater coral and kelp, and island-specific props.
- Missing interior props: bed, table, chair, shelves and storage racks. No furnace, anvil or other crafting stations beyond the workbench.
- No farm crops or fishing visuals. The game has its own for now.
- Roof corner pieces for multi-tile hip roofs. Only single-tile pyramids and straight slopes exist.
- Volumetric god rays and screen-space rain streaks for ULTRA.
- Impostor or billboard LOD for very distant trees. The lowest LOD is currently 20 to 140 triangles.

## 3. Changed files (all in `modules/visual_library/`)

```
README.md  PROGRESS.md  LICENSES.md
core/        visual_library.gd vl_mesh_builder.gd vl_icosphere.gd vl_palette.gd vl_materials.gd vl_quality.gd
generators/  vl_gen_trees.gd vl_gen_plants.gd vl_gen_rocks.gd vl_gen_nature.gd vl_gen_build.gd vl_gen_props.gd
shaders/     vl_common.gdshaderinc vl_foliage_common.gdshaderinc vl_water_common.gdshaderinc
             vl_prop / vl_foliage / vl_leaf / vl_grass / vl_glow / vl_terrain / vl_water / vl_water_simple / vl_fire .gdshader
nodes/       vl_scatter.gd vl_atmosphere.gd vl_weather.gd vl_fire_fx.gd vl_flicker_light.gd
integration/ vl_field_provider.gd
demo/        vl_demo.tscn vl_demo.gd vl_iso_camera.gd
tests/       vl_test_runner.gd vl_demo_shot.gd vl_gallery_shot.gd
tools/       vl_sandbox.sh
docs/        .gdignore test_report.txt screenshots/*.jpg (23)
*.uid        Godot 4.4+ resource ids for the scripts and shaders above
```

Commits on the branch, oldest first:
- `3e8d17a`: core, shaders, 78 generators and tests.
- `d2bb31f`: atmosphere, weather, scatter, demo and gallery.
- `5464e3e`: mountain, quality variants and cover tuning.
- `c3a7472`: sRGB vertex colours on Forward+ and Mobile.
- `8ef3af2`: provider, hip roofs, wall height and grounded rocks.
- Checkpoint 4: documentation, licences, sandbox tool and test report.

## 4. Real test results (2026-12-20/21, Linux container, no GPU)

| Test | Result |
|---|---|
| `tests/vl_test_runner.gd`, Godot **4.7.2** (game's pinned version, sha512 verified) | **4813 checks, 0 failures**, 1.6 s |
| same, Godot **4.8** stable | 4813 checks, 0 failures |
| same, Godot **4.5.1** stable | 4813 checks, 0 failures |
| Render, Compatibility (OpenGL 3, Mesa llvmpipe under xvfb) | demo, galleries, weather and day/night shots rendered with no shader errors |
| Render, Mobile (Vulkan via lavapipe) | camp and abyss rendered with no shader errors. Colours match Compatibility after the sRGB fix. |
| Game branch `codex/abyss-first-world` @ `7f734cd` + library + provider, Godot 4.7.2, `scripts/test.sh` | 23 + 93 + 12 + 22 checks, **0 failures**, no `ERROR`/`SCRIPT ERROR` in the import log (same as the baseline without the library) |
| Game `tests/capture.gd` with the provider | 13 screens rendered. Trees, rocks, walls, windows, doors, camp and fire all appear (`docs/screenshots/game_*.jpg`). |

The checks cover these areas:
- Determinism, non-empty geometry, materials and NaN-free bounding boxes for every asset, variant, LOD and biome.
- LOD monotonicity, triangle budgets and ground contact.
- Palettes, `create()` nodes, parts, attachments and cache, collision hints and material globals.
- The provider contract: sizes, identity root, no collisions or FX on static kinds, and determinism.

**Draw-call measurements** come from the demo on the software renderer at 1600×900. They are relative only and are not device benchmarks:

| View | LOW | MEDIUM | HIGH |
|---|---|---|---|
| island overview | 297 draw calls / 73k primitives | 613 / 233k | 989 / 367k |
| camp | 169 / 45k | – | 556 / 237k |
| camp at night | 154 / 44k | – | 508 / 219k |

In the game's settlement capture on the software renderer, FieldKit took 47.0 ms per frame and the library provider 50.8 ms.
Godot RAM was 45.2 MiB with FieldKit and 51.1 MiB with the provider. Both runs had the same 248 objects.

## 5. Known issues

1. **Push blocked (HTTP 403).** See the note at the top.
2. Performance has only been measured with software rendering. A real Android test is required, using
   the game's in-game diagnostics overlay with a fixed seed.
3. At HIGH, the whole-island overview reaches about 990 draw calls, and it needs LOW or MEDIUM on phones.
   The game's camera shows far less than that.
   If needed, the next step is to merge static building pieces per chunk.
4. Viewed from straight above, the demo mountain reads mostly white. The rock band helps, but a
   cliff or rock-face asset would be better.
5. At full snow, conifers become almost entirely white.
6. The birch canopy reads as stacked spheres. It could be replaced by drooping leaf clusters.
7. In the game camera, full-canopy trees normalised to 3.8 m can hide the player behind them.
   The game could fade or shrink trees near the hero, as it already does for its own trees.
8. `VLQuality.level` and `VLMaterials` globals (wind, wetness, snow) are static, process-wide state.
9. The `terrain_patch` asset is a demo heightfield. Real terrain belongs to the game, which uses
   the terrain material from section 3 of the README.

## 6. Next subtask

**ART-003 candidates, in priority order:**
1. Validate on an Android device (Compatibility renderer) and tune the LOW and MEDIUM tiers.
2. Interior and crafting props: bed, table, chair, shelf, furnace, anvil and loom. Register them in the provider when the game adds those kinds.
3. Cave and dungeon kit: cave wall, floor, stalagmites, glowing fungi, dungeon tiles, doors and torches. Then
   underwater and coast: coral, kelp, shells and docks.
4. Multi-tile roof corner pieces, and per-chunk merging of static building meshes.

## 7. How to continue (Codex or Claude)

1. Do not rely on chat history. Read this file and `README.md`.
2. Check the state: `git fetch origin && git status && git log --oneline -8`. Work only inside `modules/visual_library/`.
3. Run the tests in an isolated sandbox outside the repository:
   `GODOT=<godot 4.7.2> modules/visual_library/tools/vl_sandbox.sh /tmp/vl_sb test`. The run must end with `failures: 0`.
4. To see the results, run `xvfb-run -a modules/visual_library/tools/vl_sandbox.sh /tmp/vl_sb shots 1`
   (and `gallery`). The images go to `/tmp/vl_sb/shots`.
5. To add an asset:
   - Write a generator `static func my_asset(b, rng, pal, lod, opts)` in the right `generators/` file.
   - Register it with `_reg()` in `core/visual_library.gd`, giving the category, variants, LOD distances, radius, height, collision hint and shadow class.
   - Run the tests. Budget, determinism and ground contact are checked automatically.
6. Godot writes `.uid` files for new scripts during `--import`. Commit them. Never commit
   `.import` files or the `.godot/` folder.
7. **Codex: game integration.** Follow README section 6: one provider line in `main.gd`, then remove
   `modules/visual_library/*` from both export presets' `exclude_filter`.
8. After every subtask: run the tests, commit, try the push, and update sections 1–6 of this file.
