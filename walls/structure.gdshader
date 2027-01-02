shader_type spatial;
// Everything that is built: bases, landmarks, and the trim, roofs and balconies of houses.
// Vertex colours carry linear paint. See paintwork.gdshaderinc for their alpha.
// UV2.x names a layer of cladding.gdshaderinc, or 0 for plain paint. UV2.y adds 1 where the scan
// lies on its side, and 2 where the building's own paint and wall go.
#include "res://sky.gdshaderinc"
#include "res://paintwork.gdshaderinc"
#include "res://walls/cladding.gdshaderinc"
#include "res://walls/wounds.gdshaderinc"
// Paint of a building, and the layer of its walls in sixteenths.
instance uniform vec4 cladding : source_color, instance_index(0)=vec4(.58,.57,.54,.0625);
// How worn it is, from 0 to 1, and where on the sheet it starts. Below zero its place decides.
instance uniform vec4 history : instance_index(1)=vec4(-1.,0.,0.,0.);
varying flat vec3 past;
varying vec3 stand;          // Metres across and up, and how upright it is.
varying flat float layer;
varying flat vec3 own;
varying float rise;
varying vec3 spot;          // In the building's own metres.

void vertex(){
 layer=UV2.x;
 own=vec3(1.);
 if(UV2.y>1.5){ own=cladding.rgb; layer=floor(cladding.a*16.+.5); }
 past=history.x<0. ? vec3(years(MODEL_MATRIX[3].xz),another(MODEL_MATRIX[3].xz)) : history.xyz;
 stand=vec3(UV,1.-abs(NORMAL.y));
 if(mod(UV2.y,2.)>.5) UV=UV.yx;
 rise=VERTEX.y;
 spot=VERTEX;
 if(crumple>0.) VERTEX=toppled(VERTEX);
 // Sills, frames and gutters across a hole are gone with the wall behind them.
 for(int i=0;i<wound_count;i++){
  vec4 w=wounds[i];
  if(w.w>0. && distance(spot,w.xyz)<.36*w.w) VERTEX=w.xyz-normalize(vec3(w.x,.001,w.z))*.9;
 }
}

void fragment(){
 vec3 glow;
 paintwork(UV,COLOR,NORMAL,VERTEX,ALBEDO,ROUGHNESS,METALLIC,glow);
 if(layer>.5){
  vec3 tone;
  vec4 body;
  float shade=clad(UV,layer,NORMAL,VERTEX,(VIEW_MATRIX*vec4(sky_sun.xyz,0.)).xyz,tone,body);
  // Rain washes dirt down and splashes it up from the ground.
  float splash=smoothstep(1.1,0.,rise+texture(wear,stand.xy*.087).r*.9)*step(-.6,rise);
  mellow(stand.xy,past.yz,layer,past.x,stand.z,COLOR.rgb*own,tone,body);
  ALBEDO=tone*mix(vec3(1.),vec3(.58,.50,.42),splash*.75)*(1.-.5*shade);
  float metal=(layer>2.5 && layer<3.5) || (layer>6.5 && layer<7.5) || (layer>9.5 && layer<10.5) ? 1. : 0.;
  ROUGHNESS=mix(mix(.55,1.,body.b),mix(.34,.85,body.b),metal);
  METALLIC=.22*metal;
  ALBEDO*=mix(.45,1.,body.a);
  float near=1.-smoothstep(40.,110.,-VERTEX.z);
  if(near>0.) NORMAL=raised(NORMAL,VERTEX,UV,body.rg*2.-1.,.85*near);
 }
 else if(COLOR.a>.63) corrode(texture(age,stand.xy*vec2(1.,-1.)/2.6+past.yz),past.x,turned(NORMAL,VERTEX),stand.z,ALBEDO,ROUGHNESS,METALLIC);
 if(wound_count>0 || wrecked>0.){
  vec2 grime=texture(age,stand.xy*vec2(1.,-1.)/2.1+past.yz).ra;
  vec4 hurt=injuries(spot,grime.x);
  float soot=max(hurt.y,wrecked*.75*smoothstep(1.02-wrecked*.55,1.25-wrecked*.5,grime.y));
  ALBEDO=mix(ALBEDO,vec3(.022,.019,.017)*(.6+.8*grime.y),soot*.88);
  if(hurt.w>0.){
   vec2 pit=pocks(stand.xy,hurt.w);
   ALBEDO=mix(mix(ALBEDO,ALBEDO*1.5+.05,pit.y*.45),ALBEDO*.16,pit.x);
  }
  // A hole shows a lip of broken edge, then the dark with a rafter or two.
  float lip=smoothstep(-.10,-.03,hurt.x);
  float hole=smoothstep(0.,.02,hurt.x);
  float rafter=smoothstep(.40,.43,abs(fract(stand.x*1.45)-.5))*step(.3,fract(floor(stand.x*1.45)*.37));
  ALBEDO=mix(ALBEDO,vec3(.15,.125,.10)*(.4+grime.x),lip*.8);
  ALBEDO=mix(ALBEDO,mix(vec3(.007),vec3(.05,.036,.026),rafter),hole);
  ROUGHNESS=mix(ROUGHNESS,1.,max(soot,lip));
  METALLIC*=1.-max(soot,lip);
  float flicker=.55+.45*sin(TIME*11.3+spot.x*2.)*sin(TIME*7.1+spot.z*1.7);
  float lick=texture(wear,stand.xy*.42-vec2(0.,TIME*.28)).g*texture(wear,stand.xy*.9+vec2(0.,TIME*.17)).g;
  glow=glow*(1.-hole)+vec3(.24,.042,.004)*burning*flicker*(hole*(.06+smoothstep(.45,.95,lick))+.6*lip*(1.-hole)*smoothstep(.35,.7,grime.y));
 }
 EMISSION=glow*mix(3.6,6.,sky_light.w);
}
