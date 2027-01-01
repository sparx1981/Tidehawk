shader_type spatial;
// A figure from people.gd. UV2.x names the moving part: 1 left leg, 2 right leg,
// 3 chest and head, 4 arms and weapon. UV2.y says how far an arm follows.
#include "res://sky.gdshaderinc"
#include "res://paintwork.gdshaderinc"
// Walking phase, stride from 0 to 1, aim above level in radians, and how ready the
// weapon is: 1 at the shoulder, 0 lowered, -1 limp.
instance uniform vec4 gait=vec4(0.,0.,0.,.3);
const float SIZE=.85;

void swing(inout vec3 p,inout vec3 n,float pivot,float angle){
 float c=cos(angle);
 float s=sin(angle);
 p.y-=pivot;
 p.yz=vec2(p.y*c-p.z*s,p.y*s+p.z*c);
 p.y+=pivot;
 n.yz=vec2(n.y*c-n.z*s,n.y*s+n.z*c);
}

void vertex(){
 float part=floor(UV2.x+.5);
 vec3 p=VERTEX/SIZE;
 vec3 n=NORMAL;
 float limp=clamp(-gait.w,0.,1.);
 if(part>.5 && part<2.5){
  float side=part<1.5?1.:-1.;
  float knee=.10+.10*limp+gait.y*max(0.,side*cos(gait.x))*.95;
  float hip=side*(gait.y*.58*sin(gait.x)+(1.-gait.y)*mix(.13,.30,limp))+knee*.30;
  float shin=smoothstep(.57,.46,p.y);
  swing(p,n,.52,-knee*shin);
  swing(p,n,.95,hip*smoothstep(1.02,.86,p.y));
 } else if(part>2.5){
  float lift=clamp(gait.z,-.7,1.25);
  if(part>3.5){
   float arm=lift*.62*clamp(gait.w,0.,1.)-.62*(1.-clamp(gait.w,0.,1.))-.72*limp;
   swing(p,n,1.40,arm*UV2.y);
  }
  swing(p,n,1.02,(lift*.38*clamp(gait.w,0.,1.)-gait.y*.13)*smoothstep(1.0,1.22,p.y));
  float twist=gait.y*.10*sin(gait.x);
  p.xz+=vec2(-p.z,p.x)*twist;
 }
 p.y+=gait.y*(.022*cos(gait.x*2.)-.022)-.006*(1.-gait.y);
 VERTEX=p*SIZE;
 NORMAL=n;
}

void fragment(){
 vec3 glow;
 paintwork(UV,COLOR,NORMAL,VERTEX,ALBEDO,ROUGHNESS,METALLIC,glow);
 EMISSION=glow*mix(3.6,6.,sky_light.w);
}
