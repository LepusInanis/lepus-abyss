// Ocean surface (OLOcean). Gerstner waves in the vertex shader (mirrored on the CPU by
// OLOcean.height_at for floating props), colour and transparency from the seabed depth map,
// shore foam and storm crest foam, sky fresnel, sun glints; seen from below it turns into the
// shimmering underside of the surface. Compatibility renderer friendly (no screen/depth textures).
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_lambert, specular_schlick_ggx;
#include "ol_common.gdshaderinc"

// up to 4 waves: (dir.x, dir.y, steepness, wavelength)
uniform vec4 wave_a = vec4(1.0, 0.3, 0.12, 18.0);
uniform vec4 wave_b = vec4(0.6, 1.0, 0.10, 11.0);
uniform vec4 wave_c = vec4(-0.4, 1.0, 0.08, 6.5);
uniform vec4 wave_d = vec4(0.9, -0.5, 0.06, 3.7);
uniform int wave_count = 4;
uniform float amplitude = 1.0;        // sea state: 0.3 calm .. 2.5 storm
uniform float ocean_time = 0.0;      // set by OLOcean every frame (CPU and GPU waves stay in sync)
uniform float gravity = 9.8;

uniform sampler2D depth_map : filter_linear, repeat_disable;   // R = depth / depth_scale
uniform vec4 depth_rect = vec4(-128.0, -128.0, 256.0, 256.0);    // origin xz, size xz (m)
uniform float depth_scale = 40.0;
uniform float default_depth = 40.0;
uniform bool use_depth_map = false;

uniform vec4 shallow : source_color = vec4(0.36, 0.86, 0.80, 1.0);
uniform vec4 deep : source_color = vec4(0.06, 0.50, 0.62, 1.0);
uniform vec4 abyss : source_color = vec4(0.02, 0.22, 0.40, 1.0);
uniform vec4 foam_color : source_color = vec4(0.97, 0.99, 1.0, 1.0);
uniform vec4 sky : source_color = vec4(0.70, 0.86, 0.95, 1.0);
uniform float clarity = 6.0;          // depth (m) where the water becomes opaque
uniform float alpha_min = 0.3;
uniform float surface_alpha = 1.0;   // < 1: see-through "dive" view of the seabed from above
uniform float shore_foam = 1.0;
uniform float crest_foam = 0.0;       // 0 calm .. 1 storm whitecaps
uniform float detail = 1.0;           // ripple normal detail (0 on LOW)

varying float v_depth;
varying float v_crest;
varying vec3 v_wpos;

float sample_depth(vec2 xz) {
	if (!use_depth_map) {
		return default_depth;
	}
	vec2 uv = (xz - depth_rect.xy) / depth_rect.zw;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return default_depth;
	}
	float r = textureLod(depth_map, uv, 0.0).r;
	return r * r * depth_scale;   // sqrt-encoded R8: fine steps near the shore
}

void gerstner(vec4 w, vec2 p, float t, float att, inout vec3 disp, inout vec3 tang, inout vec3 bin) {
	float k = 6.28318 / w.w;
	float c = sqrt(gravity / k);
	vec2 d = normalize(w.xy);
	float f = k * (dot(d, p) - c * t);
	float a = w.z / k * amplitude * att;
	float st = w.z * amplitude * att;
	disp += vec3(d.x * a * cos(f), a * sin(f), d.y * a * cos(f));
	tang += vec3(-d.x * d.x * st * sin(f), d.x * st * cos(f), -d.x * d.y * st * sin(f));
	bin += vec3(-d.x * d.y * st * sin(f), d.y * st * cos(f), -d.y * d.y * st * sin(f));
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float depth = sample_depth(w.xz);
	float att = clamp(depth / 5.0, 0.12, 1.0);
	float t = ocean_time;
	vec3 disp = vec3(0.0);
	vec3 tang = vec3(1.0, 0.0, 0.0);
	vec3 bin = vec3(0.0, 0.0, 1.0);
	gerstner(wave_a, w.xz, t, att, disp, tang, bin);
	if (wave_count > 1) { gerstner(wave_b, w.xz, t, att, disp, tang, bin); }
	if (wave_count > 2) { gerstner(wave_c, w.xz, t, att, disp, tang, bin); }
	if (wave_count > 3) { gerstner(wave_d, w.xz, t, att, disp, tang, bin); }
	VERTEX += (inverse(MODEL_MATRIX) * vec4(disp, 0.0)).xyz;
	vec3 n = normalize(cross(bin, tang));
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(n, 0.0)).xyz);
	v_depth = depth - disp.y;
	v_crest = disp.y / max(0.05, amplitude * 0.6);
	v_wpos = w + disp;
}

void fragment() {
	float d = max(v_depth, 0.0);
	vec3 col = mix(ol_albedo(shallow.rgb), ol_albedo(deep.rgb), smoothstep(0.0, clarity, d));
	col = mix(col, ol_albedo(abyss.rgb), smoothstep(clarity, clarity * 4.0, d));
	// ripples
	vec2 p = v_wpos.xz;
	float r1 = ol_noise(p * 1.3 + vec2(TIME * 0.6, TIME * 0.3));
	float r2 = ol_noise(p * 2.7 - vec2(TIME * 0.4, -TIME * 0.5));
	vec3 rn = vec3(r1 - 0.5, 0.0, r2 - 0.5) * 0.35 * detail;
	vec3 n = normalize(NORMAL + (VIEW_MATRIX * vec4(rn, 0.0)).xyz);
	NORMAL = n;
	float fres = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	// foam
	float fn = ol_noise(p * 0.9 + vec2(TIME * 0.25, 0.0)) * 0.6 + ol_noise(p * 2.6 - vec2(0.0, TIME * 0.35)) * 0.4;
	float shore = (1.0 - smoothstep(0.0, 0.9 + 0.5 * sin(TIME * 1.2 + p.x * 0.3 + p.y * 0.2), d)) * shore_foam;
	float sf = smoothstep(0.35, 0.65, shore * (0.55 + fn * 0.9));
	float cf = smoothstep(0.55, 0.95, v_crest * crest_foam * (0.6 + fn * 0.8)) * crest_foam;
	float foam = clamp(sf + cf, 0.0, 1.0);
	// shallow water stays see-through (reefs, sand ripples), deep water turns opaque
	float alpha = mix(alpha_min, 0.96, pow(smoothstep(0.0, clarity * 1.8, d), 0.75));
	vec3 e = vec3(0.0);
	if (FRONT_FACING) {
		col = mix(col, ol_albedo(sky.rgb), fres * 0.55);
		ROUGHNESS = 0.06;
		SPECULAR = 0.6;
	} else {
		// underside seen from below: bright, shimmering, total-internal-reflection tint
		col = mix(ol_albedo(uw_color.rgb), ol_albedo(sky.rgb), 0.35 + 0.3 * ol_caustic(p * 0.6, TIME));
		e = col * 0.35;
		alpha = 0.85;
		ROUGHNESS = 0.3;
	}
	col = mix(col, ol_albedo(foam_color.rgb), foam);
	ALBEDO = col;
	EMISSION = e + col * 0.04;
	ALPHA = max(alpha, foam) * surface_alpha;
}
