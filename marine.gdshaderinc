// The sea, the lower sky and distant terrain converge on the same radiance.
vec3 marine_air(float elevation) {
 return mix(vec3(.14,.30,.40),vec3(.73,.89,.98),smoothstep(-.22,.015,elevation));
}
