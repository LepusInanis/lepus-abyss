class_name CLRig
extends RefCounted
## Skeleton definition: bone names, parents and rest offsets (rest rotations are identity, so
## every bone's local axes match the model axes: +Y up, +Z forward, +X = the creature's left).
## One rig is shared by every mesh variant of a species, together with its Skin and animations.

var id: StringName
var names: Array[StringName] = []
var parents := PackedInt32Array()
var offsets := PackedVector3Array()  # local rest offset from the parent
var _index := {}
var _skin: Skin
var meta := {}  # free data for generators (lengths, heights)


func _init(p_id: StringName = &"") -> void:
	id = p_id


func add(name: StringName, parent: StringName, offset: Vector3) -> int:
	var i := names.size()
	names.append(name)
	parents.append(-1 if parent == &"" else index(parent))
	offsets.append(offset)
	_index[name] = i
	return i


func index(name: StringName) -> int:
	if not _index.has(name):
		push_error("CLRig %s: unknown bone %s" % [id, name])
		return 0
	return _index[name]


func has(name: StringName) -> bool:
	return _index.has(name)


func size() -> int:
	return names.size()


## Rest position of a bone in model space.
func pos(name: StringName) -> Vector3:
	var i := index(name)
	var p := Vector3.ZERO
	while i >= 0:
		p += offsets[i]
		i = parents[i]
	return p


func create_skeleton() -> Skeleton3D:
	var sk := Skeleton3D.new()
	sk.name = "Skeleton3D"
	for i in names.size():
		sk.add_bone(names[i])
	for i in names.size():
		if parents[i] >= 0:
			sk.set_bone_parent(i, parents[i])
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, offsets[i]))
	sk.reset_bone_poses()
	return sk


## Shared Skin (bind = inverse global rest) so instances do not create their own.
func skin() -> Skin:
	if _skin == null:
		_skin = Skin.new()
		for i in names.size():
			var g := Transform3D(Basis.IDENTITY, pos(names[i]))
			_skin.add_named_bind(names[i], g.affine_inverse())
	return _skin
