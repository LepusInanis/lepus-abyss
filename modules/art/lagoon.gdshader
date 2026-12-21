shader_type spatial;
render_mode cull_disabled;
varying vec2 point;
void vertex() {
	point = VERTEX.xz;
}
void fragment() {
	float ripple = sin(point.x * 3.5 + point.y * 4.1 + TIME * 1.8);
	float wave = sin(point.x * 1.3 - point.y * 1.7 + TIME * 1.1);
	float depth = COLOR.r * 3.0 - 1.0 + 0.023 * ripple;
	vec3 sea = mix(vec3(0.25,0.84,0.77), vec3(0.04,0.38,0.54), smoothstep(0.0,1.48,depth));
	float foam = 1.0 - smoothstep(0.03,0.065,depth);
	float glitter = smoothstep(1.89,1.99,ripple + wave);
	ALBEDO = mix(sea, vec3(0.87,1.0,0.91), max(foam, glitter * 0.68));
	ROUGHNESS = 0.85;
}
