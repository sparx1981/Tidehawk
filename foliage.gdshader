shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wear : repeat_enable;
#include "res://coast.gdshaderinc"
#include "res://downwash.gdshaderinc"
#include "res://flora/air.gdshaderinc"
uniform vec2 wash_lean;
uniform float wash_time;
varying float thickness;
varying vec3 world;
void vertex(){
 vec3 pivot=MODEL_MATRIX[3].xyz;
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec2 d=p.xz-wash_frame.xy-wash_lean*p.y;
 vec2 footprint=wash_coordinate(d);
 float phase=dot(p.xz,vec2(.78,.36))-TIME*2.2;
 float tip=smoothstep(.04,2.55,length(VERTEX.xz));
 float rotor=wash_frame.w*(1.-smoothstep(wash_frame.z*.6,wash_frame.z+3.2,length(footprint)));
 rotor*=.47+.53*wash_gust(footprint,wash_time);
 float flutter=sin(phase*4.+TIME*16.)*.048;
 float gust=squall_strength(p.xz)*(.58+.42*sin(dot(p.xz,vec2(.055,.029))+squall_field.w*1.8));
 p.xz+=tip*(vec2(.093,.024)*sin(phase)+d/max(length(d),.1)*rotor*(.25+flutter));
 p.y+=tip*(.094*sin(phase+1.)+flutter*.48-rotor*(.38+flutter*2.));
 p.xz+=tip*gust*vec2(-.31,-.20);
 p.y-=tip*gust*.10;
 p+=tip*.61*airflow(p,TIME);
 world=p;
 VERTEX=transpose(mat3(MODEL_MATRIX))*(p-pivot)/dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz);
}
void fragment(){
 vec4 surface=texture(wear,UV*.81);
 thickness=clamp(.22+surface.a*.6+.14*abs(sin(UV.x*59.)),.2,1.);
 float rib=.79+.21*abs(sin(UV.y*72.+UV.x*39.));
 ALBEDO=vec3(.128,.16,.068)*surface.r*COLOR.rgb*rib*(.69+.31*clear_sky(world));
 ROUGHNESS=.41+surface.g*.42;
 AO=surface.r;
}
void light(){
 float ndl=dot(NORMAL,LIGHT);
 vec3 scatter=exp(-thickness*vec3(2.25,1.15,4.2))*max(-ndl,0.);
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(vec3(max(ndl,0.))+scatter)/PI;
 float shine=pow(max(dot(normalize(LIGHT+VIEW),NORMAL),0.),24.);
 SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*shine*.025;
}
