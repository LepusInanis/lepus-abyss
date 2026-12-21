// Abyss light: rifts, portals, halos, light shafts. Additive and unshaded; intensity comes from the
// vertex colour (dark edges fade out). Swirls in the plane of the surface.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
#include "ul_common.gdshaderinc"

uniform float intensity = 1.4;
uniform float swirl_speed = 0.8;
uniform float arms = 3.0;

varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec2 q = abs(ln.y) > 0.5 ? lp.xz : (abs(ln.z) > 0.5 ? lp.xy : lp.zy);
	float r = length(q);
	float a = atan(q.y, q.x);
	float sw = 0.5 + 0.5 * sin(a * arms + r * 7.0 - TIME * swirl_speed * 3.0);
	float flick = 0.75 + 0.25 * ul_noise(q * 3.0 + vec2(TIME * 0.7, -TIME * 0.5));
	ALBEDO = ul_albedo(COLOR.rgb) * intensity * (0.45 + 0.55 * sw) * flick;
}
