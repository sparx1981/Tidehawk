shader_type spatial;
// Everything that is built: bases, landmarks, and the trim, roofs and balconies of houses.
// Vertex colours carry linear paint. See paintwork.gdshaderinc for their alpha.
// UV2.x names a layer of cladding.gdshaderinc, or 0 for plain paint. UV2.y adds 1 where the scan
// lies on its side, and 2 where the building's own paint and wall go.
#include "res://sky.gdshaderinc"
#include "res://paintwork.gdshaderinc"
#include "res://walls/cladding.gdshaderinc"
// Paint of a building, and the layer of its walls in sixteenths.
instance uniform vec4 cladding : source_color, instance_index(0)=vec4(.58,.57,.54,.0625);
// How worn it is, from 0 to 1, and where on the sheet it starts. Below zero its place decides.
instance uniform vec4 history : instance_index(1)=vec4(-1.,0.,0.,0.);
varying flat vec3 past;
varying vec3 stand;          // Metres across and up, and how upright it is.
varying flat float layer;
varying flat vec3 own;
varying float rise;

void vertex(){
 layer=UV2.x;
 own=vec3(1.);
 if(UV2.y>1.5){ own=cladding.rgb; layer=floor(cladding.a*16.+.5); }
 past=history.x<0. ? vec3(years(MODEL_MATRIX[3].xz),another(MODEL_MATRIX[3].xz)) : history.xyz;
 stand=vec3(UV,1.-abs(NORMAL.y));
 if(mod(UV2.y,2.)>.5) UV=UV.yx;
 rise=VERTEX.y;
}

void fragment(){
 vec3 glow;
 paintwork(UV,COLOR,NORMAL,VERTEX,ALBEDO,ROUGHNESS,METALLIC,glow);
 if(layer>.5){
  vec3 tone;
  vec4 body;
  clad(UV,layer,tone,body);
  // Rain washes dirt down and splashes it up from the ground.
  float splash=smoothstep(1.1,0.,rise+texture(wear,stand.xy*.087).r*.9)*step(-.6,rise);
  mellow(stand.xy,past.yz,layer,past.x,stand.z,COLOR.rgb*own,tone,body);
  ALBEDO=tone*mix(vec3(1.),vec3(.58,.50,.42),splash*.75);
  float metal=(layer>2.5 && layer<3.5) || (layer>6.5 && layer<7.5) || (layer>9.5 && layer<10.5) ? 1. : 0.;
  ROUGHNESS=mix(mix(.55,1.,body.b),mix(.34,.85,body.b),metal);
  METALLIC=.22*metal;
  ALBEDO*=mix(.45,1.,body.a);
  float near=1.-smoothstep(40.,110.,-VERTEX.z);
  if(near>0.) NORMAL=raised(NORMAL,VERTEX,UV,body.rg*2.-1.,.85*near);
 }
 else if(COLOR.a>.63) corrode(texture(age,stand.xy*vec2(1.,-1.)/2.6+past.yz),past.x,turned(NORMAL,VERTEX),stand.z,ALBEDO,ROUGHNESS,METALLIC);
 EMISSION=glow*mix(3.6,6.,sky_light.w);
}
