shader_type spatial;
render_mode depth_draw_never;
uniform sampler2D mirror : filter_linear;
uniform sampler2D relief : hint_normal,repeat_enable,filter_linear_mipmap;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 uv=world.xz*.076;
 vec3 n=texture(relief,uv+TIME*.017).rgb+texture(relief,uv.yx-TIME*.024).rgb-1.;
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 vec3 reflected=texture(mirror,vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+n.xy*.018).rgb;
 ALBEDO=vec3(.004,.088,.102)+n.x*.034;
 NORMAL_MAP=vec3(.5+n.xy*.14,1.);
 ROUGHNESS=.17;
 EMISSION=reflected*(.13+edge)+vec3(.002,.018,.024);
 ALPHA=.77+edge*.4;
}
