shader_type spatial;
render_mode cull_disabled;
// A printed sheet: pasted on a board, or hanging as a banner. It takes the same wounds as a wall.
#include "res://sky.gdshaderinc"
#include "res://walls/wounds.gdshaderinc"
uniform sampler2D sheet : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D wear : filter_linear_mipmap,repeat_enable;
uniform float cloth=0.;      // 1 for a banner, which moves in the wind.
varying vec3 spot;

void vertex(){
 spot=VERTEX;
 if(cloth>0.){
  float loose=COLOR.r;       // 0 at the rope, 1 at the free end.
  float t=TIME*1.7;
  float wave=sin(VERTEX.y*.9+t)*.55+sin(VERTEX.y*1.7-t*1.4+VERTEX.x*1.3)*.3+sin(t*.6)*.5;
  VERTEX.z+=loose*(.10+.20*wave);
  NORMAL=normalize(vec3(-.18*loose*cos(VERTEX.y*1.7-t*1.4+VERTEX.x*1.3),-.20*loose*cos(VERTEX.y*.9+t),NORMAL.z));
 }
 if(crumple>0.) VERTEX=toppled(VERTEX);
}

void fragment(){
 ALBEDO=texture(sheet,UV).rgb;
 ROUGHNESS=.86;
 SPECULAR=.25;
 if(!FRONT_FACING){ NORMAL=-NORMAL; ALBEDO*=.42; }
 if(wound_count>0 || wrecked>0.){
  vec4 grain=texture(wear,spot.xy*.31);
  vec4 hurt=injuries(spot,grain.r);
  if(hurt.x>-.01) discard;
  vec2 pit=pocks(spot.xy,hurt.w);
  if(pit.x>.5) discard;
  float soot=max(hurt.y,wrecked*.7*grain.g);
  ALBEDO=mix(ALBEDO,vec3(.02,.017,.015),soot*.9);
  float rim=smoothstep(-.14,-.02,hurt.x);
  ALBEDO=mix(ALBEDO,vec3(.05,.03,.02),rim);
  EMISSION=vec3(2.6,.55,.06)*rim*burning*grain.r;
 }
 // The lamps along the top edge at night.
 if(cloth<.5) EMISSION+=ALBEDO*sky_light.w*mix(.20,.85,smoothstep(3.,7.9,spot.y));
}
