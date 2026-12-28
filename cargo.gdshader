shader_type spatial;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform sampler2D relief : hint_normal,repeat_enable,filter_linear_mipmap;
uniform vec3 paint : source_color;
varying vec3 local;
varying vec3 side;
void vertex(){ local=VERTEX; side=abs(NORMAL); }
void fragment(){
 vec2 q=UV*vec2(1.6,2.3);
 vec4 w=texture(wear,q);
 vec2 p=abs(UV-.5);
 float edge=max(p.x,p.y);
 float seam=smoothstep(.445,.462,edge);
 float corrugation=sin((local.z*16.+.5)*6.283);
 float raised=smoothstep(-.6,.63,corrugation);
 float rust=smoothstep(.66,.97,w.b*.9+w.a*.56+edge*.4+seam*.17);
 float streak=texture(wear,UV*vec2(4.,.52)).a;
 vec3 base=paint*(.63+.32*w.r+.12*streak);
 base*=mix(.74+.26*raised,.89,clamp(side.z+seam,0.,1.));
 base*=1.-.52*smoothstep(.455,.47,edge)*(1.-smoothstep(.476,.49,edge));
 base*=mix(.5,1.,smoothstep(-.5,-.16,local.y));
 base=mix(base,vec3(.22,.069,.023),rust);
 // Faded handling bands and hazard tabs on end doors.
 if(side.z>.5){
  float bar=step(abs(abs(local.x)-.27),.015);
  base=mix(base,vec3(.24,.25,.21),bar);
  base*=1.-.63*step(abs(local.x),.012);
  if(local.y>.19 && local.y<.29 && local.x>.04 && local.x<.2){
   base=mix(vec3(.036),vec3(.79,.53,.09),step(0.,sin((local.x+local.y)*117.)))*w.r;
  }
 }
 ALBEDO=base;
 NORMAL_MAP=texture(relief,q).rgb;
 NORMAL_MAP_DEPTH=.17;
 METALLIC=.26*(1.-rust);
 ROUGHNESS=.36+.46*w.g;
 AO=w.r;
}
