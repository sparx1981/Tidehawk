// Hair from close by: lashes, beards and heads of hair, lit strand by strand. With FRINGE it draws only
// what is thin enough to see through, over what strands.gdshader has drawn.
#include "res://sky.gdshaderinc"
#include "res://cast/moves.gdshaderinc"
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float gleam=1.;
varying vec3 along;
varying vec3 soft;       // The shape of the whole, without strands.
varying vec2 hue;        // A lighter or darker strand, and how much sky it sees.

void vertex(){
 float hand=dot(BINORMAL,cross(NORMAL,TANGENT))<0.?-1.:1.;
 move(VERTEX,NORMAL,TANGENT,UV2,CUSTOM0,CUSTOM1,TIME*1.7+MODEL_MATRIX[3].x*3.);
 BINORMAL=cross(NORMAL,TANGENT)*hand;
}

void fragment(){
 vec4 seen=texture(sheet,UV);
 float far=max(0.,log2(max(length(dFdx(UV*vec2(textureSize(sheet,0)))),length(dFdy(UV*vec2(textureSize(sheet,0)))))));
 float solid=min(1.,seen.a*(1.+far*.22));
#ifdef FRINGE
 if(solid<.03 || solid>=.6) discard;
 ALPHA=solid*1.15;
#else
 if(solid<.6) discard;
#endif
 float tone=dot(seen.rgb,vec3(.3,.5,.2))/.2159;
 ALBEDO=min(daylight_of(COLOR.rgb)*mix(.35,1.,COLOR.a)*clamp(tone,.15,2.6),vec3(.85));
 vec3 n=normalize(FRONT_FACING?NORMAL:-NORMAL);
 soft=n;
 NORMAL=n;
 along=normalize(BINORMAL);
 hue=vec2(clamp(tone,0.,2.),COLOR.a);
 ROUGHNESS=.7;
 SPECULAR=.12*COLOR.a*gleam;
 AO=COLOR.a;
}

void light(){
 float nl=dot(soft,LIGHT);
 float lit=clamp((nl+.38)/1.38,0.,1.);
 DIFFUSE_LIGHT+=lit*lit*mix(.45,1.,hue.y)*ATTENUATION*LIGHT_COLOR/PI;
 vec3 h=normalize(LIGHT+VIEW);
 float slip=(hue.x-1.)*.10;
 float a=dot(normalize(along+soft*(slip-.07)),h);
 float b=dot(normalize(along+soft*(slip+.16)),h);
 float one=pow(max(0.,1.-a*a),64.);
 float two=pow(max(0.,1.-b*b),20.);
 float open=smoothstep(-.15,.45,nl)*hue.y*hue.y*gleam;
 SPECULAR_LIGHT+=(vec3(one)*.030*hue.x+min(ALBEDO*3.,vec3(.5))*two*.13*hue.x)*open*ATTENUATION*LIGHT_COLOR/PI;
}
