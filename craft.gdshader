shader_type spatial;
// The helicopters, painted in tools/aero. Skin comes in neutral grey and takes its color from the paint job.
// Vertex color: red where the paint job goes, green where it glows, blue where it flashes.
#include "res://sky.gdshaderinc"
uniform sampler2D tones:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D surface:filter_linear_mipmap,repeat_disable;   // Shade, roughness, metal.
uniform sampler2D wear:repeat_enable,filter_linear_mipmap;
#include "res://coast.gdshaderinc"
#include "res://livery.gdshaderinc"
// Paint from the factory: two tones, how much of the second there is, and the belly with its height.
uniform vec3 first:source_color=vec3(.27,.29,.20);
uniform vec3 second:source_color=vec3(.22,.24,.17);
uniform vec3 belly:source_color=vec3(.24,.26,.19);
uniform vec3 pattern=vec3(0.,.55,-9.); // Share of the second tone, patches per metre, height of the belly.
global uniform vec4 pilot_view;
varying vec3 local;
varying vec3 world;

void vertex(){
 local=VERTEX;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

vec3 coat(vec3 p){
 if(livery>0&&livery!=4) return livery_color(p);
 vec3 c=first;
 if(livery==4) c=livery_color(p);
 else{
  vec2 q=vec2(p.z,p.y*1.1-abs(p.x)*.8)*pattern.y;
  float n=blotch(q+blotch(q*2.3)*.9+3.1);
  c=mix(c,second,smoothstep(1.-pattern.x-.02,1.-pattern.x+.02,n));
  c=mix(c,belly,1.-smoothstep(-.03,.03,p.y-pattern.z+.05*sin(p.z*2.1)));
 }
 return livery==4?shark_face(p,c):c;
}

void fragment(){
 vec3 tone=texture(tones,UV).rgb;
 vec3 s=texture(surface,UV).rgb;
 float skin=COLOR.r*(1.-s.b);
 if(COLOR.r>.5) tone=mix(tone,tone*2.*coat(local),skin);
 float sky=clear_sky(world);
 float wet=clamp(sky_mood.x,0.,1.)*COLOR.r;
 ALBEDO=tone*(.76+.24*sky)*(1.-.22*wet);
 ROUGHNESS=mix(s.g,s.g*.55,wet);
 METALLIC=s.b*.9;
 SPECULAR=.5*mix(.3,1.,s.r);
 NORMAL_MAP=texture(relief,UV).rgb;
 AO=s.r;
 AO_LIGHT_AFFECT=.30;
 // Lamps by night and day, and a red beacon that flashes.
 float beat=mix(1.,.12+1.6*pow(max(0.,sin(TIME*4.4+local.z)),9.),COLOR.b);
 EMISSION=tone*COLOR.g*beat*mix(1.7,.75,sky_sun.w);
}
