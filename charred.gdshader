shader_type spatial;
render_mode cull_disabled;
// A burnt-out vehicle or machine: bare, sooty metal, and nothing left in the windows.
varying float gone;
varying vec3 spot;
void vertex(){
 gone=step(abs(COLOR.a-.3),.012); // Glass, as forge.gd marks it.
 VERTEX*=1.-gone;
 spot=VERTEX;
}
float lot(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float cloud(vec2 p){ vec2 i=floor(p); vec2 f=p-i; f*=f*(3.-2.*f); return mix(mix(lot(i),lot(i+vec2(1.,0.)),f.x),mix(lot(i+vec2(0.,1.)),lot(i+1.),f.x),f.y); }
void fragment(){
 vec2 q=vec2(spot.x+spot.z*.83,spot.y*1.2+spot.z*.31);
 float ash=cloud(q*2.3)*.6+cloud(q*7.)*.4;
 ALBEDO=mix(vec3(.010,.009,.008),vec3(.055,.030,.018),smoothstep(.55,.85,ash))+vec3(.05)*smoothstep(.80,.95,cloud(q*11.));
 ROUGHNESS=.96;
}
