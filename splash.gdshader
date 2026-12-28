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
 float fingers=.24*sin(11.*a+.8)+.16*cos(18.*a-1.)+.17*sin(7.*a);
 float radius=.19+lifetime*1.22+level*level*(.57+.38*fingers);
 VERTEX.xz=direction*radius;
 VERTEX.y=level*lift*(1.45+fingers)-.09;
 NORMAL=normalize(vec3(direction.x,-level*.56,direction.y));
 sheet=vec2(a*1.91,level);
 rim=level;
}
void fragment(){
 float noise=texture(wear,sheet*vec2(.29,.62)-vec2(0.,lifetime*.93)).a;
 float breakup=1.-smoothstep(.52,.95,rim*.57+lifetime*.71-noise*.44);
 float bubbles=smoothstep(.12,.73,noise+rim*.2);
 ALBEDO=mix(vec3(.055,.21,.24),vec3(.56,.81,.84),bubbles);
 ROUGHNESS=.18+.26*bubbles;
 ALPHA=breakup*(.41+.37*bubbles)*(1.-smoothstep(.62,1.,lifetime));
}
