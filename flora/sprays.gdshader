shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://flora/fade.gdshaderinc"
uniform sampler2D pigment : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D relief : hint_normal,filter_linear_mipmap,repeat_disable;
uniform sampler2D orm : filter_linear_mipmap,repeat_disable;
uniform float height;
uniform bool palm_blade=false;
uniform sampler2D spray : filter_linear_mipmap,repeat_disable;
uniform vec3 leaf_tint;
varying vec3 local;
varying float thin;
varying float tone;
#include "res://flora/air.gdshaderinc"
void vertex(){
 coverage=coverage_at(distance(MODEL_MATRIX[3].xyz,INV_VIEW_MATRIX[3].xyz)+30.*INSTANCE_CUSTOM.y,INSTANCE_CUSTOM.x);
 local=VERTEX;
 thin=step(-.5,UV.y);
 float phase=dot(MODEL_MATRIX[3].xz,vec2(.17,.092));
 float h=clamp(VERTEX.y/height,0.,1.);
 if(rotor_air.w<0.) {
  VERTEX.xz+=vec2(1.,.37)*h*h*(.12*sin(TIME*1.68+phase)+.013*thin*UV.y*sin(TIME*4.1+VERTEX.z*2.));
 } else {
  vec3 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  vec3 flow=airflow(point,TIME);
  flow.y+=.085*sin(TIME*4.4+phase+VERTEX.z*2.);
  VERTEX+=local_air(mat3(MODEL_MATRIX),flow)*h*h*(.88+.16*thin*UV.y);
 }
 if(palm_blade && thin>.5){
  float ripple=sin(TIME*5.2+phase+dot(local,vec3(1.3,2.,1.8)));
  VERTEX.y+=UV.y*(.046*ripple-.055);
 }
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
 // Preserve the thin silhouettes as individual leaflets shrink below a pixel.
 vec2 sheet=vec2(.5+.5*UV.x,UV.y);
 vec4 detail=texture(spray,sheet);
 float footprint=max(fwidth(sheet.x),fwidth(sheet.y));
 if(palm_blade){
  // Taper the individual pinnae without making distant blade tips flicker.
  float opening=1.-smoothstep(.08,.27,footprint);
  detail.a*=1.-opening*smoothstep(.77-.36*UV.y,.97-.36*UV.y,abs(UV.x));
  detail.r+=.09*sin(dot(local,vec3(6.,2.,3.)))+.055*UV.x;
 }
 ALPHA=mix(1.,detail.a,thin);
 ALPHA_SCISSOR_THRESHOLD=mix(.48,.25,smoothstep(.015,.095,footprint));
 float fleck=clamp((dye.g-.375)*1.8,-.35,.48);
 vec3 tint=vec3(.97,.92,.84)+fleck*vec3(1.12,.91,.68);
 vec3 tissue=tint*leaf_tint*(.31+1.14*detail.r)*mix(vec3(.82,.96,1.14),vec3(1.27,1.03,.76),detail.g);
 slope.x+=thin*.68*(detail.b-.5);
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
