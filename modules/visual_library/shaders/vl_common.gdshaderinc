// Lepus: Abyss visual library - shared shader helpers.
// Kept tiny on purpose: everything here runs on low-end Android GPUs (GLES3 / Compatibility).

float vl_hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Per-object random value in [0,1) derived from the object (or MultiMesh instance) origin.
float vl_object_rand(mat4 model) {
	return vl_hash12(model[3].xz * 1.37 + model[3].y * 0.11);
}

// Dominant-axis planar projection of a world position (one texture fetch instead of three).
vec2 vl_planar_uv(vec3 wpos, vec3 wnormal) {
	vec3 a = abs(wnormal);
	if (a.y >= a.x && a.y >= a.z) {
		return wpos.xz;
	} else if (a.x >= a.z) {
		return wpos.zy;
	}
	return wpos.xy;
}

// Simple wind sway shared by foliage, leaves and grass (world-space offset).
vec3 vl_wind_offset(vec3 wpos, vec3 obj, float sway, float flutter, float time,
		vec3 wind_dir, float strength, float speed, float flutter_strength) {
	float phase = dot(obj.xz, vec2(0.37, 0.21));
	float t = time * speed + phase;
	float gust = sin(t * 0.43 + obj.x * 0.031 + obj.z * 0.017) * 0.5 + 0.5;
	float main = (sin(t) * 0.55 + 0.45) * (0.45 + 0.55 * gust);
	vec3 off = wind_dir * main * strength * sway;
	off.y -= abs(main) * strength * sway * 0.25;
	float f = sin(time * speed * 4.7 + wpos.x * 2.3 + wpos.z * 1.9 + wpos.y * 1.3);
	off += vec3(f, f * 0.5, -f) * flutter * flutter_strength * (0.5 + 0.5 * gust);
	return off;
}

// Vertex colours are authored as sRGB (VLPalette). Godot uploads them untouched, so convert
// before lighting: this keeps Forward+/Mobile identical to the Compatibility look.
vec3 vl_vertex_albedo(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
#endif
}
