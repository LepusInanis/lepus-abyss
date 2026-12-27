// Orthographic field camera only. Move opaque fragments immediately in
// front of the avatar just behind its body. Compress (never invert) their
// existing depth order, even where roof, flue and front share a draw call.
// The unmodified original casts the shadow. No alpha queue or screen reads.
uniform vec3 subject;
varying vec3 veil_delta;
float sight_depth(vec3 d, float pitch, float dz, float original) {
	float across = sqrt(max(.01, 1. - pitch * pitch));
	float y = clamp(d.y, -.92 * across, 1.17 * across);
	float radius = length(vec2(d.x, d.y - y));
	float weight = 1. - smoothstep(.40, .72, radius);
	// Keep paving behind the shell, also below the feet at shallow tilt.
	float paving = (-.94 - d.y * across) / max(.1, pitch);
	float retreat = max(y * pitch / across - .47, paving + .02);
	float forward = max(0., d.z - retreat);
	return original - dz * forward * .979 * weight;
}
