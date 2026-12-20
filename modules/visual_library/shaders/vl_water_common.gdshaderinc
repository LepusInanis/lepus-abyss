// Shared part of the stylised water shaders.
#include "vl_common.gdshaderinc"

uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 shallow_color : source_color = vec4(0.30, 0.72, 0.70, 1.0);
uniform vec4 deep_color : source_color = vec4(0.07, 0.28, 0.42, 1.0);
uniform vec4 foam_color : source_color = vec4(0.95, 0.98, 1.0, 1.0);
uniform float wave_height = 0.06;
uniform float wave_scale = 0.35;
uniform float wave_speed = 0.6;
uniform vec2 flow = vec2(0.03, 0.015);
uniform float foam_amount : hint_range(0.0, 1.0) = 0.35;
uniform float roughness : hint_range(0.0, 1.0) = 0.08;
uniform float sparkle : hint_range(0.0, 2.0) = 0.6;
uniform float rain_ripples : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_wpos;

float vl_wave(vec2 p, float t) {
	return sin(p.x * 1.3 + t) * 0.5 + sin(p.y * 1.7 - t * 1.2) * 0.35 + sin((p.x + p.y) * 2.3 + t * 1.7) * 0.15;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float h = vl_wave(w.xz * wave_scale, t);
	VERTEX.y += h * wave_height;
	float e = 0.4;
	float hx = vl_wave((w.xz + vec2(e, 0.0)) * wave_scale, t);
	float hz = vl_wave((w.xz + vec2(0.0, e)) * wave_scale, t);
	NORMAL = normalize(vec3(-(hx - h) * wave_height / e * 2.0, 1.0, -(hz - h) * wave_height / e * 2.0));
	v_wpos = w;
}

// Returns surface colour; `depth01` = 0 at the shore, 1 in deep water.
vec3 vl_water_color(vec3 wpos, float depth01, float fres, out float foam) {
	vec2 uv = wpos.xz * 0.08;
	vec4 n1 = texture(noise_tex, uv + flow * TIME);
	vec4 n2 = texture(noise_tex, uv * 1.7 - flow * TIME * 1.3 + vec2(0.4, 0.1));
	float cells = min(n1.b, n2.b);
	float caustic = smoothstep(0.12, 0.0, abs(n1.r - n2.g)) * (1.0 - depth01);
	vec3 col = mix(shallow_color.rgb, deep_color.rgb, smoothstep(0.0, 1.0, depth01));
	col += caustic * 0.12;
	col = mix(col, deep_color.rgb * 0.7 + shallow_color.rgb * 0.3, fres * 0.35);
	float edge_foam = smoothstep(0.35, 0.0, depth01 + (n1.a - 0.5) * 0.3);
	float open_foam = smoothstep(0.04, 0.0, cells) * foam_amount * 0.6;
	float rr = 0.0;
	if (rain_ripples > 0.0) {
		vec4 n3 = texture(noise_tex, wpos.xz * 0.6 + vec2(TIME * 0.7, -TIME * 0.3));
		rr = smoothstep(0.05, 0.0, abs(fract(n3.b * 3.0 - TIME * 1.5) - 0.5) * n3.b) * rain_ripples * 0.4;
	}
	foam = clamp(edge_foam * foam_amount * 1.5 + open_foam + rr, 0.0, 1.0);
	return mix(col, foam_color.rgb, foam);
}
