shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Dust in a searchlight: brightest along its core and near the lamp.
uniform float power=1.;
void fragment(){
 float core=pow(abs(dot(normalize(NORMAL),VIEW)),2.2);
 float along=1.-UV.y*2.;
 float fade=pow(1.-clamp(UV.y*2.,0.,1.),1.3);
 ALBEDO=vec3(.72,.86,1.)*core*fade*power*.34;
}
