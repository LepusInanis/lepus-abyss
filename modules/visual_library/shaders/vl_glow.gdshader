// Lepus: Abyss visual library - emissive accents (crystals, glow mushrooms, lantern glass, embers).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert_wrap, specular_schlick_ggx;

#include "vl_common.gdshaderinc"

uniform float emission_strength = 1.6;
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.25;
uniform float pulse_speed = 1.3;
uniform float roughness : hint_range(0.0, 1.0) = 0.25;
uniform float fresnel_boost = 0.8;

varying float v_rand;

void vertex() {
	v_rand = vl_object_rand(MODEL_MATRIX);
}

void fragment() {
	float pulse = 1.0 - pulse_amount * (0.5 + 0.5 * sin(TIME * pulse_speed + v_rand * 6.2831));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = vl_vertex_albedo(COLOR.rgb) * 0.55;
	ROUGHNESS = roughness;
	SPECULAR = 0.6;
	EMISSION = vl_vertex_albedo(COLOR.rgb) * emission_strength * pulse * (0.7 + fres * fresnel_boost);
}
