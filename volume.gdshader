shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled, cull_back;

// World-aligned proxy boxes bound each integration. The camera always stays outside.
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform sampler2D terrain_height : filter_linear, repeat_disable;
uniform vec3 extent;
uniform vec3 origin;
uniform vec3 lamp;
uniform vec3 axis;
uniform vec2 velocity;
uniform float age;
uniform float power = 1.;
uniform bool smoke;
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
   vec2 plume=q.xz-vec2(.36,-.12)*h;
   float radius=.54+.24*h;
   vec3 flow=vec3(plume.x,h-age*1.82,plume.y);
   float billow=turbulence(flow*.71);
   float n=turbulence(flow*1.36+billow*.7);
   n=mix(n,billow,.46);
   float light_side=dot(plume,vec2(-.8,.6))/max(.54,radius);
   float exposure=clamp(.55+light_side*.33-1.3*(n-.46),.06,1.);
   plume+=vec2(sin(h*1.9-age*2.),cos(h*2.4-age))*.26;
   float radial=length(plume)/max(.25,radius)*(.74+.6*billow);
   radial+=.17*sin(4.3*h+age*1.7+billow*8.);
   float fade=(1.-smoothstep(8.,14.,age))*(1.-smoothstep(4.4,7.4,h));
   fade*=1.-smoothstep(age*3.2+.3,age*3.2+1.6,h);
   density=fade*smoothstep(-.2,.22,h)*max(0.,1.05-radial+n-.45)*(.22+3.85*n*n);
   float heat=exp(-max(h,0.)*1.84)*max(0.,1.-age*.16);
   tint=mix(vec3(.018,.022,.029),vec3(.33,.316,.296),exposure);
   tint*=.63+.37*smoothstep(.5,3.2,h);
   float flicker=.59+smoothstep(.29,.76,billow)*.63+.23*sin(age*17.+h*6.);
   tint+=vec3(3.3,.53,.037)*heat*flicker;
  } else {
   // The terrain lookup keeps a single wash volume continuous across a shoreline.
   float ground=textureLod(terrain_height,(p.xz/.57+140.5)/281.,0.).r*10.-8.;
   float water=1.-smoothstep(-.08,.16,ground);
   float h=p.y-max(ground,0.);
   vec2 displacement=q.xz+velocity*(.07+.057*max(h,0.));
   float r=length(displacement);
   float n=turbulence(vec3(displacement.x+age*1.1,h-age*1.42,displacement.y-age*.85));
   float ring=abs(r-3.5-.64*h+.53*sin(3.*r-age*7.+n*5.)+1.5*(n-.5));
   float curtain=(1.-smoothstep(.14,1.85,ring))*smoothstep(-.08,.17,h)*(1.-smoothstep(.16,1.66+n,h));
   density=power*curtain*smoothstep(.21,.81,n)*mix(.34,.26,water);
   tint=mix(vec3(.84,.56,.295),vec3(.69,.91,1.04),water);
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
