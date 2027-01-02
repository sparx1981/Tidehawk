shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A ray of sun that falls through a gap in the trees. It lies along the sunlight and always
// turns its flat side to the camera. Dust and damp drift through it.
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
#include "res://sky.gdshaderinc"
uniform float power=0.;
uniform vec3 tint=vec3(1.);
uniform float reach=46.;
varying vec2 at;
varying float glow;
varying float seed;
void vertex(){
 vec3 foot=MODEL_MATRIX[3].xyz;
 float wide=length(MODEL_MATRIX[0].xyz);
 float tall=length(MODEL_MATRIX[1].xyz);
 vec3 p=foot+sky_sun.xyz*(VERTEX.y+.5)*tall;
 vec3 gap=CAMERA_POSITION_WORLD-p;
 p+=normalize(cross(sky_sun.xyz,gap)+vec3(.00001))*VERTEX.x*wide*(1.+.25*(VERTEX.y+.5));
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
 at=vec2(VERTEX.x*2.,VERTEX.y+.5);
 seed=fract(foot.x*.37+foot.z*.73);
 float away=distance(CAMERA_POSITION_WORLD,foot+sky_sun.xyz*min(tall*.3,4.));
 float toward=max(0.,dot(normalize(foot-CAMERA_POSITION_WORLD),normalize(sky_sun.xyz*vec3(1.,.4,1.))));
 glow=INSTANCE_CUSTOM.x*smoothstep(2.5,8.,away)*(1.-smoothstep(reach*.66,reach,away))*(.45+1.3*toward*toward);
}
void fragment(){
 float across=1.-abs(at.x);
 float body=across*across*(3.-2.*across);
 float ends=smoothstep(0.,.16,at.y)*(1.-smoothstep(.55,1.,at.y));
 float dust=textureLod(wear,vec2(at.x*.05+seed+TIME*.004,at.y*.22-TIME*.006),3.).a;
 float streak=textureLod(wear,vec2(at.x*.21+seed*3.,seed+TIME*.003),2.).a;
 float z=textureLod(depth,SCREEN_UV,0.).r;
 vec4 hit=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
 float soft=z>0.?clamp((-hit.z/hit.w-(1./FRAGCOORD.w))*.55,0.,1.):1.;
 ALBEDO=tint*power*glow*body*ends*(.55+.7*dust)*(.7+.5*streak)*soft;
}
