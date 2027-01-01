shader_type canvas_item;
render_mode unshaded;
// Motion blur. The rim of the picture streaks along the way the world moves past the camera.
// The middle, where you aim, stays sharp.
uniform sampler2D scene : hint_screen_texture,filter_linear,repeat_disable;
uniform vec3 course;          // Camera speed: right, up, ahead, against top speed.
uniform vec2 spread;          // Tangent of half the view, across and up.
uniform float power=.03;      // Longest streak, as a share of the picture.
uniform int taps=7;

void fragment(){
 vec2 at=vec2(SCREEN_UV.x*2.-1.,1.-SCREEN_UV.y*2.);
 float rim=smoothstep(.42,1.12,length(at*vec2(.86,.92)));
 if(rim<.01) discard;
 vec2 flow=at*course.z-course.xy/spread*.55;
 float size=length(flow);
 flow*=min(1.,1./max(size,.0001))*power*rim;
 flow.y=-flow.y;
 float shift=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))))-.5;
 vec3 sum=vec3(0.);
 for(int i=0;i<taps;i++) sum+=textureLod(scene,SCREEN_UV+flow*((float(i)+shift+.5)/float(taps)-.5),0.).rgb;
 COLOR=vec4(sum/float(taps),1.);
}
