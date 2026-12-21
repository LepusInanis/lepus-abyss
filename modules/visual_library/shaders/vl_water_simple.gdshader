// Lepus: Abyss visual library - stylised water, LOW/MEDIUM quality.
// Opaque, no depth or screen texture reads. Shore depth comes from vertex colour R
// (0 = shore, 1 = deep) if the world generator bakes it; otherwise the whole surface uses `default_depth`.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

#include "vl_water_common.gdshaderinc"

uniform float default_depth : hint_range(0.0, 1.0) = 0.6;
uniform bool use_vertex_depth = false;

void fragment() {
	float d = use_vertex_depth ? COLOR.r : default_depth;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float foam;
	ALBEDO = vl_water_color(v_wpos, d, fres, foam);
	ROUGHNESS = mix(roughness, 0.9, foam);
	SPECULAR = 0.5 * sparkle;
}
