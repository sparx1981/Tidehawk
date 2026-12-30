shader_type spatial;

uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
varying vec2 world_position;

void vertex(){
 world_position=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment(){
 vec4 grain=texture(wear,world_position*.49);
 float patches=texture(wear,world_position*.067).a;
 float concrete=step(.25,COLOR.r);
 float square=step(.75,COLOR.r);
 float damp=smoothstep(.56,.84,patches)*(.37+.63*grain.g);
 vec3 pavement=vec3(.075,.087,.092)*(.78+grain.r*.39-.22*damp);
 vec2 slab=abs(fract(world_position*mix(.66,.43,square))-.5);
 float joint=1.-smoothstep(.462,.493,max(slab.x,slab.y));
 vec3 flags=mix(vec3(.251,.259,.242),vec3(.318,.306,.27),square);
 flags*=.76+.18*grain.r+.15*joint;
 float antialias=max(fwidth(UV.x),.024);
 float divider=(1.-smoothstep(.051,.056+antialias,abs(UV.x)))*step(.52,fract(UV.y*.16));
 float edge=1.-smoothstep(.05,.056+antialias,abs(abs(UV.x)-3.63));
 float crossing=(1.-smoothstep(.26,.38,abs(fract(UV.x*1.18)-.5)))*(1.-smoothstep(3.15,3.72,abs(UV.x)));
 float markings=mix(max(divider,edge)*(1.-COLOR.g),crossing,COLOR.b);
 markings*=smoothstep(.25,.72,grain.a+.18)*(1.-concrete);
 ALBEDO=mix(mix(pavement,flags,concrete),vec3(.63,.60,.51),markings*.81);
 ROUGHNESS=mix(.91-.27*damp,.9,concrete);
}
