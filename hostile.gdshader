shader_type spatial;
// Vertex colours carry linear paint. An alpha of zero marks a lit lens.
#include "res://sky.gdshaderinc"
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;

void fragment(){
 vec3 grime=texture(wear,UV*.37).rgb;
 float lamp=1.-COLOR.a;
 float worn=mix(.70,1.16,grime.g);
 ALBEDO=COLOR.rgb*mix(worn,1.,lamp);
 ROUGHNESS=mix(.60+.32*grime.r,.4,lamp);
 METALLIC=.16*(1.-lamp);
 EMISSION=COLOR.rgb*lamp*mix(3.6,6.,sky_light.w);
}
