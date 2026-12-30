// x/y are the incoming interval, z/w the outgoing interval in metres.
// The same screen pixel must choose exactly one of the two adjacent meshes.
uniform vec4 lod_band=vec4(0.);
varying flat vec2 coverage;
vec2 coverage_at(float d,float pinned) {
 if(lod_band.w==0. || pinned>.5) return vec2(1.,0.);
 return smoothstep(lod_band.xz,lod_band.yw,vec2(d));
}
bool hidden_sample(vec2 p,vec2 c) {
 if(c.x==1. && c.y==0.) return false;
 float threshold=fract(52.9829189*fract(dot(floor(p),vec2(.06711056,.00583715))));
 return threshold>=c.x || threshold<c.y;
}
