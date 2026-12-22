extends SceneTree
const Creator := preload("res://modules/ui/creator.gd")
const Main := preload("res://main.gd")
var c := Creator.new()
var cases := 0

func _initialize() -> void:
	run.call_deferred()

func touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = down
	root.push_input(e,true)

func slide(s: HSlider, vertical: bool) -> void:
	var area := c._opts.get_parent().get_parent() as ScrollContainer
	area.ensure_control_visible(s)
	await process_frame
	var r := s.get_global_rect()
	var p := r.get_center()
	assert(area.get_global_rect().has_point(p))
	var start := area.scroll_vertical
	var value := s.value
	var drag := InputEventScreenDrag.new()
	drag.position = p + (Vector2(2,55 if start>30 else -55) if vertical else Vector2(r.size.x*.48,3))
	touch(p,true)
	root.push_input(drag,true)
	touch(drag.position,false)
	await process_frame
	if vertical:
		assert(s.value==value and area.scroll_vertical!=start)
	else:
		assert(s.ratio>.9 and area.scroll_vertical==start)

func arrays() -> Array:
	return c.portrait.model.find_child("Body",true,false).mesh.surface_get_arrays(0)

func check_outfit(a: Array, outfit: int) -> void:
	var found := {}
	var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var tags: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in tags.size():
		var dye := roundi(tags[i].y*16)
		if dye in [1,2,3,4]:
			var desired := Color(VDRaces.OUTFITS[outfit][dye])
			assert(colors[i].to_html(false)==desired.to_html(false))
			found[dye] = true
	assert(found.size()==4)

func check_options() -> void:
	for row in c._opts.get_children():
		if row.is_queued_for_deletion() or not row.has_meta("appearance"):
			continue
		var key: String = row.get_meta("appearance")
		var signatures := {}
		for i in row.get_child_count():
			row.get_child(i).pressed.emit()
			c._process(.016)
			assert(c.portrait.look[key]==i)
			var a := arrays()
			var h := hash([a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_COLOR],a[Mesh.ARRAY_INDEX]])
			assert(not signatures.has(h),"%s %s %d"%[c.look.race,key,i])
			signatures[h] = true
			if key=="outfit":
				check_outfit(a,i)
			if key in ["covering","eyes","hair_color"]:
				var channel: int = {"eyes":5,"hair_color":6,"covering":7}[key]
				var palette := Creator.Rig.Studio.Look.palette(c.look)
				assert(palette[channel].to_html(false)==VDRaces.OPTIONS[c._race()][key][i][1])
			if key=="hair" and c._race()==&"human":
				for button: Button in c.hair_row.get_children():
					assert(button.disabled==(i==3 and c.details.sex=="f"))
			if key=="hair" and c._race()==&"lepus":
				var tags: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
				var visible := false
				for j in a[Mesh.ARRAY_INDEX]:
					if roundi(tags[j].x*16)==9:
						visible = true
						break
				assert(visible==(i!=0))
			cases += 1
		await process_frame

func run() -> void:
	root.add_child(c)
	c.nickname.text = "Лира"
	var game := Main.Journey.new("Лес",3,true)
	c.applied.connect(func(look: Dictionary) -> void:
		assert(game.identity.restore({"name":c.nickname.text,"style":c.details,"look":look,"race":String(look.race)})))
	for race in VDRaces.IDS:
		for sex in ["m","f"]:
			c.details.sex = sex
			c.details.tail = 1.0
			c.set_race(race)
			await process_frame
			await process_frame
			var sliders := c._opts.find_children("*","HSlider",true,false)
			assert(sliders.size()==(2 if race==&"human" else 3))
			var faces := {}
			for button: Button in c._opts.find_children("*","Button",true,false):
				if button.text in ["Мягкое","Спокойное","Серьёзное","Хмурое","Грозное"] and not button.get_parent().has_meta("appearance"):
					button.pressed.emit()
					c._process(.016)
					faces[hash(arrays()[Mesh.ARRAY_VERTEX])] = true
			assert(faces.size()==5)
			for s: HSlider in sliders:
				var before := hash(arrays()[Mesh.ARRAY_VERTEX])
				await slide(s,false)
				if s.min_value<.9:
					assert(hash(arrays()[Mesh.ARRAY_VERTEX])!=before)
			assert(c.look.build>.9 and c.portrait.look.build==c.look.build)
			assert(c.look.height>1.04 and is_equal_approx(c.portrait.model.scale.y,c.look.height))
			if race!=&"human":
				assert(c.details.tail>1.20 and c.details.tail==c.portrait.details.tail)
			await slide(sliders.back(),true)
			await check_options()
			c.apply()
			var restored := Main.SaveSlot.new().decode_text(Main.SaveSlot.serialize(game))
			assert(restored and restored.identity.appearance==c.look)
			assert(restored.identity.style==c.details)
			await process_frame
	c.free()
	print("CC01 PASS · %d options, touch drag, scroll, apply and save"%cases)
	quit()
