// Project a single drifting cloud field from the sun onto the coast and mist.
#include "res://squall.gdshaderinc"
float clear_sky(vec3 pos){
 vec2 high=pos.xz+sky_sun.xz*(22.-pos.y)/max(.1,sky_sun.y);
 // More cloud raises the threshold. A full overcast has no separate shadows.
 float more=sky_low.w-.42;
 float gaps=smoothstep(.31+more*.72,.72+more*.52,textureLod(wear,high*.019+sky_mood.w*.003,3.).a);
 gaps=mix(gaps,.55,max(smoothstep(.74,1.,sky_low.w),1.-smoothstep(.03,.19,sky_sun.y)));
 return gaps*(1.-.68*squall_strength(pos.xz));
}
