// What rockets, rounds and fire did to one building. demolition.gd gives a building materials of
// its own when it is first hit. Until then the count is zero and none of this runs.
const int WOUNDS=12;
uniform int wound_count=0;
uniform vec4 wounds[WOUNDS];   // Middle, in the building's own metres, and reach. Below zero: bullet marks.
uniform float wrecked=0.;      // Over the whole building, 0 to 1.
uniform float burning=0.;
uniform float crumple=0.;      // 0 to 1 while it comes down.

// x is how deep a point lies in a hole, above zero inside. y is soot, z closeness to a blast, w bullet marks.
vec4 injuries(vec3 at,float grain){
 vec4 sum=vec4(-1.,0.,0.,0.);
 for(int i=0;i<wound_count;i++){
  vec3 d=at-wounds[i].xyz;
  float reach=abs(wounds[i].w);
  float far=length(d)/reach;
  if(wounds[i].w<0.){ sum.w=max(sum.w,1.-smoothstep(.35,1.,far)); continue; }
  sum.x=max(sum.x,.41+(grain-.5)*.42-far);
  d.y*=d.y>0. ? .40 : 1.3;    // Soot climbs.
  float smoke=length(d)/reach;
  sum.y=max(sum.y,1.-smoothstep(.34,1.5,smoke+(grain-.5)*.6));
  sum.z=max(sum.z,1.-smoothstep(.35,1.7,far));
 }
 return sum;
}

// Chipped marks of rounds: x is the pit, y the pale rim round it.
vec2 pocks(vec2 metres,float thick){
 vec2 g=metres/.27;
 vec2 id=floor(g);
 vec2 h=fract(sin(vec2(dot(id,vec2(127.1,311.7)),dot(id,vec2(269.5,183.3))))*43758.5453);
 float r=.10+.16*h.x;
 float d=length(fract(g)-.5-(h-.5)*.45);
 float on=step(fract(h.x*7.31+h.y*3.7),thick*.8);
 return on*vec2(1.-smoothstep(r*.5,r*.85,d),1.-smoothstep(r*1.1,r*2.1,d));
}

// Walls lean, split and slide while a building comes down. Corners that touch stay together.
vec3 toppled(vec3 at){
 vec3 id=floor(at*1.25+.5);
 vec3 h=fract(sin(vec3(dot(id,vec3(12.99,78.23,37.72)),dot(id,vec3(39.35,11.14,83.16)),dot(id,vec3(73.16,52.24,9.15))))*43758.5453);
 return at+crumple*((h-.5)*vec3(1.9,1.3,1.9)-vec3(0.,max(at.y,0.)*.30*h.y,0.));
}
