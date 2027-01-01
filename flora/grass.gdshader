shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://flora/air.gdshaderinc"
uniform vec4 shock; // World x and z of a blast, the radius of its front, strength.
uniform vec2 heart; // World x and z of the player, where the meadow is drawn.
uniform vec4 tyres; // World x and z of a vehicle, and the way it faces.
uniform vec4 pressed; // Half its width and length, the track left behind it, strength.
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 float fade=1.-smoothstep(33.,44.,distance(root.xz,heart));
 vec3 air=airflow(root,TIME);
 float ripple=sin(TIME*5.3+root.x*2.7+root.z+UV.x*12.);
 vec2 bend=air.xz*.67+vec2(.056,.027)*ripple;
 vec2 gap=root.xz-shock.xy;
 float front=(length(gap)-shock.z)*.55;
 bend+=gap/max(length(gap),.4)*shock.w*exp(-front*front)*1.7;
 float y=VERTEX.y;
 vec3 offset=vec3(bend.x,-min(.86,dot(bend,bend)*.59-air.y*.67),bend.y);
 vec3 tall=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 VERTEX+=transpose(mat3(MODEL_MATRIX))*offset*UV.y*y/max(tall.y,.001);
 vec2 over=root.xz-tyres.xy;
 float along=dot(over,tyres.zw);
 float aside=abs(dot(over,vec2(-tyres.w,tyres.z)));
 // Flat under the body, then slowly rising again in the track.
 float flat_grass=pressed.w*(1.-smoothstep(pressed.x,pressed.x+.35,aside))*(1.-smoothstep(pressed.y,pressed.y+.4,along))*smoothstep(-pressed.y-pressed.z,-pressed.y+.1,along);
 VERTEX*=fade*(1.-.84*flat_grass);
 vec3 leaf=COLOR.rgb*mix(vec3(.20,.245,.10),vec3(1.10,1.04,.76),UV.y)*(.92+.08*ripple);
 // Alpha 0 marks petals and seed heads, which carry their own color.
 COLOR.rgb=mix(INSTANCE_CUSTOM.rgb,leaf,COLOR.a);
 NORMAL=vec3(0.,1.,0.);
}
void fragment(){
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.89;
}
void light(){
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(.34+.66*abs(dot(NORMAL,LIGHT)))/PI;
}
