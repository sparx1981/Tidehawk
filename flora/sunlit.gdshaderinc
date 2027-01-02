// Light on leaves, the same for a plant close by and for its picture far away.
// soft: 1 on leaves, 0 on wood.
vec3 leaf_light(vec3 n,vec3 l,vec3 v,float soft,vec3 color){
 float facing=dot(n,l);
 float wrap=max(0.,(facing+.38)/1.38);
 // Sunlight shines through the crown when you look towards the sun.
 float through=.20*max(0.,-facing)+.22*pow(max(dot(-l,v),0.),4.);
 return mix(vec3(max(0.,facing)),vec3(wrap)+through*vec3(1.15,1.2,.55),soft)/PI;
}

// Jacarandas bloom purple. In the rainforest whole groups of trees bloom in gold, scarlet or pink:
// those have .56 to .84 of their crown in flower.
vec3 petals_of(vec3 root,float share,vec3 purple){
 if(share<.56 || share>.84) return purple;
 float pick=fract(sin(dot(floor(root.xz/90.),vec2(41.7,17.3)))*4375.85);
 return pick<.45?vec3(.74,.46,.11):(pick<.68?vec3(.60,.16,.07):vec3(.62,.30,.37));
}
