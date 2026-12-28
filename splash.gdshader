shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform float lifetime;
uniform sampler2D wear : repeat_enable;
varying float rim;
varying vec2 sheet;
void vertex(){
 vec2 direction=normalize(VERTEX.xz);
 float a=atan(direction.y,direction.x);
 float level=VERTEX.y+.5;
 float lift=4.*lifetime*(1.-lifetime);
 float fingers=.16*sin(9.*a+.8)+.09*cos(17.*a-1.)+.17*sin(5.*a);
 fingers+=.22*sin(3.*a+1.6*lifetime);
 float radius=.19+lifetime*1.22+level*level*(.57+.38*fingers);
 VERTEX.xz=direction*radius;
 VERTEX.y=level*lift*(1.45+fingers)-.09;
 NORMAL=normalize(vec3(direction.x,-level*.56,direction.y));
 sheet=vec2(UV.x,level);
 rim=level;
}
void fragment(){
 // The cylindrical UV seam wraps at whole texture periods. Thin sheets tear
 // near the tips before the denser water at the base falls back.
 float noise=texture(wear,sheet*vec2(3.,.54)-vec2(0.,lifetime*.69)).a;
 float lace=texture(wear,sheet*vec2(5.,1.27)+vec2(.28,-lifetime)).r;
 float breakup=smoothstep(.08,.53,noise*.68+lace*.45+.22-rim*rim*.44-lifetime*.36);
 float bubbles=smoothstep(.29,.83,noise+.19*rim);
 ALBEDO=mix(vec3(.047,.145,.183),vec3(.49,.71,.73),bubbles);
 ROUGHNESS=.17+.36*bubbles;
 ALPHA=breakup*(.28+.32*bubbles)*(1.-smoothstep(.51,1.,lifetime));
}
