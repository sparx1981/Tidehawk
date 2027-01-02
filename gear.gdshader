shader_type spatial;
render_mode cull_disabled;
// Arms and guns in front of the eye. They have a field of view of their own, and lie nearer
// than anything else on screen so that no wall ever cuts into them.
#include "res://sky.gdshaderinc"
uniform sampler2D paint:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D surface:filter_linear_mipmap,repeat_disable;   // Shade, roughness, metal.
uniform sampler2D touch:filter_linear_mipmap_anisotropic,repeat_enable; // Weave and leather, tiled.
uniform float afloat=0.;          // 1 while swimming: the arms are where they really are, so water covers them.
uniform vec2 fine=vec2(62.,40.);  // Tiles of weave and of leather across the picture.
global uniform vec4 pilot_view;   // Scale of the picture across, how wet it is, how much daylight reaches the pilot, and the flash of a shot.

void vertex(){
 vec4 p=PROJECTION_MATRIX*(MODELVIEW_MATRIX*vec4(VERTEX,1.));
 p.xy*=pilot_view.x;
 p.z=mix(p.w,p.z,mix(.08,1.,step(.5,afloat)));
 POSITION=p;
}

void fragment(){
 vec3 tone=texture(paint,UV).rgb;
 vec3 s=texture(surface,UV).rgb;
 vec2 n=texture(relief,UV).xy;
 vec2 weave=texture(touch,UV*fine.x).rg-.5;
 vec2 hide=texture(touch,UV*fine.y).ba-.5;
 float cloth=COLOR.r;
 n+=weave*cloth*.55+hide*COLOR.g*.40;
 tone*=1.+(weave.x+weave.y)*.35*cloth;
 // Rain soaks cloth dark and runs off metal.
 float wet=pilot_view.y;
 float soak=max(cloth,COLOR.g*.6);
 tone*=1.-.38*wet*soak;
 // Steel and black coatings mirror a blue sky. Keep them neutral, and dark in hollows.
 float hollow=smoothstep(.08,.85,s.r);
 tone=mix(tone,tone*vec3(1.05,1.,.93)*mix(.22,1.,hollow),s.b);
 ALBEDO=tone;
 ROUGHNESS=mix(s.g,s.g*mix(.45,.72,soak),wet);
 METALLIC=s.b*.82;
 SPECULAR=mix(.5,.28,cloth)*mix(.25,1.,hollow);
 NORMAL_MAP=vec3(n,1.);
 AO=s.r;
 AO_LIGHT_AFFECT=.35;
 // What steel mirrors: half of it a sky without its colour, and little from the pilot's own side.
 vec3 off=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
 float grey=dot(mix(sky_low.rgb,sky_high.rgb,clamp(off.y*1.3,0.,1.)),vec3(.30,.56,.14))*mix(.34,1.,smoothstep(-.25,.15,off.y));
 RADIANCE=vec4(vec3(1.02,1.,.97)*grey*mix(.5,1.,hollow),.62);
 // The marks on the watch glow in the dark.
 EMISSION=vec3(.20,.62,.30)*(1.-COLOR.a)*mix(.55,.02,pilot_view.z);
 // The flame at the muzzle catches what faces forward, and the edges of the rest.
 if(pilot_view.w>0.){
  vec3 m=normalize(NORMAL);
  float ahead=clamp(-m.z*.8+.35+m.y*.25,0.,1.);
  float rim=pow(1.-clamp(dot(m,VIEW),0.,1.),2.);
  float near=clamp(-VERTEX.z*1.5,.15,1.);
  EMISSION+=(tone*.9+.05*hollow)*vec3(1.,.62,.26)*(ahead*.55+rim*.8)*near*near*pilot_view.w*mix(1.,.45,pilot_view.z);
 }
}
