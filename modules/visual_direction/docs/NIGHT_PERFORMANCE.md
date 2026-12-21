# Night performance

## 0. TASK-ART-011: the "no moonlight" drop and crash of v3

**Owner's report (Pixel 10 Pro XL, v3):** a normal ULTRA night shows 60 FPS, but "checking the
graphics without moonlight" the frame rate falls again and the app closes.

**Which test step it was.** «Ночной тест», step 3 «без теней луны» = `{"sun_shadow": false}`: the
only v3 step that took moon work away. The auto safe mode used the same switch as its last step,
so it could also trigger it.

**What the sandbox shows** (llvmpipe, ULTRA with mobile caps, driver shader cache off; ratios only,
**not** phone numbers; `tests/vd_warm_probe.gd`, data in `docs/perf_transitions_*.json`):

| Same scene, night B | first frame, cold (as v3) | first frame, warmed (now) | steady | draw calls |
|---|---|---|---|---|
| moon with shadows (normal) | 217 ms | 232 ms | ~210 ms | 273 |
| **moon shadows off** | **3396 ms** | 385 ms | 84 ms | 106 |
| moon hidden | 2629 ms | 125 ms | ~100 ms | 106 |
| no point lights | 1509 ms | 237 ms | ~190 ms | 273 |
| 3D scale 0.75 | 4281 ms | 521 ms | ~170 ms | 273 |
| world at app start | 7473 ms | 774 ms | ~180 ms | 258 |

* The state without moon shadows is **cheaper** than the normal night, uses the same memory, and
  the second switch to it is instant. So it is not light count, load, memory or a leak.
* Dumping every GL program the driver compiles gives the reason: that switch builds **13 new
  programs in one frame** (0 on repeating it). With shadows the Compatibility renderer draws the
  moon in a pass of its own; without them the moon moves into the base pass and every material
  needs another program. Dusk had the same problem with fog (+16 programs), glow +18.
* 30 mixed switches (B / C / auto x day / evening / night x shadows on / off): nodes, resources
  and video memory unchanged on all presets.

**Conclusion.** Proven in the sandbox: v3 compiled a whole set of shader programs inside one frame
at this switch. **Not proven for the phone:** that this stall (or the driver failing under it) is
what closed the app. It matches the report (only at the switch, only that mode), and the new log
can confirm or refute it: look for `stall` after `overrides ... без теней луны`.

**Fix**

| Change | File |
|---|---|
| **VDShaderWarmup**: compiles each material x light-state combination in a 32 px offscreen view, one per frame, behind a cover «Подготовка графики», before the state is used: at start, on a preset change, before each diagnostic or safe-mode step. 44 combinations on HIGH / ULTRA, 38 MEDIUM, 17 LOW; done once per app run. Game Core can call it per biome / town / dungeon. | `core/vd_shader_warmup.gd` |
| Fog is on by day too (density 0) from MEDIUM up: dusk needs no new programs (16 -> 0). | `world/vd_location.gd` |
| Safe mode reacts to a rate that stays low (12+ slow frames over 3 s), not to one long frame, first shortens moon shadows, and turns them off only last, after a warm-up. It is a protection, not the fix. | `app/vd_preview.gd` |
| Session log: every frame over 700 ms is a `stall` event with what it followed; `warmup` before / after; the last abnormal session stays in `session_crash.json` over later normal starts and is part of «Экспорт». | `app/vd_session_log.gd`, `app/vd_diagnostics.gd` |
| «Ночной тест»: separates the worst frame of the *switch* from the steady frame; adds moon hidden, 12 shadow flips, 4 day cycles, a 45 s night; each result is logged at once. «Повторить v3» makes the old switch without a warm-up. | `app/vd_night_test.gd` |

---

## TASK-ART-010 priority fix (Visual Preview v3)

**Owner's report (Pixel 10 Pro XL, Visual Preview v2):** day HIGH and ULTRA run normally; in the
evening and at night the frame rate falls to about 5 FPS and then the app closes.

What follows separates **what was measured** (sandbox: Linux, Godot 4.7.2, Compatibility
renderer on llvmpipe, a CPU rasterizer: only the ratios between variants mean anything, the
absolute times are not phone numbers) from **what is a hypothesis** about the phone. The cause
on the phone is **not proven**: the phone itself has to confirm it. v3 ships the fix and a
diagnostic mode for that.

## 1. What differs between day and night in v2

| Night-only in v2 | Where |
|---|---|
| Post **glow** (`Environment.glow_enabled`) — day glow 0, evening 0.25–0.55, night 0.5–1.0, so it was *only* on in the evening and at night | `vd_location.gd` `_apply_look`, `vd_style.gd` LIGHT |
| Up to 6 (HIGH) / 8 (ULTRA on mobile) **OmniLight3D** visible, energy ×1.6 and range ×1.3 at night | `_update_lights` |
| **Fog** (B night 0.01, C night 0.012) | `_apply_look` |
| Moon direction (yaw +35° / +30°) put more shadow casters into the sun's shadow frustum: draw calls 331 vs 256 by day on ULTRA | `vd_style.gd` night `sun_angle` |
| Sun shadows stay on at night (also by day) | `VDQuality.apply` |

## 2. Measurements (sandbox, `tests/vd_night_probe.gd`)

Same frame (hero, camera 21 m), one suspect switched off at a time; mean frame time over 16–24
frames. llvmpipe varies by about ±20 ms between runs.

**v2 code path, HIGH (desktop caps; the phone used the same glow and up to 8 lights):**

| Variant | ms | draw | texture memory |
|---|---|---|---|
| day | 187 | 221 | 23.2 MB |
| evening, everything on | 251 | 219 | 32.2 MB |
| evening, point lights off | 203 | | |
| evening, glow off | 214 | | 24.5 MB |
| evening, MSAA off | 141 | | 16.8 MB |
| evening, **MSAA + glow off** | **115** | | 7.9 MB |
| evening, sun shadow off | 136 | 102 | |
| night, everything on | 240 | 271 | 32.2 MB |
| night, **MSAA + glow off** | **155** | | 7.9 MB |
| night, sun shadow off | 143 | 102 | |
| night, day sun direction | 218 | 221 | |

Findings:

* **Glow switches the Compatibility renderer to intermediate buffers.** Enabling glow added
  ~9 MB of render textures at 1496×672, and with MSAA it adds a multisampled intermediate buffer
  that has to be resolved every frame. Turning on glow + MSAA together is the largest
  night-only cost in the sandbox. At the phone's ~1344×2992 (4× the pixels of the sandbox
  window) the same buffers are roughly 4× larger.
* **The render buffers stay allocated after the first evening.** In the sandbox the texture
  memory stays at 24.5 MB on "day again" instead of 23.2 MB, and video memory goes from 37.9 MB
  to 45.5 MB over a run of time changes; it does not keep growing after that.
* **No leak of nodes, resources or objects on time changes:** 60 look / time changes with blends
  leave nodes, resources and light nodes unchanged (also an automatic test now).
* Point lights cost ~10–20 % at night in the sandbox. On a phone GPU they are paid per pixel on
  every lit surface, including the alpha-tested grass, so they are likely more expensive there.
* Fog: within noise.

**Hypothesis for the phone (not proven):** the evening / night frame added a full-resolution
glow chain with an MSAA resolve, plus 6–8 per-pixel point lights over alpha-tested grass, to a
frame that was already at its limit on HIGH / ULTRA by day. The ~5 FPS and the later close are
consistent with GPU overload or a GPU memory or driver failure under that load, but a crash log
from the device is not available. The v3 night test and the session log are there to confirm or
refute this on the phone.

## 3. Fix in v3 (keeps the approved look)

| Change | File |
|---|---|
| **No post glow on mobile** on any preset. The glow look is kept by emissive materials, VDLightBudget halos and a small exposure lift (`exposure × (1 + 0.28 × look glow)`) when the policy removes glow. Desktop keeps glow. | `core/vd_quality.gd`, `world/vd_location.gd` |
| **VDLightBudget** — scalable light budget. Every source (windows, embers, abyss light; later forges, street lamps, crystals) gets a ground light pool and a camera-facing halo: **2 draw calls for any number of sources**, additive, unshaded, no post buffers. Only a few real OmniLight3D nodes are kept: mobile LOW 0 / MEDIUM 1 / HIGH 2 / ULTRA 3 (desktop 1 / 3 / 6 / 8). Every 0.3 s they move to the most visible sources around the hero, with a 0.17 s fade. Range is capped at 5.5 m on mobile and no longer grows at dusk. | `core/vd_light_budget.gd`, `shaders/vd_light_fake.gdshader` |
| Grass, flowers and reeds go on render layer 2, which mobile point lights skip (fewer per-pixel lights over alpha-tested blades). | `vd_location.gd` `_mm` |
| Moon direction turned so the shadow frustum holds what it holds by day (ULTRA night draw calls 333 → 268; day 258). | `core/vd_style.gd` |
| **Session log that survives a crash:** every 2 s a sample (FPS, P95, look, preset, lights, glow, MSAA, scale, memory, video / texture memory, draw calls, nodes, orphans, objects, resources). Risky changes are written as events at once. On the next start an unfinished log is reported as an abnormal end with the last state and event (toast + export). | `app/vd_session_log.gd` |
| **Auto safe mode:** after 3 s below 10 FPS (not during a rebuild or the night test, not on software renderers) the load steps down: 1) no point lights / glow, 2) + no MSAA, scale 0.75, 3) + no sun shadows. It is logged and shown in a toast, and can be reset in «Ночной тест». | `app/vd_preview.gd` |
| **«Ночной тест»** (menu): 8 steps × 7.5 s at night on the current preset: v3 as is → no point lights → no moon shadows → 3D scale 0.75 → no MSAA → 8 point lights (risky) → glow as in v2 (risky) → v2 glow + 8 lights (risky). FPS, mean / P95 frame time, draw calls and video memory per step go to `user://diagnostics/night_test-*.json/.txt` and the export. «Без рискованных» skips the last three. | `app/vd_night_test.gd` |

### After the fix (sandbox, mobile caps simulated with `--mobile`)

| Preset | day | evening | night | video memory over a run of time changes |
|---|---|---|---|---|
| HIGH | 213 ms | 204 ms | 200 ms | 37.9 → 37.9 MB |
| ULTRA | 221 ms | 223 ms | 235 ms (draw 333; after the moon change 268) | 38.5 → 38.5 MB |

In the sandbox evening and night now cost about the same as day; before the fix they cost
1.3–1.4× day. Whether the phone holds its day frame rate at night is what v3 has to show:
**no FPS figure is claimed for the device.**

## 4. What the owner can do on the phone

1. Install Visual Preview v3 and play in the evening and at night on HIGH and ULTRA.
2. If it still slows down: Меню → «Ночной тест» → «Начать» (about 1 minute), then «Экспорт».
   The table shows which step brings the FPS back.
3. If the app closes: start it again. A toast «Прошлый запуск … завершился аварийно» appears;
   «Экспорт» then includes the previous session (last ~3 minutes of samples and events).

Files: `user://diagnostics/` (session_current.json, session_previous.json, night_test-*.json,
preview-*.json) lies in the app's private storage. The export also writes a copy to
Documents/LepusAbyssPreview where Android allows it, and always copies the text report
(including the previous session summary and the night test table) to the clipboard, so it can be
pasted into a message.

## 5. For Codex (main game)

* The main game shares the risk if it turns on glow (or other post effects) together with MSAA
  on Compatibility for mobile. Suggested policy: no post glow on mobile; emissive materials and
  billboards instead.
* For towns, forges and dungeons, use `VDLightBudget` (or the same idea): register every
  light source as data and keep a fixed, small number of real point lights near the player.
* A session log of the same kind (`VDSessionLog`) is cheap (one small JSON every 2 s) and is the
  only way to see the state of an Android app that died without a crash log.
* Instance uniform limit in Compatibility (reported in 009): still only an observation, not a
  proven cause of crashes in the main game.
