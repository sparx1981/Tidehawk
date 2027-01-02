shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_back,specular_disabled;
// Old paint on a wall: one of sixteen pictures. It comes off in flakes with the plaster under it, rain
// washes it down, the sun takes its color, and damp walls grow mould where dry ones gather dust.
uniform sampler2D sheet : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
instance uniform vec4 which=vec4(0.,0.,.2,.5);  // Column, row, age, how wet the place is.
varying vec3 place;
varying vec2 spot;
void vertex(){
 place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 spot=UV;
 UV=(UV*vec2(.992,.984)+vec2(.004,.008)+which.xy)*.25;
}
void fragment(){
 vec4 paint=texture(sheet,UV);
 vec2 at=vec2(place.x+place.z,place.y);
 // The alpha of wear.png is soft noise round one half.
 float broad=texture(wear,at*.17+.21).a;
 float rough=texture(wear,at*.61).a*.55+texture(wear,at*2.3+.37).a*.45;
 // Flakes come off in groups, more of them near the ground.
 float age=.235+.45*which.z+.30*(broad-.5)+.05*smoothstep(.55,1.,spot.y);
 float flakes=smoothstep(age-.035,age+.035,rough);
 // Rain runs down in narrow lanes.
 float runs=texture(wear,vec2(at.x*1.9,at.y*.07)).a*.6+texture(wear,vec2(at.x*5.3+.4,at.y*.13)).a*.4;
 float washed=smoothstep(.50,.72,runs);
 vec3 tone=mix(paint.rgb,vec3(dot(paint.rgb,vec3(.3,.6,.1))),.04+.25*which.z);
 // Grime from the ground up, and in the lanes of the rain.
 vec3 dirt=mix(vec3(.30,.25,.18),vec3(.09,.12,.06),which.w);
 float grime=clamp(.02+.16*smoothstep(.5,1.,spot.y)+(.10+.24*which.w)*washed,0.,.45);
 tone=mix(tone,dirt,grime);
 // Sun bleaches the dry side of the island.
 tone=mix(tone,tone*.85+.06,(1.-which.w)*.5*smoothstep(.4,.7,broad));
 ALBEDO=tone*.84;
 ALPHA=min(paint.a*1.22,1.)*flakes*(1.-.26*washed)*.95;
 ROUGHNESS=.92;
}
