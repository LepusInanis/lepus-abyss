# Lepus: Abyss Visual Benchmark

A standalone graphics test app for the four Lepus: Abyss visual libraries (TASK-ART-006). It opens
each library's demo with a live diagnostics overlay, switches the LOW / MEDIUM / HIGH / ULTRA
presets, and runs automatic camera-route tests over every scene and preset. Results are saved as
JSON and text, and can be copied or exported.

The benchmark is its **own Godot project, assembled into a separate build folder**. It has its own
package id `org.lepusinanis.abyss.benchmark`, app name and user data folder, so it never replaces
the game and cannot read the game's saves. The game's `project.godot`, export presets, workflows
and the libraries themselves are not changed.

![Menu](docs/screenshots/menu.jpg)

## 1. Features

- **Menu (touch first)**: four demo scenes, preset selector, quick and extended test,
  "only the selected preset", VSync switch, saved results. Buttons are at least 64 px tall at the
  1280x720 base size and scale with the screen. The Android back gesture stops a run, leaves a demo,
  or quits from the menu.
- **Demo scenes**:
  | Scene | Library | Demo |
  |---|---|---|
  | Nature & Building | `modules/visual_library` | `demo/vl_demo.tscn` |
  | Characters & Wildlife | `modules/character_library` | `demo/cl_demo.tscn` |
  | Caves & Ruins | `modules/underground_library` | `demo/ul_demo.tscn` |
  | Oceans & Islands | `modules/ocean_library` | `demo/ol_demo.tscn` |
- **Presets**: one switch sets `VLQuality`, `ULQuality` and `OLQuality` to the same tier. The
  character library has no tier table of its own; its demo gets the visual-library tier
  (environment) and an LOD distance scale of 0.6 / 0.85 / 1.0 / 1.4. Changing the preset rebuilds
  the open demo, so densities and LODs follow it.
- **Live overlay** (tap it to switch between compact and full):
  current FPS (last 0.25 s), average, minimum and 1% low FPS (since the scene or preset changed),
  frame time, P95 and P99 frame time (last 600 frames), max frame, Godot static memory, video
  memory, draw calls, triangles, objects drawn, nodes and objects, renderer and driver, GPU,
  render and window resolution. In a demo, **Auto route** plays the scene's camera route, and
  **Demo UI** shows the demo's own HUD and buttons.
- **Automatic tests**: for every scene and preset (16 segments), the runner loads the demo (library
  caches cleared first), warms up, then measures while the camera follows the route.
  | Test | Per segment | 16 segments | Route |
  |---|---|---|---|
  | Quick | 1 s warm-up + 6.5 s measured | 2 min | first 2 stops of each route |
  | Extended | 3 s warm-up + 34.5 s measured | 10 min | all stops (4–9 per scene) |

  Loading the scenes comes on top: about 12 s in the software-rendered test run.
- **Results**: `user://results/benchmark_<mode>_<date>.json` and `.txt`. The results screen
  can copy text or JSON to the clipboard, export both files to `Documents/LepusAbyssBenchmark`
  where the platform allows it, and open the folder on desktop. The latest saved result can be
  opened again from the menu.

### Report contents
Per segment: frames, seconds, `fps_avg`, `fps_min`, `fps_1pct_low`, `frame_ms_avg / p50 / p95 / p99 / max`,
`draw_calls_avg / max`, `triangles_avg / max`, `rendered_objects_avg`, `nodes_peak`,
`memory_static_mb_peak`, `video_memory_mb_peak`, `load_ms`, `stop_switches`,
`stop_switch_ms_max`, and the route. The report also has system information: Godot version, OS,
model, CPU, GPU, graphics API, renderer, driver, screen, window and render resolution, refresh
rate, VSync, `max_fps` and whether it is a debug build.

Definitions are also written into every JSON report:
- avg FPS = frames / measured time; min FPS = 1 / longest frame;
- 1% low = frames / time of the slowest 1% of frames (at least one frame, so with fewer than
  200 frames it equals min FPS);
- P95 / P99 = nearest-rank percentiles of the frame time.
- The 3 frames after the route jumps to another place (zone switch, dive) are excluded and reported
  separately as `stop_switch_ms_max`. Without this, one hitch in a short quick-test segment
  would dominate P99 and 1% low.
- Godot static memory is only available in debug builds; release builds report `null`, not 0.

**Not measured, because the engine API does not expose it:** device temperature, power draw, battery
level, CPU and GPU clock speed, and GPU utilisation. The report lists them under `not_available`;
no value is estimated.

![Overlay in the ocean demo](docs/screenshots/demo_ocean_route.jpg)

## 2. Building and running

### Assemble the standalone project
```
modules/visual_benchmark/tools/vb_assemble.sh /tmp/vbb     # copies the 5 modules + project files
godot --headless --path /tmp/vbb --import
godot --path /tmp/vbb                                      # run the app (desktop)
```
`vb_assemble.sh` writes `project.godot` and `export_presets.cfg` from `export/*.in`. It copies
`visual_library`, `character_library`, `underground_library`, `ocean_library` and `visual_benchmark`
without their `docs/`, and refuses to write inside `modules/`.

### Command line (automation, desktop / CI)
```
godot --path /tmp/vbb -- --vb-run=quick --vb-quit --vb-out=/tmp/results
  --vb-run=quick|extended   start a run at once
  --vb-scenes=nature,characters,caves,ocean
  --vb-presets=0,1,2,3      0 LOW, 1 MEDIUM, 2 HIGH, 3 ULTRA
  --vb-preset=2             menu preset at start
  --vb-scale=1.0            scales all durations (tests use 0.02)
  --vb-out=<dir>            extra copy of the report
  --vb-quit                 quit when done (the text report is also printed to stdout)
```

### Android APK (debug)
Requirements: the Godot 4.7.2 export templates, JDK 17 or newer, and Android SDK build-tools.
```
modules/visual_benchmark/tools/vb_assemble.sh /tmp/vbb
godot --headless --path /tmp/vbb --import
ANDROID_HOME=... JAVA_HOME=... GODOT=godot modules/visual_benchmark/tools/vb_export_android.sh /tmp/vbb
# -> /tmp/vbb/build/lepus-abyss-benchmark-debug.apk
```
The script uses a throw-away Godot config folder. Godot signs the APK with a disposable debug key
created on the build machine. The script then checks the signature, the package id
`org.lepusinanis.abyss.benchmark` and that the APK has no INTERNET permission. **No keystore,
password or signing secret is stored in the repository.** A release build would need a release
key kept outside the repository (CI secrets); it is not part of this task.

Preset `Android Benchmark`: arm64-v8a + armeabi-v7a, immersive mode, sensor landscape,
Compatibility renderer, no permissions. `Windows Benchmark`: x86_64 with an embedded pck.
Both presets exclude `tests/`, `docs/` and `tools/`.

### GitHub Actions artifacts
`.github/workflows/visual-benchmark.yml` (the only workflow change, made with the owner's permission):
- **Triggers**: every push to `claude/visual-benchmark` that touches `modules/**` or the workflow
  builds the Android APK. *Run workflow* (Android / Windows / Tests) works once the workflow is on
  the default branch.
- **Runner**: free GitHub-hosted `ubuntu-24.04`. Godot 4.7.2 and its export templates are checked by
  SHA-512 (`export/godot.sha512`), the Android build-tools by SHA-256. Pinned action commits.
- **Artifact** `lepus-abyss-benchmark-Android-<run>`, kept 7 days:
  `lepus-abyss-benchmark-debug.apk`, `signing.txt` (certificate SHA-256 fingerprint) and
  `SHA256SUMS.txt`. Download it from the run page → Artifacts (a GitHub login is needed). No release.
- **Signing and updates**:
  - Without secrets, Godot creates a **disposable debug key on every run**. Each APK has another
    signature, so Android refuses to install it over the previous one. Uninstall the old benchmark
    first; its saved results are deleted with it, so copy or export them before.
  - For updates that keep the data, add three repository secrets: `BENCHMARK_DEBUG_KEYSTORE_BASE64`
    (base64 of a debug keystore), `BENCHMARK_DEBUG_KEYSTORE_USER` (alias) and
    `BENCHMARK_DEBUG_KEYSTORE_PASSWORD`. The workflow then signs every build with that key.
    `signing.txt` shows which key was used. Create the key locally, for example:
    `keytool -genkeypair -keystore bench.keystore -alias benchdebug -keyalg RSA -keysize 2048 -validity 10000 -storepass <pw> -keypass <pw> -dname "CN=Lepus Benchmark Debug"`,
    then `base64 -w0 bench.keystore`. Never commit the keystore.
- The benchmark tests run with target *Tests*; APK builds skip them.

## 3. Files

| Path | Content |
|---|---|
| `core/vb_stats.gd` | `VBStats`: frame-time statistics (avg, min, 1% low, percentiles) |
| `core/vb_presets.gd` | `VBPresets`: one preset switch for all libraries |
| `core/vb_scenes.gd` | `VBScenes`: demo registry, preparation, camera routes |
| `core/vb_runner.gd` | `VBRunner`: automatic runs (segments, warm-up, measurement) |
| `core/vb_report.gd` | `VBReport`: system info, JSON / text, save, export |
| `ui/vb_main.gd`, `ui/vb_main.tscn` | `VBMain`: menu, demo bar, run screen, results |
| `ui/vb_overlay.gd` | `VBOverlay`: live diagnostics |
| `export/` | `project.godot.in`, `export_presets.cfg.in`, `icon.svg`, `godot.sha512` |
| `tools/vb_assemble.sh`, `tools/vb_export_android.sh` | build scripts |
| `.github/workflows/visual-benchmark.yml` | CI build of the APK (outside the module, by permission) |
| `tests/vb_test_runner.gd` | headless tests; `tests/vb_ui_shot.gd`: UI screenshots |
| `docs/` | screenshots, sample reports from the software-rendered test run |

## 4. Adding a scene

Add an entry to `VBScenes.SCENES` (`id`, `title`, `library`, `path`, `stops`). Then teach
`VBScenes.enter_stop` and `VBScenes.drive` how to move that demo's camera, using its public
functions only. If the demo picks its own quality tier in `_ready`, `VBScenes.after_ready`
re-applies the preset. The tests check every stop of every route.

## 5. Testing

```
modules/visual_benchmark/tools/vb_assemble.sh /tmp/vbb && godot --headless --path /tmp/vbb --import
godot --headless --path /tmp/vbb --script res://modules/visual_benchmark/tests/vb_test_runner.gd
xvfb-run -a godot --path /tmp/vbb --rendering-driver opengl3 --resolution 1280x720 \
  --script res://modules/visual_benchmark/tests/vb_ui_shot.gd -- /tmp/vb_shots 2
```
The tests (176 checks) cover:
- the statistics maths against hand-computed values;
- the report format, JSON round trip, and that no invented temperature, power or battery values appear;
- the scene registry and the 2-minute and 10-minute timing;
- presets reaching all libraries, and being kept after the demos' own `_ready`;
- every stop of every route against each demo's state;
- export templates: package id, no internet permission, empty keystore fields, own user folder;
- the APK check script;
- the menu controls and touch sizes, an interactive demo with Auto route, and a short automatic run.

Results: see `PROGRESS.md`.

## 6. Known limitations

- FPS numbers in `docs/sample_*` come from a container without a GPU (Mesa llvmpipe). They only
  show that the tool works; they say nothing about phones or PCs.
- APKs from the workflow without the signing secrets cannot be installed over each other (see
  "Signing and updates").
- Exporting to `Documents` depends on Android storage rules; when it is refused, the app says so,
  and Copy text / Copy JSON still work.
- Android may force VSync, so FPS can be capped at the display refresh rate. The report records the
  VSync mode.
- Static memory grows slightly across segments (scripts and shaders stay loaded); mesh caches are
  cleared between segments.
- The demos' own HUD and touch buttons are hidden during automatic runs; in interactive mode
  **Demo UI** shows them.
