shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
varying vec2 disk;
void vertex(){disk=VERTEX.xz;}
void fragment(){
 float radius=length(disk);
 float lag=mod(atan(disk.y,disk.x),1.5707963);
 float smear=1.-smoothstep(0.,.88,lag);
 ALBEDO=mix(vec3(.012,.018,.021),vec3(.93,.56,.06),step(.468,radius));
 ALPHA=(.035+.29*smear)*smoothstep(.034,.13,radius)*(1.-smoothstep(.488,.5,radius));
}
