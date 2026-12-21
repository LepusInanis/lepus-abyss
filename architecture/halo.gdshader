shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;
uniform float strength;
uniform vec3 tint = vec3(1.0,.42,.08);
void vertex(){
    MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
    float t = clamp(1.0 - 2.0 * length(UV - vec2(0.5)),0.,1.);
    ALBEDO = tint;
    ALPHA = t*t*t * strength;
}
