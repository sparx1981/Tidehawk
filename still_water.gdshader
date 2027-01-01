shader_type spatial;
render_mode depth_draw_opaque;
// The reservoir and the pools above the falls. COLOR.r is the depth in metres.
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform sampler2D swell : repeat_enable,filter_linear_mipmap;
#include "res://sky.gdshaderinc"
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=world.xz;
 float gap=length(world-CAMERA_POSITION_WORLD);
 float calm=smoothstep(60.,420.,gap);
 vec2 a=texture(swell,p*.061-vec2(.011,.017)*TIME).rg-.5;
 vec2 b=texture(swell,p.yx*.137+vec2(.019,-.013)*TIME).rg-.5;
 float gusts=texture(wear,p*.0085-vec2(.003,.002)*TIME).a;
 vec2 slope=(a*.20+b*.13)*mix(.35,1.,gusts)*mix(1.,.25,calm);
 vec3 facing=normalize(vec3(slope.x,1.,slope.y));
 vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
 vec3 bounce=reflect(-eye,facing);
 bounce.y=abs(bounce.y);
 float glance=.05+.85*pow(1.-clamp(dot(facing,eye),0.,1.),5.);
 vec3 mirror=mix(sky_low.rgb,sky_high.rgb,smoothstep(.02,.55,bounce.y));
 float toward=max(0.,dot(bounce,sky_sun.xyz));
 mirror+=sky_glow.rgb*(.5*pow(toward,24.)+6.*pow(toward,420.));
 float deep=smoothstep(.1,.9,COLOR.r);
 vec3 water=mix(vec3(.090,.105,.050),vec3(.010,.058,.056),deep);
 ALBEDO=water*.55;
 EMISSION=mirror*glance+water*.35*sky_light.rgb;
 NORMAL=normalize((VIEW_MATRIX*vec4(facing,0.)).xyz);
 ROUGHNESS=.2;
 SPECULAR=.2;
 float lap=texture(wear,p*.22+vec2(.02,.01)*TIME).a;
 ALPHA=smoothstep(.02,.34,COLOR.r+(lap-.5)*.12)*.97;
}
