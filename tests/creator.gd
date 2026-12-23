extends SceneTree
## CC01. Use actual pointer events in the scroll area, then inspect the rendered
## surface inputs, the field rig and the save. No mocks of the Studio models.
const Main := preload("res://main.gd")
const Creator := Main.Creator
const Rig := Creator.Rig
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	run.call_deferred()

func touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.index = 1
	e.pressed = down
	root.push_input(e,true)

func drag(p: Vector2, end: Vector2) -> void:
	touch(p,true)
	var e := InputEventScreenDrag.new()
	e.position = end
	e.relative = end-p
	e.index = 1
	root.push_input(e,true)
	touch(end,false)

func click(button: Button) -> void:
	for pressed in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = button.get_global_rect().get_center()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		root.push_input(e,true)

func surface(rig: Rig) -> Array:
	return rig.model.find_child("Body",true,false).mesh.surface_get_arrays(0)

func has_part(a: Array, part: int) -> bool:
	var tags: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in a[Mesh.ARRAY_INDEX]:
		if roundi(tags[i].x*16)==part:
			return true
	return false

func has_dye(a: Array, part: int, expected: Color) -> bool:
	var tags: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i in a[Mesh.ARRAY_INDEX]:
		if roundi(tags[i].y*16)!=part:
			continue
		var diff := colors[i]-expected
		if maxf(absf(diff.r),maxf(absf(diff.g),absf(diff.b)))<0.005:
			return true
	return false

func options(c: Creator) -> void:
	var area: ScrollContainer = c._opts.get_parent().get_parent()
	for row in c._opts.get_children():
		if not row.has_meta("appearance"):
			continue
		var name: String = row.get_meta("appearance")
		var seen := {}
		for i in row.get_child_count():
			var button := row.get_child(i) as Button
			area.ensure_control_visible(button)
			await process_frame
			var p := button.get_global_rect().get_center()
			check(area.get_global_rect().has_point(p),"reachable "+name)
			touch(p,true)
			touch(p,false)
			await process_frame
			check(c.look[name]==i and button.button_pressed and c.portrait.look[name]==i,"binding "+name)
			var a := surface(c.portrait)
			if name=="outfit":
				var strip := button.get_child(0)
				for dye in 4:
					var color := (strip.get_child(dye) as ColorRect).color
					check(color==Color(VDRaces.OUTFITS[i][dye+1]) and has_dye(a,dye+1,color),"four swatches")
			var key := hash([a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_COLOR],a[Mesh.ARRAY_INDEX]])
			check(not seen.has(key),"distinct "+str(c._race())+" "+name+" "+str(i))
			seen[key] = true
			if name in ["eyes","hair_color","covering","outfit"]:
				var part: int = {"eyes":5,"covering":7,"outfit":1,"hair_color":6}[name]
				var col: Color = button.get_theme_stylebox("pressed").bg_color
				check(has_dye(a,part,col),"swatch "+name+" "+str(i))
			if name=="hair":
				var hare := c._race()==&"lepus"
				check(has_part(a,9 if hare else 3)==(i!=(0 if hare else 3)),"hair triangles")

func sliders(c: Creator) -> void:
	var area: ScrollContainer = c._opts.get_parent().get_parent()
	area.scroll_vertical = 0
	await process_frame
	var sliders := c._opts.find_children("*","HSlider",true,false).filter(func(s: Node) -> bool: return s.is_visible_in_tree())
	check(c._bust_row.visible==(c.details.sex=="f"),"bust slider availability")
	check(sliders.size()==(2 if c._race()==&"human" else 3)+int(c.details.sex=="f"),"racial sliders")
	var rig := c.portrait
	var initial := rig.model
	for i in sliders.size():
		var s := sliders[i] as HSlider
		var box := s.get_global_rect()
		var low := box.get_center()-Vector2.RIGHT*(box.size.x/2+12)
		var high := box.get_center()+Vector2.RIGHT*(box.size.x/2+12)
		drag(box.get_center(),low)
		await process_frame
		var a := surface(rig)
		check(is_equal_approx(s.value,s.min_value) and area.scroll_vertical==0,"min "+str(i))
		if i==0:
			check(is_equal_approx(rig.model.scale.y,s.value),"height min")
		drag(box.get_center(),high)
		await process_frame
		check(is_equal_approx(s.value,s.max_value) and area.scroll_vertical==0,"max "+str(i))
		if i==0:
			check(is_equal_approx(rig.model.scale.y,s.value),"height max")
		else:
			check(a[Mesh.ARRAY_VERTEX]!=surface(rig)[Mesh.ARRAY_VERTEX],"changed vertices")
		check(initial==rig.model,"no rig rebuild while dragging")
	var at: Vector2 = sliders[0].get_global_rect().get_center()
	var before: float = sliders[0].value
	var can_scroll := area.get_v_scroll_bar().max_value>area.get_v_scroll_bar().page
	drag(at,at-Vector2(0,120))
	check(can_scroll and area.scroll_vertical>0 and sliders[0].value==before,"swipe over slider")
	# A tap on the label stops kinetic scroll before the next assertion.
	touch(at-Vector2(150,0),true)
	touch(at-Vector2(150,0),false)
	area.scroll_vertical = 0

func compare_field(c: Creator) -> void:
	var data := {"race":String(c._race()),"name":"Лира","look":c.look,"style":c.details}
	var game := Main.Journey.new("CC01",3,true)
	check(game.identity.restore(data),"valid generated draft")
	var save := Main.SaveSlot.new().decode_text(Main.SaveSlot.serialize(game))
	check(save!=null and save.identity.encode()==game.identity.encode(),"slot round trip")
	var field := Rig.new()
	var holder := Node3D.new()
	root.add_child(holder)
	field.configure(save.identity.appearance,save.identity.style,{},"world")
	for lod in 4:
		check(field.build(holder,lod,"fists","idle"),"field rig")
		var a := surface(field)
		check(has_dye(a,5,Color(VDRaces.OPTIONS[c._race()].eyes[c.look.eyes][1])),"field eyes")
		for j in 4:
			check(has_dye(a,j+1,Color(VDRaces.OUTFITS[c.look.outfit][j+1])),"field clothing")
		if c._race()!=&"draconid":
			check(not has_part(a,9 if c._race()==&"lepus" else 3),"absent hair all LOD")
			check(not has_part(a,7) and has_part(a,2) and has_part(a,13),"no extra hair, head and brows remain")
			if c._race()==&"lepus":
				check(has_part(a,4) and has_part(a,5),"natural ears and tail")
		if lod==0:
			var preview := surface(c.portrait)
			var error := 0.0
			for k in a[Mesh.ARRAY_VERTEX].size():
				error = maxf(error,a[Mesh.ARRAY_VERTEX][k].distance_to(preview[Mesh.ARRAY_VERTEX][k]))
			check(error<0.000001,"preview and C03 geometry")
			check(preview[Mesh.ARRAY_COLOR]==a[Mesh.ARRAY_COLOR],"preview and field dyes")
			check(preview[Mesh.ARRAY_INDEX]==a[Mesh.ARRAY_INDEX],"preview and field triangles")
	holder.free()

func applied() -> void:
	var app := Main.new()
	app.slot = Main.SaveSlot.new("user://cc01.json")
	root.add_child(app)
	app.set_physics_process(false)
	var game := Main.Journey.new("Редактор",3,true)
	game.guide.configure(false)
	var shape := VDRaces.default_appearance(&"draconid")
	check(game.identity.restore({"race":"draconid","name":"Кай","look":shape}),"initial profile")
	app.start(game)
	app.command("pause")
	app.command("settings")
	app.command("look/open")
	var c := app.creator
	await process_frame
	var draft := VDRaces.default_appearance(&"draconid")
	draft.merge({"face":2,"horns":3,"crest":1,"outfit":2,"eyes":4,"covering":5,"markings":2},true)
	c.details = {"sex":"f","mood":"grim","tail":0.87}
	c.set_look(draft)
	await process_frame
	var bars := c._opts.find_children("*","HSlider",true,false)
	bars[0].value = 1.08
	bars[1].value = 0.85
	bars[2].value = 1.17
	bars[3].value = 0.85
	check(is_equal_approx(c.details.bust,0.85),"bust input")
	var chosen := c.look.duplicate()
	var details := c.details.duplicate()
	var worn := game.cargo.worn.duplicate()
	# Apply before _process gets another chance to flush the last drag.
	for b: Button in c.find_children("*","Button",true,false):
		if b.text=="Применить":
			click(b)
			break
	check(app.screen=="play" and game.identity.appearance==chosen and game.identity.style==details,"Apply")
	var saved := app.slot.read_game()
	check(saved and saved.identity.encode()==game.identity.encode(),"Apply persists all parameters")
	var rig := app.scene.traveler.rig
	check(rig.look==chosen and rig.details==details and rig.worn==worn,"field data")
	check(has_dye(surface(rig),1,Color(VDRaces.OUTFITS[2][1])),"actual game clothing")
	app.queue_free()
	await process_frame

func run() -> void:
	root.size = Vector2i(1152,648)
	root.content_scale_size = root.size
	var c := Creator.new()
	c.nickname.text = "Лира"
	root.add_child(c)
	for race in VDRaces.IDS:
		await process_frame
		if race!=c._race():
			click(c._race_cards[race])
		await process_frame
		check(c._race()==race,"race "+str(race))
		check(c.look.build==0.0,"lean reference on race change")
		var moods := {}
		for b: Button in c._opts.find_children("*","Button",true,false):
			if b.get_parent().get_meta("detail","")!="mood":
				continue
			var area: ScrollContainer = c._opts.get_parent().get_parent()
			area.ensure_control_visible(b)
			await process_frame
			var at := b.get_global_rect().get_center()
			touch(at,true)
			touch(at,false)
			await process_frame
			var state := hash(surface(c.portrait)[Mesh.ARRAY_VERTEX])
			check(not moods.has(state),"expression visible")
			moods[state] = c.details.mood
		check(moods.values()==Creator.Identity.MOODS,"five expressions")
		await options(c)
		c._opts.get_parent().get_parent().scroll_vertical = 0
		await process_frame
		for sex in ["m","f"]:
			var b := c._opts.get_child(0).get_child(0 if sex=="m" else 1) as Button
			var p := b.get_global_rect().get_center()
			touch(p,true)
			touch(p,false)
			await process_frame
			check(c.details.sex==sex and c.portrait.model.scene_file_path.ends_with("_"+sex+"_0.glb"),"sex")
			if race==&"lepus":
				c.look.hair = 0
			c.set_look(c.look)
			await process_frame
			await sliders(c)
			compare_field(c)
			await process_frame
			c._opts.get_parent().get_parent().scroll_vertical = 0
			await process_frame
		for anim in c._anim_chips:
			click(c._anim_chips[anim])
			check(c.portrait.clip==Rig.pose(Rig.TASK_ITEMS.get(String(anim),"fists"),String(anim)),"clip "+str(anim))
		click(c._gear_button)
		check(c.show_gear and c.portrait.model.get_meta("worn_meshes")==["Field"],"equipment preview")
		click(c._gear_button)
		check(not c.show_gear and c.portrait.model.get_meta("worn_meshes").is_empty(),"hide gear")
		click(c._face_button)
		check(c.close_up,"close-up")
		var initial_zoom := c._zoom
		var left := InputEventScreenTouch.new()
		left.index = 5
		left.position = Vector2(40,80)
		left.pressed = true
		c._on_view_input(left)
		var right := InputEventScreenTouch.new()
		right.index = 7
		right.position = Vector2(120,80)
		right.pressed = true
		c._on_view_input(right)
		var pinch := InputEventScreenDrag.new()
		pinch.index = 7
		pinch.position = Vector2(210,80)
		c._on_view_input(pinch)
		check(c._zoom<initial_zoom and c._zoom>=.59,"bounded portrait pinch")
		left.pressed = false
		right.pressed = false
		c._on_view_input(left)
		c._on_view_input(right)
		click(c._face_button)
		check(c._preview_fingers.is_empty() and c._zoom==1,"reset after portrait")
		var before_random := c.portrait.revision
		for b: Button in c.find_children("*","Button",true,false):
			if b.text=="Повернуть":
				var yaw := c._yaw_target
				click(b)
				check(is_equal_approx(c._yaw_target,yaw+180),"turn")
			if b.text=="Сбросить":
				click(b)
				check(c.look==VDRaces.default_appearance(race) and c.details==Creator.Identity.DEFAULT_STYLE,"reset")
			if b.text=="Случайно":
				click(b)
				check(c.portrait.look==c.look and c.portrait.revision>before_random and c.look.build>=VDRaces.RACES[race].build[0],"random")
		check(c.look.build>=VDRaces.RACES[race].build[0],"valid random")
	c.queue_free()
	await process_frame
	await applied()
	print("CC01: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
