// Light on leaves, the same for a plant close by and for its picture far away.
// soft: 1 on leaves, 0 on wood.
vec3 leaf_light(vec3 n,vec3 l,vec3 v,float soft,vec3 color){
 float facing=dot(n,l);
 float wrap=max(0.,(facing+.38)/1.38);
 // Sunlight shines through the crown when you look towards the sun.
 float through=.20*max(0.,-facing)+.22*pow(max(dot(-l,v),0.),4.);
 return mix(vec3(max(0.,facing)),vec3(wrap)+through*vec3(1.15,1.2,.55),soft)/PI;
}
