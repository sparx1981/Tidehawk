// How things grow old. tools/walls/age.py makes the sheet, six metres across: red is where paint
// comes off first, green is rust and damp that run down, blue is cracks and alpha is grime.
uniform sampler2D age : repeat_enable, filter_linear_mipmap;

// From nearly new, 0, to sorely neglected, 1. Most things lie in between.
float years(vec2 place){
 float a=fract(sin(dot(floor(place*2.7),vec2(12.9898,78.233)))*43758.5453);
 return .12+.88*a*mix(a,1.,.35);
}
vec2 another(vec2 place){ return fract(floor(place*2.7)*vec2(.3719,.6173)); }

// How far the coat has come off where this much of it is gone.
float lost(float first,float amount){ return smoothstep(1.-amount,1.03-amount,first); }
// The dark line under the lip of what still holds.
float lip(float first,float amount){ return smoothstep(.90-amount,1.-amount,first)*(1.-smoothstep(1.-amount,1.06-amount,first))*step(.005,amount); }

const vec3 RUSTY=vec3(.235,.088,.032);
const vec3 RUSTED=vec3(.115,.045,.021);

// Painted steel: it chips, rusts, and the rust bleeds down the sides.
void corrode(vec4 old,float worn,float edge,float upright,inout vec3 tint,inout float rough,inout float metal){
 float amount=worn*.34;
 float first=clamp(old.r+edge*.34,0.,1.);
 float bare=lost(first,amount);
 tint*=mix(1.,mix(.60,1.12,old.a),.35+.5*worn);
 tint=mix(tint,tint*vec3(.72,.44,.28)+RUSTY*.25,old.g*worn*.85*upright);
 tint*=1.-.45*lip(first,amount);
 tint=mix(tint,mix(RUSTED,RUSTY,old.a),bare);
 rough=mix(rough,.93,max(bare,old.g*worn*.5*upright));
 metal*=1.-bare;
}
