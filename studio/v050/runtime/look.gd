extends RefCounted
## Edit a private skin once per appearance change, never the cached geometry.
const MOODS := {"cute":-1.0,"neutral":-0.5,"serious":0.0,"grim":0.4,"intimidating":0.82}
const COVER := {"human":[19,18,11,17,16],"lepus":[35,33,32,47,44,43],"draconid":[11,37,47,30,39,43]}
const EYES := {"human":[9,28,52,4,26],"lepus":[63,10,52,26,5],"draconid":[63,11,4,52,26]}
const HEIGHT := {"human":[0.90,1.10],"lepus":[0.90,1.08],"draconid":[0.94,1.10]}

static func option(look: Dictionary,key: String,values: Array) -> int:
	return values[clampi(int(look.get(key,0)),0,values.size()-1)]

static func apply(actor: Node3D,look: Dictionary,visual: Dictionary) -> void:
	var race: String=look.race
	var bounds: Array=HEIGHT[race]
	actor.scale=Vector3.ONE*clampf(float(look.get("height",1)),bounds[0],bounds[1])
	var fullness:=clampf(float(look.get("build",0.5)),0.2 if race=="draconid" else 0.0,1.0)-0.5
	var face:=clampi(int(look.get("face",0)),0,2)
	var brow: float=MOODS.get(visual.get("mood","serious"),0.0)
	var body:=actor.find_child("Body",true,false) as MeshInstance3D
	var original:=body.mesh as ArrayMesh
	var arrays:=original.surface_get_arrays(0)
	var pos: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var tags: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var colors:=PackedColorArray()
	colors.resize(pos.size())
	colors.fill(Color.WHITE)
	var shell:={}
	# Atlas lookup must be constant per UV island. Identify the main skull by
	# its rear pole, then flood only matching faces, keeping the muzzle ivory.
	if race=="lepus":
		var edges:={}
		var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		for j in range(0,indices.size(),3):
			var u:=indices[j]
			if roundi(tags[u].x*16)!=2:continue
			for l in 3:
				var key:=indices[j+l]
				if not edges.has(key):edges[key]=[]
				edges[key].append(indices[j+(l+1)%3])
		var queue: Array=[]
		for u in edges:
			if pos[u].z<0:queue.append(u)
		while queue:
			var u: int=queue.pop_back()
			if shell.has(u):continue
			shell[u]=true
			queue.append_array(edges[u])
	var sk:=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var base:=sk.get_bone_global_rest(sk.find_bone("head")).origin.y
	var waist:=lerpf(sk.get_bone_global_rest(sk.find_bone("hips")).origin.y,sk.get_bone_global_rest(sk.find_bone("chest")).origin.y,.64)
	var eyes:=base+(.108 if race=="human" else .132)
	var hair:=clampi(int(look.get("hair",0)),0,3)
	var marking:=clampi(int(look.get("markings",0)),0,3)
	for i in pos.size():
		var p:=pos[i]
		var tag:=roundi(tags[i].x*16)
		var cell:=Vector2i((uv[i]*8).floor())
		var tile:=cell.x+8*(7-cell.y)
		var dst:=tile
		var y:=p.y-base
		if tag in [8,12]:
			var f:=maxf(0,1-absf(p.y-waist)/.21)
			p.x*=1+.19*fullness*f
			p.z*=1+.13*fullness*f
		if tag==13:
			p.y+=brow*(absf(p.x)-(.05 if race=="human" else .073))*.36
		if tag in [1,14]:
			p.y=eyes+(p.y-eyes)*(1-.19*brow)
			if tag==14 and look.has("eyes"):
				dst=option(look,"eyes",EYES[race])
		if tag==2:
			var weight:=clampf((.11-y)/.09,0,1)
			p.x*=1+weight*[0.0,-.104,.097][face]
			p.z*=1+weight*[0.0,.079,-.092][face]
		if tag in [2,4,5,9,10] and look.has("covering"):
			if (race=="human" and tile==18) or (race=="lepus" and (tile==33 or (tile==35 and (tag in [4,9] or shell.has(i))))) or (race=="draconid" and tile in [36,37]):
				dst=option(look,"covering",COVER[race])
		if tag==2 and marking>0 and absf(p.x)>.067 and y>.045 and y<.098 and p.z>0:
			if marking==1 or (marking==2 and p.x>0) or (marking==3 and int(y*190)%2==0):
				colors[i]=Color(.52,.37,.31) if marking==1 else Color(.85,.66,.48)
		if tag in [3,7,9]:
			if tile in [20,21,10] and look.has("hair_color"):
				dst=option(look,"hair_color",[14,20,11,10,47,35])
			if tag!=7:
				p.y=base+.14+(y-.14)*[1.0,1.19,.96,.90][hair]
				if hair==2:p.z-=maxf(0,y-.143)*.42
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
		if tag==6:p.z*=[1.0,1.21,.73][clampi(int(look.get("crest",0)),0,2)]
		if tag==5:p.x*=clampf(visual.get("tail",1.0),.75,1.26)
		if tag in [10,11] and tile in [25,3,22] and look.has("outfit"):
			dst=option(look,"outfit",[25,3,9,24])
		pos[i]=p
		uv[i]+=Vector2(dst%8-cell.x,7-floori(dst/8.0)-cell.y)/8.0
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_TEX_UV]=uv
	var edited:=ArrayMesh.new()
	edited.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var surface:=original.surface_get_material(0)
	if marking!=0 and surface is BaseMaterial3D:
		surface=surface.duplicate()
		surface.vertex_color_use_as_albedo=true
	edited.surface_set_material(0,surface)
	body.mesh=edited
