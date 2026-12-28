// xy is the projected center, z the spreading radius, and w the strength.
uniform vec4 wash_frame = vec4(0.,0.,3.45,0.);
uniform vec2 wash_flow;
uniform vec2 wash_advection;

vec2 wash_coordinate(vec2 offset){
 // Compress the distance measured along the airflow to stretch the footprint.
 return offset-wash_flow*dot(wash_flow,offset)/(.85+dot(wash_flow,wash_flow));
}

float wash_gust(vec2 point,float time){
 float front=sin(dot(point,vec2(.93,.67))-time*2.4);
 float eddy=sin(dot(point,vec2(-.74,1.18))+time*1.43);
 return smoothstep(-.62,1.12,front+.66*eddy);
}
