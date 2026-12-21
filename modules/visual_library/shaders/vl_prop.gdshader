// Lepus: Abyss visual library - solid props (wood, stone, bark, rocks, building pieces, metal).
// Vertex colour albedo + cheap world-space detail noise + moss/snow/sand cover on top faces.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert_wrap, specular_schlick_ggx;

#include "vl_common.gdshaderinc"

uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float roughness : hint_range(0.0, 1.0) = 0.85;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float specular : hint_range(0.0, 1.0) = 0.35;
uniform float detail_strength : hint_range(0.0, 1.0) = 0.18;
uniform float detail_scale = 0.45;
uniform float variation : hint_range(0.0, 0.5) = 0.08;
// Natural cover (moss / sand dust) only touches vertices with COLOR.a ~ 1 (rocks, logs...).
uniform vec4 cover_color : source_color = vec4(0.27, 0.42, 0.16, 1.0);
uniform float cover_amount : hint_range(0.0, 1.0) = 0.3;
uniform float cover_softness : hint_range(0.01, 0.5) = 0.12;
// Snow touches natural AND man-made vertices (COLOR.a >= 0.5): buildings get snowed in too.
uniform vec4 snow_color : source_color = vec4(0.94, 0.96, 1.0, 1.0);
uniform float snow_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float emission_strength = 0.0;

varying vec3 v_wpos;
varying vec3 v_wnormal;
varying float v_rand;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_rand = vl_object_rand(MODEL_MATRIX);
}

void fragment() {
	vec3 base = vl_vertex_albedo(COLOR.rgb);
	base *= 1.0 + (v_rand - 0.5) * 2.0 * variation;
	vec2 puv = vl_planar_uv(v_wpos, v_wnormal) * detail_scale;
	vec4 n = texture(noise_tex, puv);
	float detail = mix(n.g, n.r, 0.5);
	base *= 1.0 + (detail - 0.5) * 2.0 * detail_strength;
	// cover on upward faces, broken up by noise so it never looks like a flat cap
	float up = v_wnormal.y + (n.r - 0.5) * 0.6;
	float natural = step(0.75, COLOR.a);
	float threshold = 1.0 - cover_amount * 0.85;
	float cover = smoothstep(threshold - cover_softness, threshold + cover_softness, up) * natural * step(0.001, cover_amount);
	cover *= smoothstep(0.25, 0.55, n.a + cover_amount * 0.4);
	base = mix(base, cover_color.rgb * (0.85 + n.g * 0.3), cover);
	float snow_t = 1.0 - snow_amount * 0.95;
	float snow = smoothstep(snow_t - 0.08, snow_t + 0.08, up) * step(0.25, COLOR.a) * step(0.001, snow_amount);
	snow *= smoothstep(0.2, 0.45, n.a + snow_amount * 0.6);
	base = mix(base, snow_color.rgb * (0.92 + n.g * 0.1), snow);
	cover = max(cover, snow);
	base *= 1.0 - wetness * 0.35 * (1.0 - cover);
	ALBEDO = base;
	ROUGHNESS = mix(roughness, 0.3, wetness) * (0.9 + detail * 0.2);
	METALLIC = metallic * (1.0 - cover);
	SPECULAR = specular;
	if (emission_strength > 0.0) {
		EMISSION = base * emission_strength;
	}
}
