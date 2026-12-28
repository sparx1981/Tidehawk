shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sand_color : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D sand_normal : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D sand_orm : repeat_enable,filter_linear_mipmap;
uniform sampler2D grass_color : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grass_normal : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D grass_orm : repeat_enable,filter_linear_mipmap;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 if(CAMERA_POSITION_WORLD.y<0. && world.y<0.)discard;
 vec2 p=world.xz;
 vec4 fine=texture(wear,p*.18);
 vec4 broad=texture(wear,p*.024);
 float h=world.y+.28*(fine.a-.5);
 float turf=smoothstep(.72,1.06,h+(broad.a-.5)*.62);
 vec2 s=p*.21;
 vec2 g=p*.066;
 vec3 base=mix(texture(sand_color,s).rgb*vec3(1.64,1.52,1.32),texture(grass_color,g).rgb*vec3(.55,.81,.61),turf);
 vec3 orm=mix(texture(sand_orm,s).rgb,texture(grass_orm,g).rgb,turf);
 float dry=smoothstep(.03,.44,h);
 ALBEDO=base*mix(.56,1.,dry)*COLOR.r*(.76+.44*broad.a);
 AO=orm.r*COLOR.r;
 ROUGHNESS=mix(.29,orm.g,dry);
 NORMAL_MAP=mix(texture(sand_normal,s).rgb,texture(grass_normal,g).rgb,turf);
 NORMAL_MAP_DEPTH=.83;
 float t=TIME*.65;
 vec2 q=p*3.+sin(p.yx*2.+t);
 float beam=pow(1.-abs(sin(q.x+t)*.52+cos(q.y-t)*.48),12.);
 EMISSION=vec3(.12,.42,.33)*beam*smoothstep(-3.,0.,world.y)*step(world.y,0.);
}
