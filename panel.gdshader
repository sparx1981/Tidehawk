shader_type spatial;
// Wings, fins and cowlings under a paint job. Factory green keeps its scanned metal.
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
#include "res://livery.gdshaderinc"
varying vec3 local;
varying vec3 facing;
void vertex(){
 // Undo the part's scale so the pattern keeps its size on every panel.
 local=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 facing=abs(NORMAL);
}
void fragment(){
 vec2 map=facing.y>.6?local.xz:(facing.x>.6?local.zy:local.xy);
 vec4 grime=texture(wear,map*.6);
 float chips=smoothstep(.34,.9,grime.b);
 vec3 paint=livery_color(local+vec3(0.,livery==4?.4:0.,1.7))*(.76+.36*grime.r);
 ALBEDO=mix(paint,vec3(.16,.143,.101),chips*.6);
 ROUGHNESS=.62+.17*grime.a;
 METALLIC=.16+chips*.4;
}
