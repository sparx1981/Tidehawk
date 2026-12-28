shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
varying float thickness;
void fragment(){
 vec4 surface=texture(wear,UV);
 thickness=clamp(.28+surface.a*.5+.18*abs(sin(UV.x*60.)),.2,1.);
 ALBEDO=vec3(.11,.19,.039)*surface.r*COLOR.rgb;
 ROUGHNESS=surface.g;
 AO=surface.r;
}
void light(){
 // Thin-sheet approximation of diffuse transmission through leaf tissue.
 float ndl=dot(NORMAL,LIGHT);
 vec3 scatter=exp(-thickness*vec3(2.4,1.15,4.2))*max(-ndl,0.);
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(vec3(max(ndl,0.))+scatter)/PI;
}
