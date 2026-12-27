extends RefCounted

# A single reusable colour pass on an intersected actor. Only the original
# draws into shadow maps. Never replace the collision, attachments or lights.
static func set_cut(part:MeshInstance3D,cut:bool,paint:Material,normal:int)->void:
	var proxy:=part.get_node_or_null("Sightline") as MeshInstance3D
	if cut and not proxy:
		proxy=MeshInstance3D.new()
		proxy.name="Sightline"
		proxy.mesh=part.mesh
		proxy.material_override=paint
		proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.add_child(proxy)
	if proxy:proxy.visible=cut
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if cut else normal
