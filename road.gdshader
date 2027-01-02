shader_type spatial;
render_mode cull_disabled;
uniform sampler2D aggregate : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D relief : repeat_enable,filter_linear_mipmap;
uniform sampler2D orm : repeat_enable,filter_linear_mipmap;
uniform sampler2D turf : source_color,repeat_enable,filter_linear_mipmap;
// Broken asphalt, setts in rows, setts in fans, stony track and concrete. Colour with height,
// and normal with roughness and occlusion. Baked by tools/roads/surfaces.py.
uniform sampler2DArray skins : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2DArray bumps : repeat_enable,filter_linear_mipmap;
// Long cracks, crazed asphalt, tar seams, worn spots.
uniform sampler2D cracks : repeat_enable,filter_linear_mipmap;
#include "res://road_surface.gdshaderinc"
#include "res://squall.gdshaderinc"
#include "res://depth.gdshaderinc"
varying vec4 made;  // Setts, wear, stones, red earth.
varying vec4 worn;  // Broken through, fans, half width, sunk.
varying vec3 cross_way;
const float SPAN[5]=float[5](3.4,2.1,3.3,2.3,4.1);
// From the top of the stones to the bottom of the joints, in metres.
const float DEEP[5]=float[5](.016,.042,.034,.045,.007);
vec3 dice(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yxz+33.33);
 return fract((q.xxy+q.yzz)*q.zyx);
}
void vertex(){
 made=CUSTOM0;
 worn=CUSTOM1;
 cross_way=MODEL_NORMAL_MATRIX*TANGENT;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
 vec3 n=normalize(face);
 if(n.y<0.) n=-n;
 vec3 w=projection(n);
 vec2 p=world.xz;
 vec3 noise=weather(p);
 vec4 grit=texture(grain,p*.91);
 vec3 uv=relief_position(world*.49,CAMERA_POSITION_WORLD-world,n,w,.007);
 vec3 info=sample_bank(macro_map,uv,w);
 vec3 packed_map=sample_bank(orm,uv,w);
 vec3 detail=sample_bank(detail_map,uv*3.81,w);
 vec3 gravel=sample_bank(aggregate,uv,w);
 float lip=abs(UV.x);
 float bridge=COLOR.g;
 // UV2.x clears wheel tracks and the centre line inside a junction. UV2.y is
 // the distance to the mouth of the next one, and COLOR.a how it is painted.
 float crossing=smoothstep(.2,.8,UV2.x);
 float boundary=bridge;
 float edge=lip+((noise.y-.5)*.83+(grit.a-.5)*.37+(info.r-.5)*.27)*(1.-boundary)*(1.+made.g*.5);
 // Lane space: metres across and along the road. Crossings are laid on the world grid.
 float half_width=worn.z*8.;
 bool lane=crossing<.5 && half_width>.5;
 vec2 m=lane?vec2(UV.x,UV.y)*half_width:p;
 vec2 mx=lane?vec2(dFdx(UV.x),dFdx(UV.y))*half_width:dFdx(p);
 vec2 my=lane?vec2(dFdy(UV.x),dFdy(UV.y))*half_width:dFdy(p);
 vec3 side_way=lane?normalize(cross_way):vec3(1.,0.,0.);
 vec3 on_way=vec3(-side_way.z,0.,side_way.x);
 vec3 view_way=CAMERA_POSITION_WORLD-world;
 float away=length(view_way);
 view_way/=away;
 float deep=depth_left(away);
 float steep=max(dot(view_way,n),.09);
 float large=COLOR.b;
 vec4 crack_map=texture(cracks,p*.121);
 float hole=smoothstep(.16,.34,worn.x+(crack_map.a-.5)*.34*step(.02,worn.x));
 float setts=smoothstep(.34,.52,made.r+(crack_map.a-.5)*.5)*(1.-hole);
 float seal=max(COLOR.r,setts*.9);
 float paving=smoothstep(.19,.84,seal+(noise.x-.5)*.55)*(1.-smoothstep(.79,1.06,edge)*(1.-boundary))*(1.-hole);
 float chips=height_mix(paving,1.-info.r,info.r);
 // Shared steering wander plus independent wear on each wheel.
 float along=UV.y;
 float shift=.085*sin(along*.53)+.048*sin(along*1.31+.7)+(noise.x-.5)*.24;
 float axle=.417+.039*sin(along*.32+.8);
 float track=abs(UV.x-shift)-axle;
 float radius=.072+.064*noise.y+.022*sin(along*1.86+sign(UV.x));
 float intensity=smoothstep(.27,.66,noise.y+.132*sin(along*.85+UV.x*3.));
 float print_dist=abs(track)+.056*(grit.a-.5);
 float rut=(1.-smoothstep(radius*.32,radius*1.31,print_dist))*intensity*(1.-crossing);
 float berm=(1.-smoothstep(.0,.066,abs(print_dist-radius*1.38)))*intensity*(1.-crossing);
 float soil=height_mix(smoothstep(.29,.74,noise.r+rut*.22),info.r,1.-info.r)*(1.-chips);
 float unsealed=(1.-chips)*(1.-bridge);
 vec3 asphalt=mix(vec3(.049,.056,.06),gravel*vec3(.29,.34,.39),.57);
 // Cracks spread with wear. Crazed patches come first where the wheels run.
 float decay=made.g*.75+noise.y*.5;
 float open=smoothstep(.40,.60,decay);
 float crack=smoothstep(.56,.94,crack_map.r)*open;
 // Long cracks are grooves: follow the view to their floor, and light their sides.
 vec2 lips=vec2(0.);
 float crack_lod=depth_lod(dFdx(p)*.121,dFdy(p)*.121,1024.);
 float fine=deep*open*(1.-smoothstep(.6,1.9,crack_lod));
 if(fine>.02 && crack_map.r>.3 && chips>.3){
  vec2 into=-view_way.xz/max(steep,.2)*.026*fine;
  float floor_at=0.;
  for(int k=1;k<5;k++){
   float groove=smoothstep(.50,.92,textureLod(cracks,(p+into*float(k)*.25)*.121,crack_lod).r);
   if(groove<float(k)*.25) break;
   floor_at=float(k)*.25;
  }
  vec2 seen=(p+into*floor_at)*.121;
  float here=texture(cracks,seen).r;
  crack=smoothstep(.56,.94,here)*open;
  lips=vec2(textureLod(cracks,seen+vec2(.0012,0.),crack_lod).r,textureLod(cracks,seen+vec2(0.,.0012),crack_lod).r)-here;
  lips*=fine*mix(1.,.45,bridge);
 }
 float crazed=texture(cracks,p.yx*.213+.31).g;
 crack=max(crack,smoothstep(.58,.95,crazed)*smoothstep(.66,.88,decay-.30*smoothstep(.06,.3,abs(track))+crack_map.a*.20)*.85);
 crack*=1.-setts;
 float tar=smoothstep(.40,.52,crack_map.b)*smoothstep(.30,.42,noise.r+made.g*.15)*(1.-setts)*(1.-bridge)*chips;
 asphalt*=1.-crack*.72;
 // Repairs: squares of newer asphalt, one in some stretches of each lane.
 float fixed_up=0.;
 float rim=0.;
 if(lane && large>.5){
  vec2 cell=vec2(step(0.,m.x),floor(m.y/8.));
  vec3 roll=dice(cell+floor(world.xz/900.)*17.);
  vec3 more=dice(cell.yx+71.3);
  float chance=step(roll.x,.10+.38*made.g);
  vec2 mid=vec2((cell.x*2.-1.)*half_width*(.28+.3*more.x),(cell.y+.3+.4*roll.y)*8.);
  vec2 box=abs(m-mid)-vec2(.42+.5*more.y,.5+1.9*roll.z*roll.z);
  float out_by=max(box.x,box.y)+(crack_map.a-.5)*.05;
  float soft=max(fwidth(out_by),.01);
  fixed_up=chance*(1.-smoothstep(-soft,soft,out_by));
  rim=chance*(1.-smoothstep(.012,.03+soft,abs(out_by)))*(1.-setts)*(1.-bridge)*chips;
  fixed_up*=(1.-setts)*(1.-bridge);
 }
 asphalt=mix(asphalt,gravel*vec3(.115,.125,.135)+.012,fixed_up*.85);
 crack*=1.-fixed_up*.85;
 asphalt=mix(asphalt,vec3(.018,.019,.021),max(tar*.85,rim*.75));
 // One scanned surface lies over the plain one: whichever this place has most of.
 float ragged=smoothstep(.30,.72,made.g+(noise.x-.5)*.9)*(1.-fixed_up);
 int layer=setts>.01?(worn.y>.5?2:1):(bridge>.5?4:(chips>.5?0:3));
 float cover=layer<3&&layer>0?setts:(layer==4?large:(layer==0?ragged*.85:max(hole,made.b*.62+.34)));
 cover*=1.-smoothstep(1.02,1.2,lip);
 vec4 skin=vec4(0.);
 vec4 knob=vec4(.5,.5,.9,1.);
 if(cover>.01){
  float scale=1./SPAN[layer];
  vec2 q=m*scale+(lane?vec2(0.):vec2(.37));
  vec2 qx=mx*scale;
  vec2 qy=my*scale;
  float shade=0.;
  float lod=depth_lod(qx,qy,1024.);
  if(deep>0. && lod<5.){
   // Stones stand up, hide what is behind them and keep the sun off it.
   float metres=DEEP[layer]*scale*deep;
   vec3 seen=sink(skins,float(layer),q,lod,-vec2(dot(view_way,side_way),dot(view_way,on_way))/steep*metres);
   q=seen.xy;
   shade=sink_shade(skins,float(layer),seen,lod,vec2(dot(sky_sun.xyz,side_way),dot(sky_sun.xyz,on_way))/max(sky_sun.y,.16)*metres)*sun_edge();
  }
  skin=textureGrad(skins,vec3(q,float(layer)),qx,qy);
  knob=textureGrad(bumps,vec3(q,float(layer)),qx,qy);
  skin.rgb*=1.-.55*shade;
  // Red earth between the stones of the rainforest, and grey dust on setts.
  if(layer==3) skin.rgb=mix(skin.rgb,dot(skin.rgb,vec3(.3,.6,.1))*vec3(1.75,.82,.48),made.a*.8*(1.-.5*smoothstep(.5,.8,skin.a)));
  if(layer==4){
   // Slabs, with a joint every few metres.
   vec2 slab=vec2(abs(m.x),abs(fract(m.y/4.6)-.5)*4.6);
   float joint=max(1.-smoothstep(.014,.034,slab.x),smoothstep(2.27,2.29,slab.y));
   skin.rgb*=(.86+.22*dice(vec2(step(0.,m.x),floor(m.y/4.6+.5))).x)*(1.-.68*joint);
   skin.a*=1.-joint;
  }
 }
 vec3 loam=gravel*vec3(.79,.75,.64);
 loam=mix(loam,dot(loam,vec3(.3,.6,.1))*vec3(1.55,.80,.50),made.a*.8)*.86;
 vec3 color=mix(loam,asphalt,chips);
 color*=(.61+.55*noise.y+.26*info.b)*(.55+.90*detail.b);
 color=mix(color,vec3(.205,.126,.063)*(.68+detail.b*.61),soil*.78);
 // Keep the stains of the plain surface on the scanned one.
 vec3 laid=skin.rgb*(.80+.34*noise.y)*(layer==3?.82:(layer<3?.80:.90));
 laid*=1.-.42*hole*smoothstep(.9,.3,skin.a);
 color=mix(color,laid,cover*(layer==3?1.-.35*rut:1.));
 color=mix(color,vec3(.03),smoothstep(.02,.16,worn.x)*(1.-hole)*.5);
 color*=1.-crack*.66*chips*float(layer==0);
 color*=1.+unsealed*(.17*berm-.38*rut);
 color*=1.-.065*chips*rut*(1.-crossing);
 float dash=1.-smoothstep(.19,.27,abs(fract(UV.y*.42)-.5));
 float style=floor(COLOR.a*5.+.5);
 float ahead=UV2.y;
 float marked=step(style,3.5);
 dash*=(1.-crossing)*mix(1.,smoothstep(4.6,4.9,ahead),marked);
 float line=(1.-smoothstep(.012,.028,abs(lip-.83)));
 // A zebra crossing in towns, a stop line on the lane that gives way elsewhere.
 float soft=fwidth(ahead)+.02;
 float bars=(1.-smoothstep(.22,.26,abs(fract(UV.x*2.9)-.5)))*step(lip,.76);
 float zebra=bars*smoothstep(.8-soft,.8+soft,ahead)*(1.-smoothstep(3.2-soft,3.2+soft,ahead));
 float mine=step(0.,UV.x*(mod(style,2.)<.5?1.:-1.))*step(lip,.79);
 float from=style<1.5?4.:.5;
 float halt=mine*smoothstep(from-soft,from+soft,ahead)*(1.-smoothstep(from+.42-soft,from+.42+soft,ahead));
 line=max(line,marked*max(halt,style<1.5?zebra:0.));
 float stripe=(1.-smoothstep(.008,.024,lip))*dash+line;
 float paint=stripe*COLOR.b*chips*smoothstep(.13,.57,info.r+grit.g*.36);
 paint*=(1.-setts)*(1.-hole)*(1.-fixed_up)*(1.-.75*crack)*(1.-.55*made.g*smoothstep(.35,.65,crack_map.a));
 color=mix(color,vec3(.64,.59,.46),paint*.79);
 float dirt=height_mix(smoothstep(.55,1.13,edge)*(1.-boundary),info.r,1.-info.r);
 float margin=height_mix(smoothstep(.83,1.23,edge)*(1.-boundary),info.r,grit.r);
 color=mix(color,gravel*vec3(.54,.40,.24),dirt);
 color=mix(color,sample_bank(turf,world*.066,w)*vec3(.45,.64,.54),margin);
 if(edge>1.17+grit.g*.18 && boundary<.05) discard;
 float rain=squall_strength(p);
 // Pool in low, flat hollows and in compacted ruts. Bridge decks drain.
 float floodplain=(1.-smoothstep(2.12,2.58,world.y))*smoothstep(.86,.995,n.y);
 float drainage=max(rain,floodplain*unsealed);
 float pool=height_mix(smoothstep(.38,.72,noise.y+.26*rut-.11*berm),info.r,.82);
 // Water stands between the setts, and in every hole long after the rain.
 pool=mix(pool,smoothstep(.62,.28,skin.a),setts*.9);
 pool=max(pool,smoothstep(.34,.85,worn.x));
 // Big stones stick out of the mud.
 float mud=unsealed*drainage*smoothstep(.18,.58,noise.x+.24*rut)*(1.-.8*cover*smoothstep(.55,.85,skin.a));
 float wet=clamp(max(rain*(.58+.42*pool),max(mud*(.4+.6*pool),drainage*rut*unsealed)),0.,1.);
 wet=max(wet,smoothstep(.45,.9,worn.x)*smoothstep(.1,.5,made.a+rain));
 color=mix(color,vec3(.115,.062,.027)*(.71+.48*detail.b),mud*.88);
 float water=pool*drainage*(1.-bridge*.6);
 float rough=mix(clamp(info.g+.04,.85,.95),.69+(noise.r-.5)*.21,chips);
 rough=mix(rough,knob.b,cover*.8);
 rough=mix(rough,.66,max(tar,rim)*.7);
 vec2 bump=(sample_bank(relief,uv,w).rg-.5)*1.25+(detail.rg-.5)*.53;
 float power=mix(.78,.36,chips)*(.76+noise.z*.48)*(1.-soil*.41);
 // Differentiate across the lane so wheel berms face in the correct
 // direction on either side of bends. No displacement of the road mesh.
 float rut_slope=unsealed*intensity*sign(track)*sign(UV.x)*
  (smoothstep(.02,.085,print_dist)-1.62*smoothstep(.09,.157,print_dist)+.62*smoothstep(.16,.23,print_dist));
 vec3 side=normalize((INV_VIEW_MATRIX*vec4(TANGENT,0.)).xyz);
 n=normalize(n-side*.21*rut_slope);
 // Washboard: wheels shake loose roads into small waves.
 float waves=unsealed*made.g*smoothstep(.45,.7,noise.y)*(1.-hole)*(1.-smoothstep(.5,.8,lip))*(1.-crossing)*float(lane);
 power*=1.-.87*water;
 ALBEDO=color*(1.-wet*.37);
 float trough=unsealed*drainage*smoothstep(.26,.77,rut);
 wet=max(wet,max(trough,water));
 ROUGHNESS=mix(mix(rough,.5,paint),mix(.23,.105,water),wet);
 float edge_ao=1.-.28*bridge*smoothstep(.75,.98,lip);
 AO=edge_ao*packed_map.r*(1.-rut*.22*unsealed)*(1.-.3*crack*chips)*mix(1.,knob.a,cover)*(1.-.35*worn.w);
 METALLIC=packed_map.b;
 power*=1.-.55*cover;
 vec3 top=road_normal(n,w,bump,power);
 vec2 stand=(knob.rg*2.-1.)*cover*(1.-.85*water)*(layer==0?.7:1.15);
 stand.y+=waves*.16*sin(m.y*8.6+noise.x*5.);
 NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(top+side_way*stand.x-on_way*stand.y+vec3(lips.x,0.,lips.y)*chips*(1.-setts)*(1.-water)));
}
