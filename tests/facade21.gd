extends SceneTree
## A/B is a test-only restoration of the old discard branch, same spot and light.
const Main:=preload("res://main.gd")
const Land:=Main.Journey.Island.Land
var app:=Main.new()
var g:=Main.Journey.new("Прилив",4,true)
var path:=""

func _initialize()->void:
	run.call_deferred()

func show_case(id:String, zoom:float, before:bool, shaded:bool=false)->void:
	var t:Transform3D=g.town.transforms[id]
	var at:Vector3=t*Vector3(0,0,-g.town.walk.plans[id].depth/2.-.64)
	g.position=Land.CITY+Vector2(at.x,at.z)
	g.town.align(g.position)
	assert(not g.town.walk.room and not g.town.blocks(g.position))
	app.scene.views[0]=Vector3((135 if shaded else -45)+rad_to_deg(t.basis.get_euler().y),39,zoom)
	app.scene.update_view(0,false)
	var port:=app.scene.port
	assert(port.active.is_empty() and port.kits[id].outside.visible)
	var material:=port.exterior
	if before:
		material.shader=preload("res://tests/aperture21.gdshader")
		for key:String in ["grain","dusk","abyss"]:
			material.set_shader_parameter(key,port.api.shared_material.get_shader_parameter(key))
		material.set_shader_parameter("hole",1.)
		material.set_shader_parameter("observer",port.spot+Vector3.UP*.92)
		material.set_shader_parameter("radius",1.58)
	else:
		material.shader=preload("res://modules/world/facade.gdshader")
		for key:String in ["grain","dusk","abyss"]:
			material.set_shader_parameter(key,port.api.shared_material.get_shader_parameter(key))
	app.refresh_hud()
	for i in 3:await RenderingServer.frame_post_draw
	var file:="%s_%d_%s.jpg"%[id,zoom,"before" if before else "after"]
	if shaded:
		file="shade_%s_%s_%d_%s"%[app.scene.active_style(),app.scene.preset,int(g.clock<.25),file]
	assert(root.get_texture().get_image().save_jpg(path.path_join(file),.96)==OK)
	print("Facade ",file," · lights ",app.scene.local_lights.size()," shadow ",app.scene.sun.shadow_enabled)

func run()->void:
	path=OS.get_cmdline_user_args()[0]
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(2)
	app.settings.weather=1
	app.settings.style_mode=0
	g.clock=.40
	app.start(g)
	if "matrix" in OS.get_cmdline_user_args():
		await show_case("guild",9,true,true)
		await show_case("guild",9,false,true)
		for quality in 4:
			app.settings.activate(quality)
			app.show_world(g)
			for style in 2:
				app.scene.style_mode=style
				for phase in [.4,.05]:
					g.clock=phase
					await show_case("guild",12,false,true)
					assert(app.scene.port.active.is_empty() and not app.scene.port.kits.guild.inside.get_child_count())
	else:
		for id in ["guild","townhouse"]:
			for zoom in [9.,15.]:
				await show_case(id,zoom,true)
				await show_case(id,zoom,false)
	app.queue_free()
	await process_frame
	quit()
