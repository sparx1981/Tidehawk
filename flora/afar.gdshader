shader_type spatial;
render_mode cull_disabled, specular_disabled, skip_vertex_transform;
// A far tree: one of 48 views of the real model, with the direction each leaf faces.
// Each pixel picks one of the nearest views, so the picture turns without jumps.
uniform sampler2DArray color_views : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2DArray facing_views : filter_linear_mipmap,repeat_disable;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform vec2 frames[8];       // Half the side of the picture, and the height of its middle.
uniform vec2 band=vec2(112.,148.);
uniform float limit=800.;
uniform vec3 blossom=vec3(.40,.27,.62);
const float SIDES=16.;
const vec2 FRAME=204./vec2(2048.,1024.);
#include "res://coast.gdshaderinc"
#include "res://flora/sunlit.gdshaderinc"
varying flat vec3 pick;       // First side, first height, kind.
varying flat vec2 lean;       // How close the next side and the next height are.
varying flat vec2 come;       // Arriving close by, leaving at the limit.
varying flat vec2 turn;
varying flat vec4 tint;
varying flat vec3 petal;
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 float d=distance(root,CAMERA_POSITION_WORLD);
 int kind=int(INSTANCE_CUSTOM.x+.5);
 float wide=length(MODEL_MATRIX[0].xyz);
 float high=length(MODEL_MATRIX[1].xyz);
 vec3 middle=root+vec3(0.,frames[kind].y*high,0.);
 vec3 toward=normalize(CAMERA_POSITION_WORLD-middle);
 // The same tree looks different from each side, so count sides from its own front.
 vec2 face=MODEL_MATRIX[0].xz/wide;
 float around=atan(toward.z,toward.x)-atan(face.y,face.x);
 float side=fract(around/6.2831853+1.)*SIDES;
 float up=degrees(asin(clamp(toward.y,-1.,1.)));
 // Views from 4, 26 and 58 degrees.
 float row=up<26.?clamp((up-4.)/22.,0.,1.):min(2.,1.+(up-26.)/32.);
 pick=vec3(floor(side),min(floor(row),1.),float(kind));
 lean=vec2(smoothstep(.25,.75,fract(side)),smoothstep(.25,.75,row-pick.y));
 come=vec2(smoothstep(band.x,band.y,d),smoothstep(limit*.90,limit,d));
 vec3 right=normalize(cross(vec3(0.,1.,0.),toward));
 vec3 top=cross(toward,right);
 vec3 at=middle+(right*VERTEX.x*wide+top*VERTEX.y*mix(high,wide,toward.y*toward.y))*frames[kind].x;
 // Near trees have a model instead. Far ones sink into the canopy color of the ground.
 if(come.x<=0. || come.y>=1.) at=root;
 VERTEX=(VIEW_MATRIX*vec4(at,1.)).xyz;
 NORMAL=(VIEW_MATRIX*vec4(toward,0.)).xyz;
 turn=face;
 petal=petals_of(root,INSTANCE_CUSTOM.y,blossom);
 tint=vec4(COLOR.rgb*(.62+.38*clear_sky(root)),INSTANCE_CUSTOM.y);
}
void fragment(){
 vec2 cell=floor(FRAGCOORD.xy);
 float threshold=fract(52.9829189*fract(dot(cell,vec2(.06711056,.00583715))));
 if(threshold>=come.x || threshold<come.y) discard;
 // Two more patterns that do not line up with the first.
 float a=fract(52.9829189*fract(dot(cell+vec2(17.,41.),vec2(.06711056,.00583715))));
 float b=fract(52.9829189*fract(dot(cell+vec2(61.,7.),vec2(.00583715,.06711056))));
 float side=mod(pick.x+step(a,lean.x),SIDES);
 float row=pick.y+step(b,lean.y);
 vec2 inside=clamp(UV,.006,.994);
 // Ten frames of 204 points fill a row of the sheet.
 float frame=side+row*SIDES;
 vec3 at=vec3((vec2(mod(frame,10.),floor(frame/10.))+inside)*FRAME,pick.z);
 vec2 dx=dFdx(UV)*FRAME;
 vec2 dy=dFdy(UV)*FRAME;
 vec4 color=textureGrad(color_views,at,dx,dy);
 vec2 px=max(abs(dx),abs(dy))*vec2(textureSize(color_views,0).xy);
 float shrink=max(0.,log2(max(px.x,px.y)));
 if(color.a*(1.+.25*shrink)<.40) discard;
 vec4 facing=textureGrad(facing_views,at,dx,dy);
 vec3 n=normalize(facing.xyz*2.-1.+vec3(0.,.001,0.));
 n=vec3(n.x*turn.x-n.z*turn.y,n.y,n.x*turn.y+n.z*turn.x);
 float light=dot(color.rgb,vec3(.3,.6,.1));
 // Flowers open in bunches.
 float bunch=textureGrad(wear,UV*vec2(.31,.27)+tint.a,dFdx(UV)*.3,dFdy(UV)*.3).a;
 float opened=smoothstep(.06,-.06,bunch-.5-(tint.a-.5)*.8)*step(.01,tint.a);
 color.rgb=mix(color.rgb*tint.rgb,petal*light*6.*tint.g,opened);
 ALBEDO=color.rgb*mix(.34,1.,facing.a);
 AO=.35+.65*facing.a;
 ROUGHNESS=.9;
 NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
}
void light(){
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*leaf_light(NORMAL,LIGHT,VIEW,1.,ALBEDO);
}
