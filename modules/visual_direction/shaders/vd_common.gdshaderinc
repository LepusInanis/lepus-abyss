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

vec3 vd_grade(vec3 c, float saturation, vec3 tint) {
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	return mix(vec3(l), c, saturation) * tint;
}

#ifdef FIELD_BLEND
// Field trees only. Fade towards a soft upright silhouette in metres.
// A shadow-only twin retains the original opaque wind shader.
float field_transmission(vec4 hero, vec2 screen, vec2 pixels, float depth) {
	if (hero.z <= 0.00001 || pixels.y <= 0.0) return 1.0;
	vec2 m = (screen - hero.xy) * vec2(pixels.x / pixels.y, 1.0) / hero.z;
	m.y -= clamp(m.y, -0.62, 0.43);
	float side = length(m * vec2(1.0, 0.87));
	float front = smoothstep(0.06, 0.46, hero.w - depth);
	float edge = 1.0 - smoothstep(0.05, 1.72, side);
	// Many leaves can overlap along one view ray. Keep their combined
	// coverage low around the player, preserve the tree near its edges.
	return mix(1.0, 0.021 + 0.979 * pow(1.0 - edge, 3.0), front);
}
#endif

// Camera occlusion (see core/vd_occlusion.gd). A clean round opening instead of a dither screen:
// no dots around the hero, nothing to sort or blend. Returns the distance to the edge of the
// opening in screen heights: below 0 the fragment is cut, the first few pixels above 0 are the rim.
//   amount  0..1 occlusion of this object (material copy vd_fade, or MultiMesh custom.x): the
//           opening grows with it
//   full    0..1 hide everywhere (roof while the hero is inside): the opening grows over the screen
//   hole    xy screen UV of the hero, z radius (fraction of the viewport height), w hero view depth
//   keep_y  parts lower than this world height always stay (walls keep their base in interiors)
//   rough   waviness of the edge (foliage)
// Only fragments nearer to the camera than the hero are cut. Shadow passes must not call this:
// the shadow of an opened building stays (IN_SHADOW_PASS).
float vd_cut(float amount, float full, vec4 hole, vec2 suv, vec2 vsize, float view_depth, vec3 wp, float keep_y, float rough) {
	vec2 d = (suv - hole.xy) * vec2(vsize.x / max(vsize.y, 1.0), 1.0);
	float dist = length(d);
	if (rough > 0.0) {
		dist += (sin(wp.x * 5.1 + wp.y * 3.3) + sin(wp.z * 5.7 - wp.y * 4.1)) * rough * hole.z;
	}
	float e = 1.0;
	if (amount > 0.001 && hole.z > 0.0 && wp.y > keep_y) {
		e = max(dist - hole.z * 0.86 * amount, (view_depth - hole.w + 0.6) * 0.5);
	}
	if (full > 0.001) {
		e = min(e, dist - full * 2.6);
	}
	return e;
}

// Darker rim along the opening, so the edge reads as a cutaway.
float vd_rim(float e) {
	return mix(0.5, 1.0, smoothstep(0.0, 0.007, e));
}
