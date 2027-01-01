// Paint jobs. hull.gdshader and panel.gdshader share these patterns.
// 0 factory green, 1 jungle digital, 2 desert, 3 city, 4 shark, 5 stealth black, 6 rescue orange.
uniform int livery=0;
// Shark mouth: front z, lip height, length and overall size.
uniform vec4 mouth=vec4(-2.50,-.36,1.30,1.);

float speck(vec2 p){
 return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float blotch(vec2 p){
 vec2 i=floor(p);
 vec2 f=fract(p);
 f*=f*(3.-2.*f);
 return mix(mix(speck(i),speck(i+vec2(1.,0.)),f.x),mix(speck(i+vec2(0.,1.)),speck(i+vec2(1.,1.)),f.x),f.y);
}
// Unfold the body so the pattern runs over the spine without a seam.
vec3 livery_color(vec3 p){
 vec2 q=vec2(p.z,p.y*1.08-abs(p.x)*.92);
 if(livery==1){
  q=floor(q/.115);
  float n=blotch(q*.19+3.7)*.62+blotch(q*.47+11.3)*.38;
  vec3 c=vec3(.016,.026,.012);
  c=mix(c,vec3(.036,.080,.022),step(.36,n));
  c=mix(c,vec3(.098,.155,.036),step(.50,n));
  return mix(c,vec3(.215,.195,.088),step(.655,n));
 }
 if(livery==2){
  float n=blotch(q*vec2(.85,1.9)+blotch(q*1.7)*1.3+5.1);
  vec3 c=mix(vec3(.155,.082,.036),vec3(.36,.225,.105),smoothstep(.30,.34,n));
  return mix(c,vec3(.56,.405,.225),smoothstep(.52,.56,n));
 }
 if(livery==3){
  // Overlapping splinters with hard edges.
  float a=floor(dot(q,vec2(.95,.62))*1.9);
  float b=floor(dot(q,vec2(-.55,1.25))*1.5+speck(vec2(a,2.))*3.);
  float n=speck(vec2(a,b));
  vec3 c=mix(vec3(.034,.038,.046),vec3(.105,.116,.132),step(.34,n));
  return mix(c,vec3(.27,.29,.31),step(.72,n));
 }
 if(livery==5) return vec3(.026,.030,.035)*(.86+.28*blotch(q*.7));
 if(livery==6){
  // White nose and tail, an orange body and one slanted navy band.
  float s=q.x+q.y*.55;
  vec3 c=mix(vec3(.66,.66,.62),vec3(.74,.135,.012),step(-1.35,s)*step(s,1.55));
  return mix(c,vec3(.018,.040,.085),step(1.55,s)*step(s,1.80)+step(-1.55,s)*step(s,-1.35));
 }
 return mix(vec3(.38,.40,.40),vec3(.030,.052,.078),smoothstep(-.36,-.24,p.y+.05*sin(p.z*2.1)));
}
// Grin, teeth and eye on both cheeks.
vec3 shark_face(vec3 p,vec3 paint){
 float s=mouth.w;
 float t=(p.z-mouth.x)/mouth.z;
 if(t<0.||t>1.06) return paint;
 float y=(p.y-mouth.y)/s-.17*t*t;
 float gape=.19*pow(max(0.,sin(3.1416*pow(clamp(t*.97+.03,0.,1.),.62))),.7);
 float edge=abs(y)-gape;
 float tooth=abs(fract(t*9.)-.5)*2.;
 float bite=gape-abs(y);
 vec3 inside=mix(vec3(.30,.012,.010),vec3(.055,.004,.006),smoothstep(.02,.15,bite));
 inside=mix(inside,vec3(.80,.79,.72),step(bite,.105*(1.-tooth)*smoothstep(0.,.05,gape)+.012));
 paint=mix(paint,vec3(.006),1.-smoothstep(.018,.030,edge));
 paint=mix(paint,inside,1.-smoothstep(-.004,.004,edge));
 vec2 eye=vec2((p.z-mouth.x-mouth.z*.93)/s,(p.y-mouth.y)/s-.275)*1.12;
 eye=mat2(vec2(.95,-.30),vec2(.30,.95))*eye;
 float ring=length(eye*vec2(.62,1.25));
 paint=mix(paint,vec3(.006),1.-smoothstep(.085,.095,ring));
 paint=mix(paint,vec3(.82,.80,.72),1.-smoothstep(.060,.068,ring));
 return mix(paint,vec3(.50,.015,.010),1.-smoothstep(.030,.036,length(eye-vec2(-.02,0.))));
}
