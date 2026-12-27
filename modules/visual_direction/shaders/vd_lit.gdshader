// Lepus: Abyss visual direction - shared material of all props, trees, buildings and creatures.
// COLOR.rgb albedo, COLOR.a baked AO, UV.x wind weight, UV.y emission mask (see VDMesh).
// Soft wrap lighting (diffuse_lambert_wrap) gives the painted, readable look; no textures.
shader_type spatial;
#ifdef FIELD_BLEND
// Keep depth ordering outside the sightline. Without the prepass an
// entire tree changes depth behaviour when the first leaf grazes the ray.
render_mode depth_prepass_alpha, cull_back, diffuse_lambert_wrap, specular_schlick_ggx;
#else
render_mode cull_back, diffuse_lambert_wrap, specular_schlick_ggx;
#endif
#include "res://modules/visual_direction/shaders/vd_common.gdshaderinc"

uniform float saturation = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float ao_strength : hint_range(0.0, 1.0) = 0.7;
uniform float roughness : hint_range(0.0, 1.0) = 0.85;
uniform float specular : hint_range(0.0, 1.0) = 0.2;
uniform float rim : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow_color : source_color = vec4(1.0, 0.6, 0.25, 1.0);
uniform float glow_strength = 0.0;
uniform float wind_strength = 0.06;
uniform vec2 wind_dir = vec2(0.8, 0.6);
uniform float wind_speed = 1.4;
uniform bool use_custom_fade = false;   // MultiMesh: INSTANCE_CUSTOM.x = fade
uniform float vd_fade = 0.0;   // occlusion amount of this object (per-object material copy; no
                               // per-instance shader uniforms: Compatibility has 4096 slots, 16 per instance)
uniform float vd_full = 0.0;   // hide everywhere (roof while the hero is inside)
uniform float vd_keep_y = -1000.0;   // set by VDOcclusion: walls keep their base while the hero is inside
uniform vec4 vd_hole = vec4(0.5, 0.5, 0.0, 0.0);   // set every frame by VDOcclusion

uniform sampler2D grove_strokes : filter_linear_mipmap, repeat_enable;
uniform bool on_tree = false;
varying vec3 branch;
varying float v_fade;
varying vec3 v_wp;

void vertex() {
	branch = VERTEX;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = UV.x;
	if (w > 0.0 && wind_strength > 0.0) {
		// same wave as vd_foliage, so branches (trunks material) and leaves move together
		float ph = TIME * wind_speed + wp.x * 0.45 + wp.z * 0.31;
		float s = sin(ph) * 0.65 + sin(ph * 2.7 + 0.9) * 0.35;
		vec3 off = vec3(wind_dir.x, 0.0, wind_dir.y) * s * wind_strength * w;
		VERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;
	}
	v_fade = vd_fade;
	v_wp = wp;
	if (use_custom_fade) {
		v_fade = max(v_fade, INSTANCE_CUSTOM.x);
	}
}

void fragment() {
	float rim_dark = 1.0;
#ifdef FIELD_BLEND
	float fade = field_transmission(vd_hole, SCREEN_UV, VIEWPORT_SIZE, -VERTEX.z);
	// Leave a readable root and a visual striking point under a cut crown.
	float stem = mix(.29, .10, smoothstep(1.35, 3.2, branch.y));
	ALPHA = mix(max(fade, stem), 1., (1. - smoothstep(.26, 1.33, branch.y)) * .82);
#else
	if (!IN_SHADOW_PASS && max(v_fade, vd_full) > 0.001) {
		float e = vd_cut(v_fade, vd_full, vd_hole, SCREEN_UV, VIEWPORT_SIZE, -VERTEX.z, v_wp, vd_keep_y, 0.0);
		if (e < 0.0) {
			discard;
		}
		rim_dark = vd_rim(e);
	}
#endif
	vec3 c = vd_albedo(vd_grade(COLOR.rgb, saturation, tint.rgb));
	if (on_tree) {
		vec2 uv = vec2(branch.x + .67 * branch.z, branch.y * .54);
		vec2 bark = texture(grove_strokes, uv).gb;
		float silver = smoothstep(.44, .75, COLOR.g);
		c *= 1. + mix(.63 * (bark.x - .45), 1.5 * (bark.y - .5), silver);
	}
	float ao = mix(1.0, COLOR.a, ao_strength);
	ALBEDO = c * mix(1.0, ao, 0.6) * rim_dark;
	AO = ao;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	RIM = rim;
	RIM_TINT = 0.5;
	EMISSION = vd_albedo(glow_color.rgb) * UV.y * glow_strength;
}
