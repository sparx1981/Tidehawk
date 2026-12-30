shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying float thin;
void vertex() {
 float phase = dot(MODEL_MATRIX[3].xz,vec2(.17,.09));
 VERTEX.xz += vec2(1.,.32)*UV.x*(.085*sin(TIME*1.8+phase)+.026*sin(4.2*TIME+VERTEX.z*3.));
 thin=UV.y;
}
void fragment() {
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
