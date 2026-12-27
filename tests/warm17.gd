extends SceneTree
## Replacement worlds must not pin their temporary materials or keep their
## dead IDs in the session warm-up registry. Exercise real GL when available.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var warm := VDShaderWarmup.new()
	root.add_child(warm)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	var env := Environment.new()
	var shared := Shader.new()
	shared.code = "shader_type spatial; void fragment() { ALBEDO = vec3(0.6); }"
	var states := VDShaderWarmup.play_states({"shadow":0,"omni":1,"scale":0.75,"msaa":0})
	var real := DisplayServer.get_name() != "headless"
	VDQuality.simulate_mobile = true
	VDShaderWarmup.forget()
	for i in 6:
		var group := Node3D.new()
		root.add_child(group)
		var prop := MeshInstance3D.new()
		prop.mesh = BoxMesh.new()
		prop.material_override = StandardMaterial3D.new()
		var ephemeral: WeakRef = weakref(prop.material_override)
		group.add_child(prop)
		var tree := MeshInstance3D.new()
		tree.mesh = BoxMesh.new()
		var cover := ShaderMaterial.new()
		cover.shader = shared
		tree.material_override = cover
		group.add_child(tree)
		assert(VDShaderWarmup.missing(group,states) == (4 if i==0 else 2))
		if real:
			await warm.run(group,sun,env,states)
			assert(warm.compiled == (4 if i==0 else 2))
			await process_frame
		else:
			# No drawing on the dummy renderer. Populate the same cache from
			# the actual collector to isolate the lifetime test.
			VDShaderWarmup.prune()
			var ids := {}
			for key: String in VDShaderWarmup.collect(group,ids):
				for state: Dictionary in states:
					VDShaderWarmup._done[key+"#"+VDShaderWarmup.state_key(state)] = ids[key]
		assert(VDShaderWarmup._done.size()==4 and VDShaderWarmup.missing(group,states)==0)
		group.queue_free()
		await process_frame
		assert(ephemeral.get_ref()==null)
	VDShaderWarmup.prune()
	assert(VDShaderWarmup._done.size()==2)
	VDShaderWarmup.forget()
	VDQuality.simulate_mobile = false
	print("Warm17 · six scenes, two shared keys retained, temporary materials released, rendered=",real)
	quit()
