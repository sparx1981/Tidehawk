// Stones and bricks that really stand out. The view is followed down into a scanned height (the
// alpha of a sheet) until it meets a stone, so near stones hide what lies behind them. From there
// a few steps toward the sun find the small shadows. Needs sky.gdshaderinc for the sun.
global uniform float surface_depth;  // 0 flat, 1 a few steps, 2 many steps and small shadows.

const float DEPTH_NEAR=9.;
const float DEPTH_FAR=24.;           // Flat from here on, and free.

float depth_left(float away){ return step(.5,surface_depth)*(1.-smoothstep(DEPTH_NEAR,DEPTH_FAR,away)); }

// The level of detail for the heights, for a sheet of this many pixels.
float depth_lod(vec2 dx,vec2 dy,float pixels){ return max(0.,.5*log2(max(length(dx)*length(dy),1e-12))+log2(pixels)); }

// p counts repeats of the sheet. lean is how far the view moves over it between the top of the
// stones and the bottom of the joints. Gives the place that is seen, and how deep it lies (0 to 1).
vec3 sink(sampler2DArray sheet,float layer,vec2 p,float lod,vec2 lean){
 float steps=surface_depth>1.5?mix(7.,22.,clamp(length(lean)*9.,0.,1.)):6.;
 float pace=1./steps;
 float at=0.;
 float before=1.-textureLod(sheet,vec3(p,layer),lod).a;
 float low=before;
 for(int k=0;k<22;k++){
  if(at>=low || at>=1.) break;
  before=low-at;
  at+=pace;
  low=1.-textureLod(sheet,vec3(p+lean*at,layer),lod).a;
 }
 // Between the last two looks the surface runs straight.
 if(at>0.) at-=pace*clamp((at-low)/max(at-low+before,.0001),0.,1.);
 return vec3(p+lean*at,at);
}

// How much of the sun the stones around this place keep off it. toward is how far the light
// moves over the sheet on its way up from the bottom of the joints.
float sink_shade(sampler2DArray sheet,float layer,vec3 seen,float lod,vec2 toward){
 if(surface_depth<1.5 || seen.z<.04) return 0.;
 float dark=0.;
 for(float k=1.;k<6.;k+=1.){
  float up=seen.z*k/6.;
  float stone=textureLod(sheet,vec3(seen.xy+toward*up,layer),lod).a;
  dark=max(dark,(stone-1.+seen.z-up)*(1.-k/9.));
 }
 return smoothstep(.02,.20,dark);
}

// How strongly the sun draws those shadows, and the way to it over level ground for each metre up.
float sun_edge(){ return smoothstep(.06,.5,sky_sun.w)*(1.-.75*sky_low.w)*smoothstep(.02,.12,sky_sun.y); }
