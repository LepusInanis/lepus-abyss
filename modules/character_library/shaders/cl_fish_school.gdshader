// Lepus: Abyss character library - shader-driven fish school for MultiMesh (no skeleton, no CPU).
// Each instance swims along its own wobbling orbit; INSTANCE_CUSTOM = (radius, speed, phase, depth).
// Body bends with a travelling wave along the local Z axis (fish face +Z, tail at -Z).
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform float body_length = 0.4;
uniform float wave_amount = 0.12;
uniform float wave_speed = 7.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.5;
uniform float glow_strength = 2.5;

vec3 cl_albedo(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
#endif
}

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float radius = cu.x;
	float speed = cu.y;
	float t = TIME * speed + cu.z * 6.2831;
	// orbit position and heading (local to the MultiMeshInstance3D)
	float wob = min(0.12, radius * 0.08);  // vertical wobble, kept shallow on small orbits
	vec3 center = vec3(cos(t) * radius, cu.w + sin(t * 2.3 + cu.z * 11.0) * wob, sin(t) * radius * 0.7);
	vec3 dir = normalize(vec3(-sin(t) * radius, cos(t * 2.3 + cu.z * 11.0) * wob * 2.3, cos(t) * radius * 0.7) * sign(speed));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), dir));
	vec3 up = cross(dir, side);
	// travelling body wave: stronger towards the tail
	float along = clamp(-VERTEX.z / body_length + 0.3, 0.0, 1.3);
	float bend = sin(VERTEX.z * 9.0 - TIME * wave_speed * abs(speed) * 3.0 - cu.z * 20.0) * wave_amount * along * along;
	vec3 v = VERTEX + vec3(bend, 0.0, 0.0);
	vec3 n = NORMAL;
	mat3 m = mat3(side, up, dir);
	VERTEX = center + m * v;
	NORMAL = m * n;
}

void fragment() {
	vec3 c = cl_albedo(COLOR.rgb);
	float g = 1.0 - COLOR.a;
	ALBEDO = c;
	ROUGHNESS = roughness;
	SPECULAR = 0.5;
	RIM = 0.3;
	EMISSION = c * g * glow_strength;
}
