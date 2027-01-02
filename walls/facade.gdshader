shader_type spatial;

// Walls with real-looking windows and no extra geometry. Each window is set back into the wall.
// Behind its glass, the eye's ray finds where it lands in a room, and the picture of that room
// is looked up there, so the room shifts as you move. See tools/rooms/render.gd for the pictures.
// walls/mason.gd builds the walls: UV counts openings along and storeys up, UV2 is the size of one
// opening's cell in metres, and the alpha of the colour is the kind of opening in sixteenths.
#include "res://sky.gdshaderinc"
#include "res://walls/cladding.gdshaderinc"
#include "res://walls/wounds.gdshaderinc"
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform sampler2DArray rooms : source_color, filter_linear_mipmap, repeat_disable;
// Paint of a building, and the layer of its walls in sixteenths.
instance uniform vec4 cladding : source_color, instance_index(0)=vec4(.58,.57,.54,.0625);
// Middle and half size of each kind of opening: none, window, band, tall glass, door, shop, high window and balcony door.
const vec4 OPENING[8]=vec4[](vec4(.5,.5,0.,0.),vec4(.5,.56,.29,.28),vec4(.5,.56,.455,.235),vec4(.5,.53,.42,.40),
 vec4(.5,.36,.24,.36),vec4(.5,.44,.44,.37),vec4(.5,.72,.38,.13),vec4(.5,.41,.27,.38));
const float RECESS=.17;
const float DEEP=4.2;
const float PICTURE=512.;
varying vec3 sight;
varying vec3 face;
varying flat vec2 building;
varying flat vec2 CELL;
varying flat float kind;
varying vec3 spot;         // In the building's own metres.
varying flat vec3 past;     // How worn it is and where on the sheet of age it starts.

void vertex(){
 face=NORMAL;
 spot=VERTEX;
 if(crumple>0.) VERTEX=toppled(VERTEX);
 building=MODEL_MATRIX[3].xz;
 past=vec3(years(building),another(building));
 CELL=UV2;
 kind=COLOR.a;
 vec3 gap=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-INV_VIEW_MATRIX[3].xyz;
 sight=vec3(dot(gap,MODEL_MATRIX[0].xyz),dot(gap,MODEL_MATRIX[1].xyz),dot(gap,MODEL_MATRIX[2].xyz));
}

float hash(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }

// How far a point lies inside an opening: one inside, zero outside, soft over a pixel.
float within(vec2 away,vec2 half_size,vec2 soft){
 vec2 inset=1.-smoothstep(half_size-soft,half_size+soft,away);
 return inset.x*inset.y;
}

void fragment(){
 bool along=abs(face.z)>.5;
 vec2 units=UV;
 vec2 meters=units*CELL;
 vec2 pixel=max(fwidth(meters),vec2(.002));
 vec2 soft=pixel/CELL;
 float far=smoothstep(.16,.62,max(soft.x,soft.y));
 vec2 index=floor(units);
 vec2 cell=fract(units);
 float side=along ? sign(face.z) : 2.*sign(face.x);
 vec2 block=floor(building*3.1)+side*17.;
 float seed=hash(index+block);
 int opening=int(kind*16.+.5);
 bool ground=index.y<.5;
 bool entry=opening==4;
 vec2 middle=OPENING[opening].xy;
 vec2 size=OPENING[opening].zw;
 float style=opening==1 || opening==7 || entry ? .2 : (opening==2 || opening==6 ? .6 : .9);
 float wall=opening==0 ? 0. : 1.;
 vec2 away=abs(cell-middle);
 float windows=within(away,size,soft)*wall;
 float cover=mix(windows,wall*size.x*size.y*4.,far);

 // Holes, soot and broken glass.
 bool injured=wound_count>0 || wrecked>0.;
 vec4 hurt=vec4(-1.,0.,0.,0.);
 vec2 grime=vec2(0.);
 vec2 rough_at=vec2(0.);
 float hole=0.;
 float smashed=0.;
 float ablaze=0.;
 if(injured){
  rough_at=meters*vec2(1.,-1.)/2.1+past.yz;
  grime=texture(age,rough_at).ra;
  hurt=injuries(spot,grime.x);
  hole=smoothstep(0.,.015+.15*max(pixel.x,pixel.y),hurt.x);
  // Each window breaks as a whole, from what hit near its middle.
  vec2 off=(middle-cell)*CELL;
  vec4 blow=injuries(spot+(along ? vec3(off.x,off.y,0.) : vec3(0.,off.y,off.x)),.5);
  ablaze=burning*smoothstep(.15,.7,max(blow.z,wrecked*.7));
  smashed=wall*step(fract(seed*91.7),max(max(blow.z*1.9,blow.w*1.15),wrecked*.9));
 }

 // Paint over a scanned wall.
 vec3 tone;
 vec4 body;
 float shade=clad(meters+side*.37,floor(cladding.a*16.+.5),NORMAL,VERTEX,(VIEW_MATRIX*vec4(sky_sun.xyz,0.)).xyz,tone,body);
 vec3 paint=cladding.rgb*COLOR.rgb;
 vec3 weather=texture(wear,meters*.087+building*.008).rgb;
 // A blast shakes paint and plaster off all round it.
 mellow(meters+vec2(side*.37,0.),past.yz,floor(cladding.a*16.+.5),past.x+1.5*hurt.z+.5*wrecked,1.,paint,tone,body);
 vec3 stone=tone*mix(.45,1.,body.a)*(.92+weather.r*.16)*(1.-.5*shade);
 // Splashes from the ground.
 stone*=mix(vec3(1.),vec3(.60,.53,.46),.8*smoothstep(.9,0.,meters.y+weather.g*.9));
 // A pale sill and a dark line of damp under each opening.
 vec2 below=vec2(away.x,middle.y-size.y-cell.y);
 float sill=(1.-far)*wall*(entry || opening==7 ? 0. : 1.)*(1.-smoothstep(size.x+.02,size.x+.03+soft.x,below.x));
 stone=mix(stone,paint*1.16,.8*sill*smoothstep(-soft.y,0.,below.y)*(1.-smoothstep(.032,.036+soft.y,below.y)));
 stone*=1.-.24*sill*smoothstep(.034,.04+soft.y,below.y)*(1.-smoothstep(.05,.17,below.y));

 if(injured){
  float scorched=wrecked*.75*smoothstep(1.02-wrecked*.55,1.25-wrecked*.5,grime.y);
  // Smoke leaves a fan of soot over each window it came out of.
  float over=(cell.y-middle.y-size.y)*CELL.y;
  float fan=smashed*(1.-far)*smoothstep(.25,.7,max(hurt.y,wrecked))*step(0.,over)*(1.-smoothstep(.1,1.3,over+grime.x*.5))*(1.-smoothstep(size.x*.8,size.x*1.25+over*.2,away.x));
  float soot=max(max(hurt.y,scorched),fan);
  stone=mix(stone,vec3(.022,.019,.017)*(.6+.8*grime.y),soot*.88);
  if(hurt.w>0.){
   vec2 pit=pocks(meters,hurt.w);
   stone=mix(mix(stone,stone*1.5+.05,pit.y*.45),stone*.16,pit.x);
  }
  float lip=smoothstep(-.12,-.04,hurt.x);
  stone=mix(stone,vec3(.21,.15,.115)*(.35+.9*grime.x),lip*.85);
 }

 vec3 tint=stone;
 vec3 shine=vec3(0.);
 float rough=mix(.6,1.,body.b);
 float metal=0.;
 float polish=.5;
 float night=sky_light.w;
 if(cover>.002 || hole>.002){
  // Two windows look into the same room.
  vec2 place=vec2(floor(index.x*.5),index.y);
  float pick=hash(place*1.7+block+3.);
  float mood=fract(pick*57.31);
  // The lights go out in rooms that were hit.
  float lit=step(mix(.72,.5,night),mood)*step(hurt.z+wrecked*.9,.34);
  vec3 warmth=mix(vec3(1.22,.93,.64),vec3(.92,1.,1.1),step(.72,fract(pick*19.7)));
  vec3 average=mix(vec3(.030,.040,.046)*(.4+sky_sun.w),vec3(.50,.35,.19),night*.5);
  vec3 inside=average;
  float glazed=1.;
  float frame=0.;
  vec3 reveal=vec3(0.);
  vec3 seen_room=vec3(.25);
  if(far<.98){
   float into=max(-dot(sight,face),.04);
   vec2 slope=clamp(vec2(along ? sight.x : sight.z,sight.y)/into,vec2(-9.),vec2(9.));
   // The glass sits behind the wall's face, so its edge hides or shows the sides of the opening.
   vec2 glass=units+slope*RECESS/CELL;
   vec2 at=glass-index;
   vec2 reach=abs(at-middle);
   glazed=within(reach,size,soft);
   reveal=paint*(at.y>middle.y+size.y ? .30 : (at.y<middle.y-size.y ? .95 : .56));
   // A frame round the glass, and bars across it.
   vec2 rim=vec2(.045,.030);
   frame=1.-within(reach,size-rim,soft*.7);
   float bar=style<.5 ? reach.x : abs(reach.x-size.x*.5);
   frame=max(frame,1.-smoothstep(.014,.014+soft.x,bar));
   if(style>=.78 && !entry) frame=max(frame,1.-smoothstep(.010,.010+soft.y,abs(at.y-.36)));
   if(hole>0.){
    // The same hole seen at the back of the wall. What is not open there is the broken edge.
    vec3 deeper=spot+(along ? vec3(slope.x,slope.y,0.) : vec3(0.,slope.y,slope.x))*.27;
    float through=smoothstep(-.005,.015,injuries(deeper,texture(age,rough_at+slope*vec2(1.,-1.)*.27/2.1).r).x);
    glazed=mix(glazed,through,hole);
    frame*=1.-hole;
    reveal=mix(reveal,mix(vec3(.20,.125,.09),vec3(.17,.16,.145),grime.y)*(.25+.75*grime.x),hole);
   }
   // Follow the ray through a room four metres wide to the first wall, floor or ceiling.
   vec2 wide=vec2(CELL.x*2.,CELL.y);
   vec2 enter=vec2(fract(glass.x*.5)-.5,clamp(at.y,0.,1.)-.5)*wide;
   enter=clamp(enter,-wide*.5+.01,wide*.5-.01);
   vec2 steer=mix(slope,vec2(.001),step(abs(slope),vec2(.001)));
   vec2 limit=(sign(steer)*wide*.5-enter)/steer;
   float run=min(DEEP,min(limit.x,limit.y));
   vec2 land=(enter+slope*run)/wide;
   land.x*=mood>.5 ? 1. : -1.;
   vec2 uv=clamp(.5+land/(1.+run/DEEP),vec2(.004),vec2(.996));
   uv.y=1.-uv.y;
   float layer=floor(pick*15.99);
   if(ground && layer>9.5 && layer<10.5) layer=15.;
   float level=log2(max(1.,max(pixel.x,pixel.y)/wide.x*PICTURE));
   vec4 seen=textureLod(rooms,vec3(uv,layer),level);
   seen_room=seen.rgb;
   // By day, rooms are dim beside the street. After dark, lit rooms glow and others show only screens.
   vec3 day_room=seen.rgb*mix(.13,.40,lit)*(.25+.75*sky_sun.w);
   vec3 night_room=seen.rgb*mix(vec3(.012,.016,.026),warmth*1.05,lit)+seen.rgb*seen.a*mix(.5,1.1,lit);
   inside=mix(day_room,night_room,night);
   // Daylight reaches the floor and walls near the glass.
   inside*=1.+.55*sky_sun.w*(1.-night)*(1.-run/DEEP);
   // Blinds hang part of the way down some windows, in cloth or slats.
   float drop=fract(seed*23.7);
   float down=(middle.y+size.y-at.y)/(size.y*2.);
   float hung=drop<.34 && !entry ? (.22+.72*fract(seed*71.3))*(1.-hole) : 0.;
   if(down<hung){
    float slats=step(.5,fract(seed*131.));
    float line=smoothstep(.30,.42,fract(at.y*CELL.y*13.));
    float fine=1.-smoothstep(.012,.035,pixel.y);
    vec3 cloth=mix(vec3(.60,.57,.50),vec3(.42,.46,.47),step(.6,fract(seed*17.)));
    vec3 lamplight=mix(cloth*.04,cloth*warmth*.62,lit);
    vec3 blind=mix(cloth*.42*(.2+.8*sky_sun.w),lamplight,night);
    inside=mix(inside,blind,mix(.94,mix(.72,line,fine),slats));
   }
   if(entry) inside*=.62;
  }
  // Splinters of glass stay in the frame of a broken window.
  float clear=hole;
  if(smashed>0. && far<.98){
   vec2 p=(cell-middle)/max(size,vec2(.01));
   float round_it=atan(p.y,p.x)+3.1416;
   float turned_by=round_it*1.6+.42*sin(round_it*2.+seed*30.)+.3*sin(round_it*5.+seed*77.)+seed*9.;
   float odd=fract(sin(floor(turned_by)*12.99+floor(seed*50.))*4375.85);
   float tip=mix(.18,.82,fract(odd*7.7));
   float at_tooth=fract(turned_by);
   float tooth=(at_tooth<tip ? at_tooth/tip : (1.-at_tooth)/(1.-tip))*odd*odd;
   clear=max(clear,smashed*step(max(abs(p.x),abs(p.y)),1.-.07-.86*tooth));
  }
  if(injured){
   inside*=1.-.8*max(hurt.y,wrecked*.6);
   if(ablaze>.01){
    // Tongues of fire climb behind the opening and light up what is left of the room.
    float flicker=.7+.3*sin(TIME*11.3+seed*40.)*sin(TIME*7.1+seed*23.);
    float lick=texture(wear,vec2(meters.x*.38+seed,meters.y*.15-TIME*.33)).g*.5+texture(wear,vec2(meters.x*.95-seed,meters.y*.36-TIME*.71)).g*.5;
    float up=clamp((cell.y-middle.y+size.y)/max(size.y*2.,.1),0.,1.2);
    float tongue=smoothstep(.06,.62,(lick-.42)*1.9*flicker-up*.40);
    inside+=ablaze*(seen_room*vec3(.75,.24,.06)*flicker+mix(vec3(.55,.07,.004),vec3(1.9,.66,.08),tongue*tongue)*tongue*(.45+.55*fract(seed*17.3)));
   }
  }
  inside=mix(inside,average*(1.-.7*smashed),far);
  float opened=max(windows*(1.-far)+cover*far,hole);
  float pane=opened*mix(glazed*(1.-frame),1.,far);
  float wood=opened*glazed*frame*(1.-far);
  float cheek=opened*(1.-glazed)*(1.-far);
  vec3 metalwork=style<.5 ? vec3(.62,.60,.55) : vec3(.085,.10,.11);
  if(entry) metalwork=vec3(.12,.19,.20);
  tint=mix(stone,reveal,cheek);
  tint=mix(tint,metalwork,wood);
  // The glass itself is almost clear: dark, smooth, and bright with sky at a low angle.
  tint=mix(tint,vec3(.012,.018,.020),pane);
  rough=mix(rough,.45,wood);
  float glassy=pane*(1.-max(clear,smashed*far));
  rough=mix(rough,mix(1.,.05+.03*weather.g,glassy),pane);
  metal=.12*glassy;
  polish=mix(.5,glassy,pane);
  // Old glass is never flat. Each pane leans a little, and ripples.
  vec2 lean=(vec2(seed,fract(seed*7.13))-.5)*.034+(vec2(weather.g,weather.b)-.5)*.014;
  vec3 tilt=(along ? vec3(lean.x,lean.y,0.) : vec3(0.,lean.y,lean.x))*(1.-far);
  NORMAL=normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(tilt*glassy,0.)).xyz);
  float facing=clamp(dot(NORMAL,VIEW),0.,1.);
  float mirror=.16+.84*pow(1.-facing,5.);
  shine=inside*(1.-mirror*.85*glassy)*pane;
 }
 float near=(1.-max(cover,hole))*(1.-smoothstep(40.,110.,-VERTEX.z));
 if(near>.01) NORMAL=raised(NORMAL,VERTEX,meters,body.rg*2.-1.,.8*near);
 ALBEDO=tint;
 ROUGHNESS=rough;
 METALLIC=metal;
 SPECULAR=polish;
 EMISSION=shine;
}
