shader_type spatial;
uniform sampler2D skin_color : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D skin_normal : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D skin_orm : repeat_enable,filter_linear_mipmap;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
#include "res://coast.gdshaderinc"
#include "res://livery.gdshaderinc"
varying vec3 local;
varying vec3 world;
void vertex(){
 local=VERTEX;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float band(float x,float width,float aa){
 return 1.-smoothstep(max(0.,width-aa),width+aa,abs(x));
}
void fragment(){
 // The longitudinal UV unwrap keeps the tail seams and fasteners attached during banking.
 vec2 uv=vec2(UV.x*4.,local.z);
 vec2 map=uv*vec2(.59,.42);
 vec3 coat=texture(skin_color,map).rgb;
 vec3 orm=texture(skin_orm,map).rgb;
 vec4 grime=texture(wear,map*.86);
 vec2 pitch=vec2(.5,.61);
 vec2 seam=abs(fract(uv/pitch+.06)-.5)*pitch;
 vec2 aa=max(vec2(.003),fwidth(uv)*.65);
 float groove=max(band(seam.x,.007,aa.x),band(seam.y,.007,aa.y));
 float rivet=band(seam.y-.037,.013,aa.y)*band(abs(fract(uv.x*10.)-.5)*.1,.012,aa.x);
 float chips=smoothstep(.26,.87,grime.b+groove*.31);
 vec3 paint=(livery>0?livery_color(local):coat*vec3(.93,.93,1.02))*(.76+.36*grime.r);
 // Weathered identification stripes, a matte belly and exhaust staining.
 float stripe=band(local.z-2.74,.14,aa.y)+band(local.z-2.995,.041,aa.y);
 float belly=1.-smoothstep(-.48,-.19,local.y);
 float stain=exp(-abs(local.z-1.6)*1.3)*smoothstep(.19,.58,local.y);
 paint=mix(paint,vec3(.62,.32,.054),livery>0?0.:stripe*(1.-chips)*.82);
 paint=mix(paint,vec3(.031,.039,.038),belly*(livery>0?(livery==4?0.:.35):.81));
 if(livery==4) paint=shark_face(local,paint);
 paint=mix(paint,vec3(.16,.143,.101),chips*.74);
 paint*=1.-.45*groove-.42*stain;
 ALBEDO=(paint+rivet*.072)*(.74+.26*clear_sky(world));
 AO=orm.r*(1.-groove*.41);
 ROUGHNESS=clamp(orm.g*.8+.19*stain+.17*grime.a-.24*chips,.25,.91);
 METALLIC=.18+chips*.57;
 NORMAL_MAP=texture(skin_normal,map).rgb;
 NORMAL_MAP_DEPTH=.71;
}
