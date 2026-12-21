// Crystals, gems, ice. Opaque (no sorting cost), glossy, fresnel edge light + inner glow.
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "ul_common.gdshaderinc"

uniform float glow_strength = 2.6;
uniform float edge_glow = 0.9;
uniform float pulse = 0.3;
uniform float roughness_base : hint_range(0.0, 1.0) = 0.12;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = ul_albedo(COLOR.rgb);
	float g = 1.0 - COLOR.a;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * 0.75;
	ROUGHNESS = roughness_base;
	SPECULAR = 0.8;
	float p = ul_pulse(wpos, pulse, 1.1);
	EMISSION = c * (g * glow_strength * p + fr * edge_glow * (0.35 + g));
}
