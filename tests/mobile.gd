extends SceneTree
const Steps := preload("res://tests/production_steps.gd")

const Main := preload("res://main.gd")
var app := Main.new()
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func tap(action: String, mouse: bool=false) -> bool:
	for button: Button in app.ui.find_children("*","Button",true,false):
		if not button.is_visible_in_tree() or button.get_meta("action","")!=action:
			continue
		var p := button.get_global_rect().get_center()
		for state in [true,false]:
			var event: InputEvent = InputEventMouseButton.new() if mouse else InputEventScreenTouch.new()
			if mouse:
				event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = state
			event.position = p
			root.push_input(event,true)
		return true
	return false

func run() -> void:
	app.slot = Main.SaveSlot.new("user://mobile-%08x.json"%randi())
	root.add_child(app)
	var g := Main.Journey.new("Атлас")
	g.encounter.mode = 2
	g.guide.configure(false) # Free play tests all tabs. Guided mode has a separate action gate.
	app.start(g)
	app.set_physics_process(false)
	var ui := app.ui
	g.inventory.wood = 7
	g.inventory.stone = 13
	g.site.add("bench",g.position+Vector2(1,1),0)
	g.site.add("forge",g.position+Vector2(-1,1),0)
	Steps.craft(g,"axe1")
	Steps.craft(g,"club")
	app.book("pack")
	await process_frame
	await process_frame
	check(ui.list is GridContainer and ui.list.get_child_count()>=6,"cells")
	tap("pick/stone")
	check(ui.selected=="stone","tap item")
	await process_frame
	await process_frame
	tap("pick/wood",true)
	check(ui.selected=="wood","mouse item")
	tap("filter")
	check(ui.category==1 and ui.list.get_child_count()==2,"filter materials")
	tap("sort")
	tap("sort")
	check(ui.list.get_child(0).get_meta("item")=="stone","sort stacks")
	tap("filter")
	check(ui.list.get_child_count()==0,"empty category")
	tap("tab/gear")
	check(ui.page=="gear" and ui.list.get_child_count()==1 and ui.selected=="axe","tools only")
	tap("gear/weapons")
	check(ui.selected=="club" and ui.list.get_child_count()==1,"weapons only")
	tap("equip/club")
	check(g.hand=="club","equip from gear")
	app.scene.update_view(0,false)
	var prop := app.scene.traveler.attachment
	check(prop and prop.get_bone_idx()>=0 and prop.is_visible_in_tree() and prop.get_child_count()==1,"visible weapon on hand bone")
	tap("equip/fists",true)
	check(g.hand=="fists","put away")
	tap("gear/bags")
	check(ui.selected=="bag.field","starter backpack")
	for group_id in ["armor","shields"]:
		tap("gear/"+group_id)
		check(ui.selected=="" and ui.list.get_child_count()==0,"empty "+group_id)
	tap("gear/weapons")
	tap("help")
	check(app.screen=="help" and ui.library.entries.has("observe") and ui.library.entries.has("combat"),"open library")
	var fresh := Main.Journey.new("Без наблюдений")
	var notes := ui.Encyclopedia.new(fresh)
	check(not notes.entries.has("animal/wolf"),"no complete animal gallery")
	fresh.observed.append("wolf")
	var restored := Main.SaveSlot.new().decode_text(Main.SaveSlot.serialize(fresh))
	check(restored!=null and ui.Encyclopedia.new(restored).entries.has("animal/wolf"),"persist observation")
	if app.screen=="help":
		var valid := true
		for key: String in ui.library.entries:
			for related: String in ui.library.entries[key].links:
				valid = valid and ui.library.entries.has(related)
		check(valid,"all internal links resolve")
		ui.query.text = "молот"
		ui.query.text_changed.emit("молот")
		check(ui.current!="" and ui.library.search("МОЛОТ",0).size()>=3,"search")
		app.command("related/arms/maul")
		check(ui.current=="arms/maul","linked entry")
		tap("back")
	check(app.screen=="pack" and ui.frame.visible,"restore previous menu")
	root.content_scale_size = Vector2i.ZERO
	for size: Vector2i in [Vector2i(1152,648),Vector2i(1440,648),Vector2i(1152,864)]:
		root.size = size
		for id: String in g.skills.SKILLS:
			app.book("skills",id)
			await process_frame
			var rect := ui.details.get_global_rect()
			check(ui.panel.get_global_rect().encloses(rect) and rect.end.y<=ui.panel.global_position.y+350,"skill bounds "+id)
		for tab: String in ui.tabs:
			app.book(tab)
			await process_frame
			tap("help")
			await process_frame
			check(app.screen=="help" and ui.current!="" and Rect2(Vector2.ZERO,Vector2(size)).encloses(ui.card_help.get_global_rect()),"context "+tab)
			app.back()
	app.book("build","fire")
	app.command("preview")
	app.command("help")
	check(ui.current=="build/fire","placement help")
	app.back()
	check(app.screen=="place","preview survived")
	app.back()
	check(app.screen=="play","cancel exits continuous mode")
	app.command("break/open")
	app.command("help")
	check(ui.current=="survival","rest help")
	app.back()
	app.back()
	app.command("help")
	check(ui.current=="controls","world help")
	app.back()
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(app.slot.path+suffix)
	print("%d mobile checks, %d failures"%[checks,failures])
	quit(int(failures>0))
