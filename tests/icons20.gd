extends SceneTree
const Main := preload("res://main.gd")
const Emblem := preload("res://modules/ui/emblem.gd")
const Rig := preload("res://modules/art/studio_rig.gd")
const Tiers := Rig.Tiers

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var keys := Main.Journey.ITEMS.keys()
	for extra in ["shirt","spinner"]:
		if not extra in keys:
			keys.append(extra)
	for key: String in Main.Journey.Data.TOOLS:
		for i in 3:
			keys.append(key+":"+str(i))
	var holder := Node3D.new()
	root.add_child(holder)
	var rig := Rig.new()
	rig.configure(VDRaces.default_appearance(&"lepus"),{"sex":"m"},{},"world")
	assert(rig.build(holder,2,"axe","idle"))
	for id: String in ["axe","pick"]:
		assert(rig.select(id,"idle"))
		for level in 3:
			rig.tier(level)
			var mesh := Tiers.model(id,level)
			var part := rig.mount.get_child(0).find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
			assert(part.mesh==mesh)
			var target: Vector3 = Rig.Studio.Motion.Work.FACE["chop" if id=="axe" else "mine"]
			var found := false
			for vertex: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if vertex.distance_to(target-part.position)<.0001:
					found = true
			assert(found)
	assert(Tiers.cache.size()==6)
	holder.free()
	print("TOOLS GEOMETRY OK")
	await process_frame
	var cards := []
	for i in keys.size():
		var icon := Emblem.new(keys[i])
		icon.size = Vector2(52,52)
		icon.position = Vector2(24+i%15*74,18+i/15*67)
		root.add_child(icon)
		cards.append(icon)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.65
	camera.position = Vector3(0,.67,4)
	var light := DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees = Vector3(-35,34,0)
	var row := 0
	for key in ["axe","pick"]:
		for tier in 3:
			var tool := MeshInstance3D.new()
			tool.mesh = Tiers.model(key,tier)
			tool.position = Vector3(-1.46+.57*row,-.38,0)
			tool.rotation = Vector3(0,-.33,.14)
			root.add_child(tool)
			row += 1
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		for card in cards:
			assert(not card.fallback,card.key)
		var image := root.get_texture().get_image()
		var hashes := []
		for card in cards:
			var bytes := image.get_region(Rect2i(card.position,card.size)).get_data()
			assert(not hash(bytes) in hashes,card.key)
			hashes.append(hash(bytes))
		print("ICON20_OK ",cards.size()," catalogue and tier icons, all distinct")
		var args := OS.get_cmdline_user_args()
		if args:
			assert(image.save_png(args[0])==OK)
	quit()
