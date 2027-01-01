shader_type spatial;
#include "res://sky.gdshaderinc"
void fragment(){
 bool lens=COLOR.r>.90 && COLOR.b<.52;
 bool glass=COLOR.b>.095 && COLOR.r<.05;
 bool chrome=COLOR.r>.25 && COLOR.r<.30 && COLOR.b>.26;
 ALBEDO=COLOR.rgb;
 METALLIC=chrome ? .91 : .025;
 ROUGHNESS=chrome ? .20 : (glass ? .14 : (COLOR.r<.025 ? .91 : .50));
 EMISSION=lens ? COLOR.rgb*mix(1.85,7.,sky_light.w) : vec3(0.);
}
