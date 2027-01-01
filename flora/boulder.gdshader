shader_type spatial;
// Boulders wear the rock of the landscape they stand in, with moss or dust on top.
uniform sampler2DArray soil_color : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2DArray soil_bump : repeat_enable,filter_linear_mipmap;
const float LAYER=9.;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform vec2 edge=vec2(120.,170.);
#include "res://coast.gdshaderinc"
varying vec3 world;
varying vec3 facing;
varying flat vec3 tint;
varying float deep;
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 VERTEX*=1.-smoothstep(edge.x,edge.y,distance(root,CAMERA_POSITION_WORLD));
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 facing=normalize(mat3(MODEL_MATRIX)*NORMAL);
 tint=INSTANCE_CUSTOM.rgb*(.66+.34*clear_sky(root));
 deep=COLOR.r;
}
void fragment(){
 vec3 n=normalize(facing);
 vec3 w=pow(abs(n),vec3(4.));
 w/=w.x+w.y+w.z;
 vec3 p=world*.30;
 vec3 color=texture(soil_color,vec3(p.zy,LAYER)).rgb*w.x+texture(soil_color,vec3(p.xz,LAYER)).rgb*w.y+texture(soil_color,vec3(p.xy,LAYER)).rgb*w.z;
 color*=5.;
 vec2 a=texture(soil_bump,vec3(p.zy,LAYER)).rg*2.-1.;
 vec2 b=texture(soil_bump,vec3(p.xz,LAYER)).rg*2.-1.;
 vec2 c=texture(soil_bump,vec3(p.xy,LAYER)).rg*2.-1.;
 vec3 bump=vec3(0.,a.y,a.x)*w.x+vec3(b.x,0.,b.y)*w.y+vec3(c.x,c.y,0.)*w.z;
 float patch_of=texture(wear,world.xz*.11+world.y*.07).a;
 float top=smoothstep(.45,.95,n.y+(patch_of-.5)*.8);
 color=mix(color*tint,color.g*tint*vec3(.80,.95,.55),top*.55);
 ALBEDO=color*deep*1.05;
 AO=deep;
 ROUGHNESS=.94;
 SPECULAR=.25;
 NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n+bump*.7),0.)).xyz);
}
