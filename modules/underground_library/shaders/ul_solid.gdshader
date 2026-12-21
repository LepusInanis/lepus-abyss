// Rock, earth, wood, metal, carved stone. COLOR.rgb = albedo (sRGB), COLOR.a = 1 - glow.
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "ul_common.gdshaderinc"

uniform float glow_strength = 2.4;
uniform float pulse = 0.22;
uniform float roughness_base : hint_range(0.0, 1.0) = 0.86;
uniform float rim_amount : hint_range(0.0, 1.0) = 0.22;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = ul_albedo(COLOR.rgb);
	float g = 1.0 - COLOR.a;
	ALBEDO = c * (1.0 - g * 0.5);
	ROUGHNESS = roughness_base;
	RIM = rim_amount;
	RIM_TINT = 0.6;
	EMISSION = c * g * glow_strength * ul_pulse(wpos, pulse, 1.6);
}
