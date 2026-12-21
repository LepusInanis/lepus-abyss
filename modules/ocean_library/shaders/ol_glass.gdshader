// Shells' nacre, pearls, bottles, lantern glass, gems: glossy with a fresnel sheen.
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "ol_common.gdshaderinc"

uniform float glow_strength = 2.6;
uniform float sheen = 0.8;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = ol_albedo(COLOR.rgb);
	float g = 1.0 - COLOR.a;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 e = c * g * glow_strength + mix(c, vec3(1.0), 0.5) * f * sheen * 0.5;
	vec3 a = c;
	ol_underwater(wpos, a, e);
	ALBEDO = a;
	EMISSION = e;
	ROUGHNESS = 0.15;
	SPECULAR = 0.7;
}
