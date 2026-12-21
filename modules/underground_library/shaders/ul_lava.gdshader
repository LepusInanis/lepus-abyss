// Molten rock: flowing crust over glowing magma (pools, rivers, falls, cracks). COLOR.rgb = magma.
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "ul_common.gdshaderinc"

uniform float glow_strength = 3.2;
uniform float flow_speed = 0.12;
uniform float crust = 0.52;
uniform vec4 crust_color : source_color = vec4(0.10, 0.06, 0.05, 1.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 m = ul_albedo(COLOR.rgb);
	vec2 q = vec2(wpos.x + wpos.y * 0.3, wpos.z - wpos.y * 1.5) * 0.9;
	float t = TIME * flow_speed;
	float n = ul_fbm(q + vec2(t, t * 0.6));
	float n2 = ul_fbm(q * 2.3 - vec2(t * 1.6, -t));
	float k = smoothstep(crust - 0.08, crust + 0.08, n * 0.7 + n2 * 0.45);
	vec3 cc = ul_albedo(crust_color.rgb);
	ALBEDO = mix(m * 0.35, cc, k);
	ROUGHNESS = mix(0.4, 0.95, k);
	float heat = (1.0 - k) * (0.75 + 0.25 * sin(TIME * 2.0 + n * 12.0));
	EMISSION = m * glow_strength * heat + m * 0.25 * (1.0 - COLOR.a);
}
