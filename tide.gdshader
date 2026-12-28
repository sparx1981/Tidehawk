shader_type spatial;
render_mode depth_draw_never;
uniform sampler2D mirror : filter_linear;
uniform sampler2D swell : repeat_enable,filter_linear_mipmap;
uniform sampler2D scene_color : hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
#include "res://coast.gdshaderinc"
#include "res://downwash.gdshaderinc"
uniform sampler2D depth : hint_depth_texture,filter_nearest;
uniform sampler2D field : filter_linear,repeat_disable;
uniform sampler2D shore_profile : filter_linear,repeat_disable;
uniform vec2 field_center;
uniform vec2 aircraft;
const float pitch=1./96.;
vec2 field_uv(vec2 p){return ((p-field_center)/.57+48.5)*pitch;}
float height_at(vec2 uv){return textureLod(field,uv,0.).r;}
uniform vec4 wake[8];
uniform float wake_interval;
uniform float phase;
uniform float since_sample;
varying vec3 world;
varying vec2 swell_slope;
varying vec2 coast;
vec2 profile_uv(vec2 p){return (p/.57+140.5)/281.;}
float breaker_phase(vec2 p,float distance){
 // Positive time drives crests landward along the distance contours.
 return distance*1.62+2.1*(1.-exp(-max(distance,0.)*.55))+phase*2.35
        +.37*sin(dot(p,vec2(.311,.193)))+.29*sin(dot(p,vec2(-.62,.42))-phase*.72);
}
void wave(vec2 p,vec2 k,float amplitude,float speed,inout float level,inout vec2 gradient){
 float theta=dot(k,p)-speed*phase;
 level+=amplitude*(sin(theta)-.12*cos(theta*2.));
 gradient+=k*amplitude*(cos(theta)+.24*sin(theta*2.));
}
void vertex(){
 // Concentrate mesh detail near the active wave field and spread the
 // outer vertices across the full coast. The wave texture stays world aligned.
 vec2 grid=VERTEX.xz/84.;
 VERTEX.xz=aircraft+grid*(26.+grid*grid*110.);
 vec2 p=VERTEX.xz;
 vec2 shore_uv=profile_uv(p);
 coast=textureLod(shore_profile,shore_uv,0.).rg;
 float d=length(wash_coordinate(p-wash_frame.xy));
 // Small swells plus the depression and raised rim under the rotor disk.
 vec2 gradient=vec2(0.);
 float level=0.;
 wave(p,vec2(.43,.63),.083,2.74,level,gradient);
 wave(p,vec2(.94,.45),.046,3.2,level,gradient);
 wave(p,vec2(-.32,1.6),.023,4.0,level,gradient);
 wave(p,vec2(1.48,1.95),.013,4.9,level,gradient);
 float shoal=1.-smoothstep(.7,4.4,coast.x);
 float swell_amplitude=mix(1.,.24,shoal);
 VERTEX.y=level*swell_amplitude;
 swell_slope=gradient*swell_amplitude*vec2(-.5,.5);
 if(coast.y<9. && coast.y>-.55){
  float amplitude=.095*shoal*smoothstep(-.32,.49,coast.y);
  float theta=breaker_phase(p,coast.y);
  vec2 step_uv=vec2(1./281.,0.);
  vec2 outward=vec2(textureLod(shore_profile,shore_uv+step_uv,0.).g-coast.y,
                    textureLod(shore_profile,shore_uv+step_uv.yx,0.).g-coast.y)/.57;
  VERTEX.y+=amplitude*(cos(theta)+.22*cos(2.*theta));
  swell_slope+=outward*amplitude*(-sin(theta)-.44*sin(2.*theta))*vec2(-1.13,1.13);
 }
 float rim=(d-wash_frame.z)*.93;
 VERTEX.y+=wash_frame.w*(.067*exp(-rim*rim)-.12*exp(-d*d*.21));
 VERTEX.y+=height_at(field_uv(p));
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 p=world.xz;
 float t=phase;
 vec2 uv=p*.074;
 vec3 a=texture(swell,uv-vec2(.031,.052)*t).rgb;
 vec3 b=texture(swell,uv.yx*1.87-vec2(.068,.019)*t).rgb;
 vec2 slope=swell_slope+(a.xy-.5)*vec2(-.32,.32)+(b.yx-.5)*vec2(-.19,.19);
 vec2 delta=p-wash_frame.xy;
 vec2 spread=wash_coordinate(delta);
 float dist=length(spread);
 vec2 radial=delta/max(length(delta),.001);
 vec2 cell=field_uv(p);
 float h=height_at(cell);
 vec2 grad=vec2(height_at(cell-vec2(pitch,0.))-height_at(cell+vec2(pitch,0.)),
                height_at(cell-vec2(0.,pitch))-height_at(cell+vec2(0.,pitch)));
 slope+=grad*vec2(.85,-.85);
 float wash=0.;
 float froth=0.;
 if(dist<18. && wash_frame.w>.001){
  float chop=texture(wear,p*.32-t*.053).a-.5;
  vec2 outflow=radial*(.81*sin(t*1.7-dist*.63))+wash_advection*.37;
  vec2 swirl=vec2(-spread.y,spread.x)*.2;
  float eddy=texture(wear,(p+swirl-outflow)*.22).a;
  float gust=wash_gust(spread,t);
  float r=dist+chop*.95+(eddy-.5)*1.9;
  float pulse=r*6.3-t*8.2+chop*4.;
  float rim=exp(-abs(r-wash_frame.z)*.83);
  wash=wash_frame.w*rim*(.36+.64*gust);
  slope+=wash*(radial*(.18*sin(pulse)+.09*cos(pulse*1.61))+(b.xy-.5)*.22);
  // Foam forms in separate turbulent crests, then streams out from the hub.
  float streak=smoothstep(.39,.73,eddy+.18*sin(pulse)+chop*.37);
  froth=wash*streak*.54;
 }
 // Wake packets keep their emitted center, radius and strength during braking.
 if(length(p-aircraft)<23.){
  for(int i=0;i<8;i++){
   float age=float(i)*wake_interval+since_sample;
   float life=smoothstep(0.,.19,age)*(1.-smoothstep(.63,1.10,age));
   vec2 previous=p-wake[i].xy;
   float radius=length(previous);
   float crest=radius-wake[i].z-1.9*age+(b.r-.5)*.69;
   float packet=wake[i].w*life*exp(-abs(crest)*1.82);
   slope+=packet*previous/max(radius,.001)*.10*sin(6.*crest-t*6.);
   froth+=packet*smoothstep(.34,.68,a.b+.16*sin(6.*crest))*.17;
  }
 }
 float z=texture(depth,SCREEN_UV).r;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 z=z*2.-1.;
 #endif
 vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
 float column=max(0.,VERTEX.z-scene.z/scene.w);
 // Use the slope to bend the seabed image. Reject taps that would pull
 // opaque geometry above the waterline into the refraction.
 vec2 bent_uv=clamp(SCREEN_UV+slope*vec2(-.083,.114)*smoothstep(0.,2.8,column),vec2(.002),vec2(.998));
 float bent_depth=texture(depth,bent_uv).r;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 bent_depth=bent_depth*2.-1.;
 #endif
 vec4 bent=INV_PROJECTION_MATRIX*vec4(bent_uv*2.-1.,bent_depth,1.);
 float travel=VERTEX.z-bent.z/bent.w;
 if(travel<.04){bent_uv=SCREEN_UV;travel=column;}
 vec3 seabed=textureLod(scene_color,bent_uv,0.).rgb;
 vec3 through=exp(-vec3(.93,.52,.44)*travel);
 float grain=texture(wear,p*.19+slope*.08-t*.025).a;
 float foam=max(0.,froth)*smoothstep(.17,.68,grain);
 if(coast.y<8. && coast.y>-.6){
  float lace=texture(wear,p*.55+slope*.31-t*.031).a;
  float crest=cos(breaker_phase(p,coast.y));
  float shallow=smoothstep(.02,.25,coast.x)*(1.-smoothstep(.8,1.85,coast.x));
  float broken=smoothstep(.26,.76,lace+.23*grain);
  // A thin swash edge persists between incoming, depth-limited breakers.
  float swash=exp(-abs(coast.y-.12-.22*crest)*3.8);
  foam+=broken*(.51*shallow*smoothstep(.37,.93,crest+.24*(grain-.5))+.27*swash);
 }
 float breaking=smoothstep(.061,.37,abs(h)+.46*length(grad));
 foam=clamp(foam+breaking*(.07+.65*grain)*smoothstep(.15,.54,grain),0.,.94);
 vec3 rippled=normalize(NORMAL+TANGENT*slope.x+BINORMAL*slope.y);
 float edge=pow(1.-clamp(dot(rippled,VIEW),0.,1.),5.);
 vec3 reflected=texture(mirror,vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+slope*.042).rgb;
 float deep=smoothstep(.28,6.6,travel+.43*grain);
 float sun=.63+.37*clear_sky(world);
 vec3 water=mix(vec3(.003,.154,.145),vec3(.001,.029,.055),deep);
 vec3 fraction=vec3(1.)-through;
 float reflection=.074+.79*edge;
 ALBEDO=sun*mix(water*fraction,vec3(.66,.78,.73),foam);
 NORMAL_MAP=vec3(.5+clamp(slope,vec2(-.45),vec2(.45)),.98);
 ROUGHNESS=.13+foam*.4+wash*.115;
 SPECULAR=.37;
 EMISSION=(reflected*reflection+seabed*through*(1.-reflection)+water*fraction*.23)*(1.-foam);
 ALPHA=1.;
}
