class_name OLScatter
extends Node3D
## MultiMesh scatter of one small asset (moss, shards, rubble, mushrooms, crystals ...).
## One MultiMeshInstance3D per variant, so N instances cost (variants x surfaces) draw calls.
## Instance count scales with OLQuality "density"; the set is culled at visibility_end.
## Lights and particle hints of the asset are NOT spawned (use OceanLibrary.create for
## hero pieces). Deterministic for the same seed.
##
##   var s := OLScatter.new()
##   s.setup(&"seagrass", &"tropical", 60, Vector2(14, 14), 1234)
##   add_child(s)

@export var asset_id: StringName = &"seagrass"
@export var sea: StringName = &""
@export var count := 40                     ## at density 1.0 (HIGH)
@export var area := Vector2(10, 10)         ## rectangle centred on the node (x, z)
@export var radius := 0.0                   ## > 0: scatter in a disc instead of the rectangle
@export var seed_value := 0
@export var lod := 1                        ## which LOD mesh to instance (1 = good for scatter)
@export var scale_range := Vector2(0.75, 1.3)
@export var visibility_end := 40.0          ## m (+ OceanLibrary.lod_camera_offset)
@export var variants := -1                  ## -1 = all variants of the asset
## Optional (x, z) -> y ground height, in local space.
var height_func: Callable
## Optional explicit local positions; when set, area/radius/count are ignored.
var points: PackedVector3Array

var _built := 0


func setup(id: StringName, sea_name: StringName, n: int, size: Vector2, s := 0) -> OLScatter:
	asset_id = id
	sea = sea_name
	count = n
	area = size
	seed_value = s
	return self


func _ready() -> void:
	OLQuality.listen(_on_quality)
	rebuild()


func _exit_tree() -> void:
	OLQuality.unlisten(_on_quality)


func _on_quality(_l: int) -> void:
	if is_inside_tree():
		rebuild()


## Number of instances placed by the last rebuild.
func instance_count() -> int:
	return _built


func rebuild() -> void:
	for c in get_children():
		if c is MultiMeshInstance3D:
			remove_child(c)
			c.queue_free()
	_built = 0
	var info := OceanLibrary.get_info(asset_id)
	if info.is_empty():
		push_warning("OLScatter: unknown asset %s" % asset_id)
		return
	var nvar: int = info.variants if variants < 0 else clampi(variants, 1, info.variants)
	var l := mini(lod, int(info.lod_count) - 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([asset_id, seed_value])
	var xforms := []
	for v in nvar:
		xforms.append([])
	# fresh array: assigning a member PackedVector3Array shares its storage
	var pts := PackedVector3Array()
	if not points.is_empty():
		# explicit points thin out with the quality density too (never more than given)
		var keep := int(round(points.size() * minf(float(OLQuality.get_setting("density")), 1.0)))
		pts = points.slice(0, maxi(keep, 1))
	if points.is_empty():
		var n := int(round(count * float(OLQuality.get_setting("density"))))
		for i in n:
			var p: Vector3
			if radius > 0.0:
				var a := rng.randf() * TAU
				var r := sqrt(rng.randf()) * radius
				p = Vector3(cos(a) * r, 0, sin(a) * r)
			else:
				p = Vector3(rng.randf_range(-0.5, 0.5) * area.x, 0, rng.randf_range(-0.5, 0.5) * area.y)
			pts.append(p)
	for p in pts:
		var q := p
		if height_func.is_valid():
			q.y = float(height_func.call(p.x, p.z))
		var s := rng.randf_range(scale_range.x, scale_range.y)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), q)
		xforms[rng.randi() % nvar].append(t)
	var end := visibility_end * float(OLQuality.get_setting("lod_scale")) + OceanLibrary.lod_camera_offset
	for v in nvar:
		var list: Array = xforms[v]
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true  # Compatibility multiplies vertex COLOR by the instance colour
		mm.mesh = OceanLibrary.get_mesh(asset_id, v, l, sea)
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
			mm.set_instance_color(i, Color.WHITE)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "V%d" % v
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = end
		add_child(mmi)
		_built += list.size()
