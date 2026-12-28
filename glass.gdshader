shader_type spatial;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
uniform sampler2D relief : hint_normal,repeat_enable,filter_linear_mipmap;
void fragment(){
 // Reflect the scene's filtered HDR environment in a dark inner canopy.
 vec4 marks=texture(wear,UV*vec2(2.3,1.3));
 float edge=pow(1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.),4.);
 float smudge=smoothstep(.55,.91,marks.a)*.14+marks.b*.24;
 ALBEDO=mix(vec3(.004,.014,.021),vec3(.105,.175,.19),edge)+smudge*.034;
 ROUGHNESS=.074+smudge;
 METALLIC=.18;
 SPECULAR=.87;
 CLEARCOAT=.68;
 CLEARCOAT_ROUGHNESS=.075;
 NORMAL_MAP=texture(relief,UV).rgb;
 NORMAL_MAP_DEPTH=.013;
}
