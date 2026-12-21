// Lepus: Abyss visual direction - soft tutorial dim with two rounded holes (the target and the hero).
// Drawn on a rectangle that reaches past every screen edge, so no undimmed strip can appear at the
// left edge of wide phones (canvas stretch "expand").
shader_type canvas_item;

uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform vec4 hole_a = vec4(-9999.0, -9999.0, 0.0, 0.0);   // centre.xy, half size.zw (local px)
uniform vec4 hole_b = vec4(-9999.0, -9999.0, 0.0, 0.0);
uniform float radius_a = 18.0;
uniform float radius_b = 60.0;
uniform float soft = 26.0;
uniform float alpha = 0.42;
uniform vec3 tint = vec3(0.03, 0.02, 0.05);

float sd_round_box(vec2 p, vec4 h, float r) {
	vec2 q = abs(p - h.xy) - h.zw + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * rect_size;
	float d = min(sd_round_box(p, hole_a, radius_a), sd_round_box(p, hole_b, radius_b));
	COLOR = vec4(tint, alpha * smoothstep(0.0, soft, d));
}
