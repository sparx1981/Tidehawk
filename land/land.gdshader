shader_type spatial;
render_mode cull_disabled;
// The ground of the whole island. Each landscape has its own grass, soil and rock,
// set in land/soil.gd and laid out by the region map. See tools/flora/regions.py.
uniform sampler2DArray soil_color : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2DArray soil_bump : repeat_enable,filter_linear_mipmap;   // Slope, roughness and shade.
// Stones in earth, from the roads: colour with height, and slope with roughness and shade. Layer 3.
uniform sampler2DArray pebbles : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2DArray pebble_bump : repeat_enable,filter_linear_mipmap;
// How much of the bare ground of each landscape is strewn with stones.
const float STONY[7]=float[](.16,0.,.10,.50,.14,.56,.20);
uniform sampler2D regions_a : filter_linear,repeat_disable;
uniform sampler2D regions_b : filter_linear,repeat_disable;              // Alpha: how much trees cover.
uniform sampler2D field_plan : filter_nearest,repeat_enable;
uniform vec2 region_origin;
uniform float region_cell=20.;
uniform vec4 layers[7];       // Texture of the grass and the soil, and their sizes in the world.
uniform vec3 turf_fresh[7];
uniform vec3 turf_faded[7];
uniform vec4 soils[7];        // Color, and share of bare soil.
uniform vec4 rocks[7];        // Color, and texture of the cliffs.
uniform vec3 crowns[7];       // Forests too far away to draw as trees.
uniform vec2 forest_limit=vec2(680.,800.);
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform vec2 contact_origin;
uniform sampler2D contact : filter_linear,repeat_disable;
uniform vec2 canopy_origin;
uniform float canopy_span=256.;
uniform sampler2D canopy_shade : filter_linear,repeat_disable;
uniform float shadow_reach=0.;     // Real shadows end here. The painted shade is softer inside.
uniform sampler2D swell : repeat_enable,filter_linear_mipmap;
// Ground beyond the tiles around the player: a tile folds away once the fine one stands.
uniform bool distant=false;
uniform sampler2D standing : filter_nearest,repeat_disable;
// The two walled bases closest to the player: middle, heading, and how far the road is.
uniform vec4 yards[2];
#include "res://coast.gdshaderinc"
#include "res://land/fields.gdshaderinc"
#include "res://depth.gdshaderinc"
varying vec3 world;
void vertex(){
 if(distant){
  // Sit a little low, so roads and fine ground always show above.
  VERTEX.y-=smoothstep(1.,8.,VERTEX.y)*2.2;
  if(texelFetch(standing,ivec2(UV2),0).r>.5) VERTEX=vec3(0.,-60.,0.);
 }
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// One texture layer. A larger copy takes over with distance, which hides the repeats.
vec4 skin(float layer,vec2 uv,vec2 dx,vec2 dy,float away){
 vec4 near=away<1.?textureGrad(soil_color,vec3(uv,layer),dx,dy):vec4(0.);
 if(away<=0.) return near;
 return mix(near,textureGrad(soil_color,vec3(uv.yx*.137+.31,layer),dx.yx*.137,dy.yx*.137),away*.85);
}

// Boots and tires wear the grass off inside a base and along its track.
float trodden(vec2 p,float fine,float broad){
 float worn=0.;
 for(int i=0;i<2;i++){
  vec2 q=p-yards[i].xy;
  if(yards[i].w<=0. || dot(q,q)>9200.) continue;
  float c=cos(yards[i].z);
  float s=sin(yards[i].z);
  q=vec2(q.x*c-q.y*s,q.x*s+q.y*c);
  float edge=(fine-.5)*3.2+(broad-.5)*4.;
  vec2 over=abs(q)-vec2(12.4,10.4);
  float inside=1.-smoothstep(-2.6,2.2,max(over.x,over.y)+edge);
  float along=clamp((q.y-10.)/max(yards[i].w-10.,1.),0.,1.);
  float side=abs(q.x-mix(-2.,0.,along));
  float lane=(1.-smoothstep(.45,1.1,abs(side-.9)+edge*.16))*step(9.,q.y)*step(q.y,yards[i].w);
  worn=max(worn,max(inside*(.72+.5*(broad-.5)),lane*.8));
 }
 return worn;
}

struct Ground { vec3 color; vec2 slope; float rough; float deep; float bare; };


Ground lay(int r,vec2 p,vec2 dx,vec2 dy,float away,float fine,float broad,float steep,vec4 crop,float worn){
 vec4 kind=layers[r];
 vec4 turf=skin(kind.x,p/kind.z,dx/kind.z,dy/kind.z,away);
 vec4 soil=skin(kind.y,p/kind.w,dx/kind.w,dy/kind.w,away);
 float bare=(fine-.5)*.75+(broad-.5)*1.15+soils[r].a-.5+steep*(r==2?.35:.8)+(soil.a-turf.a)*.38+worn*1.15;
 float m=smoothstep(-.13,.13,bare);
 vec3 tone=mix(turf_fresh[r],turf_faded[r],smoothstep(.22,.78,broad*.6+fine*.4));
 // Fields of red earth with rows of crops.
 if(r==2){
  m=mix(m,1.-crop.y,crop.x);
  tone=mix(tone,mix(vec3(.062,.118,.022),vec3(.17,.155,.045),crop.z),crop.x);
 }
 Ground g;
 g.bare=m;
 g.color=mix(turf.rgb*tone,soil.rgb*soils[r].rgb,m)*5.;
 if(r==2) g.color*=1.-.34*crop.w*crop.x;
 g.slope=vec2(0.); g.rough=.92; g.deep=1.;
 if(away<1.){
  vec4 a=textureGrad(soil_bump,vec3(p/kind.z,kind.x),dx/kind.z,dy/kind.z);
  vec4 b=textureGrad(soil_bump,vec3(p/kind.w,kind.y),dx/kind.w,dy/kind.w);
  vec4 n=mix(a,b,m);
  g.slope=(n.rg*2.-1.)*(1.-away);
  g.rough=mix(n.b,.92,away);
  g.deep=mix(n.a,1.,away);
 }
 return g;
}

void fragment(){
 if(CAMERA_POSITION_WORLD.y<0. && world.y<0.) discard;
 vec2 p=world.xz;
 vec2 dx=dFdx(p);
 vec2 dy=dFdy(p);
 float gap=length(world-CAMERA_POSITION_WORLD);
 float away=smoothstep(26.,120.,gap);
 vec4 fine=texture(wear,p*.18);
 vec4 broad=texture(wear,p*.024);
 vec4 wide=texture(wear,p*.0043);
 fine=mix(fine,broad,away*.6);
 float h=world.y+.28*(fine.a-.5);
 vec3 up=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 float incline=length(up.xz);

 // ---- Which landscape ----
 vec2 drift=(broad.rg-.5)*46.+(fine.rg-.5)*9.;
 vec2 map_uv=((p+drift-region_origin)/region_cell+.5)/vec2(textureSize(regions_a,0));
 vec4 wa=textureLod(regions_a,map_uv,0.);
 vec4 wb=textureLod(regions_b,map_uv,0.);
 float shares[7]={wa.r,wa.g,wa.b,wa.a,wb.r,wb.g,wb.b};
 int first=0;
 int second=0;
 float most=-1.;
 float next=-1.;
 for(int i=0;i<7;i++){
  if(shares[i]>most){second=first; next=most; first=i; most=shares[i];}
  else if(shares[i]>next){second=i; next=shares[i];}
 }
 float mixing=.5*(1.-smoothstep(.5,.66,most/max(most+next,.001)+(fine.a-.5)*.14));
 float cover=textureLod(regions_b,((p-region_origin)/region_cell+.5)/vec2(textureSize(regions_b,0)),0.).a;

 // ---- Grass and soil ----
 vec4 crop=vec4(0.);
 if(shares[2]>.3 && incline<.22 && world.y>6.) crop=furrows(p,gap,fine.a)*vec4(smoothstep(.3,.62,shares[2])*(1.-smoothstep(.12,.2,incline)),1.,1.,1.);
 float steep=smoothstep(.16,.42,incline);
 float tone=mix(broad.a,wide.a,.35);
 float worn=trodden(p,fine.a,broad.a);
 crop.x*=1.-worn;
 // How far the view and the sunlight move sideways for each metre into the ground.
 vec3 view_way=(CAMERA_POSITION_WORLD-world)/gap;
 vec3 slide=up-view_way/max(dot(view_way,up),.10);
 vec3 climb=sky_sun.xyz/max(dot(sky_sun.xyz,up),.18)-up;
 float near=depth_left(gap);
 Ground g=lay(first,p,dx,dy,away,fine.a,tone,steep,crop,worn);
 if(mixing>.01){
  Ground o=lay(second,p,dx,dy,away,fine.a,tone,steep,crop,worn);
  g.color=mix(g.color,o.color,mixing);
  g.slope=mix(g.slope,o.slope,mixing);
  g.rough=mix(g.rough,o.rough,mixing);
  g.deep=mix(g.deep,o.deep,mixing);
  g.bare=mix(g.bare,o.bare,mixing);
 }

 // ---- Loose stones on bare dry ground and below rocks: they stand up and keep the sun off each other ----
 float strewn=mix(STONY[first],STONY[second],mixing);
 if(strewn>0. && gap<70. && g.bare>.02){
  strewn=smoothstep(.42,.60,strewn+(broad.g-.5)*.9+(fine.b-.5)*.35+steep*.30+worn*.12)*g.bare*(1.-smoothstep(38.,70.,gap));
  if(strewn>.01){
   vec2 q=p/2.3;
   vec2 qx=dx/2.3;
   vec2 qy=dy/2.3;
   float hidden=0.;
   if(near>0.){
    float lod=depth_lod(qx,qy,1024.);
    vec3 seen=sink(pebbles,3.,q,lod,slide.xz*.045*near/2.3);
    q=seen.xy;
    hidden=sink_shade(pebbles,3.,seen,lod,climb.xz*.045*near/2.3)*sun_edge();
   }
   vec4 lot=textureGrad(pebbles,vec3(q,3.),qx,qy);
   vec4 n=textureGrad(pebble_bump,vec3(q,3.),qx,qy);
   // The earth between the stones keeps its own colour, and the edge of a patch runs between them.
   strewn=smoothstep(.25,.6,strewn+(lot.a-.5)*.6);
   vec3 earth=mix(soils[first].rgb,soils[second].rgb,mixing);
   vec3 stone=lot.rgb*mix(earth*1.25,vec3(dot(earth,vec3(.33)))*1.55,smoothstep(.45,.8,lot.a))*vec3(3.15,3.,2.78);
   g.color=mix(g.color,stone*(1.-.55*hidden),strewn);
   g.slope=mix(g.slope,(n.rg*2.-1.)*1.2,strewn);
   g.rough=mix(g.rough,n.b,strewn);
   g.deep=mix(g.deep,n.a,strewn);
  }
 }

 // ---- Sand by the water. Less green than red in the vertex color marks a beach. ----
 float beach=clamp(1.-COLOR.g/max(COLOR.r,.001),0.,1.);
 beach=smoothstep(.22,.62,beach+(broad.a-.5)*.35+(fine.a-.5)*.22);
 float line=mix(1.,1.9,shares[0]);
 float shore=mix(h+(broad.a-.5)*.9,min(h,.5),beach);
 float turf=smoothstep(line*.72,line*1.16,shore);
 if(turf<1.){
  vec4 grain=skin(0.,p/4.7,dx/4.7,dy/4.7,away);
  turf=smoothstep(.34,.66,turf+(g.deep-.5)*.12-(grain.a-.5)*.5*(1.-abs(turf*2.-1.)));
  // Dry sand is paler, with wind ripples across it.
  float ripples=sin(dot(p,vec2(.83,.56))*5.2+broad.a*9.+fine.a*3.)*beach*(1.-smoothstep(30.,90.,gap));
  vec3 sandy=grain.rgb*5.*mix(vec3(.34,.275,.175),vec3(.56,.47,.325),beach*.75)*(1.+.05*ripples);
  // Mud takes the place of sand in the deltas.
  sandy*=mix(vec3(1.),vec3(.42,.42,.40),smoothstep(.3,.7,shares[1])*(1.-beach));
  g.color=mix(sandy,g.color,turf);
  if(away<1.){
   vec4 n=textureGrad(soil_bump,vec3(p/4.7,0.),dx/4.7,dy/4.7);
   g.slope=mix((n.rg*2.-1.)*(1.-away),g.slope,turf);
   g.rough=mix(n.b,g.rough,turf);
   g.deep=mix(n.a,g.deep,turf);
  }
 }
 vec2 surface=g.slope;

 // ---- Cliffs ----
 float jag=incline+.20*(fine.a-.5)+.14*(broad.a-.5);
 float exposed=smoothstep(.40,.60,jag)*smoothstep(-2.2,-.35,world.y)*(1.-beach);
 // Low rocks line the shore below the grass.
 exposed=max(exposed,smoothstep(.16,.34,jag)*(1.-smoothstep(1.2,3.4,h))*smoothstep(-2.2,-.35,world.y)*(1.-beach));
 if(exposed>.004){
  vec3 weights=max(pow(abs(up),vec3(3.))-.06,vec3(0.));
  weights/=dot(weights,vec3(1.));
  vec4 look=mix(rocks[first],rocks[second],mixing);
  float layer=rocks[first].a;
  float size=layer>9.5?5.4:6.6;
  vec3 at=world/size;
  vec3 ax=dFdx(at);
  vec3 ay=dFdy(at);
  // Ledges of a cliff stand out a hand or two, seen on its broadest side.
  float ledges=depth_left(gap*.42)*(layer>9.5?.24:.13)*smoothstep(.1,.6,exposed);
  float hidden=0.;
  float close=1.-smoothstep(9.,30.,gap);
  float grit=1.;
  vec3 tilt=vec3(0.);
  if(ledges>.002){
   vec3 lean=slide*ledges/size;
   vec3 rays=climb*ledges/size;
   float lod=depth_lod(ax.xy+ax.zz,ay.xy+ay.zz,1024.);
   vec3 seen;
   if(weights.y>max(weights.x,weights.z)){ seen=sink(soil_color,layer,at.xz,lod,lean.xz); hidden=sink_shade(soil_color,layer,seen,lod,rays.xz); }
   else if(weights.x>weights.z){ seen=sink(soil_color,layer,at.zy*vec2(1.,-1.),lod,lean.zy*vec2(1.,-1.)); hidden=sink_shade(soil_color,layer,seen,lod,rays.zy*vec2(1.,-1.)); }
   else { seen=sink(soil_color,layer,at.xy*vec2(1.,-1.),lod,lean.xy*vec2(1.,-1.)); hidden=sink_shade(soil_color,layer,seen,lod,rays.xy*vec2(1.,-1.)); }
   at+=lean*seen.z;
   hidden*=sun_edge()*smoothstep(0.,.1,dot(sky_sun.xyz,up));
  }
  vec3 rock=vec3(0.);
  vec2 body=vec2(0.);
  // Up close the same rock again, much finer, or it would look like a blurred picture.
  if(close>0.){
   vec3 to=at*4.3+vec3(.37);
   vec3 tx=ax*4.3;
   vec3 ty=ay*4.3;
   if(weights.y>max(weights.x,weights.z)){ grit=textureGrad(soil_color,vec3(to.xz,layer),tx.xz,ty.xz).g; vec2 n=textureGrad(soil_bump,vec3(to.xz,layer),tx.xz,ty.xz).rg*2.-1.; tilt=vec3(n.x,0.,n.y); }
   else if(weights.x>weights.z){ grit=textureGrad(soil_color,vec3(to.zy*vec2(1.,-1.),layer),tx.zy,ty.zy).g; vec2 n=textureGrad(soil_bump,vec3(to.zy*vec2(1.,-1.),layer),tx.zy,ty.zy).rg*2.-1.; tilt=vec3(0.,n.y,n.x); }
   else { grit=textureGrad(soil_color,vec3(to.xy*vec2(1.,-1.),layer),tx.xy,ty.xy).g; vec2 n=textureGrad(soil_bump,vec3(to.xy*vec2(1.,-1.),layer),tx.xy,ty.xy).rg*2.-1.; tilt=vec3(n.x,n.y,0.); }
   grit=mix(1.,clamp(grit*5.,.3,1.9),close*.75);
   tilt*=close*.9;
  }
  if(weights.x>0.){
   rock+=weights.x*skin(layer,at.zy*vec2(1.,-1.),ax.zy,ay.zy,away).rgb;
   if(away<1.){vec4 n=textureGrad(soil_bump,vec3(at.zy*vec2(1.,-1.),layer),ax.zy,ay.zy); body+=weights.x*n.ba; tilt+=weights.x*vec3(0.,n.g*2.-1.,n.r*2.-1.);}
  }
  if(weights.y>0.){
   rock+=weights.y*skin(layer,at.xz,ax.xz,ay.xz,away).rgb;
   if(away<1.){vec4 n=textureGrad(soil_bump,vec3(at.xz,layer),ax.xz,ay.xz); body+=weights.y*n.ba; tilt+=weights.y*vec3(n.r*2.-1.,0.,n.g*2.-1.);}
  }
  if(weights.z>0.){
   rock+=weights.z*skin(layer,at.xy*vec2(1.,-1.),ax.xy,ay.xy,away).rgb;
   if(away<1.){vec4 n=textureGrad(soil_bump,vec3(at.xy*vec2(1.,-1.),layer),ax.xy,ay.xy); body+=weights.z*n.ba; tilt+=weights.z*vec3(n.r*2.-1.,n.g*2.-1.,0.);}
  }
  // Layers of stone run level across the cliffs. Water leaves dark streaks.
  float bands=textureLod(wear,vec2(world.y*.021+wide.a*.5,.37),2.).a*.6+textureLod(wear,vec2(world.y*.088+broad.a*.09,.71),1.).a*.4;
  float streaks=textureLod(wear,vec2(dot(p,vec2(.11,.083)),world.y*.008),1.).a;
  rock*=5.*look.rgb*mix(.60,1.30,smoothstep(.3,.7,bands))*mix(.84,1.06,smoothstep(.25,.6,streaks))*(1.-.5*hidden)*grit;
  // Grass and moss hold on to the ledges.
  float ledge=smoothstep(.55,.85,up.y+(fine.a-.5)*.5)*(1.-smoothstep(.5,.9,exposed));
  rock=mix(rock,g.color,ledge*.6);
  g.color=mix(g.color,rock,exposed);
  if(away<1.){
   tilt-=up*dot(tilt,up);
   vec3 tilted=mat3(VIEW_MATRIX)*normalize(up+tilt*.8*(1.-away));
   surface=mix(surface,vec2(dot(TANGENT,tilted),dot(BINORMAL,tilted)),exposed);
   g.rough=mix(g.rough,mix(body.x,.9,away),exposed);
   g.deep=mix(g.deep,mix(body.y,1.,away),exposed);
  }
 }

 // ---- Forests ----
 float flat_gap=length(p-CAMERA_POSITION_WORLD.xz);
 float shade=1.;
 float stamped=1.-smoothstep(92.,122.,flat_gap);
 if(stamped>0.) shade=mix(1.,1.-textureLod(canopy_shade,(p-canopy_origin)/canopy_span,0.).a,stamped);
 shade*=1.-.42*cover*(1.-stamped);
 shade=mix(shade,1.,.58*(1.-smoothstep(shadow_reach*.7,shadow_reach*.95+.01,gap)));
 // Past the last trees the ground takes the color and the lumps of the crowns.
 float crowned=cover*smoothstep(forest_limit.x,forest_limit.y,gap)*(1.-exposed*.6);
 if(crowned>.01){
  vec3 leafy=mix(crowns[first],crowns[second],mixing);
  float lumps=textureLod(wear,p*.031,0.).a*.55+textureLod(wear,p*.083,0.).a*.45;
  g.color=mix(g.color,leafy*mix(.45,1.5,smoothstep(.3,.7,lumps)),min(1.,crowned*1.25));
  shade=mix(shade,1.,min(1.,crowned*1.25));
 }

 vec2 contact_uv=(p*10.+contact_origin)/vec2(textureSize(contact,0));
 if(all(greaterThanEqual(contact_uv,vec2(0.))) && all(lessThanEqual(contact_uv,vec2(1.)))) shade*=texture(contact,contact_uv).r;
 float sunlight=.66+.34*clear_sky(world);
 float dry=smoothstep(.08,.49,h+.037*sin(p.x*2.+p.y+TIME*.8));
 float wetting=squall_strength(p)*mix(.62,.95,1.-turf)*smoothstep(.12,.64,h);
 vec3 base=g.color*shade*sunlight;
 base*=1.-.32*exp(-abs(h-.35)*14.)*fine.g;
 ALBEDO=base*mix(.56,1.,dry)*COLOR.r*(.80+.40*wide.a)*(1.-.28*wetting);
 AO=g.deep*COLOR.r*shade;
 ROUGHNESS=mix(mix(.34,g.rough,dry),.32,wetting*.56);
 SPECULAR=.32;
 NORMAL_MAP=vec3(surface*.5+.5,1.);
 NORMAL_MAP_DEPTH=.9;
 // Intersect two scales of focused rays, then attenuate below the surface.
 vec2 uv=(p+sky_sun.xz*world.y*.68)*.14;
 if(world.y<.03){
  float a=texture(swell,uv-vec2(.031,.052)*TIME).b;
  float b=texture(swell,uv.yx*1.87-vec2(.068,.019)*TIME).b;
  float beam=smoothstep(.24,.97,a*.77+b*.68);
  EMISSION=vec3(.09,.31,.23)*sky_sun.w*beam*sunlight*shade*smoothstep(-3.4,-.45,world.y)*(1.-smoothstep(-.25,.03,world.y));
 }
}
