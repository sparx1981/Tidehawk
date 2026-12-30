shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform sampler2D wear : repeat_enable;
uniform vec3 highland_station;
#include "res://coast.gdshaderinc"

void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
void fragment(){
 float z=texture(depth,SCREEN_UV).r;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 z=z*2.-1.;
 #endif
 vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
 vec3 ray=(INV_VIEW_MATRIX*vec4(view.xyz/view.w,0.)).xyz;
 float span=min(length(ray),68.);
 vec3 direction=normalize(ray);
 // Stop at the water surface instead of accumulating airborne haze below sea level.
 if(direction.y<-.001)span=min(span,-CAMERA_POSITION_WORLD.y/direction.y);
 float haze=0.;
 float light=0.;
 float jitter=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
 for(int i=0;i<8;i++){
  vec3 pos=CAMERA_POSITION_WORLD+direction*span*(1.-(float(i)+jitter)*.125);
  vec2 air=pos.xz+vec2(pos.y*.8+TIME*.48,0.);
  float cloud=textureLod(wear,air*.017,2.).a;
  float density=exp(-abs(pos.y-2.)*.26)*(.15+.85*cloud);
  float highland=1.-smoothstep(130.,405.,length(pos.xz-highland_station.xz));
  float band=highland_station.y+9.+sin((pos.x+pos.z)*.023+TIME*.12)*7.;
  density+=highland*.48*exp(-abs(pos.y-band)*.115)*smoothstep(.21,.73,cloud);
  // Trace toward openings in a drifting cloud layer. Nearby opaque geometry
  // can block the shaft where its projected depth is available.
  float open_sky=clear_sky(pos);
  vec3 probe=pos+to_sun*(1.3+3.6*jitter);
  vec4 clip=PROJECTION_MATRIX*VIEW_MATRIX*vec4(probe,1.);
  vec3 ndc=clip.xyz/clip.w;
  if(clip.w>0. && max(abs(ndc.x),abs(ndc.y))<1.){
   float surface=textureLod(depth,ndc.xy*.5+.5,0.).r;
   #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
   surface=surface*2.-1.;
   #endif
   open_sky*=1.-smoothstep(.0001,.001,surface-ndc.z);
  }
  haze+=density;
  light+=density*open_sky;
 }
 float scatter=.48+1.5*pow(max(dot(to_sun,direction),0.),3.);
 ALBEDO=mix(vec3(.45,.59,.73),vec3(1.45,1.05,.63),light/max(.001,haze));
 ALPHA=1.-exp(-span*(haze*.00029+light*.00092*scatter));
}
