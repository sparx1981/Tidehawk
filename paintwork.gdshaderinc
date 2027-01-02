// What the alpha of a vertex colour covers: 0 a lit lens, .25 glass, .5 cloth and rubber,
// .6 the printed band of a tyre, 1 painted metal.
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
// The lettering round a tyre, half a turn of it. Its place comes in UV.
uniform sampler2D tyre_print : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;

// Softened edges, where paint rubs off.
float turned(vec3 normal,vec3 view_point){
 vec3 flat_normal=normalize(cross(dFdx(view_point),dFdy(view_point)));
 return smoothstep(.02,.16,1.-abs(dot(normalize(normal),flat_normal)));
}

void paintwork(vec2 uv,vec4 ink,vec3 normal,vec3 view_point,out vec3 albedo,out float rough,out float metal,out vec3 glow){
 vec3 grime=texture(wear,uv*.37).rgb;
 vec3 fine=texture(wear,uv*2.3+vec2(.31,.17)).rgb;
 float lamp=step(ink.a,.12);
 float pane=step(abs(ink.a-.25),.12);
 float soft=step(abs(ink.a-.5),.12);
 float steel=step(.63,ink.a);
 albedo=ink.rgb*mix(mix(.70,1.16,grime.g),1.,lamp);
 // Cloth is mottled and dull.
 albedo=mix(albedo,ink.rgb*mix(.62,1.22,smoothstep(.30,.70,fine.g*.65+grime.r*.35)),soft);
 // Cream letters, rubbed and dusty like the tyre itself.
 if(abs(ink.a-.6)<.03){
  float letter=smoothstep(.30,.62,texture(tyre_print,uv).r);
  albedo=mix(albedo,vec3(.70,.67,.58)*mix(.55,1.05,fine.g)*mix(.75,1.,grime.r),letter*mix(.80,.96,grime.g));
 }
 // Where a softened edge turns, paint has rubbed down to lighter metal.
 float edge=turned(normal,view_point)*steel;
 float chipped=edge*smoothstep(.34,.62,fine.r*.6+grime.g*.4);
 albedo=mix(albedo,albedo*1.25+vec3(.055,.050,.042),chipped*.75);
 rough=mix(.60+.32*grime.r,.4,lamp);
 rough=mix(rough,.90,soft);
 rough=mix(rough,.10+.12*grime.r,pane);
 metal=steel*mix(.16,.42,chipped);
 glow=ink.rgb*lamp;
}
