// Lepus: Abyss visual direction - lake water. UV.x = depth (0 shore .. 1 deep), UV.y = distance
// to the shore in metres (foam band). No screen / depth texture reads (Compatibility friendly).
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, diffuse_lambert, specular_schlick_ggx;
#include "res://modules/visual_direction/shaders/vd_common.gdshaderinc"

uniform vec4 shallow : source_color = vec4(0.36, 0.72, 0.70, 1.0);
uniform vec4 deep : source_color = vec4(0.07, 0.27, 0.40, 1.0);
uniform vec4 foam : source_color = vec4(0.95, 0.97, 0.95, 1.0);
uniform vec4 glow_color : source_color = vec4(0.6, 0.35, 1.0, 1.0);
uniform float glow_amount = 0.0;          // Abyss: violet glow in the deep
uniform float clarity = 0.65;            // shallow transparency
uniform float wave_detail = 1.0;         // 0 on LOW (flat normal, no foam animation)
uniform float foam_width = 0.9;

varying vec2 v_uv;
varying vec3 v_wp;

void vertex() {
	v_uv = UV;
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(TIME * 1.1 + v_wp.x * 0.6) * 0.02 + sin(TIME * 0.8 + v_wp.z * 0.7) * 0.015) * wave_detail;
}

void fragment() {
	float d = clamp(v_uv.x, 0.0, 1.0);
	vec3 c = mix(vd_albedo(shallow.rgb), vd_albedo(deep.rgb), smoothstep(0.0, 1.0, d));
	float a = mix(1.0 - clarity, 0.96, smoothstep(0.0, 0.55, d));
	if (wave_detail > 0.0) {
		vec2 p = v_wp.xz;
		float t = TIME;
		vec2 g = vec2(cos(p.x * 1.3 + t * 1.2) + 0.6 * cos(p.x * 2.9 - p.y * 1.7 + t * 1.7),
			cos(p.y * 1.5 + t * 1.0) + 0.6 * cos(p.y * 3.1 + p.x * 1.1 - t * 1.5));
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(g.x * 0.06, 0.0, g.y * 0.06, 0.0)).xyz * wave_detail);
		float band = v_uv.y / foam_width;
		float wave = 0.5 + 0.5 * sin(v_uv.y * 6.0 - t * 1.6 + sin(p.x * 0.7) * 1.5);
		float f = (1.0 - smoothstep(0.0, 1.0, band)) * smoothstep(0.35, 0.9, wave + (1.0 - band) * 0.5);
		c = mix(c, vd_albedo(foam.rgb), f * 0.85);
		a = max(a, f * 0.9);
	}
	EMISSION = vd_albedo(glow_color.rgb) * glow_amount * smoothstep(0.4, 1.0, d) * (0.7 + 0.3 * sin(TIME * 0.7 + v_wp.x));
	ALBEDO = c;
	ALPHA = a;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
