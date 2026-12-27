uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float dusk = 0.0;
uniform float abyss = 0.0;
uniform mat3 palette = mat3(1.0);
#ifdef ROOF_CUT
uniform float cut = 0.0;
#endif
#ifdef PASSAGE
// One shared aperture material covers all houses. The hole follows the inspection marker.
// Test depth as well as screen position so the far wall remains behind the marker.
uniform vec3 observer;
uniform float hole;
uniform float radius;
varying vec3 world_position;
#endif
void vertex(){
#ifdef CITY_VEIL
    veil_delta = (MODELVIEW_MATRIX * vec4(VERTEX,1.) - VIEW_MATRIX * vec4(subject,1.)).xyz;
#endif
#ifdef PASSAGE
    world_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
#endif
    if (OUTPUT_IS_SRGB) {
        COLOR.rgb = pow(COLOR.rgb, vec3(0.454545));
    }
    // Palette runs on vertices. UV2 identifies glass separately from forge fire.
    if (UV2.x < .1) {
        COLOR.rgb = clamp(palette * COLOR.rgb, vec3(.0), vec3(1.));
    } else if (UV2.x < .3) {
        COLOR.rgb = mix(COLOR.rgb, vec3(.36,.92,1.),abyss);
    }
}
void fragment(){
#ifdef CITY_VEIL
    DEPTH = sight_depth(veil_delta, INV_VIEW_MATRIX[2].y, PROJECTION_MATRIX[2].z / (1. - CLIP_SPACE_FAR), FRAGCOORD.z);
#endif
#ifdef ROOF_CUT
    if (cut > 0.0 && fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711056,0.00583715)))) < cut) {
        discard;
    }
#endif
#ifdef PASSAGE
    vec3 delta = (VIEW_MATRIX * vec4(world_position-observer,0.0)).xyz;
    float range_fade = 1.0 - smoothstep(radius * .64, radius, length(delta.xy));
    float coverage = smoothstep(.27,.56,world_position.y) * hole * range_fade * smoothstep(.0,.32,delta.z);
    if (coverage > fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))) discard;
#endif
    float signal_id = UV2.x;
    float brush = texture(grain,UV).r;
    vec3 pigment = COLOR.rgb * (.52 + .66 * brush);
    ALBEDO = pigment;
    if(signal_id > .1 && signal_id < .5){
        EMISSION = pigment * (signal_id > .3 ? 1.25 : .24 + 1.04 * dusk);
    }
    if(signal_id > .5 && signal_id < .7){
        ALBEDO = mix(vec3(.27,.64,.65),pigment,abyss);
        EMISSION = ALBEDO * (.18 + 1.03*abyss);
    }
    if(signal_id > .7){
        ALBEDO = mix(pigment, vec3(.31,.14,.76), abyss*.86);
        EMISSION = ALBEDO * .16;
    }
}
