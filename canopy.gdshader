shader_type spatial;
render_mode unshaded,blend_premul_alpha,depth_draw_never,cull_back;
// Cockpit glass. Straight on you see the crew through a light tint; at a glancing angle it mirrors the sky.
#include "res://sky.gdshaderinc"
uniform sampler2D wear:repeat_enable,filter_linear_mipmap;
#include "res://coast.gdshaderinc"
uniform vec4 tint:source_color=vec4(.10,.15,.15,.26); // How dark the glass is, and its color.
varying vec3 world;

void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }

void fragment(){
 vec3 n=normalize(NORMAL);
 float face=clamp(dot(n,VIEW),0.,1.);
 float mirror=.05+.95*pow(1.-face,4.2);
 vec3 off=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz);
 // Sky above, dark land below, with a soft edge between them.
 vec3 sky=mix(sky_low.rgb,sky_high.rgb,clamp(off.y*1.25,0.,1.));
 vec3 land=sky_low.rgb*vec3(.13,.16,.12);
 vec3 seen=mix(land,sky,smoothstep(-.10,.09,off.y));
 float open=clear_sky(world);
 float toward=max(0.,dot(off,sky_sun.xyz));
 vec3 sun=sky_glow.rgb*(5.*pow(toward,900.)+.55*pow(toward,60.))*open;
 // Smears and dust catch the light.
 vec4 marks=texture(wear,UV*vec2(.9,1.3));
 float dust=smoothstep(.45,.95,marks.a)*.05+marks.b*.06;
 vec3 day=sky_light.rgb*(.30+.70*open);
 float dark=mix(tint.a,1.,mirror*.62);
 ALBEDO=seen*mirror+sun+tint.rgb*tint.a*day*.55+dust*day*.28;
 ALPHA=clamp(dark+dust*.5,0.,1.);
 PREMUL_ALPHA_FACTOR=1.;
}
