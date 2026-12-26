extends RefCounted
## Edit a private skin once per appearance change, never the cached geometry.
const Layers := preload("res://studio/runtime/layers.gd")
const Contours := preload("res://studio/runtime/contours.gd")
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
	omit_zones(arrays,tags,[zone])

static func omit_zones(arrays: Array,tags: PackedVector2Array,zones: Array) -> void:
	# Zone seams have split vertices at every LOD. Keep skin indices intact.
	var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var keep:=PackedInt32Array()
	for i in range(0,indices.size(),3):
		if roundi(tags[indices[i]].x*16) not in zones:
			keep.append(indices[i])
			keep.append(indices[i+1])
			keep.append(indices[i+2])
	arrays[Mesh.ARRAY_INDEX]=keep

static func apply(actor: Node3D,look: Dictionary,visual: Dictionary) -> void:
	var race: String=look.race
	var bounds: Array=HEIGHT[race]
	actor.scale=Vector3.ONE*clampf(float(look.get("height",1)),bounds[0],bounds[1])
	var fullness:=clampf(float(look.get("build",0.0)),0.0,1.0)
	var face:=clampi(int(look.get("face",0)),0,2)
	var brow: float=MOODS.get(visual.get("mood","serious"),0.0)
	var body:=actor.find_child("Body",true,false) as MeshInstance3D
	var original := body.mesh as ArrayMesh
	var torso_ids := PackedInt32Array()
	var tail_ids := PackedInt32Array()
	var arrays:=original.surface_get_arrays(0)
	preload("res://studio/runtime/hands.gd").remove_mittens(arrays,body.skin)
	var lod := actor.scene_file_path.get_basename().rsplit("_",true,1)[-1].to_int()
	var portrait := lod==0
	var female: bool = visual.get("sex","m")=="f"
	var worn: Array = actor.get_meta("worn_meshes",[])
	var under_plate := "Plate" in worn or "Cuirass" in worn or "Mail" in worn
	if female and race=="human":
		omit_zones(arrays,arrays[Mesh.ARRAY_TEX_UV2],[1,2,13,14])
	elif race=="draconid":
		omit_zones(arrays,arrays[Mesh.ARRAY_TEX_UV2],[1,2,5,6,10,13,14,15])
	Contours.refine(arrays,portrait)
	var sk:=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var layered:bool = visual.get("layers",false)
	var bare := layered and "Shirt" not in worn
	preload("res://studio/runtime/anatomy.gd").cut(arrays,sk,lod,race,female,bare)
	preload("res://studio/runtime/breeches.gd").new().cut(arrays,sk,lod)
	var pos: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var tags: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var colors:=PackedColorArray()
	colors.resize(pos.size())
	var dyes:=palette(look)
	var skin_tile: int={"lepus":60,"human":62,"draconid":61}[race]
	var neutral:=[-1,56,56,57,58,15,60,skin_tile,skin_tile]
	var base:=sk.get_bone_global_rest(sk.find_bone("head")).origin.y
	var waist:=lerpf(sk.get_bone_global_rest(sk.find_bone("hips")).origin.y,sk.get_bone_global_rest(sk.find_bone("chest")).origin.y,.4)
	if layered:Layers.trim(arrays,bare,"Boots" in worn,"Bracers" in worn,waist)
	var cloth := Contours.tailor(arrays,body.skin,sk)
	preload("res://studio/runtime/armature.gd").bind_skin(arrays,body.skin,sk)
	var arms:=PackedVector3Array()
	var arm_start:int=arrays[Mesh.ARRAY_VERTEX].size()
	if bare:
		arms=preload("res://studio/runtime/armature.gd").exposed(arrays,body.skin,sk,female,lod,"Bracers" in worn)
		uv=arrays[Mesh.ARRAY_TEX_UV]
		tags=arrays[Mesh.ARRAY_TEX_UV2]
		colors.resize(tags.size())
	pos = arrays[Mesh.ARRAY_VERTEX]
	var eyes:=base+(.108 if race=="human" else .132)
	var hair:=clampi(int(look.get("hair",0)),0,3)
	var marking:=clampi(int(look.get("markings",0)),0,3)
	if race=="lepus" and hair==0:omit(arrays,tags,9)
	Contours.tuck_straps(arrays,under_plate or female)
	var sternum := sk.get_bone_global_rest(sk.find_bone("chest")).origin.y/waist-.012
	if race=="human":
		# Tuck braids under a hood without changing the saved haircut.
		if hair==3:
			omit(arrays,tags,3)
		if hair==3:
			omit(arrays,tags,7)
	var knee := sk.get_bone_global_rest(sk.find_bone("lower_leg_l")).origin.abs()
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
			torso_ids.append(i)
		# Boot geometry no longer carries the leather swatch. Bind it to
		# the actual waist belt, leaving the metal buckle on the fourth dye.
		if not bare and tag==8 and dye==0 and tile in [8,11]:
			tags[i].y=3./16.
			colors[i]=dyes[3]
			dst=57
		if tag==8 and dye==2:
			# Reinforced riding panels and a narrow contrasting outside welt.
			var across := absf((uv[i].x*8.-.06)/.88-.375)
			var insert := 1.-smoothstep(.054,.14,across)
			var piping := 1.-smoothstep(.0,.037,across)
			colors[i] = dyes[2].darkened(.24*insert).lerp(dyes[4],.33*piping)
		if female and tag==8 and dye==1:
			# Narrow embroidery previously blended purple across whole
			# triangles, particularly on the dark outfit in the editor.
			# Keep contrast local to actual piping on the belt and cuffs.
			var flank := smoothstep(.56,.93,absf(p.x)/maxf(.01,Vector2(p.x,p.z).length()))
			colors[i] = dyes[1].darkened(.19*flank+.08*(1.-smoothstep(.02,.11,absf(p.y/waist-sternum+.1))))
		if bare and ((tag==8 and dye in [1,2]) or tag==11 or (tag==0 and p.y>knee.y and not "Bracers" in worn)):
			# Preserve dark and mid tones. Compress the highlight shoulder
			# of the lightest skin pigments in this material only.
			var skin:Color=dyes[7]
			colors[i] = skin.darkened(.058*smoothstep(.72,.97,skin.get_luminance()))
			dst = skin_tile
			if tag==8 and dye==1 and race=="lepus":
				var bib:=smoothstep(.079,.120,p.z/waist)*(1.-smoothstep(.053,.151,absf(p.x)/waist))
				colors[i]=colors[i].lerp(dyes[8],.54*bib)
			if tag==8 and dye==1 and not female:
				var ridge:=absf(p.x/waist)
				var dy:=p.y/waist-sternum
				var center:=1.-smoothstep(.0,.026,ridge)
				var crease:=1.-smoothstep(.0,.037,absf(dy+.056-.70*ridge*ridge))
				var front:=smoothstep(.050,.10,p.z/waist)
				var relief:=.082*center+.167*crease
				colors[i]=colors[i].darkened(relief*front)
			if tag==11 and dye!=7:
				p.z *= .93
				p.x *= .968
		if tag==11 and dye!=7:
			var span := smoothstep(.16,.31,absf(p.x)/waist)
			p.x *= 1+span*(-.028 if female else .025)
		if race=="draconid":
			if dst==61:
				# Graduated scale beds instead of the repeated triangular dots
				# stretched across the torso and forearms on the old atlas.
				dst=62
				var facing:=smoothstep(.04,.16,p.z)
				var neck:=smoothstep(1.22,1.36,p.y/waist)
				var dark:=smoothstep(.115,.245,absf(p.x))
				colors[i]=colors[i].lerp(dyes[8],facing*(1.-dark)*(.31+.33*neck)).darkened(.13*dark)
			if tag==8 and dye==1:
				var panel:=smoothstep(1.05,1.21,p.y/waist)*(1.-smoothstep(1.26,1.37,p.y/waist))
				p.x*=1.+(.031 if female else .062)*panel
				if not bare:
					var line:=absf(p.y/waist-1.13)
					var base_dye:=Color("193047").lerp(dyes[1],.28)
					colors[i]=base_dye.lerp(Color("398184"),.75*panel).lerp(dyes[4],.22*(1.-smoothstep(.005,.023,line)))
			if tag==11 and dye==1 and not bare:colors[i]=dyes[1]
		if tag in [1,2,3,7,9,13,14,15]:
			var jaw := 1.0-smoothstep(.04,.145,y)
			p.x *= 1+(.045 if not female else -.05)*jaw
			if tag==2 and dye==7:
				var flush := (1-smoothstep(.01,.053,absf(y-.066)))*smoothstep(.04,.077,absf(p.x))*smoothstep(.01,.08,p.z)
				colors[i] = colors[i].lerp(Color("ce795e") if race=="human" else dyes[8],flush*.16)
			if tag==14:
				colors[i] = colors[i].darkened(.32*smoothstep(eyes,eyes+.024,p.y))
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
			if race=="human" and "Hood" in worn:
				# Keep sideburns, fringe and braids. Tuck just the crown.
				var fold:=smoothstep(.137,.25,y)
				p.y=minf(base+.237,p.y)
				p.x=lerpf(p.x,clampf(p.x,-.119,.119),fold)
				p.z=lerpf(p.z,clampf(p.z,-.124,.126),fold)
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
		if tag==5 and race=="lepus":
			tail_ids.append(i)
		pos[i]=p
		uv[i]+=Vector2(dst%8-cell.x,7-floori(dst/8.0)-cell.y)/8.0
	arrays[Mesh.ARRAY_TEX_UV2]=tags
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_TEX_UV]=uv
	var anchors:={}
	if female and race=="human":
		preload("res://studio/runtime/portrait.gd").new().fit(arrays,body.skin,base,look,dyes,brow,lod)
	elif race=="draconid":
		tail_ids=preload("res://studio/runtime/drake.gd").new().fit(arrays,body.skin,base,look,dyes,brow,lod,female,anchors)
	var hip:=sk.get_bone_global_rest(sk.find_bone("hips")).origin.y
	if race=="draconid" or bare:
		var wrap:=preload("res://studio/runtime/wrap.gd").new()
		torso_ids.append_array(wrap.cut(arrays,body.skin,race,bare,worn,lod,female,dyes,hip,waist))
	var surface:=original.surface_get_material(0)
	preload("res://studio/runtime/paws.gd").new().fit(arrays,sk,body.skin,race,dyes,bare,worn,lod,female,cloth)
	if surface is BaseMaterial3D:
		surface=surface.duplicate()
		surface.vertex_color_use_as_albedo=true
		surface.vertex_color_is_srgb=true
		surface.roughness = .91
		surface.metallic_specular = .22
	var anchor := sk.get_bone_global_rest(sk.find_bone("tail")).origin if race=="lepus" else Vector3.ZERO
	var lining:=PackedInt32Array()
	var start:int=arrays[Mesh.ARRAY_VERTEX].size()
	if bare:
		# Cut once in the rest pose. The liner keeps the same weights and
		# responds to sliders without reallocating every UV and bone stream.
		lining=Layers.seams(arrays,hip,waist,female,Color("454058").lerp(dyes[1],.22),race=="draconid")
		torso_ids.append_array(PackedInt32Array(range(start,start+lining.size())))
	var morph := {"anchors":anchors,"arms":arms,"arm_start":arm_start,"exposed":bare and not under_plate,"lining":lining,"first":start,"cloth":cloth,"female":female,"arrays":arrays,"torso":torso_ids,"tail":tail_ids,"waist":waist,
		"anchor":anchor,"lepus":race=="lepus","material":surface,"under_plate":under_plate,
		"sternum":sternum}
	if visual.get("editing",false):
		body.set_meta("morph",morph)
	reshape(body,morph,fullness,visual.get("tail",1.0),visual.get("bust",.5),Contours.figure(visual))

# A drag only changes a few hundred vertices. Keep editor and field on the
# same path without another skeleton, material or full recolour per frame.
static func reshape(body: MeshInstance3D, base: Dictionary, fullness: float, width: float, bust: float, figure:=Vector3(.5,.5,.5)) -> void:
	var arrays: Array = base.arrays.duplicate()
	arrays[Mesh.ARRAY_NORMAL]=arrays[Mesh.ARRAY_NORMAL].duplicate()
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX].duplicate()
	for i: int in base.torso:
		pos[i] = Contours.silhouette(pos[i],base.waist,fullness,base.female,bust,base.sternum,base.under_plate,false,figure,base.exposed)
	for i in base.arms.size():
		pos[base.arm_start+i]+=base.arms[i]*(figure.x+fullness*.37)
	for i:int in base.anchors:
		var j:int=base.anchors[i]-base.arm_start
		if j>=0 and j<base.arms.size():
			pos[i]+=base.arms[j]*(figure.x+fullness*.37)
	var size := clampf(width,0.75,1.26)
	var anchor: Vector3 = base.anchor
	for i: int in base.tail:
		var p := pos[i]
		p.x *= size
		if base.lepus:
			p.y = anchor.y+(p.y-anchor.y)*size
			p.z = anchor.z+(p.z-anchor.z)*size
		pos[i] = p
	arrays[Mesh.ARRAY_VERTEX] = pos
	Contours.stitch_normals(arrays,base.cloth)
	if base.lining:
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		for i in base.lining.size():normals[base.first+i]=normals[base.lining[i]]
		arrays[Mesh.ARRAY_NORMAL]=normals
	var edited := ArrayMesh.new()
	edited.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	edited.surface_set_material(0,base.material)
	body.mesh = edited
