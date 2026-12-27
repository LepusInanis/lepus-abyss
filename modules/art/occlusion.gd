extends RefCounted

# Camera-space distances are metres in the orthographic field camera.
# Screen-anchored ordered coverage works in Compatibility without per-instance
# uniforms, alpha sorting, frame-dependent noise or edits to provider resources.
const MASK := """
	if (!field_inside && INV_VIEW_MATRIX[2].y > 0.4) {
		vec2 offset = VERTEX.xy;
		offset.y -= clamp(offset.y, -0.25, 0.63);
		float front = smoothstep(0.02, 0.35, VERTEX.z + FIELD_EYE - (INV_VIEW_MATRIX[2].y / max(length(INV_VIEW_MATRIX[2].xz),0.1)) * VERTEX.y);
		float visibility_cut = (1.0 - smoothstep(0.32, 0.87, length(offset))) * front * 0.94;
#ifdef FIELD_ROOF
		vec2 hero_xz = INV_VIEW_MATRIX[3].xz - INV_VIEW_MATRIX[2].xz * FIELD_EYE;
		vec2 tile = abs(MODEL_MATRIX[3].xz - hero_xz);
		visibility_cut = max(visibility_cut, 1.0 - smoothstep(0.98, 1.42, max(tile.x, tile.y)));
#endif
		if (visibility_cut > 0.0) {
			ivec2 p = ivec2(FRAGCOORD.xy) % 4;
			int lo = ((p.x ^ p.y) & 1) * 2 + (p.y & 1);
			int hi = ((p.x ^ p.y) & 2) + ((p.y & 2) >> 1);
			if (visibility_cut * 16.0 > float(lo * 4 + hi) + 0.5) { discard; }
		}
	}
"""
const SIMPLE := """shader_type spatial;
render_mode cull_disabled;
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
"""
const DIR := "res://modules/visual_library/shaders/"
var materials := [{},{},{}]
var inside := false

func set_inside(value: bool) -> void:
	inside = value
	for material: ShaderMaterial in materials[2].values():
		material.set_shader_parameter("field_inside",inside)

var shaders := {}

func variant_for(base: Material, roof: bool, building: bool=false) -> Material:
	var cache: Dictionary = materials[2 if building and not roof else int(roof)]
	if cache.has(base):
		return cache[base]
	var code := SIMPLE
	var name := "simple"
	var result := ShaderMaterial.new()
	if base is ShaderMaterial:
		if not base.shader:
			return base
		name = base.shader.resource_path.get_file()
		if name not in ["vl_prop.gdshader","vl_foliage.gdshader","vl_leaf.gdshader"]:
			return base
		code = base.shader.code
		result = base.duplicate()
	elif not base is StandardMaterial3D or not base.vertex_color_use_as_albedo:
		return base
	var key := name+str(roof)
	if not shaders.has(key):
		var foliage := '#include "vl_foliage_common.gdshaderinc"'
		if code.contains(foliage):
			var include_source: ShaderInclude = load(DIR+"vl_foliage_common.gdshaderinc")
			code = code.replace(foliage,include_source.code)
		code = code.replace('#include "vl_common.gdshaderinc"', '#include "'+DIR+'vl_common.gdshaderinc"')
		var entry := "void fragment() {"
		if not code.contains(entry):
			return base
		var shader := Shader.new()
		shader.code = ("#define FIELD_ROOF\n" if roof else "")+code.replace(entry,"uniform bool field_inside = false;\n"+entry+MASK.replace("FIELD_EYE", "%.2f" % preload("res://modules/world/view_depth.gd").EYE))
		shaders[key] = shader
	result.shader = shaders[key]
	result.set_shader_parameter("field_inside",inside and building and not roof)
	cache[base] = result
	return result

func bind(root: Node3D, roof: bool=false, building: bool=false) -> void:
	if root.has_method("bind_field_occlusion"):
		root.call("bind_field_occlusion",roof)
		return
	var parts := root.find_children("*","MeshInstance3D",true,false)
	if root is MeshInstance3D:
		parts.append(root)
	for part: MeshInstance3D in parts:
		if part.material_override:
			part.material_override = variant_for(part.material_override,roof,building)
		elif part.mesh:
			for i in part.mesh.get_surface_count():
				var base := part.get_active_material(i)
				if base:
					part.set_surface_override_material(i,variant_for(base,roof,building))
