shader_type spatial;
#include "res://flora/air.gdshaderinc"
uniform vec3 pigment : source_color;
uniform bool whole;
void vertex(){
 vec3 pivot=MODEL_MATRIX[3].xyz;
 float flex=whole ? smoothstep(-.72,.55,VERTEX.y) : smoothstep(-.56,.45,VERTEX.y);
 vec3 air=airflow(pivot,TIME);
 VERTEX+=local_air(mat3(MODEL_MATRIX),air)*flex*(whole ? .84 : .57);
}
void fragment(){
 ALBEDO=pigment*COLOR.rgb;
 ROUGHNESS=.94;
}
