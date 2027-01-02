// Damage that the body of a vehicle and its windows share. See dents.gd.
// What crashes and gunfire did to it. See dents.gd for the bits in x. y is soot from 0 to 1.
instance uniform vec4 harm : instance_index(2)=vec4(0.);
// How far the nose and the tail are pushed in, half the length and half the width.
instance uniform vec4 crush : instance_index(3)=vec4(0.,0.,2.,.8);
// Bullet marks on the left, the right, the nose and the tail, from 0 to 1.
instance uniform vec4 marks : instance_index(4)=vec4(0.);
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

// Sheet metal folds in where it was hit. Points that touch stay together. w is how buckled it is.
vec4 folded(vec3 p){
 vec3 to=p;
 float front=step(p.z,0.);
 float deep=front>.5 ? crush.x : crush.y;
 float near=clamp((abs(p.z)-crush.z*.42)/(crush.z*.58),0.,1.);
 vec3 cell=floor(p*vec3(3.1,4.,3.3)+.5);
 float h=lot(cell.xy+cell.z*7.);
 to.z+=(front*2.-1.)*deep*near*(.55+.75*h);
 to.y+=deep*near*(1.-near)*(1.1+h)*step(.55,p.y);
 to.x*=1.-deep*near*.22*h;
 return vec4(to,near*min(1.,deep*3.2));
}
