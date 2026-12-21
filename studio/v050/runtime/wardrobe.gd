extends RefCounted
## Batch once when worn slots change. Reuse the same inverse bind matrices.
static func combine(model: Node3D) -> void:
	var visible_parts: Array[MeshInstance3D]=[]
	for child in model.find_children("*","MeshInstance3D",true,false):
		var ob:=child as MeshInstance3D
		if ob.name=="Body":continue
		if ob.visible:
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
