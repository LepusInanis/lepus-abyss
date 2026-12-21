// Lepus: Abyss visual library - grass blades, reeds and flowers stems (meant for MultiMesh).
// Wind + optional player push + distance shrink (no popping when the grass ring ends).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert_wrap, specular_disabled, world_vertex_coords;

#include "vl_common.gdshaderinc"

uniform vec3 wind_dir = vec3(1.0, 0.0, 0.3);
uniform float wind_strength = 0.10;
uniform float wind_speed = 1.6;
uniform float flutter_strength = 0.04;
uniform float variation : hint_range(0.0, 0.5) = 0.12;
uniform float normal_up : hint_range(0.0, 1.0) = 0.75;
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
// xyz = world position, w = radius (0 disables)
uniform vec4 interactor = vec4(0.0, 0.0, 0.0, 0.0);
// xyz = fade centre (usually the camera focus), w unused. fade_end <= 0 disables shrinking.
uniform vec3 fade_center = vec3(0.0);
uniform float fade_start = 25.0;
uniform float fade_end = 0.0;
uniform vec4 cover_color : source_color = vec4(0.95, 0.97, 1.0, 1.0);
uniform float cover_amount : hint_range(0.0, 1.0) = 0.0;

varying float v_rand;
varying float v_h;

void vertex() {
	vec3 obj = MODEL_MATRIX[3].xyz;
	v_rand = vl_object_rand(MODEL_MATRIX);
	float h = max(VERTEX.y - obj.y, 0.0);
	v_h = UV2.x;
	VERTEX += vl_wind_offset(VERTEX, obj, UV2.x, UV2.y, TIME, normalize(wind_dir), wind_strength, wind_speed, flutter_strength);
	if (interactor.w > 0.0) {
		vec3 d = VERTEX - interactor.xyz;
		d.y = 0.0;
		float dist = length(d);
		float push = (1.0 - smoothstep(0.0, interactor.w, dist)) * UV2.x;
		VERTEX += normalize(d + vec3(0.001, 0.0, 0.0)) * push * 0.35;
		VERTEX.y -= push * h * 0.5;
	}
	if (fade_end > 0.0) {
		float dist = length((obj - fade_center).xz);
		float s = 1.0 - smoothstep(fade_start, fade_end, dist);
		VERTEX = mix(obj, VERTEX, s);
	}
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), normal_up));
}

void fragment() {
	vec3 base = vl_vertex_albedo(COLOR.rgb) * (1.0 + (v_rand - 0.5) * 2.0 * variation);
	base = mix(base, cover_color.rgb, smoothstep(0.2, 1.0, v_h) * cover_amount * COLOR.a);
	ALBEDO = base;
	ROUGHNESS = roughness;
	// tips catch a bit more light
	EMISSION = base * 0.08 * v_h;
}
