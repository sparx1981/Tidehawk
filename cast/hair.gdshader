shader_type spatial;
render_mode cull_disabled;
// Hair and brows: strips with the strands painted on, lit as one soft shape.
#include "res://cast/moves.gdshaderinc"
uniform sampler2D strands : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform float close_up=0.;
varying vec3 ink;

void vertex(){
 move(VERTEX,NORMAL,TANGENT,UV2,CUSTOM0,CUSTOM1,TIME*1.7+MODEL_MATRIX[3].x*3.);
 ink=daylight_of(COLOR.rgb);
 if(close_up>.5) VERTEX=vec3(0.,1.,0.);
}

void fragment(){
 vec4 seen=texture(strands,UV);
 ALBEDO=min(seen.rgb*ink*3.6,vec3(.9));
 if(!FRONT_FACING) NORMAL=-NORMAL;
 // Far away the strands melt together, so less is cut out.
 float far=max(0.,log2(max(length(dFdx(UV*vec2(textureSize(strands,0)))),length(dFdy(UV*vec2(textureSize(strands,0)))))));
 ALPHA=seen.a*(1.+far*.30);
 ALPHA_SCISSOR_THRESHOLD=.42;
 ROUGHNESS=.58;
 SPECULAR=.3;
}
