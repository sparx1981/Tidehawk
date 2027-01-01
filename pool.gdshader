shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The round of light a street lamp throws on the ground.
#include "res://sky.gdshaderinc"
varying vec2 at;
varying vec3 tint;
void vertex(){
 at=VERTEX.xz*2.;
 tint=COLOR.rgb*(1.-smoothstep(170.,230.,distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz)));
}
void fragment(){
 float fade=max(0.,1.-dot(at,at));
 ALBEDO=tint*fade*fade;
}
