extends RefCounted
## Batch once when worn slots change. Reuse the same inverse bind matrices.
static func combine(model: Node3D, race: String="") -> void:
	var visible_parts: Array[MeshInstance3D]=[]
	for child in model.find_children("*","MeshInstance3D",true,false):
		var ob:=child as MeshInstance3D
		if ob.name=="Body":continue
		if ob.visible:
			if ob.name=="Cuirass" or (race=="draconid" and ob.name in ["Hood","Plate","Pauldrons","Greaves","Cloak"]):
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

# A dropped point on the leather breastplate. Boots are now part of the
# continuous leg surface. Drake equipment clears the keel, horns and tail.
static func refit(ob: MeshInstance3D, race: String) -> void:
	var arrays := ob.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bounds:=ob.mesh.get_aabb()
	for i in points.size():
		var p:=points[i]
		var t := (p.y-bounds.position.y)/bounds.size.y
		var tile := floori(uv[i].x*8)+8*(7-floori(uv[i].y*8))
		var cell:=tile
		var center:=1.-smoothstep(.0,.16,absf(p.x))
		var facing:=smoothstep(.0,.08,p.z)
		if ob.name=="Cuirass":
			p.y-=.032*center*facing*(1.-smoothstep(.0,.37,t))
			p.x*=1.-.056*(1.-smoothstep(0.,.5,t))
			p.z+=.014*center*facing*smoothstep(.0,.38,t)
			if tile==6:cell=7
		if race=="draconid":
			match String(ob.name):
				"Plate","Cuirass":
					# Flared rib cage, turned-back neck lip and a pointed
					# ventral rib. Apply to the trim and its seat together.
					var breast:=smoothstep(1.17,1.42,p.y)
					var low:=1.-smoothstep(1.12,1.35,p.y)
					var vent:=smoothstep(.06,.14,-p.z)
					p.x*=1.+.056*breast-.035*low
					p.y+=.064*low*vent+.019*breast*(1.-center)
					p.z+=.023*center*facing*breast+.034*low*vent
					if tile==28:cell=30
					if tile==29:cell=31
				"Pauldrons":
					# Swept rear peak, shallow articulated lower flange.
					var edge:=smoothstep(.23,.43,absf(p.x))
					var ridge:=smoothstep(.25,.95,t)*edge
					p.y+=.088*ridge+.028*edge-.025*center
					p.z-=.065*ridge
					p.x+=signf(p.x)*.048*ridge
					if tile==30:cell=31
				"Hood":
					# Fold the hood into a cowl at the base of the skull.
					# Neither lateral fins nor the horn arc pass through it.
					p.y=1.531+.123*t
					p.x*=.88
					p.z=p.z*.82-.008
				"Cloak":
					# A swallow-tail hem instead of draping across the tail.
					var cut:=1.-smoothstep(.095,.262,absf(p.x))
					p.y+=pow(1.-t,1.24)*(.21+cut*.29)
					p.z+=.052*(1.-t)
				"Greaves":
					p.z-=.025*(1.-t)
					if tile==28:cell=31
		uv[i]+=Vector2(cell%8-tile%8,floorf(tile/8.)-floorf(cell/8.))/8.
		points[i]=p
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=uv
	var shaped:=ArrayMesh.new()
	shaped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	shaped.surface_set_material(0,ob.mesh.surface_get_material(0))
	ob.mesh=shaped
