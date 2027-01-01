shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
// Sunbeams between leaves, towers and clouds. A wheel of thin spokes lies around the sun. Each
// point on a spoke looks along it toward the sun and counts how much open sky it meets, for
// a hundredth of the cost of the same search in every pixel. VERTEX.x: turn. VERTEX.y: distance.
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
#include "res://sky.gdshaderinc"
uniform vec3 tint=vec3(1.);
uniform int steps=24;
uniform float cell=.03;          // Angle between spokes.
const float SPAN=6.;
const float FAR=1.5;             // Half picture heights from the sun.
varying float beam;

void vertex(){
 vec4 clip=PROJECTION_MATRIX*VIEW_MATRIX*vec4(sky_sun.xyz,0.);
 vec2 sun=clip.xy/max(.0001,clip.w);
 vec2 wide=vec2(1./PROJECTION_MATRIX[0][0],1./PROJECTION_MATRIX[1][1]);
 vec2 aspect=vec2(wide.x/wide.y,1.);
 float turn=VERTEX.x*6.2831853;
 vec2 way=vec2(cos(turn),sin(turn));
 float away=pow(VERTEX.y,1.7)*SPAN;
 POSITION=clip.w>0.?vec4(sun+way*away/aspect,1.,1.):vec4(3.,3.,1.,1.);
 vec2 stride=way/aspect*FAR/float(steps);
 float sum=0.;
 float all=.0001;
 for(int i=0;i<steps;i++){
  float r=(float(i)+.5)*FAR/float(steps);
  float weight=exp(-r*1.5)*(1.-smoothstep(away-.02,away+.10,r));
  if(weight<=0.) break;
  all+=weight;
  // Spread the tests over the gap to the next ray, so thin leaves do not make single rays flicker.
  vec2 p=sun+stride*(float(i)+.5)+vec2(-way.y,way.x)*r*cell*(float(i%3)-1.)*.4/aspect;
  vec2 uv=p*.5+.5;
  float open=.5;
  if(uv.x>0. && uv.x<1. && uv.y>0. && uv.y<1.) open=textureLod(depth,uv,0.).r<=0.?1.:0.;
  vec3 dir=normalize((INV_VIEW_MATRIX*vec4(p*wide,-1.,0.)).xyz);
  open*=smoothstep(-.015,.02,dir.y);
  // Thick cloud closes the sky, and its gaps let the light through in rays.
  float vapor=textureLod(wear,dir.xz*.19/(max(dir.y,0.)+.055)+sky_mood.w*vec2(.0021,-.0012),2.).a;
  float low=mix(.72,.18,sky_low.w);
  open*=1.-.85*smoothstep(low,low+.30,vapor);
  sum+=open*weight;
 }
 float edge=max(abs(sun.x),abs(sun.y));
 beam=sum/all*(.16*(1.-smoothstep(2.2,SPAN*.9,away))+.84*exp(-away*1.25))*(1.-smoothstep(1.2,2.6,edge));
}

void fragment(){
 float noise=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
 // The sky has this light in its own color already.
 float sky=textureLod(depth,SCREEN_UV,0.).r<=0.?.22:1.;
 ALBEDO=tint*max(0.,beam*sky+(noise-.5)*.008);
}
