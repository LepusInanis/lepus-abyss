extends Node

const Settings := preload("res://modules/core/settings.gd")
const SaveSlot := preload("res://modules/core/save_slot.gd")
const Controls := preload("res://modules/core/controls.gd")
const Expedition := preload("res://modules/world/expedition.gd")
const Journey := Expedition.Journey
const Interface := preload("res://modules/ui/logistics.gd")

var build_kind := ""
var turn := 0
var free_mode := false
var cursor := Vector2.ZERO
var graphics_dirty := false
var settings := Settings.new()
var guard := preload("res://modules/core/render_guard.gd").new()
const NativeArchive := preload("res://modules/core/native_archive.gd")
const AndroidExit := preload("res://modules/core/android_exit.gd")
var history := preload("res://modules/core/session_log.gd").new()
var measured := {}
var sample_in := 1.0
const Worlds := preload("res://modules/core/worlds.gd")
var slot := SaveSlot.new()
var worlds: Worlds
var sleeping := false
var rest_left := 0.0
var next_climate := 0.0
var selection := 0
var draft: Array[int] = []
const Creator := preload("res://modules/ui/creator.gd")
var creator: Creator
var pending_world: Journey
var journal_clip: StringName = &""
var journal_grade := 0
var guide_dirty := false
var selecting_file := false
var controls := Controls.new()
var orbit:=preload("res://modules/core/orbit.gd").new()
var sound := preload("res://modules/audio/soundscape.gd").new()
var ui := Interface.new()
var kit := Expedition.Landscape.Kit.new()
var scene: Expedition
const Inn := preload("res://modules/world/inn.gd")
var inn: Inn
var game: Journey
var screen := "home"
var previous_screen := ""
# Quantitative results produced behind menus are carried only until the
# field becomes visible. No polling of health/energy and no regeneration spam.
var deferred_restore:=Vector2.ZERO

func vital_values()->Vector2:
	return Vector2(game.vitals.health,game.vitals.stamina)

func record_recovery(before:Vector2)->void:
	var gains:=(vital_values()-before).max(Vector2.ZERO)
	deferred_restore+=gains
	if screen=="play":flush_recovery()

func flush_recovery()->void:
	if deferred_restore.x>0:ui.field_numbers.event("health",deferred_restore.x)
	if deferred_restore.y>0:ui.field_numbers.event("energy",deferred_restore.y)
	deferred_restore=Vector2.ZERO

var notices := preload("res://modules/ui/notice_queue.gd").new()
var auto_time := 0.0
var pending_strike := {}
const SWING := 0.82
const HAMMER := 0.74
var refresh_time := 0.0

func _ready() -> void:
	history.start()
	NativeArchive.clear_partial()
	sound.log_event = history.resource
	sound.record = history.event
	worlds = Worlds.new(slot)
	slot = worlds.current()
	settings.read()
	guard.boot(settings)
	if guard.recovered:
		history.event("graphics_recovery",{"previous":guard.previous,"targets":guard.last_crash})
	guard.tracking = OS.has_feature("android")
	if guard.tracking:
		guard.foreground(true,settings)
	if guard.tracking and not guard.pending and not guard.validated(settings) and not guard.begin(settings):
		settings.protect("storage")
	apply_settings()
	controls.setup()
	add_child(sound)
	get_tree().auto_accept_quit = false
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.command.connect(command)
	show_home(settings.safe_label() if settings.safe_target else ("Журнал · Настройки → Диагностика" if history.archived else ""))

func apply_settings() -> void:
	if not scene or guard.frames==0:
		guard.trace("before_configure",VDRenderTarget.snapshot(get_viewport()),{"preset":settings.quality})
	settings.apply(get_viewport(),guard.trace)
	ui.contrast = settings.contrast
	controls.radius = [84.0,67.0,49.0][settings.sensitivity]

func show_world(state: Journey) -> void:
	pending_strike.clear()
	attack_pointer=-1
	history.reset_field()
	history.event("prepare_world",{"menu":game==null,"quality":settings.quality,"detailed":settings.detailed})
	if scene:
		remove_child(scene)
		# GLES needs one render flush if the menu is replaced before its first draw.
		if DisplayServer.get_name() != "headless" and scene.created_frame == Engine.get_frames_drawn():
			RenderingServer.frame_post_draw.connect(scene.queue_free,CONNECT_ONE_SHOT)
		else:
			scene.queue_free()
	scene = Expedition.new()
	scene.log_event = history.resource
	scene.isolation = ui.isolation
	scene.set_probe(ui.probe)
	scene.kit = kit
	scene.style_mode = settings.style_mode
	scene.safe_day = settings.safe_target
	scene.views = settings.views
	if settings.detailed:
		scene.provider = CLFieldProvider.new()
		scene.weather_mode = settings.weather
	else:
		scene.provider = CLProvider.new()
	add_child(scene)
	scene.setup(state,settings.budget(),settings.quality)
	if guard.tracking and scene.climate:
		history.recent.mark("shaders","preheat")
		scene.preheat(guard.trace)
	history.event("world_ready",{"chunks":scene.chunks.size(),"models":scene.models.size(),
		"wall_ms":int(Time.get_unix_time_from_system()*1000),"probe":ui.probe,"menu":game==null})

func show_home(note: String = "") -> void:
	screen = "home"
	game = null
	notices.reset()
	deferred_restore=Vector2.ZERO
	ui.in_world = false
	show_world(Journey.new("Лагуна",3,true))
	scene.target.hide()
	scene.camera.position += Vector3(-2.5, 0, 2.5)
	scene.camera.size = 9.0
	ui.home(slot.exists(), note)
	Engine.max_fps = 24

func write_game(reason: String="action") -> Error:
	if orbit.dirty and settings.write()==OK:orbit.dirty=false
	var since := history.saving(reason)
	var error := slot.write(game)
	history.saved(error,since)
	return error

func start(state: Journey) -> void:
	notices.reset()
	deferred_restore=Vector2.ZERO
	game = state
	show_world(game)
	history.enter(game.guide.enabled,ui.probe)
	if game.vitals.health<=0:
		death()
		return
	auto_time = 0
	if game.visit:
		enter_visit()
	else:
		resume()
		if game.line.phase=="landed":
			screen = "fish"
			ui.fishing(game.line)
			scene.show_line(game.workshop.grade("rod"))
			ui.gauge.show_tip(scene.track_float())

func resume() -> void:
	if screen == "pack" and journal_clip != &"":
		scene.traveler.act(journal_clip,journal_grade)
	journal_clip = &""
	scene.camera.near = 0.05
	scene.camera.look_at(scene.camera.position-scene.camera_offset)
	screen = "play"
	Engine.max_fps = settings.cap
	ui.in_world = true
	ui.portrait_for(game)
	ui.play(settings)
	flush_recovery()
	ui.guide_hud(game)
	refresh_hud()
	scene.update_view(0, false)
	prompt()

func observable(id: int) -> bool:
	if id<0 or id>=game.ecology.animals.size() or not scene.wildlife.actors.has(id):
		return false
	var actor := scene.wildlife.actors[id]
	var a := game.ecology.animals[id]
	if a.retired or a.absent>0 or not is_instance_valid(actor) or not actor.is_visible_in_tree() or game.position.distance_to(a.pos)>game.study_reach(a):
		return false
	return scene.camera.is_position_in_frustum(actor.global_position+Vector3.UP*0.3) and game.encounter.clear_path(game.ecology,game.site,game.position,a.pos,a.fish)

func observe_wildlife() -> void:
	if screen=="play" and not game.guide.explaining:
		for id: int in scene.wildlife.actors:
			if id<0 or id>=game.ecology.animals.size():continue
			var kind := game.ecology.animals[id].kind
			var at := game.ecology.animals[id].pos
			var seen: int = game.regions.sightings.get(kind,{}).get("seen",0)
			var fresh:=not (seen & (1<<game.regions.sector(at)))
			if (fresh or game.ecology.journal.eligible(game,kind)) and observable(id):
				if fresh:
					game.discover(kind,"seen",at)
					if seen!=game.regions.sightings.get(kind,{}).get("seen",0):
						var species: String = preload("res://modules/game/encyclopedia.gd").NAMES.get(kind,kind)
						var marker := "Новая область" if seen else "Бестиарий"
						toast("✓ %s · %s · %s"%[marker,species,Journey.metres(game.position.distance_to(at))])
				var before:=vital_values()
				game.ecology.journal.study(game,game.ecology.animals[id],fresh)
				record_recovery(before)

func refresh_hud() -> void:
	history.field(game,ui.isolation)
	ui.refresh(game)
	history.prompt(ui.focus_key,ui.isolation,game)
	ui.project_actions(scene.camera)
	ui.refresh_guide(game)
	mark_destination()
	if game.town.walk.room:
		var w:=game.town.walk
		if w.current.plan.has("stairs"):
			learn("inside")
			if w.level==1 and not w.climbing:learn("upstairs")
		if scene.port:
			ui.district_markers(scene.port,scene.camera)
	elif is_instance_valid(ui.door_marker):
		ui.door_marker.hide()
		ui.stair_marker.hide()
	if ui.diagnostics:
		ui.meter.active = scene.models.size() + scene.wildlife.actors.size() + scene.crops.get_child_count() + scene.structures.get_child_count() + 1
		ui.meter.chunks = scene.chunks.size()

func toast(note: String, important: bool=false) -> void:
	var urgent:=note.begins_with("Ошибка") or note.begins_with("Не удалось сохр") or note.begins_with("Не удалось записать") or note.contains("опасность") or note.contains("Опасность")
	notices.post(note,urgent,important or note.begins_with("✓") or note.begins_with("Заказ готов"))
	if screen=="play" and game and is_instance_valid(ui.message) and not game.guide.explaining:
		show_notice(0.0)

func show_notice(delta: float) -> void:
	notices.tick(delta)
	if not notices.current():
		ui.message.hide()
		return
	notices.render(ui.message,ui.quick,ui.frame.size,ui.hint,ui.seeds,notice_bounds())

func notice_bounds()->Array[Rect2]:
	var holes:=ui.notice_holes(scene.camera,scene.hero.global_position)
	ui.field_numbers.avoid(holes)
	for tag in [ui.task,ui.marker,ui.progress,ui.door_marker,ui.stair_marker]:
		if is_instance_valid(tag) and tag.visible and tag.get_parent()==ui.frame:
			holes.append(tag.get_rect().grow(5.))
	return holes

func pause_game(note: String = "") -> void:
	cancel_strike()
	scene.preview("", Vector2.ZERO, 0, false)
	controls.reset()
	screen = "pause"
	learn("pause_panel")
	ui.paused(note if note else "Seed    " + game.island.key.left(26))
	Engine.max_fps = 20

func death(last_hit:float=0.) -> void:
	cancel_strike()
	controls.reset()
	game.encounter.cancel()
	scene.traveler.stop()
	if scene.traveler.rig:
		scene.traveler.pose(game.hand,"death",1.3)
	screen = "death"
	Engine.max_fps = 20
	var note := (game.vitals.cause if game.vitals.cause else "Снаряжение и вещи сохранены") if write_game()==OK else "Ошибка записи мира"
	if last_hit>0. and note==game.vitals.cause:
		note+=" · −"+Interface.FieldNumbers.amount(last_hit)+" ОЗ"
	ui.death_screen(note)

# A scene rebuild is a transaction on the main thread. Keep the Journey,
# UI and audio alive, but never resize the mobile 3D target under the old
# cameras, shadow maps or an active shader preheater.
func apply_graphics() -> bool:
	graphics_dirty = false
	settings.commit_profile()
	if not guard.begin(settings) or settings.write()!=OK:
		settings.read()
		ui.options(settings,"Ошибка записи защиты или настроек. Графика не изменена.")
		return false
	screen = "applying"
	guard.rebuilding = true
	var view := get_viewport()
	var previous_disable := view.disable_3d
	var mobile := Settings.mobile_target()
	if mobile and scene:
		ui.dialog("Применяем графику",105)
		for node in scene.get_children():
			if node is VDShaderWarmup:
				node.cancelled = true
		guard.trace("drain_scene",VDRenderTarget.snapshot(view))
		await get_tree().process_frame
		view.disable_3d = true
		scene.queue_free()
		scene = null
		await get_tree().process_frame
		# Let the empty viewport draw once before changing target size.
		await get_tree().process_frame
		while guard.tracking and not guard.foreground_active:
			await get_tree().process_frame
		guard.trace("scene_retired",VDRenderTarget.snapshot(view))
	apply_settings()
	view.disable_3d = previous_disable
	if game:
		show_world(game)
		scene.update_view(0,false)
	else:
		show_home()
	guard.rebuilding = false
	guard.trace("profile_ready",VDRenderTarget.snapshot(view),{"detailed":scene.terrain.detailed,
		"quality":scene.detail_tier,"budget":scene.preset,"safe":scene.safe_day})
	return true

var chart_paused:=false
var chart_order:=""

func back() -> void:
	if ui.watching():
		ui.reel_action("close")
		return
	cancel_strike()
	if screen=="death":
		return
	if selecting_file:
		return
	match screen:
		"probes":
			screen="diagnostics"
			ui.diagnostic_menu(history.archived.size(),history.io_failed)
		"mixer","diagnostics":
			screen = "settings"
			ui.options(settings)
		"arrange":
			settings.layout = ui.layout_copy
			screen = "settings"
			ui.options(settings)
		"orders":
			resume()
		"journal":
			resume()
		"creator":
			creator.queue_free()
			screen = "settings" if game else "new"
			ui.frame.show()
		"chart":
			if chart_order:
				screen="orders"
				ui.commissions(game,ui.client,"",chart_order)
				chart_order=""
			elif chart_paused:pause_game()
			else:resume()
		"shop","kitchen":
			if not game.visit:
				resume()
				return
			screen = "visit"
			ui.visit_hud(settings)
			visit_step(0)
		"visit":
			if not game.visit.outside_gate():
				ui.inn_hint.text="Покиньте здание и вернитесь к воротам на площади"
				visit_notice=3
				return
			game.visit = null
			if not commit_step("home"):
				game.visit = inn.state
				visit_error = true
				visit_step(0)
				return
			controls.reset()
			inn.hide()
			inn.queue_free()
			inn = null
			settings.write()
			resume()
		"slots": book(ui.page,ui.selected)
		"help":
			ui.close_help()
			screen = previous_screen
			if screen=="play":
				ui.stick.offset = Vector2.ZERO
				ui.stick.queue_redraw()
		"rest":
			scene.traveler.stop()
			resume()
		"working":
			scene.traveler.stop()
			var deferred := work_recipe in game.jobs
			work_recipe = ""
			game.cancel_order()
			if deferred and write_game()!=OK:
				toast("Не удалось записать заготовку")
			if game.visit:
				screen = "kitchen"
				ui.kitchen(game,"Заготовка отложена" if deferred else "Работа отменена")
			else:
				resume()
		"view":
			settings.write()
			resume()
		"break","fire","cargo","loot": resume()
		"look":
			scene.replace_hero(game.look)
			resume()
		"worlds":
			screen = "home"
			slot = worlds.current()
			ui.home(slot.exists())
		"lesson":
			if ui.showing_controls:
				ui.lesson(game,ui.chapter_id)
			elif game and game.visit:
				screen = "visit"
				ui.visit_hud(settings)
				visit_step(0)
			elif game:
				resume()
			else:
				screen = "home"
				ui.home(slot.exists())
		"aiming": book("fish","cast")
		"fish":
			if game.line.phase!="landed":
				finish_fishing("Леска смотана")
		"place": placement("cancel")
		"play": pause_game()
		"pause", "pack": resume()
		"licenses": command("settings")
		"settings":
			if graphics_dirty:
				if not await apply_graphics() or not game:
					return
			if game:
				pause_game()
			else:
				screen = "home"
				ui.home(slot.exists())
		"new":
			if game:
				pause_game()
			else:
				screen = "home"
				ui.home(slot.exists())
		"home": get_tree().quit()

func prompt() -> void:
	if not game or not game.guide.explaining or screen not in ["play","pack","place","fire","break","fish"]:
		return
	if ui.frame.has_node("Explanation"):
		return
	controls.reset()
	if screen=="play":
		ui.message.hide()
		ui.last_step = "?"
		refresh_hud()
	elif screen=="pack":
		ui.guide_book(game)
	if screen=="place":
		ui.highlight_action("choose" if game.guide.step=="switch" else ("cancel" if game.guide.step=="fuel" else "confirm"))
	if screen=="fire":
		ui.highlight_action("fire/"+game.guide.step)
	ui.explain(game)

func permitted(action: String) -> bool:
	if not game or not game.guide.protected_intro() or screen in ["arrange","help","pause","settings","licenses","lesson","look"]:
		return true
	if action.begins_with("lesson/") or action=="chart" or screen=="chart":
		return true
	var g := game.guide
	if g.explaining:
		return false
	var op := action.get_slice("/",0)
	if op in ["take","count"]:
		return g.step in ["take_wood","take_stone"]
	if op in ["quick_equip","quick_pin","mend","unequip","outfit","gear","recipe","gear_item","station","cargo","cell","bag","drag","inspect","split","organize","dress"]:
		return true
	if op in ["journal","pin","assign","unpin","swap","pause","back","help","resume","cancel","more","pack","filter","sort","all","pick","stop_fishing","repair"]:
		return true
	if op=="tab":
		return action in ["tab/pack","tab/craft","tab/gear"] or (action=="tab/build" and g.step in ["placed_camp","switch","placed_fire","fuel","light"])
	if op in ["hand","equip"]:
		var item := action.get_slice("/",1)
		return item=="fists" or item in ["axe","pick"]
	if op=="craft":
		return ui.selected in ["axe0","pick0"] and (g.step==ui.selected.left(-1) or not game.workshop.tools.has(ui.selected.left(-1)) and g.step in ["hand_axe","chop","hand_pick","mine","wear","placed_camp","fuel"])
	if op in ["zoom_in","zoom_out"]:
		return g.step!="move"
	if op in ["build","camp","group","choose","preview","rotate","snap","confirm"]:
		if not g.step in ["placed_camp","switch","placed_fire","fuel","light"]:
			return false
		var kind := build_kind if op=="confirm" else ui.selected
		return op not in ["confirm","preview"] or kind==("camp" if g.step=="placed_camp" else "fire")
	if op=="fire":
		return g.step in ["fuel","light"] and action in ["fire/fuel","fire/"+g.step]
	if op=="nearby":
		return ui.nearest_action=="loot" or g.step in ["fuel","light"]
	if op=="collect":
		if g.step in ["move","zoom"]:
			return false
		if g.step in ["pickup","gravel"]:
			var id := game.nearest()
			return not id or (not game.size_of(id) and game.island.objects[id].kind==("tree" if g.step=="pickup" else "stone"))
		return game.hand in ["axe","pick","fists"] and game.garden.index(game.position)<0
	return false

func field_action(index:int)->void:
	var t:=game.techniques
	var key:=t.slots[index]
	if not key:
		command("belt/"+str(index))
		return
	history.action(screen,"field/"+key)
	var before:=vital_values()
	var why:=t.invoke(game,key)
	if why:
		toast(why)
		return
	if key=="spring":learn("drink")
	if not key in t.ARTS:learn("consume")
	ui.belt.pulse(index)
	ui.belt.rebuild(game,true)
	ui.badges.rebuild(game,true)
	sound.cue("cloth",.7,1.08)
	refresh_hud()
	record_recovery(before)
	if game.vitals.health<=before.x and game.vitals.stamina<=before.y:
		toast(t.last_note)
	elif t.field_note:
		toast(t.field_note)
	# Keep the normal combat save cadence. Saving here would stall a swing.

func command(action: String) -> void:
	if action.begins_with("reel/"):
		ui.reel_action(action.get_slice("/",1))
		return
	if ui.watching():
		if action=="back":back()
		return
	if screen=="play" and action.begins_with("field/") and not game.guide.explaining:
		var slot_index:=action.get_slice("/",1).to_int()
		if slot_index>=0 and slot_index<3:field_action(slot_index)
		return
	if attack_pointer!=-1:stop_charge()
	if action!="block" and game and game.encounter.held:lower_guard()
	if action not in ["block","strike","heavy","evade","collect"] and not action.begins_with("hand/"):orbit.clear()
	if pending_strike:
		if action in ["collect","confirm"]:
			return
		cancel_strike()
	if selecting_file or screen=="applying":
		return
	history.action(screen,action)
	if screen=="probes":
		if action in ["back","log/menu"]:
			back()
		elif action.begins_with("probe/") and action.get_slice("/",1) in ui.CHECKS:
			ui.probe=action.get_slice("/",1)
			ui.isolation=0
			sound.set_probe(ui.probe)
			history.event("probe",{"name":ui.probe})
			if scene:
				scene.set_probe(ui.probe)
				scene.isolation=0
				scene.loot_count=-1
				scene.sync_loot()
			ui.probes_menu()
		return
	if screen=="diagnostics":
		if action=="log/probes":
			screen="probes"
			ui.probes_menu()
		elif action=="log/isolate":
			if ui.probe!="normal":
				ui.probe="normal"
				sound.set_probe(ui.probe)
				if scene:
					scene.set_probe(ui.probe)
			ui.isolation = (ui.isolation+1)%ui.PROBES.size()
			history.event("isolation",{"mode":ui.isolation})
			if scene:
				scene.isolation = ui.isolation
				scene.loot_count = -1
				scene.sync_loot()
			ui.diagnostic_menu(history.archived.size(),history.io_failed)
		elif action=="log/lags":
			selecting_file=true
			var snapshot:=JSON.stringify(history.recent.report())
			if ui.choose_file(true,lag_chosen.bind(snapshot),true,false)!=OK:
				selecting_file=false
				screen="settings"
				ui.options(settings,"Не удалось открыть сохранение")
		elif action in ["log/export","log/android"]:
			export_diagnostics(action=="log/android")
		elif action=="back":
			back()
		return
	if screen=="aiming":
		if action=="water_layer":
			var target:=ui.gauge.chosen
			game.line.layer=(game.line.layer+1)%game.line.LAYERS.size()
			ui.fishing(game.line,true)
			aim_cast(target)
		elif action=="send_line" and ui.gauge.valid:
			send_line()
		elif action=="back":
			back()
		return
	if screen=="fish":
		if action=="set_hook" and game.line.hook():
			learn("hooked")
			ui.details.text = ui.gauge.update_state()
		elif game.line.phase=="landed":
			if action in ["keep_fish","release_fish"]:
				var outcome := game.decide_catch(action=="keep_fish")
				learn("catch")
				sound.cue("pickup")
				finish_fishing(outcome)
		elif action in ["back","stop_fishing"]:
			finish_fishing("Леска смотана")
		return
	if action=="volume" and screen=="settings":
		screen = "mixer"
		ui.mixer(settings)
		return
	if screen=="mixer":
		if action=="back":
			back()
		elif action.begins_with("mix/"):
			var channel := action.get_slice("/",1)
			var change := 1 if action.ends_with("/up") else -1
			if channel=="volume":
				settings.volume = clampi(settings.volume+change,0,4)
				settings.apply_audio()
			elif channel in settings.mix:
				settings.mix[channel] = clampi(settings.mix[channel]+change,0,4)
			sound.cue("ok",.7,1,"ui")
			ui.mixer(settings,"" if settings.write()==OK else "Ошибка записи")
		return
	if screen=="working" and work_recipe:
		if (action in ["work/act","work/fixture"] or action.begins_with("work/shape")) and not production.gesture:return
		match action:
			"back": back()
			"work/help": production.explain()
			"work/fixture": advance_work("fixture")
			"work/shape0","work/shape1","work/shape2","work/shape3","work/shape4":
				advance_work("shape/"+action.right(1))
			"work/act": advance_work(game.workpiece.current() if game.workpiece.current() else "claim")
			"work/correct": advance_work("correct")
			"work/warm":
				if game.workpiece.heating:
					game.workpiece.heating = false
					production.refresh()
				else:
					advance_work("reheat")
		return
	if action in ["collect","nearby","oven"] and screen in ["play","visit"]:
		var b: Button = ui.oven if action=="oven" else (ui.use if action=="collect" else ui.nearby)
		if is_instance_valid(b) and b.has_meta("held"):
			var was: String = b.get_meta("held")
			b.remove_meta("held")
			var now: String = ("trade" if game.visit.at_stall() else game.visit.selected_workplace()) if screen=="visit" else (ui.context(game).key if action=="nearby" else ui.harvest(game).key)
			if not was or was!=now:
				return
	if screen=="death":
		if action=="respawn":
			if game.respawn():
				start(game)
				toast(persist("Возрождение · 12 с защиты"))
			else:
				ui.death_screen("Нет безопасной точки")
		return
	if screen=="view" and action=="resume":
		settings.write()
	if not permitted(action):
		sound.cue("error",.56,1,"ui")
		if screen=="play" and not game.guide.explaining:
			toast("Следуйте подсказке или коснитесь её для паузы")
		return
	var equipped := game.hand if game else ""
	var chapter := game.guide.section() if game and game.guide.active else ""
	execute(action)
	if game and equipped and game.hand!=equipped:
		sound.cue("cloth")
	elif action in ["apply_stats","back","settings","cargo","journal","break/open","resume","save"]:
		sound.cue("ok",.48,1,"ui")
	if game:
		ui.coach(game,screen,chapter if not game.guide.active else "")
	prompt()

var work_duration := 0.0
var work_left := 0.0
var work_recipe := ""
const ProductionPanel := preload("res://modules/ui/production.gd")
var production: ProductionPanel

func start_work(key: String) -> void:
	if not game.begin_order(key):
		var why := game.craft_problem(key)
		if game.visit:
			finish_visit_work(why)
		else:
			book("craft",key,why)
		return
	work_recipe = key
	screen = "working"
	controls.reset()
	production = ProductionPanel.new()
	production.open(ui,game)

func advance_work(id: String) -> void:
	var key := work_recipe
	var previous:=game.workpiece.index
	var note := game.step_order(0,id)
	if game.order and previous!=game.workpiece.index and write_game()!=OK:
		push_warning("Не удалось сохранить этап работы")

	if note and note!="В работе":
		sound.cue("error",.6,1,"ui")
	else:
		sound.craft("strike" if id.begins_with("shape/") or id=="fixture" else id)
	if not game.order and write_game()!=OK:
		note = "Не удалось записать мир"
	if game.order:
		if game.workpiece.index==1 and note=="В работе":
			if game.workpiece.station=="bench":
				learn("stock")
			if game.workpiece.station=="lab":learn("assayed")
			if game.workpiece.station=="furnace":
				learn("loaded")
		production.refresh()
		if note and note!="В работе":production.hint.text=note
		return
	work_recipe = ""
	var intro_tool := game.guide.protected_intro() and key==game.guide.step+"0"
	if not note:
		var recipe: Array = game.workshop.recipes[key]
		learn(recipe[2])
		if recipe[2]=="axe":learn("first_craft")
		match recipe[1]:
			"hand": learn("recipe")
			"forge": learn("forged")
			"bench": learn("joinery")
			"furnace": learn("smelted")
			"fire": learn("cooked")
			"lab": learn("bottled")
		if intro_tool:
			resume()
			toast(persist("✓ Кирка готова" if key=="pick0" else "✓ Топор готов"))
			return
	if game.visit:
		finish_visit_work(note)
		return
	if not note:
		journal_clip = &"build" if ui.station in ["bench","forge","furnace"] else &"interact"
		journal_grade = 0
		note = persist("Готово"+game.finish_label)
	book("craft",key,note)
	prompt()


func open_loot(id: String) -> void:
	if not id or (id not in game.encounter.loot.sources and not id.begins_with("chest/")):
		return
	if not id.begins_with("chest/") and (game.visit or game.drop_near()!=id):
		return
	history.interaction("open",id)
	controls.reset()
	ui.loot_id = id
	ui.from_slot = ""
	ui.finger_id = -2
	ui.selected = ""
	ui.quantity = 1
	screen = "loot"
	if not id.begins_with("chest/"):
		if game.encounter.loot.can_cut(id):
			learn("carcass")
		if game.encounter.loot.sources[id].kind=="ground":
			learn("open_drop")
	ui.loot_view(game)
	if game.guide.active:
		ui.highlight_action("take/all")

func chest_action(action: String) -> void:
	const Parcel := Journey.Parcel
	var id := ui.loot_id
	var part := Parcel.chest(game,id)
	if not part:
		resume()
		toast("Сундук недоступен")
		return
	var c := game.cargo
	var key := action.get_slice("/",1)
	var op := action.get_slice("/",0)
	var note := ""
	var dirty := false
	var src := ui.from_slot
	match op:
		"bag": ui.bag_id = key
		"split":
			var p: Dictionary = part.box.get(src,{}) if Parcel.valid_box(src) else Parcel.packet(game,src)
			if p:
				ui.carry_n = clampi(ceili(p.n/2.0) if key=="half" else ui.carry_n+(1 if key=="up" else -1),1,p.n)
		"cell","drag":
			if op=="drag":
				src = key
				key = action.get_slice("/",2)
			var p: Dictionary = part.box.get(src,{}) if Parcel.valid_box(src) else Parcel.packet(game,src)
			if src==key:
				ui.from_slot = ""
			elif p:
				var n: int = ui.carry_n if src==ui.from_slot else p.n
				note = Parcel.new(game).exchange(game,id,src,key,n)
				if not note:
					learn("transfer")
					dirty = true
					ui.from_slot = ""
			elif op=="cell":
				var selected: Dictionary = part.box.get(key,{}) if Parcel.valid_box(key) else Parcel.packet(game,key)
				if selected:
					ui.from_slot = key
					ui.carry_n = selected.n
		"take":
			for addr: String in part.box.keys():
				var p: Dictionary = part.box[addr]
				for dest: String in c.slots():
					if not c.accepts(dest,p.id):
						continue
					var occupied: Array = c.cells.get(dest,[])
					if occupied and (occupied[0]!=p.id or occupied[1]>=game.Cargo.stack(p.id)):
						continue
					var n := mini(p.n,maxi(0,(c.limit-c.mass(game.inventory,game.workshop.tools))/game.Cargo.tool_grams(p.id,p)))
					if not n:
						note = "Не хватает грузоподъёмности"
						break
					var error := Parcel.new(game).exchange(game,id,addr,dest,n)
					if error:
						note = error
						break
					dirty = true
					if not addr in part.box:
						break
					p = part.box[addr]
			if part.box and not note:
				note = "Остаток в сундуке · нет подходящих ячеек"
			ui.from_slot = ""
		_: return
	if dirty:
		note = persist(note if note else "Перемещено")
	ui.loot_view(game,note)

var cut_part := "skin"
var precise_cut := false

func loot_action(op: String, key: String) -> void:
	var id := ui.loot_id
	history.interaction(op,id)
	var note := ""
	if not id.begins_with("chest/") and id not in game.encounter.loot.sources:
		resume()
		toast("Источник больше недоступен")
		return
	match op:
		"pick":
			ui.selected = key
			ui.quantity = 1
		"count": ui.quantity += 1 if key=="up" else -1
		"precision_cut":
			ui.preserve_first=not ui.preserve_first
		"skin","butcher":
			if not game.cut_problem(id):
				cut_part = "skin" if op=="skin" else "meat"
				if game.encounter.loot.sources[id].get("body",{}).get(cut_part,false):
					return
				work_recipe = ""
				work_duration = game.cut_duration()
				var body: Dictionary=game.encounter.loot.sources[id].get("body",{})
				precise_cut = ui.preserve_first and not body.is_empty() and not body.skin and not body.meat
				if precise_cut:
					if game.breath(game.cut_cost(id)):
						ui.loot_view(game,game.breath(game.cut_cost(id)))
						return
					work_duration *= 1.4
				work_left = work_duration
				screen = "working"
				ui.working("Снятие шкуры" if cut_part=="skin" else "Разделка")
				scene.traveler.act(&"skin" if scene.traveler.rig else &"interact",0,Vector2.ZERO,work_duration)
				return
		"take":
			var obj: Dictionary = game.encounter.loot.sources.get(id,{})
			var before := game.inventory.duplicate()
			var tools := game.workshop.tools.duplicate(true)
			note = game.pickup_near(id,"" if key=="all" else ui.selected,0 if key=="all" else (ui.quantity if key=="part" else 1))
			if before!=game.inventory or tools!=game.workshop.tools:
				if ui.isolation!=3:
					sound.cue("pickup")
				if obj.get("kind","")=="ground":
					learn("take_drop")
					learn("retrieve")
				if obj.get("kind","")=="corpse":
					learn("claim")
				if game.inventory.get("ore",0)>before.get("ore",0):learn("ore")
				for item in ["wood","stone"]:
					if before[item]<game.inventory[item]:
						learn("take_"+item)
				if not note:
					var taken:=PackedStringArray()
					for item:String in game.inventory:
						var count:int=game.inventory[item]-before.get(item,0)
						if count>0:
							taken.append(str(Journey.ITEMS.get(item,item))+(" · %d шт."%count if count>1 else ""))
							if taken.size()>1:break
					note="Подобрано · "+taken[0] if taken.size()==1 else "Получено"
				note = persist(note)
				if id not in game.encounter.loot.sources and obj.get("kind")=="ground":
					var another := game.drop_near()
					if another and game.encounter.loot.sources[another].kind=="ground":
						id = another
						ui.loot_id = id
				if game.guide.explaining or id not in game.encounter.loot.sources:
					resume()
					toast(note)
					return
		_: return
	ui.loot_view(game,note)

const Card:=preload("res://modules/game/appraisal.gd")

func cargo_use(op: String, dest: String="") -> String:
	var c:=game.cargo
	var row:Array=c.cells.get(ui.from_slot,[])
	var slot:=ui.from_slot.get_slice(":",1)
	var key:String=row[0] if row else (game.hand if slot=="hand" else c.worn.get(slot,""))
	if not key:return "Выберите вещь"
	if Card.locked(game):return "Сначала завершите действие и выйдите из боя"
	if op=="unequip" and slot=="hand":op="quick_equip"
	match op:
		"quick_pin":
			if not row or key not in game.equipment():return "Выберите оружие или инструмент"
			learn("pin_item")
			return "Коснитесь нужного места на панели внизу"
		"assign","quick_equip":
			if key not in game.equipment():return "Нельзя взять в руки"
			var switch_copy:=false
			if row:
				var p:=Journey.Parcel.packet(game,ui.from_slot)
				if op=="quick_equip" and p.left<1:return "Сначала почините инструмент"
				switch_copy=c.choose(game,row)
			if op=="assign":
				if not row or not game.assign_slot(dest.to_int(),key):return "Панель недоступна"
				learn("pin_item")
				learn("slot")
			else:
				var held:="fists" if key==game.hand and not switch_copy else key
				if not game.equip(held):return "Дождитесь конца движения"
				learn("hand_"+held)
				if held in game.Data.Arsenal.LIFE:learn("equip")
				if held=="dagger":learn("knife")
			scene.traveler.stop()
			scene.traveler.hold(game.hand,game.workshop.grade(game.hand))
		"outfit","unequip":
			var replacing:bool=op=="outfit" and key in c.worn.values()
			if not Card.slot(key) or Card.slot(key)=="hand":return "Это нельзя надеть"
			var copy:=game.Cargo.ordinal(row) if row else 0
			var swapped:=c.choose(game,row) if row else false
			if replacing and not swapped:return "Уже надето"
			if not replacing:
				var issue:=c.dress(key,game.inventory,game.workshop.tools)
				if issue:
					if swapped:
						for back_row:Array in c.cells.values():
							if back_row[0]==key and back_row!=row and game.Cargo.ordinal(back_row)==copy:
								c.choose(game,back_row)
								break
					return issue
			if key=="shirt" and "outfit" in c.worn:learn("port_dress")
			learn("wear_item" if op=="outfit" else "remove_item")
			game.apply_stats()
			scene.replace_hero(game.look)
		"use":
			if not row:return "Выберите расходник"
			if key in Journey.Data.Folio.GOODS:
				var why:=game.learn_print(key)
				if why:return why
				learn("read_print")
				ui.from_slot=""
				return persist("Изучено · "+Journey.Data.Folio.SHEETS[Journey.Data.Folio.route(key)][1])
			var before:=vital_values()
			var issue:=game.techniques.invoke(game,key)
			if issue:return issue
			record_recovery(before)
			if key=="spring":learn("drink")
			learn("consume")
		"mend":
			if not row:return "Выберите изношенную вещь"
			var issue:=c.mend(game,row)
			if issue:return issue
			learn("repair")
		_:return ""
	ui.from_slot=""
	return persist({"mend":"Восстановлено","assign":"Назначено на панель","outfit":"Надето","unequip":"Снято","use":game.techniques.last_note}.get(op,"В руках · "+game.hand_name()))

func cargo_action(action: String) -> void:
	if action!="discard":
		ui.confirm_drop = ""
	var c := game.cargo
	var op := action.get_slice("/",0)
	var key := action.get_slice("/",1)
	var note := ""
	match op:
		"bag": ui.bag_id = key
		"mend","quick_equip","quick_pin","assign","outfit","use","unequip":
			note=cargo_use(op,key)
		"discard":
			var addr := ui.from_slot
			var p := Journey.Parcel.packet(game,addr)
			if not p:
				return
			var valuable: bool = p.has("left") or p.id==game.hand or Card.rank_of(p)>0 or p.id in game.Cargo.ARMOR or p.id in game.Cargo.BAGS
			if valuable and ui.confirm_drop!=addr:
				ui.confirm_drop = addr
				note = "Оставить на земле на 30 минут? Нажмите ещё раз."
			else:
				note = Journey.Parcel.new(game).discard(game,addr,ui.carry_n)
				if not note:
					learn("discarded")
					ui.from_slot = ""
					note = persist("На земле · 30 минут игрового времени")
		"organize":
			c.cells.clear()
			ui.from_slot = ""
			c.sync(game.inventory,game.workshop.tools)
			learn("tidy")
			note = persist("Стопки объединены")
		"inspect":
			if ui.from_slot in c.cells:
				var item: String = c.cells[ui.from_slot][0]
				if not Card.locked(game) and c.choose(game,c.cells[ui.from_slot]):
					if game.hand==item:
						game.equip("fists")
					persist("")
				ui.category = 0
				book("pack",item)
				return
		"split":
			if ui.from_slot in c.cells:
				var n: int = c.cells[ui.from_slot][1]
				ui.carry_n = clampi(ceili(n/2.0) if key=="half" else ui.carry_n+(1 if key=="up" else -1),1,n)
		"cell","drag":
			if op=="drag":
				if not key in c.cells:
					return
				if ui.from_slot!=key:
					ui.carry_n = c.cells[key][1]
				ui.from_slot = key
				key = action.get_slice("/",2)
			if key==ui.from_slot:
				ui.from_slot = ""
			elif key.begins_with("pin:"):
				note=cargo_use("assign",key.get_slice(":",1)) if ui.from_slot in c.cells else "Сначала выберите предмет в сумке"
			elif key.begins_with("wear:"):
				var dest:=key.get_slice(":",1)
				if not ui.from_slot in c.cells:
					ui.from_slot=key
					note="Ячейка · "+str(Card.Slots[dest])
				elif dest!=Card.slot(c.cells[ui.from_slot][0]):
					note="Не подходит для этой ячейки"
				else:note=cargo_use("quick_equip" if dest=="hand" else "outfit")
			elif ui.from_slot in c.cells:
				note = c.move(ui.from_slot,key,ui.carry_n)
				if not note:
					learn("move_stack")
					note = persist("Перемещено")
					ui.from_slot = ""
			elif key in c.cells:
				ui.from_slot = key
				ui.carry_n = c.cells[key][1]
				learn("stack")
				if c.cells[key][0] in game.equipment():
					learn("find_gear")
				if c.cells[key][0]=="pick":
					learn("wear")
				if c.cells[key][0] in ["axe","pick"]:
					learn(c.cells[key][0])
		_: return
	ui.cargo_view(game,note)

func execute(action: String) -> void:
	if screen in ["play","break"] and action.begins_with("belt/"):
		controls.reset()
		screen="break"
		ui.art_index=clampi(action.get_slice("/",1).to_int(),0,2)
		ui.break_menu(game,"","effects")
		return
	if screen=="break" and ui.page=="effects" and action.begins_with("bind/"):
		if game.techniques.assign(game,ui.art_index,action.get_slice("/",1)):
			if write_game()!=OK:
				resume()
				toast("Ошибка сохранения панели")
			else:ui.break_menu(game,"","effects")
		return
	if screen=="break" and ui.page=="talents" and action.begins_with("invoke/"):
		var key:=action.get_slice("/",1)
		var before:=vital_values()
		var issue:=game.techniques.invoke(game,key)
		if not issue:record_recovery(before)
		ui.progression(game,"tree",issue if issue else persist(game.techniques.last_note))
		return
	if action=="orders" and screen in ["play","pause"]:
		controls.reset()
		screen="orders"
		ui.commissions(game,"")
		return
	if screen=="orders":
		handle_orders(action)
		return
	if action.begins_with("lesson/") and screen in ["home","play","lesson","pause","visit"]:
		teach(action.get_slice("/",1),action.get_slice("/",2))
		return
	if screen=="break" and ui.page=="stats":
		if action=="reset_stats" or action.get_slice("/",0) in ["stat","add","sub"]:
			if action!="reset_stats":
				learn("attributes")
			ui.draft_stat(game,action)
			return
		if action=="apply_stats":
			var stats := game.skills.rpg
			var before := stats.spent.duplicate()
			if stats.assign(ui.proposed):
				game.apply_stats()
				if write_game()!=OK:
					stats.spent = before
					game.apply_stats()
					ui.stat_note.text = "Не удалось сохранить. Повторите или отмените."
					return
				ui.proposed.clear()
				ui.show_stats(game)
				ui.stat_note.text = "Очки распределены и сохранены"
			return
	if screen=="break" and ui.page in ["tracks","talents"]:
		if action.begins_with("track/"):
			var target := action.get_slice("/",1)
			ui.show_path(game,target)
			learn("skills")
			if ui.path_id==target:
				ui.focus_path(game,target)
				learn("talents")
			return
		if action.begins_with("tree_for/"):
			ui.focus_path(game,action.get_slice("/",1))
			learn("talents")
			return
	if screen=="break" and action=="talent_selected" and ui.page=="talents":
		learn("node")
		return
	if screen=="break" and (action.begins_with("rpg/") or action.begins_with("invest/") or action in ["wind","refund"]):
		var r := game.skills.rpg
		var key := action.get_slice("/",1)
		var tab := "stats" if key in r.STATS else "tree"
		var note := ""
		if action.begins_with("rpg/"):
			tab = key
		elif action=="wind":
			var before:=vital_values()
			if game.second_wind():
				record_recovery(before)
				note = persist("Энергия восстановлена")
		elif action=="refund":
			if game.jobs or game.line.fish:
				note = "Перед сбросом завершите заготовки и рыбалку"
			elif game.cargo.mass(game.inventory,game.workshop.tools)>game.cargo.limit-2000*r.rank("pack"):
				note = "Сначала разгрузите сумки"
			else:
				r.ranks.clear()
				for index in 3:
					if game.techniques.slots[index] in game.techniques.ARTS:game.techniques.slots[index]=""
				game.apply_stats()
				note = persist("Очки талантов возвращены")
		elif key in r.TREE and (game.encounter.mode or r.TREE[key].track not in ["hunt","process"]) and r.invest(key):
			game.apply_stats()
			if key in game.techniques.ARTS and "" in game.techniques.slots:
				game.techniques.assign(game,game.techniques.slots.find(""),key)
			note = persist("Выбор сохранён")
		ui.progression(game,tab,note)
		return
	if action=="arrange" and game and screen=="settings":
		screen = "arrange"
		learn("layout")
		ui.arrange(game,settings)
		return
	if screen=="arrange" and action.begins_with("hud/"):
		var op := action.get_slice("/",1)
		if op=="save":
			if settings.write()!=OK:
				ui.arrange_info.text = "Не удалось сохранить расположение"
				return
			learn("layout_done")
			screen = "settings"
			ui.options(settings)
		elif op=="cancel":
			back()
		else:
			ui.resize_layout(settings,op)
		return
	if action=="journal" and screen=="play":
		if game.guide.protected_intro():
			book("craft")
		else:
			screen = "journal"
			controls.reset()
			ui.jobs_menu()
		return
	if screen=="journal":
		if action.begins_with("station/"):
			open_station(action.get_slice("/",1))
			return
		if action.begins_with("tab/"):
			book(action.get_slice("/",1))
			return
	if action=="cargo" and screen in ["play","pack"]:
		screen = "cargo"
		ui.confirm_drop = ""
		ui.from_slot = ""
		ui.finger_id = -2
		learn("bags")
		learn("pack_panel")
		if game.guide.active and game.guide.step=="wear":
			ui.bag_id = "all"
		ui.cargo_view(game)
		return
	if screen in ["loot","cargo"] and action not in ["help","back","resume","pause","pack"]:
		if action.begins_with("tab/"):
			book(action.get_slice("/",1))
		elif screen=="loot" and ui.loot_id.begins_with("chest/"):
			chest_action(action)
		elif screen=="loot":
			loot_action(action.get_slice("/",0),action.get_slice("/",1))
		else:
			cargo_action(action)
		return
	if screen=="slots":
		if action=="back":
			back()
		elif action=="unpin" or action.begins_with("assign/"):
			var key := ui.selected
			var i := game.hotbar.find(key) if action=="unpin" else int(action.get_slice("/",1))
			if game.assign_slot(i,"" if action=="unpin" else key):
				if action!="unpin":
					learn("slot")
				book(ui.page,key,persist("Панель сохранена · перетащите значок для обмена"))
		return
	if screen=="break" and action.begins_with("loadout/"):
		var item := action.get_slice("/",1)
		ui.gear_group = Journey.Data.gear_group(item)
		if not ui.gear_group:
			ui.gear_group = "tools"
		book("gear",item)
		return
	if action.begins_with("hero/") and (screen=="break" or (screen=="pack" and ui.page in ["skills","gear"])):
		var section := action.get_slice("/",1)
		if section in ["attributes","tracks","talents"]:
			learn(section)
		if section in ["gear","equipment"]:
			book("gear")
			return
		screen = "break"
		if section in ["skills","tracks","standing","attributes"]:
			ui.progression(game,{"skills":"tracks","attributes":"stats"}.get(section,section))
		elif section=="talents":
			ui.focus_path(game,"")
		elif section in ui.HERO:
			ui.break_menu(game,"",section)
		return
	if screen=="help":
		if action=="back":
			back()
		else:
			ui.navigate(action)
			if ui.current.begins_with("animal/"):
				learn("notes")
		return
	if action=="help" and game:
		controls.reset()
		ui.reeling = false
		previous_screen = screen
		screen = "help"
		ui.show_help(game,previous_screen,build_kind)
		return
	if action=="chart" and screen in ["pause","play"]:
		chart_order=""
		chart_paused=screen=="pause"
		controls.reset()
		screen="chart"
		ui.chart(game)
		learn("atlas")
		return
	if screen=="chart" and action.begins_with("atlas/"):
		var op:=action.get_slice("/",1)
		if op=="species":learn("notes")
		if ui.map_action(op,action.get_slice("/",2)):
			if write_game("map")!=OK:ui.map_hint.text="Метка в памяти · ошибка записи"
		return
	if screen=="shop":
		if action=="back":back()
		elif action.begins_with("info/") and action.get_slice("/",1) in game.market.shelves(game):
			ui.offer_key=action.get_slice("/",1)
			ui.offer_copy=""
			learn("appraise")
			ui.bazaar(game)
		elif action=="next_copy" and ui.offer_key:
			var copies:=game.market.copies(game,ui.offer_key)
			var index:=copies.find(ui.offer_copy)+1
			ui.offer_copy=copies[index] if index<copies.size() else ""
			ui.bazaar(game)
		elif action.begins_with("trade/"):
			var key:=action.get_slice("/",2)
			var note:=game.market.trade(game,key,action.get_slice("/",1)=="buy",ui.trade_amount,ui.offer_copy if ui.offer_key==key else "")
			if not note:
				sound.cue("pickup")
				learn("deal")
				if key=="shirt" and action.begins_with("trade/buy"):learn("port_buy")
				if key=="ore" and action.begins_with("trade/buy"):learn("ore")
				save_visit()
				ui.offer_copy=""
				note="Ошибка записи" if visit_error else "Сделка · "+Journey.Cargo.label(game.market.base(key))+" × "+str(ui.trade_amount)
			ui.bazaar(game,note)
		elif action in ["batch/minus","batch/plus"]:
			ui.trade_amount=clampi(ui.trade_amount+(1 if action=="batch/plus" else -1),1,20)
			ui.bazaar(game)
		return
	if screen in ["visit","kitchen"]:
		if action=="back":
			back()
		elif action=="oven" and screen=="visit" and game.visit.at_stall():
			screen="shop"
			controls.reset()
			ui.trade_amount=1
			ui.trade_scroll=0
			learn("stall")
			ui.bazaar(game)
		elif action=="oven" and game.visit.can_work() and game.visit.selected_workplace()==ui.oven.get_meta("target",""):
			toast(Journey.Yard.DENIED)
		elif screen=="kitchen" and action.begins_with("cook/"):
			var key := action.get_slice("/",1)
			if key in game.workshop.recipes and game.workshop.recipes[key][1]==game.visit.selected_workplace():
				start_work(key)
		elif screen=="visit" and action in ["ccw","cw","down","up","tilt_up","tilt_down"]:
			var v := scene.profile
			if action in ["ccw","cw"]:
				v.x = wrapf(v.x+(30 if action=="cw" else -30),-180,180)
			elif action.begins_with("tilt_"):
				v.y = clampf(v.y+(5 if action=="tilt_up" else -5),26,58)
			else:
				v.z = clampf(v.z+(1 if action=="down" else -1),7,16)
			settings.views.fill(v)
			visit_step(0)
		return
	if action.begins_with("fire/") and screen=="fire":
		hearth(action.get_slice("/",1))
		return
	if screen=="new" and action.begins_with("origin/"):
		ui.cycle_story(1 if action=="origin/next" else -1)
		return
	if action.begins_with("rule/") and screen=="new":
		ui.change_rule(action.get_slice("/",1))
		return
	if action in ["strike","heavy","evade","block"] and screen=="play":
		fight(action)
		return
	if action=="break/open" and screen=="pack" and ui.page=="skills":
		break_action("open")
		return
	if action.begins_with("break/") and screen in ["play","break"]:
		if action=="break/open":
			learn("summary")
			learn("panel")
		break_action(action.get_slice("/",1))
		return
	if screen=="play":
		if action.begins_with("hand/"):
			var id := action.get_slice("/",1)
			if id==game.hand:
				id = "fists"
			if game.equip(id):
				scene.traveler.stop()
				scene.traveler.hold(id,game.workshop.grade(id))
				learn("put_away" if id=="fists" else "use_slot")
				if id=="dagger":
					learn("knife")
				learn("hand_"+id)
				if id in Journey.Data.Arsenal.WEAPONS and id!="fists":
					learn("equip")
				if write_game()!=OK:
					toast("Ошибка сохранения")
			else:
				toast("Почините инструмент" if id in Journey.Data.TOOLS and game.workshop.grade(id)<0 else "Завершите действие")
			refresh_hud()
			return
		if action.begins_with("swap/"):
			var i := int(action.get_slice("/",1))
			var j := int(action.get_slice("/",2))
			if i>=0 and i<game.SLOT_COUNT and j>=0 and j<game.SLOT_COUNT:
				var key := game.hotbar[i]
				game.hotbar[i] = game.hotbar[j]
				game.hotbar[j] = key
				refresh_hud()
				toast(persist("Панель изменена"))
			return
		if action=="seed":
			var crops := game.garden.CROPS.keys()
			ui.seed_id = crops[(crops.find(ui.seed_id)+1)%crops.size()]
			learn("seed")
			refresh_hud()
			return
	if action.begins_with("look/") and game and screen in ["settings","look"]:
		if graphics_dirty:
			ui.options(settings,"Сначала примените изменения графики")
			return
		customize(action.get_slice("/",1))
		return
	if action.begins_with("world/") and not game:
		world_action(action)
		return
	if screen == "place":
		placement(action)
		return
	match action:
		"stop_fishing": finish_fishing("Леска смотана")
		"pause", "back", "home": back()
		"meter":
			ui.diagnostics = not ui.diagnostics
			resume()
		"resume": resume()
		"view","turn_left","turn_right","lower","higher","reset_view":
			if screen not in ["play","view","pause"]:
				return
			screen = "view"
			if action in ["turn_left","turn_right"]:
				learn("camera")
			controls.reset()
			var p := scene.profile
			match action:
				"turn_left": p.x = wrapf(p.x-30,-180,180)
				"turn_right": p.x = wrapf(p.x+30,-180,180)
				"lower": p.y = maxf(26,p.y-5)
				"higher": p.y = minf(58,p.y+5)
				"reset_view": p = Vector3(0,39.5212,10.5)
			settings.views.fill(p)
			scene.update_view(0,false)
			ui.view_controls(scene.indoor,p)
		"zoom_in","zoom_out":
			var before := scene.zoom
			scene.zoom = clampf(scene.zoom + (-1 if action=="zoom_in" else 1),7,16)
			if before!=scene.zoom:
				scene.update_view(0,false)
				learn("zoom")
		"new":
			screen = "new"
			ui.new_world(slot.exists())
		"start":
			var key := ui.field.text.strip_edges()
			if key.is_empty():
				key = str(randi())
			var state := Journey.new(key,Journey.Island.VERSION,ui.lessons and ui.story=="wayfarer")
			state.vitals.mode = ui.needs
			state.encounter.mode = ui.hunting
			state.guide.configure(ui.lessons)
			if not state.origin.begin(state,ui.story):
				ui.story_hint.text = "Место недоступно. Выберите другую историю."
				return
			open_creator(state)
		"load":
			open_slot(slot)
		"save", "leave":
			if not commit_step("save"):
				pause_game("Ошибка сохранения")
			elif action == "leave":
				show_home()
			else:
				pause_game("Мир сохранён")
		"diagnose":
			screen="diagnostics"
			ui.diagnostic_menu(history.archived.size(),history.io_failed)
		"settings":
			if game:
				learn("preferences")
			screen = action
			ui.options(settings)
		"licenses":
			screen = action
			ui.licenses()
		"style_mode","hud_size","layout","quality", "fps", "models", "weather", "stick", "contrast","restore_profile":
			if settings.safe_target and (action=="style_mode" or (settings.staged_quality<0 and action in ["models","weather"])):
				ui.options(settings)
				return
			if action in ["models","weather","quality","restore_profile"]:
				graphics_dirty = true
			if action=="style_mode":
				settings.style_mode = (settings.style_mode+1)%3
				scene.style_mode = settings.style_mode
				scene.lighting()
			elif action=="hud_size":
				settings.hud_size = (settings.hud_size+1)%3
			elif action=="layout":
				settings.lefty = not settings.lefty
			elif action=="stick":
				settings.sensitivity = (settings.sensitivity+1)%3
			elif action=="contrast":
				settings.contrast = not settings.contrast
			elif action == "models":
				settings.staged_models = int(not settings.preview_models())
			elif action == "weather":
				settings.staged_weather = (settings.preview_weather() + 1) % Expedition.Climate.NAMES.size()
			elif action in ["quality","restore_profile"]:
				settings.stage_profile(action=="restore_profile")
			else:
				settings.cap = Settings.CAPS[(Settings.CAPS.find(settings.cap) + 1) % Settings.CAPS.size()]
			if not graphics_dirty:
				apply_settings()
			Engine.max_fps = 20
			if not graphics_dirty and settings.write() != OK:
				settings.read()
				apply_settings()
				ui.options(settings,"Не удалось сохранить настройки. Проверьте свободное место.")
				return
			ui.options(settings)
		"pack":
			if screen in ["pack","cargo"]:
				resume()
			elif screen=="play":
				controls.reset()
				execute("cargo")
		"nearby":
			if screen!="play" or ui.focus_key!=ui.context(game).key:
				return
			match ui.nearest_action:
				"inspect":
					var job:=game.contracts.field_case(game,ui.source_id)
					if not job:return
					controls.reset()
					screen="orders"
					ui.field_inspection(job)
				"depth":
					var id:=ui.source_id
					var reason:=game.depths.impediment(game,id)
					if reason:
						toast(reason+" · подкрадитесь на полшага")
						return
					if write_game("threshold")!=OK:
						toast("Ошибка записи · переход отменён")
						return
					if game.depths.interact_now(game,id):
						controls.reset()
						if id=="machine":
							refresh_hud()
							toast(persist(game.depths.MACHINES[game.depths.active][2]))
						elif id.begins_with("hall"):
							refresh_hud()
							toast(persist(game.depths.notice))
						elif id=="cache":
							learn("cache_open")
							refresh_hud()
							toast(persist("Заберите содержимое тайника"))
						else:
							start(game)
							learn("go_up" if id=="exit" else "go_down")
							toast(persist("Снова на поверхности" if id=="exit" else game.depths.TITLE[id]+" · "+game.depths.status(id)))
				"news":
					var tip:=game.town.news(game,ui.source_id.to_int())
					if tip:
						learn("street")
						toast(tip,true)
				"speak":
					if game.contracts.talk(game,ui.source_id):
						controls.reset()
						screen="orders"
						learn("talk_port")
						ui.commissions(game,ui.source_id,"" if write_game("contact")==OK else "Ошибка сохранения")
				"public": open_station(game.town.selected_workplace())
				"market":
					controls.reset()
					screen="shop"
					ui.trade_amount=1
					ui.trade_scroll=0
					learn("stall")
					ui.bazaar(game)
				"loot": open_loot(ui.source_id)
				"door":
					var door := game.site.closest(game.position,["door"])
					if door>=0 and game.site.toggle(door,game.position):
						sound.cue("door")
						scene.update_view(0,false)
						refresh_hud()
						toast(persist("Дверь открыта" if game.site.parts[door].open else "Дверь закрыта"))
					else:
						toast("Освободите проход")
				"chest": open_loot("chest/"+str(game.site.closest(game.position,["chest"])))
				"farm": book("farm")
				"bench","forge","furnace","lab": open_station(ui.nearest_action)
				"fire": hearth("open")
				_: book("pack")
		"build":
			book("build","fire" if game.guide.active and game.guide.step in ["switch","placed_fire","fuel","light"] else "camp")
		"camp": book("build","camp")
		"collect":
			if screen == "pack":
				resume()
			if screen == "play":
				use_active()

		_:
			if screen == "pack":
				book_action(action)

func open_station(id: String) -> void:
	var first := ""
	for key: String in game.workshop.recipes:
		if game.workshop.recipes[key][1]!=id:
			continue
		if not first:
			first = key
		if not game.craft_problem(key):
			first = key
			break
	if first:
		if game.station_ready(id):learn("at_"+id)
		book("craft",first,Journey.Yard.DENIED if Journey.Yard.borrowed(game,id) else "")

func hearth(key: String) -> void:
	controls.reset()
	var index := game.site.closest(game.position,["fire"])
	if index<0:
		resume()
		return
	if key=="cook":
		open_station("fire")
		return
	screen = "fire"
	var note := ""
	if key!="open":
		note = game.tend(key)
		if not note:
			learn(key)
			note = persist("")
	ui.hearth(game,game.site.parts[index],note)

func lag_chosen(ok:bool,paths:PackedStringArray,_filter:int,data:String)->void:
	selecting_file=false
	screen="settings"
	var saved:=ok and paths.size()==1 and Worlds.export_file(paths[0],data)
	ui.options(settings,"Последние лаги · JSON сохранён" if saved else "Запись отменена · история осталась в игре")

func diagnostic_report(include_android: bool) -> Dictionary:
	var report := guard.report(settings,scene)
	report.last_frame = measured
	report.probe=ui.probe
	report.note = "Zero counters can be unavailable. Interrupted sessions may include OS shutdowns."
	report.sessions = history.report()
	if include_android:
		report.android_exits = AndroidExit.collect()
	return report

func export_diagnostics(include_android: bool) -> void:
	var report := diagnostic_report(false)
	var keys: Array = []
	for previous: Dictionary in report.sessions.interrupted:
		keys.append(previous.id)
	var callback := archive_chosen.bind(report,keys) if include_android else report_chosen.bind(JSON.stringify(report),keys)
	selecting_file = true
	if ui.choose_file(true,callback,true,include_android)!=OK:
		selecting_file = false
		screen="settings"
		ui.options(settings,"Диалог сохранения недоступен")

func archive_chosen(ok: bool, paths: PackedStringArray, _filter: int, report: Dictionary, keys: Array) -> void:
	var note := "Экспорт отменён · журнал остался в игре"
	if ok and paths.size()==1:
		ui.dialog("Сохраняем ZIP…",110)
		await get_tree().process_frame
		var archive := NativeArchive.new()
		if await archive.save(paths[0],report):
			history.exported(keys)
			note = "ZIP сохранён · стек Android недоступен"
			if archive.stored:
				note = "ZIP сохранён · отчётов %d · стеков %d"%[archive.stored,archive.decoded]
			if history.archived:
				note+=" · ещё %d"%history.archived.size()
		else:
			note = "ZIP не проверен · журнал остался в игре"
	selecting_file = false
	screen="settings"
	ui.options(settings,note)

func report_chosen(ok: bool, paths: PackedStringArray, _filter: int, data: String, keys: Array=[]) -> void:
	selecting_file = false
	var saved := ok and paths.size()==1 and Worlds.export_file(paths[0],data)
	if saved:
		history.exported(keys)
	screen="settings"
	var message := "Диагностика сохранена" if saved else "Файл не записан. Журнал сохранён в игре."
	if saved and history.archived:
		message+=" · Осталось сеансов для экспорта %d"%history.archived.size()
	ui.options(settings,message)

func fight(action: String) -> void:
	game.update_temperature(settings.weather)
	var combat := game.encounter
	if combat.mode==0:
		toast("В этом мире охота отключена")
		return
	if game.hand in Journey.Data.TOOLS and action!="evade":
		toast("Уберите инструмент или возьмите оружие")
		return
	if action=="block":
		if combat.block(game.vitals,guard_pointer!=-1,game.direction):
			sound.cue("cloth",.8,.82)
			learn("guard")
			scene.traveler.defend(combat.weapon,combat.guard)
		else:
			toast("Для блока нужны энергия и передышка")
	elif action=="evade":
		if combat.dodge(controls.movement(get_viewport().get_mouse_position()-get_viewport().get_visible_rect().size/2).rotated(-scene.yaw),game.direction,game.vitals):
			sound.cue("cast",.74,.77)
			combat.cooldown -= game.skills.rpg.dodge_discount()
			learn("dodge")
			scene.traveler.evade(game.hand,combat.evade)
		else:
			toast("Передышка перед уклонением")
	else:
		var reason := combat.strike(game.ecology,game.site,game.position,game.vitals,game.direction,action=="heavy")
		if reason:
			toast(reason)
			return
		var aim := game.ecology.animals[combat.target].pos-game.position
		game.direction = aim.normalized() if aim else game.direction
		sound.danger()
		sound.cue("blade" if combat.weapon!="fists" else "cloth")
		scene.traveler.attack(combat.weapon,aim,combat.delay,combat.heavy)
	refresh_hud()

func break_action(key: String) -> void:
	controls.reset()
	screen = "break"
	game.update_temperature(settings.weather)
	var before:=vital_values()
	var note := ""
	match key:
		"water":
			if game.drink():
				record_recovery(before)
				learn("drink")
				resume()
				scene.traveler.act(&"interact")
				toast(persist("Вода %d · фляг с водой %d"%[game.vitals.water,game.inventory.get("spring",0)]))
				return
			note = "У берега можно пить и наполнить флягу"
		"wrap":
			note = game.bandage()
			if not note:
				record_recovery(before)
				resume()
				toast(persist("Раны перевязаны"))
				return
		"eat":
			for item: String in ["supper","stew","broth","radish","berry"]:
				if game.eat(item):
					record_recovery(before)
					resume()
					scene.traveler.act(&"interact")
					toast(persist("Съедено   ·   "+str(Journey.ITEMS[item])))
					return
			note = "Нет еды. Соберите урожай или приготовьте уху у огня."
		"rest","sleep":
			sleeping = key=="sleep"
			if game.encounter.warning>=0 or game.encounter.target>=0:
				note="Сначала выйдите из боя"
			elif sleeping and not game.sheltered():
				note = "Спите под крышей, в лагере или у огня"
			else:
				game.encounter.cancel()
				screen = "rest"
				rest_left = game.rest_duration(sleeping)
				scene.traveler.act(&"sleep" if sleeping else &"sit",0,Vector2.ZERO,rest_left+1)
				ui.resting(sleeping)
				return
	ui.break_menu(game,note)
	if game.guide.active and game.guide.step in ["drink","rest"]:
		ui.highlight_action("break/"+("water" if game.guide.step=="drink" else "rest"))

func open_creator(state: Journey) -> void:
	history.event("creator")
	screen = "creator"
	pending_world = state
	controls.reset()
	ui.frame.hide()
	creator = preload("res://modules/ui/creator.gd").new()
	creator.equipped = state.cargo.worn.duplicate()
	creator.show_gear = state.identity.style.get("layers",false)
	creator.details = state.identity.style.duplicate()
	creator.nickname.text = state.identity.hero_name
	creator.locked = state.identity.race if game else ""
	creator.look = state.identity.appearance.duplicate()
	if game and not creator.look:
		# Edit a projection. Cancel keeps the three original indices and empty v1 profile.
		var projected := Expedition.Traveler.Rig.Studio.legacy(state.look)
		creator.look = VDRaces.default_appearance(&"lepus")
		for key: String in ["ears","covering","outfit"]:
			creator.look[key] = projected[key]
	creator.closed.connect(back)
	creator.applied.connect(finish_creator)
	ui.add_child(creator)

func finish_creator(look: Dictionary) -> void:
	if screen!="creator" or (game and game.identity.race!=look.race):
		return
	var identity := pending_world.identity
	if not identity.restore({"race":String(look.race),"look":look,"style":creator.details,"name":creator.nickname.text}):
		creator.title = "Проверьте внешность"
		return
	creator.hide()
	creator.queue_free()
	if game:
		scene.replace_hero(game.look)
		resume()
		toast(persist("Облик сохранён"))
		return
	var entry := worlds.create(pending_world)
	if entry:
		slot = entry
		start(pending_world)
	else:
		screen = "home"
		ui.home(slot.exists(),"Не удалось создать мир")

func customize(key: String) -> void:
	if key=="open" and (game.identity.appearance or (scene.use_studio and scene.traveler.rig)):
		open_creator(game)
		return
	if key == "apply":
		game.look.assign(draft)
		resume()
		toast(persist("Облик сохранён"))
		return
	if key == "open":
		controls.reset()
		screen = "look"
		draft = game.look.duplicate()
	else:
		var i := int(key)
		draft[i] = (draft[i]+1) % Interface.LOOK_NAMES[i].size()
	scene.replace_hero(draft)
	scene.hero.rotation.y = PI/4
	scene.traveler.portrait_trim()
	scene.target.hide()
	scene.camera.size = 2.55
	scene.camera.near = 0.65
	var focus := scene.hero.position + Vector3.UP * 0.84 + scene.camera.basis.x * 0.86
	scene.camera.position = focus + Vector3(1.5,0.82,1.5)
	scene.camera.look_at(focus)
	ui.profile(draft)

func teach(action: String, chapter: String="") -> void:
	if action=="keys" and chapter.is_valid_int() and int(chapter)>=0 and int(chapter)<ui.CONTROLS.size():
		if screen!="lesson":
			ui.chapter_id = game.guide.section() if game else "intro"
		screen = "lesson"
		controls.reset()
		ui.controls_card(game,int(chapter))
		return
	if screen=="lesson" and not ui.showing_controls and action in ["prev","next"]:
		ui.read_tip(ui.lesson_index+(1 if action=="next" else -1))
		return
	if action=="start" or action=="select" and screen=="lesson":
		controls.reset()
		screen = "lesson"
		ui.lesson(game,chapter)
		return
	if not game or not game.guide.enabled:
		return
	var guide := game.guide
	if action=="go":
		if not guide.explaining:
			return
		var cover := ui.frame.get_node_or_null("Explanation")
		if cover:
			ui.frame.remove_child(cover)
			cover.queue_free()
		guide.explaining = false
		if screen=="play":
			refresh_hud()
		guide_dirty = true
		return
	match action:
		"begin","restart","replay":
			if action=="replay":
				chapter = "intro"
			if game.visit and chapter=="intro":
				return
			if not guide.select(chapter,game.vitals.mode,game.encounter.mode,action!="begin"):
				return
		"end":
			guide.active = false
			guide.explaining = false
		"continue":
			if not guide.step or game.visit and guide.section()=="intro":
				return
			guide.active = true
			guide.explaining = false
		"skip":
			if not guide.step:
				return
			guide.explaining = false
			guide.active = true
			guide.event(guide.step,true)
		_: return
	if guide.protected_intro():
		game.encounter.cancel()
	if game.visit:
		screen = "visit"
		ui.visit_hud(settings)
		visit_step(0)
		save_visit()
		return
	resume()
	if write_game()!=OK:
		toast("Ошибка сохранения")

# A manual save / return from C02 must include its own lesson checkpoint.
# Restore the lesson cursor as well as the visit if the save could not commit.
func commit_step(key: String) -> bool:
	var guide := game.guide
	if not guide.active or guide.step!=key:
		return write_game()==OK
	var before := guide.journal().duplicate(true)
	guide.event(key)
	if write_game()==OK:
		return true
	guide.read_journal(before)
	return false

func learn(key: String) -> void:
	if game.guide.event(key):
		guide_dirty = true
		ui.highlight(null)
		if screen=="visit":
			ui.coach(game,screen)
		if screen=="play" and is_instance_valid(ui.task):
			ui.refresh_guide(game)
			toast("✓ Шаг выполнен" if game.guide.active else "✓ Урок завершён · Пауза → Журнал уроков")

func mark_destination() -> void:
	ui.marker.hide()
	if not game.guide.active:
		return
	var step := game.guide.step
	if step=="city" and game.island.land.PORT.has_point(game.position):
		learn("city")
		return
	if step=="home" and game.position.x< -48 and not game.island.land.PORT.has_point(game.position):
		learn("home")
		return
	if step=="cross" and game.position.x<= -53:
		learn("cross")
		return
	var point := Vector2.INF
	var best := INF
	if step in ["take_wood","take_stone"]:
		var id := game.encounter.loot.nearest(game.position,INF,"wood" if step=="take_wood" else "stone")
		if id:
			point = game.encounter.loot.sources[id].at
		elif game.guide.protected_intro():
			# A bundle can expire while the player explores. Return to the
			# productive action without spawning a free replacement.
			game.guide.step = "chop" if step=="take_wood" else "mine"
			guide_dirty = true
	elif step in ["open_drop","take_drop","carcass","cut","claim"]:
		for item: Dictionary in game.encounter.loot.sources.values():
			if item.kind!=("ground" if step in ["open_drop","take_drop"] else "corpse"):
				continue
			var d := game.position.distance_squared_to(item.at)
			if d<best:
				best = d
				point = item.at
	elif step in ["pickup","gravel","chop","mine"]:
		for id: String in game.island.objects:
			var obj := game.island.objects[id]
			if not game.tutorial_target(id,step):
				continue
			var d := game.position.distance_squared_to(obj.at)
			if d<best:
				best = d
				point = obj.at
	elif step in ["cross","city","ore","home","stall","inside"]:
		var coast:=game.island.land
		if coast.PORT.has_point(game.position):
			point=coast.TURN if step=="home" else coast.CITY+game.town.stall()
			if step=="inside":
				var entry:Vector3=game.town.transforms.tavern * Vector3(0,0,3)
				point=coast.CITY+Vector2(entry.x,entry.z)
		elif step=="ore" and game.position.x<= -53:
			point=coast.ore
		elif absf(game.position.y-coast.TURN.y)<3:
			point=coast.WEST+Vector2.RIGHT*3
		elif absf(game.position.x-coast.JUNCTION.x)<1.5:
			point=coast.TURN
		else:
			point=coast.JUNCTION
	elif step in ["fuel","light","at_fire","at_bench","at_furnace","at_forge","at_lab","board","ingot","forged","cooked"]:
		var kind: String = {"board":"bench","ingot":"furnace","forged":"forge","cooked":"fire"}.get(step,step.trim_prefix("at_") if step.begins_with("at_") else "fire")
		var index := game.site.closest(game.position,[kind],100)
		if index>=0:
			point = game.site.parts[index].at
	elif step in ["animal","strike"]:
		for a in game.ecology.animals:
			if a.absent>0 or a.fish:
				continue
			var d := a.pos.distance_to(game.position)
			if d<best:
				point = a.pos
				best = d
		if step=="animal" and not game.guide.explaining and not game.observed.is_empty():
			for id: int in scene.wildlife.actors:
				if observable(id):
					var animal := game.ecology.animals[id]
					if animal.fish or not (game.regions.sightings.get(animal.kind,{}).get("seen",0) & (1<<game.regions.sector(animal.pos))):continue
					learn("animal")
					return
	elif step in ["seed","sow","water","harvest"]:
		for plot in game.garden.plots:
			if (plot.crop=="")!=(step in ["seed","sow"]):
				continue
			if game.position.distance_to(plot.at)<best:
				point = plot.at
				best = game.position.distance_to(point)
	elif step in ["cast","catch","drink"]:
		if game.ecology.shores.is_empty():
			game.ecology.water_source(game.position)
		for shore in game.ecology.shores:
			if game.position.distance_squared_to(shore)<best:
				point = shore
				best = game.position.distance_squared_to(shore)
	if point.is_finite():
		var p := scene.camera.unproject_position(game.island.point(point)+Vector3.UP*0.75)
		ui.marker.position = (p-ui.frame.global_position-Vector2(20,40)).clamp(Vector2(20,90),ui.frame.size-Vector2(54,110))
		ui.marker.visible = not ui.task.visible or not ui.task.get_rect().intersects(ui.marker.get_rect())

func open_slot(entry: SaveSlot) -> void:
	history.event("read_slot")
	var state := entry.read_game()
	history.event("slot_read",{"ok":state!=null,"backup":entry.recovered})
	if not state:
		var note := "Нужна новая версия" if entry.unsupported else "Сохранение повреждено"
		if screen == "worlds":
			ui.catalogue(worlds,selection,note)
		else:
			ui.home(true,note)
		return
	slot = entry
	worlds.remember(slot)
	start(state)
	if slot.recovered:
		if game.visit:
			visit_notice = 3
			ui.inn_hint.text = "Загружена резервная копия"
		else:
			toast("Загружена резервная копия")

func world_action(action: String) -> void:
	var op := action.get_slice("/",1)
	var note := ""
	match op:
		"list":
			screen = "worlds"
			worlds.refresh()
			selection = 0
		"select":
			selection = clampi(action.get_slice("/",2).to_int(),0,maxi(0,worlds.entries.size()-1))
		"play":
			open_slot(worlds.entries[selection])
			return
		"copy","restore":
			var entry := worlds.copy(worlds.entries[selection],op=="restore")
			if entry:
				slot = entry
				selection = 0
				note = "Копия создана. Исходный мир сохранён."
			else:
				note = "Не удалось прочитать или записать копию"
		"export","import":
			var data := Worlds.portable(worlds.entries[selection]) if op=="export" else ""
			if op=="export" and data.is_empty():
				note = "Повреждённый мир нельзя экспортировать"
			else:
				selecting_file = true
				if ui.choose_file(op=="export",file_chosen.bind(data)) == OK:
					return
				selecting_file = false
				note = "Выбор файлов недоступен"
	ui.catalogue(worlds,selection,note)

func file_chosen(ok: bool, paths: PackedStringArray, _filter: int, data: String) -> void:
	selecting_file = false
	var note := ""
	if ok and paths.size() == 1:
		if data.is_empty():
			var entry := worlds.import_file(paths[0])
			if entry:
				slot = entry
				selection = 0
				note = "Мир импортирован в новый слот"
			else:
				note = "Импорт не удался. Проверьте файл, версию и свободное место."
		elif Worlds.export_file(paths[0],data):
			note = "Файл сохранён и проверен"
		else:
			note = "Запись не подтверждена. Выберите новое имя и доступную папку."
	ui.catalogue(worlds,selection,note)

func use_active() -> void:
	if game.hand=="rod":
		book("fish")
		return
	if game.hand in ["hoe","spade"] or (game.hand=="fists" and game.garden.index(game.position)>=0):
		var op := game.plot_action()
		if game.hand=="spade" and op=="till":
			op = "dig"
		var grade := game.workshop.grade(game.hand)
		var problem := game.farm(op,ui.seed_id)
		if problem:
			toast(problem)
			return
		var clip: StringName = {"sow":&"plant","till":&"hoe","water":&"water","dig":&"dig"}.get(op,&"interact")
		scene.traveler.act(clip,maxi(0,grade))
		learn(op)
		refresh_hud()
		var result: String = {"till":"Грядка готова","sow":"Семена посажены","water":"Полито","harvest":"Урожай собран","dig":"Земля выровнена"}[op]
		toast(persist(game.warning if game.warning and op in ["till","dig"] else result))
	elif game.hand in Journey.Data.TOOLS or game.hand=="fists":
		interact("collect")
	else:
		fight("strike")

# Never keep a reference to a streamed mesh in a timer or callback. Recheck
# the action at impact. Until then a save contains only the pre-strike state.
func cancel_strike() -> void:
	if pending_strike:
		pending_strike.clear()
		if scene:
			scene.traveler.stop()

func advance_strike(delta: float) -> bool:
	var job := pending_strike
	if job.screen!=screen or job.hand!=game.hand or game.position!=job.origin:
		cancel_strike()
		return false
	job.left -= delta
	if job.left>0.00001:
		return false
	if screen=="play":
		if game.nearest()!=job.target or game.vitals.health<=0:
			cancel_strike()
			return false
		pending_strike = {}
		interact("collect",true,job.mark)
	else:
		if build_kind!=job.target or turn!=job.turn or game.site.snap(build_kind,cursor,turn,free_mode)!=job.point:
			cancel_strike()
			return false
		pending_strike = {}
		placement("confirm",true)
	ui.coach(game,screen)
	prompt()
	return true

func interact(action: String, contact: bool=false, mark: Vector2=Vector2.INF) -> void:
	if pending_strike:
		return
	if action == "collect":
		var wood: int = game.inventory.wood
		var stone: int = game.inventory.stone
		var target := game.nearest()
		var small := target!="" and not game.size_of(target)

		var tree: bool = target != "" and game.island.objects[target].kind == "tree"
		var grade := game.workshop.grade("axe" if tree else "pick")
		var aim: Vector2 = game.island.objects[target].at - game.position if target else Vector2.ZERO
		if target and not small and not contact:
			game.hit = false
			if game.recovery>0:
				return
			var problem := game.needs_tool("axe" if tree else "pick")
			if not game.regions.allowed("gather",game.island.objects[target].at):
				problem = "В охраняемой зоне добыча запрещена"
			if not problem:
				problem = game.breath(game.swing_cost(target))
			if problem or game.visit:
				game.reason = problem
				toast(problem)
				return
			pending_strike = {"screen":screen,"origin":game.position,"target":target,"hand":game.hand,"left":SWING*0.5}
			mark = scene.contact_point(target,tree,aim)
			pending_strike.mark = mark
			scene.traveler.act(&"chop" if tree else &"mine",maxi(0,grade),aim,SWING,mark)
			return
		if contact:
			history.interaction("contact",target)
		var id := game.gather()
		if not game.hit:
			if game.reason:
				toast(game.reason)
			elif not target:
				toast("Подойдите к веткам, дереву или камню")
			return
		if small:
			scene.traveler.act(&"interact",maxi(0,grade),aim)
			if ui.isolation!=3:
				sound.cue("pickup")
		else:
			game.recovery = maxf(0,game.recovery-SWING*0.5)
			if id:
				history.destroyed(id,"tree" if tree else "rock",game)
			scene.strike_resource(target,tree,aim,id!="",mark)
		if id.is_empty():
			refresh_hud()
			if game.warning:
				toast(game.warning)
			return
		if small and tree:learn("find_wood")
		learn(("pickup" if tree else "gravel") if small else ("chop" if tree else "mine"))
		if small:
			scene.remove_model(id)
		var note := "Дерево   +%d" % (game.inventory.wood - wood) if game.inventory.wood > wood else "Камень   +%d" % (game.inventory.stone - stone)
		toast(game.warning if game.warning else (note if small else "Добыча на земле · Подобрать"))
	scene.update_view(0, false)
	refresh_hud()
	if write_game() != OK:
		toast("Не удалось сохранить мир")

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what==NOTIFICATION_APPLICATION_PAUSED:
		cancel_strike()
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_RESUMED,
			NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_OS_MEMORY_WARNING]:
		history.event("lifecycle",{"notification":what,"screen":screen})
	if guard.tracking and what==NOTIFICATION_APPLICATION_PAUSED:
		guard.foreground(false,settings)
	elif guard.tracking and what==NOTIFICATION_APPLICATION_RESUMED:
		guard.foreground(true,settings)
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen!="applying":
			back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if game and write_game() != OK:
			if game.visit:
				visit_error = true
			else:
				pause_game("Ошибка сохранения")
		else:
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		orbit.clear()
		stop_charge()
		lower_guard()
		controls.reset()
		if orbit.dirty:settings.write()
		if game:
			if screen=="help":
				back()
			if screen == "rest":
				scene.traveler.stop()
				pause_game()
			if screen=="working" and work_recipe:
				back()
			if screen=="aiming":
				resume()
			if screen=="fish" and game.line.phase!="landed":
				finish_fishing("Леска смотана")
			if game.visit:
				controls.reset()
				settings.write()
				save_visit()
				return
			var error := write_game("pause")
			if screen not in ["applying","death"] and (screen == "play" or error != OK):
				pause_game("" if error == OK else "Ошибка сохранения")

# Keep the pressing finger for its whole gesture, including drags off the
# button. This never borrows the stick, orbit or ability pointers.
var attack_pointer:=-1

func stop_charge(fire:=false)->void:
	var use:=attack_pointer!=-1 and fire and game and screen=="play"
	attack_pointer=-1
	if not game:return
	var heavy:=game.encounter.draw_time>=game.encounter.HOLD
	game.encounter.draw_time=0.
	if is_instance_valid(ui.attack):ui.attack.queue_redraw()
	if use:command("heavy" if heavy else "strike")

func begin_charge(id:int)->void:
	var combat:=game.encounter
	if attack_pointer!=-1 or not combat.mode or combat.recovery>0 or combat.evade>0 or combat.target>=0:return
	if game.guide.explaining or game.guide.protected_intro() or game.hand in Journey.Data.TOOLS:return
	attack_pointer=id
	combat.draw_time=.001
	if combat.held:lower_guard()

var guard_pointer:=-1
func lower_guard()->void:
	guard_pointer=-1
	if game and game.encounter.held:
		game.encounter.release()
		if scene:scene.traveler.stop()

var field_pointers:={}
func _input(event: InputEvent) -> void:
	if screen=="play" and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F1,KEY_F2,KEY_F3]:
		command("field/"+str(event.keycode-KEY_F1))
		get_viewport().set_input_as_handled()
		return
	if attack_pointer==-3 and event.is_action_released("strike"):
		stop_charge(true)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag and (event.index==attack_pointer or event.index==guard_pointer or field_pointers.has(event.index)):
		get_viewport().set_input_as_handled()
		return
	if guard_pointer==-3 and event.is_action_released("block"):
		lower_guard()
		return
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT):
		var id:int=event.index if event is InputEventScreenTouch else -2
		if field_pointers.has(id) and not event.pressed:
			field_pointers.erase(id)
			get_viewport().set_input_as_handled()
			return
		if screen=="play" and event.pressed and not game.guide.explaining and is_instance_valid(ui.belt) and event.device!=InputEvent.DEVICE_ID_EMULATION:
			var slot_id:=ui.belt.at(event.position)
			var badge:=ui.badges.at(event.position)
			if slot_id>=0 or badge>=0:
				field_pointers[id]=true
				if badge>=0:
					ui.read_effect=ui.badges.cells[badge][0]
					command("belt/"+str(ui.art_index))
				else:command("field/"+str(ui.belt.cells[slot_id][4]))
				get_viewport().set_input_as_handled()
				return
		if not event.pressed and attack_pointer==id:
			stop_charge(not event.canceled)
			get_viewport().set_input_as_handled()
			return
		if screen=="play" and event.pressed and is_instance_valid(ui.attack) and ui.attack.is_visible_in_tree() and ui.attack.get_global_rect().has_point(event.position):
			if event.device!=InputEvent.DEVICE_ID_EMULATION:begin_charge(id)
			get_viewport().set_input_as_handled()
			return
		if not event.pressed and guard_pointer==id:
			lower_guard()
			get_viewport().set_input_as_handled()
			return
		if screen=="play" and event.pressed and is_instance_valid(ui.guard) and ui.guard.is_visible_in_tree() and ui.guard.get_global_rect().has_point(event.position):
			if guard_pointer==-1 and not ui.guard.disabled:
				guard_pointer=id
				command("block")
			get_viewport().set_input_as_handled()
			return
	if screen=="arrange" and ui.drag_layout(settings,event):
		get_viewport().set_input_as_handled()
		return
	if (screen=="cargo" or screen=="loot" and ui.loot_id.begins_with("chest/")) and ui.cargo_pointer(event):
		get_viewport().set_input_as_handled()
		return
	if screen not in ["play","visit"] or game.guide.explaining:
		return
	if orbit.fingers:
		var p:=orbit.take(event,scene.profile,settings.sensitivity)
		if p.is_finite():
			if p.z!=scene.zoom:learn("zoom")
			if p.x!=scene.profile.x:learn("camera")
			settings.views.fill(p)
			get_viewport().set_input_as_handled()
			return
	if screen=="play" and not ((event is InputEventScreenTouch or event is InputEventScreenDrag) and event.index==controls.finger) and ui.quick_input(event):
		get_viewport().set_input_as_handled()
		return
	if controls.touch(event, ui.stick.get_global_rect().get_center()):
		ui.stick.offset = controls.stick
		ui.stick.queue_redraw()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("approach") and controls.pointer:
		controls.reset()

func _unhandled_input(event: InputEvent) -> void:
	if screen in ["play","visit"] and event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION:return
	if game and game.guide.explaining:
		return
	if screen in ["play","visit"] and orbit.begin(event):
		get_viewport().set_input_as_handled()
		return
	if screen=="play" and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_V:
			command("view")
			return
		var index: int = event.physical_keycode-KEY_1
		if index>=0 and index<ui.slots.size():
			command("hand/"+ui.slots[index] if ui.slots[index] else "pack")
			return
		if event.physical_keycode in [KEY_TAB,KEY_G]:
			command("pack" if event.physical_keycode==KEY_TAB else "seed")
			return
	if screen=="play" and game.encounter.mode:
		if event.is_action_pressed("block"):
			guard_pointer=-3
			command("block")
			return
		if event.is_action_pressed("strike"):
			begin_charge(-3)
			return
		if event.is_action_pressed("evade"):
			command("evade")
			return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		back()
	elif screen=="visit":
		if event.is_action_pressed("nearby"):
			command("oven")
		elif event.is_action_pressed("approach") and controls.finger<0:
			controls.pointer = true
	elif screen=="aiming":
		if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT):
			var start := scene.camera.project_ray_origin(event.position)
			var ray := scene.camera.project_ray_normal(event.position)
			var p := start+ray*((0.075-start.y)/ray.y)
			aim_cast(Vector2(p.x,p.z))
		elif event.is_action_pressed("reel"):
			command("send_line")
	elif screen=="fish":
		if event.is_action_pressed("reel"):
			command("set_hook")
		return
	elif screen == "place":
		if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
			cursor = scene.aim(event.position)
			refresh_ghost()
		elif event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			cursor = scene.aim(event.position)
			refresh_ghost()
		elif event.is_action_pressed("rotate_piece"):
			placement("rotate")
		elif event.is_action_pressed("toggle_grid"):
			placement("snap")
		elif event.is_action_pressed("place_piece"):
			command("confirm")
	elif screen == "play" and event.is_action_pressed("rest_menu"):
		command("break/open")
	elif screen == "play" and event.is_action_pressed("nearby"):
		command("nearby")
	elif screen == "play" and event.is_action_pressed("build"):
		command("build")
	elif event.is_action_pressed("pack"):
		command("pack")
	elif screen == "play":
		if event.is_action_pressed("collect"):
			command("collect")
		elif event.is_action_pressed("camp"):
			command("camp")
		elif event.is_action_pressed("approach") and controls.finger < 0:
			controls.pointer = true
		elif event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				command("zoom_in")
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				command("zoom_out")

var visit_notice := 0.0
var visit_error := false
var visit_idle := -1.0

func enter_visit() -> void:
	history.event("load_district")
	inn = Inn.new()
	scene.add_child(inn)
	inn.setup(settings.budget(),scene.active_style()=="C",0.5 if scene.safe_day else game.clock,game.visit)
	scene.traveler.stop()
	controls.reset()
	screen = "visit"
	visit_error = false
	visit_notice = 0
	visit_idle = -1
	auto_time = 0
	Engine.max_fps = settings.cap
	ui.in_world = true
	ui.visit_hud(settings)
	visit_step(0)
	ui.coach(game,screen)

func save_visit() -> void:
	visit_error = write_game("visit")!=OK
	visit_idle = -1
	auto_time = 0

func finish_visit_work(note: String) -> void:
	if not note:
		save_visit()
		note = "Ошибка сохранения" if visit_error else "Готово"+game.finish_label
	screen = "kitchen"
	ui.kitchen(game,note)

func visit_step(delta: float) -> void:
	var view := get_viewport()
	var axis := controls.movement(view.get_mouse_position()-view.get_visible_rect().size/2)
	var old: Vector3 = inn.walk.position
	inn.step(axis.rotated(-PI/4-scene.yaw),delta)
	scene.traveler.move(inn.spot,inn.facing,delta,old!=inn.walk.position)
	scene.traveler.hold(game.hand,game.workshop.grade(game.hand))
	scene.follow(inn.spot,delta,int(inn.loaded>=0))
	scene.traveler.detail(scene.camera,scene.preset)
	var w := inn.walk
	var station := game.visit.nearest_station()
	ui.gate_exit.visible=game.visit.outside_gate()
	if game.visit.at_stall():station={"kind":"trade","at":game.visit.stall()}
	ui.paint_prompt(ui.oven,station.get("kind",""),"Торговать" if game.visit.at_stall() else ui.ACTIONS.get(station.get("kind",""),""))
	if station:
		ui.anchor_prompt(ui.oven,scene.camera,Inn.ORIGIN+Vector3(station.at.x,inn.spot.y+1.5,station.at.y))
	ui.door_marker.visible = not w.room.is_empty() and w.level==0
	ui.stair_marker.visible = not w.room.is_empty() and w.current.plan.has("stairs")
	if w.room:
		if w.current.plan.has("stairs"):
			learn("inside")
			if w.level==1 and not w.climbing:
				learn("upstairs")
		if w.level==0:
			ui.project_marker(ui.door_marker,scene.camera,inn.to_global(w.doorway(0)))
		if w.current.plan.has("stairs"):
			ui.stair_marker.text = "↑ 2 этаж" if w.level==0 else "↓ 1 этаж"
			ui.project_marker(ui.stair_marker,scene.camera,inn.to_global(w.stair_target()))
	auto_time += delta
	if old!=w.position:
		visit_idle = 0
	elif visit_idle>=0:
		visit_idle += delta
	if visit_idle>=0 and (visit_idle>=0.6 or auto_time>=10):
		save_visit()
	visit_notice = maxf(0,visit_notice-delta)
	if visit_error or not visit_notice:
		ui.inn_hint.text = "Не удалось сохранить визит" if visit_error else inn.hint()

func _exit_tree() -> void:
	guard.foreground(false,settings)
	history.close()

func _process(_dt: float) -> void:
	history.tick(self)
	# Only the world camera. Hero and creator keep independent 3D viewports.
	if scene and is_instance_valid(scene):
		var hidden:=screen=="creator" or (screen=="working" and not work_recipe.is_empty())
		scene.camera.cull_mask=0 if hidden else 1048575
	if screen=="play" and scene and is_instance_valid(ui.use):
		ui.project_actions(scene.camera)
	if scene and guard.frames<120:
		guard.frame(get_viewport(),scene)

func _physics_process(delta: float) -> void:
	if game and guide_dirty:
		guide_dirty = false
		if write_game()!=OK:
			push_warning("Could not persist tutorial step")
	if screen=="visit":
		guard.tick(delta,settings,scene)
		visit_step(delta)
		return
	if pending_strike and advance_strike(delta):
		return
	if game and screen=="play" and game.vitals.health<=0 and not game.guide.protected_intro():
		death()
		return
	if game and game.guide.explaining:
		prompt()
		return
	if screen=="play":
		guard.tick(delta,settings,scene)
		sample_in -= delta
		if sample_in<=0 and ui.probe!="minimal":
			measured = guard.snapshot(settings,"play",scene)
			sample_in = 4
	if screen=="working":
		if work_recipe:
			var elapsed := minf(delta,0.15)
			var foe := game.encounter
			# Commit no attack while the work surface obscures the field.
			var outdoors := not game.visit and not game.guide.protected_intro()
			var health := game.vitals.health
			game.advance_time(elapsed,false)
			if outdoors and foe.warning<0 and foe.target<0:
				foe.advance(elapsed,game.ecology,game.site,game.position,game.vitals,game.inventory)
			if (outdoors and (foe.warning>=0 or foe.target>=0)) or game.vitals.health<health:
				back()
				toast("Опасность! Работа прервана. Выберите тот же рецепт, чтобы продолжить.")
				return
			var elapsed_before:=floori(game.workpiece.form.state.elapsed*5)
			game.workpiece.tick(delta)
			if game.workpiece.hot_step() or elapsed_before!=floori(game.workpiece.form.state.elapsed*5):
				production.refresh()
			return
		work_left = maxf(0,work_left-delta)
		ui.work_bar.value = 100*(1-work_left/work_duration)
		if not work_left:
			var before:=vital_values()
			var reason := game.cut(ui.loot_id,cut_part,precise_cut)
			if not reason:
				record_recovery(before)
				learn("cut")
				reason = persist("Отделено · заберите добычу")
			screen = "loot"
			ui.loot_view(game,reason)
			ui.coach(game,screen)
		return
	if screen == "rest":
		rest_left -= delta
		game.update_temperature(settings.weather)
		game.advance_time(delta*(12 if sleeping else 2),false)
		if game.vitals.health>0 and not game.guide.protected_intro():
			for a in game.ecology.animals:
				if not a.absent and game.position.distance_to(a.pos)<a.reach()+1.5 and game.ecology.hostile(a,game.position,game.encounter.mode) and game.site.reachable(game.position,a.pos):
					scene.traveler.stop()
					resume()
					toast("Рядом опасность · отдых прерван")
					return
		if game.vitals.health<=0:
			death()
			return
		scene.update_view(delta,false)
		if rest_left <= 0:
			learn("rest")
			var before:=vital_values()
			game.finish_rest(sleeping)
			record_recovery(before)
			scene.traveler.stop()
			resume()
			toast(persist("Отдых завершён"))
		return
	if screen == "place":
		if pending_strike:
			return
		var axis := Input.get_vector("west","east","north","south")
		if not axis.is_zero_approx():
			cursor = game.position + (cursor - game.position + axis.rotated(-PI/4-scene.yaw) * delta * 4).limit_length(game.build_range())
			refresh_ghost()
		return
	if screen=="fish":
		if game.line.phase=="landed":
			return
		var phase := game.line.phase
		var since := game.line.elapsed
		var result := game.reel(delta,ui.reeling or Input.is_action_pressed("reel"),ui.gauge.steering())
		if result<0:
			finish_fishing(game.line.why)
			return
		if since<0.56 and game.line.elapsed>=0.56:
			sound.cue("splash",.68)
		if phase=="wait" and game.line.phase=="bite":
			sound.cue("bite")
		if result==1:
			ui.fishing(game.line)
			if write_game()!=OK:
				ui.details.text = "Ошибка сохранения · выберите действие"
		ui.gauge.show_tip(scene.track_float())
		ui.rod_meter.queue_redraw()
		ui.details.text = ui.gauge.update_state()
		return
	if screen != "play":
		return
	var view := get_viewport()
	var axis := controls.movement(view.get_mouse_position() - view.get_visible_rect().size / 2)
	var previous := game.position
	var combat := game.encounter
	if attack_pointer!=-1:
		combat.draw_time=minf(combat.HOLD,combat.draw_time+delta)
		ui.attack.queue_redraw()
	if Input.is_key_pressed(KEY_CTRL):axis=axis.limit_length(.42)
	if combat.evade>0:
		for i in 2:
			game.walk(combat.dash,delta)
	elif combat.target<0 and not pending_strike:
		game.walk(axis.rotated(-scene.yaw),delta)
	if game.guide.active and game.guide.step=="move":
		game.guide.distance = minf(1,game.guide.distance+game.position.distance_to(previous))
		if game.guide.distance>=1:
			learn("move")
	next_climate -= delta
	if next_climate<=0:
		game.update_temperature(settings.weather)
		next_climate = 1.0
	game.advance_time(delta,previous!=game.position)
	if game.artisans.notices:
		var master:String=game.artisans.notices.pop_front()
		toast("Заказ готов · "+game.contracts.PEOPLE[master][0]+" · "+game.artisans.HOUSES[master][0])
	if game.guide.protected_intro():
		combat.grace = 1
		combat.warning = -1
	var opening := combat.opening
	if combat.held:
		combat.facing_guard=game.direction
		scene.traveler.keep_moving=true
		scene.traveler.root.rotation.y=atan2(game.direction.x,game.direction.y)
		if scene.traveler.remaining<.14:scene.traveler.defend(combat.weapon,.84)
	var result := combat.advance(delta,game.ecology,game.site,game.position,game.vitals,game.inventory)
	var hp_loss:=0.
	for entry:Array in combat.feedback:
		ui.field_numbers.event(entry[0],entry[1],entry[2])
		if entry[0]=="damage":hp_loss+=entry[1]
	if result.begins_with("Блок") or result.begins_with("Защита пробита") or (combat.opening>opening and combat.evade<=0):
		sound.cue("block")
	if combat.broken:
		if not game.inventory[combat.broken]:
			game.hand = "fists"
			game.assign_slot(game.hotbar.find(combat.broken),"")
		result += " · Сломано · "+Journey.ITEMS[combat.broken]
	if game.vitals.health<=0:
		death(hp_loss)
		return
	if result:
		if combat.landed:
			sound.cue("hurt",.9,.77)
			game.discover(combat.last_species,"combat",combat.last_spot)
			if combat.killed:
				game.skills.rpg.earn("hunt",6)
				if game.contracts.hunt(game,combat.last_species):
					combat.victory_note+=" · Отчёт для Сай"
			learn("strike")
		if combat.feedback.is_empty():
			toast(result)
		else:
			if combat.victory_note:toast(combat.victory_note,true)
			if combat.broken:toast("Сломано · "+Journey.ITEMS[combat.broken],true)
		if write_game()!=OK:
			toast("Ошибка сохранения")
	scene.update_view(delta, previous != game.position)
	refresh_time -= delta
	if refresh_time <= 0:
		observe_wildlife()
		refresh_hud()
		refresh_time = 0.15
	if screen=="play" and not game.guide.explaining:
		show_notice(delta)
	auto_time += delta
	if auto_time >= 30:
		auto_time = 0
		if write_game("auto") != OK:
			toast("Ошибка автосохранения")

func book(tab: String, pick: String = "", note: String = "") -> void:
	controls.reset()
	screen = "pack"
	Engine.max_fps = 24
	if game.guide.active and tab=="build" and game.guide.section()=="intro":
		ui.build_group = 0
	if game.guide.active and tab=="craft" and game.guide.step in ["axe","pick"] and not pick:
		pick = game.guide.step+"0"
	if game.guide.active and tab=="pack" and game.guide.step in ["wear","pick","axe","repair"]:
		ui.category = 0
	ui.open_book(game, tab, pick, note)
	ui.guide_book(game)

func book_action(action: String) -> void:
	var op := action.get_slice("/", 0)
	var key := action.get_slice("/", 1)
	var note := ""
	var grade := 0
	var clip := &"interact"
	var site := game.site
	match op:
		"station":
			open_station(key)
			return
		"draft":
			if ui.page!="craft":return
			ui.draft_query=ui.search_field.text.strip_edges()
			if key=="filter":ui.draft_scope=(ui.draft_scope+1)%4
			for r:String in game.workshop.recipes:
				if game.workshop.recipes[r][1]==ui.station:
					book("craft",r)
					return
			return
		"workshop_supply","workshop_repair":
			if ui.page!="craft" or ui.selected not in game.workshop.recipes:return
			if op=="workshop_supply":
				note=Journey.Yard.supplies(game,ui.selected,true)
			else:
				note=Journey.Yard.repair(game,ui.station,key)
			if not note:
				learn("repair" if op=="workshop_repair" else "supply")
				note=persist("Мастер закончил ремонт" if op=="workshop_repair" else "Со склада в сумку · комплект готов")
			book("craft",ui.selected,note)
			return
		"station_build":
			if key in Journey.Data.STATIONS and key in site.PIECES:
				book("build",key)
			return
		"hearth":
			hearth("open")
			return
		"gear_item":
			if key in game.equipment():
				ui.gear_group = Journey.Data.gear_group(key)
				book("gear",key)
			return
		"gear":
			if key in Journey.Data.GEAR:
				ui.gear_group = key
				book("gear")
			return
		"recipe":
			if game.workshop.recipes.has(key):
				book("craft",key)
			return
		"pin":
			if ui.selected in game.equipment():
				screen = "slots"
				ui.choose_slot(game,ui.selected)
			return
		"group":
			ui.build_group = (ui.build_group+1)%ui.GROUPS.size()
			book("build")
			return
		"filter","sort","all":
			if op=="sort":
				ui.sorting = (ui.sorting+1)%3
			else:
				ui.category = (ui.category+1)%ui.FILTERS.size() if op=="filter" else 0
			book("pack")
			return
		"repair":
			note = game.workshop.repair(key,game.inventory)
			if not note:
				learn("repair")
				note = persist("Инструмент восстановлен")
		"equip":
			if game.equip(key):
				journal_clip = &""
				scene.traveler.stop()
				scene.traveler.hold(key,game.workshop.grade(key))
				learn("hand_"+key)
				if key!="fists" and key in Journey.Data.Arsenal.WEAPONS:
					learn("equip")
					if key=="dagger":
						learn("knife")
				note = persist("В руках   ·   "+game.hand_name())
			else:
				note = "Дождитесь завершения движения"
		"uses":
			for id: String in game.workshop.recipes:
				if key in game.workshop.recipes[id][0]:
					book("craft",id)
					return
		"tab":
			book(key)
			return
		"pick":
			if ui.page in ["pack","gear"] and key in game.workshop.tools:
				if key in ["pick","axe"] and game.guide.step==key:
					learn(key)
				if key=="pick":
					learn("wear")
			if ui.page=="skills":
				learn("skills")
			book(ui.page, key)
			return
		"preview":
			journal_clip = &""
			screen = "place"
			build_kind = ui.selected
			turn = 0
			free_mode = false
			cursor = game.position + game.direction * 1.5
			ui.place_mode(build_kind)
			learn("site")
			if build_kind=="fire":
				learn("switch")
			if game.guide.active:
				ui.highlight_action("confirm")
			refresh_ghost()
			return
		"eat":
			var before:=vital_values()
			if game.eat(ui.selected):
				record_recovery(before)
				journal_clip = &"interact"
				journal_grade = 0
				note = persist("Бонус к добыче   × %d" % game.meals)
		"cast":
			note = game.cast_error(key=="bait",Vector2.INF,key)
			if not note:
				screen = "aiming"
				ui.cast_bait = key=="bait"
				ui.cast_rig = key
				ui.fishing(game.line,true)
				aim_cast(game.line.spot)
				return
		"farm":
			clip = {"sow":&"plant","till":&"hoe","water":&"water","dig":&"dig"}.get(key,&"interact")
			if key in ["till","dig"]:
				grade = game.workshop.grade("hoe" if key=="till" else "spade")
			note = game.farm(key, ui.selected)
		"craft":
			start_work(ui.selected)
			return
		"salvage":
			clip = &"build"
			note = site.dismantle(site.closest(game.position, [ui.selected]), game.inventory,game.cargo.problem.bind(game.workshop.tools))
		"toggle":
			var i := site.closest(game.position, ["door"])
			if i >= 0 and not site.toggle(i, game.position):
				note = "Отойдите от двери"
		"chest":
			open_loot("chest/"+str(site.closest(game.position,["chest"])))
			return
		"dress":
			note = game.cargo.dress(key,game.inventory,game.workshop.tools)
			if not note and key=="shirt" and game.cargo.worn.has("outfit"):learn("port_dress")
			if not note:
				game.apply_stats()
				scene.replace_hero(game.look)
		_: return
	if note == "":
		if op=="farm":
			learn(key)
		journal_clip = clip
		journal_grade = grade
		note = persist("Готово")
	book(ui.page, ui.selected, note)

func persist(success: String) -> String:
	scene.update_view(0, false)
	return success if write_game() == OK else "Ошибка сохранения"

func refresh_ghost() -> void:
	var point := game.site.snap(build_kind, cursor, turn, free_mode)
	var reason := game.site.problem(game.island, game.position, build_kind, point, turn, false, game.build_range())
	if game.garden.conflict(build_kind,point,turn):
		reason = "Здесь грядка"
	var data: Array = [Journey.Settlement.PIECES[build_kind][0],game.build_cost(build_kind)]
	for item: String in data[1]:
		if game.inventory.get(item,0) < data[1][item]:
			reason = "Не хватает материалов"
	var effort:=game.effort_at(build_kind,point)
	if not reason:reason=game.breath(effort)
	scene.preview(build_kind, point, turn, reason == "")
	ui.details.text = "%s   ·   %d°   ·   %s\n%s" % [data[0],turn * 90,ui.costs(game.inventory,data[1]),("%.1f энергии · Ведите по земле"%effort).replace(".",",") if not reason else reason]
	ui.primary.disabled = reason != ""
	ui.mode.text = "Свободно" if free_mode else "Сетка"

func placement(action: String, contact: bool=false) -> void:
	match action:
		"rotate":
			turn = (turn + 1) % 4
			learn("turn")
		"snap":
			if build_kind in Journey.Settlement.LOOSE:
				free_mode = not free_mode
		"cancel","choose":
			learn("another")
			scene.preview("", Vector2.ZERO, 0, false)
			if action=="cancel":
				resume()
			else:
				book("build", "fire" if game.guide.active and game.guide.step=="switch" else build_kind)
			return
		"confirm":
			var point := game.site.snap(build_kind, cursor, turn, free_mode)
			if game.garden.conflict(build_kind,point,turn):
				return
			if not contact:
				if pending_strike:
					return
				refresh_ghost()
				if ui.primary.disabled:
					return
				pending_strike = {"screen":screen,"origin":game.position,"target":build_kind,"turn":turn,
					"point":point,"hand":game.hand,"left":HAMMER*0.5}
				var aim := point-game.position
				var elevation := game.island.deck(point)-game.island.deck(game.position)
				scene.traveler.act(&"build",0,aim,HAMMER,Vector2(maxf(.05,aim.length()-.6),elevation+.54))
				return
			var reason := game.construct(build_kind, point, turn)
			if reason == "":
				var wood := build_kind not in ["fire","base","forge","furnace"]
				var dir := game.position.direction_to(point)
				var spot := point-dir*minf(.6,game.position.distance_to(point))
				scene.impacts.burst(scene,Vector3(spot.x,game.island.deck(point)+.54,spot.y),Vector3(dir.x,0,dir.y),wood,4)
				sound.cue("wood" if wood else "stone",.76,1.13)
				learn("placed_"+build_kind)
				if build_kind in ["post","wall","window","door"]:learn("bearing")
				learn("built")
				cursor = point+Vector2.RIGHT.rotated(PI*turn/2)*2.0
				var result := persist("Построено")
				refresh_ghost()
				ui.details.text = result+" · "+ui.details.text
				return
	refresh_ghost()

func aim_cast(at: Vector2) -> void:
	var reason := game.cast_error(ui.cast_bait,at,ui.cast_rig)
	ui.gauge.valid = reason==""
	ui.gauge.chosen = at
	ui.cast_button.disabled = reason!=""
	ui.gauge.show_tip(scene.camera.unproject_position(Vector3(at.x,0.075,at.y)))
	var depth := "глубина" if game.line.deep else "мелководье"
	ui.details.text = reason if reason else "%s, %s · %.1f м   /   Коснитесь воды, чтобы сменить цель"%[game.line.place_name(),depth,game.position.distance_to(at)]

func send_line() -> void:
	var note := game.cast(ui.cast_bait,ui.gauge.chosen,settings.weather,ui.cast_rig)
	if note:
		ui.details.text = note
		return
	learn("cast")
	screen = "fish"
	journal_clip = &""
	Engine.max_fps = settings.cap
	ui.fishing(game.line)
	scene.show_line(game.workshop.grade("rod"))
	ui.gauge.show_tip(scene.track_float())
	if write_game()!=OK:
		finish_fishing("Ошибка сохранения")

func finish_fishing(note: String) -> void:
	game.cancel_fishing()
	scene.hide_line()
	resume()
	toast(persist(note))

func handle_orders(action:String) -> void:
	if action.begins_with("artisan/"):
		var master:=ui.client
		if master not in game.artisans.HOUSES or game.contracts.neighbor(game)!=master:return
		var op:=action.get_slice("/",1)
		var arg:=action.get_slice("/",2)
		var note:=""
		match op:
			"repair","mend":
				if master not in game.artisans.REPAIRS:return
				if op=="mend":
					note=game.artisans.mend(game,master,arg)
					if not note:
						learn("repair")
						note=persist("Инструмент восстановлен")
						sound.cue("ok")
				ui.master_repair(game,note)
				return
			"open":
				ui.own_parts=false
				ui.product_key=game.artisans.HOUSES[master][3][0]
				learn("terms")
			"close":
				ui.commissions(game,master)
				return
			"select":ui.product_key=arg
			"parts":ui.own_parts=not ui.own_parts
			"pay","take":
				var claim:=op=="take"
				note=game.artisans.collect(game,master,arg.to_int()) if claim else game.artisans.place(game,master,arg)
				if not note:
					sound.cue("pickup")
					learn("collect_goods" if claim else "reserve_goods")
					note=persist("Получено в сумку" if claim else "Оплачено · можно уйти по делам")
			_:return
		ui.master_table(game,note)
		return
	if action.begins_with("inspection/"):
		var key:=action.get_slice("/",1)
		if key!=ui.highlighted_order:return
		var result:=game.contracts.inspect_field(game,key,action.get_slice("/",2).to_int(),action.get_slice("/",3).to_int())
		if not result:
			resume()
		elif not result.ok:
			ui.field_inspection(game.contracts.field_case(game,key),result.note)
		else:
			resume()
			scene.traveler.act(&"interact")
			sound.cue("pickup")
			toast(persist(result.note),true)
		return
	if action=="back":
		back()
		return
	if action=="counter" and ui.client in game.market.STORES and game.at_market():
		screen="shop"
		ui.trade_amount=1
		ui.trade_scroll=0
		learn("stall")
		ui.bazaar(game)
		return
	if not action.begins_with("contract/"):return
	var op:=action.get_slice("/",1)
	var id:=action.get_slice("/",2)
	var board:=game.contracts
	if id not in board.visible_orders(ui.client,game):return
	if op=="view":
		ui.commissions(game,ui.client,"",id)
		return
	if ui.highlighted_order!=id:return
	if op in ["track","map"] and board.state(id)==board.ACCEPTED:
		game.artisans.route=""
		board.track(id,op=="map" or board.tracking!=id)
		var ok:=write_game("order")==OK
		if op=="map":
			chart_order=id
			screen="chart"
			ui.chart(game)
			ui.atlas_view.focus_target()
			if not ok:ui.map_hint.text="Цель ещё не записана на диск"
			learn("atlas")
		else:
			ui.commissions(game,ui.client,"" if ok else "Цель ещё не записана на диск",id)
		return
	var why:=board.act(game,op,id,ui.client)
	if not why:
		if op in ["accept","far"]:
			learn("accept_order")
			if id in board.FILES:learn("choose_file")
			why="Договор принят"
		elif op=="cancel":why="Отказ записан. Зачтённые поставки останутся в журнале."
		elif board.state(id)==board.DONE:
			learn("finish_order")
			if id in board.FILES:learn("close_file")
			why="Получено %d мон.   ·   Прилив +2"%board.offer(id)[5]
			sound.cue("pickup")
		else:why="Часть заказа передана"
		if write_game("order")!=OK:
			why="Не записано на диск. Сохраните мир ещё раз."
			toast("Ошибка сохранения · "+why)
		elif board.state(id)==board.DONE:
			toast("✓ %s · +%d мон."%[board.offer(id)[2],board.offer(id)[5]],true)
	ui.commissions(game,ui.client,why,id)
