// Project a single drifting cloud field from the sun onto the coast and mist.
#include "res://squall.gdshaderinc"
uniform vec3 to_sun;
float clear_sky(vec3 pos){
 vec2 high=pos.xz+to_sun.xz*(22.-pos.y)/max(.1,to_sun.y);
 return smoothstep(.31,.72,textureLod(wear,high*.019+TIME*.003,3.).a)*(1.-.68*squall_strength(pos.xz));
}
