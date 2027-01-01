shader_type spatial;
render_mode cull_disabled;
uniform sampler2D aggregate : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D relief : repeat_enable,filter_linear_mipmap;
uniform sampler2D orm : repeat_enable,filter_linear_mipmap;
uniform sampler2D turf : source_color,repeat_enable,filter_linear_mipmap;
#include "res://road_surface.gdshaderinc"
#include "res://squall.gdshaderinc"
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
 vec3 n=normalize(face);
 if(n.y<0.) n=-n;
 vec3 w=projection(n);
 vec2 p=world.xz;
 vec3 noise=weather(p);
 vec4 grit=texture(grain,p*.91);
 vec3 uv=relief_position(world*.49,CAMERA_POSITION_WORLD-world,n,w,.007);
 vec3 info=sample_bank(macro_map,uv,w);
 vec3 packed_map=sample_bank(orm,uv,w);
 vec3 detail=sample_bank(detail_map,uv*3.81,w);
 vec3 gravel=sample_bank(aggregate,uv,w);
 float lip=abs(UV.x);
 float bridge=COLOR.g;
 // UV2.x clears wheel tracks and the centre line inside a junction. UV2.y is
 // the distance to the mouth of the next one, and COLOR.a how it is painted.
 float crossing=smoothstep(.2,.8,UV2.x);
 float boundary=bridge;
 float edge=lip+((noise.y-.5)*.83+(grit.a-.5)*.37+(info.r-.5)*.27)*(1.-boundary);
 float seal=COLOR.r;
 float paving=smoothstep(.19,.84,seal+(noise.x-.5)*.55)*(1.-smoothstep(.79,1.06,edge)*(1.-boundary));
 float chips=height_mix(paving,1.-info.r,info.r);
 // Shared steering wander plus independent wear on each wheel.
 float along=UV.y;
 float shift=.085*sin(along*.53)+.048*sin(along*1.31+.7)+(noise.x-.5)*.24;
 float axle=.417+.039*sin(along*.32+.8);
 float track=abs(UV.x-shift)-axle;
 float radius=.072+.064*noise.y+.022*sin(along*1.86+sign(UV.x));
 float intensity=smoothstep(.27,.66,noise.y+.132*sin(along*.85+UV.x*3.));
 float print_dist=abs(track)+.056*(grit.a-.5);
 float rut=(1.-smoothstep(radius*.32,radius*1.31,print_dist))*intensity*(1.-crossing);
 float berm=(1.-smoothstep(.0,.066,abs(print_dist-radius*1.38)))*intensity*(1.-crossing);
 float soil=height_mix(smoothstep(.29,.74,noise.r+rut*.22),info.r,1.-info.r)*(1.-chips);
 float unsealed=(1.-chips)*(1.-bridge);
 vec3 asphalt=mix(vec3(.049,.056,.06),gravel*vec3(.29,.34,.39),.57);
 float crack=(1.-smoothstep(.009,.036,abs(noise.z-.49)))*smoothstep(.51,.69,noise.x);
 asphalt*=1.-crack*.66;
 vec3 color=mix(gravel*vec3(.79,.75,.64),asphalt,chips);
 color*=(.61+.55*noise.y+.26*info.b)*(.55+.90*detail.b);
 color=mix(color,vec3(.205,.126,.063)*(.68+detail.b*.61),soil*.78);
 color*=1.+unsealed*(.17*berm-.38*rut);
 color*=1.-.065*chips*rut*(1.-crossing);
 float dash=1.-smoothstep(.19,.27,abs(fract(UV.y*.42)-.5));
 float style=floor(COLOR.a*5.+.5);
 float ahead=UV2.y;
 float marked=step(style,3.5);
 dash*=(1.-crossing)*mix(1.,smoothstep(4.6,4.9,ahead),marked);
 float line=(1.-smoothstep(.012,.028,abs(lip-.83)));
 // A zebra crossing in towns, a stop line on the lane that gives way elsewhere.
 float soft=fwidth(ahead)+.02;
 float bars=(1.-smoothstep(.22,.26,abs(fract(UV.x*2.9)-.5)))*step(lip,.76);
 float zebra=bars*smoothstep(.8-soft,.8+soft,ahead)*(1.-smoothstep(3.2-soft,3.2+soft,ahead));
 float mine=step(0.,UV.x*(mod(style,2.)<.5?1.:-1.))*step(lip,.79);
 float from=style<1.5?4.:.5;
 float halt=mine*smoothstep(from-soft,from+soft,ahead)*(1.-smoothstep(from+.42-soft,from+.42+soft,ahead));
 line=max(line,marked*max(halt,style<1.5?zebra:0.));
 float stripe=(1.-smoothstep(.008,.024,lip))*dash+line;
 float paint=stripe*COLOR.b*chips*smoothstep(.13,.57,info.r+grit.g*.36);
 color=mix(color,vec3(.64,.59,.46),paint*.79);
 float dirt=height_mix(smoothstep(.55,1.13,edge)*(1.-boundary),info.r,1.-info.r);
 float margin=height_mix(smoothstep(.83,1.23,edge)*(1.-boundary),info.r,grit.r);
 color=mix(color,gravel*vec3(.54,.40,.24),dirt);
 color=mix(color,sample_bank(turf,world*.066,w)*vec3(.45,.64,.54),margin);
 if(edge>1.17+grit.g*.18 && boundary<.05) discard;
 float rain=squall_strength(p);
 // Pool in low, flat hollows and in compacted ruts. Bridge decks drain.
 float floodplain=(1.-smoothstep(2.12,2.58,world.y))*smoothstep(.86,.995,n.y);
 float drainage=max(rain,floodplain*unsealed);
 float pool=height_mix(smoothstep(.38,.72,noise.y+.26*rut-.11*berm),info.r,.82);
 float mud=unsealed*drainage*smoothstep(.18,.58,noise.x+.24*rut);
 float wet=clamp(max(rain*(.58+.42*pool),max(mud*(.4+.6*pool),drainage*rut*unsealed)),0.,1.);
 color=mix(color,vec3(.115,.062,.027)*(.71+.48*detail.b),mud*.88);
 float water=pool*drainage*(1.-bridge*.6);
 float rough=mix(clamp(info.g+.04,.85,.95),.69+(noise.r-.5)*.21,chips);
 vec2 bump=(sample_bank(relief,uv,w).rg-.5)*1.25+(detail.rg-.5)*.53;
 float power=mix(.78,.36,chips)*(.76+noise.z*.48)*(1.-soil*.41);
 // Differentiate across the lane so wheel berms face in the correct
 // direction on either side of bends. No displacement of the road mesh.
 float rut_slope=unsealed*intensity*sign(track)*sign(UV.x)*
  (smoothstep(.02,.085,print_dist)-1.62*smoothstep(.09,.157,print_dist)+.62*smoothstep(.16,.23,print_dist));
 vec3 side=normalize((INV_VIEW_MATRIX*vec4(TANGENT,0.)).xyz);
 n=normalize(n-side*.21*rut_slope);
 power*=1.-.87*water;
 ALBEDO=color*(1.-wet*.37);
 float trough=unsealed*drainage*smoothstep(.26,.77,rut);
 wet=max(wet,max(trough,water));
 ROUGHNESS=mix(mix(rough,.5,paint),mix(.23,.105,water),wet);
 float edge_ao=1.-.28*bridge*smoothstep(.75,.98,lip);
 AO=edge_ao*packed_map.r*(1.-rut*.22*unsealed)*(1.-.3*crack*chips);
 METALLIC=packed_map.b;
 NORMAL=normalize(mat3(VIEW_MATRIX)*road_normal(n,w,bump,power));
}
