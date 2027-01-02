shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// Ambient occlusion. Skylight reaches less into corners and under things that stand on the
// ground. Each point looks at the depth of its surroundings, closest first. Four neighbours look
// in different directions and share what they found, so there is no grain.
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform int taps=9;
uniform float power=1.;
uniform float reach=130.;
const float RADIUS=1.15;       // Metres.

vec3 spot(vec2 uv,mat4 back){
 float z=textureLod(depth,uv,0.).r;
 vec4 p=back*vec4(uv*2.-1.,z,1.);
 return p.xyz/p.w;
}
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
void fragment(){
 float z=textureLod(depth,SCREEN_UV,0.).r;
 float shade=0.;
 vec3 p=spot(SCREEN_UV,INV_PROJECTION_MATRIX);
 float away=-p.z;
 if(z>0. && away<reach){
  vec2 px=1./VIEWPORT_SIZE;
  // The flatter neighbour on each side tells how the surface lies.
  vec3 l=p-spot(SCREEN_UV-vec2(px.x,0.),INV_PROJECTION_MATRIX);
  vec3 r=spot(SCREEN_UV+vec2(px.x,0.),INV_PROJECTION_MATRIX)-p;
  vec3 u=p-spot(SCREEN_UV-vec2(0.,px.y),INV_PROJECTION_MATRIX);
  vec3 d=spot(SCREEN_UV+vec2(0.,px.y),INV_PROJECTION_MATRIX)-p;
  if(SCREEN_UV.x<px.x) l=r; else if(SCREEN_UV.x>1.-px.x) r=l;
  if(SCREEN_UV.y<px.y) u=d; else if(SCREEN_UV.y>1.-px.y) d=u;
  vec3 n=normalize(cross(abs(u.z)<abs(d.z)?u:d,abs(l.z)<abs(r.z)?l:r));
  if(dot(n,p)>0.) n=-n;
  vec2 disk=RADIUS*.5/away*vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]);
  disk*=min(1.,.16/disk.y);
  vec2 odd=mod(floor(FRAGCOORD.xy),2.);
  for(int i=0;i<taps;i++){
   float k=float(i)*4.+odd.x+odd.y*2.;
   float f=(k+1.4)/float(taps*4);
   float a=k*2.399963;
   vec2 off=vec2(cos(a),-sin(a))*disk*f;
   // Nothing is known past the edge of the picture, so look the other way there.
   vec2 at=SCREEN_UV+off;
   if(at.x<0. || at.x>1.) off.x=-off.x;
   if(at.y<0. || at.y>1.) off.y=-off.y;
   vec3 v=spot(SCREEN_UV+off,INV_PROJECTION_MATRIX)-p;
   float gap=dot(v,v);
   float fade=max(0.,1.-gap/(RADIUS*RADIUS*1.6));
   shade+=max(0.,dot(v,n)-.012-away*.0016)/(sqrt(gap)+.04)*fade;
  }
  shade/=float(taps);
 }
 // Across an edge the neighbours belong to something else.
 vec2 step_=mod(floor(FRAGCOORD.xy),2.)-.5;
 float near=.04+away*.012;
 float wide=dFdxFine(shade);
 if(abs(dFdxFine(away))<near) shade-=wide*step_.x;
 float high=dFdyFine(shade);
 if(abs(dFdyFine(away))<near) shade-=high*step_.y;
 shade=.80*(1.-exp(-shade*14.*power))*(1.-smoothstep(reach*.55,reach,away));
 // Multiplying would lose the bright end of the picture on phones, so cover it with dark instead.
 ALBEDO=vec3(.004,.007,.012);
 ALPHA=shade*.92;
}
