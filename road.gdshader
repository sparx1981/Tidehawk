shader_type spatial;
render_mode cull_disabled;
uniform sampler2D aggregate : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D relief : repeat_enable,filter_linear_mipmap;
uniform sampler2D orm : repeat_enable,filter_linear_mipmap;
uniform sampler2D turf : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
#include "res://squall.gdshaderinc"
varying vec3 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
 vec2 p=world.xz;
 vec2 uv=p*.49;
 vec4 grit=texture(grain,p*.91);
 vec4 patching=texture(grain,p*.088);
 vec3 packed_map=texture(orm,uv).rgb;
 float lip=abs(UV.x);
 float bridge=COLOR.g;
 // Coarse washouts and exposed aggregate interrupt the wheel-worn edge.
 float drift=(patching.a-.5)*.41+(grit.a-.5)*.46+(packed_map.g-.8)*.31;
 float edge=lip+drift*(1.-bridge);
 float paving=smoothstep(.19,.84,COLOR.r+(patching.r-.5)*.67)*(1.-smoothstep(.74,1.12,edge));
 float rut=1.-smoothstep(.035,.18,abs(lip-.43-(patching.g-.5)*.105));
 vec3 gravel=texture(aggregate,uv).rgb;
 vec3 color=mix(gravel*vec3(.79,.75,.64),gravel*vec3(.225,.265,.30),paving);
 color*=.52+.49*patching.a+.26*grit.r;
 color*=1.-rut*mix(.35,.12,paving);
 float rain=squall_strength(p);
 color*=1.-rain*(.19+.17*rut);
 float dash=1.-smoothstep(.19,.27,abs(fract(UV.y*.42)-.5));
 float stripe=(1.-smoothstep(.008,.024,lip))*dash+(1.-smoothstep(.012,.028,abs(lip-.83)));
 color=mix(color,vec3(.65,.60,.45),stripe*COLOR.b*paving*(.48+.35*grit.g));
 vec3 grass=texture(turf,p*.066).rgb*vec3(.45,.64,.54);
 float margin=smoothstep(.65+.15*paving,1.11,edge)*(1.-bridge);
 float dirt=smoothstep(.45,1.08,edge)*(1.-bridge);
 color=mix(color,gravel*vec3(.49,.36,.20),dirt*.68);
 color=mix(color,grass,margin);
 if(edge>1.16+grit.g*.20 && bridge<.5) discard;
 ALBEDO=color;
 AO=packed_map.r;
 ROUGHNESS=clamp(packed_map.g+.1-.21*paving-rain*(.24+.2*rut)+.08*margin,.24,.96);
 NORMAL_MAP=texture(relief,uv).rgb;
 NORMAL_MAP_DEPTH=.48;
}
