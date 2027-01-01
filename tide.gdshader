shader_type spatial;
render_mode depth_draw_never;
uniform sampler2D mirror : filter_linear;
uniform float mirrored=1.;    // 0 when reflections are switched off.
uniform sampler2D swell : repeat_enable,filter_linear_mipmap;
uniform sampler2D scene_color : hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
#include "res://coast.gdshaderinc"
#include "res://downwash.gdshaderinc"
uniform sampler2D depth : hint_depth_texture,filter_nearest;
uniform sampler2D field : filter_linear,repeat_disable;
uniform vec2 terrain_origin;
uniform sampler2D shore_profile : filter_linear,repeat_disable;
uniform sampler2D world_shore_profile : filter_linear,repeat_disable;
uniform vec2 world_origin;
uniform float world_cell;
uniform float outer_span=110.;
uniform float horizon_span=0.;   // Extra reach of the outermost rings, for the open sea.
uniform vec2 field_center;
uniform vec2 aircraft;
const float pitch=1./96.;
vec2 field_uv(vec2 p){return ((p-field_center)/.57+48.5)*pitch;}
float height_at(vec2 uv){return textureLod(field,uv,0.).r;}
float marsh_shelter(vec2 p){
 float river=-117.+sin((p.x+184.)*.041)*12.+(p.x+151.)*.12;
 float inland=1.-smoothstep(-90.,-44.,p.x);
 float channel=1.-smoothstep(12.,26.,abs(p.y-river));
 float basin=1.-smoothstep(.7,1.25,length((p-vec2(-154.,-157.))/vec2(27.,19.)));
 return max(channel*inland*smoothstep(-242.,-218.,p.x),basin);
}
uniform vec4 wake[8];
uniform vec4 harbor_wake_segments[3];
uniform vec3 harbor_wake_distances;
uniform float harbor_wake_strength;
// The player's boat: place, metres astern and strength, newest first.
uniform vec4 hull_wake[12];
uniform float hull_wake_on=0.;
uniform float wake_interval;
uniform float phase;
uniform vec4 plunge[6];       // Where falls strike the lake: place, reach and strength. See gorge.gd.
uniform float since_sample;
varying vec3 world;
varying vec2 swell_slope;
varying vec2 coast;
varying float surf_crest;
varying float surf_energy;
vec2 profile_uv(vec2 p){return (p/.57+terrain_origin)/vec2(textureSize(shore_profile,0));}

float gorge_channel(vec2 p){
 float axis=-1370.-sin(p.y*.004)*136.;
 float banks=1.-smoothstep(92.,156.,abs(p.x-axis));
 return banks*(1.-smoothstep(210.,675.,abs(p.y+1620.)));
}

float launch_wake(vec2 p, float grain){
 float foam=0.;
 for(int i=0;i<3;i++){
  vec4 section=harbor_wake_segments[i];
  vec2 course=section.zw-section.xy;
  float length_squared=dot(course,course);
  if(length_squared<.01 || harbor_wake_distances[i]>24.) continue;
  vec2 offset=p-section.xy;
  float progress=dot(offset,course)/length_squared;
  if(progress<0. || progress>1.) continue;
  float span=sqrt(length_squared);
  float behind=harbor_wake_distances[i]+(1.-progress)*span;
  if(behind>24.) continue;
  float lateral=abs(course.x*offset.y-course.y*offset.x)/span;
  float ripple=abs(lateral-(.85+behind*.175));
  float shoulder=exp(-ripple*(3.1-behind*.076));
  float turbulence=exp(-lateral*lateral/(.57+behind*.08));
  float life=smoothstep(2.9,4.6,behind)*(1.-smoothstep(11.,24.,behind));
  foam=max(foam,life*(shoulder*.48+turbulence*.42));
 }
 return harbor_wake_strength*foam*smoothstep(.16,.77,grain);
}

// A churned middle with two arms that spread behind the stern.
float hull_foam(vec2 p,float grain){
 float foam=0.;
 for(int i=0;i<11;i++){
  vec4 a=hull_wake[i];
  vec4 b=hull_wake[i+1];
  vec2 course=b.xy-a.xy;
  float span_squared=dot(course,course);
  if(span_squared<.01 || max(a.w,b.w)<.001) continue;
  vec2 offset=p-a.xy;
  float along=dot(offset,course)/span_squared;
  if(along<-.15 || along>1.15) continue;
  float u=clamp(along,0.,1.);
  float behind=mix(a.z,b.z,u);
  float lateral=abs(course.x*offset.y-course.y*offset.x)/sqrt(span_squared);
  float arm=abs(lateral-(.95+behind*.17));
  float shoulder=exp(-arm*(3.4-min(behind,40.)*.05));
  float churn=exp(-lateral*lateral/(.34+behind*.050));
  float life=smoothstep(.3,2.4,behind)*(1.-smoothstep(12.,38.,behind));
  foam=max(foam,mix(a.w,b.w,u)*life*(shoulder*.52+churn*.74));
 }
 return foam*smoothstep(.10,.70,grain);
}

vec3 swell_train(vec2 shore_point,vec2 outward,vec2 direction,float distance,float period_speed,float wave_number){
 float exposure=mix(.11,1.,smoothstep(-.24,.82,-dot(outward,direction)));
 float arrival=dot(shore_point,direction);
 // Finite wave groups move at a slower speed than their individual crests.
 float group=.39+.61*smoothstep(-.8,.77,cos(arrival*.35-phase*.64)+.27*sin(arrival*.19+phase*.21));
 float shoaling=1.25*distance/(1.4+max(distance,0.));
 float angle=phase*period_speed-arrival*wave_number+distance*wave_number+shoaling;
 float crest=cos(angle);
 float energy=group*exposure;
 return vec3(crest*energy,-sin(angle)*energy,smoothstep(.48,.98,crest)*energy);
}
// Wave strength from heavens.gd: 1 on a breezy day, .3 in fog and 2.7 in a storm.
global uniform float sea_state;
varying float sea;
// The local squall raises the sea under it. swell.gd holds the same numbers.
float sea_strength(vec2 p){
 vec2 offset=(p-squall_field.xy)/vec2(520.,312.);
 return mix(sea_state,max(sea_state,2.3),squall_field.z*(1.-smoothstep(.12,1.,dot(offset,offset))));
}
// Waves too short for the spacing of the mesh would turn into jagged triangles.
void wave(vec2 p,vec2 k,float amplitude,float speed,float mesh_step,inout float level,inout vec2 gradient){
 amplitude*=1.-smoothstep(.8,2.1,length(k)*mesh_step);
 float theta=dot(k,p)-speed*phase;
 level+=amplitude*(sin(theta)-.12*cos(theta*2.));
 gradient+=k*amplitude*(cos(theta)+.24*sin(theta*2.));
}

vec2 rain_ring(vec2 point,float clock){
 vec2 grid=point*1.83;
 vec2 cell=floor(grid);
 vec3 random=fract(sin(vec3(dot(cell,vec2(19.17,81.23)),dot(cell,vec2(57.41,38.23)),dot(cell,vec2(47.27,65.81))))*43758.54);
 vec2 offset=fract(grid)-mix(vec2(.26),vec2(.74),random.xy);
 float radius=length(offset);
 float age=fract(clock*mix(1.6,2.4,random.x)+random.z);
 float ridge=radius-age*.27;
 float fading=smoothstep(.04,.12,age)*(1.-smoothstep(.54,.98,age));
 float wavelet=exp(-abs(ridge)*22.)*sin(ridge*67.)*fading;
 return offset/max(radius,.01)*wavelet;
}

void vertex(){
 // Concentrate mesh detail near the active wave field and spread the
 // outer vertices across the full coast. The wave texture stays world aligned.
 vec2 grid=VERTEX.xz/84.;
 vec2 brim=grid*grid*grid*grid*grid*grid*horizon_span;
 VERTEX.xz=grid*(26.+grid*grid*outer_span+brim);
 vec2 stretch=(26.+3.*grid*grid*outer_span+7.*brim)*.0105;
 float mesh_step=max(stretch.x,stretch.y);
 vec2 p=VERTEX.xz+MODEL_MATRIX[3].xz;
 vec2 shore_uv=profile_uv(p);
 vec4 shore;
 if(all(greaterThanEqual(shore_uv,vec2(0.))) && all(lessThanEqual(shore_uv,vec2(1.)))){
  shore=textureLod(shore_profile,shore_uv,0.);
 } else {
  vec2 coarse=((p-world_origin)/world_cell+.5)/vec2(textureSize(world_shore_profile,0));
  shore=textureLod(world_shore_profile,coarse,0.);
 }
 coast=shore.rg;
 float d=length(wash_coordinate(p-wash_frame.xy));
 // Small swells plus the depression and raised rim under the rotor disk.
 vec2 gradient=vec2(0.);
 float level=0.;
 sea=sea_strength(p);
 float ripples=sqrt(sea);
 wave(p,vec2(.43,.63),.083*sea,2.74,mesh_step,level,gradient);
 wave(p,vec2(.94,.45),.046*sea,3.2,mesh_step,level,gradient);
 wave(p,vec2(-.32,1.6),.023*ripples,4.0,mesh_step,level,gradient);
 wave(p,vec2(1.48,1.95),.013*ripples,4.9,mesh_step,level,gradient);
 wave(p,vec2(-.65,-.42),.024*sea*squall_strength(p),4.7,mesh_step,level,gradient);
 float rollers=smoothstep(.95,2.6,sea);
 if(rollers>0.){
  wave(p,vec2(.17,.215),.46*rollers,1.64,mesh_step,level,gradient);
  wave(p,vec2(.27,.10),.25*rollers,1.68,mesh_step,level,gradient);
 }
 float shoal=1.-smoothstep(.7,4.4,coast.x);
 float shelter=max(marsh_shelter(p),gorge_channel(p)*.82);
 float swell_amplitude=mix(1.,.24,shoal)*(1.-.76*shelter);
 // The water never climbs far up the land behind a beach.
 swell_amplitude*=smoothstep(-4.,.4,coast.y);
 VERTEX.y=level*swell_amplitude;
 swell_slope=gradient*swell_amplitude*vec2(-1.,1.)*mix(.5,.8,rollers);
 surf_crest=0.;
 surf_energy=0.;
 if(coast.y<9. && coast.y>-.55){
  vec2 outward=shore.ba/max(length(shore.ba),.25);
  vec2 shoreline=p-outward*coast.y;
  vec3 incoming=swell_train(shoreline,outward,vec2(.82,.573),coast.y,2.27,1.38);
  vec3 crossed=swell_train(shoreline,outward,vec2(-.48,.877),coast.y,3.07,2.06);
  vec3 train=incoming+crossed*.48;
  float fade=(1.-smoothstep(5.,9.,coast.y))*smoothstep(-.37,.44,coast.y);
  float amplitude=.14*mix(.7,1.9,smoothstep(.4,2.6,sea))*shoal*fade*(1.-.87*shelter);
  VERTEX.y+=amplitude*train.x;
  swell_slope+=outward*amplitude*train.y*vec2(-1.36,1.36);
  surf_crest=train.x;
  surf_energy=clamp(train.z*mix(.75,1.6,smoothstep(.4,2.6,sea)),0.,1.)*(1.-.82*shelter);
 }
 float rim=(d-wash_frame.z)*.93;
 VERTEX.y+=wash_frame.w*(.067*exp(-rim*rim)-.12*exp(-d*d*.21));
 VERTEX.y+=height_at(field_uv(p));
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 p=world.xz;
 float t=phase;
 float river=gorge_channel(p);
 float shelter=max(marsh_shelter(p),river*.82);
 vec2 uv=p*.074;
 vec3 a=texture(swell,uv-vec2(.031,.052)*t).rgb;
 vec3 b=texture(swell,uv.yx*1.87-vec2(.068,.019)*t).rgb;
 vec2 slope=swell_slope+((a.xy-.5)*vec2(-.32,.32)+(b.yx-.5)*vec2(-.19,.19))*(1.-.64*shelter)*mix(.55,1.75,smoothstep(.2,2.7,sea));
 float storm=squall_strength(p);
 if(storm>.001){
  float near_rain=1.-smoothstep(13.,29.,length(p-aircraft));
  slope+=storm*(vec2(b.r-.5,a.g-.5)*.31+rain_ring(p,squall_field.w)*near_rain*.12);
 }
 // Directional riffles follow the confined channel and leave the outer ocean unchanged.
 float ribbons=0.;
 float eddy=0.;
 if(river>.001){
  vec2 current=p*vec2(.095,.18)-vec2(.012,.24)*t;
  ribbons=texture(wear,current).a;
  eddy=texture(wear,current*vec2(.67,1.29)+vec2(t*.017,0.)).g;
  slope+=river*vec2(.07*(ribbons-.5),.19*(eddy-.5));
 }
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
 vec3 through=exp(-mix(vec3(.93,.52,.44),vec3(1.16,1.05,1.79),shelter)*travel);
 float grain=texture(wear,p*.19+slope*.08-t*.025).a;
 float foam=max(0.,froth)*smoothstep(.17,.68,grain);
 if(harbor_wake_strength>.001) foam+=launch_wake(p,grain);
 if(hull_wake_on>.001 && distance(p,hull_wake[0].xy)<46.) foam+=hull_foam(p,grain);
 if(coast.y<8. && coast.y>-.6){
  float lace=texture(wear,p*.55+slope*.31-t*.031).a;
  float shallow=smoothstep(.02,.25,coast.x)*(1.-smoothstep(.8,1.85,coast.x));
  float broken=smoothstep(.26,.76,lace+.23*grain);
  float swash=exp(-abs(coast.y-.12-.24*surf_crest)*4.1);
  foam+=broken*(.64*shallow*surf_energy+.17*swash*(.48+.52*surf_energy))*(1.-.9*shelter);
 }
 // Lines of surf roll up the gentle shelf of a beach and run out on the sand.
 float gentle=smoothstep(.17,.11,coast.x/max(coast.y,1.))*(1.-smoothstep(30.,44.,coast.y))*(1.-shelter);
 if(gentle>.01){
  float fathom=column*abs(normalize(world-CAMERA_POSITION_WORLD).y);
  float warp=texture(wear,p*.017+vec2(t*.004,0.)).a;
  float torn=texture(wear,p*.31-vec2(.02,.03)*t).a;
  float roll=fract(fathom*1.9+t*.115+warp*1.7);
  float lip=smoothstep(.52,.93,roll)*(1.-smoothstep(.965,1.,roll));
  float depth_band=smoothstep(.02,.16,fathom)*(1.-smoothstep(.75,1.55,fathom*mix(1.25,.7,smoothstep(.4,2.6,sea))));
  foam+=gentle*lip*depth_band*smoothstep(.30,.66,torn+.34*roll-.12)*mix(.45,.95,smoothstep(.3,2.,sea));
  float run=.05+.035*sin(t*.72+warp*19.);
  foam+=gentle*(1.-smoothstep(run*.4,run+.05,fathom))*smoothstep(.22,.6,torn+.18)*.62;
 }
 // Wind tears white caps off the crests, in patches that drift downwind.
 float caps=smoothstep(1.05,2.6,sea)*(1.-.9*shelter)*smoothstep(.8,3.,coast.x);
 if(caps>.001){
  float top=.083*sin(dot(vec2(.43,.63),p)-2.74*t)+.046*sin(dot(vec2(.94,.45),p)-3.2*t);
  top=(top*sea+.46*caps*sin(dot(vec2(.17,.215),p)-1.64*t))/(.129*sea+.46*caps);
  float gusts=texture(wear,p*.021-vec2(.011,.016)*t).a;
  float torn=texture(wear,p*vec2(.16,.13)-vec2(.05,.07)*t).a;
  foam+=caps*smoothstep(.30,.95,top+(gusts-.5)*1.1)*smoothstep(.42,.74,torn+.25*(grain-.5))*.85;
  // Long streaks of old foam lie along the wind.
  float streaks=texture(wear,vec2(dot(p,vec2(.82,.573))*.018,dot(p,vec2(-.573,.82))*.16)).a;
  foam+=caps*caps*smoothstep(.58,.84,streaks)*.20;
 }
 if(river>.001){
  for(int i=0;i<6;i++){
   vec2 off=p-plunge[i].xy;
   float r=length(off)/max(plunge[i].z,.01);
   if(r>2.6) continue;
   vec2 flow=off*.115-normalize(off+vec2(.001))*t*.16;
   float boil=texture(wear,flow).a*.6+texture(wear,off*.31+vec2(t*.09,-t*.13)).g*.5;
   foam+=plunge[i].w*(1.-smoothstep(.5,2.6,r))*smoothstep(.30,.74,boil+(.85-r)*.42);
  }
 }
 float edgelines=1.-smoothstep(2.,18.,coast.y);
 foam+=river*smoothstep(.53,.87,ribbons+.17*eddy)*edgelines*.27;
 float breaking=smoothstep(.061,.37,abs(h)+.46*length(grad));
 foam=clamp(foam+breaking*(.07+.65*grain)*smoothstep(.15,.54,grain),0.,.94);
 vec3 rippled=normalize(NORMAL+TANGENT*slope.x+BINORMAL*slope.y);
 float edge=pow(1.-clamp(dot(rippled,VIEW),0.,1.),5.);
 vec3 reflected=texture(mirror,vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+slope*.042).rgb;
 // The mirror holds display values. Bright skies read close to their radiance, dim ones do not.
 float noon=smoothstep(.10,.44,sky_sun.y);
 reflected=mix(pow(reflected,vec3(2.2)),reflected,smoothstep(.55,1.,sky_sun.w)*mix(.15,1.,noon));
 // Without a mirror, the water takes the color of the sky above it.
 reflected=mix(mix(sky_low.rgb,sky_high.rgb,.34+.3*(1.-edge)),reflected,mirrored);
 reflected=mix(reflected,vec3(.23,.31,.37)*sky_light.rgb*(1.+sky_mood.y),storm*.72);
 float deep=smoothstep(.28,6.6,travel+.43*grain);
 float sun=.63+.37*clear_sky(world);
 vec3 water=mix(vec3(.003,.154,.145),vec3(.001,.029,.055),deep);
 water=mix(water,mix(vec3(.045,.071,.034),vec3(.012,.029,.020),deep),shelter*.91);
 vec3 fraction=vec3(1.)-through;
 float reflection=.074+.79*edge;
 ALBEDO=sun*mix(water*fraction,vec3(.66,.78,.73),foam);
 NORMAL_MAP=vec3(.5+clamp(slope,vec2(-.45),vec2(.45)),.98);
 ROUGHNESS=.13+foam*.4+wash*.115+storm*.14;
 // Under a low sun the mirror already holds the sky. Twice would be white.
 SPECULAR=mix(.12,.37,smoothstep(.2,1.,sky_sun.w)*mix(.25,1.,noon));
 EMISSION=(reflected*reflection+seabed*through*(1.-reflection)+water*fraction*.23*sky_light.rgb)*(1.-foam);
 ALPHA=1.;
}
