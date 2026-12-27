extends RefCounted
## Cached mesh chips and a contact cue shared with the scene audio mixer.
## No lights, no timers on the player, no interaction with the world clock.
var fragments := {}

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

# A burst lasts less than the shortest cooldown. Reuse these tiny meshes
# under the expedition, never under the retiring model or its terrain chunk.
var pool: Array[MeshInstance3D] = []
var velocity: Array[Vector3] = []
var active := 0
var age := 0.0
var start := Vector3.ZERO

func advance(delta: float) -> void:
	if not active:
		return
	age += delta
	for i in active:
		var chip_node := pool[i]
		if age>=0.39:
			chip_node.hide()
		else:
			chip_node.position = start+velocity[i]*age+Vector3.DOWN*6.0*age*age
			chip_node.rotation = Vector3(age*6,i*2.4,age*4+i)
	if age>=0.39:
		active = 0

func burst(field: Node3D, at: Vector3, dir: Vector3, wood: bool, count: int) -> void:
	advance(1.0)
	while pool.size()<count:
		var particle := MeshInstance3D.new()
		particle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		particle.hide()
		field.add_child(particle)
		pool.append(particle)
		velocity.append(Vector3.ZERO)
	start = at
	age = 0.0
	active = count
	for i in count:
		var particle := pool[i]
		velocity[i] = Vector3.UP*(1.1+0.2*(i*3%8))-dir.rotated(Vector3.UP,sin(i*2.4)*1.3)*(1.0+0.25*(i%5))
		particle.mesh = chip(wood)
		particle.scale = Vector3.ONE*(0.55+0.11*(i%6))
		particle.position = at
		particle.show()

func contact(field: Node3D, node: Node3D, at: Vector3, dir: Vector3, wood: bool, budget: int, final: bool) -> void:
	burst(field,at,dir,wood,(5 if budget==0 else 10)+(3 if final else 0))
	field.get_tree().call_group("local_soundscape","impact",wood,final)
	if final:
		return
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
