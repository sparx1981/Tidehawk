shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D crown : source_color, filter_linear_mipmap;
void vertex(){
 float s=length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*s,0.),vec4(0.,s,0.,0.),vec4(INV_VIEW_MATRIX[2].xyz*s,0.),MODEL_MATRIX[3]);
}
void fragment(){
 vec4 c=texture(crown,UV);
 ALBEDO=c.rgb*COLOR.rgb;
 ALPHA=c.a;
 ALPHA_SCISSOR_THRESHOLD=.29;
 NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.1,1.,.15));
 ROUGHNESS=.91;
}
