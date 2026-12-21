// Lepus: Abyss character library - shared body material for characters, animals and tools.
// COLOR.rgb = albedo (authored sRGB, linearised on Forward+/Mobile so every renderer matches),
// COLOR.a   = 1 - glow (eyes of abyss creatures, lamps, lures emit light).
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform float roughness : hint_range(0.0, 1.0) = 0.78;
uniform float rim_amount : hint_range(0.0, 1.0) = 0.35;
uniform float glow_strength = 2.5;
uniform vec4 tint : source_color = vec4(1.0);   // per-material tint (selection highlight, night shading)

vec3 cl_albedo(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
#endif
}

void fragment() {
	vec3 c = cl_albedo(COLOR.rgb) * tint.rgb;
	float g = 1.0 - COLOR.a;
	ALBEDO = c;
	ROUGHNESS = mix(roughness, 0.3, g);
	SPECULAR = 0.35;
	RIM = rim_amount;
	RIM_TINT = 0.6;
	EMISSION = c * g * glow_strength;
}
