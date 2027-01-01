// Moves a person from cast.gd. A table holds every pose: three texels for each of 22 bones on a
// row, a row for each moment. People share the table, and the filter blends between two moments.
uniform sampler2D moves : filter_linear, repeat_disable;
uniform vec2 room;       // Size of the table.
uniform vec3 loops;      // Rows where walking, walking ready and running start.
uniform vec2 counts;     // Moments in a walking and a running stride.
// Phase of the stride, pace (1 walks, 2 runs), aim above level in radians, and the weapon up or down.
instance uniform vec4 gait=vec4(0.);
// Something else to do: its row, the moment in it, how much of it, and a turn of the upper body.
instance uniform vec4 act=vec4(0.);
const float SHOULDERS=1.20;
const float WAIST=.90;

void take(inout vec4 a,inout vec4 b,inout vec4 c,vec2 home,vec3 bones,vec3 share,float row,float amount){
 if(amount<.004) return;
 float y=(home.y+row+.5)/room.y;
 for(int i=0;i<3;i++){
  float s=share[i]*amount;
  if(s>.002){
   float x=home.x+bones[i]*3.+.5;
   a+=textureLod(moves,vec2(x/room.x,y),0.)*s;
   b+=textureLod(moves,vec2((x+1.)/room.x,y),0.)*s;
   c+=textureLod(moves,vec2((x+2.)/room.x,y),0.)*s;
  }
 }
}

void lean(inout vec3 p,inout vec3 n,float pivot,float angle){
 float c=cos(angle);
 float s=sin(angle);
 p.y-=pivot;
 p.yz=vec2(p.y*c-p.z*s,p.y*s+p.z*c);
 p.y+=pivot;
 n.yz=vec2(n.y*c-n.z*s,n.y*s+n.z*c);
}

// limbs: three bones and how far the arms follow an aim. share: their weights and how far the trunk follows.
void move(inout vec3 p,inout vec3 n,inout vec3 t,vec2 home,vec4 limbs,vec4 share,float clock){
 home=floor(home*4096.+.5);
 vec3 bones=floor(limbs.xyz*255.+.5);
 vec4 a=vec4(0.);
 vec4 b=vec4(0.);
 vec4 c=vec4(0.);
 float own=1.-act.z;
 float walk=clamp(1.-abs(gait.y-1.),0.,1.)*own;
 float run=clamp(gait.y-1.,0.,1.)*own;
 float still=clamp(1.-gait.y,0.,1.)*own;
 float step=fract(gait.x/TAU);
 take(a,b,c,home,bones,share.xyz,0.,still*(1.-gait.w));
 take(a,b,c,home,bones,share.xyz,1.,still*gait.w);
 take(a,b,c,home,bones,share.xyz,loops.x+step*counts.x,walk*(1.-gait.w));
 take(a,b,c,home,bones,share.xyz,loops.y+step*counts.x,walk*gait.w);
 take(a,b,c,home,bones,share.xyz,loops.z+step*counts.y,run);
 take(a,b,c,home,bones,share.xyz,act.x+act.y,act.z);
 vec4 q=vec4(p,1.);
 p=vec3(dot(a,q),dot(b,q),dot(c,q));
 n=vec3(dot(a.xyz,n),dot(b.xyz,n),dot(c.xyz,n));
 t=vec3(dot(a.xyz,t),dot(b.xyz,t),dot(c.xyz,t));
 // Aim with the arms and a little with the back, and breathe.
 float lift=clamp(gait.z,-.7,1.25);
 if(abs(lift)>.001) lean(p,n,SHOULDERS,lift*.65*limbs.w);
 lean(p,n,WAIST,lift*.35*share.w+.008*sin(clock)*share.w*still);
 float w=act.w*share.w;
 if(abs(w)>.001){
  float cw=cos(w);
  float sw=sin(w);
  p.xz=vec2(p.x*cw+p.z*sw,p.z*cw-p.x*sw);
  n.xz=vec2(n.x*cw+n.z*sw,n.z*cw-n.x*sw);
 }
}

vec3 daylight_of(vec3 c){ return c*(c*(c*.305306011+.682171111)+.012522878); }
