shader_type spatial;
// A vehicle from motor_pool.gd. Wheels carry their place in UV2: x is how far along the
// body the axle sits, y the radius, plus ten for a wheel that steers. Tracks have y below zero.
// A tank's gun carries the height of its pins plus twenty in y, and their place in x.
// A bumper carries its height plus forty in y, and its place along the body in x.
#include "res://sky.gdshaderinc"
#include "res://paintwork.gdshaderinc"
#include "res://weathering.gdshaderinc"
// Metres travelled, steering angle, half the width between the wheels and the gun's elevation.
instance uniform vec4 motion : instance_index(0)=vec4(0.,0.,.7,0.);
// How worn it is, from 0 to 1, and where on the sheet it starts.
instance uniform vec4 history : instance_index(1)=vec4(.22,.1,.4,0.);
// What crashes and gunfire did to it. See dents.gd for the bits in x. y is soot from 0 to 1.
instance uniform vec4 harm : instance_index(2)=vec4(0.);
// How far the nose and the tail are pushed in, half the length and half the width.
instance uniform vec4 crush : instance_index(3)=vec4(0.,0.,2.,.8);
// Bullet marks on the left, the right, the nose and the tail, from 0 to 1.
instance uniform vec4 marks : instance_index(4)=vec4(0.);
varying float belt;
varying float upright;
varying vec3 spot;      // In the body's own metres.
varying vec3 turned_to; // Which way this part faces.
varying float buckled;

float lot(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }

// Splinters: x is how far inside one a point lies, y and z two numbers of its own.
vec3 splinter(vec2 p){
 vec2 id=floor(p);
 vec2 f=p-id;
 vec3 best=vec3(9.,0.,0.);
 float second=9.;
 for(int y=-1;y<2;y++) for(int x=-1;x<2;x++){
  vec2 o=vec2(float(x),float(y));
  vec2 h=vec2(lot(id+o),lot(id+o+19.3));
  float d=length(o+h*.92-f);
  if(d<best.x){ second=best.x; best=vec3(d,h); }
  else second=min(second,d);
 }
 return vec3(second-best.x,best.yz);
}

void vertex(){
 upright=1.-abs(NORMAL.y);
 belt=step(UV2.y,-.5);
 spot=VERTEX;
 turned_to=NORMAL;
 buckled=0.;
 int broken=int(harm.x+.5);
 if(UV2.y>35.){
  int end=UV2.x<0. ? 0 : 1;
  if((broken&(1024<<end))!=0) VERTEX=vec3(0.,.6,UV2.x*.8);
  else if((broken&(256<<end))!=0){
   // One end has come off and drags along the ground.
   float side=end==0 ? 1. : -1.;
   vec2 pin=vec2(side*crush.w*.86,UV2.y-40.);
   float fall=asin(clamp((pin.y-.08)/(crush.w*1.75),0.,.9))*side;
   float c=cos(fall);
   float s=sin(fall);
   vec2 q=VERTEX.xy-pin;
   VERTEX.xy=pin+vec2(q.x*c-q.y*s,q.x*s+q.y*c);
   NORMAL.xy=vec2(NORMAL.x*c-NORMAL.y*s,NORMAL.x*s+NORMAL.y*c);
   VERTEX.z+=(UV2.x<0. ? -1. : 1.)*.07*clamp(-q.x*side,0.,1.);
  }
 }
 else if(UV2.y>15.){
  vec2 pins=vec2(UV2.y-20.,UV2.x);
  float c=cos(motion.w);
  float s=sin(motion.w);
  vec2 q=VERTEX.yz-pins;
  VERTEX.yz=pins+vec2(q.x*c-q.y*s,q.x*s+q.y*c);
  NORMAL.yz=vec2(NORMAL.y*c-NORMAL.z*s,NORMAL.y*s+NORMAL.z*c);
 }
 else if(UV2.y>.01){
  float steers=step(5.,UV2.y);
  float r=UV2.y-10.*steers;
  float a=-motion.x/r;
  vec3 hub=vec3(0.,r,UV2.x);
  vec3 p=VERTEX-hub;
  float c=cos(a);
  float s=sin(a);
  p.yz=vec2(p.y*c-p.z*s,p.y*s+p.z*c);
  NORMAL.yz=vec2(NORMAL.y*c-NORMAL.z*s,NORMAL.y*s+NORMAL.z*c);
  float mid=sign(VERTEX.x)*motion.z;
  float turn=motion.y*steers;
  c=cos(turn);
  s=sin(turn);
  p.x-=mid;
  p.xz=vec2(p.x*c+p.z*s,-p.x*s+p.z*c);
  NORMAL.xz=vec2(NORMAL.x*c+NORMAL.z*s,-NORMAL.x*s+NORMAL.z*c);
  p.x+=mid;
  VERTEX=p+hub;
 }
 // Sheet metal folds in where it was hit. Points that touch stay together.
 if(crush.x+crush.y>.001 && (UV2.y<.01 || UV2.y>35.)){
  float front=step(spot.z,0.);
  float deep=front>.5 ? crush.x : crush.y;
  float near=clamp((abs(spot.z)-crush.z*.42)/(crush.z*.58),0.,1.);
  vec3 cell=floor(spot*vec3(3.1,4.,3.3)+.5);
  float h=lot(cell.xy+cell.z*7.);
  buckled=near*min(1.,deep*3.2);
  VERTEX.z+=(front*2.-1.)*deep*near*(.55+.75*h);
  VERTEX.y+=deep*near*(1.-near)*(1.1+h)*step(.55,spot.y);
  VERTEX.x*=1.-deep*near*.22*h;
 }
}

void fragment(){
 vec3 glow;
 paintwork(UV,COLOR,NORMAL,VERTEX,ALBEDO,ROUGHNESS,METALLIC,glow);
 if(COLOR.a>.63) corrode(texture(age,UV*vec2(1.,-1.)/2.2+history.yz),history.x,turned(NORMAL,VERTEX),upright,ALBEDO,ROUGHNESS,METALLIC);
 // Shoes of the track, joined by pins.
 float shoe=fract((UV.x+motion.x)/.15);
 ALBEDO*=mix(1.,mix(.38,1.25,smoothstep(.10,.18,shoe)*smoothstep(.98,.88,shoe)),belt);
 int broken=int(harm.x+.5);
 if(broken!=0 || harm.y>.01 || dot(marks,vec4(1.))>.01 || buckled>.01){
  bool side=abs(turned_to.x)>.62;
  bool ahead=turned_to.z<0.;
  vec2 flat_at=side ? spot.zy : spot.xy;
  float grime=texture(age,flat_at/1.9+history.yz).a;
  if(COLOR.a<.12){
   // Lamps: nose left and right, then tail left and right.
   int bit=(spot.z<0. ? 1 : 4)<<(spot.x<0. ? 0 : 1);
   if((broken&bit)!=0){ glow=vec3(0.); ALBEDO=vec3(.018)+vec3(.35)*step(.90,lot(floor(flat_at*85.))); ROUGHNESS=.35; }
  }
  else if(abs(COLOR.a-.25)<.12 && upright>.25){
   int pane=side ? (turned_to.x<0. ? 64 : 128) : (ahead ? 16 : 32);
   if((broken&(pane<<8))!=0){
    // Knocked out. Splinters of glass stay in the frame here and there.
    vec3 bit_of=splinter(flat_at*vec2(6.5,7.5)+vec2(0.,flat_at.x*1.7));
    float stays=step(.74,bit_of.y+.22*smoothstep(.16,.0,abs(spot.y-1.06)));
    float rim=smoothstep(.09,.02,bit_of.x);
    ALBEDO=mix(vec3(.005,.005,.006),mix(vec3(.030,.048,.055),vec3(.34,.40,.42),rim),stays);
    ROUGHNESS=mix(1.,.12+.5*rim,stays);
   }
   else if((broken&pane)!=0){
    // A star of cracks round where it was struck, finer toward the middle.
    vec2 from=flat_at-vec2(side ? -.1 : .22,1.22);
    float r=max(length(from),.02);
    vec3 web=splinter(vec2(atan(from.y,from.x)*2.9+40.,log(r)*2.6));
    float star=smoothstep(.085,.015,web.x)*smoothstep(1.1,.12,r)+smoothstep(.075,.03,r)*.9;
    ALBEDO=mix(ALBEDO,vec3(.50,.56,.58),clamp(star,0.,1.)*.85);
    ALBEDO+=vec3(.05,.06,.065)*web.y*smoothstep(.55,.1,r);
    ROUGHNESS=mix(ROUGHNESS,.75,clamp(star,0.,1.));
   }
  }
  // Holes where rounds went in, with bare metal round them.
  float thick=side ? (turned_to.x<0. ? marks.x : marks.y) : (ahead ? marks.z : marks.w);
  if(thick>.01 && upright>.2 && COLOR.a>.12){
   vec2 g=flat_at/.15;
   vec2 id=floor(g);
   vec2 h=vec2(lot(id),lot(id+41.7));
   float d=length(fract(g)-.5-(h-.5)*.5);
   float on=step(fract(h.x*7.31+h.y*3.7),thick*.34);
   float r=.09+.07*h.y;
   float burr=.85+.3*lot(floor(vec2(atan(fract(g.y)-.5,fract(g.x)-.5)*2.,h.x*9.)));
   ALBEDO=mix(ALBEDO,mix(ALBEDO,vec3(.36,.35,.33),.75),on*(1.-smoothstep(r*1.25*burr,r*1.6*burr,d)));
   ALBEDO*=1.-.96*on*(1.-smoothstep(r*.75,r*.98,d));
  }
  // Folds catch the light, paint cracks off along them and dirt fills them.
  if(buckled>.01){
   vec2 sheet=abs(turned_to.y)>.6 ? spot.xz : flat_at;
   vec3 fold=splinter(sheet*vec2(3.3,4.6)+vec2(sheet.y*.8,0.));
   vec3 lean=(vec3(fold.y,fold.z,lot(fold.yz))-.5)*1.15*buckled;
   NORMAL=normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(lean,0.)).xyz);
   ALBEDO*=1.-.45*buckled*smoothstep(.10,.0,fold.x);
   ALBEDO=mix(ALBEDO,mix(vec3(.05,.045,.04),vec3(.30,.29,.27),step(.62,grime)),buckled*.55*smoothstep(.45,.75,texture(wear,flat_at*1.3).g+grime*.25));
  }
  float soot=harm.y*smoothstep(1.05-harm.y*.75,1.35-harm.y*.75,grime+.45*smoothstep(.2,1.,-spot.z/crush.z)+.15*spot.y);
  ALBEDO=mix(ALBEDO,vec3(.016,.014,.013),soot*.85);
  ROUGHNESS=mix(ROUGHNESS,.95,soot);
  METALLIC*=1.-soot;
 }
 EMISSION=glow*mix(3.6,6.,sky_light.w);
}
