// Lepus: Abyss visual direction - shared material of all props, trees, buildings and creatures.
// COLOR.rgb albedo, COLOR.a baked AO, UV.x wind weight, UV.y emission mask (see VDMesh).
// Soft wrap lighting (diffuse_lambert_wrap) gives the painted, readable look; no textures.
shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_schlick_ggx;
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
uniform float vd_fade = 0.0;            // MeshInstance3D: a per-object copy (VDMaterials.copy_of); no per-instance
                                        // shader params: Compatibility has 4096 slots, 16 per instance

varying float v_fade;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = UV.x;
	if (w > 0.0 && wind_strength > 0.0) {
		float ph = TIME * wind_speed + wp.x * 0.35 + wp.z * 0.27;
		float s = sin(ph) * 0.7 + sin(ph * 2.3 + 1.7) * 0.3;
		vec3 off = vec3(wind_dir.x, 0.0, wind_dir.y) * s * wind_strength * w;
		off.y -= abs(s) * wind_strength * w * 0.25;
		VERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;
	}
	v_fade = vd_fade;
	if (use_custom_fade) {
		v_fade = max(v_fade, INSTANCE_CUSTOM.x);
	}
}

void fragment() {
	if (v_fade > 0.001 && v_fade >= vd_bayer(FRAGCOORD.xy)) {
		discard;
	}
	vec3 c = vd_albedo(vd_grade(COLOR.rgb, saturation, tint.rgb));
	float ao = mix(1.0, COLOR.a, ao_strength);
	ALBEDO = c * mix(1.0, ao, 0.6);
	AO = ao;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	RIM = rim;
	RIM_TINT = 0.5;
	EMISSION = vd_albedo(glow_color.rgb) * UV.y * glow_strength;
}
