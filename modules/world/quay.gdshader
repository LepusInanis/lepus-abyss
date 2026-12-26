shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// One opaque surface at the physical quay height. No overlapping street decals.
uniform float abyss = 0.0;
varying vec2 road;
void vertex() { road = VERTEX.xz; }
float lane(vec2 p, vec2 a, vec2 b) {
    vec2 d=b-a;
    return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.0,1.0));
}
void fragment() {
    vec2 p = road;
    float r = length(p);
    float path = min(lane(p, vec2(-35.,0.),vec2(24.,0.)),lane(p,vec2(0.,-15.),vec2(0.,14.)));
    path = min(path,lane(p,vec2(-17.,-7.),vec2(16.,-9.)));
    path = min(path,lane(p,vec2(-20.,9.),vec2(22.,8.)));
    path = min(path,lane(p,vec2(-23.7,-26.),vec2(-24.,0.)));
    path = min(path,lane(p,vec2(-24.,-18.),vec2(-7.,-8.)));
    path = min(path,lane(p,vec2(0.,14.),vec2(-14.,20.)));
    path = min(path,lane(p,vec2(0.,14.),vec2(11.,22.)));
    path = min(path,lane(p,vec2(15.,-10.),vec2(17.,8.)));
    path = min(path,lane(p,vec2(-13.,-6.),vec2(-13.,8.)));
    path = min(path,lane(p,vec2(-27.,14.),vec2(27.,14.)));
    path = min(path,lane(p,vec2(-7.,-30.),vec2(-7.,-8.)));
    path = min(path,lane(p,vec2(7.,-29.),vec2(7.,-8.)));
    path = min(path,lane(p,vec2(20.,-19.),vec2(28.,-19.)));
    float edge = min(r-5.9,path-1.55);
    float pixel = max(.009, length(fwidth(p)));
    float blend = 1.-smoothstep(-.06-pixel,.06+pixel,edge);
    // Quantise the course, not the colour gradient. Changing tile scale
    // continuously across a street edge used to stretch the mortar lines.
    vec2 tile=mat2(vec2(.8,.6),vec2(-.6,.8))*p / mix(vec2(1.25,.88),vec2(.8,.48),step(0.0,-edge));
    tile.x+=mod(floor(tile.y),2.)*.5 + .14*fract(floor(tile.y)*.31);
    // Derivatives of unwrapped metres stay stable across staggered joints.
    float aa=clamp(pixel*mix(1.15,1.8,blend),.012,.27);
    vec2 cell=floor(tile);
    float rough=fract(52.982*fract(dot(cell,vec2(.06711,.005837))));
    vec2 grout=abs(fract(tile)-.5);
    float seam=max(max(grout.x,grout.y),.64*(grout.x+grout.y)-.10);
    float bevel=smoothstep(.41-aa*.4,.48+aa*.4,seam);
    float dapple=sin(p.x*1.1+p.y*.4)*sin(p.y*.9-p.x*.6);
    float patina=smoothstep(.25,.9,dapple)*smoothstep(.35,1.4,edge);
    float line=smoothstep(.47-aa*.4,.49+aa*.4,seam);
    vec3 slate=mix(vec3(.395,.43,.47),vec3(.34,.30,.42),abyss);
    vec3 chalk=mix(vec3(.69,.59,.48),vec3(.56,.53,.64),abyss);
    vec3 stone=mix(slate,chalk,blend);
    stone=mix(stone,vec3(.28,.40,.34),patina*.44);
    stone*=.97+.05*dapple;
    float inlay=min(abs(edge-.17),abs(r-5.25));
    float compass=abs(sin(atan(p.y,p.x)*4.)) * r;
    if (r<5.25 && r>2.45) inlay=min(inlay,abs(compass-(5.25-r)*.76));
    vec3 trim=mix(vec3(.88,.71,.41),vec3(.55,.79,.86),abyss);
    float rim=1.-smoothstep(.05-pixel*.5,.09+pixel*.5,inlay);
    float curb=1.-smoothstep(.11,.14+pixel,inlay);
    stone*=.90+.19*rough-.29*line+.055*bevel*sign(fract(tile.y)-.5);
    stone=mix(stone,slate*.68,curb*.68);
    ALBEDO=mix(stone,trim*(.83+.12*rough),rim);
    ROUGHNESS=.94;
}
