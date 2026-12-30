shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://flora/air.gdshaderinc"
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 float fade=1.-smoothstep(20.,29.,distance(root.xz,rotor_air.xz));
 vec3 air=airflow(root,TIME);
 float ripple=sin(TIME*5.3+root.x*2.7+root.z+UV.x*12.);
 vec2 bend=air.xz*.67+vec2(.056,.027)*ripple;
 float y=VERTEX.y;
 vec3 offset=vec3(bend.x,-min(.86,dot(bend,bend)*.59-air.y*.67),bend.y);
 VERTEX+=transpose(mat3(MODEL_MATRIX))*offset*UV.y*y/max(length(MODEL_MATRIX[1].xyz),.001);
 VERTEX*=fade;
 COLOR.rgb*=mix(vec3(.18,.225,.09),vec3(1.04,1.,.73),UV.y)*(.92+.08*ripple);
 NORMAL=vec3(0.,1.,0.);
}
void fragment(){
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.89;
}
void light(){
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(.34+.66*abs(dot(NORMAL,LIGHT)))/PI;
}
