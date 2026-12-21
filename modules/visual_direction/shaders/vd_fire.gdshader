// Lepus: Abyss visual direction - stylised flame: camera-facing card, additive, procedural shape
// (no texture). instance uniform `flame` scales each card (several cards form one fire).
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 core : source_color = vec4(1.0, 0.92, 0.55, 1.0);
uniform vec4 outer : source_color = vec4(1.0, 0.38, 0.08, 1.0);
uniform float intensity = 1.6;
uniform float speed = 1.0;
instance uniform float flame = 1.0;

varying float v_seed;

void vertex() {
	// cylindrical billboard (around Y), like BILLBOARD_FIXED_Y
	vec3 center = MODEL_MATRIX[3].xyz;
	v_seed = fract(center.x * 13.17 + center.z * 7.31) * 6.28;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * speed + v_seed;
	float x = (uv.x - 0.5) * 2.0;
	float y = 1.0 - uv.y;
	float sway = sin(t * 3.1 + y * 5.0) * 0.12 * y + sin(t * 5.3 + y * 9.0) * 0.05 * y;
	x += sway;
	float w = (1.0 - y) * 0.85 + 0.12;
	w *= 0.75 + 0.25 * sin(t * 4.0 + y * 3.0);
	float shape = 1.0 - smoothstep(w * 0.55, w, abs(x));
	shape *= smoothstep(0.0, 0.12, y) * (1.0 - smoothstep(0.55, 1.0, y + 0.15 * sin(t * 6.0 + x * 4.0)));
	float inner = 1.0 - smoothstep(w * 0.15, w * 0.55, abs(x));
	inner *= 1.0 - smoothstep(0.1, 0.6, y);
	vec3 c = mix(outer.rgb, core.rgb, inner);
	ALBEDO = c * shape * intensity * flame;
}
