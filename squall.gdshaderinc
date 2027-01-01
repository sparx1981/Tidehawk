#include "res://sky.gdshaderinc"
// Center in world XZ, peak rainfall, and active flight time.
global uniform vec4 squall_field;

// The local squall, or the rain falling on the whole island if that is heavier.
float squall_strength(vec2 point){
 vec2 offset=(point-squall_field.xy)/vec2(520.,312.);
 return max(sky_mood.x,squall_field.z*(1.-smoothstep(.12,1.,dot(offset,offset))));
}
