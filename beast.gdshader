shader_type spatial;
// Animals from creatures.gd. UV2.x: 1 to 4 the legs, 5 the neck and head, 6 the tail.
uniform int kind=0;             // 0 on four legs, 1 dolphin, 2 turtle, 3 crocodile
uniform vec4 joints=vec4(0.);   // Front legs, hind legs, hip height and knee height.
uniform vec2 nape=vec2(0.);     // Height and place where the neck turns.
uniform vec4 patches : source_color=vec4(.4,.3,.2,1.);
uniform float spread=.5;        // Share of the coat without patches.
uniform vec2 rosettes=vec2(0.); // Height of the spine, and 1 for the spots of a big cat.
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
// Step phase, stride 0-1, head down 0-1 (below 0 looks up) and gallop 0-1.
instance uniform vec4 gait=vec4(0.);
// Tint, and where in the pattern this animal's patches come from.
instance uniform vec4 coat=vec4(1.,1.,1.,0.);
// A crocodile reads its gait as: stroke, how hard it moves, jaws open 0-1, and afloat 0-1.
varying vec3 skin;
varying flat float limb;
varying float depth;

// Smooth blotches for a coat.
float blotch(vec3 q){
 vec3 a=q+1.7*sin(q.yzx*1.3+.6);
 return .5+.25*(sin(a.x*2.1+a.z)*cos(a.y*1.7)+sin(a.z*2.3-a.y*.8));
}

// Dark rings round a tan middle, broken up, and plain spots on the legs and the head.
vec2 spots(vec2 q,float solid){
 vec2 id=floor(q);
 float best=9.;
 vec2 to=vec2(0.);
 float luck=0.;
 for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){
  vec2 c=id+vec2(float(x),float(y));
  vec2 h=fract(sin(vec2(dot(c,vec2(127.1,311.7)),dot(c,vec2(269.5,183.3))))*43758.5453);
  vec2 d=q-c-vec2(.5)-(h-.5)*.46;
  float l=dot(d,d);
  if(l<best){ best=l; to=d; luck=h.x; }
 }
 float d=sqrt(best);
 float a=atan(to.y,to.x);
 float ragged=.05*sin(a*3.+luck*40.)+.03*sin(a*7.+luck*90.);
 float ring=smoothstep(.20,.25,d+ragged)*smoothstep(.43,.37,d+ragged)*step(-.55,sin(a*4.+luck*50.));
 float dot_=smoothstep(.30,.24,d+ragged);
 return vec2(mix(ring,dot_,solid),smoothstep(.36,.26,d)*(1.-solid));
}

void turn(inout vec3 p,inout vec3 n,vec2 pivot,float a){
 float c=cos(a);
 float s=sin(a);
 p.yz-=pivot;
 p.yz=vec2(p.y*c-p.z*s,p.y*s+p.z*c)+pivot;
 n.yz=vec2(n.y*c-n.z*s,n.y*s+n.z*c);
}

void vertex(){
 float part=floor(UV2.x+.5);
 vec3 p=VERTEX;
 vec3 n=NORMAL;
 skin=p;
 limb=part;
 if(kind==0){
  if(part>.5 && part<4.5){
   bool front=part<2.5;
   bool left=mod(part,2.)>.5;
   // Opposite legs step together at a walk. At a gallop the front and hind pairs take turns.
   float walk=(front==left)?0.:3.1416;
   float run=(front?0.:2.5)+(left?0.:.55);
   float a=gait.x+mix(walk,run,gait.w);
   float lift=max(0.,cos(a))*gait.y;
   float knee=smoothstep(joints.w+.04,joints.w-.04,p.y);
   turn(p,n,vec2(joints.w,front?joints.x:joints.y),(front?1.:-.75)*lift*1.05*knee);
   turn(p,n,vec2(joints.z,front?joints.x:joints.y),sin(a)*gait.y*mix(.42,.70,gait.w)*UV2.y);
  } else if(part>4.5 && part<5.5){
   float nod=gait.z*(.90+.13*sin(TIME*1.3+coat.w*60.))-gait.y*(.05+.10*gait.w)*sin(gait.x*2.);
   turn(p,n,nape,-nod*UV2.y);
  } else if(part>5.5){
   p.x+=sin(TIME*2.1+coat.w*40.)*.18*max(0.,skin.y-p.y+abs(p.z-joints.y)*.5);
  }
  float rock=gait.w*gait.y*.13*sin(gait.x+.6);
  turn(p,n,vec2(joints.z,0.),rock);
  p.y+=gait.y*mix(.012,.07,gait.w)*(1.+sin(gait.x*mix(2.,1.,gait.w)))*joints.z;
 } else if(kind==1){
  // The body bends up and down, most at the tail.
  float bend=smoothstep(-.5,1.2,p.z);
  p.y+=sin(gait.x-p.z*1.7)*.20*bend*gait.y-gait.z*p.z*p.z*.16;
 } else if(kind==3){
  float s=gait.y;
  if(part>.5 && part<4.5){
   bool front=part<2.5;
   bool left=mod(part,2.)>.5;
   float a=gait.x+((front==left)?0.:3.1416);
   // On land the feet step. Afloat they lie back along the body.
   vec3 tucked=vec3(sign(p.x)*mix(abs(p.x),.20+(abs(p.x)-.15)*.35,UV2.y),mix(p.y,.16,UV2.y*.8),p.z+UV2.y*.26);
   p.z+=sin(a)*.17*s*UV2.y*(1.-gait.w);
   p.y+=max(0.,cos(a))*.10*s*UV2.y*(1.-gait.w);
   p=mix(p,tucked,gait.w);
  }
  if(part>4.5) turn(p,n,nape,gait.z*.55);
  // The whole body winds from side to side, most at the tail.
  float tail=smoothstep(-.2,2.,p.z);
  float calm=.05*tail*sin(TIME*.5+coat.w*40.);
  p.x+=(sin(gait.x-p.z*1.55)*mix(.05,.30,tail)-sin(gait.x)*.05)*s*mix(.6,1.,gait.w)+calm;
  // On land it lifts its belly to walk.
  p.y+=.07*s*(1.-gait.w)*(1.-tail);
 } else {
  bool fore=part>.5 && part<2.5;
  if(fore) p.y+=sin(gait.x)*(abs(p.x)-.18)*.62*gait.y;
  if(fore) p.z+=cos(gait.x)*(abs(p.x)-.18)*.30*gait.y;
  if(part>2.5) p.z+=sin(gait.x+1.)*.03*gait.y*(part<3.5?1.:-1.);
 }
 VERTEX=p;
 NORMAL=n;
 depth=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
}

void fragment(){
 float fur=texture(wear,skin.zy*2.6+skin.x).g;
 vec3 tone=COLOR.rgb*mix(.80,1.14,fur);
 if(kind==0){
  float on=smoothstep(spread,spread+.03,blotch(skin*4.2+coat.w*31.))*step(.16,COLOR.r);
  tone=mix(tone,patches.rgb*mix(.80,1.14,fur),on);
  if(rosettes.y>.5){
   bool stem=limb>.5;
   float round_=atan(skin.x,skin.y-rosettes.x);
   vec2 q=stem?vec2(skin.z+skin.x*.6,skin.y)*(limb>4.5 && limb<5.5?25.:15.):vec2(skin.z*7.6,round_*1.45);
   float soft=max(fwidth(q.x),fwidth(q.y));
   vec2 s=spots(q,stem?1.:0.);
   float far=smoothstep(.35,.9,soft);
   // Where the chest closes the rings would run together.
   if(!stem) s*=smoothstep(.05,.11,length(vec2(skin.x,skin.y-rosettes.x)));
   float pale=smoothstep(.55,.72,COLOR.g);
   tone*=mix(1.-.16*s.y,.95,far);
   tone=mix(tone,patches.rgb*mix(.9,1.2,fur),mix(s.x,stem?.20:.27,far)*step(.16,COLOR.r)*mix(1.,.55,pale));
  }
  tone*=coat.rgb;
 }
 if(kind==3){
  // Rows of scales, darker bands over the tail, and dried mud.
  vec2 cell=vec2(skin.z*23.,atan(skin.x,skin.y-.17)*5.7);
  cell.x+=.5*mod(floor(cell.y),2.);
  float seam=smoothstep(.34,.60,length(fract(cell)-.5))*(1.-smoothstep(.4,1.1,max(fwidth(cell.x),fwidth(cell.y))));
  tone*=1.-.50*seam;
  float band=smoothstep(.1,.7,sin(skin.z*10.5+.6*sin(skin.z*3.1)))*smoothstep(.10,.24,skin.y);
  tone*=1.-.38*band;
  tone=mix(tone,vec3(.20,.155,.10),.35*smoothstep(.55,.8,texture(wear,skin.zx*.8+coat.w).r)*(1.-gait.w));
  tone*=coat.rgb;
 }
 // The sea brightens whatever is just below it, so swimmers are darker down there.
 if(kind!=0) tone*=mix(.30,1.,smoothstep(-.45,.02,depth));
 ALBEDO=tone;
 ROUGHNESS=kind==0?.92:kind==3?mix(.62,.24,gait.w):.30;
 SPECULAR=kind==0?.25:.5;
}
