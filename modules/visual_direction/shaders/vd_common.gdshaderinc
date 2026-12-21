// Lepus: Abyss visual direction - shared helpers.
// Vertex colours are authored in sRGB; Compatibility uses them as-is, Forward+/Mobile linearise
// them (same convention as the character library, so every renderer shows the same colours).
vec3 vd_albedo(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
#endif
}

// 4x4 ordered dither threshold (screen-door fade without sorting or blending).
float vd_bayer(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.0));
	int i = q.x + q.y * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

vec3 vd_grade(vec3 c, float saturation, vec3 tint) {
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	return mix(vec3(l), c, saturation) * tint;
}
