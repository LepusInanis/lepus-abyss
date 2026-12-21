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

// Camera occlusion (see core/vd_occlusion.gd). Returns the share of pixels to discard:
//   amount  0..1 occlusion of this object (material copy vd_fade, or MultiMesh custom.x)
//   full    0..1 hide everywhere (roof while the hero is inside)
//   hole    xy screen UV of the hero, z radius (fraction of the viewport height), w hero view depth
// Only fragments inside the hole AND nearer to the camera than the hero are cut, so a building
// opens just where it covers the hero; the rest stays solid. Dithered (no sorting, no blending).
float vd_cut(float amount, float full, vec4 hole, vec2 suv, vec2 vsize, float view_depth) {
	float a = full;
	if (amount > 0.001 && hole.z > 0.0) {
		vec2 d = (suv - hole.xy) * vec2(vsize.x / max(vsize.y, 1.0), 1.0);
		float inside = 1.0 - smoothstep(hole.z * 0.62, hole.z, length(d));
		float front = 1.0 - smoothstep(hole.w - 0.9, hole.w - 0.3, view_depth);
		a = max(a, 0.9 * amount * inside * front);
	}
	return a;
}
