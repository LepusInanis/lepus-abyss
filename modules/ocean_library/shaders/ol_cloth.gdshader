// Sails, flags, nets, awnings. UV2.x = flutter weight (0 at a fixed edge, 1 at a free edge).
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "ol_common.gdshaderinc"

uniform float flutter = 0.06;
uniform float flutter_speed = 3.0;
varying vec3 wpos;

void vertex() {
	float ph = dot(MODEL_MATRIX[3].xyz, vec3(0.5, 0.0, 0.8));
	float s = sin(TIME * flutter_speed + ph + VERTEX.x * 2.2 + VERTEX.y * 1.3) * 0.6 + sin(TIME * flutter_speed * 2.1 + VERTEX.y * 3.0) * 0.4;
	VERTEX.z += s * flutter * UV2.x;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = ol_albedo(COLOR.rgb);
	vec3 e = c * (1.0 - COLOR.a) * 2.0;
	vec3 a = c * (FRONT_FACING ? 1.0 : 0.85);
	ol_underwater(wpos, a, e);
	ALBEDO = a;
	EMISSION = e;
	ROUGHNESS = 0.95;
	BACKLIGHT = vec3(0.35);
}
