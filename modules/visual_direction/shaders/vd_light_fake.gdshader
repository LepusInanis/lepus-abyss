// Cheap stand-ins for point lights (TASK-ART-010, night performance): one MultiMesh of ground
// light pools and one of camera-facing halos draw every light source of a scene in two draw
// calls. Additive and unshaded: no per-pixel lighting, no post-processing buffers. The
// instance colour carries colour * strength; alpha is unused. `halo` selects the billboard path.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform bool halo = false;
uniform float strength = 1.0;
uniform float softness = 2.0;   // falloff exponent

varying vec3 v_col;

void vertex() {
	v_col = COLOR.rgb;
	if (halo) {
		// instance transform (scale = radius) is already in MODEL_MATRIX for MultiMesh instances
		vec3 center = MODEL_MATRIX[3].xyz;
		float size = length(MODEL_MATRIX[0].xyz);
		vec3 right = INV_VIEW_MATRIX[0].xyz;
		vec3 up = INV_VIEW_MATRIX[1].xyz;
		vec3 back = INV_VIEW_MATRIX[2].xyz;   // towards the camera: keeps the halo in front of its wall
		vec3 world = center + (right * VERTEX.x + up * VERTEX.y) * size + back * size * 0.6;
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	}
}

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float f = clamp(1.0 - dot(d, d), 0.0, 1.0);
	f = pow(f, softness);
	ALBEDO = v_col * f * strength;
}
