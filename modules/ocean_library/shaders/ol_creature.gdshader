// Fish, jellyfish, crabs, turtles... UV2.x = body wiggle weight (0 at the head, 1 at the tail),
// UV2.y > 0 = bell pulse weight (jellyfish), UV2.y < 0 = wing/flipper flap weight (rays, turtles). Phase comes from the instance position, so a MultiMesh
// school never moves in unison. Motion is visual only (no AI here).
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "ol_common.gdshaderinc"

uniform float wiggle = 0.08;          // metres at weight 1
uniform float wiggle_speed = 7.0;
uniform float pulse = 0.14;
uniform float pulse_speed = 2.2;
uniform float flap = 0.22;
uniform float flap_speed = 1.6;
uniform float glow_strength = 2.4;
varying vec3 wpos;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float ph = dot(o, vec3(1.7, 0.9, 1.3));
	VERTEX.x += sin(TIME * wiggle_speed + ph - VERTEX.z * 3.0) * wiggle * UV2.x;
	float pw = max(UV2.y, 0.0);
	float fw = max(-UV2.y, 0.0);
	float pl = sin(TIME * pulse_speed + ph);
	VERTEX.xz *= 1.0 + pl * pulse * pw;
	VERTEX.y += pl * pulse * 0.4 * pw * VERTEX.y;
	VERTEX.y += sin(TIME * flap_speed + ph - abs(VERTEX.x) * 0.8) * flap * fw * abs(VERTEX.x);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = ol_albedo(COLOR.rgb);
	float g = 1.0 - COLOR.a;
	vec3 e = c * g * glow_strength;
	vec3 a = c;
	ol_underwater(wpos, a, e);
	ALBEDO = a;
	EMISSION = e;
	ROUGHNESS = 0.45;
	RIM = 0.3;
	RIM_TINT = 0.5;
}
