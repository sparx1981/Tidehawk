shader_type spatial;
// Skin from close by. Light goes into it and comes out again a little further on, red the furthest,
// so edges of shade are soft and warm. Pores, brows, stubble and lips are all drawn here.
#include "res://cast/moves.gdshaderinc"
uniform sampler2DArray skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2DArray relief : filter_linear_mipmap_anisotropic, repeat_disable;   // Tilt, roughness, hollows.
uniform sampler2D growth : filter_linear_mipmap_anisotropic, repeat_disable;       // Stubble, beard, scalp, and how thick a beard grows.
uniform sampler2D brows : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D pores : filter_linear_mipmap, repeat_enable;
uniform vec3 layers=vec3(0.);      // Which skin, which relief, which brows.
uniform vec3 tan=vec3(.777);
uniform vec3 even=vec3(1.);         // Brings this skin to the colour of the body below.
uniform vec3 hair=vec3(.02,.015,.012);
uniform vec3 whiskers=vec3(.02,.015,.012);
uniform vec3 grown=vec3(0.);       // How much stubble, beard and hair on the scalp.
uniform float under_hair=0.;        // 1 when locks lie over the scalp, which then shades only what is below them.
uniform vec3 neck=vec3(.3,.18,.12); // The body below.
const vec4 BROW=vec4(.512,.4375,.15,.1333);   // As in tools/cast/complexion.py.
varying vec3 ground;               // Without pores, for the light that travels furthest.
varying vec3 depths;               // Hollows, thin places, and how much is hair.

void vertex(){
 float hand=dot(BINORMAL,cross(NORMAL,TANGENT))<0.?-1.:1.;
 move(VERTEX,NORMAL,TANGENT,UV2,CUSTOM0,CUSTOM1,TIME*1.7+MODEL_MATRIX[3].x*3.);
 BINORMAL=cross(NORMAL,TANGENT)*hand;
}

void fragment(){
 vec3 tone=texture(skin,vec3(UV,layers.x)).rgb;
 vec4 r=texture(relief,vec3(UV,layers.y));
 vec3 fine=texture(pores,UV*17.).rgb;
 vec4 hairs=texture(growth,UV);
 float away=length(VERTEX);
 float near=1.-smoothstep(.5,2.2,away);
 vec2 tilt=(r.xy-.5)*2.;
 float lips=smoothstep(.0,1.,1.-r.b*1.9);
 tilt+=(fine.xy-.5)*.55*near;
 float rough=r.b+(fine.b-.5)*.16*near;
 float hollow=r.a*mix(1.,.90+.10*fine.b,near);
 tone*=tan*even;
 // Stubble lies under the skin too, as a blue-grey shade.
 float zone=hairs.a;
 float patchy=texture(pores,UV*2.3).b-.5;
 zone=clamp(zone*(1.+patchy*.9),0.,1.);
 tone=mix(tone,tone*vec3(.74,.77,.80),zone*clamp(grown.x+grown.y,0.,1.)*.55);
 float cover=max(hairs.r*1.5*grown.x,hairs.g*1.2*grown.y);
 cover=clamp(max(cover,smoothstep(.22,.85,zone)*grown.y*.86),0.,1.);
 tone=mix(tone,whiskers*.9,cover*.85);
 // The scalp.
 float scalp=max(hairs.b*1.3*smoothstep(.02,.35,COLOR.a),smoothstep(.3,.95,COLOR.a)*mix(.72,.94,under_hair))*grown.z;
 tone=mix(tone,hair*(.30+1.3*hairs.b),scalp);
 // Brows: one patch, mirrored.
 vec2 b=(vec2(.5+abs(UV.x-.5),UV.y)-BROW.xy)/BROW.zw;
 float brow=0.;
 if(b.x>0. && b.x<1. && b.y>0. && b.y<1.){
  vec2 cell=vec2(mod(layers.z,2.)*.5,floor(layers.z*.5)*341./1024.);
  vec4 h=textureLod(brows,cell+clamp(b,vec2(.004),vec2(.996))*vec2(.5,341./1024.),max(0.,log2(length(fwidth(UV))*1024.*3.3)-.35));
  tone*=1.-h.b*.34;
  brow=h.a;
  tone=mix(tone,hair*(.75+.5*h.a),brow*.94);
  tilt+=(h.xy-.5)*2.*vec2(UV.x<.5?-1.:1.,1.)*brow*near;
 }
 float fur=clamp(cover+scalp+brow,0.,1.);
 rough=mix(rough+.05,.66,fur);
 ROUGHNESS=clamp(rough,.28,.9);
 SPECULAR=.36*hollow*(1.-.5*fur)*COLOR.r*smoothstep(.15,.8,COLOR.g);
 METALLIC=0.;
 ground=normalize(NORMAL);
 NORMAL=normalize(ground+TANGENT*tilt.x*.85+BINORMAL*tilt.y*.85);
 tone=mix(neck*tan,tone,smoothstep(0.,1.,min(1.,COLOR.b*2.)));
 float open=COLOR.r*mix(1.,COLOR.g,.48)*mix(.72,1.,hollow);
 depths=vec3(mix(.35,1.,COLOR.g)*mix(.8,1.,hollow),max(0.,COLOR.b*2.-1.)*(1.-fur),fur);
 // What reaches a fold has passed through skin, so it is red.
 ALBEDO=min(tone,vec3(.92))*pow(vec3(open),vec3(.72,1.,1.08));
}

float shine(vec3 n,vec3 v,vec3 l,float rough){
 vec3 h=normalize(l+v);
 float nl=max(dot(n,l),0.);
 float nh=max(dot(n,h),0.);
 float nv=max(dot(n,v),.06);
 float a=rough*rough;
 float d=nh*nh*(a*a-1.)+1.;
 float k=a*.5;
 return a*a/(3.1416*d*d)*nl*.25/((nl*(1.-k)+k)*(nv*(1.-k)+k))*mix(.028,1.,pow(1.-max(dot(h,v),0.),5.));
}

void light(){
 float own=depths.z;
 float n1=dot(NORMAL,LIGHT);
 float n0=dot(ground,LIGHT);
 // Red spreads furthest and hardly sees a pore.
 vec3 turn=mix(vec3(n1),vec3(n0),vec3(.80,.45,.30)*(1.-own));
 vec3 wrap=vec3(.25,.12,.09)*(1.-own)+.04;
 vec3 lit=clamp((turn+wrap)/(1.+wrap),0.,1.);
 lit*=lit*.30+.70;
 vec3 cast=mix(vec3(ATTENUATION),pow(vec3(clamp(ATTENUATION,0.,1.)),vec3(.70,1.03,1.12)),1.-own);
 // Ears and nostrils glow when the sun is behind them.
 float through=depths.y*clamp(-n0*.8+.35,0.,1.)*pow(clamp(dot(VIEW,-normalize(LIGHT+ground*.35)),0.,1.),2.);
 vec3 glow=vec3(.95,.20,.08)*through*ATTENUATION*1.3;
 DIFFUSE_LIGHT+=(lit*cast+glow)*LIGHT_COLOR/PI;
 float s=shine(NORMAL,VIEW,LIGHT,ROUGHNESS)*.72+shine(NORMAL,VIEW,LIGHT,max(ROUGHNESS*.66,.24))*.28;
 SPECULAR_LIGHT+=s*depths.x*mix(1.,.5,own)*ATTENUATION*LIGHT_COLOR/PI*1.1;
}
