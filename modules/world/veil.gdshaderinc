// Distance in orthographic view metres to the projected spine. Opaque
// original meshes continue to participate in the complete shadow pass.
uniform vec3 subject;
varying vec3 veil_delta;
float transmission(vec3 d) {
	vec2 edge = abs(d.xy) - vec2(.22,.56);
	float side = length(max(edge,vec2(0.)));
	return mix(.085,1.,smoothstep(.13,.96,side))*smoothstep(-.2,.3,d.z)
		+ (1.-smoothstep(-.2,.3,d.z));
}
