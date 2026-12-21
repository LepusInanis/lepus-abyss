// Rock, sand, wood, metal, terrain. COLOR.rgb = albedo (sRGB), COLOR.a = 1 - glow.
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "ol_common.gdshaderinc"

uniform float glow_strength = 2.2;
uniform float roughness_base : hint_range(0.0, 1.0) = 0.85;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = ol_albedo(COLOR.rgb);
	float g = 1.0 - COLOR.a;
	vec3 e = c * g * glow_strength;
	vec3 a = c * (1.0 - g * 0.5);
	ol_underwater(wpos, a, e);
	ALBEDO = a;
	EMISSION = e;
	ROUGHNESS = roughness_base;
	RIM = 0.18;
	RIM_TINT = 0.6;
}
