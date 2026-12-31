shader_type sky;
#include "res://marine.gdshaderinc"
uniform sampler2D panorama : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D weather_map : repeat_enable,filter_linear_mipmap;
void sky(){
 if(AT_CUBEMAP_PASS){
  // Retain the original environmental lighting without projecting its beach.
  COLOR=texture(panorama,SKY_COORDS).rgb*.53;
 } else {
  float h=EYEDIR.y;
  vec3 sky_color=mix(marine_air(h),vec3(.106,.38,.78),smoothstep(.01,.42,h));
  if(h>.02){
   vec2 uv=EYEDIR.xz*.19/(h+.045);
   float cloud=textureLod(weather_map,uv,2.).a*.71+textureLod(weather_map,uv*3.7,1.).a*.29;
   sky_color=mix(sky_color,vec3(1.19,1.22,1.25),smoothstep(.51,.77,cloud)*smoothstep(.02,.19,h)*.72);
  }
  COLOR=sky_color;
 }
}
