extends RefCounted
## Batch once when worn slots change. Reuse the same inverse bind matrices.
static func combine(model: Node3D, race: String="") -> void:
	var visible_parts: Array[MeshInstance3D]=[]
	for child in model.find_children("*","MeshInstance3D",true,false):
		var ob:=child as MeshInstance3D
		if ob.name=="Body":continue
		if ob.visible:
			if ob.name in ["Boots","Cuirass"]:
				refit(ob,race)
			visible_parts.append(ob)
		else:
			ob.free()
	if visible_parts.size()<2:return
	var first:=visible_parts.front() as MeshInstance3D
	var builder:=SurfaceTool.new()
	for part in visible_parts:
		if first.skin!=part.skin or first.transform!=part.transform:return
		builder.append_from(part.mesh,0,Transform3D.IDENTITY)
	var combined:=builder.commit()
	combined.surface_set_material(0,first.mesh.surface_get_material(0))
	first.mesh=combined
	first.name="Worn"
	for i in range(1,visible_parts.size()):visible_parts[i].free()

# C03 caps use identical leather on the entire foot. Taper the toe, form
# a low welt and continue it behind the heel. The breastplate has a dropped
# point, a narrower waist and a contrasting lapped edge on the centre panel.
static func refit(ob: MeshInstance3D, race: String) -> void:
	var arrays := ob.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bounds:=ob.mesh.get_aabb()
	var length:float={"human":1.,"lepus":1.31,"draconid":1.16}[race]
	var sk := ob.get_node(ob.skeleton) as Skeleton3D
	var axis := absf(sk.get_bone_global_rest(sk.find_bone("foot_l")).origin.x)
	for i in points.size():
		var p:=points[i]
		var t := (p.y-bounds.position.y)/bounds.size.y
		var tile := floori(uv[i].x*8)+8*(7-floori(uv[i].y*8))
		if ob.name=="Boots":
			var toe:=smoothstep(.34,1.,p.z/bounds.end.z)
			var x:=signf(p.x)*axis
			var side:=smoothstep(.035,.104,absf(p.x-x))
			p.x=lerpf(x,p.x,1.-.15*toe-.05*t+.025*(1.-t))
			p.z-=.03*toe*side
			p.z*=length if p.z>0 else 2.4
			uv[i]+=Vector2(-5.,2.)/8.
			p.y+=.026*t*(1.-toe)-.024*(1.-t)+.012*toe*toe-.01*side*t
		else:
			var center:=1.-smoothstep(.0,.16,absf(p.x))
			var facing:=smoothstep(.0,.08,p.z)
			p.y-=.032*center*facing*(1.-smoothstep(.0,.37,t))
			p.x*=1.-.056*(1.-smoothstep(0.,.5,t))
			p.z+=.014*center*facing*smoothstep(.0,.38,t)
			if tile==6:
				uv[i]+=Vector2(-6.,-1.)/8.
		points[i]=p
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=uv
	var shaped:=ArrayMesh.new()
	shaped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	shaped.surface_set_material(0,ob.mesh.surface_get_material(0))
	ob.mesh=shaped
