uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float dusk = 0.0;
uniform float abyss = 0.0;
#ifdef ROOF_CUT
uniform float cut = 0.0;
#endif
void vertex(){
    if (OUTPUT_IS_SRGB) {
        COLOR.rgb = pow(COLOR.rgb, vec3(0.454545));
    }
}
void fragment(){
#ifdef ROOF_CUT
    if (cut > 0.0 && fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711056,0.00583715)))) < cut) {
        discard;
    }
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
        ALBEDO = mix(pigment, vec3(.24,.21,.55), abyss*.72);
        EMISSION = ALBEDO * .16;
    }
}
