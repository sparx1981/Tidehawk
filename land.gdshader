shader_type spatial;
render_mode cull_disabled;
uniform sampler2D relief : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 if(CAMERA_POSITION_WORLD.y<0. && world.y<0.)discard;
 vec2 p=world.xz;
 vec4 fine=texture(wear,p*.18);
 vec4 broad=texture(wear,p*.024);
 float h=world.y+.35*(fine.a-.5);
 vec3 sand=mix(vec3(.14,.095,.06),vec3(.49,.33,.16),smoothstep(-.2,.62,h));
 vec3 grass=mix(vec3(.038,.054,.016),vec3(.28,.29,.084),broad.a);
 vec3 base=mix(sand,grass,smoothstep(.65,1.03,h+broad.a*.32));
 base=mix(base,vec3(.15,.135,.12),smoothstep(.12,.42,1.-abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y)));
 ALBEDO=base*fine.r*(.45+broad.a)*COLOR.r;
 AO=fine.r*COLOR.r;
 ROUGHNESS=fine.g;
 NORMAL_MAP=texture(relief,p*.18).rgb;
 NORMAL_MAP_DEPTH=.64;
 float t=TIME*.65;
 vec2 q=p*3.+sin(p.yx*2.+t);
 float beam=pow(1.-abs(sin(q.x+t)*.52+cos(q.y-t)*.48),12.);
 EMISSION=vec3(.09,.29,.23)*beam*smoothstep(-2.,0.,world.y)*step(world.y,0.);
}
