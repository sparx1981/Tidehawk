shader_type spatial;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform sampler2D relief : hint_normal,repeat_enable,filter_linear_mipmap;
uniform vec3 paint : source_color;
varying vec3 local;
varying vec3 side;
varying vec3 face_normal;
void vertex(){ local=VERTEX; face_normal=NORMAL; side=abs(NORMAL); }
void fragment(){
 vec2 q=UV*vec2(1.6,2.3);
 vec4 w=texture(wear,q);
 // Use distances to the actual panel frame instead of edges of the UV atlas.
 vec3 bound=abs(local)*(1.-side);
 float edge=max(bound.x,max(bound.y,bound.z));
 float seam=smoothstep(.445,.462,edge);
 float corrugation=sin((local.z*16.+.5)*6.283);
 float raised=smoothstep(-.6,.63,corrugation);
 float height=local.y+.5;
 float roof=smoothstep(.45,.9,face_normal.y);
 float vertical=1.-side.y;
 float across=dot(local.xz,vec2(side.z,side.x));
 vec4 drainage=texture(wear,vec2(across*4.2+paint.r,height*.47));
 float gutter=smoothstep(.53,.8,drainage.a);
 float streak=vertical*gutter*smoothstep(.12,.81,height+.31*w.a);
 float rust=smoothstep(.69,1.03,w.b*.63+w.a*.38+seam*.32+streak*.51);
 float salt=vertical*(1.-smoothstep(.03,.25,height))*
            smoothstep(.31,.71,drainage.r+.14*w.a);
 float scuff=vertical*smoothstep(.79,.94,w.b+seam*.24)*
             smoothstep(.09,.19,height)*(1.-smoothstep(.49,.73,height));
 vec3 base=paint*(.68+.35*w.r-.25*streak);
 vec3 faded=mix(base,vec3(dot(base,vec3(.28,.56,.16))),.31)+.042;
 base=mix(base,faded,roof*(.54+.46*w.a));
 base*=mix(.74+.26*raised,.89,clamp(side.z+seam,0.,1.));
 base*=1.-.52*smoothstep(.455,.47,edge)*(1.-smoothstep(.476,.49,edge));
 base*=mix(.5,1.,smoothstep(-.5,-.16,local.y));
 base=mix(base,vec3(.21,.055,.019),rust);
 base=mix(base,vec3(.46,.41,.30),salt*.38);
 base=mix(base,vec3(.25,.24,.21),scuff*(1.-rust)*.72);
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
 METALLIC=mix(.14,.72,scuff)*(1.-max(rust,salt));
 ROUGHNESS=clamp(.44+.35*w.g+.31*rust+.18*salt-.27*scuff,.29,.96);
 AO=w.r*(1.-.19*streak);
}
