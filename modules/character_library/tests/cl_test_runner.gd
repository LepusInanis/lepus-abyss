extends SceneTree
## Headless test-suite for the character library.
##   godot --headless --path <project> --script res://modules/character_library/tests/cl_test_runner.gd
## Exit code 0 = all checks passed. Prints a triangle table (LOD0 / LOD1 / LOD2) per model.
##
## Checks:
##   * meshes: non-empty, valid skin (bone indices, weights sum to 1), deterministic, LODs
##     monotonic, triangle budget, ground contact (feet on y = 0; fish: centred on the origin)
##   * animations: required clips per family, every track targets an existing bone, finite
##     keys, bones stay above the ground in every clip (sampled), event tracks call _anim_event
##   * nodes: CLCharacter / CLAnimal in the tree: locomotion switching, actions + tools, events,
##     chained clips, LOD nodes, shared meshes and materials; CLFishSchool
##   * providers: contract of CLProvider (and CLFieldProvider when the visual library exists)

const BUDGET := {"humanoid": 3400, "quadruped": 1500, "bird": 700, "fish": 900, "tool": 400}
const HUMANOID_MAX_H := 1.95

var failures: PackedStringArray = []
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		printerr("FAIL: ", what)


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("CharacterLibrary %s - %d species, %d actions, %d tools" % [CharacterLibrary.VERSION, CharacterLibrary.list_species().size(), CharacterLibrary.character_actions().size(), CLTools.TOOLS.size()])
	print("%-22s %7s %7s %7s" % ["model", "LOD0", "LOD1", "LOD2"])
	_test_humanoids()
	_test_tools()
	for s in CharacterLibrary.list_species():
		_test_species(s)
	_test_humanoid_anims()
	for s in CharacterLibrary.list_species():
		_test_species_anims(s)
	await _test_character_node()
	await _test_animal_nodes()
	_test_fish_school()
	_test_provider()
	print("cache: ", CharacterLibrary.cache_stats())
	print("%d checks, %d failures, %d ms" % [checks, failures.size(), Time.get_ticks_msec() - t0])
	quit(0 if failures.is_empty() else 1)


# ------------------------------------------------------------------ meshes

func _mesh_checks(label: String, family: String, builds: Array, rig_size: int, ground: bool) -> void:
	var tris := []
	for lod in builds.size():
		var b: CLMeshBuilder = builds[lod]
		check(not b.is_empty(), "%s lod%d empty" % [label, lod])
		var err := b.check_skin(rig_size) if rig_size > 0 else ""
		check(err == "", "%s lod%d skin: %s" % [label, lod, err])
		var bb := b.aabb()
		check(bb.size.is_finite() and bb.position.is_finite(), "%s lod%d aabb finite" % [label, lod])
		tris.append(b.triangle_count())
		if ground:
			check(absf(b.min_y()) < 0.02, "%s lod%d ground contact (min y %.3f)" % [label, lod, b.min_y()])
	check(tris[0] <= BUDGET[family], "%s LOD0 budget %d <= %d" % [label, tris[0], BUDGET[family]])
	for lod in range(1, tris.size()):
		check(tris[lod] <= tris[lod - 1], "%s LOD%d <= LOD%d" % [label, lod, lod - 1])
	print("%-22s %7d %7d %7d" % [label, tris[0], tris[1], tris[2]])


func _test_humanoids() -> void:
	var apps := []
	for p in CLAppearance.OUTFITS:
		apps.append([String(p), CLAppearance.preset(p)])
	for n in 16:
		apps.append(["seed %d" % n, CLAppearance.from_seed(n)])
	var keys := {}
	for a in apps:
		var app: CLAppearance = a[1]
		var builds := []
		for lod in 3:
			builds.append(CLHumanoid.build(app, lod))
		_mesh_checks("humanoid " + String(a[0]), "humanoid", builds, CLHumanoid.rig().size(), true)
		check(CLHumanoid.build(app, 0).fingerprint() == builds[0].fingerprint(), "humanoid %s deterministic" % a[0])
		var top: float = builds[0].aabb().end.y * app.height_scale
		check(top > 1.25 and top < HUMANOID_MAX_H, "humanoid %s height %.2f" % [a[0], top])
		keys[app.cache_key()] = true
	check(keys.size() >= apps.size() - 2, "appearances are distinct (%d / %d)" % [keys.size(), apps.size()])
	check(CLAppearance.from_seed(5).cache_key() == CLAppearance.from_seed(5).cache_key(), "from_seed deterministic")


func _test_tools() -> void:
	for t in CLTools.TOOLS:
		for tier in CLTools.TIERS.size():
			var builds := []
			for lod in 3:
				builds.append(CLTools.build(t, tier, lod))
			if tier == 1 or tier == 4:
				_mesh_checks("tool %s t%d" % [t, tier], "tool", builds, 0, false)
			else:
				check(not builds[0].is_empty(), "tool %s t%d" % [t, tier])
			check(builds[0].aabb().size.y > 0.15, "tool %s has a shaft" % t)
		var m := CLTools.get_mesh(t, 1, 0)
		check(m == CLTools.get_mesh(t, 1, 0), "tool %s mesh cached" % t)


func _test_species(s: StringName) -> void:
	var fam := CharacterLibrary.family_of(s)
	var gen: Variant = CharacterLibrary._family_script(fam)
	var info := CharacterLibrary.species_info(s)
	check(info.size() > 0 and info.family == fam, "%s info" % s)
	var r: CLRig = gen.rig(s)
	for v in mini(int(info.variants), 3):
		var builds := []
		for lod in 3:
			builds.append(gen.build(s, v, lod))
		_mesh_checks("%s v%d" % [s, v], String(fam), builds, r.size(), fam != &"fish")
		check(gen.build(s, v, 0).fingerprint() == builds[0].fingerprint(), "%s v%d deterministic" % [s, v])
		if fam == &"fish":
			var bb: AABB = builds[0].aabb()
			check(absf(bb.get_center().y) < float(info.size) * 0.3, "%s centred on origin" % s)
	if int(info.variants) > 1:
		check(gen.build(s, 0, 0).fingerprint() != gen.build(s, 1, 0).fingerprint(), "%s variants differ" % s)
	var sc: float = gen.variant_scale(s, 3)
	check(sc > 0.7 and sc < 1.3 and sc == gen.variant_scale(s, 3), "%s variant scale" % s)


# ------------------------------------------------------------------ animations

func _anim_checks(label: String, lib: AnimationLibrary, r: CLRig, required: Array) -> void:
	for c in required:
		check(lib.has_animation(c), "%s has clip %s" % [label, c])
	for n in lib.get_animation_list():
		var a := lib.get_animation(n)
		check(a.length > 0.0, "%s/%s length" % [label, n])
		for t in a.get_track_count():
			var path := String(a.track_get_path(t))
			match a.track_get_type(t):
				Animation.TYPE_METHOD:
					check(path == ".", "%s/%s method track path" % [label, n])
					for k in a.track_get_key_count(t):
						check(a.method_track_get_name(t, k) == &"_anim_event", "%s/%s event method" % [label, n])
				_:
					var bone := path.get_slice(":", 1)
					check(path.begins_with("Skeleton3D:") and r.has(StringName(bone)), "%s/%s track %s" % [label, n, path])
					var ok := true
					for k in a.track_get_key_count(t):
						var v: Variant = a.track_get_key_value(t, k)
						if (v is Quaternion and not (v as Quaternion).is_finite()) or (v is Vector3 and not (v as Vector3).is_finite()):
							ok = false
					check(ok, "%s/%s %s keys finite" % [label, n, bone])


## Plays every clip on a real skeleton and samples the lowest bone (no bone below the ground).
func _pose_checks(label: String, actor: CLActor, min_y: float) -> void:
	root.add_child(actor)
	for n in actor.animation_names():
		actor.play(n, 0.0)
		var lowest := INF
		var len := actor.player.current_animation_length
		for i in 8:
			actor.player.seek(len * i / 8.0, true)
			var sk := actor.skeleton
			for b in sk.get_bone_count():
				lowest = minf(lowest, (actor.global_transform * sk.get_bone_global_pose(b)).origin.y)
		check(lowest > min_y, "%s/%s bones above ground (lowest %.3f)" % [label, n, lowest])
	actor.free()


func _test_humanoid_anims() -> void:
	var lib := CLHumanoidAnims.library()
	var req := []
	for c in CLHumanoidAnims.CLIPS:
		req.append(c)
	_anim_checks("humanoid", lib, CLHumanoid.rig(), req)
	for c in CLHumanoidAnims.CLIPS:
		var info: Dictionary = CLHumanoidAnims.CLIPS[c]
		check(lib.get_animation(c).loop_mode == (Animation.LOOP_LINEAR if info.get("loop", true) else Animation.LOOP_NONE), "humanoid/%s loop flag" % c)
		if info.has("tool"):
			check(info.tool in CLTools.TOOLS, "humanoid/%s tool exists" % c)
		if info.has("next"):
			check(lib.has_animation(info.next), "humanoid/%s next clip" % c)
	_pose_checks("humanoid", CharacterLibrary.create_character(&"traveler"), -0.03)


func _test_species_anims(s: StringName) -> void:
	var info := CharacterLibrary.species_info(s)
	_anim_checks(String(s), CharacterLibrary.animal_library(s), CharacterLibrary.animal_rig(s), info.states)
	if info.family != &"fish":
		_pose_checks(String(s), CharacterLibrary.create_animal(s, 0), -0.03)


# ------------------------------------------------------------------ nodes

func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _test_character_node() -> void:
	var c := CharacterLibrary.create_character(7)
	root.add_child(c)
	await _frames(2)
	check(c.skeleton != null and c.player != null and c.lod_meshes.size() == 3, "character node tree")
	check(c.lod_meshes[0].mesh.surface_get_material(0) == CLMaterials.body(), "character uses the shared material")
	var c2 := CharacterLibrary.create_character(7)
	check(c2.lod_meshes[0].mesh == c.lod_meshes[0].mesh, "same appearance shares meshes")
	c2.free()
	for lod in 2:
		check(c.lod_meshes[lod].visibility_range_end > 0.0 and c.lod_meshes[lod].visibility_range_end_margin == 0.0, "character LOD%d range" % lod)
	c.set_locomotion(0.0)
	check(c.current == &"idle", "speed 0 -> idle")
	c.set_locomotion(1.4)
	check(c.current == &"walk", "speed 1.4 -> walk")
	c.set_locomotion(4.0)
	check(c.current == &"run", "speed 4 -> run")
	check(c.do_action(&"chop") and c.tool == &"axe" and c.action == &"chop", "chop equips the axe")
	var events := []
	c.anim_event.connect(func(e: StringName) -> void: events.append(e))
	# small steps, like frames (one step longer than a looping clip skips its method keys)
	for i in int(CLHumanoidAnims.library().get_animation(&"chop").length / 0.05) + 2:
		c.player.advance(0.05)
	check(&"hit" in events, "chop emits hit")
	c.set_locomotion(1.4)
	check(c.action == &"" and c.current == &"walk", "moving cancels the action")
	c.do_action(&"fish_cast")
	check(c.tool == &"fishing_rod", "fish_cast equips the rod")
	c.player.advance(CLHumanoidAnims.library().get_animation(&"fish_cast").length + 0.05)
	c.player.advance(0.05)
	check(c.current == &"fish_wait", "fish_cast chains to fish_wait (%s)" % c.current)
	var line := c.get_node_or_null("FishingLine") as MeshInstance3D
	check(line != null and line.visible, "fishing line shown while waiting")
	c.draw_fishing_line = false
	c.do_action(&"fish_wait")
	check(line == null or not line.visible, "fishing line can be turned off")
	c.do_action(&"sleep")
	check(c.tool == &"", "sleep unequips")
	check(not c.do_action(&"no_such_clip"), "unknown action rejected")
	c.appearance = CLAppearance.preset(&"miner")
	check(c.skeleton != null and c.lod_meshes.size() == 3 and c.current == &"idle", "appearance change rebuilds")
	c.auto_locomotion = true
	c.stop_action()
	for i in 6:
		c.position.x += 0.03
		await process_frame
	check(c.current == &"walk" or c.current == &"run", "auto locomotion from movement (%s)" % c.current)
	c.queue_free()
	await _frames(1)


func _test_animal_nodes() -> void:
	for s in CharacterLibrary.list_species():
		var info := CharacterLibrary.species_info(s)
		var a := CharacterLibrary.create_animal(s, 1)
		root.add_child(a)
		check(a.current == &"idle", "%s starts idle" % s)
		check(a.lod_meshes.size() == 3 and a.lod_meshes[0].mesh == CharacterLibrary.animal_mesh(s, 1, 0), "%s shared LOD meshes" % s)
		a.set_locomotion(float(info.walk) * a.scale.x)
		check(a.current == &"walk", "%s walk speed -> walk (%s)" % [s, a.current])
		a.set_locomotion(float(info.run) * a.scale.x)
		check(a.current == &"run", "%s run speed -> run (%s)" % [s, a.current])
		for st in info.states:
			check(a.play_state(st), "%s state %s" % [s, st])
		a.play_state(&"eat")
		a.set_locomotion(0.0)
		check(a.current == &"eat", "%s: standing still keeps eating" % s)
		a.queue_free()
	await _frames(1)


func _test_fish_school() -> void:
	var s := CharacterLibrary.create_fish_school(&"trout", 9, 2.0)
	check(s.multimesh.instance_count == 9 and s.multimesh.use_custom_data, "fish school instances")
	check(s.custom_aabb.size.x >= 4.0, "fish school custom aabb covers the orbits")
	check(s.multimesh.mesh.get_surface_count() == 1 and s.multimesh.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_BONES == 0, "fish school mesh is unskinned")
	s.free()


# ------------------------------------------------------------------ providers

func _contract(label: String, n: Node3D) -> void:
	check(n != null, "%s returns a node" % label)
	if n == null:
		return
	check(n.get_parent() == null and n.transform.is_equal_approx(Transform3D.IDENTITY), "%s parentless identity root" % label)


func _test_provider() -> void:
	var p := CLProvider.new()
	var hero := p.create_visual("traveler", 0.0) as CLHeroRoot
	_contract("traveler", hero)
	if hero:
		var c := hero.character
		var top := CLHumanoid.build(c.appearance, 0).aabb().end.y * c.scale.y
		check(absf(top - CLProvider.HERO_HEIGHT) < 0.05, "traveler is %.2f m (contract %.2f)" % [top, CLProvider.HERO_HEIGHT])
		check(c.auto_locomotion and not c.draw_fishing_line, "traveler animates itself, game draws the line")
		root.add_child(hero)
		hero.rotation.z = 0.07
		hero._process(0.016)
		check(is_equal_approx(c.rotation.z, -0.07), "host roll cancelled")
		hero.free()
	var fox := p.create_visual("animal:fox", 0.5)
	_contract("animal:fox", fox)
	check(fox != null and fox.get_child(0) is CLAnimal, "animal kind holds a CLAnimal")
	if fox:
		fox.free()
	var school := p.create_visual("fish_school:carp", 0.3)
	_contract("fish_school:carp", school)
	if school:
		school.free()
	check(p.create_visual("animal:dragon", 0.0) == null, "unknown species -> null")
	check(p.create_visual("tree", 0.0) == null, "no fallback -> null for other kinds")
	var fb := _Fallback.new()
	p.fallback = fb
	var t := p.create_visual("tree", 0.0)
	check(t != null and t.name == "fallback_tree", "other kinds go to the fallback")
	t.free()
	var h2 := p.create_visual("traveler", 0.0)
	check(h2 is CLHeroRoot, "traveler never goes to the fallback")
	h2.free()
	# combined provider (only if the visual library is in the project)
	if ResourceLoader.exists("res://modules/visual_library/integration/vl_field_provider.gd"):
		var cp: Object = load("res://modules/character_library/integration/cl_field_provider.gd").new()
		check(cp.get_script().get_base_script().resource_path.ends_with("vl_field_provider.gd"), "CLFieldProvider extends VLFieldProvider")
		var tree: Node3D = cp.create_visual("tree", 0.2)
		_contract("CLFieldProvider tree", tree)
		if tree:
			tree.free()
		var h3: Node3D = cp.create_visual("traveler", 0.0)
		check(h3 is CLHeroRoot, "CLFieldProvider traveler")
		if h3:
			h3.free()
	else:
		print("visual library not found: CLFieldProvider checks skipped")


class _Fallback:
	extends RefCounted

	func create_visual(kind: String, _style: float) -> Node3D:
		var n := Node3D.new()
		n.name = "fallback_" + kind
		return n
