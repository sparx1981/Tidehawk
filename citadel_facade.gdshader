shader_type spatial;

#include "res://sky.gdshaderinc"
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
instance uniform vec4 cladding : source_color=vec4(.58,.57,.54,1.);
varying vec3 wall_point;
varying vec3 face;
varying flat vec2 building;

void vertex(){
 wall_point=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 face=NORMAL;
 building=MODEL_MATRIX[3].xz;
}

void fragment(){
 vec2 meters=vec2(abs(face.z)>.5 ? wall_point.x : wall_point.z,wall_point.y);
 vec2 units=(meters+vec2(0.,.5))/vec2(2.0,3.05);
 vec2 cell=fract(units);
 vec2 opening=abs(cell-vec2(.5,.56));
 vec2 edge=max(fwidth(units),vec2(.003));
 vec2 inset=1.-smoothstep(vec2(.31,.28)-edge,vec2(.31,.28)+edge,opening);
 float wall=1.-step(.5,abs(face.y));
 float windows=inset.x*inset.y*wall*(1.-smoothstep(.14,.65,max(edge.x,edge.y)));
 float seam=wall*(1.-smoothstep(.01,.055,min(cell.y,1.-cell.y)));
 vec3 weather=texture(wear,meters*.087+building*.008).rgb;
 float seed=fract(sin(dot(floor(units)+floor(building*3.1),vec2(12.9898,78.233)))*43758.5453);
 float streak=texture(wear,meters*vec2(.31,.034)+building*.028).r;
 vec3 stone=cladding.rgb*(.63+weather.r*.24+streak*.13)*(1.-.18*seam);
 vec3 glass=mix(vec3(.028,.044,.055),vec3(.081,.126,.143),seed*.62+weather.r*.38);
 float interior=step(mix(.91,.52,sky_light.w),seed)*windows;
 ALBEDO=mix(stone,glass,windows)+interior*vec3(.081,.052,.026);
 ROUGHNESS=mix(.72+weather.g*.2,.22,windows);
 METALLIC=.21*windows;
 EMISSION=interior*mix(vec3(.10,.065,.032),vec3(1.25,.74,.30)*(.45+.9*fract(seed*37.)),sky_light.w);
}
