extends RefCounted
## Scene-local caches for short, original impact sounds and mesh chips.
## No lights, no timers on the player, no interaction with the world clock.
var sounds := {}
var fragments := {}

func sound(wood: bool) -> AudioStreamWAV:
	if sounds.has(wood):
		return sounds[wood]
	var wave := AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	bytes.resize(2*int(wave.mix_rate*0.29))
	var r := RandomNumberGenerator.new()
	r.seed = 5231
	var last := 0.0
	for i in bytes.size()/2:
		var t := float(i)/wave.mix_rate
		var noise := r.randf_range(-1,1)
		var noise_edge := (noise-last)*0.5
		last = noise
		var y := noise_edge*0.86*exp(-155*t)
		if wood:
			y += (sin(TAU*(150-255*t)*t)*0.65+sin(1820*t)*0.32)*exp(-30*t)
			y += noise*0.35*exp(-66*t)
		else:
			y += (0.4*sin(6740*t)+0.2*sin(10117*t))*exp(-19*t)
			y += (0.5*noise+0.5*sin(2410*t))*exp(-48*t)
		bytes.encode_s16(i*2,roundi(clampf(y,-1,1)*20200))
	wave.data = bytes
	sounds[wood] = wave
	return wave

func chip(wood: bool) -> BoxMesh:
	if not fragments.has(wood):
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.035,0.135,0.03) if wood else Vector3(0.065,0.038,0.06)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("f9ca7d") if wood else Color("cee4ef")
		m.roughness = 1.0
		mesh.material = m
		fragments[wood] = mesh
	return fragments[wood]

func contact(node: Node3D, at: Vector3, dir: Vector3, wood: bool, budget: int, final: bool) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	var parent := node.get_parent()
	var effect := CPUParticles3D.new()
	effect.mesh = chip(wood)
	effect.one_shot = true
	effect.explosiveness = 1.0
	effect.amount = (5 if budget==0 else 10)+(3 if final else 0)
	effect.lifetime = 0.39
	effect.local_coords = false
	effect.direction = (Vector3.UP-dir).normalized()
	effect.spread = 61
	effect.gravity = Vector3.DOWN*12.0
	effect.initial_velocity_min = 1.3
	effect.initial_velocity_max = 3.1
	effect.angular_velocity_min = -310
	effect.angular_velocity_max = 310
	effect.scale_amount_min = 0.45
	effect.scale_amount_max = 1.1
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect.finished.connect(effect.queue_free)
	var hit := AudioStreamPlayer.new()
	hit.stream = sound(wood)
	hit.volume_db = -9.0
	hit.pitch_scale = 0.87 if final else 1.0
	effect.add_child(hit)
	effect.position = at
	parent.add_child(effect)
	effect.restart()
	hit.play()
	if final:
		node.queue_free()
	elif wood:
		var resting := node.quaternion
		var tilt := Quaternion(Vector3.UP.cross(dir).normalized(),0.041)
		var motion := node.create_tween()
		motion.tween_property(node,"quaternion",tilt*resting,0.075)
		motion.tween_property(node,"quaternion",resting,0.31).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		var resting := node.position
		var motion := node.create_tween()
		motion.tween_property(node,"position",resting+dir*0.037,0.045)
		motion.tween_property(node,"position",resting,0.086)
