shader_type spatial;
render_mode cull_disabled, unshaded, skip_vertex_transform;
// The shadow of a tree: its picture as the sun sees it, held up to the sun. One card for each
// tree gives the full outline of the crown, for a fraction of the cost of its leaves.
uniform sampler2DArray color_views : source_color,filter_linear_mipmap,repeat_disable;
uniform vec2 frames[8];
const float SIDES=16.;
const vec2 FRAME=204./vec2(2048.,1024.);
#include "res://sky.gdshaderinc"
varying flat vec2 pick;
varying flat float layer;
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 int kind=int(INSTANCE_CUSTOM.x+.5);
 float wide=length(MODEL_MATRIX[0].xyz);
 float high=length(MODEL_MATRIX[1].xyz);
 vec3 toward=sky_sun.xyz;
 vec2 face=MODEL_MATRIX[0].xz/wide;
 float around=atan(toward.z,toward.x)-atan(face.y,face.x);
 float up=degrees(asin(clamp(toward.y,-1.,1.)));
 pick=vec2(mod(floor(fract(around/6.2831853+1.)*SIDES+.5),SIDES),up<15.?0.:(up<42.?1.:2.));
 layer=float(kind);
 vec3 right=normalize(cross(vec3(0.,1.,0.),toward));
 vec3 top=cross(toward,right);
 vec3 at=root+vec3(0.,frames[kind].y*high,0.)+(right*VERTEX.x*wide+top*VERTEX.y*mix(high,wide,toward.y*toward.y))*frames[kind].x;
 // Lean the card away from the sun above the trunk, so it shades the far side of the crown only.
 at-=toward*frames[kind].x*wide*.55*smoothstep(-.6,.5,VERTEX.y);
 VERTEX=(VIEW_MATRIX*vec4(at,1.)).xyz;
 NORMAL=(VIEW_MATRIX*vec4(toward,0.)).xyz;
}
void fragment(){
 float frame=pick.x+pick.y*SIDES;
 vec3 at=vec3((vec2(mod(frame,10.),floor(frame/10.))+clamp(UV,.006,.994))*FRAME,layer);
 vec2 dx=dFdx(UV)*FRAME;
 vec2 dy=dFdy(UV)*FRAME;
 vec2 px=max(abs(dx),abs(dy))*vec2(textureSize(color_views,0).xy);
 float shrink=max(0.,log2(max(px.x,px.y)));
 if(textureGrad(color_views,at,dx,dy).a*(1.+.25*shrink)<.40) discard;
}
