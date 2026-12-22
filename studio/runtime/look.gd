extends RefCounted
## Edit a private skin once per appearance change, never the cached geometry.
const MOODS := {"cute":-1.0,"neutral":-0.5,"serious":0.0,"grim":0.4,"intimidating":0.82}
# VDRaces.OPTIONS / OUTFITS, in sRGB. Kept standalone for Studio tooling.
const COVER := {
	"human":["f0cfb2","d9a77f","b98d62","8f6244","5e3d2b"],
	"lepus":["efeae2","a9875f","7b5d43","8d8a8e","34303a","c07a3e"],
	"draconid":["8a6a3e","3f6b4c","5b5a60","3e5f86","2a2530","a7652f"]}
const LIGHT := {
	"human":["f6dcc4","e8bd97","c9a07a","a5765a","74503a"],
	"lepus":["fbf8f2","e8dcc6","d9c6a8","dcd8dc","8f8798","f1dcc0"],
	"draconid":["d7b27a","a8c48a","b9b3a8","a9c3d8","7d6a92","e5bf86"]}
const EYES := {
	"human":["5a3a22","8a96a0","5c8fc4","5f8c4a","8a63d6"],
	"lepus":["c88a2e","6b4a2b","8fc3d8","9b6cf0","6f9a48"],
	"draconid":["e0b23a","c46a2a","4fb36a","a8d8ea","a77cf6"]}
const HAIR := ["1f1b1c","5b3a24","9c7a52","a8532a","c9c3bb","eee9e2"]
const OUTFITS := [
	["6d5a42","3e4a3a","4a3a2c","c9b48a"],["4f6a3e","5a4a36","3a2e24","b49a5a"],
	["8a5a3a","4a4846","2e2a28","d8c49a"],["3a3148","2c2836","1f1b24","9b6cf0"]]
const HEIGHT := {"human":[0.90,1.10],"lepus":[0.90,1.08],"draconid":[0.94,1.10]}

static func palette(look: Dictionary) -> Array:
	var race: String=look.race
	var cover:=clampi(int(look.get("covering",1)),0,COVER[race].size()-1)
	var outfit: Array=OUTFITS[clampi(int(look.get("outfit",0)),0,3)]
	var iris:=clampi(int(look.get("eyes",0)),0,4)
	var hair: String=HAIR[clampi(int(look.get("hair_color",1)),0,5)] if race=="human" else COVER[race][cover]
	return [Color.WHITE,Color(outfit[0]),Color(outfit[1]),Color(outfit[2]),Color(outfit[3]),
		Color(EYES[race][iris]),Color(hair),Color(COVER[race][cover]),Color(LIGHT[race][cover])]

static func omit(arrays: Array,tags: PackedVector2Array,zone: int) -> void:
	# Zone seams have split vertices at every LOD. Keep skin indices intact.
	var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var keep:=PackedInt32Array()
	for i in range(0,indices.size(),3):
		if roundi(tags[indices[i]].x*16)!=zone:
			keep.append(indices[i])
			keep.append(indices[i+1])
			keep.append(indices[i+2])
	arrays[Mesh.ARRAY_INDEX]=keep

static func apply(actor: Node3D,look: Dictionary,visual: Dictionary) -> void:
	var race: String=look.race
	var bounds: Array=HEIGHT[race]
	actor.scale=Vector3.ONE*clampf(float(look.get("height",1)),bounds[0],bounds[1])
	var fullness:=clampf(float(look.get("build",0.5)),0.2 if race=="draconid" else 0.0,1.0)-0.5
	var face:=clampi(int(look.get("face",0)),0,2)
	var brow: float=MOODS.get(visual.get("mood","serious"),0.0)
	var body:=actor.find_child("Body",true,false) as MeshInstance3D
	# Game Core keeps the untouched shared mesh only for live slider edits.
	if visual.get("editing",false) and not body.has_meta("base_mesh"):
		body.set_meta("base_mesh",body.mesh)
	var original:=body.get_meta("base_mesh",body.mesh) as ArrayMesh
	var arrays:=original.surface_get_arrays(0)
	var pos: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var tags: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var colors:=PackedColorArray()
	colors.resize(pos.size())
	var dyes:=palette(look)
	var skin_tile: int={"lepus":60,"human":62,"draconid":61}[race]
	var neutral:=[-1,56,56,57,58,15,60,skin_tile,skin_tile]
	var sk:=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var base:=sk.get_bone_global_rest(sk.find_bone("head")).origin.y
	var waist:=lerpf(sk.get_bone_global_rest(sk.find_bone("hips")).origin.y,sk.get_bone_global_rest(sk.find_bone("chest")).origin.y,.4)
	var eyes:=base+(.108 if race=="human" else .132)
	var hair:=clampi(int(look.get("hair",0)),0,3)
	var marking:=clampi(int(look.get("markings",0)),0,3)
	if race=="lepus" and hair==0:omit(arrays,tags,9)
	if race=="human" and hair==3:
		omit(arrays,tags,3) # Scalp, side locks, braids and ties.
		omit(arrays,tags,7) # Additional facial hair. Brows belong to the eyes.
	if race=="draconid" and look.get("crest",0)==2:omit(arrays,tags,6)
	for i in pos.size():
		var p:=pos[i]
		var tag:=roundi(tags[i].x*16)
		var cell:=Vector2i((uv[i]*8).floor())
		var tile:=cell.x+8*(7-cell.y)
		var dye:=roundi(tags[i].y*16)
		colors[i]=dyes[dye]
		var dst: int=neutral[dye] if dye else tile
		var y:=p.y-base
		if tag in [8,10]:
			var f:=maxf(0,1-absf(p.y-waist)/.33)
			p.x*=1+.39*fullness*f
			p.z*=1+.28*fullness*f
		if tag==13:
			p.y+=brow*(absf(p.x)-(.05 if race=="human" else .073))*.36
		if tag in [1,14]:
			p.y=eyes+(p.y-eyes)*(1-.19*brow)
		if tag==2:
			var weight:=clampf((.11-y)/.09,0,1)
			var shape:=3-face if race=="human" and face>0 else face
			p.x*=1+weight*[0.0,-.16,.15][shape]
			p.z*=1+weight*[0.0,.105,-.12][shape]
		if tag==2 and dye in [7,8] and marking>0 and absf(p.x)>.057 and y>.035 and y<.126 and p.z>0:
			if marking==1 or (marking==2 and p.x>0):
				colors[i]*=Color(.53,.42,.39)
			elif marking==3:
				colors[i]=colors[i].lerp(Color.WHITE,.66)
		if tag==9:
			var tip:=maxf(0,y-.207)
			if hair==1:p.y+=tip*.28
			if hair==2:p.z-=tip*.85
			if hair==3:
				p.y-=tip*.42
				p.x-=tip*.49
		if tag==3:
			var top:=maxf(0,y-.155)
			if hair==1:p.y+=top*.39
			if hair==2:p.z-=top*.40
		if tag==4:
			var ear:=int(look.get("ears",0))
			var length:=maxf(y-.204,0)
			if ear==1 or (ear==2 and p.x<0):
				# Sweep the cross section round a curved centreline, then down.
				var bend:=minf(2.51,length*11.5)
				var tip:=maxf(0,length-2.51/11.5)
				var offset:=absf(p.x)-(.058+length*(.51 if visual.get("sex")=="f" else .23))
				var side:=.058+(1-cos(bend))/11.5+tip*sin(bend)
				p.x=signf(p.x)*(side+offset*cos(bend))
				p.y=base+.204+sin(bend)/11.5-tip*.806-offset*sin(bend) if y>.204 else p.y
				p.z-=length*.16
			if ear==3:p.y-=length*.35
		if tag==15 and y>.23 and absf(p.x)>.052:
			match int(look.get("horns",0)):
				1:p.z+=(y-.23)*.61
				2:p.x+=signf(p.x)*(y-.23)*.47
				3:
					if p.x<0:p.y-=(y-.23)*.62
		if tag==6 and look.get("crest",0)==1:p.z*=1.31
		if tag==5:
			var size:=clampf(visual.get("tail",1.0),.75,1.26)
			p.x*=size
			if race=="lepus":
				var anchor:=sk.get_bone_global_rest(sk.find_bone("tail")).origin
				p.y=anchor.y+(p.y-anchor.y)*size
				p.z=anchor.z+(p.z-anchor.z)*size
		pos[i]=p
		uv[i]+=Vector2(dst%8-cell.x,7-floori(dst/8.0)-cell.y)/8.0
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_TEX_UV]=uv
	var edited:=ArrayMesh.new()
	edited.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var surface:=original.surface_get_material(0)
	if surface is BaseMaterial3D:
		surface=surface.duplicate()
		surface.vertex_color_use_as_albedo=true
		surface.vertex_color_is_srgb=true
	edited.surface_set_material(0,surface)
	body.mesh=edited
