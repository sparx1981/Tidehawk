shader_type spatial;

#include "res://road_surface.gdshaderinc"
#include "res://squall.gdshaderinc"
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face=MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment(){
 vec2 world_position=world.xz;
 vec3 n=normalize(face);
 if(n.y<0.) n=-n;
 vec3 w=projection(n);
 vec3 uv=relief_position(world*.49,CAMERA_POSITION_WORLD-world,n,w,.004);
 vec3 stone=sample_bank(macro_map,uv,w);
 vec3 fine=sample_bank(detail_map,uv*3.81,w);
 vec4 grain_sample=texture(grain,world_position*.49);
 float patches=weather(world_position).y;
 float concrete=step(.25,COLOR.r);
 float square=step(.75,COLOR.r);
 float damp=squall_strength(world_position);
 vec3 pavement=vec3(.075,.087,.092)*(.78+grain_sample.r*.39-.22*damp);
 vec2 slab=abs(fract(world_position*mix(.66,.43,square))-.5);
 float joint=1.-smoothstep(.462,.493,max(slab.x,slab.y));
 vec3 flags=mix(vec3(.251,.259,.242),vec3(.318,.306,.27),square);
 flags*=.76+.18*grain_sample.r+.15*joint;
 float antialias=max(fwidth(UV.x),.024);
 float divider=(1.-smoothstep(.051,.056+antialias,abs(UV.x)))*step(.52,fract(UV.y*.16));
 float edge=1.-smoothstep(.05,.056+antialias,abs(abs(UV.x)-3.63));
 float crossing=(1.-smoothstep(.26,.38,abs(fract(UV.x*1.18)-.5)))*(1.-smoothstep(3.15,3.72,abs(UV.x)));
 float markings=mix(max(divider,edge)*(1.-COLOR.g),crossing,COLOR.b);
 markings*=smoothstep(.25,.72,grain_sample.a+.18)*(1.-concrete);
 float cut=(1.-joint)*concrete;
 vec3 road=mix(pavement,flags,concrete)*(.71+.36*patches+.22*stone.b)*(.64+.72*fine.b);
 ALBEDO=mix(road,vec3(.63,.60,.51),markings*.81)*(1.-.23*damp);
 ROUGHNESS=mix(mix(mix(.68,.82,concrete),.5,markings),.19,damp);
 AO=(.91+.09*stone.r)*(1.-cut*.37)*(1.-.19*concrete*smoothstep(.77,.94,slab.x+slab.y));
 vec2 bump=(fine.rg-.5)*mix(.42,.28,concrete);
 bump+=sign(fract(world_position*mix(.66,.43,square))-.5)*smoothstep(vec2(.45),vec2(.49),slab)*concrete*.15;
 NORMAL=normalize(mat3(VIEW_MATRIX)*road_normal(n,w,bump,1.));
}
