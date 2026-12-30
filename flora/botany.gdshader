shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://flora/fade.gdshaderinc"
uniform sampler2D pigment : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D relief : hint_normal,filter_linear_mipmap,repeat_disable;
uniform sampler2D orm : filter_linear_mipmap,repeat_disable;
uniform float height;
uniform float frond;
varying vec3 local;
varying float thin;
varying float tone;
void vertex(){
 coverage=coverage_at(distance(MODEL_MATRIX[3].xyz,INV_VIEW_MATRIX[3].xyz),INSTANCE_CUSTOM.x);
 local=VERTEX;
 thin=step(-.5,UV.y);
 float phase=dot(MODEL_MATRIX[3].xz,vec2(.17,.092));
 float h=clamp(VERTEX.y/height,0.,1.);
 VERTEX.xz+=vec2(1.,.37)*h*h*(.12*sin(TIME*1.68+phase)+.013*thin*UV.y*sin(TIME*4.1+VERTEX.z*2.));
 vec3 radial=normalize(vec3(local.x,.22*height,local.z));
 NORMAL=normalize(mix(NORMAL,radial,.6*thin));
 tone=.91+.11*sin(dot(local,vec3(3.9,2.7,4.5))+phase);
 if(coverage.x==coverage.y) VERTEX=vec3(0.);
}
void fragment(){
 if(hidden_sample(FRAGCOORD.xy,coverage)) discard;
 vec2 bark=vec2(.017+.465*fract(local.x*.63+local.z*.49),fract(local.y*.63));
 vec2 blade=vec2(.75+.231*UV.x,.97-.94*UV.y);
 vec2 coord=mix(bark,blade,thin);
 vec3 dye=texture(pigment,coord).rgb;
 vec3 mask=texture(orm,coord).rgb;
 vec2 slope=texture(relief,coord).rg*2.-1.;
 float u=abs(UV.x);
 float rib=sin((UV.y*8.+u*(2.25-.61*u))*PI);
 float width=.17+.84*sqrt(max(0.,1.-pow(abs(UV.y*1.98-.91),2.)));
 width+=.028*sin(UV.y*79.+UV.x*3.)+.044*(dye.g-.37);
 ALPHA=mix(1.,width-u+.5,thin);
 ALPHA_SCISSOR_THRESHOLD=.5;
 float vein=1.-smoothstep(.004,.043,u);
 float side=(1.-smoothstep(.03,.19,abs(rib)))*(1.-u);
 float fleck=clamp((dye.g-.375)*1.8,-.35,.48);
 vec3 tint=vec3(.97,.92,.84)+fleck*vec3(1.12,.91,.68);
 vec3 tissue=tint*(1.+.34*vein+.16*side+.05*frond*sin(UV.x*27.));
 vec3 wood=dye*vec3(2.28,2.29,2.9);
 ALBEDO=COLOR.rgb*mix(wood,tissue,thin)*tone*mix(.62,1.06,mask.r);
 AO=mix(.68,1.,mask.r);
 ROUGHNESS=clamp(mask.g+.09-.24*thin,.42,.95);
 // The combined surface has no tangent stream. Derive the cotangent frame
 // from the actual projected bark and folded leaf coordinates.
 vec3 dp1=dFdx(VERTEX),dp2=dFdy(VERTEX);
 vec2 st1=dFdx(coord),st2=dFdy(coord);
 vec3 a=cross(dp2,NORMAL),b=cross(NORMAL,dp1);
 vec3 t=a*st1.x+b*st2.x;
 vec3 v=a*st1.y+b*st2.y;
 float inv=inversesqrt(max(max(dot(t,t),dot(v,v)),1e-12));
 NORMAL=normalize(NORMAL+(t*slope.x-v*slope.y)*inv*mix(.54,.25,thin));
}
void light(){
 float n=dot(NORMAL,LIGHT);
 float wrap=max(0.,(n+.34)/1.34);
 float transmission=.19*max(0.,-n)+.10*pow(max(dot(-LIGHT,VIEW),0.),3.);
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*mix(max(0.,n),wrap+transmission,thin)/PI;
}
