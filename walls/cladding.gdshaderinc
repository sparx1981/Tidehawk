#include "res://weathering.gdshaderinc"
#include "res://depth.gdshaderinc"
// Scanned surfaces for walls and roofs, one layer each. walls/trim.gd names them in the same order.
// Paint goes over a layer by multiplying. Sunlit walls keep their colour when they are not too pale.
uniform sampler2DArray skin : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2DArray bump : repeat_enable, filter_linear_mipmap;   // Slope, roughness and shade.
// Metres covered by one repeat.
const float SPAN[12]=float[](1.,3.6,2.9,2.4,1.5,2.5,2.6,1.7,1.5,2.2,2.,1.15);

// Metres from the face of the stones, bricks, tiles and waves of iron to the bottom between them.
const float DEEP_WALL[12]=float[](0.,0.,0.,.024,.012,.045,.055,0.,.050,0.,.012,.024);

// Metres run to the right and up on a wall, and up the slope of a roof. point and normal are in
// the view, and so is sun, the way to the sun. Gives how much of the sun the stones keep off.
float clad(vec2 metres,float layer,vec3 normal,vec3 point,vec3 sun,out vec3 tone,out vec4 body){
 int k=int(layer+.5);
 vec2 flip=vec2(1.,-1.)/SPAN[k];
 vec2 at=metres*flip;
 vec2 dx=dFdx(metres)*flip;
 vec2 dy=dFdy(metres)*flip;
 float away=length(point);
 float deep=DEEP_WALL[k]*depth_left(away);
 float shade=0.;
 if(deep>.0005){
  // Which way the metres run in the view.
  vec3 p1=dFdx(point);
  vec3 p2=dFdy(point);
  vec3 q1=cross(p2,normal);
  vec3 q2=cross(normal,p1);
  float way=dot(p1,q1)<0. ? -1. : 1.;
  vec2 m1=dFdx(metres);
  vec2 m2=dFdy(metres);
  vec3 across=normalize((q1*m1.x+q2*m2.x)*way+vec3(1e-9));
  vec3 up=normalize((q1*m1.y+q2*m2.y)*way+vec3(1e-9));
  vec3 eye=-point/away;
  float lod=depth_lod(dx,dy,512.);
  vec3 seen=sink(skin,layer-1.,at,lod,-vec2(dot(eye,across),dot(eye,up))/max(dot(eye,normal),.10)*deep*flip);
  at=seen.xy;
  float facing=dot(sun,normal);
  if(facing>0.) shade=sink_shade(skin,layer-1.,seen,lod,vec2(dot(sun,across),dot(sun,up))/max(facing,.18)*deep*flip)*sun_edge()*smoothstep(0.,.15,facing);
 }
 tone=textureGrad(skin,vec3(at,layer-1.),dx,dy).rgb*3.4;
 body=textureGrad(bump,vec3(at,layer-1.),dx,dy);
 return shade;
}

// Turns the slope of a scan into the view, from how the metres run over the surface.
vec3 raised(vec3 normal,vec3 view_point,vec2 metres,vec2 slope,float strength){
 vec3 p1=dFdx(view_point);
 vec3 p2=dFdy(view_point);
 vec2 m1=dFdx(metres);
 vec2 m2=dFdy(metres);
 vec3 q1=cross(p2,normal);
 vec3 q2=cross(normal,p1);
 float way=dot(p1,q1)<0. ? -1. : 1.;
 vec3 across=q1*m1.x+q2*m2.x;
 vec3 up=q1*m1.y+q2*m2.y;
 float size=max(dot(across,across),dot(up,up));
 if(size<1e-18) return normal;
 return normalize(normal+(across*slope.x+up*slope.y)*strength*way*inversesqrt(size));
}

// What lies under the coat of each layer, how much of it can come off, how far cracks show, how
// much runs down the wall, and how much of that is rust rather than damp.
const float UNDER[12]=float[](7.,11.,9.,7.,4.,5.,6.,7.,8.,9.,7.,11.);
const float SHED[12]=float[](.30,.30,.075,.36,.42,0.,0.,.12,0.,0.,.30,0.);
const float SPLIT[12]=float[](0.,.75,.95,0.,0.,0.,.35,0.,0.,.5,0.,.35);
const float BLEED[12]=float[](.7,.55,.60,.95,.25,.15,.35,.8,0.,.2,.9,.45);
const float IRONY[12]=float[](1.,.15,.45,1.,.1,0.,.05,1.,0.,0.,1.,.1);

// Adds the years to a wall or roof. The paint comes apart from the scan, for where it is gone.
void mellow(vec2 metres,vec2 shift,float layer,float worn,float upright,vec3 paint,inout vec3 tone,inout vec4 body){
 int k=int(layer+.5);
 vec4 old=texture(age,metres*vec2(1.,-1.)/6.+shift);
 vec3 coat=paint*tone;
 float amount=worn*SHED[k];
 float bare=lost(old.r,amount);
 vec2 dx=dFdx(metres);
 vec2 dy=dFdy(metres);
 if(bare>.004){
  float below=UNDER[k];
  float span=SPAN[int(below+.5)];
  vec3 at=vec3((metres+shift*7.)*vec2(1.,-1.)/span,below-1.);
  vec2 gx=dx*vec2(1.,-1.)/span;
  vec2 gy=dy*vec2(1.,-1.)/span;
  vec3 raw=textureGrad(skin,at,gx,gy).rgb*3.4;
  // Brick, rubble, rust and grey old timber each have a colour of their own.
  raw*=k==1 ? vec3(.34,.20,.145) : (k==2 ? vec3(.36,.34,.31) : (k==4 ? vec3(.34,.315,.28) : vec3(.27,.125,.070)));
  coat=mix(coat,raw,bare);
  body=mix(body,textureGrad(bump,at,gx,gy),bare);
 }
 coat*=1.-.42*lip(old.r,amount);
 coat*=1.-.62*old.b*SPLIT[k]*smoothstep(.15,.75,worn)*(1.-bare);
 float run=old.g*BLEED[k]*worn*upright;
 coat=mix(coat,coat*mix(vec3(.56,.50,.42),vec3(.74,.42,.25),IRONY[k])+RUSTY*.16*IRONY[k],run);
 tone=coat*mix(1.,mix(.55,1.12,old.a),.30+.55*worn);
}
