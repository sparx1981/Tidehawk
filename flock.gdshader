shader_type spatial;
render_mode cull_back;
// Birds, fish and crabs from creatures.gd, many in one batch.
// Custom data of a bird: wing beat phase, wings open 0-1, strength of the beat, head down 0-1.
// Of a fish: swim phase, bend. Of a crab: step phase, pace.
uniform int kind=0;          // 0 bird, 1 fish, 2 crab
uniform float root=.05;      // Half width where the wings join.
uniform vec2 hip=vec2(0.);   // Height and place of the legs.
uniform vec2 nape=vec2(0.);  // Height and place of the neck.

void turn(inout vec2 p,inout vec2 n,vec2 pivot,float a){
 float c=cos(a);
 float s=sin(a);
 p-=pivot;
 p=vec2(p.x*c-p.y*s,p.x*s+p.y*c)+pivot;
 n=vec2(n.x*c-n.y*s,n.x*s+n.y*c);
}

void vertex(){
 vec4 c=INSTANCE_CUSTOM;
 float part=floor(UV2.x+.5);
 float t=UV2.y;
 vec3 p=VERTEX;
 vec3 n=NORMAL;
 if(kind==0){
  if(part>.5 && part<2.5){
   float side=part<1.5?1.:-1.;
   float out_x=abs(p.x)-root;
   // The tip lags behind the shoulder. A glide holds the wings slightly raised.
   float a=c.y*(.13+c.z*(.62*sin(c.x)+.34*t*sin(c.x-1.1)));
   float reach=out_x*mix(.10,1.,c.y);
   p.z+=out_x*(1.-c.y)*.47+c.z*c.y*t*.05*cos(c.x);
   p.y+=reach*sin(a)-(1.-c.y)*.012*t;
   p.x=side*(root+reach*cos(a)+(1.-c.y)*.012);
   n=normalize(n+vec3(-side*sin(a)*n.y,0.,0.));
  } else if(part>2.5 && part<3.5) turn(p.yz,n.yz,hip,-1.45*c.y);
  else if(part>3.5) turn(p.yz,n.yz,nape,c.w*1.55*t);
 } else if(kind==1){
  p.x+=sin(c.x-p.z*9.)*(.5+p.z*2.)*.05*(.4+c.y);
 } else {
  if(part>.5 && part<2.5) p.y+=max(0.,sin(c.x+(part<1.5?0.:3.14)))*.035*c.y*smoothstep(.10,.17,abs(p.x));
  else if(part>2.5) p.y+=.012*sin(c.x*.4);
 }
 VERTEX=p;
 NORMAL=n;
}

void fragment(){
 ALBEDO=COLOR.rgb;
 ROUGHNESS=kind==0?.86:.42;
 SPECULAR=.35;
}
