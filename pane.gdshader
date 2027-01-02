shader_type spatial;
render_mode unshaded,blend_premul_alpha,depth_draw_never,cull_back;
// Windows of cars, trucks and boats: the second surface of a model from forge.gd. Straight on you
// see the cabin through a light tint; at a glancing angle the glass mirrors the sky.
#include "res://sky.gdshaderinc"
uniform sampler2D wear:repeat_enable,filter_linear_mipmap;
#include "res://coast.gdshaderinc"
uniform vec4 tint:source_color=vec4(.13,.17,.16,.22);
instance uniform vec4 history : instance_index(1)=vec4(.22,.1,.4,0.);
#include "res://dents.gdshaderinc"
varying vec3 world;
varying vec3 spot;
varying vec3 turned_to;

void vertex(){
 spot=VERTEX;
 turned_to=NORMAL;
 if(crush.x+crush.y>.001) VERTEX=folded(VERTEX).xyz;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
 vec3 n=normalize(NORMAL);
 float face=clamp(dot(n,VIEW),0.,1.);
 float mirror=.045+.955*pow(1.-face,4.2);
 vec3 off=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz);
 vec3 sky=mix(sky_low.rgb,sky_high.rgb,clamp(off.y*1.25,0.,1.));
 vec3 land=sky_low.rgb*vec3(.13,.16,.12);
 vec3 seen=mix(land,sky,smoothstep(-.10,.09,off.y));
 float open=clear_sky(world);
 float toward=max(0.,dot(off,sky_sun.xyz));
 vec3 sun=sky_glow.rgb*(5.*pow(toward,900.)+.55*pow(toward,60.))*open;
 vec3 day=sky_light.rgb*(.30+.70*open);
 // Dust gathers at the sill and on worn cars.
 bool side=abs(turned_to.x)>.62;
 vec2 flat_at=side ? spot.zy : spot.xy;
 vec4 marks_of=texture(wear,flat_at*.7+history.yz);
 float dust=(.03+.17*history.x)*smoothstep(.30,.85,marks_of.g)+.05*marks_of.b;
 float dark=mix(tint.a,1.,mirror*.62);
 vec3 look=seen*mirror+sun+tint.rgb*tint.a*day*.55+vec3(.62,.56,.46)*dust*day*.30;
 float cover=clamp(dark+dust*.5,0.,1.);
 int broken=int(harm.x+.5);
 if(broken!=0){
  int pane=side ? (turned_to.x<0. ? 64 : 128) : (turned_to.z<0. ? 16 : 32);
  if((broken&(pane<<8))!=0){
   // Knocked out. Splinters stay in the frame here and there.
   vec3 bit_of=splinter(flat_at*vec2(6.5,7.5)+vec2(0.,flat_at.x*1.7));
   float stays=step(.80,bit_of.y+.10*marks_of.r);
   float rim=smoothstep(.09,.02,bit_of.x);
   look=mix(look,vec3(.20,.25,.27)*day,rim*.7)*stays;
   cover=max(cover,rim*.7)*stays;
  }
  else if((broken&pane)!=0){
   // A star of cracks round where it was struck, finer toward the middle.
   vec2 from=flat_at-vec2(side ? -.1 : .22,1.22);
   float r=max(length(from),.02);
   vec3 web=splinter(vec2(atan(from.y,from.x)*2.9+40.,log(r)*2.6));
   float star=clamp(smoothstep(.085,.015,web.x)*smoothstep(1.1,.12,r)+smoothstep(.075,.03,r)*.9,0.,1.);
   float milky=web.y*smoothstep(.55,.1,r)*.35;
   look=mix(look,vec3(.32,.37,.39)*day,max(star*.85,milky));
   cover=max(cover,max(star*.85,milky));
  }
 }
 float soot=harm.y*smoothstep(.55,1.,marks_of.r+harm.y*.5);
 look=mix(look,vec3(.010),soot*.75*step(.01,cover));
 cover=mix(cover,1.,soot*.75*step(.01,cover));
 ALBEDO=look;
 ALPHA=cover;
 PREMUL_ALPHA_FACTOR=1.;
}
