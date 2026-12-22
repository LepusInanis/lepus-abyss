extends RefCounted
## Game Core palette contract for C03 71c774d. UV2.x * 16 identifies a part.
## Keep the atlas coordinates intact until we know both part and source tile.
## Index values in saved games remain VDRaces indices, never C03 tile numbers.
const NEUTRAL := 15 # near-white textured cell in dusk.png
const TUNIC := 1
const TROUSERS := 2
const LEATHER := 3
const TRIM := 4

static func geometry(look: Dictionary) -> Dictionary:
	var shape := look.duplicate()
	for key in ["outfit","covering","hair_color","eyes"]:
		shape.erase(key)
	# C03 resolves the shared white skull/muzzle tile by connected component.
	# Route the skull to a unique sentinel before applying our own sRGB tint.
	if look.race==&"lepus":
		shape.covering = 3 # Studio.Look.COVER.lepus[3] = 47
	return shape

static func palette(look: Dictionary) -> Dictionary:
	var options: Dictionary = VDRaces.OPTIONS[look.race]
	var outfit: Array = VDRaces.OUTFITS[look.outfit]
	var coat: Array = options.covering[look.covering]
	var iris: Array = options.eyes[look.eyes]
	var hair := Color(options.hair_color[look.hair_color][1]) if options.has("hair_color") else Color(coat[1])
	return {"coat":Color(coat[1]), "light":Color(coat[2]), "eyes":Color(iris[1]), "hair":hair,
		"cloth":[Color.WHITE,Color(outfit[1]),Color(outfit[2]),Color(outfit[3]),Color(outfit[4])]}

# Only the editor keeps a neutral snapshot. The field uses C03 directly.
var basis_arrays: Array
var torso := PackedInt32Array()
var tail := PackedInt32Array()
var weights := PackedFloat32Array()
var material: BaseMaterial3D
var body: MeshInstance3D

func apply(model: Node3D, look: Dictionary, editing: bool, waist: float) -> void:
	body = model.find_child("Body",true,false) as MeshInstance3D
	var arrays := body.mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var race := StringName(look.race)
	var dye := palette(look)
	# Every C03 triangle belongs to one UV island and one part, including LOD3.
	# Remove only the requested hair group. Beard, eyes and ears are independent.
	var absent := 9 if race==&"lepus" and look.hair==0 else (3 if race==&"human" and look.hair==3 else -1)
	if absent>=0:
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var count := 0
		for i in range(0,indices.size(),3):
			if roundi(tags[indices[i]].x*16)==absent:
				continue
			for j in 3:
				indices[count] = indices[i+j]
				count += 1
		indices.resize(count)
		arrays[Mesh.ARRAY_INDEX] = indices
	for i in uv.size():
		var part := roundi(tags[i].x*16)
		var cell := Vector2i((uv[i]*8).floor())
		var tile := cell.x+8*(7-cell.y)
		if editing:
			if part==5:
				tail.append(i)
			elif part in [8,12]:
				var weight := maxf(0,1-absf(arrays[Mesh.ARRAY_VERTEX][i].y-waist)/0.21)
				if weight>0:
					torso.append(i)
					weights.append(weight)
		var tint: Color
		if part==14:
			tint = dye.eyes
		elif (part==8 and tile==1) or (part in [10,11] and tile in [25,3,22]):
			tint = dye.cloth[TUNIC]
		elif part==12 and tile==0:
			tint = dye.cloth[TROUSERS]
		elif part==0 and tile in [8,9,10,11]:
			tint = dye.cloth[LEATHER]
		elif part in [8,10,11] and tile==6:
			tint = dye.cloth[TRIM]
		elif race==&"human" and part in [3,7,13] and tile in [10,20,21]:
			tint = dye.hair
		elif race==&"human" and part in [2,10] and tile in [17,18]:
			tint = dye.coat
		elif race==&"lepus" and part in [2,4,5,9,10] and tile in [33,34,35,47]:
			tint = dye.light if part==2 and tile==35 else dye.coat
		elif race==&"draconid" and part in [2,5,10] and tile in [36,37,38]:
			tint = dye.light if tile==38 else dye.coat
		else:
			continue
		# Multiply so the Studio cheek markings survive a palette change.
		colors[i] *= tint
		uv[i] += Vector2(NEUTRAL%8-cell.x,7-floori(NEUTRAL/8.0)-cell.y)/8.0
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	material = body.mesh.surface_get_material(0).duplicate() as BaseMaterial3D
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	if editing:
		basis_arrays = arrays
	else:
		_commit(arrays)

# Match Studio.Look.apply for the two continuous deformations. Only the
# affected vertices change. Always start from the neutral arrays, so moving
# back and forth never accumulates scale or restarts a running clip.
func reshape(build: float, width: float) -> void:
	var arrays := basis_arrays.duplicate()
	var positions: PackedVector3Array = basis_arrays[Mesh.ARRAY_VERTEX].duplicate()
	for j in torso.size():
		var i := torso[j]
		var p := positions[i]
		p.x *= 1+0.19*(build-0.5)*weights[j]
		p.z *= 1+0.13*(build-0.5)*weights[j]
		positions[i] = p
	for i in tail:
		var p := positions[i]
		p.x *= width
		positions[i] = p
	arrays[Mesh.ARRAY_VERTEX] = positions
	_commit(arrays)

func _commit(arrays: Array) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,material)
	body.mesh = mesh
