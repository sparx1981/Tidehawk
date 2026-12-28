shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D wear : repeat_enable;
varying vec4 tint;
varying float seed;
void vertex(){
 // The instance Y axis encodes the travel direction and streak length.
 vec3 axis=(VIEW_MATRIX*vec4(MODEL_MATRIX[1].xyz,0.)).xyz;
 float diameter=length(MODEL_MATRIX[0].xyz);
 vec2 along=normalize(axis.xy+vec2(.00001,.00002));
 vec2 across=vec2(along.y,-along.x);
 vec4 center=VIEW_MATRIX*MODEL_MATRIX[3];
 center.xy+=diameter*VERTEX.x*across+max(diameter,length(axis.xy))*VERTEX.y*along;
 POSITION=PROJECTION_MATRIX*center;
 tint=INSTANCE_CUSTOM;
 seed=float(INSTANCE_ID)*.037;
}
void fragment(){
 vec2 q=UV*2.-1.;
 float noise=texture(wear,UV*.38+vec2(seed,seed*.73)).a;
 float hot=step(1.1,max(tint.r,tint.g));
 float r2=dot(q,q)+(noise-.5)*.45*(1.-hot);
 float fade=1.-smoothstep(.03,1.,r2);
 ALBEDO=tint.rgb*mix(.52+.87*noise,1.,hot);
 ALPHA=tint.a*fade;
}
