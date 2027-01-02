shader_type canvas_item;
render_mode unshaded;
// Water in the pilot's eyes: drops that bend the picture, run down and dry, and a film just after a splash.
uniform sampler2D scene : hint_screen_texture,filter_linear,repeat_disable;
uniform float amount=0.;       // How many drops are left, 0 to 1.
uniform float film=0.;         // A sheet of water running off.
uniform float clock=0.;

vec2 hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.xx+q.yz)*q.zy);
}

// Bend of the view, and light on the rim of the drop.
vec3 drops(vec2 q,float size,float share,float slide){
 vec2 cell=q/vec2(size,size*1.35);
 float column=hash(vec2(floor(cell.x),size*37.)).x;
 // They hang still, then slip down a little at a time.
 float t=clock*slide*(.5+column)+column*7.;
 cell.y-=floor(t)+smoothstep(.72,1.,fract(t));
 vec2 id=floor(cell);
 vec2 h=hash(id+size*91.);
 if(h.x>share) return vec3(0.);
 float r=mix(.13,.33,fract(h.y*7.3))*min(1.,(share-h.x)*6.+.35);
 vec2 d=fract(cell)-.5-(h-.5)*.35;
 d.x*=1.+.35*smoothstep(0.,r,-d.y);             // Drawn out at the top.
 float l=length(d)/r;
 if(l>1.) return vec3(0.);
 float edge=1.-smoothstep(.86,1.,l);
 // The sky is upside down in a drop: bright below, dark at the top.
 return vec3(-d/r*pow(l,1.5)*size*1.7*edge,edge*smoothstep(.1,.95,l)*clamp(d.y/r*1.3,-1.,1.));
}

void fragment(){
 float aspect=SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
 vec2 q=(SCREEN_UV*2.-1.)*vec2(aspect,1.);
 // Fewer in the middle, where the eyelids wipe.
 float rim=mix(.45,1.,smoothstep(.15,1.05,length(q*vec2(.62,.9))));
 vec3 d=drops(q,.23,amount*.30*rim,.20)+drops(q*mat2(vec2(.94,.34),vec2(-.34,.94))+7.3,.12,amount*.22*rim,.07)+drops(q*mat2(vec2(.97,-.24),vec2(.24,.97))+3.1,.05,amount*.10*rim,.02);
 vec2 wave=vec2(0.);
 if(film>.01){
  float a=q.x*9.+sin(q.y*3.1+clock*2.3)*1.2;
  wave=vec2(sin(a+sin(q.y*6.-clock*7.)),cos(q.y*7.+a*.6-clock*9.))*.016*film*smoothstep(-.2,.7,sin(a*.5+clock*1.3)+film);
 }
 vec2 bend=(d.xy+wave)/vec2(aspect,1.)*.5;
 if(dot(bend,bend)<1e-10 && abs(d.z)<.004) discard;
 vec3 seen=textureLod(scene,clamp(SCREEN_UV+bend,vec2(.002),vec2(.998)),0.).rgb;
 seen*=1.+d.z*.24;
 COLOR=vec4(seen,1.);
}
