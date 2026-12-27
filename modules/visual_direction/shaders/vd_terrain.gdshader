// Lepus: Abyss visual direction - ground (mesh layout: world/vd_ground.gd).
//   COLOR.rgb  grass / forest floor colour of the zone, COLOR.a baked AO
//   UV  = (earth, sand)   UV2 = (rock, wetness)      layer weights 0..1
// One tiling RGBA detail texture shapes every layer: r soft noise, g grass strokes, b pebbles,
// a caustic web. The noise also breaks the borders between layers, so paths and shores get crisp
// organic edges that do not depend on the density of the mesh. LOW: detail_strength = 0, no lookup.
shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;
#include "res://modules/visual_direction/shaders/vd_common.gdshaderinc"

uniform float saturation = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform float detail_strength = 0.22;
uniform float detail_scale = 0.09;
uniform float ao_strength = 0.8;
uniform vec4 dirt : source_color = vec4(0.61, 0.48, 0.32, 1.0);
uniform vec4 path : source_color = vec4(0.69, 0.55, 0.37, 1.0);
uniform vec4 sand : source_color = vec4(0.84, 0.75, 0.54, 1.0);
uniform vec4 sand_wet : source_color = vec4(0.65, 0.58, 0.41, 1.0);
uniform vec4 lakebed : source_color = vec4(0.43, 0.41, 0.28, 1.0);
uniform vec4 rock : source_color = vec4(0.56, 0.57, 0.55, 1.0);

varying vec3 v_wp;
varying float v_steep;

void vertex() {
	v_steep = 1.0 - NORMAL.y;
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 w = vec4(UV, UV2);
	vec3 g = COLOR.rgb;
	vec3 e = dirt.rgb;
	vec3 s = sand.rgb;
	vec3 k = rock.rgb;
	if (detail_strength > 0.0) {
		vec4 big = texture(detail, v_wp.xz * detail_scale);
		vec4 fine = texture(detail, v_wp.xz * detail_scale * 4.3 + vec2(0.37, 0.11));
		float n = big.r - 0.5;
		float bed = v_wp.y * 1.72 + dot(v_wp.xz, vec2(0.16, -0.09)) + n * 0.21 + (fine.r - 0.5) * 0.12;
		float readable = 1.0 - smoothstep(0.05, 0.25, fwidth(bed));
		float m = fine.r - 0.5;
		float edge = n * 0.48 + (fine.g - 0.5) * 0.21;
		w.xyz = smoothstep(vec3(0.32), vec3(0.69), w.xyz + edge * (1.0 - abs(w.xyz * 2.0 - 1.0)));
		float d = detail_strength;
		g *= 1.0 + d * (n * 1.5 + (fine.g - 0.5) * 1.5);
		g = mix(g, g * vec3(1.12, 1.04, 0.80), smoothstep(0.08, 0.30, n) * d * 2.0 * smoothstep(0.0, 0.2, g.g - g.b));      // dry patches (not on snow)
		e = mix(e, path.rgb, smoothstep(0.55, 1.0, UV.x));
		e *= 1.0 + d * (n * 1.2 + m * 0.8);
		e = mix(e, k * 1.08, smoothstep(0.70, 0.84, fine.b) * smoothstep(0.42, 0.62, big.r) * 0.6);                       // pebbles
		s *= 1.0 + d * (n * 0.7 + 0.16 * sin(v_wp.x * 6.5 + v_wp.z * 3.4 + big.r * 9.0) * (1.0 - UV2.y));
		s = mix(s, k * 1.15, smoothstep(0.70, 0.80, fine.b) * 0.45 * smoothstep(0.05, 0.4, UV2.y));
		// Tilted bedding follows world height across chunk boundaries.
		if (v_wp.y > 1.45) {
			float slope = smoothstep(0.04, 0.27, v_steep);
			float seam = fract(bed);
			// Suppress fine bedding below a screen pixel. The large value
			// from the existing lookup gives veins an irregular footprint.
			float seam_mask = (1.0 - smoothstep(0.0,0.14,min(seam,1.0-seam))) * readable;
			vec3 granite = mix(vec3(0.39, 0.42, 0.49), vec3(0.59, 0.57, 0.54), smoothstep(-0.35, 0.39, n - m * 0.29));
			k = mix(k, granite, 0.80);
			k *= 1.0 - seam_mask * (0.18 + slope * 0.26)
				+ smoothstep(0.64,0.89,seam) * (0.06 + 0.11*slope) * readable;
			k *= mix(vec3(1.0), vec3(0.68,0.76,0.86), slope);
			w.z = max(w.z, slope * smoothstep(1.45, 2.15, v_wp.y));
			k = mix(k, vec3(0.81,0.88,0.90), (1.0-slope) * smoothstep(5.45,7.7,v_wp.y + 1.4*n));
		}
		k *= 1.0 + d * (n * 0.61 + m * 0.67);
		float lichen = smoothstep(0.57,0.76,big.g + 0.3*m) * (1.0 - smoothstep(4.5,6.3,v_wp.y));
		k = mix(k,k*vec3(0.70,0.95,0.58),lichen);
		s *= 1.0 - 0.24*smoothstep(0.52,0.69,big.b+0.11*m) * smoothstep(0.1,0.42,w.w);
	} else {
		w.xyz = smoothstep(vec3(0.30), vec3(0.70), w.xyz);
		e = mix(e, path.rgb, smoothstep(0.55, 1.0, UV.x));
	}
	s = mix(s, sand_wet.rgb * (s / max(sand.rgb, vec3(0.01))), smoothstep(0.0, 0.45, w.w));
	s = mix(s, lakebed.rgb, smoothstep(0.5, 1.0, w.w));
	vec3 c = mix(mix(mix(g, e, w.x), s, w.y), k, w.z);
	c = vd_grade(c, saturation, tint.rgb);
	float ao = mix(1.0, COLOR.a, ao_strength);
	ALBEDO = vd_albedo(c) * mix(1.0, ao, 0.6);
	AO = ao;
	ROUGHNESS = 1.0;
}
