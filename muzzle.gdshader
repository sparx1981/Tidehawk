shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
// Burning powder at the muzzle, for two or three frames. Drawn with the gun's own field of view.
global uniform vec4 pilot_view;
uniform vec4 shape=vec4(0.,1.,5.,0.);   // Turn, strength, prongs, seed.
void vertex(){
 // Face the eye.
 vec4 mid=MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
 float size=length(MODELVIEW_MATRIX[0].xyz);
 vec4 p=PROJECTION_MATRIX*(mid+vec4(VERTEX.xy*size,0.,0.));
 p.xy*=pilot_view.x;
 p.z=mix(p.w,p.z,.08);
 POSITION=p;
}
float wave(float a,float k){ return sin(a*k+shape.w*7.)*.5+.5; }
void fragment(){
 vec2 q=(UV-.5)*2.;
 float r=length(q);
 float a=atan(q.y,q.x)+shape.x;
 // Tongues of flame between the prongs of the muzzle, none of them the same length.
 float tongue=pow(abs(cos(a*shape.z*.5)),5.)*(.45+.55*wave(a,2.))+.16*wave(a,13.)*wave(a,7.);
 float reach=.16+.80*tongue;
 float flame=smoothstep(reach,reach*.25,r);
 float core=exp(-r*r*34.);
 float haze=exp(-r*r*5.)*.10;
 vec3 tint=mix(vec3(1.,.36,.07),vec3(1.,.86,.52),clamp(core*1.5+flame*.5-r*.9,0.,1.));
 ALBEDO=tint*(flame*1.15+core*2.2+haze)*shape.y*smoothstep(1.,.75,r);
}
