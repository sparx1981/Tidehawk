shader_type spatial;
render_mode depth_draw_never;
uniform sampler2D mirror : filter_linear;
uniform sampler2D relief : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture,filter_nearest;
uniform sampler2D field : filter_linear,repeat_disable;
uniform vec2 field_center;
uniform vec2 aircraft;
const float pitch=1./96.;
vec2 field_uv(vec2 p){return ((p-field_center)/.57+48.5)*pitch;}
float height_at(vec2 uv){return textureLod(field,uv,0.).r;}
uniform vec2 velocity;
uniform vec2 wake[6];
uniform float power;
uniform float phase;
uniform float since_sample;
varying vec3 world;
void vertex(){
 // Concentrate mesh detail near the active wave field and spread the
 // outer vertices across the full coast. The anchor moves in whole cells.
 vec2 grid=VERTEX.xz/84.;
 VERTEX.xz=aircraft+grid*(26.+grid*grid*110.);
 vec2 p=VERTEX.xz;
 float d=length(p-aircraft+velocity*.095);
 // Small swells plus the depression and raised rim under the rotor disk.
 VERTEX.y=.038*sin(dot(p,vec2(.74,.42))-phase*1.35)+.021*sin(dot(p,vec2(.44,-1.18))+phase*1.88);
 VERTEX.y+=power*(.096*exp(-pow(abs(d-3.65),2.))-.157*exp(-d*d*.21));
 VERTEX.y+=height_at(field_uv(p));
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 p=world.xz;
 float t=phase;
 vec2 uv=p*vec2(.034,.067);
 vec3 a=texture(relief,uv+vec2(.012,.018)*t).rgb;
 vec3 b=texture(relief,uv.yx*2.8+vec2(.024,-.014)*t).rgb;
 vec2 slope=(a.xy-.5)*.51+(b.xy-.5)*.27;
 vec2 delta=p-aircraft+velocity*.095;
 float dist=length(delta);
 vec2 radial=delta/max(dist,.001);
 vec2 cell=field_uv(p);
 float h=height_at(cell);
 vec2 grad=vec2(height_at(cell-vec2(pitch,0.))-height_at(cell+vec2(pitch,0.)),
                height_at(cell-vec2(0.,pitch))-height_at(cell+vec2(0.,pitch)));
 slope+=grad*vec2(.85,-.85);
 float wash=0.;
 float froth=0.;
 if(dist<20.){
  float chop=texture(wear,p*.23-t*.04).a-.5;
  vec2 drift=vec2(.38,.2)*phase+radial*sin(phase*1.42)*.72;
  float eddy=textureLod(wear,(p-drift)*.11+velocity*.017,1.).a-.5;
  float r=dist+chop*.81+eddy*1.28;
  float pulse=r*7.2-phase*10.+sin(r*2.1-phase*3.);
  wash=power*exp(-abs(r-3.45)*.74);
  slope+=wash*(radial*(.24*sin(pulse)+.13*cos(pulse*1.55))+b.xy*.24-.12);
  froth=wash*(.17+.16*sin(pulse)+.13*sin(pulse*2.1)+.55*chop+.57*eddy);
  // Successive rotor positions leave spreading packets of short gravity waves.
  float moving=smoothstep(1.,8.,max(length(velocity),distance(wake[0],wake[5])));
  for(int i=0;i<6;i++){
   float age=float(i)*.18+since_sample;
   vec2 d=p-wake[i];
   float radius=length(d);
   float wave=radius-3.2-1.9*age+chop*.49;
   float packet=moving*max(0.,1.-age)*exp(-abs(wave)*1.85);
   slope+=packet*d/max(radius,.001)*.104*sin(6.*wave-phase*6.);
   froth+=packet*.13;
  }
 }
 float z=texture(depth,SCREEN_UV).r;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 z=z*2.-1.;
 #endif
 vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
 float column=max(0.,VERTEX.z-scene.z/scene.w);
 float grain=texture(wear,p*.19+slope*.08-t*.025).a;
 float band=column+grain*.36+sin(t*1.45+p.x*.9+p.y*.4)*.16;
 float foam=(1.-smoothstep(.1,.71,band))*smoothstep(.23,.69,grain);
 foam+=.54*exp(-abs(band-.84)*11.)*grain+max(0.,froth)*smoothstep(.17,.68,grain);
 float breaking=smoothstep(.061,.37,abs(h)+.46*length(grad));
 foam=clamp(foam+breaking*(.07+.65*grain)*smoothstep(.15,.54,grain),0.,.94);
 vec3 rippled=normalize(NORMAL+TANGENT*slope.x+BINORMAL*slope.y);
 float edge=pow(1.-clamp(dot(rippled,VIEW),0.,1.),5.);
 vec3 reflected=texture(mirror,vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+slope*.042).rgb;
 float deep=smoothstep(.5,5.8,column+grain*.48);
 vec3 water=mix(vec3(.008,.245,.202),vec3(.002,.031,.056),deep);
 ALBEDO=mix(water,vec3(.74,.87,.8),foam);
 NORMAL_MAP=vec3(.5+clamp(slope,vec2(-.45),vec2(.45)),.98);
 ROUGHNESS=.084+foam*.38+wash*.13;
 EMISSION=reflected*(.105+edge*.73)*(1.-foam)+water*.078;
 ALPHA=clamp(.22+.76*(1.-exp(-column*.63))+foam+edge,0.,1.);
}
