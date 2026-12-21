// Lepus: Abyss ocean library - shared shader helpers (Compatibility friendly, no textures).

// Underwater look of every library surface: below `water_level` colours are absorbed towards
// `uw_color` with depth and animated caustics are added as emission (no lights needed).
uniform float water_level = 0.0;
uniform vec4 uw_color : source_color = vec4(0.05, 0.42, 0.52, 1.0);
uniform float uw_absorb = 0.08;
uniform float caustics = 0.6;

// Vertex COLOR is sRGB; Forward+ / Mobile need it in linear space. Uniforms declared with
// source_color are already converted by Godot: never pass them through this function.
vec3 ol_albedo(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
#endif
}

float ol_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ol_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(ol_hash(i), ol_hash(i + vec2(1.0, 0.0)), u.x), mix(ol_hash(i + vec2(0.0, 1.0)), ol_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Cheap two-layer caustic net, 0..1.
float ol_caustic(vec2 p, float t) {
	vec2 q = p * 0.85;
	q += vec2(sin(q.y * 1.3 + t * 0.7), cos(q.x * 1.1 - t * 0.6)) * 0.55;
	float a = 1.0 - abs(sin(q.x * 2.1 + t * 0.9) * sin(q.y * 2.3 - t * 0.7));
	vec2 r = p * 1.37 + vec2(3.1, 1.7);
	r += vec2(cos(r.y * 1.2 - t * 0.5), sin(r.x * 0.9 + t * 0.8)) * 0.5;
	float b = 1.0 - abs(sin(r.x * 1.9 - t * 0.6) * sin(r.y * 1.7 + t));
	return pow(a, 7.0) * 0.6 + pow(b, 9.0) * 0.5;
}

// Applies absorption + caustics to a lit surface at world position wpos.
void ol_underwater(vec3 wpos, inout vec3 albedo, inout vec3 emission) {
	float d = water_level - wpos.y;
	if (d > 0.0) {
		float k = 1.0 - exp(-d * uw_absorb * 7.0);
		vec3 uw = uw_color.rgb;
		// capped: silhouettes stay readable from the game camera even 10-15 m down
		albedo = mix(albedo, uw, k * 0.62);
		emission += (albedo * 0.5 + uw * 0.3) * ol_caustic(wpos.xz, TIME) * caustics * 0.6 * smoothstep(0.0, 0.6, d) * exp(-d * 0.12);
		emission += uw * 0.08 * k;
	}
}
