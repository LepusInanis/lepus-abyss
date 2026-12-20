// Lepus: Abyss visual library - ground surfaces: grass, soil, sand, stone, snow.
// Splat weights come from vertex colour: R = soil, G = sand, B = stone, A = snow, remainder = grass.
// UV2.x is an optional 6th weight: "abyss" ground (violet-black soil with faint glowing specks).
// `force_layer` >= 0 ignores the vertex colour and draws a single surface type
// (0 grass, 1 soil, 2 sand, 3 stone, 4 snow, 5 abyss) - handy for paths, floors of caves, tiles.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert_wrap, specular_schlick_ggx;

#include "vl_common.gdshaderinc"

uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 grass_a : source_color = vec4(0.30, 0.52, 0.20, 1.0);
uniform vec4 grass_b : source_color = vec4(0.46, 0.66, 0.26, 1.0);
uniform vec4 soil_a : source_color = vec4(0.43, 0.31, 0.22, 1.0);
uniform vec4 soil_b : source_color = vec4(0.30, 0.21, 0.15, 1.0);
uniform vec4 sand_a : source_color = vec4(0.90, 0.81, 0.60, 1.0);
uniform vec4 sand_b : source_color = vec4(0.80, 0.69, 0.48, 1.0);
uniform vec4 stone_a : source_color = vec4(0.55, 0.55, 0.56, 1.0);
uniform vec4 stone_b : source_color = vec4(0.38, 0.38, 0.41, 1.0);
uniform vec4 snow_a : source_color = vec4(0.93, 0.96, 1.0, 1.0);
uniform vec4 snow_b : source_color = vec4(0.78, 0.84, 0.94, 1.0);
uniform vec4 abyss_a : source_color = vec4(0.16, 0.12, 0.22, 1.0);
uniform vec4 abyss_b : source_color = vec4(0.07, 0.06, 0.10, 1.0);
uniform vec4 abyss_glow : source_color = vec4(0.74, 0.50, 1.0, 1.0);
uniform int force_layer = -1;
uniform float detail_scale = 0.18;
uniform float detail_strength : hint_range(0.0, 1.0) = 0.6;
uniform float blend_sharpness : hint_range(1.0, 16.0) = 5.0;
uniform float slope_stone : hint_range(0.0, 1.0) = 0.6; // 0 disables automatic cliffs
uniform float snow_cover : hint_range(0.0, 1.0) = 0.0;  // weather driven
uniform float wetness : hint_range(0.0, 1.0) = 0.0;     // weather driven

varying vec3 v_wpos;
varying vec3 v_wnormal;
varying float v_abyss;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_abyss = UV2.x;
}

void fragment() {
	vec2 uv = v_wpos.xz * detail_scale;
	vec4 n1 = texture(noise_tex, uv);
	vec4 n2 = texture(noise_tex, uv * 3.7 + vec2(0.31, 0.17));
	float macro = texture(noise_tex, uv * 0.13).r;

	vec4 w;      // soil, sand, stone, snow
	if (force_layer >= 0) {
		w = vec4(float(force_layer == 1), float(force_layer == 2), float(force_layer == 3), float(force_layer == 4));
	} else {
		w = COLOR;
	}
	float slope = 1.0 - clamp(v_wnormal.y, 0.0, 1.0);
	if (slope_stone > 0.0 && force_layer < 0) {
		float cliff = smoothstep(0.32, 0.55, slope + (n1.r - 0.5) * 0.25) * slope_stone;
		w = mix(w, vec4(0.0, 0.0, 1.0, w.a * 0.5), cliff);
	}
	w.a = max(w.a, smoothstep(1.0 - snow_cover * 1.2, 1.0 - snow_cover * 1.2 + 0.25, v_wnormal.y + (n1.r - 0.5) * 0.5) * step(0.001, snow_cover));
	// height-ish blend: noise breaks up the borders between layers
	vec4 hw = clamp(w * (1.0 + (vec4(n1.g, n1.r, n2.b, n1.a) - 0.5) * 1.2), 0.0, 1.0);
	hw = pow(hw, vec4(1.0 / max(blend_sharpness * 0.35, 0.5)));
	float grass_w = clamp(1.0 - (hw.r + hw.g + hw.b + hw.a), 0.0, 1.0);

	vec3 grass = mix(grass_a.rgb, grass_b.rgb, smoothstep(0.25, 0.75, macro * 0.6 + n2.g * 0.6));
	grass *= 0.85 + n2.a * 0.3 * detail_strength + 0.1;
	vec3 soil = mix(soil_a.rgb, soil_b.rgb, n1.g);
	soil = mix(soil, soil_a.rgb * 1.25, smoothstep(0.78, 0.9, 1.0 - n2.b) * detail_strength); // pebbles
	float ripple = sin(v_wpos.x * 2.2 + v_wpos.z * 0.8 + n1.r * 6.0) * 0.5 + 0.5;
	vec3 sand = mix(sand_a.rgb, sand_b.rgb, ripple * 0.5 * detail_strength + n2.g * 0.3);
	float crack = smoothstep(0.08, 0.02, n1.b) * detail_strength;
	vec3 stone = mix(stone_a.rgb, stone_b.rgb, n1.r * 0.7 + n2.g * 0.3);
	stone *= 1.0 - crack * 0.45;
	vec3 snow = mix(snow_a.rgb, snow_b.rgb, n2.r * 0.6);

	float total = grass_w + hw.r + hw.g + hw.b + hw.a + 0.0001;
	vec3 col = (grass * grass_w + soil * hw.r + sand * hw.g + stone * hw.b + snow * hw.a) / total;
	float ab = force_layer < 0 ? clamp(v_abyss + (macro - 0.5) * 0.6 * step(0.01, v_abyss), 0.0, 1.0) : float(force_layer == 5);
	if (ab > 0.0) {
		vec3 abyss = mix(abyss_a.rgb, abyss_b.rgb, n1.r * 0.6 + n2.g * 0.2);
		float speck = smoothstep(0.035, 0.0, n2.b) * smoothstep(0.5, 0.9, ab);
		col = mix(col, abyss, smoothstep(0.15, 0.7, ab));
		EMISSION = abyss_glow.rgb * speck * 1.5;
	}
	float rough = (0.92 * grass_w + 0.95 * hw.r + 0.88 * hw.g + 0.8 * hw.b + 0.55 * hw.a) / total;
	col *= 1.0 - wetness * 0.3 * (1.0 - hw.a / total);
	ALBEDO = col;
	ROUGHNESS = mix(rough, 0.35, wetness);
	SPECULAR = 0.3;
}
