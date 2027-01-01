shader_type spatial;
render_mode cull_disabled,depth_draw_never;
// Streams, waterfalls and the spillways of the dam, from gorge.gd.
// UV: metres across, and the seconds water takes to get here. The pattern stretches where it is fast.
// COLOR: how white it is, distance from an edge, and 1 on the thin veil in front.
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform sampler2D swell : repeat_enable,filter_linear_mipmap;
#include "res://sky.gdshaderinc"
varying float along;
void vertex(){
 along=UV.y-TIME;
 // The falling sheet sways a little.
 float fall=COLOR.r;
 VERTEX+=NORMAL*fall*(.16*sin(UV.x*1.3+along*2.1)+.10*sin(UV.x*3.1-along*3.7));
}
void fragment(){
 float fall=COLOR.r;
 float gap=length(VERTEX);
 float calm=smoothstep(140.,620.,gap);       // Fine streaks blur into white from afar.
 vec2 q=vec2(UV.x,along);
 float broad=texture(wear,q*vec2(.083,.21)+COLOR.b*.37).a;
 float fine=texture(wear,q*vec2(.27,.55)+vec2(.19,COLOR.b*.61)).g;
 float thread=texture(wear,q*vec2(.71,.83)+.4).a;
 float torn=broad*.55+fine*.30+mix(thread,.5,calm)*.28;
 float white=smoothstep(.30,.72,torn+fall*.34-.12);
 float rim=smoothstep(0.,.55,COLOR.g+(fine-.5)*.55*fall);
 vec3 up=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
 // Clear water reflects the sky.
 vec2 ripple=texture(swell,q*vec2(.31,.42)).rg-.5;
 float glance=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),4.);
 vec3 clear_water=mix(vec3(.020,.072,.066),sky_low.rgb*.55,clamp(.10+.7*glance+ripple.x*.35,0.,1.)*(1.-fall));
 ALBEDO=mix(clear_water,vec3(.80,.88,.89),white);
 NORMAL=normalize(mix(NORMAL,up,.45)+vec3(ripple,0.)*.35);
 ROUGHNESS=mix(.12,.85,white);
 SPECULAR=mix(.4,.15,white);
 EMISSION=vec3(.80,.88,.89)*white*fall*.10*sky_light.rgb;
 float body=mix(.90,smoothstep(.20,.62,torn+.10),fall);
 ALPHA=clamp(mix(body,smoothstep(.48,.80,torn)*.75,COLOR.b),0.,1.)*rim;
}
