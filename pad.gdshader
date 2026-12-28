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
 vec4 fine=texture(wear,p*1.23);
 vec2 uv=p*.17;
 vec3 base=texture(slab_color,uv).rgb*2.2;
 vec3 orm=texture(slab_orm,uv).rgb;
 float chip=smoothstep(.15,.61,w.a-.36*w.b+.19*(fine.a-.5));
 float stripe=1.-smoothstep(.08,.105,abs(r-2.42));
 stripe+=step(2.76,r)*step(.0,sin(a*32.+r*5.));
 float letter=max(step(abs(abs(p.x)-.69),.16)*step(abs(p.y),1.24),step(abs(p.x),.69)*step(abs(p.y),.16));
 // Exposed aggregate, rubbed-off paint and rubber in the touchdown area.
 float landing=1.-smoothstep(.35,1.82,r);
 float track_width=abs(abs(p.x+.06*sin(p.y*2.3))-.67);
 float rubber=(1.-smoothstep(.032,.19,track_width))*landing*smoothstep(.29,.74,fine.a);
 float surface_dirt=smoothstep(.43,.79,w.a)*(.35+.65*smoothstep(1.4,2.9,r));
 base*=1.-.31*surface_dirt;
 base=mix(base,vec3(.87,.53,.13),stripe*chip);
 base=mix(base,vec3(.75,.73,.64),letter*chip);
 base=mix(base,vec3(.045,.046,.044),rubber*.65);
 vec2 seam=abs(fract(p*.49+.5)-.5);
 ALBEDO=base*(.68+.32*smoothstep(.0,.011,min(seam.x,seam.y)))*mix(.56,1.,smoothstep(.2,.5,local.y));
 NORMAL_MAP=texture(slab_normal,uv).rgb;
 AO=orm.r;
 ROUGHNESS=clamp(orm.g+.16*surface_dirt-.17*rubber,.33,.96);
}
