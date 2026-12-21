uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float dusk = 0.0;
uniform float abyss = 0.0;
uniform mat3 palette = mat3(1.0);
uniform float bounce = 0.0;
#ifdef ROOF_CUT
uniform float cut = 0.0;
#endif
void vertex(){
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
#ifdef ROOF_CUT
    ALPHA = 1.0 - cut;
#endif
    float signal_id = UV2.x;
    float brush = texture(grain,UV).r;
    vec3 pigment = COLOR.rgb * (.52 + .66 * brush);
    ALBEDO = pigment;
    EMISSION = pigment * bounce * (1.0 - .48*dusk);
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
