shader_type spatial;
// An eye from close by: a clear bulge over a coloured ring that lies deeper, a white that darkens under
// the lids, and a wet line along the lower one.
#include "res://sky.gdshaderinc"
#include "res://cast/moves.gdshaderinc"
uniform sampler2D iris : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float which=0.;
uniform vec3 flesh=vec3(.55,.28,.22);
varying vec3 mark;       // Open to the light, wet line, and where the colour ends.

void vertex(){
 move(VERTEX,NORMAL,TANGENT,UV2,CUSTOM0,CUSTOM1,TIME*1.7+MODEL_MATRIX[3].x*3.);
 mark=COLOR.rgb;
}

void fragment(){
 vec3 n=normalize(NORMAL);
 float open=mark.r;
 vec3 sky_side=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz;
 vec3 mirrored=mix(sky_low.rgb,sky_high.rgb,clamp(sky_side.y*1.3,0.,1.))*mix(.22,1.,smoothstep(-.1,.25,sky_side.y));
 if(mark.g>.1 && mark.g<.4){
  // The dark behind lips that are not quite closed.
  ALBEDO=vec3(.020,.006,.005);
  ROUGHNESS=.6;
  SPECULAR=.1;
  AO=.2;
 }else if(mark.g>.5){
  ALBEDO=mix(flesh,vec3(.78,.66,.62),UV.y*.8)*(.55+.45*open);
  ROUGHNESS=.10;
  SPECULAR=.55;
  RADIANCE=vec4(mirrored*open,.9);
 }else{
  vec2 p=(UV-.5)*2.;
  float ring=mark.b;
  float r=length(p);
  vec3 t=normalize(TANGENT);
  vec3 b=normalize(BINORMAL);
  // Look through the bulge at a disc that lies behind it.
  vec3 v=VIEW;
  vec2 slant=vec2(dot(v,t),dot(v,b))/max(dot(v,n),.35);
  float under=1.-smoothstep(ring*.72,ring*1.05,r);
  vec2 q=p-slant*ring*.30*under;
  float d=length(q);
  // The picture has its ring at .40 of the way out.
  float out_=d<ring?d/ring*.402:.402+(d-ring)/(1.-ring)*.50;
  vec2 cell=vec2(mod(which,2.),floor(which*.5))*.5;
  vec3 seen=texture(iris,cell+.25+normalize(q+1e-5)*vec2(1.,-1.)*out_*.246).rgb;
  float inside=1.-smoothstep(ring*.90,ring*1.06,d);
  float hole=1.-smoothstep(ring*.33,ring*.38,d);
  vec3 white=mix(seen,vec3(.66,.60,.56),.45)*mix(vec3(.86,.66,.60),vec3(1.),smoothstep(1.,.55,r));
  // The colour is brighter on the side away from the light, and dark at its rim.
  vec3 colour=seen*1.55*(1.-hole*.96);
  ALBEDO=mix(white*.47,colour,inside)*mix(vec3(.16,.10,.09),vec3(1.),pow(smoothstep(.0,.9,open),1.3));
  ROUGHNESS=mix(.16,.05,inside);
  SPECULAR=.34;
  RADIANCE=vec4(mirrored*smoothstep(.15,.8,open)*smoothstep(-.05,.5,sky_side.y),.95);
 }
}
