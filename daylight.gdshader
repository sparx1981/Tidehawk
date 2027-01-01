shader_type sky;
#include "res://sky.gdshaderinc"
uniform sampler2D panorama : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D weather_map : repeat_enable,filter_linear_mipmap;
uniform vec3 tone=vec3(1.);

float vapor(vec2 uv){
 return textureLod(weather_map,uv,2.).a*.60+textureLod(weather_map,uv*2.7+vec2(.31,.17),1.5).a*.27+textureLod(weather_map,uv*7.3,1.).a*.13;
}
float speck(vec3 cell){return fract(sin(dot(cell,vec3(12.9898,78.233,37.719)))*43758.5453);}

void sky(){
 if(AT_CUBEMAP_PASS){
  // Keep the original environmental lighting, tinted for the hour, without its beach.
  COLOR=texture(panorama,SKY_COORDS).rgb*.53*tone;
 } else {
  // The sky is turned so the panorama's highlight follows the sun. Undo that here.
  float s=sin(sky_mood.z);
  float c=cos(sky_mood.z);
  vec3 dir=vec3(c*EYEDIR.x+s*EYEDIR.z,EYEDIR.y,c*EYEDIR.z-s*EYEDIR.x);
  float h=dir.y;
  float flash=1.+sky_mood.y;
  float toward=max(0.,dot(dir,sky_sun.xyz));
  float moon=1.-smoothstep(.02,.25,sky_sun.w);
  vec3 color=mix(marine_air(dir),sky_high.rgb*flash+sky_glow.rgb*.20*pow(toward,7.),smoothstep(.01,.42,h));
  float clear=1.-smoothstep(.1,.8,sky_high.w);
  if(h>-.02 && clear>0.){
   if(sky_glow.w>.01){
    vec3 grid=dir*74.;
    vec3 cell=floor(grid);
    float chance=speck(cell);
    vec3 at=fract(grid)-.5-.5*(vec3(speck(cell+1.7),speck(cell+5.3),speck(cell+9.1))-.5);
    float size=mix(.08,.21,pow(speck(cell+3.1),5.));
    float twinkle=.72+.28*sin(sky_mood.w*2.6+chance*900.);
    color+=vec3(.78,.88,1.15)*step(.87,chance)*(1.-smoothstep(size*.3,size,length(at)))*twinkle*sky_glow.w*clear*smoothstep(.0,.25,h)*1.7;
   }
   // The sun is a small hot disk. The moon is wider, cool and marked.
   vec3 side=normalize(cross(vec3(0.,1.,0.),sky_sun.xyz)+vec3(.00001,0.,0.));
   vec2 face=vec2(dot(dir,side),dot(dir,cross(sky_sun.xyz,side)))/mix(.021,.036,moon);
   float disk=(1.-smoothstep(.90,1.,length(face)))*step(0.,dot(dir,sky_sun.xyz));
   float seas=textureLod(weather_map,face*.16+.37,3.).a;
   color=mix(color,mix(sky_glow.rgb*9.+vec3(1.4,1.2,1.),vec3(.80,.85,.96)*(.30+.75*seas),moon),disk*clear*smoothstep(-.02,.03,h)*(1.-smoothstep(.70,.94,sky_low.w)));
  }
  if(h>.012){
   vec2 uv=dir.xz*.19/(h+.055)+sky_mood.w*vec2(.0021,-.0012);
   float cover=sky_low.w;
   float n=vapor(uv);
   float low=mix(.72,.18,cover);
   float mass=smoothstep(low,low+mix(.20,.34,cover),n);
   if(mass>.003){
    // Compare with the cloud toward the sun. Thinner vapor there means a lit edge.
    vec2 step_to_sun=sky_sun.xz*.045/max(.35,sky_sun.y+.25);
    float lit=clamp(.55+(n-vapor(uv+step_to_sun))*3.4-.45*mass*cover,0.,1.);
    vec3 shade=mix(sky_low.rgb,sky_high.rgb,.42)*mix(.92,.55,cover)+sky_light.rgb*.06;
    vec3 bright=sky_light.rgb*vec3(1.16,1.19,1.22)+sky_glow.rgb*.34;
    vec3 cloud=mix(shade,bright,lit*mix(1.,.45,smoothstep(.6,1.,cover)))*flash;
    cloud+=sky_glow.rgb*pow(toward,9.)*mass*(1.-mass)*3.2;
    color=mix(color,cloud,mass*smoothstep(.012,.17,h)*mix(.80,.97,cover));
   }
  }
  // Distant cloud towers stand on the horizon, where the chase camera looks.
  float high=clamp(h/.20,0.,1.);
  if(h>.004 && high<1.){
   vec2 wall=vec2(atan(dir.x,dir.z)*.9549+sky_mood.w*.00035,h*3.1);
   float n=textureLod(weather_map,wall,1.5).a*.62+textureLod(weather_map,wall*vec2(3.,2.6)+.43,1.).a*.38;
   float top=mix(.62,.28,sky_low.w)+high*mix(.34,.24,sky_low.w);
   float mass=smoothstep(top,top+.11,n);
   float crown=smoothstep(top,top+.30,n);
   vec3 shade=mix(sky_low.rgb,sky_high.rgb,.30)*mix(.95,.62,sky_low.w);
   vec3 bright=sky_light.rgb*vec3(1.10,1.13,1.16)+sky_glow.rgb*(.25+.9*pow(toward,3.));
   vec3 cloud=mix(bright,shade,clamp(crown*.75+.35*(1.-high)*sky_low.w,0.,1.))*flash;
   color=mix(color,cloud,mass*smoothstep(.004,.030,h)*(1.-smoothstep(.75,1.,high))*.82*(1.-.9*sky_high.w));
  }
  COLOR=color;
 }
}
