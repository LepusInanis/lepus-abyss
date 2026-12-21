// Shared body of vl_foliage.gdshader and vl_leaf.gdshader (render modes differ only).
#include "vl_common.gdshaderinc"

uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 wind_dir = vec3(1.0, 0.0, 0.3);
uniform float wind_strength = 0.12;
uniform float wind_speed = 1.4;
uniform float flutter_strength = 0.03;
uniform float variation : hint_range(0.0, 0.5) = 0.10;
uniform float hue_variation : hint_range(0.0, 0.3) = 0.06;
uniform float detail_strength : hint_range(0.0, 1.0) = 0.14;
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
uniform float translucency : hint_range(0.0, 1.0) = 0.25;
uniform vec4 cover_color : source_color = vec4(0.95, 0.97, 1.0, 1.0);
uniform float cover_amount : hint_range(0.0, 1.0) = 0.0;
uniform float emission_strength = 0.0;

varying vec3 v_wpos;
varying vec3 v_wnormal;
varying float v_rand;

void vertex() {
	vec3 obj = MODEL_MATRIX[3].xyz;
	v_rand = vl_object_rand(MODEL_MATRIX);
	VERTEX += vl_wind_offset(VERTEX, obj, UV2.x, UV2.y, TIME, normalize(wind_dir), wind_strength, wind_speed, flutter_strength);
	v_wpos = VERTEX;
	v_wnormal = NORMAL;
}

void fragment() {
	vec3 base = vl_vertex_albedo(COLOR.rgb);
	// per-object hue / brightness shift keeps forests from looking cloned
	float r = v_rand - 0.5;
	base *= 1.0 + r * 2.0 * variation;
	base.r *= 1.0 + r * hue_variation * 2.0;
	base.b *= 1.0 - r * hue_variation;
	vec4 n = texture(noise_tex, vl_planar_uv(v_wpos, v_wnormal) * 0.55);
	base *= 1.0 + (n.a - 0.5) * 2.0 * detail_strength;
	float up = v_wnormal.y + (n.r - 0.5) * 0.4;
	float threshold = 1.0 - cover_amount * 1.05;
	float cover = smoothstep(threshold - 0.1, threshold + 0.1, up) * step(0.001, cover_amount) * COLOR.a;
	cover *= smoothstep(0.25, 0.5, n.g + cover_amount * 0.35); // patchy: some needles / leaves stay visible
	base = mix(base, cover_color.rgb, cover);
	ALBEDO = base;
	ROUGHNESS = roughness;
	SPECULAR = 0.25;
	// cheap fake translucency: leaves facing the camera get a little self light
	EMISSION = base * (translucency * 0.25 * (1.0 - cover)) + base * emission_strength;
}
