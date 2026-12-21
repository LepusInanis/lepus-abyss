extends SceneTree
## Renders every asset of a category (or a comma list of ids) on a grid, for screenshots.
##   godot --path <project> --script res://modules/underground_library/tests/ul_gallery_shot.gd -- <category|id,id> <biome|-> <out.png> [cols] [variant]
var frames := 0
var out := ""
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sel: String = args[0]
	var biome := StringName(args[1]) if args[1] != "-" else &""
	out = args[2]
	var cols := int(args[3]) if args.size() > 3 else 6
	var variant := int(args[4]) if args.size() > 4 else 0
	var ids: PackedStringArray = UndergroundLibrary.list_assets(sel) if not "," in sel and UndergroundLibrary.list_assets(sel).size() > 0 else sel.split(",")
	UndergroundLibrary.lod_camera_offset = 30.0
	var root := Node3D.new()
	get_root().add_child(root)
	var shown_biome: StringName = biome if biome != &"" else UndergroundLibrary.get_info(ids[0]).default_biome
	root.add_child(ULAtmosphere.make(shown_biome))
	var spacing := 5.0
	var rows := int(ceil(ids.size() / float(cols)))
	for i in ids.size():
		var id := StringName(ids[i])
		var info := UndergroundLibrary.get_info(id)
		var n := UndergroundLibrary.create(id, variant, biome)
		var x := (i % cols - (cols - 1) * 0.5) * spacing
		var z := (i / cols - (rows - 1) * 0.5) * spacing
		n.position = Vector3(x, 3.0 if info.anchor == &"ceiling" else 0.0, z)
		root.add_child(n)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(cols * spacing + 4, rows * spacing + 4)
	floor_mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ULPalette.preset(shown_biome).floor_col
	floor_mi.material_override = mat
	root.add_child(floor_mi)
	var lb := ULLightBudget.new()
	root.add_child(lb)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(cols, rows * 1.6) * spacing * 0.62
	cam.rotation_degrees = Vector3(-35, 45, 0)
	cam.position = Vector3(0, 1.2, 0) + cam.basis.z * 30.0
	cam.far = 200.0
	root.add_child(cam)
	cam.current = true
	lb.focus = root
	print("assets: ", ids.size(), " biome: ", shown_biome)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 8:
		var img := get_root().get_texture().get_image()
		img.save_png(out)
		print("saved ", out, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		return true
	return false
