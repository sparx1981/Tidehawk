shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float height;
varying vec3 local;
varying float thin;
void vertex(){
 local=VERTEX;
 thin=step(-.5,UV.y);
 float phase=dot(MODEL_MATRIX[3].xz,vec2(.17,.092));
 float h=clamp(VERTEX.y/height,0.,1.);
 VERTEX.xz+=vec2(1.,.37)*h*h*(.12*sin(TIME*1.68+phase)+.013*thin*UV.y*sin(TIME*4.1+VERTEX.z*2.));
 // Bias the leaf normals toward the outside of the canopy for soft, coherent light.
 vec3 radial=normalize(vec3(local.x,.22*height,local.z));
 NORMAL=normalize(mix(NORMAL,radial,.6*thin));
}
void fragment(){
 float width=.28+.73*sqrt(max(0.,1.-pow(abs(UV.y*2.-.87),2.)));
 ALPHA=mix(1.,width-abs(UV.x)+.5,thin);
 ALPHA_SCISSOR_THRESHOLD=.5;
 float vein=1.-smoothstep(.0,.07,abs(UV.x));
 float groove=sin(dot(local,vec3(49.,1.6,67.))+2.*sin(local.y*3.+local.x*12.));
 ALBEDO=COLOR.rgb*mix(.88+.12*groove,1.+.18*vein,thin);
 ROUGHNESS=.9;
}
void light(){
 float n=dot(NORMAL,LIGHT);
 float wrap=max(0.,(n+.34)/1.34);
 float transmission=.19*max(0.,-n)+.10*pow(max(dot(-LIGHT,VIEW),0.),3.);
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*mix(max(0.,n),wrap+transmission,thin)/PI;
}
