shader_type canvas_item;
render_mode unshaded;
// What the pilot sees through the telescope, and how the eye focuses over plain sights.
// Lengths are in half screen heights from the middle, x to the right and y down.
uniform sampler2D scene:hint_screen_texture,filter_linear,repeat_disable;
uniform float scope=0.;       // 1 through the telescope.
uniform float focus=0.;       // 1 when aiming over plain sights.
uniform float glass=0.;       // Radius of a round sight that the eye looks through.
uniform vec2 eye=vec2(0.);    // How far the eye has slipped off the middle of the telescope.
uniform vec3 sun=vec3(0.);    // Where the sun stands, and how much of it reaches the glass.
uniform vec3 sun_tint=vec3(1.);
uniform float wet=0.;
uniform float clock=0.;
uniform float marked=0.;      // A foe is under the cross.
uniform float night=0.;
uniform int taps=14;
const float RIM=.91;

vec2 hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.xx+q.yz)*q.zy);
}

// Drops on the front glass: each bends the view like a small lens of its own.
vec3 drops(vec2 q,float size,float share){
 vec2 cell=q/size;
 cell.y-=clock*.02;
 vec2 id=floor(cell);
 vec2 h=hash(id+size*91.);
 if(h.x>share) return vec3(0.);
 vec2 mid=(h-.5)*.45;
 float r=mix(.16,.34,fract(h.y*7.3));
 vec2 d=fract(cell)-.5-mid;
 d.y*=.86;
 float l=length(d)/r;
 if(l>1.) return vec3(0.);
 return vec3(-d/r*pow(l,1.5)*size*1.3,1.-smoothstep(.72,1.,l));
}

// Each sample stands for one colour of light, from red to blue, so a fringe costs no extra reads.
vec3 hue(float t){ return vec3(max(0.,1.-abs(t+.75)*1.1),max(0.,1.-abs(t)*1.1),max(0.,1.-abs(t-.75)*1.1))+.04; }

float line(float d,float half_wide,float px){ return 1.-smoothstep(half_wide-px*.5,half_wide+px*.5,abs(d)); }

void fragment(){
 float aspect=SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
 vec2 wide=vec2(aspect,1.);
 float px=2.*SCREEN_PIXEL_SIZE.y;
 vec2 q=(SCREEN_UV*2.-1.)*wide;
 float shift=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
 vec3 tone=vec3(0.);
 if(scope>.5){
  float r=length(q)/RIM;
  if(r<1.02){
   // The glass bends the view more and more towards its rim, and blue more than red.
   float bend=1.-.030*r*r-.17*pow(r,7.);
   float fringe=.0035*r*r+.015*pow(r,6.);
   vec2 at=q*bend;
   if(wet>.05){
    vec3 d=drops(q,.17,.34*wet)+drops(q+3.7,.075,.22*wet);
    at+=d.xy*min(1.,d.z*2.);
   }
   float soft=.0016+.020*smoothstep(.58,1.,r);
   vec3 sum=vec3(0.);
   int n=r<.58?6:taps;
   for(int i=0;i<n;i++){
    float a=(float(i)+shift)*2.39996;
    float t=fract(float(i)*.61803+.5*shift)*2.-1.;
    vec2 p=(at+vec2(cos(a),sin(a))*sqrt((float(i)+.5)/float(n))*soft)*(1.-fringe*t);
    vec3 h=hue(t);
    tone+=textureLod(scene,(p/wide+1.)*.5,0.).rgb*h;
    sum+=h;
   }
   tone/=sum;
   // Coated glass: a little warm green goes through, magenta and blue come back off its edge.
   tone*=vec3(.975,1.,.955)*(1.-.34*smoothstep(.62,1.,r));
   float back=pow(max(0.,dot(normalize(q+.0001),normalize(vec2(.55,.83)))),6.)*smoothstep(.80,.93,r)*(1.-smoothstep(.95,1.,r));
   tone+=vec3(.16,.10,.28)*back*(.20+.5*sun.z)*(1.-.8*night);
   // The sun on the glass: a veil from its side, ghosts of the lenses across the middle, and a bright rim.
   if(sun.z>.003){
    vec2 s=sun.xy;
    // A dark coating and a narrow pupil keep the picture readable.
    tone*=mix(vec3(1.),vec3(.90,.80,.64)*mix(1.,.86,smoothstep(.1,1.5,length(q-s))),sun.z);
    float veil=exp(-dot(q-s,q-s)*.9)*.20;
    vec2 toward=normalize(s+.0001);
    float edge=pow(max(0.,dot(normalize(q+.0001),toward)),10.)*smoothstep(.84,.97,r);
    vec3 ghosts=vec3(0.);
    ghosts+=vec3(.30,.62,.38)*(1.-smoothstep(.100,.108,length(q+s*.30)))*(.35+.65*smoothstep(.03,.10,length(q+s*.30)));
    ghosts+=vec3(.50,.34,.70)*(1.-smoothstep(.185,.20,length(q+s*.62)))*(.2+.8*smoothstep(.10,.19,length(q+s*.62)));
    ghosts+=vec3(.70,.50,.26)*(1.-smoothstep(.045,.050,length(q-s*.34)));
    tone=mix(tone,tone*.62+ghosts*.42,clamp(max(ghosts.r,max(ghosts.g,ghosts.b))*.55*sun.z,0.,1.));
    tone+=sun_tint*sun.z*(vec3(1.)*veil+vec3(1.,.9,.7)*edge*.55);
   }
   // Black closes in from one side when the eye is not behind the middle.
   tone*=smoothstep(1.005,.905,length(q-eye)/RIM);
   // Fine hairs, heavier posts, and marks for the drop of a shot.
   vec2 m=abs(q);
   float ink=max(line(q.y,.0017,px)*step(.016,m.x),line(q.x,.0017,px)*step(.016,m.y));
   ink=max(ink,max(line(q.y,.0070,px)*step(.47,m.x),line(q.x,.0070,px)*step(.47,m.y)));
   float along=mod(m.x+.045,.09)-.045;
   if(m.x>.05&&m.x<.41) ink=max(ink,1.-smoothstep(.0060-px*.5,.0060+px*.5,length(vec2(along,q.y))));
   along=mod(q.y+.045,.09)-.045;
   if(q.y>.05&&q.y<.41) ink=max(ink,1.-smoothstep(.0060-px*.5,.0060+px*.5,length(vec2(along,q.x))));
   tone*=1.-.94*ink;
   float dot_=1.-smoothstep(.0052-px*.5,.0052+px*.7,length(q));
   tone=mix(tone,mix(vec3(.70,.05,.03),vec3(1.,.16,.10),marked),dot_);
   tone*=1.-smoothstep(1.-px,1.+px,r);
  }
  COLOR=vec4(tone,1.);
 } else {
  // Sharp at the sights and the target. Soft where the gun is close to the eye, and a little around the edges.
  float r=length(q*vec2(.74,1.));
  float near=smoothstep(.14,.80,q.y)*(1.-smoothstep(.34,.86,abs(q.x)));
  float far=.42*smoothstep(.42,1.35,r);
  float l=length(q);
  float ring=glass>0.?.34*smoothstep(glass*1.02,glass*1.22,l)*(1.-smoothstep(glass*1.75,glass*2.3,l)):0.;
  float much=max(max(near,far),ring)*focus;
  bool inside=glass>0.&&l<glass;
  if(much<.035&&!inside) discard;
  vec2 at=q;
  float fringe=0.;
  if(inside){
   // A flat window, but its edge still bends the view a little.
   float e=pow(l/glass,7.);
   at*=1.-.055*e*focus;
   fringe=.006*e*focus;
   much=.10*smoothstep(.72,1.,l/glass)*focus;
  }
  float size=much*.021;
  vec3 sum=vec3(0.);
  for(int i=0;i<taps;i++){
   float a=(float(i)+shift)*2.39996;
   float t=fract(float(i)*.61803+.5*shift)*2.-1.;
   vec2 p=(at+vec2(cos(a),sin(a))*sqrt((float(i)+.5)/float(taps))*size)*(1.-fringe*t);
   vec3 c=textureLod(scene,(p/wide+1.)*.5,0.).rgb;
   // Bright points open into discs.
   vec3 w=(inside?hue(t):vec3(1.))*(1.+2.5*smoothstep(.80,1.,dot(c,vec3(.3,.59,.11))));
   tone+=c*w;
   sum+=w;
  }
  COLOR=vec4(tone/sum,1.);
 }
}
