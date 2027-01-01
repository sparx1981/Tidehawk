shader_type spatial;
// Animals from creatures.gd. UV2.x: 1 to 4 the legs, 5 the neck and head, 6 the tail.
uniform int kind=0;             // 0 on four legs, 1 dolphin, 2 turtle
uniform vec4 joints=vec4(0.);   // Front legs, hind legs, hip height and knee height.
uniform vec2 nape=vec2(0.);     // Height and place where the neck turns.
uniform vec4 patches : source_color=vec4(.4,.3,.2,1.);
uniform float spread=.5;        // Share of the coat without patches.
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
// Step phase, stride 0-1, head down 0-1 (below 0 looks up) and gallop 0-1.
instance uniform vec4 gait=vec4(0.);
// Tint, and where in the pattern this animal's patches come from.
instance uniform vec4 coat=vec4(1.,1.,1.,0.);
varying vec3 skin;
varying float depth;

// Smooth blotches for a coat.
float blotch(vec3 q){
 vec3 a=q+1.7*sin(q.yzx*1.3+.6);
 return .5+.25*(sin(a.x*2.1+a.z)*cos(a.y*1.7)+sin(a.z*2.3-a.y*.8));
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
  tone*=coat.rgb;
 }
 // The sea brightens whatever is just below it, so swimmers are darker down there.
 if(kind!=0) tone*=mix(.30,1.,smoothstep(-.45,.02,depth));
 ALBEDO=tone;
 ROUGHNESS=kind==0?.92:.30;
 SPECULAR=kind==0?.25:.5;
}
