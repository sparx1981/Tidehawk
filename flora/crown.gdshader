shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://flora/fade.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform bool billboard=false;
uniform float span;
uniform float cap_start=.55;
varying float edge;
varying vec3 canopy_normal;
varying float ambient;
#include "res://flora/air.gdshaderinc"
void vertex(){
 coverage=coverage_at(distance(MODEL_MATRIX[3].xyz,INV_VIEW_MATRIX[3].xyz)+30.*INSTANCE_CUSTOM.y,INSTANCE_CUSTOM.x);
 float scale_x=length(MODEL_MATRIX[0].xyz);
 if(billboard){
  vec3 right=normalize(vec3(INV_VIEW_MATRIX[0].x,0.,INV_VIEW_MATRIX[0].z));
  MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(right*scale_x,0.),vec4(0.,length(MODEL_MATRIX[1].xyz),0.,0.),vec4(cross(right,vec3(0.,1.,0.))*scale_x,0.),MODEL_MATRIX[3]);
 }
 float phase=dot(MODEL_MATRIX[3].xz,vec2(.17,.092));
 float sway=clamp(VERTEX.y/span*1.45,0.,1.);
 if(rotor_air.w<0.) {
  VERTEX.x+=sway*sway*(.135*sin(TIME*1.68+phase)+.04*sin(TIME*3.5+phase+VERTEX.x));
 } else {
  vec3 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  vec3 flow=airflow(point,TIME);
  flow.y+=.085*sin(TIME*4.4+phase+VERTEX.z*2.);
  VERTEX+=local_air(mat3(MODEL_MATRIX),flow)*sway*sway*.91;
 }
 // Suppress horizontal crown slices at low angles where their rims look like ledges.
 vec3 eye=INV_VIEW_MATRIX[3].xyz-MODEL_MATRIX[3].xyz;
 float elevation=abs(normalize(eye).y);
 canopy_normal=mat3(VIEW_MATRIX)*normalize(mat3(MODEL_MATRIX)*vec3(VERTEX.x/span, .32, VERTEX.z/span));
 ambient=mix(.42,.86,smoothstep(.04,.68,VERTEX.y/span));
 edge=abs(dot(normalize(mat3(MODELVIEW_MATRIX)*NORMAL),normalize(-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz)));
 if(coverage.x==coverage.y) VERTEX=vec3(0.);
 if(NORMAL.y>.9) edge=.28*smoothstep(cap_start,cap_start+.27,elevation);
}
void fragment(){
 if(hidden_sample(FRAGCOORD.xy,coverage)) discard;
 vec4 c=texture(atlas,UV);
 ALPHA=c.a*smoothstep(.025,.24,edge);
 ALPHA_SCISSOR_THRESHOLD=.40;
 ALBEDO=c.rgb*COLOR.rgb*ambient;
 ROUGHNESS=.93;
 NORMAL=normalize(canopy_normal);
}
void light(){
 float n=dot(NORMAL,LIGHT);
 float transmission=.14*pow(max(dot(-LIGHT,VIEW),0.),3.);
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(max(0.,(n+.35)/1.35)+transmission)/PI;
}
