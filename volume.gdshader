shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled, cull_back;

// World-aligned proxy boxes bound each integration. The camera always stays outside.
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform vec2 terrain_origin;
uniform sampler2D terrain_height : filter_linear, repeat_disable;
uniform sampler2D world_terrain_height : filter_linear, repeat_disable;
uniform vec2 world_origin;
uniform float world_cell;
#include "res://downwash.gdshaderinc"
uniform vec3 extent;
uniform vec3 origin;
uniform vec3 lamp;
uniform vec3 axis;
uniform vec2 wash_lean;
uniform vec2 plume_bend;
uniform float plume_stir;
#include "res://sky.gdshaderinc"
uniform float age;
uniform bool smoke;
uniform float wash_roof_height;
uniform vec4 wash_roof_bounds;
varying vec3 front;
void vertex(){
 front=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float turbulence(vec3 p){
 float n=textureLod(wear,p.xz*.165+p.y*vec2(.043,-.089),1.6).a;
 float m=textureLod(wear,p.xy*.26+p.z*vec2(.063,.13),1.8).a;
 return (n+m)*.5;
}
void fragment(){
 vec3 dir=normalize(front-CAMERA_POSITION_WORLD);
 vec3 inv=1./(dir+vec3(.000001));
 vec3 exit_plane=(MODEL_MATRIX[3].xyz+sign(dir)*extent-front)*inv;
 float span=min(exit_plane.x,min(exit_plane.y,exit_plane.z));
 float z=texture(depth,SCREEN_UV).r;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 z=z*2.-1.;
 #endif
 vec4 hit=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
 span=min(span,length(hit.xyz/hit.w)-distance(front,CAMERA_POSITION_WORLD));
 if(span<=.001)discard;
 float jitter=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
 float stride=span/14.;
 vec3 color=vec3(0.);
 float trans=1.;
 for(int i=0;i<14;i++){
  vec3 p=front+dir*((float(i)+jitter)*stride);
  vec3 q=p-origin;
  float density=0.;
  vec3 tint=vec3(0.);
  if(smoke){
   float h=q.y;
   float shear=smoothstep(.10,1.9,h);
   vec2 wind=vec2(.36,-.12)*h;
   vec2 plume=q.xz-wind*(1.-.48*plume_stir)-plume_bend*shear;
   float radius=.54+.24*h+.69*plume_stir*shear*exp(-max(0.,h-1.25)*.31);
   vec3 flow=vec3(plume.x,h-age*1.82,plume.y);
   float billow=turbulence(flow*.71);
   float n=turbulence(flow*1.36+billow*.7);
   n=mix(n,billow,.46);
   float light_side=dot(plume,sky_sun.xz)/max(.54,radius);
   float exposure=clamp(.55+light_side*.33-1.3*(n-.46),.06,1.);
   plume+=vec2(sin(h*1.9-age*2.),cos(h*2.4-age))*(.26+.26*plume_stir);
   float radial=length(plume)/max(.25,radius)*(.74+.6*billow);
   radial+=.17*sin(4.3*h+age*1.7+billow*8.);
   vec2 box_uv=abs(p.xz-MODEL_MATRIX[3].xz)/extent.xz;
   float fade=(1.-smoothstep(8.,14.,age))*(1.-smoothstep(4.4-plume_stir*1.9,7.4-plume_stir*2.45,h));
   fade*=1.-smoothstep(.77,1.,max(box_uv.x,box_uv.y));
   float rise=age*mix(3.2,1.85,plume_stir);
   fade*=1.-smoothstep(rise+.3,rise+1.6,h);
   density=fade*smoothstep(-.2,.22,h)*max(0.,1.05-radial+n-.45)*(.22+3.85*n*n);
   float heat=exp(-max(h,0.)*1.84)*max(0.,1.-age*.16);
   tint=mix(vec3(.018,.022,.029),vec3(.33,.316,.296),exposure);
   tint*=(.63+.37*smoothstep(.5,3.2,h))*sky_light.rgb;
   float flicker=.59+smoothstep(.29,.76,billow)*.63+.23*sin(age*17.+h*6.);
   tint+=vec3(3.3,.53,.037)*heat*flicker;
  } else {
   // The terrain lookup keeps a single wash volume continuous across a shoreline.
   vec2 detail=(p.xz/.57+terrain_origin)/vec2(textureSize(terrain_height,0));
   float ground;
   if(all(greaterThanEqual(detail,vec2(0.))) && all(lessThanEqual(detail,vec2(1.)))){
    ground=textureLod(terrain_height,detail,0.).r;
   } else {
    vec2 coarse=((p.xz-world_origin)/world_cell+.5)/vec2(textureSize(world_terrain_height,0));
    ground=textureLod(world_terrain_height,coarse,0.).r;
   }
   if(wash_roof_height>ground && wash_roof_height>0. &&
    all(greaterThanEqual(p.xz,wash_roof_bounds.xy)) && all(lessThanEqual(p.xz,wash_roof_bounds.zw))){
    ground=wash_roof_height;
   }
   float water=1.-smoothstep(-.08,.16,ground);
   float h=p.y-max(ground,0.);
   vec2 offset=p.xz-wash_frame.xy;
   vec2 spread=wash_coordinate(offset-wash_lean*max(h,0.));
   float r=length(spread);
   vec2 drift=wash_advection*.44;
   float n=turbulence(vec3(p.x-drift.x,h-age*.94,p.z-drift.y));
   float gust=wash_gust(spread,age);
   float rim=wash_frame.z+.38*h+.53*sin(2.8*r-age*6.+n*4.)+1.24*(n-.5);
   float envelope=1.-smoothstep(.24,1.7,abs(r-rim));
   float top=mix(1.85,1.0,water)+gust*.67+n*.43;
   float layer=smoothstep(-.06,.16,h)*(1.-smoothstep(.18,top,h));
   float box_edge=1.-smoothstep(5.9,7.8,max(abs(offset.x),abs(offset.y)));
   density=wash_frame.w*envelope*layer*box_edge*mix(.34,.24,water);
   density*=smoothstep(.24,.72,n)*(.21+.79*gust);
   float forward_scatter=.71+.38*pow(max(0.,dot(dir,sky_sun.xyz)),3.);
   tint=mix(vec3(.78,.61,.43),vec3(.69,.86,.97),water)*forward_scatter*sky_light.rgb;
   vec3 ray=p-lamp;
   float along=dot(ray,axis);
   float cone=length(ray-axis*along)/max(.001,along);
   float beam=(1.-smoothstep(.19,.34,cone))*smoothstep(.0,.38,along)*(1.-smoothstep(4.8,7.,along));
   float scatter=beam*(.081+.8*density)*(.54+n)*smoothstep(-.04,.15,p.y);
   tint=(tint*density+vec3(1.9,1.66,1.18)*scatter)/max(.001,density+scatter);
   density+=scatter;
  }
  float opacity=1.-exp(-density*stride);
  color+=trans*opacity*tint;
  trans*=1.-opacity;
  if(trans<.025)break;
 }
 ALPHA=1.-trans;
 ALBEDO=color/max(.001,ALPHA);
}
