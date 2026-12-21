// Palms, bushes, grass, seaweed, kelp. UV2.x = sway weight (0 at the root, 1 at the tip).
// Above water the wind sways; below water_level the same weight drives a slow current sway.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "ol_common.gdshaderinc"

uniform float sway = 0.12;            // metres at weight 1 (wind)
uniform float sway_speed = 1.3;
uniform vec2 wind_dir = vec2(0.8, 0.6);
uniform float glow_strength = 2.0;
varying vec3 wpos;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float ph = dot(o, vec3(0.37, 0.0, 0.61));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bool under = w.y < water_level;
	float sp = under ? sway_speed * 0.45 : sway_speed;
	float wgt = UV2.x;
	float s = sin(TIME * sp + ph + w.x * 0.15) * 0.7 + sin(TIME * sp * 2.3 + ph * 1.7 + w.z * 0.3) * 0.3;
	vec3 dir = normalize(vec3(wind_dir.x, 0.0, wind_dir.y));
	vec3 off = (dir * (s + (under ? 0.0 : 0.35)) + vec3(0.0, -abs(s) * 0.2, 0.0)) * sway * wgt * (under ? 2.2 : 1.0);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;
	wpos = w;
}

void fragment() {
	vec3 c = ol_albedo(COLOR.rgb);
	float g = 1.0 - COLOR.a;
	vec3 e = c * g * glow_strength;
	vec3 a = c * (FRONT_FACING ? 1.0 : 0.82);
	ol_underwater(wpos, a, e);
	ALBEDO = a;
	EMISSION = e;
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.25);
}
