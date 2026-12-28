shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sand_color : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D sand_normal : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D sand_orm : repeat_enable,filter_linear_mipmap;
uniform sampler2D grass_color : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grass_normal : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D grass_orm : repeat_enable,filter_linear_mipmap;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform sampler2D contact : filter_linear,repeat_disable;
uniform sampler2D swell : repeat_enable,filter_linear_mipmap;
#include "res://coast.gdshaderinc"
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 if(CAMERA_POSITION_WORLD.y<0. && world.y<0.)discard;
 vec2 p=world.xz;
 vec4 fine=texture(wear,p*.18);
 vec4 broad=texture(wear,p*.024);
 float h=world.y+.28*(fine.a-.5);
 float turf=smoothstep(.72,1.06,h+(broad.a-.5)*.62);
 float shade=texture(contact,p*(10./1024.)+.5).r;
 float sunlight=.66+.34*clear_sky(world);
 vec2 s=p*.21;
 vec2 g=p*.066;
 vec3 base=mix(texture(sand_color,s).rgb*vec3(1.35,1.27,1.15),texture(grass_color,g).rgb*vec3(.45,.64,.54),turf);
 vec3 orm=mix(texture(sand_orm,s).rgb,texture(grass_orm,g).rgb,turf);
 float dry=smoothstep(.08,.49,h+.037*sin(p.x*2.+p.y+TIME*.8));
 base*=shade*sunlight;
 base*=1.-.32*exp(-abs(h-.35)*14.)*fine.g;
 ALBEDO=base*mix(.56,1.,dry)*COLOR.r*(.76+.44*broad.a);
 AO=orm.r*COLOR.r*shade;
 ROUGHNESS=mix(.29,orm.g,dry);
 NORMAL_MAP=mix(texture(sand_normal,s).rgb,texture(grass_normal,g).rgb,turf);
 NORMAL_MAP_DEPTH=.83;
 // Intersect two scales of focused rays, then attenuate below the surface.
 vec2 uv=(p+to_sun.xz*world.y*.68)*.14;
 float a=texture(swell,uv-vec2(.031,.052)*TIME).b;
 float b=texture(swell,uv.yx*1.87-vec2(.068,.019)*TIME).b;
 float beam=smoothstep(.24,.97,a*.77+b*.68);
 EMISSION=vec3(.09,.31,.23)*beam*sunlight*shade*smoothstep(-3.4,-.45,world.y)*(1.-smoothstep(-.25,.03,world.y));
}
