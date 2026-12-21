extends RefCounted
# Optional character art provider. Gameplay owns cost, timing and hit tests.
static var provider: Object

static func prop(id: String) -> Node3D:
	if provider and provider.has_method("create_weapon"):
		var model: Variant = provider.call("create_weapon",StringName(id))
		if model is Node3D:
			return model
	var root := Node3D.new()
	# The field rig's right hand rests on the negative X side. Keep temporary
	# props outside the torso silhouette. Providers own their own grip transforms.
	if id=="shield":
		root.position = Vector3(-0.12,0,0.14)
		root.rotation.y = -0.42
	elif id=="bow":
		root.position = Vector3(-0.12,0,0.08)
		root.rotation.y = -0.9
	else:
		root.rotation_degrees = Vector3(24,0,53)
	var wood := Color("b97538")
	var metal := Color("c9edfa")
	var brass := Color("edb458")
	match id:
		"shield":
			box(root,Vector3(0.5,0.58,0.085),Vector3.ZERO,wood)
			box(root,Vector3(0.08,0.6,0.1),Vector3.ZERO,brass)
		"bow":
			for sign_y: int in [-1,1]:
				box(root,Vector3(0.05,0.58,0.05),Vector3(0,sign_y*0.26,0.06),wood,sign_y*0.43)
			box(root,Vector3(0.01,1.06,0.01),Vector3(0,0,0.18),brass)
		"sword","dagger":
			var length := 0.68 if id=="sword" else 0.32
			box(root,Vector3(0.06,0.26,0.06),Vector3.ZERO,wood)
			box(root,Vector3(0.23,0.05,0.06),Vector3.UP*0.12,brass)
			box(root,Vector3(0.105,length,0.065),Vector3.UP*(length/2+0.14),metal)
		"spear":
			box(root,Vector3(0.055,1.5,0.055),Vector3.UP*0.29,wood)
			box(root,Vector3(0.09,0.21,0.09),Vector3.UP*1.1,metal)
		"maul","battleaxe","club":
			box(root,Vector3(0.06,0.75,0.06),Vector3.UP*0.17,wood)
			var size := Vector3(0.18,0.28,0.18) if id=="club" else Vector3(0.14,0.2,0.42)
			box(root,size,Vector3.UP*0.46,wood if id=="club" else metal)
			if id=="battleaxe":
				box(root,Vector3(0.045,0.33,0.14),Vector3(0,0.46,0.2),brass)
	return root

static func box(parent: Node3D, size: Vector3, p: Vector3, color: Color, angle: float=0) -> void:
	var node := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	shape.material = mat
	node.mesh = shape
	node.position = p
	node.rotation.x = angle
	parent.add_child(node)
