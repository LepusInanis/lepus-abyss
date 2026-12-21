// Additive light: underwater light shafts, lighthouse beam, bioluminescent glow, sparkles.
// Vertex RGB = intensity colour. UV2.x = shimmer weight, UV2.y = fade along the shape (1 = invisible).
shader_type spatial;
// fog_disabled: fog on an additive surface would ADD the fog colour and turn beams into slabs
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "ol_common.gdshaderinc"

uniform float intensity = 1.0;
uniform float shimmer_speed = 0.8;

void fragment() {
	vec3 c = ol_albedo(COLOR.rgb);
	float f = 1.0 - UV2.y;
	float s = 1.0 - UV2.x * (0.5 + 0.5 * sin(TIME * shimmer_speed + UV.x * 0.9 + UV.y * 0.7));
	float rim = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	ALBEDO = c * intensity * f * s * mix(0.35, 1.0, rim);
}
