shader_type spatial;
// A vehicle from motor_pool.gd. Wheels carry their place in UV2: x is how far along the
// body the axle sits, y the radius, plus ten for a wheel that steers. Tracks have y below zero.
// A tank's gun carries the height of its pins plus twenty in y, and their place in x.
#include "res://sky.gdshaderinc"
#include "res://paintwork.gdshaderinc"
#include "res://weathering.gdshaderinc"
// Metres travelled, steering angle, half the width between the wheels and the gun's elevation.
instance uniform vec4 motion : instance_index(0)=vec4(0.,0.,.7,0.);
// How worn it is, from 0 to 1, and where on the sheet it starts.
instance uniform vec4 history : instance_index(1)=vec4(.22,.1,.4,0.);
varying float belt;
varying float upright;

void vertex(){
 upright=1.-abs(NORMAL.y);
 belt=step(UV2.y,-.5);
 if(UV2.y>15.){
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
}

void fragment(){
 vec3 glow;
 paintwork(UV,COLOR,NORMAL,VERTEX,ALBEDO,ROUGHNESS,METALLIC,glow);
 if(COLOR.a>.63) corrode(texture(age,UV*vec2(1.,-1.)/2.2+history.yz),history.x,turned(NORMAL,VERTEX),upright,ALBEDO,ROUGHNESS,METALLIC);
 // Shoes of the track, joined by pins.
 float shoe=fract((UV.x+motion.x)/.15);
 ALBEDO*=mix(1.,mix(.38,1.25,smoothstep(.10,.18,shoe)*smoothstep(.98,.88,shoe)),belt);
 EMISSION=glow*mix(3.6,6.,sky_light.w);
}
