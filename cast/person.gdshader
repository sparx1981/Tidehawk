shader_type spatial;
// Skin, cloth and gear of a person. One sheet of pictures serves everybody; a vertex colour tints it.
// Its alpha says what a part is made of: 0 a lamp, .5 cloth or skin, 1 metal.
#include "res://sky.gdshaderinc"
#include "res://cast/moves.gdshaderinc"
uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D folds : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform float close_up=0.;   // 1 while a head from cast/near takes the place of this one.
varying vec4 ink;

void vertex(){
 float hand=dot(BINORMAL,cross(NORMAL,TANGENT))<0.?-1.:1.;
 move(VERTEX,NORMAL,TANGENT,UV2,CUSTOM0,CUSTOM1,TIME*1.7+MODEL_MATRIX[3].x*3.);
 BINORMAL=cross(NORMAL,TANGENT)*hand;
 ink=vec4(daylight_of(COLOR.rgb),COLOR.a);
 if(close_up>.5 && abs(COLOR.a-.40)<.05) VERTEX=vec3(0.,1.,0.);
}

void fragment(){
 vec3 seen=texture(cloth,UV).rgb;
 vec3 fold=texture(folds,UV).rgb;
 float metal=step(.75,ink.a);
 float lamp=step(ink.a,.25);
 ALBEDO=min(seen*ink.rgb*3.6,vec3(.95));
 NORMAL_MAP=vec3(fold.rg,1.);
 ROUGHNESS=fold.b*mix(1.,.72,metal);
 METALLIC=metal*.55;
 SPECULAR=.4;
 EMISSION=ink.rgb*lamp*mix(3.6,6.,sky_light.w);
}
