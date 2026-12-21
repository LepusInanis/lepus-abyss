// Still underground water (lakes, pools, puddles). Transparent, animated ripples, fresnel and
// optional glow (COLOR.a = 1 - glow, for bioluminescent lakes). COLOR.rgb = water colour.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, diffuse_lambert, specular_schlick_ggx;
#include "ul_common.gdshaderinc"

uniform float ripple = 0.35;
uniform float ripple_speed = 0.6;
uniform float glow_strength = 1.2;
uniform float alpha_base = 0.74;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float t = TIME * ripple_speed;
	float dx = sin(p.x * 3.1 + t * 2.0) * 0.5 + sin(p.x * 1.3 - p.y * 2.2 + t * 1.3) * 0.5;
	float dz = cos(p.y * 2.7 - t * 1.7) * 0.5 + cos(p.y * 1.1 + p.x * 1.9 + t) * 0.5;
	vec3 nw = normalize(vec3(dx * ripple * 0.25, 1.0, dz * ripple * 0.25));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	vec3 c = ul_albedo(COLOR.rgb);
	float g = 1.0 - COLOR.a;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(c * 0.45, c, fr);
	ROUGHNESS = 0.06;
	SPECULAR = 0.65;
	ALPHA = mix(alpha_base, 0.96, fr);
	float caustic = ul_fbm(p * 1.4 + vec2(t * 0.3, -t * 0.2));
	EMISSION = c * g * glow_strength * (0.55 + 0.9 * caustic);
}
