// xyz is the rotor hub in world space. Negative strength selects build 39.
global uniform vec4 rotor_air;
global uniform vec2 coastal_air;
vec3 airflow(vec3 p,float t){
 vec2 delta=p.xz-rotor_air.xz;
 float gap=rotor_air.y-p.y;
 float phase=dot(p.xz,vec2(.24,-.14));
 float gust=sin(phase-t*1.65)+.53*sin(dot(p.xz,vec2(.047,.115))-t*.87);
 vec2 drift=coastal_air*(.36+.4*gust)+vec2(.07,.12)*sin(phase*.68-t*2.32);
 float r=length(delta);
 float strength=max(rotor_air.w,0.)*smoothstep(-2.,1.,gap)*(1.-smoothstep(5.,30.,gap));
 strength*=1.-smoothstep(4.,13.+.25*max(gap,0.),r);
 strength*=.9+.1*sin(r*1.8-t*10.+phase);
 vec2 radial=delta/max(r,1.);
 vec2 blast=radial*1.34+vec2(-radial.y,radial.x)*.28;
 return vec3(drift.x+blast.x*strength,-strength*(1.12-.59*smoothstep(1.,9.,r)),drift.y+blast.y*strength);
}
// Inverse of a rotated, non-uniformly scaled instance basis.
vec3 local_air(mat3 b,vec3 d){
 return (transpose(b)*d)/max(vec3(.00001),vec3(dot(b[0],b[0]),dot(b[1],b[1]),dot(b[2],b[2])));
}
