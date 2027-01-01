shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float progress;
void fragment(){
 float r=length(UV*2.-1.);
 float edge=smoothstep(.70,.93,r)*(1.-smoothstep(.93,1.,r));
 float glow=(1.-smoothstep(0.,.9,r))*pow(1.-progress,4.);
 ALBEDO=mix(vec3(1.,.62,.28),vec3(.95,.86,.74),progress);
 ALPHA=clamp(edge*.42*(1.-progress)+glow*.55,0.,1.);
}
