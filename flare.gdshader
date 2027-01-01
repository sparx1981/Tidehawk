shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// What a bright sun does inside a camera: a veil and a star around it, and faint rings on the
// line through the middle of the picture. UV2.x: place on that line. UV2.y: size. Color alpha: kind.
uniform sampler2D depth : hint_depth_texture, filter_nearest;
#include "res://sky.gdshaderinc"
uniform vec3 tint=vec3(1.);
varying float seen;
varying flat int kind;
varying vec3 color;
void vertex(){
 vec4 clip=PROJECTION_MATRIX*VIEW_MATRIX*vec4(sky_sun.xyz,0.);
 vec2 sun=clip.xy/max(.0001,clip.w);
 float aspect=VIEWPORT_SIZE.x/VIEWPORT_SIZE.y;
 seen=0.;
 if(clip.w>0.){
  for(int i=0;i<12;i++){
   float turn=float(i)*2.4;
   vec2 uv=(sun+vec2(cos(turn),sin(turn)*aspect)*.0065*sqrt(float(i)))*.5+.5;
   if(uv.x>0. && uv.x<1. && uv.y>0. && uv.y<1. && textureLod(depth,uv,0.).r<=0.) seen+=1./12.;
  }
 }
 // Rings fade as the sun nears the rim of the picture.
 float rim=1.-smoothstep(.75,1.15,max(abs(sun.x),abs(sun.y)));
 kind=int(COLOR.a*4.+.5);
 color=COLOR.rgb*tint*seen*(kind==0?1.:rim);
 vec2 middle=sun*(1.-UV2.x);
 vec2 corner=(UV*2.-1.)*UV2.y*vec2(1.,aspect);
 POSITION=seen>0.?vec4(middle+corner,1.,1.):vec4(3.,3.,1.,1.);
}
void fragment(){
 vec2 at=UV*2.-1.;
 float r=length(at);
 float light;
 if(kind==0){
  float fade=max(0.,1.-r);
  float turn=atan(at.y,at.x);
  float star=pow(abs(cos(turn*3.+.4)),26.)*.55+pow(abs(cos(turn*7.)),40.)*.25;
  light=fade*fade*.05+pow(fade,7.)*.32+star*pow(fade,5.)*.34;
 } else if(kind==1) light=smoothstep(1.,.86,r)*(.25+.75*r*r*r)*.5;
 else light=smoothstep(1.,.90,r)*smoothstep(.70,.94,r);
 ALBEDO=color*light;
}
