// Lepus: Abyss underground library - shared shader helpers (Compatibility friendly, no textures).

// Vertex colours are authored in sRGB; Compatibility outputs them as-is, Mobile / Forward+ need
// them linearised (IEC 61966-2-1).
vec3 ul_albedo(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
#endif
}

float ul_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ul_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(ul_hash(i), ul_hash(i + vec2(1.0, 0.0)), u.x), mix(ul_hash(i + vec2(0.0, 1.0)), ul_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float ul_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * ul_noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

// Slow breathing of emissive parts, phase-shifted in space so a cave never pulses in unison.
float ul_pulse(vec3 wpos, float amount, float speed) {
	return 1.0 + amount * sin(TIME * speed + dot(wpos, vec3(0.71, 0.37, 0.53)) * 1.3);
}
