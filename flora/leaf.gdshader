shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://flora/fade.gdshaderinc"
varying float thin;
#include "res://flora/air.gdshaderinc"
void vertex() {
 coverage=coverage_at(distance(MODEL_MATRIX[3].xyz,INV_VIEW_MATRIX[3].xyz),INSTANCE_CUSTOM.x);
 float phase = dot(MODEL_MATRIX[3].xz,vec2(.17,.09));
 if(rotor_air.w<0.) {
  VERTEX.xz += vec2(1.,.32)*UV.x*(.085*sin(TIME*1.8+phase)+.026*sin(4.2*TIME+VERTEX.z*3.));
 } else {
  vec3 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  vec3 flow=airflow(point,TIME);
  flow.y+=.085*sin(TIME*4.4+phase+VERTEX.z*2.);
  VERTEX+=local_air(mat3(MODEL_MATRIX),flow)*UV.x*.49;
 }
 thin=UV.y;
}
void fragment() {
 if(hidden_sample(FRAGCOORD.xy,coverage)) discard;
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.91;
 if(!FRONT_FACING) NORMAL=-NORMAL;
}
void light(){
 float n=dot(NORMAL,LIGHT);
 float wrap=max(0.,(n+.32)/1.32);
 float through=max(0.,-n)*thin*.29;
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(mix(max(0.,n),wrap,thin)+through)/PI;
}
