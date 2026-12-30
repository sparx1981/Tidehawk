// Center in world XZ, peak rainfall, and active flight time.
global uniform vec4 squall_field;

float squall_strength(vec2 point){
 vec2 offset=(point-squall_field.xy)/vec2(520.,312.);
 return squall_field.z*(1.-smoothstep(.12,1.,dot(offset,offset)));
}
