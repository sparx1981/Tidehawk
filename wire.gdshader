shader_type spatial;
render_mode cull_disabled,depth_draw_never;
// Cables. NORMAL is the way the cable runs and UV.x the side. Never thinner than a pixel, only fainter.
varying float faint;
void vertex(){
 vec4 here=MODELVIEW_MATRIX*vec4(VERTEX,1.);
 vec3 way=(MODELVIEW_MATRIX*vec4(NORMAL,0.)).xyz;
 vec3 side=normalize(cross(way,here.xyz)+vec3(.00001));
 float pixel=max(.01,-here.z)*2./(PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y);
 float wide=max(.032,pixel*1.1);
 faint=clamp(.034/wide,.22,1.)*(1.-smoothstep(420.,700.,-here.z));
 here.xyz+=side*UV.x*wide;
 POSITION=PROJECTION_MATRIX*here;
 NORMAL=vec3(0.,1.,0.);
}
void fragment(){
 ALBEDO=vec3(.012,.014,.016);
 ROUGHNESS=.8;
 ALPHA=faint;
}
