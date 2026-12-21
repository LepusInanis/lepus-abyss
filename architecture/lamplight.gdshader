shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;
uniform float strength = 0.0;
uniform vec3 tint = vec3(1.0,.42,.08);
void fragment() {
    vec2 p = UV*2.-1.;
    float a = max(0., 1.-dot(p,p));
    ALBEDO = tint;
    ALPHA = a*a*strength;
}
