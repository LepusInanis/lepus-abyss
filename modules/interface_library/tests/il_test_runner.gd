extends SceneTree
## Interface library tests (headless):
##   godot --headless --path <sandbox> --script res://modules/interface_library/tests/il_test_runner.gd
## Exit code 0 = all checks passed. Writes a short report to stdout.
##
## Checks: every game id of codex/living-world-0.4.0 has an icon; every registry entry has a
## 128 px PNG with a transparent border and visible content; the resolver maps the game's
## keys; theme and every component build and react; item models are sane.

## Game ids copied from codex/living-world-0.4.0 (catalog.gd, settlement.gd, mastery.gd,
## vitals.gd, traveler.gd, garden.gd). Update together with the game.
const GAME_ITEMS := ["wood", "stone", "board", "fiber", "radish", "wheat", "berry", "perch", "mullet", "trout", "moonfish",
	"supper", "stew", "quartz", "resin", "shell", "bait", "meat"]
const GAME_TOOLS := ["axe", "pick", "spade", "hoe", "rod"]
const GAME_PIECES := ["base", "wall", "floor", "roof", "door", "window", "fence", "chest", "bench", "fire"]
const GAME_STATIONS := ["hand", "bench", "fire"]
const GAME_SKILLS := ["logging", "mining", "building", "craft", "farm", "fish", "explore"]
const GAME_NEEDS := ["health", "stamina", "food", "water", "fatigue", "temperature"]
const GAME_OUTFITS := ["traveler", "farmer", "miner", "fisher", "abyss"]
const GAME_CROPS := ["radish", "wheat", "berry"]
const GAME_ACTIONS := ["chop", "mine", "dig", "till", "sow", "water", "harvest", "fish", "build", "craft", "eat", "rest",
	"sleep", "sit", "camp", "pack", "collect", "attack", "evade", "interact", "place", "rotate", "take", "put", "open", "door"]

var checks := 0
var failures: PackedStringArray = []
var weapons_expected := false


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures.append(what)


func _initialize() -> void:
	weapons_expected = ResourceLoader.exists("res://modules/weapon_library/core/weapon_library.gd") and DirAccess.dir_exists_absolute("res://modules/interface_library/icons/weapon")
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	_test_game_ids()
	_test_icon_files()
	_test_resolver()
	_test_style()
	_test_models()
	await _test_components()
	print("IL tests: %d checks, %d failures, %d ms" % [checks, failures.size(), Time.get_ticks_msec() - t0])
	for f in failures.slice(0, 40):
		print("  FAIL ", f)
	quit(0 if failures.is_empty() else 1)


func _test_game_ids() -> void:
	for id in GAME_ITEMS:
		ok(ILIcons.resolve(id) == StringName(id), "item id " + id)
		ok(ILIconDB.all()[StringName(id)].game == "codex", "item marked codex " + id)
	for t in GAME_TOOLS:
		for g in 3:
			ok(ILIcons.resolve("%s%d" % [t, g]) == StringName("tool_%s_%d" % [t, g]), "recipe key %s%d" % [t, g])
			ok(ILIcons.tool(StringName(t), g) != ILIcons.get_icon(ILIcons.UNKNOWN), "tool icon %s %d" % [t, g])
	for p in GAME_PIECES:
		ok(ILIcons.piece(StringName(p)) != ILIcons.get_icon(ILIcons.UNKNOWN), "piece " + p)
	for s in GAME_STATIONS:
		ok(ILIcons.station(StringName(s)) != ILIcons.get_icon(ILIcons.UNKNOWN), "station " + s)
	for s in GAME_SKILLS:
		ok(ILIcons.skill(StringName(s)) != ILIcons.get_icon(ILIcons.UNKNOWN), "skill " + s)
	for n in GAME_NEEDS:
		ok(ILIcons.need(StringName(n)) != ILIcons.get_icon(ILIcons.UNKNOWN), "need " + n)
		ok(ILStyle.METER.has(StringName(n)), "meter colour " + n)
	for o in GAME_OUTFITS:
		ok(ILIcons.outfit(StringName(o)) != ILIcons.get_icon(ILIcons.UNKNOWN), "outfit " + o)
	for c in GAME_CROPS:
		ok(ILIcons.has_icon(StringName("seed_" + c)), "seed " + c)
	for a in GAME_ACTIONS:
		ok(ILIcons.action(StringName(a)) != ILIcons.get_icon(ILIcons.UNKNOWN), "action " + a)


func _test_icon_files() -> void:
	ok(FileAccess.file_exists(ILIcons.ROOT + "unknown.png"), "unknown.png exists")
	var cats := ILIcons.categories()
	for id: StringName in ILIconDB.all():
		var e: Dictionary = ILIconDB.all()[id]
		ok(cats.has(e.category), "known category " + id)
		ok(e.quality >= 0 and e.quality < ILStyle.QUALITY.size(), "quality range " + id)
		ok(String(e.name) != "", "name " + id)
		if e.category == &"weapon" or id == &"skill_combat":
			if not weapons_expected:
				continue
		var path := ILIcons.path_of(id)
		ok(FileAccess.file_exists(path), "file " + path)
		ok(ResourceLoader.exists(path), "imported " + path)
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null or img.is_empty():
			ok(false, "png loads " + path)
			continue
		ok(img.get_width() == ILIcons.SIZE and img.get_height() == ILIcons.SIZE, "128 px " + id)
		ok(img.detect_alpha() != Image.ALPHA_NONE, "has alpha " + id)
		var corner := 0.0
		for p in [Vector2i(0, 0), Vector2i(127, 0), Vector2i(0, 127), Vector2i(127, 127)]:
			corner = maxf(corner, img.get_pixelv(p).a)
		ok(corner < 0.05, "transparent corners " + id)
		var covered := 0
		for y in range(0, 128, 4):
			for x in range(0, 128, 4):
				if img.get_pixel(x, y).a > 0.5:
					covered += 1
		ok(covered > 40, "visible content (%d samples) %s" % [covered, id])
		ok(covered < 1000, "not a full square %s" % id)


func _test_resolver() -> void:
	ok(ILIcons.resolve("nonsense_id") == ILIcons.UNKNOWN, "unknown id")
	ok(ILIcons.get_icon("nonsense_id") != null, "unknown id gives a texture")
	ok(ILIcons.resolve("axe") == &"tool_axe_0", "bare tool key")
	ok(ILIcons.resolve("pickaxe2") == &"tool_pick_2", "library tool name")
	ok(ILIcons.resolve("station_bench") == &"piece_bench", "station alias")
	ok(ILIcons.resolve("logging") == &"skill_logging", "skill by short id")
	ok(ILIcons.name_of("supper") == "Уха", "Russian name")
	ok(ILIcons.quality_of("moonfish") == 2, "fish rarity quality")
	ok(ILIcons.category_of("perch") == &"fish", "category")
	ILIcons.clear_cache()
	var a := ILIcons.get_icon(&"wood")
	ok(a != null and ILIcons.get_icon(&"wood") == a, "cache returns the same texture")
	ok(ILIcons.cache_size() == 1, "lazy cache")
	ok(ILIcons.list(&"fish").size() >= 4, "list by category")


func _test_style() -> void:
	var t := ILStyle.theme()
	ok(t != null and t.has_stylebox(&"normal", &"Button"), "theme buttons")
	ok(t.has_stylebox(&"tab_selected", &"TabContainer"), "theme tabs")
	ok(t.has_stylebox(&"panel", &"TooltipPanel"), "theme tooltip")
	ok(ILStyle.theme() == t, "theme cached")
	ILStyle.ui_scale = 1.5
	ok(ILStyle.theme() != t and ILStyle.px(10) == 15.0, "ui_scale rebuilds")
	ILStyle.ui_scale = 1.0
	ok(ILStyle.quality_for_rarity("редкий") == 2 and ILStyle.quality_for_rarity("необычная") == 1 and ILStyle.quality_for_rarity("обычный") == 0, "rarity words")
	ok(ILStyle.quality_for_grade(2) == 2 and ILStyle.quality_for_grade(9) == 2, "grades")
	# contrast of text on panels (WCAG-like luminance ratio)
	ok(_contrast(ILStyle.TEXT, ILStyle.PANEL) > 7.0, "text contrast")
	ok(_contrast(ILStyle.TEXT_DIM, ILStyle.BG) > 4.5, "dim text contrast")
	ok(ILStyle.ACTION_BUTTON >= ILStyle.TOUCH_MIN and ILStyle.SLOT >= ILStyle.TOUCH_MIN, "touch targets >= 48")


func _contrast(a: Color, b: Color) -> float:
	var la := a.srgb_to_linear().get_luminance() + 0.05
	var lb := b.srgb_to_linear().get_luminance() + 0.05
	return maxf(la, lb) / minf(la, lb)


func _test_models() -> void:
	for id: StringName in ILItemModels.MODELS:
		var m := ILItemModels.get_mesh(id, 0)
		var m1 := ILItemModels.get_mesh(id, 1)
		ok(m.get_surface_count() == 1, "one surface " + id)
		ok(m.surface_get_material(0) == CLMaterials.body(), "shared material " + id)
		var aabb := m.get_aabb()
		ok(aabb.size.y > 0.02 and aabb.size.y < 0.6 and aabb.size.x < 0.7, "size %s %s" % [id, aabb.size])
		ok(aabb.position.y > -0.08, "rests on the ground " + id)
		var t0 := m.surface_get_array_len(0) / 3
		var t1 := m1.surface_get_array_len(0) / 3
		ok(t0 < 2500, "lod0 budget %s %d" % [id, t0])
		ok(t1 <= t0, "lod1 not heavier %s" % id)
		ok(ILItemModels.get_mesh(id, 0) == m, "cached " + id)


func _test_components() -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	var ui := Control.new()
	ui.size = Vector2(1280, 720)
	ui.theme = ILStyle.theme()
	root.add_child(ui)
	# slot
	var s := ILSlot.new()
	ui.add_child(s)
	s.set_item(&"tool_axe_2", 1, -1, 0.5)
	ok(s.get_quality() == 2 and not s.is_empty(), "slot quality from registry")
	s.set_item(&"wood", 12, 3)
	ok(s.get_quality() == 3 and s.count == 12, "slot explicit quality")
	var got := []
	s.pressed.connect(func(x: ILSlot) -> void: got.append(x))
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	s._gui_input(ev)
	ok(s._can_drop_data(Vector2.ZERO, {"il_slot": ILSlot.new()}), "slot accepts a drop")
	ok(not s._can_drop_data(Vector2.ZERO, {"il_slot": s}), "no drop on itself")
	s.clear()
	ok(s.is_empty() and s._get_drag_data(Vector2.ZERO) == null, "empty slot does not drag")
	# meter
	var hp := ILMeter.create(&"health", 100)
	ui.add_child(hp)
	await process_frame
	var emptied := [false]
	hp.emptied.connect(func() -> void: emptied[0] = true)
	hp.set_value(40)
	ok(is_equal_approx(hp.ratio(), 0.4) and hp._trail >= 99.0, "meter keeps a damage trail")
	hp.set_value(-5)
	ok(emptied[0] and hp.value == 0.0, "meter clamps and emits emptied")
	for i in 90:
		hp._process(1.0 / 30.0)
	ok(is_equal_approx(hp._shown, 0.0) and is_equal_approx(hp._trail, 0.0), "meter animation settles")
	var xp := ILMeter.create(&"xp", 200, 50)
	ok(xp.style == ILMeter.Style.XP and xp.warn_below == 0.0, "xp style")
	ok(ILMeter.create(&"temperature", 1.0).style == ILMeter.Style.RANGE, "temperature range style")
	# tooltip
	var tip := ILTooltip.for_item(&"tool_axe_2", "Рубит деревья.", [["Прочность", "30/36"]])
	ui.add_child(tip)
	await process_frame
	tip.show_near(Rect2(1250, 5, 20, 20))
	await process_frame
	var tr := tip.get_global_rect()
	ok(tr.position.x >= 0 and tr.end.x <= 1280.5 and tr.position.y >= 0 and tr.end.y <= 720.5, "tooltip stays on screen %s" % tr)
	ok(tr.size.y < 400 and tr.size.x < 400, "tooltip compact %s" % tr.size)
	# toast merging
	var toast := ILToast.new()
	ui.add_child(toast)
	toast.item(&"wood", 1)
	toast.item(&"wood", 2)
	toast.item(&"stone", 1)
	ok(toast.get_child_count() == 2 and toast._rows[0].amount == 3, "toasts merge equal items")
	for i in 8:
		toast.message("m%d" % i)
	ok(toast._rows.size() <= toast.max_visible, "toast limit")
	# grid
	var g := ILInventoryGrid.new()
	g.slot_count = 12
	g.columns = 4
	ui.add_child(g)
	g.set_stacks(ILInventoryGrid.stacks_from_bag({"wood": 5, "stone": 0, "berry": 2}))
	ok(g.slots.size() == 12 and g.slots[0].item_id == &"berry" and g.slots[1].item_id == &"wood" and g.slots[2].is_empty(), "bag to stacks")
	var moved := []
	g.moved.connect(func(a: int, b: int) -> void: moved.append([a, b]))
	g.slots[5].dropped.emit(g.slots[0], g.slots[5])
	ok(moved == [[0, 5]], "grid reports moves")
	g.select(3)
	ok(g.slots[3].selected and g.selected == 3, "grid selection")
	# action button
	var b := ILActionButton.create(&"chop", "Рубить", true)
	ui.add_child(b)
	b.position = Vector2(100, 100)
	await process_frame
	var pressed := [0]
	b.pressed.connect(func() -> void: pressed[0] += 1)
	b._press()
	b._release()
	ok(pressed[0] == 1, "action button press")
	b.disabled = true
	b._press()
	ok(pressed[0] == 1, "disabled button ignores")
	ok(b._has_point(b._centre() + Vector2(b._radius() + 5, 0)) and not b._has_point(Vector2(-200, -200)), "round hit area with margin")
	b.cooldown_time = 1.0
	b.set_cooldown(1.0)
	b._process(0.5)
	ok(absf(b.cooldown - 0.5) < 0.01, "cooldown counts down")
	# tutorial
	var tut := ILTutorial.new()
	ui.add_child(tut)
	var target := Button.new()
	target.position = Vector2(600, 300)
	target.size = Vector2(80, 40)
	ui.add_child(target)
	await process_frame
	tut.size = Vector2(1280, 720)
	tut.show_step(target, "Шаг", "Текст", 1, 3)
	await process_frame
	ok(not tut._has_point(Vector2(640, 320)), "spotlight lets touches through")
	ok(tut._has_point(Vector2(50, 50)), "outside is blocked")
	ok(tut._step.text == "1 / 3" and tut._panel.position.y > 300, "callout below the target")
	# panel
	var p := ILPanel.create("Сумка", &"action_bag")
	ui.add_child(p)
	ok(p.title_label.text == "Сумка" and p.content != null, "panel")
	# objective marker (needs a camera)
	var cam := Camera3D.new()
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(cam)
	cam.position = Vector3(0, 10, 10)
	cam.look_at(Vector3.ZERO)
	cam.current = true
	var m := ILObjectiveMarker.new()
	ui.add_child(m)
	m.world_position = Vector3.ZERO
	m.height_offset = 0.0
	await process_frame
	m._process(0.016)
	ok(m._on_screen, "marker on screen")
	m.world_position = Vector3(0, 0, 80)
	m._process(0.016)
	ok(not m._on_screen, "marker behind camera sticks to the edge")
	ui.queue_free()
	world.queue_free()
	await process_frame
