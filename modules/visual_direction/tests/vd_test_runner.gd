extends SceneTree
## Headless checks of the visual-direction module and the Visual Preview app.
##   godot --headless --path <sandbox or assembled build> --script res://modules/visual_direction/tests/vd_test_runner.gd
## Exit code = number of failed checks. Rendering is not measured here (dummy renderer).

const DIR := "res://modules/visual_direction/"

var _fails := 0
var _checks := 0


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
		printerr("FAIL: ", what)


## Sections; --only=night,app runs some of them (independent, so they can run in parallel with
## separate XDG_DATA_HOME folders).
func _initialize() -> void:
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	var sections := [
		["static", _static_checks], ["trees", _tree_checks], ["flora", _flora_checks], ["heroes", _hero_checks],
		["gear", _gear_checks], ["inventory", _inv_checks], ["stations", _station_checks], ["bestiary", _bestiary_checks],
		["render", _render_state_checks], ["g01", _g01_checks], ["scale", _scale_checks], ["scroll", _scroll_checks], ["location", _location_checks], ["talents", _talent_checks], ["app", _app_checks],
		["ui", _ui_checks], ["menus", _menu_checks], ["world", _world_checks]]
	await process_frame   # nodes added before the first frame are not ready yet
	# sizes in the checks are logical pixels: the app project stretches its canvas, the sandbox does not
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for s: Array in sections:
		if only.is_empty() or s[0] in only:
			var before := _checks
			await (s[1] as Callable).call()
			check(_checks > before, "section %s ran" % s[0])   # a script error must not read as success
	print("vd tests: %d checks, %d failed" % [_checks, _fails])
	quit(_fails)


func _touch(i: int, p: Vector2, down: bool) -> void:
	if i == 0:   # like the engine: the emulated mouse event of the first finger comes first
		var m := InputEventMouseButton.new()
		m.device = InputEvent.DEVICE_ID_EMULATION
		m.button_index = MOUSE_BUTTON_LEFT
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		m.position = p
		m.global_position = p
		m.pressed = down
		root.push_input(m, true)
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	root.push_input(e, true)


## One finger from a to b in n steps, then up. rest: ms the finger waits before lifting.
func _swipe(i: int, a: Vector2, b: Vector2, n := 6, rest := 0) -> void:
	_touch(i, a, true)
	var last := a
	for k in n:
		var p := a.lerp(b, float(k + 1) / n)
		var d := InputEventScreenDrag.new()
		d.index = i
		d.position = p
		d.relative = p - last
		root.push_input(d, true)
		last = p
		await process_frame
	if rest > 0:
		OS.delay_msec(rest)
	_touch(i, b, false)


## TASK-ART-011 section 7: swipe over buttons, inertia, axes, tap / swipe, multitouch, mouse, wheel.
func _scroll_checks() -> void:
	root.size = Vector2i(1496, 672)
	var host := Control.new()
	host.size = Vector2(1496, 672)
	root.add_child(host)
	VDTouchScroll.watch(host)
	var hits := {"n": 0}
	var make := func(vertical: bool, pos: Vector2, sz: Vector2) -> ScrollContainer:
		var sc := ScrollContainer.new()
		sc.position = pos
		sc.size = sz
		if vertical:
			sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		else:
			sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var box: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
		sc.add_child(box)
		for k in 40:
			var b := VDUI.button("Строка %d" % k)
			b.custom_minimum_size = Vector2(200, 48)
			b.pressed.connect(func() -> void: hits.n += 1)
			box.add_child(b)
		host.add_child(sc)
		return sc
	var v: ScrollContainer = make.call(true, Vector2(20, 20), Vector2(300, 600))
	var h: ScrollContainer = make.call(false, Vector2(400, 20), Vector2(600, 60))
	for i in 3:
		await process_frame
	var tv: VDTouchScroll = VDTouchScroll.attach(v)
	check(v.get_children(true).filter(func(n: Node) -> bool: return n is VDTouchScroll).size() == 1, "scroll: attached automatically, once")
	# swipe that starts on a button scrolls 1:1 and presses nothing
	await _swipe(0, Vector2(120, 500), Vector2(120, 300), 6, 90)
	check(absi(v.scroll_vertical - 190) <= 3, "scroll: finger moves the list 1:1 minus the dead zone (%d)" % v.scroll_vertical)
	check(hits.n == 0, "scroll: a swipe over buttons presses nothing")
	check(tv.velocity == Vector2.ZERO, "scroll: a rested finger does not throw the list")
	# tap still presses
	_touch(0, Vector2(120, 200), true)
	await process_frame
	_touch(0, Vector2(122, 203), false)
	await process_frame
	check(hits.n == 1, "scroll: a tap (with a little jitter) presses the button (%d)" % hits.n)
	# fling, then a touch stops it without pressing
	v.scroll_vertical = 0
	await _swipe(0, Vector2(120, 560), Vector2(120, 260), 4)
	var at := v.scroll_vertical
	for i in 5:
		await process_frame
	check(tv.velocity.y < 0.0 and v.scroll_vertical >= at, "scroll: inertia after a quick swipe (%.0f px/s)" % tv.velocity.y)
	tv.velocity = Vector2(0, -1500)
	_touch(0, Vector2(120, 200), true)
	await process_frame
	_touch(0, Vector2(120, 200), false)
	await process_frame
	check(tv.velocity == Vector2.ZERO and hits.n == 1, "scroll: touching a running list stops it and presses nothing")
	# edges
	tv.velocity = Vector2(0, 5000)
	for i in 400:
		tv._process(0.016)
	check(v.scroll_vertical == 0 and tv.velocity == Vector2.ZERO, "scroll: fling stops at the edge")
	# axes: across the list nothing moves, the horizontal strip moves
	await _swipe(0, Vector2(60, 300), Vector2(260, 310), 6, 90)
	check(v.scroll_vertical == 0, "scroll: horizontal swipe leaves a vertical list alone")
	await _swipe(0, Vector2(900, 50), Vector2(600, 55), 6, 90)
	check(absi(h.scroll_horizontal - 290) <= 3, "scroll: horizontal strip (%d)" % h.scroll_horizontal)
	# multitouch: two fingers, two lists; a further finger on the same list is ignored
	h.scroll_horizontal = 0
	_touch(1, Vector2(900, 50), true)
	_touch(0, Vector2(120, 500), true)
	_touch(2, Vector2(200, 100), true)
	for k in 5:
		for f in [[1, Vector2(900 - 40 * (k + 1), 50)], [0, Vector2(120, 500 - 40 * (k + 1))], [2, Vector2(200, 100 + 60 * (k + 1))]]:
			var d := InputEventScreenDrag.new()
			d.index = f[0]
			d.position = f[1]
			root.push_input(d, true)
		await process_frame
	check(absi(h.scroll_horizontal - 190) <= 3 and absi(v.scroll_vertical - 190) <= 3, "scroll: two fingers scroll two lists, third ignored (%d, %d)" % [h.scroll_horizontal, v.scroll_vertical])
	for f in 3:
		_touch(f, Vector2(700, 640), false)
	tv.velocity = Vector2.ZERO
	# real mouse: drag and wheel
	v.scroll_vertical = 0
	await process_frame
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.position = Vector2(120, 500)
	mb.pressed = true
	root.push_input(mb, true)
	for k in 5:
		var mm := InputEventMouseMotion.new()
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mm.position = Vector2(120, 500 - 30 * (k + 1))
		root.push_input(mm, true)
	var up := mb.duplicate() as InputEventMouseButton
	up.pressed = false
	up.position = Vector2(120, 350)
	root.push_input(up, true)
	tv.velocity = Vector2.ZERO
	check(absi(v.scroll_vertical - 140) <= 3 and hits.n == 1, "scroll: mouse drag (%d)" % v.scroll_vertical)
	var wh := InputEventMouseButton.new()
	wh.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wh.factor = 1.0
	wh.position = Vector2(120, 300)
	wh.pressed = true
	var w0 := v.scroll_vertical
	root.push_input(wh, true)
	await process_frame
	check(v.scroll_vertical > w0, "scroll: mouse wheel over a button")
	# covered by a popup; item drag holds scrolling off
	var cover := Panel.new()
	cover.size = Vector2(1496, 672)
	host.add_child(cover)
	var c0 := v.scroll_vertical
	await _swipe(0, Vector2(120, 500), Vector2(120, 300), 4, 90)
	check(v.scroll_vertical == c0, "scroll: a list under a popup does not move")
	cover.free()
	VDTouchScroll.hold = true
	await _swipe(0, Vector2(120, 500), Vector2(120, 300), 4, 90)
	VDTouchScroll.hold = false
	check(v.scroll_vertical == c0, "scroll: no scrolling while an item is dragged")
	# slots cancel tap and hold
	var sl := VDSlot.new()
	sl.tapped.connect(func(_s: VDSlot) -> void: hits.n += 100)
	v.get_child(0).add_child(sl)
	v.get_child(0).move_child(sl, 0)
	v.scroll_vertical = 0
	await process_frame
	await process_frame
	await _swipe(0, sl.global_position + Vector2(20, 40), sl.global_position + Vector2(20, -160), 4, 90)
	check(hits.n == 1 and v.scroll_vertical > 150, "scroll: swipe from an item slot does not select it")
	host.free()
	# rebuilding a tab keeps the list position
	root.size = Vector2i(1200, 540)
	var bags := VDBags.new()
	bags.bag = ""   # all the bags in one list
	root.add_child(bags)
	for i in 3:
		await process_frame
	var bl: ScrollContainer = null
	for sc: ScrollContainer in bags.body.find_children("*", "ScrollContainer", true, false):
		if sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and VDTouchScroll.attach(sc).range_px().y > 60.0:
			bl = sc
	check(bl != null, "bags list scrolls on a small screen")
	bl.scroll_vertical = 60
	bags.show_tab(&"")
	for i in 3:
		await process_frame
	var kept := bags.body.find_children("*", "ScrollContainer", true, false).any(func(sc: ScrollContainer) -> bool: return sc.scroll_vertical == 60)
	check(kept, "rebuilding a tab keeps the scroll position")
	bags.free()
	root.size = Vector2i(1200, 540)   # a small screen: more lists need scrolling
	# every menu: every scrollable that has something to scroll moves by a swipe and fires nothing
	var seen := 0
	var names := PackedStringArray()
	var overflow := PackedStringArray()
	for id: StringName in VDPreview.PANELS:
		if id == &"night_test" or not ResourceLoader.exists(VDPreview.PANELS[id]):
			continue
		var p: Control = (load(VDPreview.PANELS[id]) as GDScript).new()
		if &"panel_id" in p:
			p.set(&"panel_id", id)
		root.add_child(p)
		for i in 3:
			await process_frame
		var tabs_of: Array = p.get(&"tabs") if p is VDMenu and not (p.get(&"tabs") as Array).is_empty() else [[&"", ""]]
		for tb: Array in tabs_of:
			if tb[0] != &"":
				p.call(&"show_tab", tb[0])
				for i in 3:
					await process_frame
			if p is VDMenu:
				var need := (p as VDMenu).panel.get_combined_minimum_size()
				var have := Vector2(1200 - 32, 540 - 20)
				if need.x > have.x + 1.0 or need.y > have.y + 1.0:
					overflow.append("%s:%s needs %s" % [id, tb[0], need])
				var bd := (p as VDMenu).body
				for ch in bd.get_children():
					if ch is Control and not ch.is_queued_for_deletion():
						var cn := (ch as Control).get_combined_minimum_size()
						if cn.x > bd.size.x + 1.0 or cn.y > bd.size.y + 1.0:
							overflow.append("%s:%s content %s in %s" % [id, tb[0], cn, bd.size])
			for sc: Node in p.find_children("*", "Control", true, false):
				if not VDTouchScroll.supports(sc) or not (sc as Control).is_visible_in_tree():
					continue
				var own := sc.get_children(true).filter(func(n: Node) -> bool: return n is VDTouchScroll)
				check(own.size() == 1, "%s: %s has touch scrolling" % [id, sc.get_path()])
				if own.is_empty():
					continue
				var ts: VDTouchScroll = own[0]
				var r := ts.range_px()
				if r.length() < 12.0:
					continue
				seen += 1
				names.append("%s %s" % [id if tb[0] == &"" else "%s:%s" % [id, tb[0]], "h" if r.x > 0.0 else "v"])
				var fired := {"n": 0}
				var cb := func() -> void: fired.n += 1
				for b in sc.find_children("*", "BaseButton", true, false):
					(b as BaseButton).pressed.connect(cb)
				for b in sc.find_children("*", "VDSlot", true, false):
					(b as VDSlot).tapped.connect(func(_s: VDSlot) -> void: fired.n += 1)
				var rc := (sc as Control).get_global_rect()
				var c := rc.get_center()
				var way := Vector2(minf(80.0, rc.size.x * 0.4), 0) if r.x > 0.0 else Vector2(0, minf(80.0, rc.size.y * 0.4))
				await _swipe(0, c + way * 0.5, c - way * 0.5, 4, 90)
				check(ts.position_px().length() > 5.0 and fired.n == 0, "%s: %s scrolls by a swipe, nothing pressed (pos %s, fired %d)" % [id, sc.get_class(), ts.position_px(), fired.n])
		p.free()
		await process_frame
	check(overflow.is_empty(), "menus fit 1200x540 (what does not fit must scroll): %s" % ", ".join(overflow))
	check(seen >= 5, "scrollable areas exercised in the menus: %d" % seen)
	print("scroll: %d areas swiped in the menus: %s" % [seen, ", ".join(names)])
	root.size = Vector2i(1496, 672)


## TASK-ART-011: shader warm-up bookkeeping, safe mode, crash log retention.
func _render_state_checks() -> void:
	for q in 4:
		var p := VDQuality.get_preset(q, true)
		var st := VDShaderWarmup.play_states(p)
		check(st.size() == (2 if int(p.omni) > 0 else 1), "%s mobile: %d play states" % [VDQuality.NAMES[q], st.size()])
		check(st[0].shadow == (int(p.shadow) > 0) and int(st[0].msaa) == int(p.msaa), "%s: states follow the preset" % VDQuality.NAMES[q])
	var keys := {}
	for o in [{}, {"sun_shadow": false}, {"sun": false}, {"scale": 0.75}, {"msaa": 0}, {"glow": true}]:
		VDQuality.overrides = o
		keys[str(VDShaderWarmup.play_states(VDQuality.get_preset(3, true)).map(VDShaderWarmup.state_key))] = true
	VDQuality.overrides = {}
	check(keys.size() == 5, "moon energy reuses its pipeline, shadow/scale/MSAA/glow changes do not")
	var root3 := Node3D.new()
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.material_override = VDMaterials.get_set(&"B").lit if i < 2 else VDMaterials.get_set(&"B").foliage
		mi.visible = i != 2
		root3.add_child(mi)
	check(VDShaderWarmup.collect(root3).size() == 2, "same shader and format collected once, hidden nodes included")
	check(VDShaderWarmup.missing(root3, VDShaderWarmup.play_states(VDQuality.get_preset(3, true))) == 4, "missing = combinations x states")
	root3.free()
	check(VDPreview.is_low_frame(0.2) and not VDPreview.is_low_frame(0.03), "safe mode: slow frame test")
	check(VDPreview.SAFE_FRAMES * 1.0 / VDPreview.SAFE_FPS <= VDPreview.SAFE_SECONDS, "safe mode reachable at 5 FPS")
	# an abnormal session survives a later normal start
	var log := VDSessionLog.new()
	log.event("overrides", {"why": "probe"})
	VDSessionLog.read_previous()
	log.close()
	VDSessionLog.read_previous()
	var c := VDSessionLog.last_crash()
	check(c.get("abnormal", false) and String((c.events as Array)[-1].info.why) == "probe", "crash session kept after a normal session, with its last event")
	log.free()
	for f in [VDSessionLog.PREVIOUS, VDSessionLog.CRASH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _static_checks() -> void:
	# palettes: every style has every key of style A
	var keys: Array = (VDStyle.PAL[&"A"] as Dictionary).keys()
	for s in VDStyle.IDS:
		for k in keys:
			check((VDStyle.PAL[s] as Dictionary).has(k), "palette %s.%s" % [s, k])
		check(not VDStyle.display_name(s).is_empty(), "name of style %s" % s)
		for n in [false, true]:
			check(VDStyle.light(s, n).has("sun"), "light %s night=%s" % [s, n])
	# presets: four levels, mobile caps
	check(VDQuality.PRESETS.size() == 4, "4 presets")
	for q in 4:
		var p := VDQuality.get_preset(q, true)
		check(int(p.shadow) <= 2048 and int(p.msaa) <= 2 and int(p.lights) <= 8, "mobile caps %d" % q)
	check(int(VDQuality.get_preset(0).grass * 100) < int(VDQuality.get_preset(3).grass * 100), "LOW has less grass than ULTRA")
	# no instance uniforms: on Compatibility each instance would reserve 16 of 4096 slots
	for f in DirAccess.get_files_at(DIR + "shaders"):
		if f.ends_with(".gdshader") or f.ends_with(".gdshaderinc"):
			check(not FileAccess.get_file_as_string(DIR + "shaders/" + f).contains("instance uniform"), "no instance uniform in " + f)
	# HUD demo icons exist
	for it in VDHud.demo_items():
		if not (it as Dictionary).is_empty():
			check(VDUI.icon(StringName(it.id)) != null, "icon " + str(it.id))
	for id in [&"outfit_traveler", &"action_take", &"action_evade", &"action_block", &"action_sit", &"action_bag", &"action_build", &"action_recipes", &"action_settings", &"station_hand"]:
		check(VDUI.icon(id) != null, "icon " + id)
	# creatures
	for id in VDCreatures.IDS:
		check(VDCreatures.INFO.has(id), "creature info " + id)
	# the preview app has its own package id and user folder
	var ep := DIR + "export/export_presets.cfg.in"
	if FileAccess.file_exists(ep):
		var t := FileAccess.get_file_as_string(ep)
		check(t.contains('package/unique_name="org.lepusinanis.abyss.preview"'), "preview package id")
		check(t.contains('keystore/debug=""') and t.contains('keystore/debug_password=""') and t.contains('keystore/release_password=""'), "no stored keystore")
		check(FileAccess.get_file_as_string(DIR + "export/project.godot.in").contains('custom_user_dir_name="LepusAbyssVisualPreview"'), "own user dir")


## TASK-ART-010 races: budgets, skin weights, rig compatibility with the character library clips.
func _bestiary_checks() -> void:
	# variants: one mesh per LOD, shared rig, distinct look
	VDCreatureVariants.clear_cache()
	var deer := VDCreatureVariants.of_species(&"deer")
	check(deer.size() == 5, "5 deer variants (common, albino, old, magic, elite)")
	var prints := {}
	for id in deer:
		var m0 := VDCreatureVariants.mesh(id, 0)
		var m2 := VDCreatureVariants.mesh(id, 2)
		var t0 := m0.surface_get_array_len(0) / 3
		var t2 := m2.surface_get_array_len(0) / 3
		check(m0.get_surface_count() == 1 and t2 < t0 and t0 < 6000, "%s: one surface, LOD2 %d < LOD0 %d tris" % [id, t2, t0])
		var cols: PackedColorArray = m0.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var avg := Color(0, 0, 0)
		for c in cols:
			avg += c
		prints[id] = [t0, avg / float(cols.size())]
		check(VDCreatureVariants.mesh(id, 0) == m0, "%s mesh cached" % id)
	var ids := prints.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Array = prints[ids[i]]
			var b: Array = prints[ids[j]]
			var dc: float = Vector3(a[1].r - b[1].r, a[1].g - b[1].g, a[1].b - b[1].b).length()
			check(dc > 0.04 or absi(int(a[0]) - int(b[0])) > 150, "%s and %s differ (colour %.2f, tris %d/%d)" % [ids[i], ids[j], dc, a[0], b[0]])
	var node := VDCreatureVariants.create(&"deer.old")
	check(node is CLAnimal and node.lod_meshes.size() == 3 and node.scale.x > 1.2 and node.play_state(&"eat"), "variant node: CLAnimal API, 3 LODs, size, states")
	check(node.lod_meshes[0].custom_aabb == node.lod_meshes[2].custom_aabb, "variant LODs share one AABB")
	node.free()
	# bestiary: unknown facts are absent, search sees known facts only
	var magic := VDBestiaryData.known(VDBestiaryData.entry(&"deer.magic"))
	check(not magic.has("rarity") and magic.loot.is_empty() and magic.abilities.is_empty() and int(magic.hidden) >= 4, "8%% studied: rarity, loot, abilities unknown")
	var common := VDBestiaryData.known(VDBestiaryData.entry(&"deer.common"))
	check(common.has("rarity") and common.loot.size() == 4 and int(common.hidden) == 0, "fully studied: everything known")
	check(not VDBestiaryData.matches(magic, "аметист", VDInvModel.demo()), "search does not find an unknown loot item")
	check(VDBestiaryData.matches(common, "шкура", VDInvModel.demo()), "search finds a known loot item by name")
	for e in VDBestiaryData.ENTRIES:
		for it in e.loot:
			check(not VDInvModel.demo().def(it[0]).is_empty(), "bestiary loot %s in the item catalog" % it[0])
	var tracks := VDTalentCatalog.track_ids()
	for t in ["naturalist", "hunter", "butcher"]:
		var tr := VDTalentCatalog.build(t)
		check(t in tracks and tr.talents.size() > 30 and VDTalentCatalog.validate(tr).is_empty(), "talent direction %s: %d talents, valid graph" % [t, tr.talents.size()])


func _station_checks() -> void:
	var st := VDStation.new()
	st.model = VDInvModel.demo()
	st.station = &"smithy"
	var profs := {}
	for k in VDStation.STATIONS:
		for p in VDStation.STATIONS[k][2]:
			profs[p] = true
	check(profs.size() == 7 and VDStation.PROFESSIONS.size() == 8, "stations open 7 of the 8 professions (alchemy needs its own table)")
	for r in VDStation.RECIPES:
		check(VDStation.PROFESSIONS.has(r[1]) and not st.model.def(r[2]).is_empty() and int(r[8]) > 0, "recipe %s: profession, result and time" % r[0])
		for e in r[4]:
			check(not st.model.def(e[0]).is_empty(), "recipe %s ingredient %s in the catalog" % [r[0], e[0]])
	check(st.reason(VDStation.recipe("nails")).contains("инструмент"), "missing tool reason")
	check(st.reason(VDStation.recipe("axe_iron")).contains("навык"), "skill reason")
	check(st.reason(VDStation.recipe("board")).contains("станция"), "wrong station reason (smithy has no workbench)")
	check(st.reason(VDStation.recipe("potion_heal")).contains("станция"), "alchemy is not at the smithy")
	var r := VDStation.recipe("ingot_copper")
	check(st.reason(r) == "", "copper ingot can be smelted from the demo bags")
	var ore0 := st.model.count_of("ore_copper")
	var coal0 := st.model.count_of("ore_coal")
	var res := st.craft_now("ingot_copper")
	check(res.ok and st.model.count_of("ore_copper") == ore0 - 2 and st.model.count_of("ore_coal") == coal0 - 1 and st.model.count_of("ingot_copper") == 1, "craft consumes the ingredients and gives the result")
	check(st.reason(r).contains("Не хватает"), "second ingot: missing ingredients listed")
	st.free()


func _inv_checks() -> void:
	var m := VDInvModel.demo()
	var total := 0
	for it in m.items:
		total += int(it.count) * m.unit_grams(it)
	check(m.carried_grams() == total and total > 0 and total < VDInvModel.CARRY_LIMIT, "demo carried grams %d (bags and gear included)" % total)
	var ids := {}
	for it in m.items:
		ids[it.id] = true
	check(ids.size() == m.items.size(), "item ids unique")
	for b in m.bags():
		var slots := {}
		for it in m.in_container(b.id):
			check(int(it.slot) >= 0 and int(it.slot) < int(b.slots) and not slots.has(it.slot), "%s slot %d valid" % [b.id, it.slot])
			slots[it.slot] = true
	var ore := String(m.find("ore_iron"))
	var r := m.move(ore, "bag.herbalist", 9)
	check(not r.ok and String(r.reason).contains("принимает только"), "category refused with a reason")
	var bag_item := String(m.find("bag.pouch"))
	r = m.move(bag_item, "bag.field", 0)
	check(not r.ok and String(r.reason).contains("Сумку нельзя"), "no bag inside a bag")
	# split -> exactly one new ID, count kept
	var wood := ""
	for it in m.items:
		if int(it.count) > 2 and m.free_slot(String(it["in"])) >= 0 and m.get_container(String(it["in"])).kind != &"equipped":
			wood = it.id
			break
	var before := int(m.get_item(wood).count)
	var n0 := m.items.size()
	var sp := m.split(wood, 2)
	check(sp.ok and m.items.size() == n0 + 1 and int(m.get_item(wood).count) + int(m.get_item(sp.id).count) == before, "split makes one new ID, keeps the count")
	# merge back: the hotbar follows the survivor
	m.assign_hotbar(7, sp.id)
	r = m.move(sp.id, String(m.get_item(wood)["in"]), int(m.get_item(wood).slot))
	check(r.ok and m.get_item(sp.id).is_empty() and int(m.get_item(wood).count) == before and m.hotbar[7] == wood, "merge retires the ID, hotbar follows the survivor")
	# different batch does not merge
	m.give("stew", 1, 4, 0)
	var stews := []
	for it in m.items:
		if it.def == "stew":
			stews.append(it)
	if stews.size() >= 2:
		r = m.move(stews[1].id, String(stews[0]["in"]), int(stews[0].slot))
		check(not r.ok and String(r.reason).contains("партии"), "different quality does not merge")
	# sort keeps IDs
	var set_before := []
	for it in m.in_container("bag.field"):
		set_before.append(it.id)
	m.sort_bag("bag.field")
	var set_after := []
	var slots_ok := true
	var k := 0
	var sorted := m.in_container("bag.field")
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.slot) < int(b.slot))
	for it in sorted:
		set_after.append(it.id)
		slots_ok = slots_ok and int(it.slot) == k
		k += 1
	set_before.sort()
	var sa := set_after.duplicate()
	sa.sort()
	check(sa == set_before and slots_ok, "sort keeps the IDs and packs the slots")
	check(m.can_unequip("bag.field") != "" and m.can_unequip("bag.nonexistent") == "", "a full bag cannot come off")
	# loot.take: one, part, all; carry limit refusal
	m.add_source("loot_t", &"corpse", "Тест", [["bone", 5, 1, 0, true], ["hide_deer", 30, 1, 0, true]])
	var bone := ""
	var hide := ""
	for it in m.in_container("loot_t"):
		if it.def == "bone":
			bone = it.id
		else:
			hide = it.id
	r = m.take(bone, "one")
	check(r.ok and int(r.moved) == 1 and int(m.get_item(bone).count) == 4, "take one")
	r = m.take(bone, "quantity", 3)
	check(r.ok and int(r.moved) == 3, "take part")
	r = m.take(bone, "all")
	check(r.ok and m.get_item(bone).is_empty(), "take all removes the source row")
	var g0 := m.carried_grams()
	r = m.take(hide, "all")
	check(not r.ok and String(r.reason) != "" and m.carried_grams() <= VDInvModel.CARRY_LIMIT, "too heavy: partial or refused with a reason (%s)" % r.reason)
	check(m.carried_grams() - g0 == int(r.moved) * 2600, "moved mass matches")
	var snap := m.snapshot()
	check(snap.has("containers") and snap.has("items") and snap.has("hotbar") and snap.demo, "TASK-013 snapshot shape, marked demo")
	for id in VDGear.ITEMS:
		check(VDUI.icon(id) != null and VDUI.icon(id).resource_path.contains("visual_direction/ui/icons"), "own icon " + id)


func _gear_checks() -> void:
	var all := VDGear.ITEMS.keys()
	for race in VDRaces.IDS:
		var look := VDRaces.default_appearance(race)
		var r := VDRaces.rig(race)
		for id in all:
			var set := VDGear.build_set(look, [id])
			var t0 := VDGear.triangles(set[0])
			var t1 := VDGear.triangles(set[1])
			check(t0 > 0 and t1 > 0 and t1 < t0 and t0 <= 1400, "%s %s tris %d / %d" % [race, id, t0, t1])
			var arr := (set[0] as ArrayMesh).surface_get_arrays(0)
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var ok := bones.size() == wts.size() and bones.size() == (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 4
			for i in range(0, wts.size(), 4):
				ok = ok and absf(wts[i] + wts[i + 1] + wts[i + 2] + wts[i + 3] - 1.0) < 0.002 and bones[i] < r.size() and bones[i + 1] < r.size()
			if not ok:
				check(false, "%s %s skin valid" % [race, id])
		for kit in VDGear.KITS:
			var set := VDGear.build_set(look, VDGear.KITS[kit])
			check(VDGear.triangles(set[0]) <= 3200, "%s kit %s LOD0 %d tris (<= 3200, one mesh)" % [race, kit, VDGear.triangles(set[0])])
	var n := VDGear.normalize(["bag.field", "bag.frame", "armor.hood", "nope", "armor.helm_iron", "bag.pouch"])
	check(n == ["bag.frame", "armor.helm_iron", "bag.pouch"], "normalize: one item per slot, last wins, unknown dropped (%s)" % [n])
	check(VDGear.grams(["bag.field", "armor.cloak"]) == 2200, "worn grams summed")
	var before := VDGear.cache_size()
	VDGear.build_set(VDRaces.default_appearance(&"human"), VDGear.KITS[&"warrior"])
	check(VDGear.cache_size() == before, "gear set cached")
	for id in VDGear.ITEMS:
		var d: Dictionary = VDGear.ITEMS[id]
		check(VDGear.SLOTS.has(d.slot) and d.has("grams") and (not VDGear.is_bag(id) or (VDGear.BAG_KINDS.has(d.kind) and int(d.slots) > 0)), "item def " + id)
	for w in VDGear.WEAPONS:
		var wd: Array = VDGear.WEAPONS[w]
		check(WeaponLibrary.has_weapon(wd[0], wd[1]) and VDGear.WEAPON_NAMES.has(w), "weapon def " + String(w))
	# on a hero: one merged mesh per LOD, shared bounds, weapons on sockets, rebuild keeps all
	var h := VDHero.new()
	h.look = VDRaces.default_appearance(&"draconid")
	root.add_child(h)
	h.wear(VDGear.KITS[&"traveller"])
	h.set_weapons([&"weapon.sword_iron", &"weapon.shield_wood"])
	check(h.gear_meshes.size() == 2 and h.gear_meshes[0].skeleton == NodePath("..") and h.gear_meshes[0].custom_aabb == h.bounds, "hero gear: 2 LOD meshes on the skeleton, shared AABB")
	var same := true
	for mi in h.lod_meshes:
		same = same and mi.custom_aabb == h.bounds
	check(same, "hero LODs share one AABB (no gap at a range boundary)")
	check(h.weapon_node(&"weapon.sword_iron") != null and h.weapon_node(&"weapon.shield_wood") != null, "weapons stowed on sockets")
	h.draw_weapons(true)
	check(h.weapons_drawn and h.weapon_node(&"weapon.sword_iron").get_parent().get_parent().name == "Socket_hand_r", "sword drawn to the right hand")
	h.look = VDRaces.default_appearance(&"lepus")
	check(h.gear_meshes.size() == 2 and h.weapon_node(&"weapon.shield_wood") != null, "gear and weapons survive a race rebuild")
	h.free()


func _hero_checks() -> void:
	for race in VDRaces.IDS:
		var r := VDRaces.rig(race)
		for b in CLHumanoid.rig().names:
			if not r.has(b):
				check(false, "%s rig has bone %s" % [race, b])
		var app := VDRaces.default_appearance(race)
		var prev := 1 << 30
		for lod in 3:
			var mesh := VDHeroBuilder.build(app, lod)
			var t := VDHeroBuilder.triangles(mesh)
			check(t > 0 and t <= int(VDHeroBuilder.BUDGET[lod]) and t < prev, "%s LOD%d triangles %d (budget %d)" % [race, lod, t, VDHeroBuilder.BUDGET[lod]])
			prev = t
			var arr := mesh.surface_get_arrays(0)
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var ok := bones.size() == wts.size() and bones.size() == (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 4
			for i in range(0, wts.size(), 4):
				var sum := wts[i] + wts[i + 1] + wts[i + 2] + wts[i + 3]
				ok = ok and absf(sum - 1.0) < 0.002 and bones[i] < r.size() and bones[i + 1] < r.size()
			check(ok, "%s LOD%d skin weights valid" % [race, lod])
		var aabb := VDHeroBuilder.build(app, 0).get_aabb()
		check(aabb.position.y > -0.05 and absf(aabb.end.y - VDRaces.top_height(race)) < 0.25, "%s height %.2f (top %.2f)" % [race, aabb.end.y, VDRaces.top_height(race)])
		var lib := VDHeroAnims.library(race)
		check(lib.get_animation_list().size() == CLHumanoidAnims.CLIPS.size(), "%s: all %d character clips" % [race, CLHumanoidAnims.CLIPS.size()])
		var sit := lib.get_animation(&"sit")
		var hips_ok := false
		for t in sit.get_track_count():
			if String(sit.track_get_path(t)).ends_with(":hips") and sit.track_get_type(t) == Animation.TYPE_POSITION_3D:
				var y: float = (sit.track_get_key_value(t, 0) as Vector3).y
				hips_ok = y > 0.05 and y < VDRaces.hips_height(race) * 0.45
		check(hips_ok, "%s: sit retargeted to the race hip height" % race)
		check(VDRaces.race_def(race).bonuses == "not approved", "%s: no racial bonuses" % race)
		# deterministic appearance and different variants
		var a1 := VDRaces.random_appearance(race, 5)
		check(a1 == VDRaces.random_appearance(race, 5) and VDHeroBuilder.key(a1, 0) != VDHeroBuilder.key(VDRaces.random_appearance(race, 6), 0), "%s appearance deterministic" % race)
	if VDRaces.rig(&"draconid").has(&"tail_4"):
		var walk := VDHeroAnims.library(&"draconid").get_animation(&"idle")
		check(walk.find_track(NodePath("Skeleton3D:tail_4"), Animation.TYPE_ROTATION_3D) >= 0, "draconid tail bones animated")
	var h := VDHero.new()
	h.look = VDRaces.default_appearance(&"human")
	root.add_child(h)
	await process_frame
	check(h.lod_meshes.size() == 3 and h.player.has_animation(&"chop"), "VDHero builds LODs and clips")
	check(h.do_action(&"chop") and h.tool == &"axe", "VDHero uses the character library tools")
	var bag := Node3D.new()
	h.attach(&"back", bag)
	check(bag.get_parent() != null and bag.get_parent().get_parent() is BoneAttachment3D, "VDHero sockets")
	h.queue_free()
	await process_frame


func _location_checks() -> void:
	var loc := VDLocation.new()
	loc.quality = VDQuality.LOW
	root.add_child(loc)
	await process_frame
	for s in VDStyle.IDS:
		for q in [VDQuality.LOW, VDQuality.ULTRA]:
			loc.configure(s, s == &"C", q)
			await process_frame
			var d := loc.describe()
			check(loc.hero != null and loc.deer != null and loc.slime != null, "actors %s %d" % [s, q])
			check(int(d.get("trees", 0)) > 50, "trees %s %d (%s)" % [s, q, d.get("trees")])
			check(int(d.lights) <= int(VDQuality.get_preset(q).lights), "light budget %s %d" % [s, q])
	# deterministic layout: same style twice gives the same counts
	loc.configure(&"A", false, VDQuality.MEDIUM)
	var a := loc.describe()
	loc.configure(&"B", false, VDQuality.MEDIUM)
	loc.configure(&"A", false, VDQuality.MEDIUM)
	var b := loc.describe()
	check(a.trees == b.trees and a.grass == b.grass and a.terrain_tris == b.terrain_tris, "deterministic rebuild")
	await _occlusion_checks(loc)
	await _look_checks(loc)
	await _night_checks(loc)
	loc.queue_free()
	await process_frame


## TASK-ART-009B: tree generator (ages, determinism, LOD budgets, archived style A).
func _tree_checks() -> void:
	var ages := {}
	for i in 1600:
		var v := VDTrees.pick_variant(i * 7919 + 13)
		ages[VDTrees.age(v)] = int(ages.get(VDTrees.age(v), 0)) + 1
	check(ages.size() == 4 and int(ages[&"adult"]) > int(ages[&"young"]) and int(ages[&"old"]) > 0 and int(ages[&"special"]) > 0,
		"variant ages weighted %s" % ages)
	for kind in VDNature.TREE_KINDS:
		check(VDTrees.height(kind, 0) < VDTrees.height(kind, 1) * 0.7, "young %s smaller" % kind)
		var budget := {&"oak": [3800, 1400, 600], &"pine": [2000, 700, 250], &"birch": [3600, 1600, 900]}
		var prev := 1 << 30
		for lod in 3:
			var worst := 0
			for v in VDTrees.VARIANTS:
				var m := VDNature.get_mesh(kind, &"B", v, lod)
				var t := 0
				for si in m.get_surface_count():
					t += m.surface_get_array_index_len(si) / 3
				worst = maxi(worst, t)
				check(m.get_surface_count() == 2, "%s v%d L%d has bark + leaves" % [kind, v, lod])
			check(worst <= int(budget[kind][lod]), "%s L%d worst %d <= %d tris" % [kind, lod, worst, budget[kind][lod]])
			check(worst < prev, "%s L%d cheaper than L%d" % [kind, lod, lod - 1])
			prev = worst
		# deterministic: rebuilding gives the same vertex count
		var a := VDNature.build(kind, &"B", 2, 0).surface_get_array_len(1)
		var b := VDNature.build(kind, &"B", 2, 0).surface_get_array_len(1)
		check(a == b, "%s deterministic" % kind)
		# style A keeps the archived generator (different mesh than B)
		check(VDNature.build(kind, &"A", 1, 0).surface_get_array_len(1) != VDNature.build(kind, &"B", 1, 0).surface_get_array_len(1),
			"%s style A archived" % kind)
		var cano: Array = VDNature.canopy(kind, 2, &"B")
		check(float(cano[1]) > 1.0 and (cano[0] as Vector3).y > 2.0, "%s canopy" % kind)


## TASK-ART-010 stage 1: undergrowth, ground wood and stones of B / C.
func _flora_checks() -> void:
	for kind: StringName in VDFlora.KINDS:
		for lod in 2:
			var worst := 0
			for v in 3:
				var m := VDNature.get_mesh(kind, &"B", v, lod)
				var t := 0
				for si in m.get_surface_count():
					t += m.surface_get_array_index_len(si) / 3
				worst = maxi(worst, t)
			check(worst > 0 and worst <= int(VDFlora.BUDGET[kind][lod]), "flora %s L%d worst %d <= %d tris" % [kind, lod, worst, VDFlora.BUDGET[kind][lod]])
		var a := VDNature.build(kind, &"B", 1, 0)
		var b := VDNature.build(kind, &"B", 1, 0)
		check(a.get_surface_count() == b.get_surface_count() and a.surface_get_array_len(0) == b.surface_get_array_len(0), "flora %s deterministic" % kind)
		check(VDNature.build(kind, &"A", 1, 0).get_aabb() != a.get_aabb(), "flora %s: A keeps the archived shape" % kind)
	check(VDNature.get_mesh(&"bush", &"B", 0, 0).get_surface_count() == 2, "bush: stems + leaves")


## TASK-ART-009A: look independent of the preset, no rebuild between B and C, auto mode, smooth.
func _look_checks(loc: VDLocation) -> void:
	for q in [VDQuality.LOW, VDQuality.ULTRA]:
		loc.smooth = false
		loc.configure(&"B", false, q)
		var content := loc.content
		loc.configure(&"C", false, q)
		check(loc.content == content and loc.geo == &"B", "B -> C without rebuild on %s" % VDQuality.NAMES[q])
		check(is_equal_approx(loc.abyss, 1.0) and loc.describe().geo == &"B", "C look on %s" % VDQuality.NAMES[q])
		var crystals := loc.content.find_children("crystals", "", false, false)
		check(not crystals.is_empty() and (crystals[0] as Node3D).visible, "abyss layer visible in C on %s" % VDQuality.NAMES[q])
		loc.configure(&"B", false, q)
		check(not (crystals[0] as Node3D).visible, "abyss layer hidden in B on %s" % VDQuality.NAMES[q])
	loc.set_look(&"auto", &"day")
	check(loc.abyss == 0.0, "auto: B by day")
	loc.set_look(&"auto", &"evening")
	check(loc.abyss == 1.0 and is_equal_approx(loc.dusk, 0.5), "auto: C in the evening")
	loc.set_look(&"auto", &"night")
	check(loc.abyss == 1.0 and loc.night, "auto: C at night")
	# smooth: B day -> C night over LOOK_SECONDS, monotonic, no jumps
	loc.set_look(&"B", &"day")
	loc.smooth = true
	loc.set_look(&"C", &"night")
	check(loc.abyss == 0.0 and loc.is_transitioning(), "transition starts from the current look")
	var prev_e := loc.sun.light_energy
	var max_step := 0.0
	var steps := 0
	while loc.is_transitioning() and steps < 400:
		loc._process(1.0 / 60.0)
		max_step = maxf(max_step, absf(loc.sun.light_energy - prev_e))
		prev_e = loc.sun.light_energy
		steps += 1
	check(not loc.is_transitioning() and loc.abyss == 1.0, "transition ends")
	check(steps >= 80 and steps <= 110, "transition takes about %.1f s (%d frames)" % [VDLocation.LOOK_SECONDS, steps])
	check(max_step < 0.05, "sun energy changes smoothly (max %.3f per frame)" % max_step)
	loc.smooth = false
	loc.configure(&"A", false, VDQuality.MEDIUM)
	check(loc.geo == &"A" and loc.abyss == 0.0, "style A archived geometry")
	await process_frame


## TASK-ART-009C: buildings fade only when they cover the hero, with hysteresis, never scaled.
## TASK-ART-010 night performance: light budget, mobile glow policy, no accumulation on time
## changes, diagnostic overrides, crash-surviving session log.
func _night_checks(loc: VDLocation) -> void:
	for q in 4:
		var pm := VDQuality.get_preset(q, true)
		check(not pm.glow, "mobile %s: no post glow" % VDQuality.NAMES[q])
		check(int(pm.omni) == int(VDLightBudget.MOBILE_OMNI[q]) and int(pm.lights) == int(pm.omni), "mobile %s: point light cap %d" % [VDQuality.NAMES[q], pm.omni])
		check(int(VDQuality.get_preset(q, false).omni) == int(VDLightBudget.DESKTOP_OMNI[q]), "desktop %s: point light cap" % VDQuality.NAMES[q])
	VDQuality.simulate_mobile = true
	loc.smooth = false
	loc.configure(&"B", true, VDQuality.ULTRA, &"night")
	await process_frame
	var lb := loc.lights
	var omni := loc.find_children("*", "OmniLight3D", true, false)
	check(omni.size() == VDLightBudget.MOBILE_OMNI[3], "mobile ULTRA night: %d real point lights (cap %d)" % [omni.size(), VDLightBudget.MOBILE_OMNI[3]])
	check(not loc.env.glow_enabled, "mobile night: glow post effect off")
	check(lb.sources.size() == loc._light_defs.size() and lb.sources.size() >= 5, "every light source kept (%d)" % lb.sources.size())
	var pools := lb.get_node_or_null(^"LightPools") as MultiMeshInstance3D
	var halos := lb.get_node_or_null(^"LightHalos") as MultiMeshInstance3D
	check(pools != null and halos != null and pools.multimesh.visible_instance_count == lb.sources.size() and halos.multimesh.visible_instance_count == lb.sources.size(), "fake pools / halos: one instance per source, 2 draw calls")
	var lit_ok := true
	for o: OmniLight3D in omni:
		lit_ok = lit_ok and not o.shadow_enabled and o.omni_range <= VDLightBudget.RANGE_MAX_MOBILE + 0.001
		lit_ok = lit_ok and (o.light_cull_mask & (1 << (VDLightBudget.LAYER_SMALL_PLANTS - 1))) == 0
	check(lit_ok, "mobile point lights: no shadows, range <= %.1f m, skip the small-plants layer" % VDLightBudget.RANGE_MAX_MOBILE)
	var grass := loc.find_children("MM_grass*", "MultiMeshInstance3D", true, false)
	check(not grass.is_empty() and (grass[0] as VisualInstance3D).layers == 1 << (VDLightBudget.LAYER_SMALL_PLANTS - 1), "grass on the small-plants layer")
	# the nearest lit source gets a real light
	var near := -1
	for i in lb.sources.size():
		if lb.sources[i].lit > 0.01:
			near = i
			break
	lb.focus = lb.sources[near].pos
	lb._assign()
	var got := false
	for sl in lb._slot:
		got = got or sl.want == near
	check(got, "budget: the source at the focus gets a real light")
	# day: night-only lamps off, their pools dark
	loc.configure(&"B", false, VDQuality.ULTRA, &"day")
	check(lb.stats.lit < lb.sources.size(), "day: night-only sources off (%d of %d lit)" % [lb.stats.lit, lb.sources.size()])
	# no accumulation over many time / look changes
	loc.smooth = true
	var before := [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.OBJECT_COUNT), loc.find_children("*", "OmniLight3D", true, false).size()]
	var times := [&"day", &"evening", &"night"]
	for i in 60:
		loc.set_look([&"B", &"C", &"auto"][i % 3], times[i % 3])
		loc._process(0.05)
	loc.snap_look()
	await process_frame
	await process_frame
	var after := [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.OBJECT_COUNT), loc.find_children("*", "OmniLight3D", true, false).size()]
	# objects may differ by a transient or two (callables, a frame's temporaries); growth per change would show as ~60
	check(before[0] == after[0] and before[1] == after[1] and before[3] == after[3] and absf(after[2] - before[2]) <= 4,
		"60 time / look changes: nodes, resources, lights unchanged, objects stable %s -> %s" % [before, after])
	# diagnostic overrides (night test / safe mode) without a rebuild
	var tris: int = loc.describe().terrain_tris
	VDQuality.overrides = {"omni": 0, "glow": false}
	loc.configure(&"B", true, VDQuality.ULTRA, &"night")
	check(loc.find_children("*", "OmniLight3D", true, false).is_empty(), "override omni 0: no real point lights")
	VDQuality.overrides = {}
	loc.configure(&"B", true, VDQuality.ULTRA, &"night")
	check(loc.find_children("*", "OmniLight3D", true, false).size() == VDLightBudget.MOBILE_OMNI[3] and loc.describe().terrain_tris == tris, "overrides reset, no rebuild")
	VDQuality.simulate_mobile = false
	loc.smooth = false
	loc.configure(&"B", false, VDQuality.MEDIUM, &"day")
	# session log: an unfinished log is reported as abnormal, a closed one is not
	var log := VDSessionLog.new()
	log.flush()
	var prev := VDSessionLog.read_previous()
	check(prev.get("abnormal", false) and prev.get("state", "") == "running", "session log: unfinished run reported as abnormal")
	check(VDSessionLog.summary(prev).begins_with("Прошлый запуск"), "session log: summary text")
	log.close()
	prev = VDSessionLog.read_previous()
	check(not prev.get("abnormal", true) and prev.get("state", "") == "exited", "session log: clean exit not abnormal")
	log.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(VDSessionLog.PREVIOUS))


func _occlusion_checks(loc: VDLocation) -> void:
	var cam := VDCamera.new()
	cam.target = loc.hero
	cam.distance = 21.0
	root.add_child(cam)
	var occ := loc.occlusion
	occ.enabled = false
	cam.current = true
	occ.camera = cam
	occ.target = loc.hero
	var h: Vector2 = VDLocation.PLACES[&"house"][0]
	var house: MeshInstance3D = loc.content.get_node("house")
	var scale0 := house.global_transform.basis.get_scale()
	var place := func(off: Vector2) -> void:
		var p: Vector2 = h + off
		loc.hero.position = Vector3(p.x, VDLocation.height(p.x, p.y), p.y)
		cam.snap()
	place.call(Vector2(0.5, 4.0))   # in front of the door
	for i in 60:
		occ.update(1.0 / 60.0)
	check(not loc.occlusion_state().occluding and float(loc.occlusion_state().fade) == 0.0, "house opaque with hero in front")
	place.call(Vector2(0.5, -3.4))   # behind
	occ.update(1.0 / 60.0)
	check(not loc.occlusion_state().occluding, "hysteresis: not switched on in one frame")
	for i in 60:
		occ.update(1.0 / 60.0)
	check(loc.occlusion_state().occluding and float(loc.occlusion_state().fade) > 0.9, "house fades with hero behind")
	check(float(occ.hole.z) > 0.0, "screen hole radius set")
	place.call(Vector2(0.5, 4.0))
	for i in 10:
		occ.update(1.0 / 60.0)
	check(loc.occlusion_state().occluding, "hysteresis: stays on briefly after leaving")
	for i in 90:
		occ.update(1.0 / 60.0)
	check(not loc.occlusion_state().occluding and float(loc.occlusion_state().fade) == 0.0, "house opaque again")
	place.call(Vector2(0.8, 0.4))   # inside
	for i in 60:
		occ.update(1.0 / 60.0)
	check(float(loc.occlusion_state().roof) > 0.99, "roof hidden while inside")
	check(house.global_transform.basis.get_scale().is_equal_approx(scale0), "house never scaled")
	occ.enabled = true
	cam.queue_free()
	await process_frame


## 009D: catalog shape (TASK-013), filters highlight exactly the matching set, reset, paths.
class TalentSource:
	var asked := ""
	var got := {}
	func tracks() -> Array:
		return [{"id": "mage", "title": "Маг", "icon": "skill_explore", "color": "b07cf6"}]
	func track(id: String) -> Dictionary:
		var t := VDTalentCatalog.build(id).duplicate()
		t.progress = got
		return t
	func points(_id: String) -> int:
		return 5 - got.size()
	func learn(_track: String, id: String) -> Dictionary:
		asked = id
		got[id] = 1
		return {"ok": true, "reason": ""}


func _talent_checks() -> void:
	var all_ids := {}
	var total := 0
	for id: String in VDTalentCatalog.track_ids():
		var t := VDTalentCatalog.build(id)
		var errs := VDTalentCatalog.validate(t)
		check(errs.is_empty(), "talent track %s valid %s" % [id, errs.slice(0, 3)])
		check((t.talents as Array).size() >= 40, "track %s has a real tree" % id)
		total += (t.talents as Array).size()
		for d: Dictionary in t.talents:
			check(not all_ids.has(d.id), "unique talent id " + d.id)
			all_ids[d.id] = true
			for k in ["schema", "id", "revision", "track", "topic", "tags", "title_key", "icon_id", "ranks"]:
				if not d.has(k):
					check(false, "talent %s has %s" % [d.id, k])
	check(VDTalentCatalog.track_ids().size() == 15, "15 directions (naturalist, hunter, butchering added)")
	check(total < 1500, "demo catalogue stays a demo (%d)" % total)
	var syn := VDTalentCatalog.synthetic(3000)
	check(VDTalentCatalog.validate(syn).is_empty(), "synthetic graph valid")
	check(syn.synthetic and (syn.talents as Array).all(func(d: Dictionary) -> bool: return d.tags.has("synthetic") or d.tags.has("root")),
		"synthetic talents labelled")
	# the menu with a real viewport size
	var menu := VDTalents.new()
	root.add_child(menu)
	await process_frame
	await process_frame
	var v := menu.view
	check(v != null and v.count > 0 and v.size.x > 100, "talent view laid out")
	for id: String in ["adventurer", "fisher", "mage", "miner"]:
		menu.set_track(id)
		var t: Dictionary = v.track
		var states := {}
		for i in v.count:
			states[v.state[i]] = true
		check(states.size() == 3, "%s demo shows locked, available and learned" % id)
		# every single filter value and some combinations: highlighted set == independent predicate
		var cases := []
		for ty in ["", "passive", "active", "keystone"]:
			for st in [-1, 0, 1, 2]:
				cases.append({"type": ty, "state": st, "cost": 0, "topic": -1, "q": ""})
		for c in [1, 2, 3]:
			cases.append({"type": "", "state": -1, "cost": c, "topic": -1, "q": ""})
		for tp in v.topics.size():
			cases.append({"type": "", "state": 0, "cost": 0, "topic": tp, "q": ""})
		var word: String = String(t.talents[3].title).substr(0, 4)
		cases.append({"type": "", "state": -1, "cost": 0, "topic": -1, "q": word.to_upper()})
		cases.append({"type": "passive", "state": 0, "cost": 1, "topic": 1, "q": word})
		var bad := 0
		var locked_hits := 0
		for c: Dictionary in cases:
			menu.reset_filters()
			menu._pick("type", c.type)
			menu._pick("state", c.state)
			menu._pick("cost", c.cost)
			menu._pick("topic", c.topic)
			v.set_search(c.q)
			var n := 0
			for i in v.count:
				var d: Dictionary = t.talents[i]
				var want: bool = not d.tags.has("root")
				want = want and (c.q == "" or String(d.title).to_lower().contains(String(c.q).to_lower()))
				want = want and (c.type == "" or d.tags[0] == c.type)
				want = want and (c.state < 0 or _talent_state(v, t, i) == c.state)
				want = want and (c.cost == 0 or mini(int(d.ranks[0].cost), 3) == c.cost)
				want = want and (c.topic < 0 or d.topic == v.topics[c.topic].id)
				var filtering: bool = c.q != "" or c.type != "" or c.state >= 0 or c.cost > 0 or c.topic >= 0
				if filtering and want:
					n += 1
				if (v.hit[i] == 1) != (filtering and want):
					bad += 1
				if v.hit[i] == 1 and v.state[i] == VDTalentView.ST_LOCKED:
					locked_hits += 1
			if v.match_count != n:
				bad += 1
		check(bad == 0, "%s: every filter highlights exactly its matches (%d cases, %d mismatches)" % [id, cases.size(), bad])
		check(locked_hits > 0, "%s: locked matches are highlighted too" % id)
		# reset clears state and every chip
		menu._pick("type", "active")
		menu._pick("topic", 2)
		menu._search.text = "x"
		v.set_search("x")
		menu.reset_filters()
		var pressed := 0
		for row: HBoxContainer in [menu._type_row, menu._state_row, menu._cost_row, menu._topic_row]:
			for k in row.get_child_count():
				if (row.get_child(k) as Button).button_pressed != (k == 0):
					pressed += 1
		check(not v.filtering() and v.match_count == 0 and pressed == 0 and menu._search.text == "", "%s: reset clears filters and chips" % id)
		# path to the deepest locked talent: missing steps, learning them in order unlocks it
		var deep := -1
		for i in v.count:
			if v.state[i] == VDTalentView.ST_LOCKED and v.kind[i] == 2:
				deep = i
		v.select(deep)
		var miss := v.path
		check(miss.size() >= 2 and miss.has(deep), "%s: missing path to keystone (%d steps)" % [id, miss.size()])
		v.free_points = 999
		var guard := 0
		while v.state[deep] != VDTalentView.ST_AVAILABLE and guard < 200:
			guard += 1
			var learned := false
			for j in miss:
				if j != deep and v.rank[j] == 0 and v.can_learn(j):
					v.learn(j)
					learned = true
					break
			if not learned:
				break
		check(v.state[deep] == VDTalentView.ST_AVAILABLE, "%s: learning the path unlocks the keystone" % id)
		v.select(3)
		v.select(5)
		v.back()
		check(v.selected == 3, "%s: back returns to the previous talent" % id)
	# TASK-ART-011: the graph can never be lost
	v.smooth = false
	menu.set_track("adventurer")
	root.size = Vector2i(1496, 672)
	await process_frame
	await process_frame
	v.fit_all()
	await process_frame
	var cr: Rect2 = Rect2(v._canvas.position, v._canvas.size * v._canvas.scale)
	check(cr.encloses(Rect2(Vector2.ZERO, v.size)), "canvas rect covers the view (Godot culls by it)")
	v._pan(Vector2(-60, -40), Vector2.ZERO)
	cr = Rect2(v._canvas.position, v._canvas.size * v._canvas.scale)
	check(cr.encloses(Rect2(Vector2.ZERO, v.size)) and (v._canvas.position + v.size * 0.5) != Vector2.ZERO, "canvas still covers the view after a pan left / up")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lost := 0
	var uncovered := 0
	var gp := v.global_position
	for g in 150:
		var a := gp + Vector2(rng.randf_range(90, v.size.x - 20), rng.randf_range(20, v.size.y - 20))
		if g % 3 == 0:   # pinch
			_touch(1, a, true)
			_touch(2, a + Vector2(120, 0), true)
			var out := 60.0 if rng.randf() < 0.7 else -10.0
			for k in 4:
				for f in [[1, a - Vector2(out * (k + 1), 0)], [2, a + Vector2(120 + out * (k + 1), 0)]]:
					var d := InputEventScreenDrag.new()
					d.index = f[0]
					d.position = f[1]
					root.push_input(d, true)
			_touch(2, a, false)
			_touch(1, a, false)
		else:
			await _swipe(1, a, a + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(100, 900), 3, 0)
		for k in 200:
			v._process(0.05)
			if v._vel == Vector2.ZERO:
				break
		if v.any_visible() < 0:
			lost += 1
		var r2 := Rect2(v._canvas.position, v._canvas.size * v._canvas.scale)
		if not v._pending and not r2.grow(1.0).encloses(Rect2(Vector2.ZERO, v.size)):
			uncovered += 1
	check(lost == 0 and uncovered == 0, "150 random pans / pinches: never an empty graph (%d), canvas always covers the view (%d uncovered)" % [lost, uncovered])
	check(v._touches.is_empty(), "no finger left behind")
	_touch(3, gp + Vector2(300, 200), true)
	v.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(v._touches.is_empty(), "lost focus drops fingers")
	_touch(3, gp + Vector2(300, 200), false)
	v.offset = Vector2(NAN, 0)
	v._clamp_view()
	check(is_finite(v.offset.x) and v.any_visible() >= 0, "broken view numbers recover to the overview")
	v.focus(7)
	check(v.to_screen(v.pos[7]).distance_to(v.size * 0.5) < 60.0 and v.selected == 7, "focus centres the talent")
	v.fit_all()
	v.center_selected()
	check(v.to_screen(v.pos[7]).distance_to(v.size * 0.5) < 60.0, "«К выбранному» returns to the selection")
	menu._search.text = v.titles[20]
	v.set_search(v.titles[20])
	var found := v.next_match()
	check(found >= 0 and v.titles[found].contains(v.titles[20]) and v.any_visible() >= 0 and menu._nav.visible, "search jumps to a match")
	menu.reset_filters()
	check(not menu._filter_panel.visible and not menu._nav.visible, "filters folded by default")
	for id: String in VDTalentCatalog.track_ids():
		var tt := VDTalentCatalog.build(id)
		var ps := (tt.layout.positions as Dictionary).values().map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))
		var gap := INF
		for i in ps.size():
			for j in i:
				gap = minf(gap, (ps[i] as Vector2).distance_to(ps[j]))
		var noicon := (tt.talents as Array).filter(func(d: Dictionary) -> bool: return VDUI.icon(d.icon_id) == ILIcons.get_icon(&"unknown"))
		check(gap >= VDTalentCatalog.MIN_GAP - 1.0 and noicon.is_empty(), "%s: talents %.0f apart, %d without an icon" % [id, gap, noicon.size()])
	# a game source replaces the demo
	var src := TalentSource.new()
	menu.source = src
	menu.set_track("mage")
	check(v.free_points == 5 and menu._tracks().size() == 1, "talent source: tracks and points from the game")
	var av := -1
	for i in v.count:
		if v.state[i] == VDTalentView.ST_AVAILABLE and v.cost[i] <= 5:
			av = i
	v.select(av)
	menu._learn(av)
	check(src.asked == v.ids[av] and v.rank[av] == 1 and v.selected == av, "talent source: learning goes through the game")
	menu.source = null
	# synthetic: only visible cells are walked when zoomed in
	menu.set_track("synthetic")
	check(v.count == 3001, "synthetic 3000 loaded")
	v.focus(1500)
	var in_grid := 0
	for c in v._grid:
		in_grid += (v._grid[c] as PackedInt32Array).size()
	check(in_grid == v.count, "spatial grid holds every talent (%d)" % in_grid)
	v.zoom = 1.0
	v.offset = Vector2(500, 225) - v.pos[1500]   # a phone-sized 1000 x 450 view, independent of the window
	var walked := 0
	var has_focus := false
	for c in v._visible_cells(Rect2(0, 0, 1000, 450)):
		var cell: PackedInt32Array = v._grid.get(c, PackedInt32Array())
		walked += cell.size()
		has_focus = has_focus or cell.has(1500)
	check(walked > 0 and has_focus and walked < v.count / 4, "zoomed-in view walks %d of %d talents" % [walked, v.count])
	menu.queue_free()
	await process_frame


## Independent state rule (TASK-013): learned if rank > 0, available if all 'all' and one 'any' are learned.
func _talent_state(v: VDTalentView, t: Dictionary, i: int) -> int:
	if v.rank[i] > 0:
		return VDTalentView.ST_LEARNED
	var idx := {}
	for k in v.count:
		idx[t.talents[k].id] = k
	var rq: Dictionary = t.talents[i].ranks[0].requires
	for e: Dictionary in rq.get("all", []):
		if v.rank[idx[e.talent]] == 0:
			return VDTalentView.ST_LOCKED
	var any: Array = rq.get("any", [])
	if any.is_empty():
		return VDTalentView.ST_AVAILABLE
	for e: Dictionary in any:
		if v.rank[idx[e.talent]] > 0:
			return VDTalentView.ST_AVAILABLE
	return VDTalentView.ST_LOCKED


func _app_checks() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(VDPreview.SETTINGS))
	var app := VDPreview.new()
	root.add_child(app)
	await process_frame
	check(app.hud != null and app.location != null and app.camera != null, "app parts")
	check(app._walkable(VDLocation.HERO_POS.x, VDLocation.HERO_POS.z), "hero start walkable")
	check(not app._walkable(VDLocation.LAKE_C.x, VDLocation.LAKE_C.y), "lake blocked")
	check(not app._walkable(-8.6, -4.4), "house blocked")
	app.set_look(&"B", true, VDQuality.LOW)
	await process_frame
	check(app.location.style == &"B" and app.location.night, "set_look")
	var cf := ConfigFile.new()
	check(cf.load(VDPreview.SETTINGS) == OK and cf.get_value("preview", "style") == "B", "settings saved")
	check(FileAccess.file_exists(VDDiagnostics.PENDING), "crash sentinel written on preset change")
	app.diag.clear_pending()
	for id in VDPreview.PANELS:
		if ResourceLoader.exists(VDPreview.PANELS[id]):
			app.open_panel(id)
			await process_frame
			check(app._panel != null, "panel " + id)
			var full: bool = app._panel.get(&"allows_movement") != true
			check(app.get_viewport().disable_3d == full and (app._backdrop != null) == full, "panel %s: world frozen behind a full-screen menu only" % id)
			app.close_panel()
			await process_frame
			check(not app.get_viewport().disable_3d and app._backdrop == null, "panel %s closed: world renders again" % id)
	# character creator: race switch, option change, apply to the location hero, saved
	check(app.location.hero is VDHero, "location hero is a VDHero")
	app.open_panel(&"creator")
	await process_frame
	var cr := app._panel as VDCreator
	check(cr != null and cr.hero != null, "creator opened with a preview hero")
	if cr:
		cr.set_race(&"draconid")
		cr.look.horns = 2
		cr._rebuild_hero()
		await process_frame
		check(cr.hero.race() == &"draconid" and cr.hero.skeleton != null, "creator preview rebuilt as draconid")
		cr.play_anim(&"chop")
		check(cr.hero.action == &"chop", "creator animation preview")
		cr.apply()
		await process_frame
		var hh := app.location.hero as VDHero
		check(hh != null and hh.race() == &"draconid" and int(hh.look.horns) == 2, "creator look applied to the hero")
		var cf2 := ConfigFile.new()
		check(cf2.load(VDPreview.SETTINGS) == OK and String((cf2.get_value("hero", "look", {}) as Dictionary).get("race", "")) == "draconid", "hero look saved")
		check(hh.tool != &"", "hero keeps the tool after the look change")
		app.close_panel()
		await process_frame
	# hotbar: second tap on the active slot puts the item away
	var s0: VDSlot = app.hud.slots[0]
	app.hud.active_slot = 0
	app.hud._on_slot(s0)
	check(app.hud.active_slot == -1, "re-tap puts the item away")
	app.hud._on_slot(s0)
	check(app.hud.active_slot == 0, "tap selects again")
	for i in 5:
		await process_frame
	var r := app.diag.report()
	for k in ["renderer", "fps_avg", "frame_ms_p99", "draw_calls", "memory_static_mb", "not_available"]:
		check(r.has(k), "report has " + k)
	var paths := app.diag.export()
	check(not paths.is_empty(), "diagnostics export")
	for p in paths:
		check(FileAccess.file_exists(p), "exported " + p)
	app.queue_free()
	await process_frame


# ------------------------------------------------------------------ TASK-ART-011, sections 5, 6, 9, 11, 14

func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _drag_event(i: int, p: Vector2, last: Vector2) -> void:
	var d := InputEventScreenDrag.new()
	d.index = i
	d.position = p
	d.relative = p - last
	root.push_input(d, true)


## Finger down on a slot, held until the item lifts, carried to `to`, released.
func _carry(from: Vector2, to: Vector2) -> void:
	_touch(0, from, true)
	OS.delay_msec(340)
	await _frames(2)
	_drag_event(0, from.lerp(to, 0.5), from)
	await _frames(1)
	_drag_event(0, to, from.lerp(to, 0.5))
	await _frames(1)
	_touch(0, to, false)
	await _frames(3)


func _mouse(p: Vector2, down: bool, motion := false) -> void:
	var e: InputEventMouse
	if motion:
		e = InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		e = InputEventMouseButton.new()
		(e as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
		(e as InputEventMouseButton).pressed = down
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.position = p
	e.global_position = p
	root.push_input(e, true)


## Backpack, loot, stations, models, activities: no app needed.
func _menu_checks() -> void:
	root.size = Vector2i(1496, 672)
	var bags := VDBags.new()
	bags.model = VDInvModel.demo()
	root.add_child(bags)
	await _frames(3)
	var m := bags.model
	check(m.get_container(bags.bag).kind == &"backpack", "backpack opens on the main bag")
	check(bags._slots.size() == int(m.get_container(bags.bag).slots), "one bag at a time")
	for s: VDSlot in bags._slots.values():
		check(s.size.x >= 64.0, "cell is at least 64 px")
		break
	# drag with a finger: to a bag on the left, to a cell, to the quick bar
	var stone := String(m.find("rod"))
	var cell := func(id: String) -> Vector2:
		var it := m.get_item(id)
		return (bags._slots["%s:%d" % [it["in"], int(it.slot)]] as Control).get_global_rect().get_center()
	await _carry(cell.call(stone), (bags._bags["bag.belt_satchel"] as Control).get_global_rect().get_center())
	check(m.get_item(stone)["in"] == "bag.belt_satchel" and not VDTouchScroll.hold, "finger: item dropped on a bag (%s)" % bags.status)
	var wood := String(m.find("wood"))
	var was := int(m.get_item(wood).slot)
	var free := m.free_slot(bags.bag)
	check(free >= 0, "the move freed a cell")
	await _carry(cell.call(wood), (bags._slots["%s:%d" % [bags.bag, free]] as Control).get_global_rect().get_center())
	check(int(m.get_item(wood).slot) == free and was != free, "finger: item dropped on a cell")
	await _carry(cell.call(wood), bags._hot[7].get_global_rect().get_center())
	check(m.hotbar[7] == wood, "finger: item dropped on the quick bar")
	var before := m.snapshot()
	await _carry(cell.call(wood), Vector2(4, 4))
	check(m.snapshot().items == before.items and bags.selected == wood, "dropped nowhere: nothing changes, the item is chosen")
	# refusal is explained
	bags.selected = ""
	bags.show_tab(&"")
	await _frames(2)
	await _carry(cell.call(wood), (bags._bags["bag.herbalist"] as Control).get_global_rect().get_center())
	check(bags.status_bad and bags.status.contains("принимает только") and m.get_item(wood)["in"] == "bag.field", "refused drop says why")
	# a tap is still a tap, tap-tap still moves
	bags.selected = ""
	bags.show_tab(&"")
	await _frames(2)
	_touch(0, cell.call(wood), true)
	_touch(0, cell.call(wood), false)
	await _frames(2)
	check(bags.selected == wood, "tap chooses")
	var to := m.free_slot(bags.bag)
	var tp := (bags._slots["%s:%d" % [bags.bag, to]] as Control).get_global_rect().get_center()
	_touch(0, tp, true)
	_touch(0, tp, false)
	await _frames(2)
	check(int(m.get_item(wood).slot) == to, "tap, then tap a cell: moved")
	# the mouse drags at once, without a hold
	var axe := String(m.find("axe"))
	var a: Vector2 = cell.call(axe)
	var b := (bags._slots["%s:%d" % [bags.bag, m.free_slot(bags.bag)]] as Control).get_global_rect().get_center()
	var want := m.free_slot(bags.bag)
	_mouse(a, true)
	_mouse(a + Vector2(9, 0), true, true)
	await _frames(1)
	check(bags.drag.is_active(), "mouse: the item lifts at once")
	_mouse(b, true, true)
	_mouse(b, false)
	await _frames(2)
	check(int(m.get_item(axe).slot) == want and not bags.drag.is_active(), "mouse: dropped on a cell")
	# focus loss drops nothing and frees the scrollers
	_mouse(cell.call(axe), true)
	_mouse(cell.call(axe) + Vector2(9, 0), true, true)
	await _frames(1)
	bags.drag.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not bags.drag.is_active() and not VDTouchScroll.hold and int(m.get_item(axe).slot) == want, "focus lost while carrying: nothing changes")
	_mouse(Vector2.ZERO, false)
	bags.free()

	# the game's inventory through the contract: snapshots in, commands out
	var sent := []
	var game := {"rev": 4, "items": [{"id": "s1", "def": "wood", "count": 7, "in": "b1", "slot": 0}, {"id": "s2", "def": "stone", "count": 3, "in": "g1", "slot": 0}]}
	var inv := VDInvRemote.new()
	inv.view = func() -> Dictionary:
		return {"state_rev": game.rev, "limit_grams": 25000, "data": {"containers": [{"id": "b1", "kind": "backpack", "item": "bag.field", "slots": 20},
			{"id": "g1", "kind": "ground", "slots": 1}], "items": game.items, "hotbar": [null, "s1", null, null, null]}}
	inv.command = func(type: String, data: Dictionary) -> Dictionary:
		sent.append([type, data])
		if type == "inventory.move":
			game.items[0].slot = data.slot
			game.rev += 1
			return {"ok": true, "state_rev": game.rev}
		return {"ok": false, "reason": "Слишком далеко"}
	inv.refresh()
	check(inv.carry_limit() == 25000 and inv.bags().size() == 1 and int(inv.at("b1", 0).count) == 7, "remote inventory: snapshot read")
	var r := inv.move("s1", "b1", 5)
	check(r.ok and sent[0][0] == "inventory.move" and sent[0][1].state_rev == 4 and inv.state_rev == 5 and int(inv.get_item("s1").slot) == 5, "remote inventory: command with the revision, new snapshot")
	r = inv.take("s2", "all")
	check(not r.ok and r.reason == "Слишком далеко" and int(inv.get_item("s2").count) == 3, "remote inventory: refusal changes nothing")
	bags = VDBags.new()
	bags.model = inv
	root.add_child(bags)
	await _frames(2)
	check(bags._slots.size() == 20 and bags._hot.size() == 5, "backpack shows the game's 20 cells and 5 quick slots")
	bags.free()

	# loot: one, part, all, leave
	var loot := VDLoot.new()
	loot.model = VDInvModel.demo()
	root.add_child(loot)
	loot.progress[&"ground"] = 1.0
	loot.show_source(&"ground")
	await _frames(2)
	var src := loot._visible_items()
	check(src.size() == 3, "loot rows")
	var keep := String(src[0].id)
	loot.left_out[keep] = true
	loot._take(String(src[1].id), "one")
	check(int(loot.model.get_item(src[1].id).count) == 8, "loot: one")
	loot._take(String(src[1].id), "quantity", 3)
	check(int(loot.model.get_item(src[1].id).count) == 5, "loot: part")
	loot._take_all()
	check(not loot.model.get_item(keep).is_empty() and loot.model.get_item(src[1].id).is_empty(), "loot: a row left aside stays, the rest is taken")
	loot.show_source(&"deer")
	check(loot._takeable().is_empty() and loot._visible_items().is_empty(), "loot: nothing shown before butchering")
	loot.free()

	# activities: each craft has its own view, results come from the rules, new kinds can be added
	var kinds := {}
	for k: StringName in [&"forge", &"smelt", &"cook", &"fish", &"work"]:
		var act := VDActivity.create(k)
		act.size = Vector2(500, 300)
		root.add_child(act)
		var demo := VDActivityDemo.new(k, "axe")
		act.acted.connect(demo.act)
		for i in 400:
			demo.step(0.05)
			if k == &"forge":
				demo.act(&"bellows", {"on": demo.v.heat < 0.6})
				if demo.v.marker > 0.47 and demo.v.marker < 0.53:
					act.acted.emit(&"hit", {})
			elif k == &"cook" and demo.v.progress > 0.71:
				act.acted.emit(&"take", {})
			elif k == &"smelt":
				act.acted.emit(&"bellows", {"on": demo.v.heat < 0.7})
			elif k == &"fish":
				act.acted.emit(&"reel", {"on": demo.v.marker < 0.5})
			act.set_view(demo.v)
			if demo.done:
				break
		await _frames(1)
		check(demo.done and demo.quality > 0.4, "activity %s can be finished well (%.2f)" % [k, demo.quality])
		kinds[act.get_script()] = true
		act.free()
	check(kinds.size() == 5, "five different views")
	VDActivity.register(&"glass", VDActivity)
	check(VDActivity.create(&"glass") is VDActivity, "a new craft registers its own view")
	VDActivity._kinds.clear()

	# station: the work runs in the window and gives the item
	var st := VDStation.new()
	st.panel_id = &"station_smithy"
	st.model = VDInvModel.demo()
	root.add_child(st)
	st.show_tab(&"smelt")
	await _frames(1)
	st.start(st.data.recipes.filter(func(x: Dictionary) -> bool: return x.id == "ingot_copper")[0])
	check(st.activity is VDActivity.Smelt, "smelting has the furnace view")
	st._demo._finish(1.0)
	await _frames(2)
	check(st.activity == null and st.model.count_of("ingot_copper") == 1 and st._msg.contains("Отличная"), "work done: item given, result named")
	st.free()

	# the character screen of a real host never shows demo values
	var host := FakeHost.new()
	root.add_child(host)
	var ch := VDCharacter.new()
	ch.setup(host)
	root.add_child(ch)
	for t: Array in ch.tabs:
		ch.show_tab(t[0])
	check(int(ch.data.level) == 3 and (ch.data.skills as Array).is_empty() and int(ch.data.xp) == 0, "host data only, no demo values, every tab builds")
	ch.free()
	host.free()

	# models: a provider wins, null falls back to the old library
	var prov := FakeModels.new()
	VDModelSource.provider = prov
	var x := VDModelSource.creature({"id": "deer.common", "variant": &"deer.common"})
	var y := VDModelSource.creature({"id": "deer.old", "variant": &"deer.old"})
	check(x.name == "Studio" and y is CLAnimal, "model provider first, old library as the fallback")
	x.free()
	y.free()
	VDModelSource.provider = null
	root.size = Vector2i(1152, 648)


class FakeHost extends Node:
	func character_view() -> Dictionary:
		return {"level": 3}


class FakeModels extends RefCounted:
	func creature(ref: Dictionary, _lod: int) -> Node3D:
		if ref.id != "deer.common":
			return null
		var n := Node3D.new()
		n.name = "Studio"
		return n


## HUD layout, settings, developer mode, returning between menus, no leftovers (section 14).
func _ui_checks() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(VDPreview.SETTINGS))
	check(str(VDHudLayout.normalize({"scale": "x", "opacity": NAN, "items": {"stick": {"dx": 9, "s": 0}, "nope": {"dx": 1}}, "lefty": 1}))
		== str({"scale": 1.0, "opacity": 1.0, "lefty": false, "items": {"stick": {"dx": 1.0, "dy": 0.0, "s": 0.7}}}), "layout: bad stored values become safe ones")
	var hud := VDHud.new()
	root.add_child(hud)
	for sz: Vector2i in [Vector2i(1200, 540), Vector2i(1496, 672), Vector2i(1280, 720), Vector2i(1280, 960)]:
		root.size = sz
		for d: Dictionary in [{}, {"scale": 1.4}, {"scale": 0.8, "lefty": true}, {"scale": 1.3, "items": {"stick": {"dx": -1, "dy": 1, "s": 1.6}, "use": {"dx": 1, "dy": 1, "s": 1.6}, "menu": {"dx": 1, "dy": -1, "s": 1.5}}}]:
			hud.set_custom(d)
			await _frames(1)
			var scr := Rect2(Vector2.ZERO, hud.get_viewport_rect().size)
			for id: StringName in VDHudLayout.ELEMENTS:
				check(scr.encloses(hud.element_rect(id)), "layout %s %s: %s is on the screen" % [sz, d, id])
			check(Rect2(hud.joystick.position, hud.joystick.size).grow(1).encloses(hud.element_rect(&"stick")), "the stick's zone contains the stick")
	# default places do not cover each other
	root.size = Vector2i(1200, 540)
	hud.set_custom({})
	await _frames(1)
	var ids := VDHudLayout.ELEMENTS.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var ra := hud.element_rect(ids[i])
			var rb := hud.element_rect(ids[j])
			if is_equal_approx(ra.size.x, ra.size.y) and is_equal_approx(rb.size.x, rb.size.y):   # round ones: compare circles
				check(ra.get_center().distance_to(rb.get_center()) >= (ra.size.x + rb.size.x) * 0.5 - 1.0, "%s and %s apart" % [ids[i], ids[j]])
			else:
				check(not ra.grow(-1).intersects(rb), "%s and %s apart" % [ids[i], ids[j]])
	hud.free()
	root.size = Vector2i(1496, 672)

	var app := VDPreview.new()
	root.add_child(app)
	await _frames(3)
	while app.is_warming():
		await process_frame
	check(not app.dev_mode and not app._pill.visible and not app._diag_box.visible, "normal HUD: no test bar, no FPS")
	check(app.hud.top_buttons.get_child_count() == 5, "five menu buttons and the heart, none per profession")
	# the six main menus open from the HUD, each closes back to a drawn world
	var nodes0 := app.get_tree().get_node_count()
	for id: StringName in [&"inventory", &"character", &"build", &"map", &"book", &"settings"]:
		app.hud.open_menu.emit(id)
		await _frames(2)
		check(app._panel != null, "main menu %s" % id)
		app.close_panel()
		await _frames(2)
		check(app._panel == null and app.hud.visible and not app.get_viewport().disable_3d and app._backdrop == null, "%s closed: the game is back" % id)
	check(app.get_tree().get_node_count() <= nodes0 + 2, "menus leave no nodes (%d -> %d)" % [nodes0, app.get_tree().get_node_count()])
	# menu inside a menu: one backdrop, back to the same tab
	var tex0 := Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
	for i in 6:
		app.open_panel(&"character")
		(app._panel as VDMenu).show_tab(&"talents")
		app.open_panel(&"talents", &"character")
		await _frames(1)
		check(app._panel is VDTalents and (app._panel as VDMenu).nested and app.get_viewport().disable_3d, "talents over the character menu, world still off")
		app.close_panel()
		await _frames(1)
		check(app._panel is VDCharacter and (app._panel as VDMenu).tab == &"talents", "back to the same tab")
		app.close_panel()
		await _frames(2)
		check(app._panel == null and app._panel_layer.get_child_count() == 0, "nothing left in the menu layer")
	check(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT) <= tex0 + 40, "no backdrop or style pile-up (%d -> %d)" % [tex0, Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])
	# the simulation goes on behind a full-screen menu
	app.open_panel(&"map")
	check(app.location.can_process() and app.can_process() and not app.get_tree().paused, "the world keeps running behind a menu")
	var map := app._panel as VDMap
	await _frames(1)
	var c0 := map.center
	var g := map._map.get_global_rect()
	map._look(c0, 3.0)
	await _swipe(0, g.get_center(), g.get_center() + Vector2(120, 60))
	check(map.center.distance_to(c0) > 0.5, "map: one finger pans")
	var z0 := map.zoom
	_touch(0, g.get_center() - Vector2(40, 0), true)
	_touch(1, g.get_center() + Vector2(40, 0), true)
	_drag_event(1, g.get_center() + Vector2(120, 0), g.get_center() + Vector2(40, 0))
	_touch(0, g.get_center() - Vector2(40, 0), false)
	_touch(1, g.get_center() + Vector2(120, 0), false)
	check(map.zoom > z0, "map: two fingers zoom")
	map._look(Vector2(900, 900), 6.0)
	check((map.data.bounds as Rect2).has_point(map.center), "map: cannot be dragged away")
	for reg: Dictionary in map.data.regions:
		check(reg.known or String(reg.title) == "", "map: an unexplored region has no name")
	app.close_panel()
	app.open_panel(&"bestiary")
	app.open_map("Светлый лес", &"bestiary")
	await _frames(1)
	check((app._panel as VDMap).selected == "wood", "bestiary place opens on the map")
	app.close_panel()
	check(app._panel is VDBestiary, "and returns to the bestiary")
	app.close_panel()
	# settings: rows act through the host and are saved
	app.open_panel(&"settings")
	await _frames(1)
	var st := app._panel as VDSettings
	st.send(&"hud_scale", 120.0)
	st.send(&"style", &"auto")
	st.send(&"fps", 1)
	await _frames(2)
	var cf := ConfigFile.new()
	cf.load(VDPreview.SETTINGS)
	check(is_equal_approx(app.hud.custom().scale, 1.2) and app.style == &"auto" and app._diag_box.visible, "settings are applied")
	check(is_equal_approx(float(cf.get_value("interface", "hud").scale), 1.2) and cf.get_value("preview", "fps") == 1, "settings are saved")
	# layout editor: drag, size, cancel, save
	st.send(&"hud_edit", null)
	await _frames(2)
	var ed := app._panel as VDHudEditor
	check(ed != null and app.hud.visible and not app.get_viewport().disable_3d, "the editor works over the live HUD")
	var from := app.hud.element_rect(&"use").get_center()
	_touch(0, from, true)
	_drag_event(0, from + Vector2(-60, -40), from)
	_touch(0, from + Vector2(-60, -40), false)
	check(ed.selected == &"use" and app.hud.element_rect(&"use").get_center().distance_to(from + Vector2(-60, -40)) < 2.0, "editor: an element follows the finger")
	ed.cancel()
	await _frames(2)
	check(app.hud.element_rect(&"use").get_center().distance_to(from) < 1.0 and app._panel is VDSettings, "editor: cancel restores, back to the settings")
	st = app._panel as VDSettings
	st.send(&"hud_edit", null)
	await _frames(1)
	ed = app._panel as VDHudEditor
	ed.selected = &"hotbar"
	ed.resize(0.2)
	ed.save()
	await _frames(1)
	check(is_equal_approx(app.hud.custom()["items"].hotbar.s, 1.2), "editor: save keeps the size")
	(app._panel as VDSettings).send(&"dev_mode", true)
	await _frames(1)
	app.close_panel()
	check(app._pill.visible, "developer mode brings the test bar")
	app.set_dev_mode(false)
	check(not app._pill.visible, "and it goes away")
	app.queue_free()
	await _frames(2)
	app = VDPreview.new()
	root.add_child(app)
	await _frames(2)
	check(is_equal_approx(app.hud.custom()["items"].hotbar.s, 1.2) and app.style == &"auto", "layout and style survive a restart")
	app.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(VDPreview.SETTINGS))
	root.size = Vector2i(1152, 648)
	await _frames(1)


# ------------------------------------------------------------------ TASK-ART-011, sections 3, 4, 13

func _world_checks() -> void:
	# zones: data only, never denser than the forest, distinct ground, shared shaders and shapes
	var preset := VDQuality.get_preset(VDQuality.MEDIUM)
	var zones := load("res://modules/visual_direction/tests/vd_zone_shot.gd") as Script
	var counts := {}
	var grounds := {}
	for z: StringName in VDZone.DEFS:
		var def := VDZone.get_def(z)
		check(String(def.title) != "" and not (def.trees as Array).is_empty(), "zone %s is described" % z)
		for k in def.palette:
			check((VDStyle.PAL[&"B"] as Dictionary).has(k), "zone %s: %s is a palette key" % [z, k])
		for k: StringName in [&"tree", &"grass", &"flowers", &"bush", &"rock", &"mushrooms", &"reeds"]:
			check(VDZone.amount(z, k) <= VDZone.amount(VDZone.REFERENCE, k), "zone %s: %s no denser than the forest" % [z, k])
		var n := Node3D.new()
		root.add_child(n)
		counts[z] = zones.build(n, z, preset)
		n.free()
		grounds[VDZone.floor_color(z, 0.5).to_html()] = true
	check(counts.values().max() <= counts[VDZone.REFERENCE], "no zone holds more plants than the forest: %s" % counts)
	check(grounds.size() == VDZone.DEFS.size(), "every zone has its own ground colour")
	var base := VDMaterials.get_set(&"B")
	var own := VDMaterials.get_set(VDZone.style(&"snow"))
	check(own.trees == base.trees and own.lit == base.lit and own.terrain != base.terrain and own.terrain.shader == base.terrain.shader, "a zone adds two materials and no shader")
	VDMaterials.configure_look(&"B", VDStyle.look_light(&"B", 1.0, 1.0), 1.0, 1.0, preset)
	check(own.terrain.get_shader_parameter(&"tint") == base.terrain.get_shader_parameter(&"tint")
		and own.water.get_shader_parameter(&"glow_amount") == base.water.get_shader_parameter(&"glow_amount")
		and own.terrain.get_shader_parameter(&"sand") != base.terrain.get_shader_parameter(&"sand"), "look and time reach the zones, their colours stay")
	VDZone.register(&"glass_moor", {"title": "Моя зона", "palette": {"grass": "ff0000"}, "amounts": {"grass": 9.0}, "tree_amount": 5.0})
	check(VDStyle.c(VDZone.style(&"glass_moor"), "grass") == Color.html("ff0000") and VDZone.amount(&"glass_moor", &"grass") == 1.0
		and VDZone.amount(&"glass_moor", &"tree") == 1.0 and VDZone.pick_tree(&"glass_moor", 0.99) == &"pine", "the game's own zone: palette, capped density")
	VDZone._own.clear()
	check(VDZone.style(&"nowhere") == &"B", "unknown zone looks like the forest")
	for k: StringName in [&"fern", &"lily", &"grass", &"reeds"]:
		for lod in 2:
			var tris := 0
			for v in 3:
				var m := VDNature.get_mesh(k, &"B", v, lod)
				tris = maxi(tris, (m.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
			check(tris > 0 and tris <= int(VDFlora.BUDGET[k][lod]), "%s L%d: %d triangles (budget %d)" % [k, lod, tris, VDFlora.BUDGET[k][lod]])
	# ground chunks: borders of neighbours agree in height and normal
	var h := func(x: float, z: float) -> float: return sin(x * 0.7) + cos(z * 0.5)
	var paint := func(_x: float, _z: float, _y: float, _s: float) -> Array: return [Color.GREEN, Vector4(0.2, 0, 0, 0), 1.0]
	var a := VDGround.new(Rect2(0, 0, 8, 8), 1.0)
	var b := VDGround.new(Rect2(8, 0, 8, 8), 1.0)
	a.build(h, paint)
	b.build(h, paint)
	var seam := true
	for j in 9:
		seam = seam and (a._arr[Mesh.ARRAY_VERTEX][j * 9 + 8] as Vector3).is_equal_approx(b._arr[Mesh.ARRAY_VERTEX][j * 9])
		seam = seam and (a._arr[Mesh.ARRAY_NORMAL][j * 9 + 8] as Vector3).is_equal_approx(b._arr[Mesh.ARRAY_NORMAL][j * 9])
	check(seam and a.tri_count() == 128, "ground chunks join without a seam")

	# lights registered while running
	var lb := VDLightBudget.new()
	root.add_child(lb)
	lb.setup([], VDQuality.HIGH, func(_x: float, _z: float) -> float: return 0.0, true)
	lb.set_look(1.0, 0.0)
	for i in 100:
		lb.add_source({"id": "lamp%d" % i, "kind": &"lantern", "pos": Vector3(i * 3.0, 2.0, 0.0), "ground": 0.0})
	lb.focus = Vector3(150, 0, 0)
	await process_frame
	lb.settle()
	var near := true
	for sl in lb._slot:
		near = near and absf(lb.sources[sl.src].pos.x - 150.0) <= 6.0
	check(near and lb.find_children("*", "OmniLight3D", true, false).size() == VDLightBudget.MOBILE_OMNI[2] and lb._pools.multimesh.visible_instance_count == 100,
		"100 lamps of a town: %d real lights at the hero, 2 draw calls" % VDLightBudget.MOBILE_OMNI[2])
	lb.set_look(0.0, 0.0)
	check(lb.stats.lit == 0, "lanterns are off by day")
	lb.set_look(1.0, 0.0)
	var mmi := lb._pools
	lb.add_source({"id": "spell", "kind": &"magic", "pos": Vector3(150, 1, 1)})
	await process_frame
	lb.settle()
	check(lb._pools == mmi and lb._slot.any(func(sl: Dictionary) -> bool: return lb.sources[sl.src].id == "spell"), "a spell gets a real light, buffers are reused")
	lb.move_source("spell", Vector3(152, 1, 1))
	check(lb._omni.any(func(o: OmniLight3D) -> bool: return o.position == Vector3(152, 1, 1)), "a moving source takes its light along")
	for i in 100:
		lb.remove_source("lamp%d" % i)
	await process_frame
	check(lb.sources.size() == 1 and lb._slot.all(func(sl: Dictionary) -> bool: return int(sl.src) <= 0), "sources removed, no slot points past the list")
	lb.remove_source("spell")
	await process_frame
	check(lb.stats.sources == 0 and lb.stats.omni_on == 0, "nothing left")
	lb.free()

	# atmosphere: places without sky ignore the clock and never toggle fog or shadows
	var at := VDAtmosphere.new()
	root.add_child(at)
	at.setup(VDQuality.HIGH)
	at.apply(&"B", 0.0, 0.0, &"dungeon")
	var day := at.env.ambient_light_color
	var fog := at.env.fog_enabled
	at.apply(&"B", 0.0, 1.0, &"dungeon")
	check(at.env.ambient_light_color == day and at.env.fog_enabled == fog, "a dungeon looks the same at noon and at night")
	at.apply(&"B", 0.0, 0.0)
	check(at.env.ambient_light_color != day and at.sun.light_energy > 1.0 and at.env.fog_enabled == fog, "back on the surface by day")
	at.free()

	# cutaway: walls keep their base inside, no dither anywhere
	var occ := VDOcclusion.new()
	var cam := Camera3D.new()
	var hero := Node3D.new()
	for n: Node in [occ, cam, hero]:
		root.add_child(n)
	occ.enabled = false
	occ.camera = cam
	occ.target = hero
	cam.look_at_from_position(Vector3(0, 12, 9), Vector3.ZERO)
	var mat := VDMaterials.copy_of(base.lit)
	occ.add_building([mat], [], Transform3D(), Vector3(3, 1.5, 3), Transform3D(), Vector3(3, 0, 3))
	occ.update(0.1)
	check(is_equal_approx(mat.get_shader_parameter(&"vd_keep_y"), VDOcclusion.KEEP_BASE), "inside: walls stay whole up to %.1f m" % VDOcclusion.KEEP_BASE)
	hero.position = Vector3(0, 0, -9)
	occ.update(0.1)
	check(float(mat.get_shader_parameter(&"vd_keep_y")) < -100.0, "outside: the whole height may open")
	for f in ["vd_lit", "vd_foliage"]:
		var code := FileAccess.get_file_as_string("res://modules/visual_direction/shaders/%s.gdshader" % f)
		check(code.contains("!IN_SHADOW_PASS") and not code.contains("bayer"), "%s: shadows are never cut, no dither" % f)
	for n: Node in [occ, cam, hero]:
		n.free()

## G01: execute the app path, including the parts that used to persist a
## transient look, hide the directional and skip rollback on Android Back.
func _g01_checks() -> void:
	var mobile := VDQuality.simulate_mobile
	VDQuality.simulate_mobile = true
	VDQuality.overrides = {}
	var app := VDPreview.new()
	root.add_child(app)
	await process_frame
	var sun := app.location.sun
	var rebuilds := [0]
	app.location.rebuilt.connect(func() -> void: rebuilds[0] += 1)
	for q in 4:
		app.set_look(&"B", false, q, &"day")
		var count: int = rebuilds[0]
		for style in [&"B", &"C"]:
			for tod in [&"day", &"evening", &"night", &"day"]:
				app.set_look(style, tod == &"night", q, tod)
				app.location.snap_look()
				var expected := VDStyle.look_light(&"B", float(style == &"C"), VDLocation.DUSK[tod])
				check(is_equal_approx(sun.light_energy, expected.sun_energy) and sun.light_color.is_equal_approx(VDStyle.lc(expected.sun)), "G01 palette and energy")
				check(sun.rotation_degrees.is_equal_approx(Vector3(expected.sun_angle.x, expected.sun_angle.y, 0)), "G01 direction")
			for shadows in [true, false]:
				var normal := {"sun_shadow": shadows}
				app.apply_overrides(normal, &"night", "reference")
				app.location.snap_look()
				var ref := sun.light_energy
				var keys := VDShaderWarmup.play_states(app.location.preset)
				for change: Dictionary in [{"sun": false}, {"sun_energy": 0.001}, {}]:
					app.apply_overrides(normal.merged(change), &"night", "test")
					app.location.snap_look()
					var target: float = change.get("sun_energy", ref) if change.get("sun", true) else 0.0
					check(sun == app.location.sun and sun.is_visible_in_tree() and is_equal_approx(sun.light_energy, target), "G01 single directional, exact energy")
					check(sun.shadow_enabled == (shadows and q > 0) and keys == VDShaderWarmup.play_states(app.location.preset), "G01 shadow pass and warm key stable")
					check(not app.location.env.glow_enabled and root.msaa_3d == (Viewport.MSAA_2X if q >= 2 else Viewport.MSAA_DISABLED), "G01 mobile targets")
				app.apply_overrides({}, &"night", "restore")
		check(rebuilds[0] == count, "G01 no rebuild on light changes")
	app.apply_overrides({"omni": 0}, &"evening", "saved")
	app.open_panel(&"night_test")
	app._panel.call("run")
	await create_timer(0.5).timeout
	check(app._in_test and app.time_of_day == &"night", "G01 panel started")
	var cf := ConfigFile.new()
	check(cf.load(VDPreview.SETTINGS) == OK and cf.get_value("preview", "time") == "evening", "G01 transient overrides not saved")
	app._back()
	await process_frame
	check(not app._in_test and app.time_of_day == &"evening" and VDQuality.overrides == {"omni": 0}, "G01 Back restores the old state")
	# Simulate an abnormal foreground end AFTER the initial preset sentinel
	# expired. Leave a real journal on disk for the next app instance.
	app.diag.clear_pending()
	app.apply_overrides({"sun": false}, &"night", "interrupted")
	app.session.enabled = false
	app.free()
	await process_frame
	app = VDPreview.new()
	root.add_child(app)
	await process_frame
	check(app.quality == VDQuality.LOW and app.time_of_day == &"day" and VDQuality.overrides == {"scale": 1.0}, "G01 recovered on day LOW")
	check(root.scaling_3d_scale == 1.0 and root.msaa_3d == 0 and not app.location.sun.shadow_enabled, "G01.2 no scaled target on recovery")
	var events: Array = app.session.previous.events
	var changes := events.filter(func(e): return e.kind == "before_configure")
	check(not changes.is_empty() and changes[-1].info.overrides.sun == false, "G01 persisted before the suspect operation")
	app.export_report()
	check(app.diag.report().previous_session.abnormal and app.diag.report().last_crash_session.events == events, "G01 export previous session")
	app.diag.clear_pending()
	app.free()
	await process_frame
	app = VDPreview.new()
	root.add_child(app)
	await process_frame
	app.apply_overrides({}, &"day", "reset")
	check(app.quality == VDQuality.LOW and root.scaling_3d_scale == 1.0, "G01.2 recovery persists on ordinary restart")
	app.set_look(&"B", false, VDQuality.MEDIUM, &"day")
	check(is_equal_approx(root.scaling_3d_scale, 0.85), "G01.2 explicit preset clears recovery")
	app.diag.clear_pending()
	app.free()
	VDQuality.simulate_mobile = mobile
	for path in [VDSessionLog.CURRENT, VDSessionLog.PREVIOUS, VDSessionLog.CRASH, VDPreview.SETTINGS]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _scale_checks() -> void:
	var mobile := VDQuality.simulate_mobile
	VDQuality.simulate_mobile = true
	VDQuality.overrides = {}
	var view := SubViewport.new()
	view.size = Vector2i(481, 271)
	root.add_child(view)
	var events := []
	var observe := func(kind: String, current: Dictionary, target: Dictionary) -> void:
		events.append(kind)
		if kind == "before_scale":
			check(current.scale == view.scaling_3d_scale and current.msaa_enum == 0, "G01.2 logged before setter, MSAA already off")
		if kind == "scale_set":
			check(current.scale == target.scale, "G01.2 scale readback")
	VDRenderTarget.apply(view, 1.0, 2, false, true, observe)
	events.clear()
	VDRenderTarget.apply(view, 0.75, 2, false, true, observe)
	check(events == ["before_msaa", "msaa_set", "before_scale", "scale_set"], "G01.2 disable before downscale")
	check(VDRenderTarget.snapshot(view).internal_px_est == [360, 203], "G01.2 bilinear pixel truncation")
	events.clear()
	VDRenderTarget.apply(view, 0.75, 2, false, true, observe)
	check(events.is_empty(), "G01.2 no redundant setters")
	VDRenderTarget.apply(view, 1.0, 2, false, true, observe)
	check(events == ["before_scale", "scale_set", "before_msaa", "msaa_set"], "G01.2 restore native before MSAA")
	VDRenderTarget.apply(view, 1.0, 2, true, true)
	check(view.msaa_3d == Viewport.MSAA_DISABLED, "G01.2 post path protected")
	check(VDRenderTarget.samples(2, 0.75, true, false) == 2, "G01.2 other renderers unaffected")
	view.free()
	for q in 4:
		for scale in [0.5, 0.75, 1.0]:
			for glow in [false, true]:
				VDQuality.overrides = {"scale": scale, "glow": glow}
				var preset := VDQuality.get_preset(q)
				var expected := 2 if q >= 2 and scale == 1.0 and not glow else 0
				check(preset.msaa == expected, "G01.2 effective MSAA")
				for state: Dictionary in VDShaderWarmup.play_states(preset):
					check(state.msaa == expected, "G01.2 warm targets follow main viewport")
	VDQuality.overrides = {}
	var cfg := ConfigFile.new()
	cfg.set_value("preview", "quality", VDQuality.ULTRA)
	cfg.set_value("preview", "style", "C")
	cfg.set_value("preview", "time", "evening")
	cfg.save(VDPreview.SETTINGS)
	var request := ConfigFile.new()
	request.set_value("trial", "index", 1)
	request.save(VDPreview.TRIAL_PATH)
	check(VDPreview.consume_trial(true).is_empty() and not FileAccess.file_exists(VDPreview.TRIAL_PATH), "G01.2 recovery takes priority")
	request.save(VDPreview.TRIAL_PATH)
	# Start from native size and verify the actual persisted ordering.
	root.scaling_3d_scale = 1.0
	var app := VDPreview.new()
	root.add_child(app)
	await process_frame
	check(app.time_of_day == &"night" and app.style == &"C" and not FileAccess.file_exists(VDPreview.TRIAL_PATH), "G01.2 one-shot consumed before setup")
	check(root.scaling_3d_scale == 0.75 and root.msaa_3d == 0 and app.location.sun.shadow_enabled, "G01.2 trial on ULTRA")
	var journal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(VDSessionLog.CURRENT))
	var kinds: Array = journal.events.map(func(e): return e.kind)
	check(kinds.has("before_scale") and kinds.find("before_scale") < kinds.find("scale_set") and kinds.find("scale_set") < kinds.find("before_world_draw"), "G01.2 durable markers")
	app.apply_overrides({"sun": false}, &"night", "moon")
	check(app.location.sun.visible and app.location.sun.light_energy == 0 and root.scaling_3d_scale == 0.75, "G01.2 moon regression")
	app.apply_overrides({}, &"night", "restore")
	check(app.location.sun.light_energy > 0 and root.scaling_3d_scale == 0.75, "G01.2 no hidden scale rollback")
	cfg.load(VDPreview.SETTINGS)
	check(cfg.get_value("preview", "time") == "evening", "G01.2 previous time preserved")
	app.diag.clear_pending()
	app.free()
	await process_frame
	app = VDPreview.new()
	root.add_child(app)
	await process_frame
	check(app.scale_trial.is_empty() and app.time_of_day == &"evening" and root.scaling_3d_scale == 1.0 and root.msaa_3d == Viewport.MSAA_2X, "G01.2 normal next launch")
	app.diag.clear_pending()
	app.free()
	VDQuality.simulate_mobile = mobile
	for path in [VDSessionLog.CURRENT, VDSessionLog.PREVIOUS, VDSessionLog.CRASH, VDPreview.SETTINGS]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
