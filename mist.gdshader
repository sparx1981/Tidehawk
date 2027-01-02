shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform sampler2D wear : repeat_enable;
uniform vec3 highland_station;
uniform bool forward_view=false;
uniform vec3 veil=vec3(0.,10.,0.);      // Haze: density for each metre, and the height at which it thins out.
uniform vec3 veil_tint=vec3(1.);
uniform int steps=8;
const float MIST_TOP=24.;               // Nothing is left of the mist above this height, except around the highland station.
#include "res://coast.gdshaderinc"

void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
void fragment(){
 float z=texture(depth,SCREEN_UV).r;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 z=z*2.-1.;
 #endif
 vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
 vec3 ray=(INV_VIEW_MATRIX*vec4(view.xyz/view.w,0.)).xyz;
 float ray_length=length(ray);
 float span=min(ray_length,68.);
 vec3 direction=normalize(ray);
 // Stop at the water surface instead of accumulating airborne haze below sea level.
 if(direction.y<-.001){
  ray_length=min(ray_length,-CAMERA_POSITION_WORLD.y/direction.y);
  span=min(span,ray_length);
 }
 float haze=0.;
 float light=0.;
 float jitter=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
 // Only the part of the way that runs through mist counts. High up that is nothing, for most of the picture.
 float near=0.;
 if(distance(CAMERA_POSITION_WORLD.xz,highland_station.xz)>475.){
  float gap=MIST_TOP-CAMERA_POSITION_WORLD.y;
  if(gap<0.) near=direction.y<-.0001?gap/direction.y:span;
  else if(direction.y>.0001) span=min(span,gap/direction.y);
  near=min(near,span);
 }
 int count=near<span?steps:0;
 float part=1./float(steps);
 for(int i=0;i<count;i++){
  vec3 pos=CAMERA_POSITION_WORLD+direction*mix(span,near,(float(i)+jitter)*part);
  vec2 air=pos.xz+vec2(pos.y*.8+TIME*.48,0.);
  float cloud=textureLod(wear,air*.017,2.).a;
  float density=exp(-abs(pos.y-2.)*.26)*(.15+.85*cloud);
  float highland=1.-smoothstep(130.,405.,length(pos.xz-highland_station.xz));
  float band=highland_station.y+9.+sin((pos.x+pos.z)*.023+TIME*.12)*7.;
  density+=highland*.48*exp(-abs(pos.y-band)*.115)*smoothstep(.21,.73,cloud);
  // Trace toward openings in a drifting cloud layer. Nearby opaque geometry
  // can block the shaft where its projected depth is available.
  float open_sky=clear_sky(pos);
  vec3 probe=pos+sky_sun.xyz*(1.3+3.6*jitter);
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
 float scatter=.48+1.5*pow(max(dot(sky_sun.xyz,direction),0.),3.);
 vec3 mist_color=mix(vec3(.45,.59,.73),vec3(1.36,1.11,.80),light/max(.001,haze))*sky_light.rgb;
 float mist_opacity=1.-exp(-(span-near)*part*(haze*.00232+light*.00736*scatter));
 float rain_opacity=0.;
 if(sky_mood.x>.01 || (squall_field.z>.01 && distance(CAMERA_POSITION_WORLD.xz,squall_field.xy)<940.)){
  float rain_span=min(ray_length,415.);
  float rain=0.;
  for(int i=0;i<4;i++){
   vec3 sample_pos=CAMERA_POSITION_WORLD+direction*rain_span*(float(i)+.5)*.25;
   float layer=exp(-max(0.,sample_pos.y-12.)*.022);
   rain+=squall_strength(sample_pos.xz)*layer;
  }
  rain_opacity=1.-exp(-rain_span*rain*.0039);
 }
 // Water is transparent. Use the sea intersection above, not the seabed depth.
 float fog=sky_high.w;
 // Air between you and the mountains turns them blue, then hides them.
 float clarity=mix(2100.,190.,sqrt(fog));
 float horizon=forward_view && (direction.y<0. || z>0.) ? 1.-exp(-pow(ray_length/clarity,1.35)) : 0.;
 // The far edge of the world always ends in haze.
 if(forward_view && (direction.y<0. || z>0.)) horizon=max(horizon,smoothstep(3900.,5600.,ray_length));
 vec3 air=marine_air(direction);
 // Fog thins with height, so climbing gives a clearer view.
 float bank=fog*min(ray_length,240.)*exp(-max(0.,CAMERA_POSITION_WORLD.y+direction.y*min(ray_length,240.)*.5-14.)*.021);
 horizon=max(horizon,1.-exp(-bank*.0145));
 // Haze that lies in the landscape. It glows toward a low sun.
 if(veil.x>0. && (z>0. || direction.y<.12)){
  float from=exp(-max(0.,CAMERA_POSITION_WORLD.y)/veil.y);
  float span_y=direction.y*min(ray_length,1600.)/veil.y;
  float mean=abs(span_y)<.01?from:from*(1.-exp(-clamp(span_y,-max(0.,CAMERA_POSITION_WORLD.y)/veil.y,30.)))/span_y;
  float drift=.72+.56*textureLod(wear,(CAMERA_POSITION_WORLD+direction*min(ray_length,90.)).xz*.0061+vec2(TIME*.0016,0.),2.).a;
  float thick=min(.86,1.-exp(-veil.x*min(ray_length,1600.)*mean*drift));
  if(z<=0.) thick*=1.-smoothstep(.0,.12,direction.y);
  float toward=pow(max(dot(sky_sun.xyz,direction),0.),6.);
  air=mix(air,air*veil_tint,thick)+sky_glow.rgb*toward*.30*thick*(1.-.7*sky_low.w);
  horizon=1.-(1.-horizon)*(1.-thick);
 }
 float local=rain_opacity+mist_opacity*(1.-rain_opacity);
 ALPHA=local+(1.-local)*horizon;
 ALBEDO=(air*horizon*(1.-local)+vec3(.245,.317,.38)*(sky_light.rgb*(1.+sky_mood.y))*rain_opacity+mist_color*mist_opacity*(1.-rain_opacity))/max(ALPHA,.00001);
}
