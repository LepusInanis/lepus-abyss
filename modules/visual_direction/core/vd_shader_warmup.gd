class_name VDShaderWarmup
extends Node
## Compiles the shader variants of a scene BEFORE the scene needs them (TASK-ART-011, night
## crash). The Compatibility renderer builds a separate GL program for every combination of
## material shader, instancing and light state (shadowed / unshadowed sun, point light in reach
## or not, fog, glow / 3D scale path). It does so synchronously, in the first frame that draws the
## combination: a light change that touches every material (moon shadows off, glow on, first
## lamp) compiles 13-18 programs inside ONE frame. This node draws one representative per
## combination in a tiny offscreen viewport, one per frame, so no frame carries more than one.
##
##   var w := VDShaderWarmup.new(); add_child(w)
##   await w.run(world_root, sun, env, VDShaderWarmup.play_states(preset))   # behind a loading screen
##
## Finished combinations are remembered for the session, so calling it again for a streamed-in
## biome, town or dungeon only compiles what is new. Hidden nodes are included on purpose (the
## abyss layer, closed interiors). It changes nothing in the scene it reads.

signal progress(done: int, total: int, label: String)

const SIZE := 32

## Keyed by shader combination and state, storing only ObjectIDs. The menu,
## world and character panels create temporary materials on each new visit.
static var _done: Dictionary[String, PackedInt64Array] = {}

var worst_ms := 0.0             ## slowest single warm-up frame of the last run
var compiled := 0               ## combinations drawn by the last run
var cancelled := false

var target_trace: Callable
var _view: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _sun: DirectionalLight3D
var _omni: OmniLight3D


## Light states normal play can reach on a preset: with and without a point light in reach.
static func play_states(preset: Dictionary) -> Array:
	var shadow: bool = int(preset.get("shadow", 0)) > 0 and bool(preset.get("sun_shadow", true))
	var base := {"shadow": shadow, "omni": false, "scale": preset.get("scale", 1.0), "glow": false,
		"msaa": int(preset.get("msaa", 0))}
	var out := [base]
	if int(preset.get("omni", 0)) > 0:
		out.append(base.merged({"omni": true}, true))
	if bool(preset.get("glow", false)):   # desktop: glow fades in at dusk
		for s: Dictionary in out.duplicate():
			out.append(s.merged({"glow": true}, true))
	return out


static func state_key(s: Dictionary) -> String:
	# 3D scale only matters as "scaled or not": it selects the tonemap-in-shader / post path
	return "sh%d om%d gl%d sc%d ms%d" % [int(s.shadow), int(s.omni), int(s.glow),
		int(not is_equal_approx(s.scale, 1.0)), int(s.get("msaa", 0))]


## One entry per distinct (shader set, instancing, vertex format, layers) below `root`.
static func collect(root: Node, dependencies: Dictionary = {}) -> Dictionary:
	var out := {}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is GeometryInstance3D) or n is Label3D:
			continue
		var g := n as GeometryInstance3D
		var mesh: Mesh = null
		var key := g.get_class()
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D:
			var mm := (g as MultiMeshInstance3D).multimesh
			if mm:
				mesh = mm.mesh
				key += "c%dd%d" % [int(mm.use_colors), int(mm.use_custom_data)]
		elif g is CPUParticles3D:
			mesh = (g as CPUParticles3D).mesh
		if mesh == null:
			continue
		var ids := PackedInt64Array()
		for i in mesh.get_surface_count():
			var m: Material = g.material_override
			if m == null and g is MeshInstance3D:
				m = (g as MeshInstance3D).get_active_material(i)
			if m == null:
				m = mesh.surface_get_material(i)
			var id := _shader_id(m)
			if id != 0:
				ids.append(id)
			key += "|" + str(id)
			if mesh is ArrayMesh:
				key += "f%x" % ((mesh as ArrayMesh).surface_get_format(i) & 0x1fff)
		key += "|s%dl%d" % [int(g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), g.layers]
		if not out.has(key):
			out[key] = g
			dependencies[key] = ids
	return out


static func _shader_id(m: Material) -> int:
	if m is ShaderMaterial and (m as ShaderMaterial).shader:
		return (m as ShaderMaterial).shader.get_instance_id()
	return m.get_instance_id() if m else 0


## Run at scene boundaries, never per frame. A shared live shader is still
## warm even if the per-object ShaderMaterial that referenced it went away.
static func prune() -> void:
	for key: String in _done.keys():
		for id: int in _done[key]:
			if not is_instance_id_valid(id):
				_done.erase(key)
				break


## How many combinations a run would still have to compile (0 = this state is ready).
static func missing(root: Node, states: Array) -> int:
	var n := 0
	for k in collect(root):
		for s: Dictionary in states:
			if not _done.has(k + "#" + state_key(s)):
				n += 1
	return n


static func forget() -> void:
	_done.clear()


## Draws every missing combination, one per frame. Without a real renderer it returns at once.
func run(root: Node, sun: DirectionalLight3D, env: Environment, states: Array) -> void:
	worst_ms = 0.0
	compiled = 0
	cancelled = false
	if DisplayServer.get_name() == "headless" or root == null:
		return
	prune()
	var todo := []
	var dependencies := {}
	var reps := collect(root, dependencies)
	for s: Dictionary in states:
		for k: String in reps:
			var id := k + "#" + state_key(s)
			if not _done.has(id):
				todo.append([id, reps[k], s, dependencies[k]])
	if todo.is_empty():
		return
	_build(sun, env)
	var i := 0
	for t: Array in todo:
		if cancelled or not is_inside_tree():
			break
		i += 1
		if not is_instance_valid(t[1]) or not t[1].is_inside_tree() or t[1].is_queued_for_deletion():
			continue
		var rep := _representative(t[1])
		if rep == null:
			continue
		progress.emit(i, todo.size(), state_key(t[2]))
		_apply(t[2])
		_stage.add_child(rep)
		_frame(rep)
		var t0 := Time.get_ticks_usec()
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		worst_ms = maxf(worst_ms, (Time.get_ticks_usec() - t0) / 1000.0)
		rep.queue_free()
		_done[t[0]] = t[3]
		compiled += 1
	_view.queue_free()
	_view = null


func _build(sun: DirectionalLight3D, env: Environment) -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(SIZE, SIZE)
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# same target format as the real view: drivers finish programs per sample count / format
	var main := get_viewport()
	_view.use_hdr_2d = main.use_hdr_2d
	_view.screen_space_aa = main.screen_space_aa
	_view.positional_shadow_atlas_size = 0
	add_child(_view)
	_stage = Node3D.new()
	_view.add_child(_stage)
	var we := WorldEnvironment.new()
	we.environment = env.duplicate() if env else Environment.new()
	_stage.add_child(we)
	_stage.set_meta(&"env", we.environment)
	_sun = sun.duplicate(0) as DirectionalLight3D if sun else DirectionalLight3D.new()
	_sun.visible = true
	_stage.add_child(_sun)
	_omni = OmniLight3D.new()
	_omni.omni_range = 50.0
	_omni.light_energy = 0.5
	if VDQuality.is_mobile():
		_omni.light_cull_mask = 0xFFFFF & ~(1 << (VDLightBudget.LAYER_SMALL_PLANTS - 1))
	_stage.add_child(_omni)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 0.05
	_cam.far = 200.0
	_stage.add_child(_cam)
	_cam.current = true


func _apply(s: Dictionary) -> void:
	_sun.shadow_enabled = s.shadow
	_omni.visible = s.omni
	var e: Environment = _stage.get_meta(&"env")
	e.glow_enabled = s.glow
	VDRenderTarget.apply(_view, s.scale, int(s.get("msaa", 0)), VDRenderTarget.needs_post(e),
		VDRenderTarget.guarded(VDQuality.is_mobile()), target_trace)


## A stand-alone copy of the node's drawing (no children, script, skeleton or LOD range).
func _representative(g: GeometryInstance3D) -> GeometryInstance3D:
	var r: GeometryInstance3D
	if g is MeshInstance3D:
		var a := g as MeshInstance3D
		var b := MeshInstance3D.new()
		b.mesh = a.mesh
		for i in a.get_surface_override_material_count():
			b.set_surface_override_material(i, a.get_surface_override_material(i))
		r = b
	elif g is MultiMeshInstance3D:
		var src := (g as MultiMeshInstance3D).multimesh
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = src.use_colors
		mm.use_custom_data = src.use_custom_data
		mm.mesh = src.mesh
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		if mm.use_colors:
			mm.set_instance_color(0, Color.WHITE)
		if mm.use_custom_data:
			mm.set_instance_custom_data(0, Color(0, 0, 0, 0))
		var b := MultiMeshInstance3D.new()
		b.multimesh = mm
		r = b
	elif g is CPUParticles3D:
		var b := CPUParticles3D.new()
		var a := g as CPUParticles3D
		b.mesh = a.mesh
		b.amount = 1
		b.lifetime = 10.0
		b.explosiveness = 1.0
		b.preprocess = 0.1
		b.gravity = Vector3.ZERO
		b.initial_velocity_min = 0.0
		b.initial_velocity_max = 0.0
		r = b
	else:
		return null
	r.material_override = g.material_override
	r.cast_shadow = g.cast_shadow
	r.layers = g.layers
	return r


func _frame(r: GeometryInstance3D) -> void:
	var box := AABB(-Vector3.ONE, Vector3.ONE * 2.0) if r is CPUParticles3D else r.get_aabb()
	var c := box.get_center()
	var s := clampf(box.size.length(), 0.2, 80.0)
	_cam.size = s
	_cam.look_at_from_position(c + Vector3(0.4, 0.6, 1.0).normalized() * (s * 0.5 + 1.0), c)
	_omni.position = c + Vector3(0, s * 0.3 + 0.5, 0)
