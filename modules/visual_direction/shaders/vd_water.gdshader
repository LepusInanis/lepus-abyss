// Lepus: Abyss visual direction - lake / shore water. UV.x = depth (0 shore .. 1 deep), UV.y =
// distance to the shore in metres (foam). No screen / depth texture reads (Compatibility friendly).
// MEDIUM and up read the ground's detail texture twice: caustics in the shallows, broken foam.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, diffuse_lambert, specular_schlick_ggx;
#include "res://modules/visual_direction/shaders/vd_common.gdshaderinc"

uniform vec4 shallow : source_color = vec4(0.36, 0.72, 0.70, 1.0);
uniform vec4 deep : source_color = vec4(0.07, 0.27, 0.40, 1.0);
uniform vec4 foam : source_color = vec4(0.95, 0.97, 0.95, 1.0);
uniform vec4 sky : source_color = vec4(0.72, 0.81, 0.82, 1.0);   // reflected at flat angles
uniform vec4 glow_color : source_color = vec4(0.6, 0.35, 1.0, 1.0);
uniform float glow_amount = 0.0;          // Abyss: violet glow in the deep
uniform float clarity = 0.65;            // shallow transparency
uniform float wave_detail = 1.0;         // 0 on LOW (flat normal, still foam line, no lookups)
uniform float foam_width = 0.9;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;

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
	float band = v_uv.y / foam_width;
	if (wave_detail > 0.0) {
		vec2 p = v_wp.xz;
		float t = TIME;
		vec4 d1 = texture(detail, p * 0.13 + vec2(t * 0.012, t * 0.008));
		vec4 d2 = texture(detail, p * 0.21 + vec2(-t * 0.015, t * 0.011));
		vec2 g = vec2(cos(p.x * 1.3 + t * 1.2) + 0.6 * cos(p.x * 2.9 - p.y * 1.7 + t * 1.7),
			cos(p.y * 1.5 + t * 1.0) + 0.6 * cos(p.y * 3.1 + p.x * 1.1 - t * 1.5));
		g += vec2(d1.r - d2.r, d2.r - d1.g) * 3.0;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(g.x * 0.06, 0.0, g.y * 0.06, 0.0)).xyz * wave_detail);
		// light web on the bottom, fading with depth
		float web = min(d1.a, d2.a);
		c += vd_albedo(foam.rgb) * smoothstep(0.42, 0.72, web) * (1.0 - smoothstep(0.05, 0.6, d)) * 0.30 * wave_detail;
		// long soft streaks in the deep
		c *= 1.0 + (d1.r - 0.5) * 0.35 * d;
		float br = d2.r * 0.7 + d1.b * 0.45;
		float run = fract(v_uv.y * 0.8 - t * 0.10 + (d1.r - 0.5) * 0.5);           // lines that travel to the shore
		float line = smoothstep(0.0, 0.10, run) * (1.0 - smoothstep(0.10, 0.34, run)) * (1.0 - smoothstep(0.4, 2.2, band));
		float edge = 1.0 - smoothstep(0.16, 0.30, band + (br - 0.6) * 0.45);
		float f = max(edge, line * smoothstep(0.45, 0.75, br) * 0.8);
		c = mix(c, vd_albedo(foam.rgb), f * 0.88);
		a = max(a, f * 0.9);
	} else {
		float f = 1.0 - smoothstep(0.14, 0.24, band);
		c = mix(c, vd_albedo(foam.rgb), f * 0.75);
		a = max(a, f * 0.8);
	}
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	c = mix(c, vd_albedo(sky.rgb), fr * 0.55);
	EMISSION = vd_albedo(glow_color.rgb) * glow_amount * smoothstep(0.4, 1.0, d) * (0.7 + 0.3 * sin(TIME * 0.7 + v_wp.x));
	ALBEDO = c;
	ALPHA = a;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
