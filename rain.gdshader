shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
#include "res://squall.gdshaderinc"

uniform vec3 rain_center;
uniform vec3 rain_box;
uniform vec3 streak_velocity;
uniform float rain_density;
varying float opacity;

void vertex(){
 vec4 seed=INSTANCE_CUSTOM;
 vec3 velocity=streak_velocity*mix(.76,1.24,seed.w);
 // Wrap the same world-aligned falling paths around the moving camera.
 vec3 relative=mod(seed.xyz*rain_box+velocity*squall_field.w-rain_center,rain_box)-rain_box*.5;
 vec3 drop=rain_center+relative;
 vec3 view_delta=drop-CAMERA_POSITION_WORLD;
 float distance_to_eye=length(view_delta);
 vec3 falling=normalize(velocity);
 vec3 right=normalize(cross(falling,view_delta)+vec3(.00001,0.,0.));
 vec2 strip=UV-vec2(.5);
 VERTEX=drop+right*strip.x*mix(.024,.065,seed.w)+falling*strip.y*mix(.36,1.10,seed.w);
 opacity=rain_density*mix(.12,.34,seed.y)*smoothstep(1.8,4.,distance_to_eye);
 opacity*=1.-smoothstep(15.,30.,distance_to_eye);
 opacity*=smoothstep(.08,.55,drop.y);
}

void fragment(){
 float core=1.-smoothstep(.07,.50,abs(UV.x-.5));
 float ends=smoothstep(0.,.24,UV.y)*(1.-smoothstep(.63,1.,UV.y));
 ALBEDO=vec3(.67,.78,.84)*(.16+.84*sky_light.rgb)*(1.+sky_mood.y);
 ALPHA=opacity*core*ends;
}
