# PROGRESS — weapon library (TASK-ART-007, unfinished)

Branch `claude/interface-weapon-library`. Work was paused by TASK-ART-008 (visual direction);
this file is the exact continuation point.

## Done
- `core/weapon_library.gd` (WeaponLibrary): 9 kinds (club, dagger, sword, spear, battle_axe,
  war_hammer, bow, arrow, shield) x 3 variants x 5 materials (wood, stone, copper, iron,
  abyssite; bows without stone), 2 LODs, mesh cache, icon helpers.
- `core/wl_geo.gd` (WLGeo): procedural geometry of all weapons. A test render of all
  27 shapes looked correct (not committed as a screenshot).
- `nodes/wl_weapon.gd` (WLWeapon): LOD meshes with visibility ranges, tip marker, bow string
  that follows `nock_target`.

## Written but NOT verified
- `anims/wl_combat_anims.gd` (WLCombatAnims): AnimationLibrary "combat" for the CLHumanoid rig:
  stances (unarmed/1h/2h/spear/bow), punch_1/2, slash_1h, chop_1h, stab, swing_2h, smash_2h,
  thrust_spear, bow_draw/hold/release, block/block_hold/block_hit, dodge_back/left/right,
  hit_light/heavy, draw/sheathe belt/back. Events: attack_start, hit, attack_end, grab, stow,
  nock, drawn, release, block_up, dodge_start/end, recover. Parses on Godot 4.7.2.
- `nodes/wl_combat.gd` (WLCombat): adapter for CLCharacter (adds the library, sockets
  hand_r / hand_l / forearm_l / belt / back / back_shield, draw/sheathe, attack combo, bow
  release, block, dodge, take_hit, signals). Parses; poses and socket transforms are untuned.

## Test results
- Headless import on Godot 4.7.2: no parse errors.
- Pose render script (scratch, not in the repo) failed before rendering
  (`look_at` on a camera outside the tree), so the poses have never been looked at.
- No automated tests yet.

## Known issues
- Socket transforms (shield on the forearm, bow in hand_l, belt, back) are guesses.
- 2h weapons attach to the right hand only.

## Next subtask
1. Render pose sheets (camera: use `look_at_from_position`), tune poses and sockets.
2. Weapon gallery and combat demo scenes; tests; README; bake 45 weapon icons and
   `skill_combat` with `modules/interface_library/tools/il_icon_bake.gd`.
