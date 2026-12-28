shader_type spatial;
render_mode depth_draw_never;
uniform sampler2D mirror : filter_linear;
uniform sampler2D relief : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture,filter_nearest;
uniform vec2 aircraft;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=world.xz;
 float t=TIME;
 vec2 uv=p*vec2(.034,.067);
 vec3 a=texture(relief,uv+vec2(.012,.018)*t).rgb;
 vec3 b=texture(relief,uv.yx*2.8+vec2(.024,-.014)*t).rgb;
 vec2 slope=(a.xy-.5)*.51+(b.xy-.5)*.27;
 vec2 delta=p-aircraft;
 float dist=length(delta);
 float wash=exp(-abs(dist-3.4)*.76);
 slope+=wash*normalize(delta+vec2(.001))*.13*sin(dist*8.-t*10.);
 vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,texture(depth,SCREEN_UV).r,1.);
 float column=max(0.,VERTEX.z-scene.z/scene.w);
 float grain=texture(wear,p*.19+slope*.08-t*.025).a;
 float band=column+grain*.36+sin(t*1.45+p.x*.9+p.y*.4)*.16;
 float foam=(1.-smoothstep(.1,.71,band))*smoothstep(.23,.69,grain);
 foam+=.54*exp(-abs(band-.84)*11.)*grain+wash*.32*smoothstep(.51,.88,grain);
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
 vec3 reflected=texture(mirror,vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+slope*.078).rgb;
 float deep=smoothstep(.5,5.8,column+grain*.48);
 vec3 water=mix(vec3(.008,.245,.202),vec3(.002,.031,.056),deep);
 ALBEDO=mix(water,vec3(.74,.87,.8),foam);
 NORMAL_MAP=vec3(.5+slope,.98);
 ROUGHNESS=.115+foam*.35;
 EMISSION=reflected*(.072+edge*.8)+water*.13;
 ALPHA=clamp(.22+.76*(1.-exp(-column*.63))+foam+edge,0.,1.);
}
