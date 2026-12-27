// Lepus: Abyss visual direction - foliage (canopies, bushes, grass clumps, crops).
// Like vd_lit, plus: two-sided, translucency-like back lighting, stronger wind, distance fade
// of small plants (grass), per-instance colour variation (MultiMesh instance colours multiply COLOR;
// a MultiMesh with custom data must also use colours on Compatibility, or COLOR reads as 0).
shader_type spatial;
#ifdef FIELD_BLEND
// Keep depth ordering outside the sightline. Without the prepass an
// entire tree changes depth behaviour when the first leaf grazes the ray.
render_mode depth_prepass_alpha, cull_disabled, diffuse_lambert_wrap, specular_disabled;
#else
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#endif
#include "res://modules/visual_direction/shaders/vd_common.gdshaderinc"

uniform float saturation = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float ao_strength : hint_range(0.0, 1.0) = 0.75;
uniform float backlight : hint_range(0.0, 1.0) = 0.25;
uniform float rim : hint_range(0.0, 1.0) = 0.0;
uniform float wind_strength = 0.12;
uniform vec2 wind_dir = vec2(0.8, 0.6);
uniform float wind_speed = 1.6;
uniform float flutter = 0.0;            // small fast leaf motion on top of the sway (trees)
uniform bool use_custom_fade = false;
uniform float fade_start = 0.0;          // grass: sinks away between fade_start and fade_end metres
uniform float fade_end = 0.0;
uniform vec3 push_center = vec3(0.0, -100.0, 0.0);   // the hero bends the grass around him
uniform float push_radius = 0.7;
uniform float vd_fade = 0.0;   // occlusion amount of this object (per-object material copy; no
                               // per-instance shader uniforms: Compatibility has 4096 slots, 16 per instance)
uniform float vd_full = 0.0;   // hide everywhere (roof while the hero is inside)
uniform float vd_keep_y = -1000.0;   // set by VDOcclusion: walls keep their base while the hero is inside
uniform vec4 vd_hole = vec4(0.5, 0.5, 0.0, 0.0);   // set every frame by VDOcclusion

uniform sampler2D grove_strokes : filter_linear_mipmap, repeat_enable;
uniform bool on_tree = false;
varying vec3 branch;
varying float v_fade;
varying vec3 v_wp;

void vertex() {
	branch = VERTEX;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (fade_end > 0.0) {
		// far clumps sink into the ground one after another: no dots, and no pixels to discard
		vec3 root = MODEL_MATRIX[3].xyz;
		float far = length(INV_VIEW_MATRIX[3].xyz - root) + fract(root.x * 3.7 + root.z * 5.3) * (fade_end - fade_start) * 0.5;
		VERTEX.y *= 1.0 - smoothstep(fade_start + (fade_end - fade_start) * 0.5, fade_end, far);
		wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	float w = UV.x;
	vec3 off = vec3(0.0);
	if (w > 0.0) {
		float ph = TIME * wind_speed + wp.x * 0.45 + wp.z * 0.31;
		float s = sin(ph) * 0.65 + sin(ph * 2.7 + 0.9) * 0.35;
		off = vec3(wind_dir.x, 0.0, wind_dir.y) * s * wind_strength * w;
		if (flutter > 0.0) {
			float fp = TIME * 6.3 + dot(wp, vec3(3.1, 2.3, 2.9));
			off += vec3(sin(fp), 0.6 * sin(fp * 1.3 + 1.1), cos(fp * 0.9)) * flutter * w * w;
		}
		vec3 d = wp - push_center;
		float dist = length(d.xz);
		if (dist < push_radius) {
			off.xz += normalize(d.xz + vec2(0.001)) * (push_radius - dist) * 0.8 * w;
			off.y -= (push_radius - dist) * 0.35 * w;
		}
		VERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;
	}
	v_fade = vd_fade;
	v_wp = wp;
	if (use_custom_fade) {
		v_fade = max(v_fade, INSTANCE_CUSTOM.x);
	}
}

void fragment() {
	float rim_dark = 1.0;
#ifdef FIELD_BLEND
	ALPHA = field_transmission(vd_hole, SCREEN_UV, VIEWPORT_SIZE, -VERTEX.z);
#else
	if (!IN_SHADOW_PASS && max(v_fade, vd_full) > 0.001) {
		float e = vd_cut(v_fade, vd_full, vd_hole, SCREEN_UV, VIEWPORT_SIZE, -VERTEX.z, v_wp, vd_keep_y, 0.07);
		if (e < 0.0) {
			discard;
		}
		rim_dark = vd_rim(e);
	}
#endif
	vec3 c = vd_albedo(vd_grade(COLOR.rgb, saturation, tint.rgb));
	if (on_tree) {
		// Complementary projections break up stretched strokes on a bent
		// bough. Local coordinates follow the mesh through wind and camera pans.
		vec2 uv = vec2(branch.x + 0.45 * branch.z, branch.z + 0.78 * branch.y);
		vec2 alt = vec2(branch.z - 0.45 * branch.x, 0.78 * branch.y - branch.x);
		float marks = texture(grove_strokes, uv * .44).r + texture(grove_strokes, alt * .63).r;
		c *= vec3(1.) + (marks - 1.) * vec3(.56, .42, .34);
	}
	float ao = mix(1.0, COLOR.a, ao_strength);
	ALBEDO = c * mix(1.0, ao, 0.7) * rim_dark;
	AO = ao;
	ROUGHNESS = 1.0;
	RIM = rim;
	RIM_TINT = 0.3;
	BACKLIGHT = vec3(backlight) * c;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
