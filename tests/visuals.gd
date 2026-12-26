extends SceneTree

const Main := preload("res://main.gd")
const Slot := Main.SaveSlot
var checks := 0
var failures := 0

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(detail)

func _initialize() -> void:
	run.call_deferred()

func animated(scene: Main.Expedition) -> bool:
	var rig := scene.traveler.rig
	return rig!=null and rig.model.get_parent()==scene.hero and rig.player.is_playing() \
		and rig.model.is_visible_in_tree() and rig.Studio.skeleton(rig.model).find_bone("grip_r")>=0 \
		and scene.hero.find_children("*","Skeleton3D",true,false).size()==1

func run() -> void:
	var game := Slot.new("res://tests/fixtures/island-v2.json").read_game()
	var snapshot := Slot.serialize(game)
	var app := Main.new()
	app.slot = Slot.new("user://visual-tests.json")
	root.add_child(app)
	app.settings.detailed = false
	app.start(game)
	check(not app.scene.climate and animated(app.scene) and app.scene.provider is CLProvider,"simple presentation")
	var ids := app.scene.models.keys()
	var weather := [VLWeather.Kind.CLEAR,VLWeather.Kind.RAIN,VLWeather.Kind.SNOW,VLWeather.Kind.FOG]
	app.settings.detailed = true
	for level in 4:
		app.settings.weather = level+1
		app.settings.quality = level
		app.graphics_dirty = true
		app.screen = "settings"
		app.back()
		var scene := app.scene
		check(scene.provider is CLFieldProvider and scene.provider is VLFieldProvider and VLQuality.level == level,"quality %d" % level)
		check(scene.find_children("*","WorldEnvironment",true,false).size()==1 and scene.find_children("*","DirectionalLight3D",true,false).size()==1,"one sun and sky")
		check(scene.climate.weather.kind == weather[level] and not scene.climate.atmosphere.advance_time and is_equal_approx(scene.climate.atmosphere.time_of_day,game.clock),"weather follows clock")
		check(scene.sun.shadow_enabled == (level > 0),"preset shadows")
		check(scene.models.keys()==ids and scene.structures.get_child_count()==3 and scene.crops.get_child_count()==1,"same actors")
		check(scene.chunks[Vector2i.ZERO].get_child(1) is VLScatter and animated(scene),"batched foliage and animated traveler")
		check(scene.wildlife.actors.size()>0 and scene.wildlife.actors.size()<=scene.wildlife.CAPS[level],"skeletal budget")
		check(Slot.serialize(game)==snapshot,"unchanged game")
		await process_frame
	var view := app.scene
	for kind: String in Main.Journey.Settlement.PIECES:
		view.preview(kind,Vector2.ZERO,1,true)
		var meshes := view.ghost.find_children("*","MeshInstance3D",true,false)
		if view.ghost is MeshInstance3D:
			meshes.append(view.ghost)
		check(meshes.size()>0 and meshes[0].material_override == view.preview_mat and view.ghost.find_children("*","OmniLight3D",true,false).is_empty(),"preview "+kind)
	view.preview("",Vector2.ZERO,0,false)
	for key: String in view.models:
		var obj := game.island.objects[key]
		if obj.kind != "tree" or not game.size_of(key) or obj.at.length() > 8:
			continue
		var initial: Vector3 = Vector3.ONE * (0.85+0.3*obj.style)
		game.position = obj.at - Vector2.ONE
		view.update_view(0,false)
		check(view.models[key].scale.is_equal_approx(initial),"foreground tree stays full size")
		var surface := false
		for part: MeshInstance3D in view.models[key].find_children("*","MeshInstance3D",true,false):
			for index in part.mesh.get_surface_count():
				var variant := part.get_active_material(index)
				if variant is ShaderMaterial and variant.shader.code.begins_with("#define FIELD_BLEND") and variant.get_shader_parameter("vd_hole").z>0:
					surface = true
					check(variant!=part.mesh.surface_get_material(index),"provider material isolated")
		check(surface,"foreground tree uses depth blend and isolated surface")
		game.position = obj.at + Vector2.ONE
		view.update_view(0,false)
		check(view.models[key].scale.is_equal_approx(initial),"restore full scale")
		break
	game.position = Vector2.ZERO
	VLQuality.set_level(VLQuality.Level.LOW)
	for i in 6:
		var fire := view.visual("fire",0)
		fire.position.x = i
		view.add_child(fire)
		view.register_lights(fire)
	view.update_view(0,false)
	var active := 0
	for lamp in view.local_lights:
		if lamp.visible:
			active += 1
	check(active == 2,"low light budget")
	print("%d visual integration checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
