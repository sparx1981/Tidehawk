shader_type spatial;
uniform sampler2D slab_color : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D slab_normal : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D slab_orm : repeat_enable,filter_linear_mipmap;
uniform sampler2D wear : repeat_enable;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec2 p=local.xz*6.;
 float r=length(p);
 float a=atan(p.y,p.x);
 vec4 w=texture(wear,p*.32);
 vec2 uv=p*.17;
 vec3 base=texture(slab_color,uv).rgb*2.2;
 vec3 orm=texture(slab_orm,uv).rgb;
 float chip=smoothstep(.14,.6,w.a-.34*w.b);
 float stripe=1.-smoothstep(.08,.105,abs(r-2.42));
 stripe+=step(2.76,r)*step(.0,sin(a*32.+r*5.));
 float letter=max(step(abs(abs(p.x)-.69),.16)*step(abs(p.y),1.24),step(abs(p.x),.69)*step(abs(p.y),.16));
 base=mix(base,vec3(.9,.46,.059),stripe*chip);
 base=mix(base,vec3(.77,.76,.66),letter*chip);
 vec2 seam=abs(fract(p*.49+.5)-.5);
 ALBEDO=base*(.68+.32*smoothstep(.0,.011,min(seam.x,seam.y)))*mix(.56,1.,smoothstep(.2,.5,local.y));
 NORMAL_MAP=texture(slab_normal,uv).rgb;
 AO=orm.r;
 ROUGHNESS=orm.g;
}
