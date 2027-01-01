# How people move. Legs follow the joint angles that gait laboratories publish for walking and
# running; arms reach for what they hold. Angles are in degrees, and forward is negative Z.
import numpy as np
from body import BONES,PARENT,unit

WALK=32;RUN=24;FALL=24
# Share of the stride: hip flexion, knee flexion and ankle lift.
STRIDE={
 "walk":{"hip":[(0,24),(10,21),(20,13),(30,3),(40,-6),(50,-11),(57,-8),(65,3),(75,17),(85,25),(93,26)],
  "knee":[(0,4),(6,11),(13,18),(20,16),(30,9),(40,5),(50,13),(58,32),(65,51),(72,61),(80,54),(87,31),(94,9)],
  "ankle":[(0,0),(6,-5),(13,-2),(25,5),(38,10),(47,9),(54,-5),(61,-18),(68,-11),(78,-1),(90,1)],
  "toe":[(0,10),(8,0),(38,0),(48,14),(56,30),(62,18),(70,4),(90,6)]},
 "run":{"hip":[(0,36),(8,31),(18,17),(28,2),(38,-9),(45,-6),(55,10),(65,30),(75,46),(85,50),(93,43)],
  "knee":[(0,20),(8,35),(15,42),(25,32),(36,17),(44,32),(54,70),(64,100),(74,96),(84,62),(92,28)],
  "ankle":[(0,2),(8,14),(17,23),(28,10),(38,-20),(46,-17),(58,-6),(75,2),(90,3)],
  "toe":[(0,0),(20,0),(30,16),(38,28),(46,10),(60,0)]}}

def curve(keys,t):
    """A smooth line through the keys that closes on itself."""
    x=np.array([k[0] for k in keys],float)/100.;y=np.array([k[1] for k in keys],float)
    n=len(x);x=np.concatenate([x[-3:]-1,x,x[:3]+1]);y=np.concatenate([y[-3:],y,y[:3]])
    t=np.asarray(t,float)%1.
    i=np.clip(np.searchsorted(x,t,side="right")-1,1,len(x)-3)
    h=x[i+1]-x[i];u=(t-x[i])/h
    m0=(y[i+1]-y[i-1])/(x[i+1]-x[i-1])*h;m1=(y[i+2]-y[i])/(x[i+2]-x[i])*h
    return (2*u**3-3*u*u+1)*y[i]+(u**3-2*u*u+u)*m0+(-2*u**3+3*u*u)*y[i+1]+(u**3-u*u)*m1

def rx(a): a=np.radians(a);c,s=np.cos(a),np.sin(a);return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def ry(a): a=np.radians(a);c,s=np.cos(a),np.sin(a);return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def rz(a): a=np.radians(a);c,s=np.cos(a),np.sin(a);return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def about(axis,a):
    x,y,z=unit(axis);a=np.radians(a);c,s=np.cos(a),np.sin(a);K=np.array([[0,-z,y],[z,0,-x],[-y,x,0]]);return np.eye(3)+s*K+(1-c)*K@K
def frame(along,side):
    x=unit(along);s=np.asarray(side,float);z=unit(s-x*x.dot(s));return np.stack([x,z,np.cross(x,z)],1)
def arc(a,b):
    """The shortest turn from one direction to another."""
    a=unit(a);b=unit(b);v=np.cross(a,b);c=a.dot(b)
    if c<-.9999: return about(np.cross(a,[0,0,1.]) if abs(a[2])<.9 else [1,0,0],180)
    K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c)
def part_turn(R,share):
    a=np.arccos(np.clip((np.trace(R)-1)/2,-1,1))
    if a<1e-6: return np.eye(3)
    axis=np.array([R[2,1]-R[1,2],R[0,2]-R[2,0],R[1,0]-R[0,1]])/(2*np.sin(a));return about(axis,np.degrees(a)*share)

class Rig:
    """One body's joints at rest, and the frames of its hands."""
    def __init__(self,body):
        self.j={b:np.array(body.joint[b]) for b in BONES}
        self.hand={}
        for s in ("_l","_r"):
            f=body.head["middle_01"+s]-body.head["hand"+s];a=body.head["index_01"+s]-body.head["pinky_01"+s]
            self.hand[s]=frame(f,a)            # Along the fingers, and towards the index finger.
            self.hand["palm"+s]=self.hand[s].T@(.55*(body.head["index_01"+s]+body.head["pinky_01"+s])*.5+.45*body.head["hand"+s]-body.head["hand"+s])
        foot={}
        for s in ("_l","_r"):
            heel=self.j["foot"+s]+[0,0,.055];heel=np.array([heel[0],.0,heel[2]])
            ball=self.j["ball"+s]*[1,0,1];toe=ball+unit((self.j["ball"+s]-self.j["foot"+s])*[1,0,1])*.085
            foot[s]=(heel,ball,toe)
        self.sole=foot

class Pose:
    def __init__(self,rig):
        self.follow=.6;self.rig=rig;self.R={b:np.eye(3) for b in BONES};self.p={};self.root=rig.j["pelvis"].copy()
    def place(self,*names):
        for b in names or BONES:
            a=PARENT[b];self.p[b]=self.root if a is None else self.p[a]+self.R[a]@(self.rig.j[b]-self.rig.j[a])
    def trunk(self,pelvis,spine,chest,neck=np.eye(3),head=np.eye(3)):
        """Turns of the pelvis, lower back, chest, neck and head, each in the world."""
        for b,r in zip(("pelvis","spine","chest","neck","head"),(pelvis,spine,chest,neck,head)): self.R[b]=r
        self.place("pelvis","spine","chest","neck","head","clavicle_l","clavicle_r","thigh_l","thigh_r")
        for s in ("_l","_r"): self.R["clavicle"+s]=chest.copy()
    def leg(self,s,hip,knee,ankle=0.,toe=0.,out=5.,wide=1.5,foot=None):
        """wide spreads the leg and out turns the foot. foot, when given, sets the sole's pitch in the world."""
        k=-1. if s=="_l" else 1.;j=self.rig.j;base=self.R["pelvis"] if foot is None else ry(0)
        yaw=(self.R["pelvis"] if self.follow==1. else part_turn(self.R["pelvis"],self.follow)) if foot is None else np.eye(3)
        down=np.array([0,-1.,0])
        side=rz(k*wide)
        thigh=yaw@side@rx(hip)@down;shin=yaw@side@rx(hip-knee)@down
        turn=ry(-k*out)
        self.R["thigh"+s]=arc(j["calf"+s]-j["thigh"+s],thigh);self.R["calf"+s]=arc(j["foot"+s]-j["calf"+s],shin)
        rest=j["ball"+s]-j["foot"+s];straight=ry(np.degrees(np.arctan2(rest[0],-rest[2])))
        pitch=hip-knee+ankle if foot is None else foot
        self.R["foot"+s]=yaw@turn@rx(pitch)@straight;self.R["ball"+s]=yaw@turn@rx(pitch+toe)@straight
        self.place("calf"+s,"foot"+s,"ball"+s)
    def reach(self,s,wrist,hint,hand=None,shrug=.5):
        """The arm puts its wrist at a point. hint says where the elbow goes, hand turns the hand."""
        j=self.rig.j;wrist=np.asarray(wrist,float)
        c=self.p["clavicle"+s];rest=self.R["chest"]@(j["upperarm"+s]-j["clavicle"+s])
        a=np.linalg.norm(j["lowerarm"+s]-j["upperarm"+s]);b=np.linalg.norm(j["hand"+s]-j["lowerarm"+s])
        far=np.linalg.norm(wrist-c-rest)-(a+b)*.93
        pull=np.clip(shrug*.02+max(0.,far),0.,.07)
        way=rest+unit(wrist-c-rest)*pull;way=unit(way)*np.linalg.norm(rest)
        self.R["clavicle"+s]=arc(rest,way)@self.R["chest"];self.place("upperarm"+s)
        q=self.p["upperarm"+s];d=wrist-q;n=np.linalg.norm(d);most=(a+b)*.997
        if n>most: d*=most/n;n=most
        x=unit(d);h=np.asarray(hint,float);h=unit(h-x*x.dot(h))
        t=(a*a-b*b+n*n)/(2*n);up=np.sqrt(max(0.,a*a-t*t));elbow=q+x*t+h*up;end=q+d
        u0=j["lowerarm"+s]-j["upperarm"+s];f0=j["hand"+s]-j["lowerarm"+s];n0=np.cross(u0,f0)
        u1=elbow-q;f1=end-elbow;n1=np.cross(u1,f1)
        if np.linalg.norm(n1)<1e-5: n1=np.cross(u1,h)*-1
        self.R["upperarm"+s]=frame(u1,n1)@frame(u0,n0).T
        R=frame(f1,n1)@frame(f0,n0).T
        if hand is not None:
            H=hand@self.rig.hand[s].T             # The world turn of the hand.
            # Half of the twist happens along the forearm.
            x=unit(f1);D=H@R.T;axis=np.array([D[2,1]-D[1,2],D[0,2]-D[2,0],D[1,0]-D[0,1]])
            twist=np.degrees(2*np.arctan2(axis.dot(x),1+np.trace(D)))
            R=about(x,np.clip(twist,-150,150)*.55)@R
            self.R["hand"+s]=H
        else: self.R["hand"+s]=R
        self.R["lowerarm"+s]=R;self.place("lowerarm"+s,"hand"+s)
    def grip(self,s,palm,fingers,index,hint,shrug=.5):
        """Puts the middle of the palm at a point. fingers and index say where those sides of the hand go."""
        H=frame(fingers,index);self.reach(s,np.asarray(palm)-H@self.rig.hand["palm"+s],hint,H,shrug)
    def swing(self,s,lift,bend,out=8.,turn=0.,inward=10.):
        """A free arm: how far forward it is, and how far the elbow bends."""
        k=-1. if s=="_l" else 1.;j=self.rig.j;self.place("upperarm"+s);C=self.R["chest"]
        up=C@rz(k*out)@rx(lift)@np.array([0,-1.,0]);low=C@rz(k*out)@ry(k*inward)@rx(lift+bend)@np.array([0,-1.,0])
        u0=j["lowerarm"+s]-j["upperarm"+s];f0=j["hand"+s]-j["lowerarm"+s];n0=np.cross(u0,f0);n1=C@ry(k*(inward+turn))@np.array([-1.,0,0])
        n1=np.sign(n0.dot([-1.,0,0]) or 1.)*n1*1.
        self.R["upperarm"+s]=frame(up,n1)@frame(u0,n0).T;self.R["lowerarm"+s]=frame(low,n1)@frame(f0,n0).T
        self.place("lowerarm"+s);self.R["hand"+s]=self.R["lowerarm"+s];self.place("hand"+s)
    def low(self):
        """The lowest point of both soles."""
        out=[]
        for s in ("_l","_r"):
            heel,ball,toe=self.rig.sole[s];j=self.rig.j
            out+=[(self.p["foot"+s]+self.R["foot"+s]@(heel-j["foot"+s]))[1],(self.p["foot"+s]+self.R["foot"+s]@(ball-j["foot"+s]))[1],(self.p["ball"+s]+self.R["ball"+s]@(toe-j["ball"+s]))[1]]
        return min(out)
    def shift(self,by):
        self.root=self.root+by
        for b in self.p: self.p[b]=self.p[b]+by
    def matrices(self,scale):
        """Three rows for each bone: the turn, and the move in this world's size."""
        out=np.zeros((len(BONES),3,4))
        for i,b in enumerate(BONES):
            out[i,:,:3]=self.R[b];out[i,:,3]=(self.p[b]-self.R[b]@self.rig.j[b])*scale
        return out

# ---- Whole-body poses ----

def stand(rig,lean=2.,blade=0.,sink=0.,head=0.,tilt=0.,wide=3.,stagger=0.):
    """On both feet. blade turns the chest, stagger puts the left foot forward."""
    p=Pose(rig)
    p.trunk(ry(blade*.35),ry(blade*.7)@rx(-lean),ry(blade)@rx(-lean*1.3),ry(blade*.4)@rx(-lean-head*.5),rz(tilt)@rx(-head))
    k=sink
    p.leg("_l",stagger+k,4+2*k,wide=wide,out=7,foot=0);p.leg("_r",-stagger*.8+k*.7,4+1.6*k,wide=wide,out=12+abs(blade)*.3,foot=0)
    p.shift([0,-p.low(),0]);return p

def step(rig,kind,t,lean=None,blade=0.,head=0.,tilt=0.,calm=1.):
    """One moment of a stride: t runs from 0 to 1, and the left heel lands at 0."""
    c=STRIDE[kind];run=kind=="run"
    lean=(9. if run else 3.) if lean is None else lean
    w=2*np.pi*t;swing=np.cos(w)                 # 1 when the left leg is in front.
    yaw=(-7. if run else -5.)*swing             # That side of the pelvis comes forward too.
    drop=(3. if run else 4.)*np.sin(w)          # The side off the ground hangs lower.
    p=Pose(rig)
    counter=(9. if run else 6.)*swing*calm
    p.trunk(ry(yaw)@rz(-drop*.8)@rx(-lean*.5),ry(yaw*.3+blade*.5)@rz(drop*.2)@rx(-lean),ry(counter+blade)@rx(-lean*1.05),ry(counter*.3+blade*.3)@rx(-lean*.8-head*.5),rz(tilt)@rx(-head-lean*.15))
    for s,off in (("_l",0.),("_r",.5)):
        u=t+off;hip,knee,ankle,toe=(float(curve(c[k],u)) for k in ("hip","knee","ankle","toe"))
        p.leg(s,hip,knee,ankle,toe,out=6 if not run else 3,wide=1.2 if not run else .2)
    return p,w

def gait(rig,kind,count,arms,**more):
    """Every moment of a stride, standing on the ground, and how far one stride carries."""
    poses=[];marks=[]
    for i in range(count):
        p,w=step(rig,kind,i/count,**more);poses.append(p)
    lows=np.array([p.low() for p in poses]);u=np.arange(count)/count
    if kind=="run":
        # Both feet leave the ground between one foot's push and the other's landing.
        keep=.40
        for half in (0.,.5):
            at=lambda x:np.interp(x%1.,np.append(u,1.),np.append(lows,lows[0]))
            a,b=half+keep,half+.5
            for i in range(count):
                x=u[i]
                if a<x<b or a<x+1<b:
                    s=((x if x>a else x+1)-a)/(b-a);lows[i]=at(a)*(1-s)+at(b)*s-.045*4*s*(1-s)
    for p,l in zip(poses,lows): p.shift([.018*np.sin(2*np.pi*poses.index(p)/count)*(-1. if kind=="walk" else -.4),-l,0])
    # How fast the standing foot moves back under the body is how fast the person moves.
    far=0.
    for s,off in (("_l",0.),("_r",.5)):
        z=np.array([p.p["foot"+s][2] for p in poses]);z=np.roll(z,int(off*count));a,b=(int(.10*count),int(.44*count)) if kind=="walk" else (int(.06*count),int(.30*count))
        far+=(z[b]-z[a])/(b-a)*count*.5
    for i,p in enumerate(poses): arms(p,i/count)
    return poses,far

def smooth(a,b,x): x=np.clip((x-a)/(b-a),0.,1.);return x*x*(3-2*x)

def fall(rig,kind,sample,limp,start):
    """Going down, backward (0) or forward and to the side (1). sample holds points of the body with their weights.
    start is the pose it begins in, and limp places the arms once they let go."""
    spots,weights=sample;arms=weights[:,[BONES.index(b+s) for b in ("upperarm","lowerarm","hand") for s in ("_l","_r")]].sum(1)<.3;spots=spots[arms];weights=weights[arms];out=[]
    for i in range(FALL):
        t=i/(FALL-1.);p=Pose(rig);p.follow=1.
        give=smooth(0.,.35,t);drop=smooth(.16,.80,t);rest=smooth(.66,1.,t);buckle=give*(1-smooth(.45,1.,t));loose=smooth(.28,.60,t)
        flat=lambda hip,knee,end:-(pitch+hip-knee)*(1-loose)+end*loose
        if kind==0:
            pitch=88*drop;twist=14*drop
            T=ry(-twist)@rx(pitch);slump=lambda a:ry(-twist)@rx(np.clip(pitch-a*give*(1-rest*.9),-30,90))
            p.trunk(T,slump(14),slump(24),slump(30)@ry(18*rest),slump(34)@ry(38*rest))
            # The legs buckle, then one lies flat and the other stays a little bent.
            a,b,c,d=66*buckle+34*rest,92*buckle+66*rest,46*buckle+3*rest,66*buckle+7*rest
            p.leg("_l",a,b,flat(a,b,-8.),out=12+10*rest,wide=4+9*drop);p.leg("_r",c,d,flat(c,d,-12-16*rest),out=22+26*rest,wide=5+8*drop)
        else:
            pitch=-86*drop;roll=14*smooth(.3,.9,t)*(1-rest*.6)
            T=ry(24*drop)@rx(pitch)@ry(-roll);S=lambda a:ry(24*drop)@rx(np.clip(pitch-a*give*(1-rest*.9),-90,20))@ry(-roll*1.3)
            p.trunk(T,S(18),S(26),S(20)@ry(30*rest),S(14)@ry(62*rest))
            a,b,c,d=40*buckle+10*rest,78*buckle+34*rest,24*buckle,92*buckle+7*rest
            p.leg("_l",a,b,flat(a,b,-20-30*rest),out=10+14*rest,wide=4+14*drop);p.leg("_r",c,d,flat(c,d,-20-34*rest),out=18+22*rest,wide=4+6*drop)
        limp(p,kind,t,start)
        # Nothing sinks into the ground: the lowest point of the trunk and legs rests on it.
        M=p.matrices(1.);y=np.einsum("vb,bk,vk->v",weights,M[:,1,:],np.c_[spots,np.ones(len(spots))]);p.shift([0,-np.percentile(y,1.2),0])
        # Then the arms come to lie on the ground too.
        w=smooth(.50,.92,t);turn=ry(-14 if kind==0 else 24)
        for s,k,to,palm in (("_l",-1.,(-.44,.0,.16),1.),("_r",1.,(.33,.0,-.34),1.)) if kind==0 else (("_l",-1.,(-.24,0,-.42),-1.),("_r",1.,(.36,0,.26),-1.)):
            hand=p.p["hand"+s];c=p.p["upperarm"+s];goal=c+turn@np.array(to)*rig.j["head"][1]/1.55;goal[1]=.045;at=hand*(1-w)+goal*w;at[1]=max(at[1],.045)
            if w<=0. and hand[1]>=.045: continue
            f=unit((goal-c)*[1,0,1]);n=np.array([0,-k*palm,0.]);H1=frame(f,np.cross(n,f));H0=p.R["hand"+s]@rig.hand[s];H=part_turn(H1@H0.T,w)@H0
            p.reach(s,at,np.array([k*1.,-.25,0.])+turn@np.array([0,0,.3 if kind==0 else -.2]),H,0.)
        out.append(p)
    return out

def table(poses,scale): return np.stack([p.matrices(scale) for p in poses])

def skin(spots,weights,M): return np.einsum("vb,bij,vj->vi",weights,M,np.c_[spots,np.ones(len(spots))])
