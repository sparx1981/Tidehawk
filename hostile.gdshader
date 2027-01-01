shader_type spatial;
// Vertex colours carry linear paint. See paintwork.gdshaderinc for their alpha.
#include "res://sky.gdshaderinc"
#include "res://paintwork.gdshaderinc"

void fragment(){
 vec3 glow;
 paintwork(UV,COLOR,NORMAL,VERTEX,ALBEDO,ROUGHNESS,METALLIC,glow);
 EMISSION=glow*mix(3.6,6.,sky_light.w);
}
