// R = normalized Subcraft height, G = perceptual roughness, B = binder tint.
// Detail RG is OpenGL Y+, B is signed luminance biased by 0.5.
uniform sampler2D macro_map : repeat_enable,filter_linear_mipmap;
uniform sampler2D detail_map : repeat_enable,filter_linear_mipmap;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 world;
varying vec3 face;

float height_mix(float amount, float from_h, float to_h) {
 vec2 score=vec2(1.-amount,amount)*(.26+vec2(from_h,to_h));
 score/=max(max(score.x,score.y),.0001);
 score*=score;
 score*=score;
 return score.y/max(score.x+score.y,.0001);
}

vec3 projection(vec3 n) {
 vec3 w=abs(n);
 w*=w;
 w*=w;
 return w/max(dot(w,vec3(1.)),.001);
}

vec3 sample_bank(sampler2D tex,vec3 p,vec3 w) {
 vec3 top_sample=texture(tex,p.xz).rgb;
 if(w.y>.985) return top_sample;
 return top_sample*w.y+texture(tex,p.zy).rgb*w.x+texture(tex,p.xy).rgb*w.z;
}

// One trial lookup, corrected by its height. Fade near grazing angles and at distance.
vec3 relief_position(vec3 p,vec3 eye,vec3 n,vec3 w,float scale) {
 float fade=1.-smoothstep(16.,42.,length(eye));
 if(fade<=0. || w.y<.985) return p;
 vec3 view=normalize(eye);
 float incidence=abs(dot(n,view));
 vec2 step_uv=-view.xz*scale*fade*smoothstep(.07,.28,incidence)/max(.32,incidence);
 float initial=texture(macro_map,p.xz).r-.5;
 float trial=texture(macro_map,p.xz+step_uv*initial).r-.5;
 p.xz+=step_uv*mix(initial,trial,.55);
 return p;
}

// Rotated octaves avoid locking the aggregate to a repeating road tile.
vec3 weather(vec2 p) {
 mat2 turn=mat2(vec2(.8,.6),vec2(-.6,.8));
 vec3 a=texture(grain,p*.026).rag;
 vec3 b=texture(grain,turn*p*.119).rag;
 vec3 c=texture(grain,p*.79).rag;
 return a*.50+b*.32+c*.18;
}

// Project the tangent perturbation into the world frame. Chunk tangents
// and road yaw never rotate the grain under a stationary light.
vec3 road_normal(vec3 normal,vec3 w,vec2 xy,float power) {
 vec3 bump=vec3(xy.x,0.,-xy.y)*w.y+vec3(0.,-xy.y,xy.x)*w.x+vec3(xy.x,-xy.y,0.)*w.z;
 return normalize(normal+(bump-normal*dot(bump,normal))*power);
}
