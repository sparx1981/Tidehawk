shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sand_color : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D sand_normal : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D sand_orm : repeat_enable,filter_linear_mipmap;
uniform sampler2D grass_color : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grass_normal : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D grass_orm : repeat_enable,filter_linear_mipmap;
uniform vec3 rock_tint=vec3(1.);
uniform sampler2D rock_color : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D rock_normal : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D rock_orm : repeat_enable,filter_linear_mipmap;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform sampler2D shore_height : repeat_enable,filter_linear_mipmap;
uniform vec2 contact_origin;
uniform vec2 canopy_origin;
uniform sampler2D canopy_shade : filter_linear,repeat_disable;
uniform sampler2D contact : filter_linear,repeat_disable;
uniform sampler2D swell : repeat_enable,filter_linear_mipmap;
#include "res://coast.gdshaderinc"
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}

void rock_projection(vec2 uv, vec2 dx, vec2 dy, vec3 u, vec3 v, float weight,
                     inout vec3 color, inout vec2 properties, inout vec3 detail){
 if(weight>0.){
  color+=weight*textureGrad(rock_color,uv,dx,dy).rgb;
  properties+=weight*textureGrad(rock_orm,uv,dx,dy).rg;
  vec2 tilt=textureGrad(rock_normal,uv,dx,dy).rg*2.-1.;
  detail+=weight*(tilt.x*u+tilt.y*v);
 }
}

void fragment(){
 if(CAMERA_POSITION_WORLD.y<0. && world.y<0.)discard;
 vec2 p=world.xz;
 vec4 fine=texture(wear,p*.18);
 vec4 broad=texture(wear,p*.024);
 float h=world.y+.28*(fine.a-.5);
 float shore=h+(broad.a-.5)*.62;
 vec2 contact_uv=(p*10.+contact_origin)/vec2(textureSize(contact,0));
 vec2 canopy_uv=(p-canopy_origin)/400.;
 float shade=1.;
 float canopy_fade=1.-smoothstep(112.,157.,length(p-CAMERA_POSITION_WORLD.xz));
 if(all(greaterThanEqual(contact_uv,vec2(0.))) && all(lessThanEqual(contact_uv,vec2(1.)))) shade=texture(contact,contact_uv).r;
 float sunlight=.66+.34*clear_sky(world);
 vec2 s=p*.21;
 vec2 g=p*.066;
 // Sand occupies low points when the surfaces meet. Apply one weight to
 // color, roughness, occlusion and normals so material boundaries agree.
 // Beaches carry sand up to their dunes, whatever the height.
 float beach=clamp(1.-COLOR.g/max(COLOR.r,.001),0.,1.);
 beach=smoothstep(.22,.62,beach+(broad.a-.5)*.35+(fine.a-.5)*.22);
 shore=mix(shore,min(shore,.60),beach);
 float turf=smoothstep(.72,1.06,shore);
 vec2 sand_dx=dFdx(s);
 vec2 sand_dy=dFdy(s);
 vec2 turf_dx=dFdx(g);
 vec2 turf_dy=dFdy(g);
 if(shore>.72 && shore<1.06){
  float sand_height=textureGrad(shore_height,s,sand_dx,sand_dy).r;
  float grass_height=textureGrad(shore_height,g,turf_dx,turf_dy).g;
  float cover=clamp((shore-.72)/.34,0.,1.);
  float sand_score=(1.-cover)*mix(.45,1.55,sand_height);
  float grass_score=cover*mix(.45,1.55,grass_height);
  // Squared scores preserve crests while keeping thin boundaries filtered.
  turf=grass_score*grass_score/(sand_score*sand_score+grass_score*grass_score);
 }
 // Dry sand on a beach is paler, with wind ripples across it.
 float ripples=sin(dot(p,vec2(.83,.56))*5.2+broad.a*9.+fine.a*3.)*beach*(1.-smoothstep(30.,90.,length(CAMERA_POSITION_WORLD-world)));
 vec3 sandy=texture(sand_color,s).rgb*vec3(1.35,1.27,1.15);
 sandy=mix(sandy,sqrt(sandy)*vec3(.98,.86,.64),beach*.72)*(1.+.05*ripples);
 vec3 base=mix(sandy,texture(grass_color,g).rgb*vec3(.45,.64,.54),turf);
 vec2 properties=mix(texture(sand_orm,s).rg,texture(grass_orm,g).rg,turf);
 vec2 surface_normal=mix(texture(sand_normal,s).rg,texture(grass_normal,g).rg,turf);
 vec3 ground_normal=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 // Steeper slopes shed loose sand. Macro noise breaks up the rock boundary.
 float incline=length(ground_normal.xz)+.22*(fine.a-.5)+.10*(broad.a-.5);
 float outcrop=smoothstep(.31,.69,mix(broad.a,fine.a,.62));
 float loose_cover=mix(.42+.58*outcrop,1.,smoothstep(.43,.79,incline));
 float exposed=loose_cover*smoothstep(.19,.48,incline)*smoothstep(-2.2,-.35,world.y)*(1.-beach);
 vec3 rock_uv=world*.38;
 vec3 rock_dx=dFdx(rock_uv);
 vec3 rock_dy=dFdy(rock_uv);
 if(exposed>.001){
  // Omit projections nearly edge-on to the surface to save texture reads.
  vec3 weights=max(pow(abs(ground_normal),vec3(2.6))-.035,vec3(0.));
  weights/=dot(weights,vec3(1.));
  vec3 rock=vec3(0.);
  vec2 rock_properties=vec2(0.);
  vec3 detail=vec3(0.);
  rock_projection(rock_uv.zy,rock_dx.zy,rock_dy.zy,vec3(0.,0.,1.),vec3(0.,1.,0.),weights.x,rock,rock_properties,detail);
  rock_projection(rock_uv.xz,rock_dx.xz,rock_dy.xz,vec3(1.,0.,0.),vec3(0.,0.,1.),weights.y,rock,rock_properties,detail);
  rock_projection(rock_uv.xy,rock_dx.xy,rock_dy.xy,vec3(1.,0.,0.),vec3(0.,1.,0.),weights.z,rock,rock_properties,detail);
  // The sampled normal tilts share a world-space basis before blending.
  detail-=ground_normal*dot(detail,ground_normal);
  vec3 tilted=mat3(VIEW_MATRIX)*normalize(ground_normal+detail*.68);
  vec2 rock_normal_rg=.5+.5*vec2(dot(TANGENT,tilted),dot(BINORMAL,tilted));
  base=mix(base,rock*rock_tint*vec3(1.06,1.01,.91),exposed);
  properties=mix(properties,rock_properties,exposed);
  surface_normal=mix(surface_normal,rock_normal_rg,exposed);
 }
 float dry=smoothstep(.08,.49,h+.037*sin(p.x*2.+p.y+TIME*.8));
 // Cooler high-altitude rock and warmer, drier foothills break up the broad mainland.
 float province=(1.-smoothstep(-760.,-220.,p.y));
 float upland=smoothstep(72.,240.,world.y);
 vec3 dry_grass=mix(vec3(.91,1.12,.91),vec3(1.23,1.06,.76),broad.a);
 base*=mix(vec3(1.),mix(dry_grass,vec3(.80,.91,1.08),upland),province*.71);
 float gorge=1.-smoothstep(.56,1.18,length((p-vec2(-1560.,-1490.))/vec2(185.,160.)));
 base*=mix(vec3(1.),vec3(.74,.92,.71),gorge*.55);
 if(canopy_fade>0.) shade*=1.-textureLod(canopy_shade,canopy_uv,0.).a*canopy_fade;
 base*=shade*sunlight;
 base*=1.-.32*exp(-abs(h-.35)*14.)*fine.g;
 float wetting=squall_strength(p)*mix(.62,.95,1.-turf)*smoothstep(.12,.64,h);
 ALBEDO=base*mix(.56,1.,dry)*COLOR.r*(.76+.44*broad.a)*(1.-.28*wetting);
 AO=properties.r*COLOR.r*shade;
 ROUGHNESS=mix(mix(mix(.29,.38,exposed),properties.g,dry),.32,wetting*.56);
 NORMAL_MAP=vec3(surface_normal,1.);
 NORMAL_MAP_DEPTH=.83;
 // Intersect two scales of focused rays, then attenuate below the surface.
 vec2 uv=(p+sky_sun.xz*world.y*.68)*.14;
 float a=texture(swell,uv-vec2(.031,.052)*TIME).b;
 float b=texture(swell,uv.yx*1.87-vec2(.068,.019)*TIME).b;
 float beam=smoothstep(.24,.97,a*.77+b*.68);
 EMISSION=vec3(.09,.31,.23)*sky_sun.w*beam*sunlight*shade*smoothstep(-3.4,-.45,world.y)*(1.-smoothstep(-.25,.03,world.y));
}
