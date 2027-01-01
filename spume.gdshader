shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
// Spray that drifts up from the foot of a waterfall. INSTANCE_CUSTOM: size, rate, start and strength.
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
#include "res://sky.gdshaderinc"
varying float fade;
varying float seed;
void vertex(){
 vec4 c=INSTANCE_CUSTOM;
 float age=fract(TIME*c.y+c.z);
 seed=c.z;
 vec3 from=MODEL_MATRIX[3].xyz;
 vec3 out_way=MODEL_MATRIX[2].xyz;       // The way the spray is thrown.
 vec3 at=from+out_way*age*(1.6-age*.6)+vec3(0.,c.x*(.16+.75*age-.35*age*age),0.);
 float wide=c.x*mix(.42,1.25,age);
 vec4 middle=VIEW_MATRIX*vec4(at,1.);
 float turn=c.z*40.+age*.9;
 vec2 corner=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*VERTEX.xy;
 middle.xy+=corner*wide;
 POSITION=PROJECTION_MATRIX*middle;
 // Puffs right in front of the eye would fill the screen.
 fade=c.w*smoothstep(0.,.16,age)*pow(1.-age,1.3)*smoothstep(3.,14.,-middle.z);
}
void fragment(){
 vec2 q=UV*2.-1.;
 float cloud=texture(wear,UV*.34+vec2(seed*3.1,seed*7.7)).a;
 float r=dot(q,q)+(cloud-.5)*.95;
 ALBEDO=vec3(.72,.80,.83)*sky_light.rgb*mix(.72,1.1,cloud);
 ALPHA=fade*(1.-smoothstep(.06,.95,r));
}
