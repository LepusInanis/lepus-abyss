# Visual benchmark — PROGRESS (TASK-ART-006)

Branch `claude/visual-benchmark`, based on `claude/ocean-library` (PR #7). All files are in
`modules/visual_benchmark/`, plus `.github/workflows/visual-benchmark.yml` (added with the owner's
permission, only for the benchmark). The libraries, Codex systems, `project.godot`, README and
AGENTS.md are unchanged.

## 1. Status: complete, ready for review — PR #8 into `claude/ocean-library` (stacked on #7)

## 2. Done
- Standalone benchmark project assembled by `tools/vb_assemble.sh` (own project.godot, export
  presets, package id `org.lepusinanis.abyss.benchmark`, own user data folder).
- Touch menu: 4 demo scenes, LOW / MEDIUM / HIGH / ULTRA, quick (2 min) and extended (10 min)
  tests, only-selected-preset option, VSync switch, saved results, Android back gesture.
- Live overlay: FPS now / avg / min / 1% low, frame time, P95, P99, max, static and video memory,
  draw calls, triangles, objects drawn, nodes, objects, renderer, driver, GPU, resolutions.
- Camera routes for all four demos (7 / 4 / 9 / 8 stops), using only the demos' public API.
- Runner: 16 segments (scene × preset), cache clearing, warm-up, measurement, stop-switch frames
  reported separately; JSON + text reports, clipboard copy, export to Documents, open folder.
- Command line automation (`--vb-run`, `--vb-scenes`, `--vb-presets`, `--vb-scale`, `--vb-out`,
  `--vb-quit`).
- Android / Windows export presets (no secrets), APK export + check script.
- CI: `.github/workflows/visual-benchmark.yml` builds the APK on every push to
  `claude/visual-benchmark` (free `ubuntu-24.04` runner) and uploads it as an artifact (7 days).
- Tests (`tests/vb_test_runner.gd`), UI screenshot script, README, LICENSES, 8 screenshots,
  sample reports.

## 3. Not done / open
- Manual "Run workflow" (Android / Windows / Tests) appears only once the workflow is on the default
  branch; until then builds run on push to the branch.
- Stable signing needs three repository secrets (README, "Signing and updates"); without them every
  build has a different signature and cannot be installed over the previous one.
- No measurements on a real Android phone or Windows PC yet.

## 4. Files
`core/` (vb_stats, vb_presets, vb_scenes, vb_runner, vb_report), `ui/` (vb_main.gd, vb_main.tscn,
vb_overlay.gd), `export/` (project.godot.in, export_presets.cfg.in, icon.svg, godot.sha512),
`tools/` (vb_assemble.sh, vb_export_android.sh), `.github/workflows/visual-benchmark.yml`, `tests/`
(vb_test_runner.gd, vb_ui_shot.gd), `docs/` (screenshots, sample reports, .gdignore), README.md,
LICENSES.md, PROGRESS.md.

## 5. Real test results (2026-12-21, cloud container, no GPU)
- `tests/vb_test_runner.gd`: 178 checks, 0 failures on Godot 4.7.2, 4.8 and 4.5.1 (headless);
  after moving the workflow out of the module: 176 checks, 0 failures on 4.7.2.
- CI run 50803877237 (push, commit 0a8d9c6): success. APK verified with apksigner (v2 + v3),
  package `org.lepusinanis.abyss.benchmark` 0.1.0 (code 1), no INTERNET permission; artifact
  `lepus-abyss-benchmark-Android-2` (58 MB). First run failed only because the SDK folder was missing
  (fixed). Signed with a disposable key (no secrets set).
- Full quick test under xvfb (Mesa llvmpipe, Compatibility, 1280x720): all 16 segments ran,
  ~114 s measured + ~12 s scene loading, JSON + text saved (`docs/sample_quick_run_software_renderer.*`).
  These FPS values are from a software renderer and say nothing about real devices.
- `--export-pack` with both presets works; the exported Android pack ran a scaled quick test
  (16 segments) from an empty folder and wrote into its own user folder `LepusAbyssVisualBenchmark`.
- Not run: Windows exe build (manual target), installation on a real phone.

## 6. Known issues
- In short segments (fewer than 200 frames) 1% low equals min FPS by definition.
- Documents export on Android is untested on a device; the app falls back to clipboard copy.
- Nature & Building at ULTRA is by far the heaviest scene (2750 draw calls in the software run).

## 7. Continue here (Codex or Claude)
1. `tools/vb_assemble.sh /tmp/vbb && godot --headless --path /tmp/vbb --import`, then the test
   runner (README section 5). Never point the benchmark at the game's project folder.
2. Next subtask: optionally add the signing secrets, download the APK artifact from the latest
   "Visual Benchmark" run of the branch, install it next to the game, run the
   quick and extended tests on a phone, and commit the reports under `docs/` (rename to the device).
3. Use the reports to tune the libraries' LOW / MEDIUM tiers (each library's `*Quality.SETTINGS`).
4. Rules: files only in `modules/visual_benchmark/`; commit + push after each subtask; update this file.
