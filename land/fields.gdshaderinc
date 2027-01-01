// Fields of the red farmland. land/soil.gd holds the same numbers.
const mat2 PLOUGH=mat2(vec2(.9397,.3420),vec2(-.3420,.9397));
const vec2 FIELD=vec2(118.,74.);
// How far a point is in a crop, how much its row is green, how ripe it is, and the shade of the furrow.
vec4 furrows(vec2 p,float gap,float fine){
 vec2 q=p*PLOUGH;
 vec2 cell=floor(q/FIELD);
 vec2 inside=q-cell*FIELD;
 vec4 plan=texelFetch(field_plan,ivec2(mod(cell,64.)),0);
 if(plan.r<.1) return vec4(0.);
 float rim=min(min(inside.x,FIELD.x-inside.x),min(inside.y,FIELD.y-inside.y))+(fine-.5)*3.;
 float crop=smoothstep(4.2,5.4,rim);
 float soft=smoothstep(70.,260.,gap);
 float row=.5+.5*cos(inside.y*6.2831853/1.85);
 float green=mix(smoothstep(.42,.72,row+(fine-.5)*.5),.52,soft);
 green=plan.r>.6?green*plan.g:0.;
 return vec4(crop,green,plan.b,mix(1.-row,.4,soft));
}
