shader_type spatial;
render_mode cull_disabled,depth_draw_never;
// One piece of a wheel track. It lies flat; the light makes it look pressed in.
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform float now;            // Seconds, on the same clock as the birth of each piece.
uniform float flood=0.;       // How far rain has filled the ground, from 0 to 1.
varying flat vec4 mark;       // Softness of the ground, sand, birth, distance travelled.
varying flat vec3 earth;      // Color of the soil here.
varying flat vec2 size;       // Width and length in meters.
varying vec3 world;

// Height across the track, -1 to 1: a groove between two crumbled lips.
float shape(float x,float along,float crumb){
 float a=abs(x);
 float groove=1.-smoothstep(.36,.60,a);
 bool belt=size.x>1.;
 float lugs=belt?smoothstep(-.3,.3,sin(along*26.))-.5:.6*sin(along*52.+a*9.);
 return (.20+.75*crumb)*exp(-pow((a-.72)/.13,2.))-groove+lugs*.24*(1.-smoothstep(.30,.44,a));
}
void vertex(){
 mark=INSTANCE_CUSTOM;
 earth=COLOR.rgb;
 size=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 // Pull it toward the eye, so that uneven ground never hides it.
 vec3 eye=CAMERA_POSITION_WORLD-world;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world+eye*min(.05,.16/max(length(eye),.1)),1.);
}
void fragment(){
 float soft=mark.x;
 float sand=mark.y;
 float along=mark.w-UV.y*size.y;
 vec4 fine=texture(wear,world.xz*.47);
 vec4 broad=texture(wear,world.xz*.083);
 // The edges wander and crumble.
 float x=(UV.x*2.-1.)*(1.06+.30*(broad.g-.5))+(fine.r-.5)*.34+(broad.r-.5)*.30;
 float crumb=smoothstep(.30,.72,fine.a*.7+broad.b*.4);
 float h=shape(x,along,crumb);
 float e=.03;
 vec2 rise=vec2(shape(x+e,along,crumb)-h,shape(x,along+.01,crumb)-h)/vec2(e,.01);
 // Deep in mud, hardly more than a stain on hard ground.
 float deep=mix(.30,1.,soft);
 vec3 bump=vec3(-rise.x*deep*.34+(fine.g-.5)*.5,1.,rise.y*deep*.03+(fine.b-.5)*.5);
 NORMAL=normalize(normalize(TANGENT)*bump.x+normalize(NORMAL)*bump.y+normalize(BINORMAL)*bump.z);

 float age=max(now-mark.z,0.);
 float life=mix(mix(70.,260.,smoothstep(.3,.9,soft)),150.,sand);
 float fade=1.-smoothstep(life*.55,life,age);
 float groove=smoothstep(.1,-.55,h);
 float lip=smoothstep(.10,.55,h);
 float edge=1.-smoothstep(.74,1.,abs(x));

 // Turned earth is darker than the top, and darker still when wet.
 vec3 turned=earth*mix(1.,.30,clamp(groove*.72+flood*.5*(1.-sand*.4),0.,1.))*mix(1.,.62,groove*soft);
 ALBEDO=turned*(.66+.68*fine.g);
 ROUGHNESS=mix(.94,.62,soft*(1.-sand)*groove);
 SPECULAR=.3;
 float worn=mix(.55+.45*smoothstep(.30,.62,fine.b*.6+broad.g*.5),1.,smoothstep(.2,.5,soft));
 ALPHA=edge*fade*mix(groove*.74,max(groove*.92,lip*.80),smoothstep(.2,.55,soft))*worn;

 // Water stands in the low parts of the groove once the ground is full.
 float pool=smoothstep(.50,.62,broad.a*.55+fine.a*.25+flood*soft*.34-.06);
 float water=smoothstep(.45,.9,groove)*pool*smoothstep(.2,.6,flood)*smoothstep(.35,.6,soft)*(1.-sand*.75);
 if(water>.01){
  vec3 top=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
  NORMAL=normalize(mix(NORMAL,top,water));
  ALBEDO=mix(ALBEDO,earth*.10,water);
  ROUGHNESS=mix(ROUGHNESS,.06,water);
  SPECULAR=mix(SPECULAR,.8,water);
  ALPHA=max(ALPHA,water*fade*.96);
 }
 ALPHA=clamp(ALPHA,0.,1.);
}
