shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never;
// Glass of a gun sight. The red dot sits where the barrel points, far away, whatever the eye does.
global uniform vec4 pilot_view;
uniform float mark_on=1.;
varying vec3 ahead;
float dot_sq(vec2 v){ return v.x*v.x+v.y*v.y; }
void vertex(){
 ahead=normalize((MODELVIEW_MATRIX*vec4(0.,0.,-1.,0.)).xyz);
 vec4 p=PROJECTION_MATRIX*(MODELVIEW_MATRIX*vec4(VERTEX,1.));
 p.xy*=pilot_view.x;
 p.z=mix(p.w,p.z,.08);
 POSITION=p;
}
void fragment(){
 vec3 ray=vec3(VERTEX.xy,VERTEX.z);
 vec2 off=ray.xy/ray.z-ahead.xy/ahead.z;
 float size=.0034;
 float mark=mark_on*(1.-smoothstep(size*.55,size,length(off)));
 float halo=mark_on*.35*exp(-dot_sq(off)/(size*size*9.));
 ALBEDO=vec3(.05,.10,.13);
 ROUGHNESS=.05;
 METALLIC=0.;
 SPECULAR=.7;
 EMISSION=vec3(1.9,.10,.05)*(mark+halo);
 ALPHA=clamp(mix(.16,.05,mark_on)+mark+halo,0.,1.);
}
