shader_type spatial;
render_mode unshaded,blend_premul_alpha,depth_draw_never,cull_disabled,shadows_disabled,fog_disabled;
// A wall of flames, or the smoke above it: one card for each piece, all in one draw.
// Every card turns to the camera about the upright axis. INSTANCE_CUSTOM: seed, strength, whether it is smoke, lean.
#include "res://sky.gdshaderinc"
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
varying flat vec4 own;
void vertex(){
 own=INSTANCE_CUSTOM;
 vec3 base=MODEL_MATRIX[3].xyz;
 vec2 size=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
 vec3 look=CAMERA_POSITION_WORLD-base;
 look.y=0.;
 vec3 side=normalize(cross(vec3(0.,1.,0.),look));
 float up=VERTEX.y+.5;
 vec3 at=base+side*VERTEX.x*size.x+vec3(0.,up*size.y,0.);
 // Smoke leans with the wind, and more the higher it is.
 at.xz+=vec2(.82,-.46)*own.w*up*up*size.y;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(at,1.);
}
void fragment(){
 float seed=own.x*17.3;
 vec2 p=vec2(UV.x-.5,1.-UV.y);
 if(own.z<.5){
  // Tongues of flame: noise that runs upward, and three or four tips of different heights on a wide foot.
  float t=TIME*(.95+.35*fract(seed*3.1));
  float slow=smoothstep(.25,.75,texture(wear,vec2(p.x*.30+seed,p.y*.16-t*.20)).a);
  float fast=smoothstep(.22,.78,texture(wear,vec2(p.x*.95-seed+slow*.08,p.y*.42-t*.52)).a);
  float tips=.34+.30*slow+.20*sin(p.x*11.+seed*9.+t*1.7)*cos(p.x*5.-t*1.1+seed);
  float foot=1.-smoothstep(.20,.5,abs(p.x+(.5-slow)*.16*p.y));
  float rise=p.y/max(tips*foot+.04,.04);
  float heat=clamp(1.15-rise,0.,1.)*(.35+fast*.95);
  heat=smoothstep(.10,.80,heat)*smoothstep(0.,.10,foot);
  float a=heat*own.y;
  vec3 tone=mix(vec3(.62,.07,.008),vec3(1.05,.34,.035),smoothstep(.15,.55,heat));
  tone=mix(tone,vec3(1.30,.78,.20),smoothstep(.62,1.,heat));
  // Flames add light. Their thick parts also hide what is behind them.
  ALBEDO=tone*a;
  ALPHA=a*.72;
 }else{
  float t=TIME*.10;
  vec2 q=vec2(p.x*.55+seed,p.y*.42-t);
  float soft=texture(wear,q*.5).a*.6+texture(wear,q*1.3+.3).a*.4;
  float shape=(1.-smoothstep(.16,.5,abs(p.x)*(1.25-p.y*.35)))*smoothstep(0.,.20,p.y)*(1.-smoothstep(.45,1.,p.y));
  float a=clamp(shape*smoothstep(.26,.66,soft+.12)*own.y,0.,1.);
  vec3 tone=mix(vec3(.045,.038,.034),vec3(.17,.15,.14),soft)*max(sky_light.rgb,vec3(.06));
  tone+=vec3(.50,.13,.02)*(1.-smoothstep(0.,.30,p.y));  // Lit by the fire below.
  ALBEDO=tone*a;
  ALPHA=a;
 }
}
