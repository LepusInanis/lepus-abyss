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
    float edge = min(r-5.9,path-1.55);
    float blend = 1.-smoothstep(-.04,.04,edge);
    vec2 tile=mat2(vec2(.8,.6),vec2(-.6,.8))*p / mix(vec2(1.25,.88),vec2(.8,.48),blend);
    tile.x+=mod(floor(tile.y),2.)*.5;
    vec2 cell=floor(tile);
    float rough=fract(52.982*fract(dot(cell,vec2(.06711,.005837))));
    vec2 grout=abs(fract(tile)-.5);
    float seam=max(grout.x,grout.y);
    float aa=clamp(length(fwidth(tile)),.015,.3);
    float line=smoothstep(.47-aa*.4,.49+aa*.4,seam);
    vec3 slate=mix(vec3(.365,.38,.405),vec3(.34,.30,.42),abyss);
    vec3 chalk=mix(vec3(.70,.60,.47),vec3(.56,.53,.64),abyss);
    vec3 stone=mix(slate,chalk,blend);
    float inlay=min(abs(edge-.17),abs(r-5.25));
    float compass=abs(sin(atan(p.y,p.x)*4.)) * r;
    if (r<5.25 && r>2.45) inlay=min(inlay,abs(compass-(5.25-r)*.76));
    vec3 trim=mix(vec3(.88,.71,.41),vec3(.55,.79,.86),abyss);
    stone=mix(stone,trim,1.-smoothstep(.055,.1,inlay));
    ALBEDO=stone*(.93+.18*rough-.26*line);
    ROUGHNESS=.94;
}
