shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform sampler2D wear : repeat_enable;
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
void fragment(){
 float z=texture(depth,SCREEN_UV).r;
 vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
 vec3 ray=(INV_VIEW_MATRIX*vec4(view.xyz/view.w,0.)).xyz;
 float haze=0.;
 for(int i=0;i<8;i++){
  vec3 pos=CAMERA_POSITION_WORLD+ray*((float(i)+.5)/8.);
  float cloud=textureLod(wear,(pos.xz+vec2(pos.y*.8+TIME*.65,0.))*.017,2.).a;
  haze+=exp(-abs(pos.y-2.)*.26)*cloud*cloud;
 }
 ALBEDO=vec3(.94,.81,.65);
 ALPHA=min(.16,haze*length(ray)*.0017);
}
