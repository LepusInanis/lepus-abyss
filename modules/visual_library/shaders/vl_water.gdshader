// Lepus: Abyss visual library - stylised water, HIGH quality (transparent, depth based shore foam).
// Needs the depth texture: works on Forward+, Mobile and Compatibility (Godot >= 4.3).
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_lambert, specular_schlick_ggx;

#include "vl_water_common.gdshaderinc"

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float depth_distance = 2.2;
uniform float clarity : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	float raw = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 ndc = vec4(vec3(SCREEN_UV, raw) * 2.0 - 1.0, 1.0);
#else
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
#endif
	vec4 view = INV_PROJECTION_MATRIX * ndc;
	view.xyz /= view.w;
	float scene_z = -view.z;
	float water_z = -VERTEX.z;
	float d = clamp((scene_z - water_z) / depth_distance, 0.0, 1.0);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float foam;
	vec3 col = vl_water_color(v_wpos, d, fres, foam);
	ALBEDO = col;
	ROUGHNESS = mix(roughness, 0.9, foam);
	SPECULAR = 0.5 * sparkle;
	ALPHA = clamp(mix(1.0 - clarity, 1.0, d) + foam + fres * 0.3, 0.0, 1.0);
}
