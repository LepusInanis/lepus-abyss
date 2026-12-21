// Lepus: Abyss visual direction - ground. Vertex colours carry the painted splat (grass, path,
// soil, sand, rock, moss); a small tiling noise texture adds soft world-space variation
// (detail_strength = 0 on LOW, so the texture lookup is skipped).
shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;
#include "res://modules/visual_direction/shaders/vd_common.gdshaderinc"

uniform float saturation = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform float detail_strength = 0.18;
uniform float detail_scale = 0.11;
uniform float ao_strength = 0.8;

varying vec3 v_wp;

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = vd_grade(COLOR.rgb, saturation, tint.rgb);
	if (detail_strength > 0.0) {
		float n = texture(detail, v_wp.xz * detail_scale).r;
		float n2 = texture(detail, v_wp.xz * detail_scale * 3.7 + vec2(0.37, 0.11)).r;
		c *= 1.0 + (n - 0.5) * detail_strength * 1.6 + (n2 - 0.5) * detail_strength * 0.8;
	}
	float ao = mix(1.0, COLOR.a, ao_strength);
	ALBEDO = vd_albedo(c) * mix(1.0, ao, 0.6);
	AO = ao;
	ROUGHNESS = 1.0;
}
