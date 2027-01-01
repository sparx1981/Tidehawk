shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// The glow that hangs in the air around a lamp. Five looks at the depth of the scene tell how
// much of the lamp can be seen, so it fades when something passes in front.
uniform sampler2D depth : hint_depth_texture, filter_nearest;
#include "res://sky.gdshaderinc"
varying vec2 at;
varying vec3 tint;
void vertex(){
 vec3 lamp=MODEL_MATRIX[3].xyz;
 vec4 middle=VIEW_MATRIX*vec4(lamp,1.);
 float away=-middle.z;
 float reach=INSTANCE_CUSTOM.y;
 // Far lamps stay a few pixels wide and lose strength instead.
 float size=max(INSTANCE_CUSTOM.x,away*.011);
 float seen=0.;
 vec4 clip=PROJECTION_MATRIX*(middle+vec4(0.,0.,.35,0.));
 for(int i=0;i<5;i++){
  vec2 nudge=i==0?vec2(0.):vec2(i<3?1.:-1.,(i%2)==0?1.:-1.)*.004;
  vec2 uv=clip.xy/clip.w*.5+.5+nudge;
  seen+=clip.z/clip.w>=textureLod(depth,uv,0.).r?.2:0.;
 }
 if(away<.3) seen=0.;
 tint=COLOR.rgb*seen*(1.-smoothstep(reach*.6,reach,away))*smoothstep(.3,2.5,away)*min(1.,INSTANCE_CUSTOM.x/size*1.6);
 // Damp air spreads the light further.
 size*=1.+1.1*sky_high.w+.5*sky_mood.x;
 at=VERTEX.xy*2.;
 POSITION=PROJECTION_MATRIX*(middle+vec4(VERTEX.xy*2.*size*(seen>0.?1.:0.),0.,0.));
}
void fragment(){
 float r=length(at);
 float fade=max(0.,1.-r);
 ALBEDO=tint*(fade*fade*.30+pow(fade,7.)*1.5);
}
