// Underground vegetation: caps, fronds, hanging vines and roots. Sways with distance from the
// origin (upward plants and hanging vines alike); bioluminescent parts pulse.
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "ul_common.gdshaderinc"

uniform float glow_strength = 2.6;
uniform float pulse = 0.35;
uniform float sway = 0.035;
uniform float sway_speed = 1.3;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = abs(VERTEX.y);
	float ph = MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.4;
	VERTEX.x += sin(TIME * sway_speed + ph + VERTEX.y * 1.5) * sway * h * h;
	VERTEX.z += cos(TIME * sway_speed * 0.8 + ph) * sway * 0.6 * h * h;
}

void fragment() {
	vec3 c = ul_albedo(COLOR.rgb);
	float g = 1.0 - COLOR.a;
	ALBEDO = c * (1.0 - g * 0.4);
	ROUGHNESS = 0.7;
	RIM = 0.35;
	RIM_TINT = 0.3;
	EMISSION = c * g * glow_strength * ul_pulse(wpos, pulse, 2.1);
}
