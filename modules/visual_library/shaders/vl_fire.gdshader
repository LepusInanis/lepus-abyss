// Lepus: Abyss visual library - stylised flame cards (campfire, torches, lanterns, braziers).
// Additive, unshaded, Y-axis billboard. No textures besides the shared noise.
// Vertex colour: R = per-card random seed, A = card intensity.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 core_color : source_color = vec4(1.0, 0.92, 0.55, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.52, 0.14, 1.0);
uniform vec4 edge_color : source_color = vec4(0.85, 0.16, 0.05, 1.0);
uniform float intensity = 1.4;
uniform float speed = 1.6;
uniform float flicker = 0.25;

void vertex() {
	// cylindrical billboard around the object's Y axis
	vec3 cam_right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 obj_scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 local = VERTEX * obj_scale;
	vec3 world = MODEL_MATRIX[3].xyz + cam_right * local.x + vec3(0.0, local.y, 0.0) + cross(cam_right, vec3(0.0, 1.0, 0.0)) * local.z;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	float seed = COLOR.r * 7.31;
	vec2 uv = UV;
	float t = TIME * speed;
	vec2 nuv = vec2(uv.x * 0.6 + seed, uv.y * 0.5 + t * 0.55);
	float n = texture(noise_tex, nuv).g;
	float n2 = texture(noise_tex, nuv * 2.1 + vec2(0.3, t * 0.3)).r;
	// teardrop flame shape
	float x = (uv.x - 0.5) * 2.0;
	x += (n - 0.5) * 0.55 * (1.0 - uv.y);
	float y = 1.0 - uv.y; // 0 bottom -> 1 top
	float width = mix(0.95, 0.0, pow(y, 0.85)) * (0.75 + 0.35 * sin(y * 3.14159));
	float shape = 1.0 - smoothstep(width * 0.55, width, abs(x));
	shape *= smoothstep(0.0, 0.12, uv.y);
	shape *= 1.0 - smoothstep(0.55, 1.0, y + (n2 - 0.5) * 0.4);
	float heat = shape * (1.0 - y * 0.8) * (0.85 + n2 * 0.3);
	vec3 col = mix(edge_color.rgb, mid_color.rgb, smoothstep(0.1, 0.5, heat));
	col = mix(col, core_color.rgb, smoothstep(0.55, 0.9, heat));
	float fl = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 13.0 + seed * 5.0)) * 0.5;
	ALBEDO = col * shape * intensity * fl * COLOR.a;
}
