shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene : hint_screen_texture,filter_linear,repeat_disable;
uniform vec2 view_extent;
uniform int source_count;
uniform vec4 sources[4];
uniform vec4 tips[4];
uniform float phase;

void fragment(){
 vec2 pixel=SCREEN_UV*view_extent;
 vec2 displacement=vec2(0.);
 float coverage=0.;
 for(int i=0;i<4;i++){
  if(i>=source_count) break;
  vec4 source=sources[i];
  vec4 tip=tips[i];
  vec2 axis=tip.xy-source.xy;
  vec2 relative=pixel-source.xy;
  float along=dot(relative,axis)/max(dot(axis,axis),1.);
  float width=mix(source.z,tip.z,clamp(along,0.,1.));
  float across=length(relative-axis*along)/max(width,.5);
  float envelope=(1.-smoothstep(.22,1.,across))
                *smoothstep(0.,.23,along)*(1.-smoothstep(.55,1.,along));
  vec2 air=relative*.18;
  vec2 flutter=vec2(sin(air.x*.45+air.y*1.6-phase*11.8+sin(air.x+phase*3.9)),
                    cos(air.x*1.16-air.y*.71+phase*9.7+sin(air.y-phase*4.3)));
  displacement+=flutter*envelope*source.w;
  coverage+=envelope;
 }
 if(coverage<.006) discard;
 vec2 uv=SCREEN_UV+clamp(displacement,vec2(-7.),vec2(7.))/view_extent;
 COLOR=vec4(texture(scene,uv).rgb,1.);
}
