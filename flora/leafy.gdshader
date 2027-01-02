shader_type spatial;
render_mode cull_disabled, specular_disabled;
// One plant from your feet to its far picture. Each leaf card folds into its own middle as you
// move away while the cards that stay grow, so no change of model can be seen.
uniform sampler2D leaf : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D bark : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform float full=30.;       // All cards are drawn up to here.
uniform float bark_gain=1.;
uniform float swell=.42;
uniform float tall=10.;
uniform vec2 band=vec2(0.);   // Trees: where the far picture takes over.
uniform vec2 edge=vec2(0.);   // Low plants: where they shrink into the ground.
uniform float fixed_share=0.; // For tools/flora/portrait.gd, which draws the far pictures.
uniform vec3 blossom=vec3(.40,.27,.62);
uniform vec4 watched=vec4(0.); // The player and the size of the gap in the leaves in front of them.
#include "res://coast.gdshaderinc"
#include "res://flora/air.gdshaderinc"
#include "res://flora/sunlit.gdshaderinc"
varying flat float gone;
varying flat vec3 player;
varying flat float wood;
varying flat vec4 tint;
varying flat vec3 petal;
varying float deep;
varying vec3 facing;
void vertex(){
 // INSTANCE_CUSTOM: a tint, and how much of the crown is in flower. 2 and more pins a falling
 // tree, and each whole number above that is a tenth of its leaves lost to fire.
 vec3 root=MODEL_MATRIX[3].xyz;
 bool pinned=INSTANCE_CUSTOM.a>1.5;
 float d=distance(root,CAMERA_POSITION_WORLD);
 float share=pinned?1.34*(1.-.095*floor(INSTANCE_CUSTOM.a-2.)):clamp(pow(full/max(d,1.),1.5),.28,1.34);
 if(fixed_share>0.) share=fixed_share;
 gone=(band.y>0. && !pinned)?smoothstep(band.x,band.y,d):0.;
 wood=1.-step(.5,COLOR.a);
 player=(VIEW_MATRIX*vec4(watched.xyz,1.)).xyz;
 if(CUSTOM0.w>=0.){
  float size=clamp((share-CUSTOM0.w)/(.25*share),0.,1.)*pow(min(1.,(pinned?1.34:share)*.87),-swell);
  VERTEX=CUSTOM0.xyz+(VERTEX-CUSTOM0.xyz)*size;
 }
 facing=NORMAL;
#ifndef PRESS
 // The fragment stage does not know how a plant in a batch is turned.
 facing=mat3(MODEL_MATRIX)*NORMAL;
 vec3 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 flow=airflow(point,TIME);
 flow+=vec3(.05,.07,.04)*sin(TIME*vec3(3.9,4.6,3.3)+point.zxy*1.9+COLOR.b*6.)*(1.-wood);
 VERTEX+=local_air(mat3(MODEL_MATRIX),flow)*COLOR.g*min(1.,.25+.075*tall);
 if(edge.y>0. && !pinned){
  float late=fract(sin(dot(root.xz,vec2(12.99,78.23)))*437.58);
  VERTEX*=1.-smoothstep(edge.x,edge.y,d+late*(edge.y-edge.x)*.6);
 }
 if(gone>=1.) VERTEX=vec3(0.);
#endif
 float flower=step(fract(COLOR.b*7.7),fract(INSTANCE_CUSTOM.a))*step(.01,fract(INSTANCE_CUSTOM.a))*(1.-wood);
 tint=vec4(INSTANCE_CUSTOM.rgb*(.90+.2*COLOR.b),flower);
 petal=petals_of(root,fract(INSTANCE_CUSTOM.a),blossom);
 if(wood>.5) tint.rgb=vec3(dot(tint.rgb,vec3(.333)));
 tint.rgb*=.62+.38*clear_sky(root);
 deep=COLOR.r;
}
void fragment(){
 float open=gone;
 if(watched.w>0.){
  // Leaves between the camera and the player thin out.
  float along=clamp(dot(VERTEX,player)/max(dot(player,player),1.),0.,1.);
  float wide=watched.w*(.45+.55*along);
  open=max(open,step(along,.985)*.94*(1.-smoothstep(wide*.5,wide,length(VERTEX-player*along))));
 }
 if(open>0.){
  float threshold=fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
  if(threshold<open) discard;
 }
 vec3 color;
 if(wood>.5) color=texture(bark,UV).rgb*tint.rgb*bark_gain;
 else {
  vec4 t=texture(leaf,UV);
  // Small copies of the picture lose thin leaves. Give back what the filter took.
  vec2 px=max(abs(dFdx(UV)),abs(dFdy(UV)))*vec2(textureSize(leaf,0));
  float shrink=max(0.,log2(max(px.x,px.y)));
  if(t.a*(1.+.22*shrink)<.42) discard;
  color=t.rgb;
  float light=dot(color,vec3(.3,.6,.1));
  color=mix(color*tint.rgb,petal*light*6.*tint.g,tint.a);
 }
#ifdef PRESS
#if PRESS == 1
 ALBEDO=color;
#elif PRESS == 2
 ALBEDO=facing*(FRONT_FACING||true?.5:-.5)+.5;
#else
 ALBEDO=vec3(deep);
#endif
#else
 ALBEDO=color*mix(.34,1.,deep);
 AO=.35+.65*deep;
 ROUGHNESS=.9;
 // Both sides of a card are lit as the outside of the crown.
 NORMAL=normalize((VIEW_MATRIX*vec4(normalize(facing),0.)).xyz);
#endif
}
#ifndef PRESS
void light(){
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*leaf_light(NORMAL,LIGHT,VIEW,1.-wood,ALBEDO);
}
#endif
