extends SceneTree
## Gallery renderer used for the screenshots in docs/screenshots (env CAMY: camera height).
##   godot --path <project> --rendering-driver opengl3 --script res://modules/ocean_library/tests/ol_gallery_shot.gd -- <cat+cat|id,id> <sea|-> <out.png> [cols] [variant] [spacing]
var frames := 0
var out := ""
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sel: String = args[0]
	var sea := StringName(args[1]) if args[1] != "-" else &""
	out = args[2]
	var cols := int(args[3]) if args.size() > 3 else 6
	var variant := int(args[4]) if args.size() > 4 else 0
	var spacing := float(args[5]) if args.size() > 5 else 5.0
	# <sel>: categories joined with "+" (rock+shore) or asset ids joined with ","
	var ids := PackedStringArray()
	if "," in sel:
		ids = sel.split(",")
	else:
		for c in sel.split("+"):
			for id in OceanLibrary.list_assets(c):
				ids.append(String(id))
	OceanLibrary.lod_camera_offset = 60.0
	var root := Node3D.new()
	get_root().add_child(root)
	var shown: StringName = sea if sea != &"" else OceanLibrary.get_info(ids[0]).default_sea
	var atm := OLAtmosphere.new()
	atm.sea = shown
	atm.weather = &"calm"
	root.add_child(atm)
	OLMaterials.set_sea(OLPalette.preset(shown), -50.0)   # no underwater tint in the gallery
	var rows := int(ceil(ids.size() / float(cols)))
	for i in ids.size():
		var id := StringName(ids[i])
		var info := OceanLibrary.get_info(id)
		var v := variant if variant >= 0 else i % int(info.variants)
		var n := OceanLibrary.create(id, v % int(info.variants), sea)
		var x := (i % cols - (cols - 1) * 0.5) * spacing
		var z := (i / cols - (rows - 1) * 0.5) * spacing
		n.position = Vector3(x, 1.0 if info.anchor == &"swim" else 0.0, z)
		root.add_child(n)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(cols * spacing + 4, rows * spacing + 4)
	floor_mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = OLPalette.preset(shown).sand_wet
	floor_mi.material_override = mat
	floor_mi.position.y = -0.02
	root.add_child(floor_mi)
	var lb := OLLightBudget.new()
	root.add_child(lb)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(cols, rows * 1.6) * spacing * 0.62
	cam.rotation_degrees = Vector3(-35, 45, 0)
	cam.position = Vector3(0, float(OS.get_environment("CAMY")) if OS.get_environment("CAMY") != "" else 1.2, 0) + cam.basis.z * 60.0
	cam.far = 300.0
	root.add_child(cam)
	cam.current = true
	lb.focus = root
	print("assets: ", ids.size(), " sea: ", shown)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 8:
		get_root().get_texture().get_image().save_png(out)
		print("saved ", out, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		return true
	return false
