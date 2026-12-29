shader_type spatial;
uniform sampler2D baked_color : source_color,filter_linear_mipmap;
uniform sampler2D baked_normal : hint_normal,filter_linear_mipmap;
uniform sampler2D baked_orm : filter_linear_mipmap;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
varying vec3 local;
varying vec3 side;
void vertex(){ local=VERTEX; side=abs(NORMAL); }
void fragment(){
 vec3 base=texture(baked_color,UV).rgb;
 vec3 orm=texture(baked_orm,UV).rgb;
 // Use the v0.10 container's panel relief and handling markings in both shots.
 vec3 bound=abs(local)*(1.-side);
 float edge=max(bound.x,max(bound.y,bound.z));
 float seam=smoothstep(.445,.462,edge);
 float corrugation=sin((local.z*16.+.5)*6.283);
 float raised=smoothstep(-.6,.63,corrugation);
 base*=mix(.74+.26*raised,.89,clamp(side.z+seam,0.,1.));
 base*=1.-.52*smoothstep(.455,.47,edge)*(1.-smoothstep(.476,.49,edge));
 if(side.z>.5){
  float bar=step(abs(abs(local.x)-.27),.015);
  base=mix(base,vec3(.24,.25,.21),bar);
  base*=1.-.63*step(abs(local.x),.012);
  if(local.y>.19 && local.y<.29 && local.x>.04 && local.x<.2){
   base=mix(vec3(.036),vec3(.79,.53,.09),step(0.,sin((local.x+local.y)*117.)))
        *texture(wear,UV*vec2(1.6,2.3)).r;
  }
 }
 ALBEDO=base;
 AO=orm.r;
 ROUGHNESS=orm.g;
 METALLIC=orm.b;
 NORMAL_MAP=texture(baked_normal,UV).rgb;
 NORMAL_MAP_DEPTH=.58;
}
