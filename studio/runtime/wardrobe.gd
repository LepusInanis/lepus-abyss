extends RefCounted
## Batch once when worn slots change. Reuse the same inverse bind matrices.
static func combine(model: Node3D, race: String="") -> void:
	var visible_parts: Array[MeshInstance3D]=[]
	for child in model.find_children("*","MeshInstance3D",true,false):
		var ob:=child as MeshInstance3D
		if ob.name=="Body":continue
		if ob.visible:
			var pattern:String=model.get_meta("pattern_"+str(ob.name),"")
			if ob.name in ["Hood","Greaves"]:
				var lod:=model.scene_file_path.get_basename().rsplit("_",true,1)[-1].to_int()
				var sk:=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
				preload("res://studio/runtime/habits.gd").new().fit(ob,sk,race,pattern,lod)
			else:refit(ob,race,pattern)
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
static func refit(ob: MeshInstance3D, race: String, pattern: String) -> void:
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
				"Plate","Cuirass","Mail":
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
				"Cloak":
					# A swallow-tail hem instead of draping across the tail.
					var cut:=1.-smoothstep(.095,.262,absf(p.x))
					p.y+=pow(1.-t,1.24)*(.21+cut*.29)
					p.z+=.052*(1.-t)
		elif race=="lepus":
			if ob.name in ["Cloak","Mail","Field","Frame"]:
				p.y+=.091*center*pow(1.-t,2.)
				p.z-=.026*center
		# Pattern alterations keep the original atlas cells for bindings.
		match str(ob.name):
			"Cloak":
				p.y+=.05*(.5+.5*cos(p.x*30.))*pow(1.-t,4.)
				if pattern=="armor.mantle":
					p.z-=.04*t
					p.x*=1.08+.056*(1.-t)
					cell=58 if t>.79 or t<.14 else 24
			"Field","Frame","Satchel","Pouch","Creel":
				p.x*=.93+.135*t
				p.z+=signf(p.z)*.012*sin(t*PI)
				if ob.name in ["Field","Frame"]:
					p.z-=.042*smoothstep(.14,.41,-p.z)
					p.y-=.052*t*t
			"Bracers":
				if pattern=="armor.gauntlets":
					cell=30 if tile!=6 else 31
				elif pattern=="armor.gloves":
					cell=8 if t<.14 or t>.82 else 6
				else:cell=9 if tile==6 else 7
			"Pauldrons":
				if pattern in ["armor.sash","armor.strap"]:
					var sling:=pattern=="armor.strap"
					var lateral:=p.x-(bounds.get_center().x+signf(p.x)*bounds.size.x*.31)
					p.x-=lateral*(.44 if sling else .23)
					p.z*=.73 if sling else .87
					p.y+=.018-(t-.53)*bounds.size.y*(.57 if sling else .35)
					cell=9 if tile==9 else (8 if sling else 24)
				else:
					p.y+=.016*smoothstep(.22,.38,absf(p.x))*t
					cell=8 if tile==30 else tile
			"Cuirass":
				if pattern=="armor.gambeson":
					p.y-=.113*(1.-smoothstep(.0,.4,t))*(1.-.55*center)
					p.z+=.009*facing*cos(p.x*65.)
					cell=56 if t>.14 else 58
				elif pattern=="armor.apron":
					var skirt:=1.-smoothstep(.0,.37,t)
					p.y-=skirt*facing*(.162+.069*center)
					p.z+=skirt*facing*.054
					cell=6 if tile in [6,7,3] else (9 if tile==9 else 8)
			"Mail":
				p.y-=.068*pow(1.-t,3.)*absf(sin(p.x*48.))
				p.z+=.012*facing
			"Plate":
				if pattern=="armor.aegis":
					p.y-=.043*(1.-t)*center
					p.z+=.027*facing*center
					cell=31 if tile==28 else (30 if tile==31 else (29 if tile in [3,6] else tile))
				p.z+=.016*center*facing
				p.y-=.026*absf(sin(p.x*47.))*(1.-t)
		uv[i]+=Vector2(cell%8-tile%8,floorf(tile/8.)-floorf(cell/8.))/8.
		points[i]=p
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=uv
	var shaped:=ArrayMesh.new()
	shaped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	shaped.surface_set_material(0,ob.mesh.surface_get_material(0))
	ob.mesh=shaped
