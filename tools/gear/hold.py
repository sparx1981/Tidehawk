# Works out how the hands hold each gun. A hand is put in place, pressed against the gun,
# and every finger joint closes until the glove touches something.
import json,math,os,struct
import numpy as np
import bpy
from mathutils.bvhtree import BVHTree
import arms,body

MIRROR=np.diag([1.,1.,-1.])        # Left hand to right hand.
ACROSS=np.diag([-1.,1.,1.])        # The gun seen in a mirror.
FINGERS=["index","middle","ring","pinky"]
LIMIT=(1.50,1.85,1.25)
PACE=(1.,1.25,.80)

def turn_y(a): c,s=math.cos(a),math.sin(a);return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def turn_z(a): c,s=math.cos(a),math.sin(a);return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def turn_x(a): c,s=math.cos(a),math.sin(a);return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def unit(v): v=np.asarray(v,float);return v/np.linalg.norm(v)

def slerp(a,b,t):
    a,b=np.asarray(a,float),np.asarray(b,float)
    if a@b<0: b=-b
    c=min(1.,a@b);w=math.acos(c)
    if w<1e-5: return a
    return (math.sin((1-t)*w)*a+math.sin(t*w)*b)/math.sin(w)

class Hand:
    """The left glove as points that follow its bones."""
    def __init__(self,data,library):
        a=body.arm(data,os.path.join(library,"bindings.json"))
        self.spots,self.faces,self.weights,_=arms.glove(a)
        self.a=a;self.names=arms.BONES
        self.world={};self.local={}
        for b in self.names:
            if b in ("upperarm","lowerarm","twist"): continue
            m=np.eye(4);m[:3,:3]=a["basis"][b];m[:3,3]=a["at"][b];self.world[b]=m
        self.order=["hand"]+[f"{f}_0{i}" for f in FINGERS+["thumb"] for i in (1,2,3)]
        for b in self.order[1:]: self.local[b]=np.linalg.inv(self.world[arms.PARENT[b]])@self.world[b]
        w=self.weights.copy()
        # Cloth beyond the wrist moves with the hand here.
        for b in ("upperarm","lowerarm","twist"):
            w[:,self.names.index("hand")]+=w[:,self.names.index(b)];w[:,self.names.index(b)]=0
        self.columns=[self.names.index(b) for b in self.order]
        self.w=w[:,self.columns]
        self.lead=np.array(self.w.argmax(1))
        self.rest=[np.linalg.inv(self.world[b]) for b in self.order]
        self.long={b:float(np.linalg.norm(a["end"][b]-a["at"][b])) for b in self.order[1:]}
        self.bind={b:self.local[b][:3,:3].copy() for b in self.order[1:]}
        self.motions=Motions(library)
    def place(self,root,pose):
        out={"hand":root}
        for b in self.order[1:]:
            m=self.local[b].copy();m[:3,:3]=pose.get(b,self.bind[b])
            out[b]=out[arms.PARENT[b]]@m
        return out
    def skin(self,frames,only=None):
        pick=np.ones(len(self.spots),bool) if only is None else only
        p=np.concatenate([self.spots[pick],np.ones((pick.sum(),1))],1)
        out=np.zeros((len(p),3))
        for k,b in enumerate(self.order):
            share=self.w[pick,k]
            m=frames[b]@self.rest[k]
            out+=share[:,None]*(p@m[:3].T)
        return out
    def part(self,*names):
        ids=[self.order.index(n) for n in names]
        return np.isin(self.lead,ids)

class Motions:
    def __init__(self,library):
        raw=open(os.path.join(library,"hands.glb"),"rb").read()
        n=struct.unpack("<I",raw[12:16])[0]
        self.j=json.loads(raw[20:20+n]);self.bin=raw[20+n+8:]
        self.by={a["name"]:a for a in self.j["animations"]}
    def read(self,i):
        a=self.j["accessors"][i];v=self.j["bufferViews"][a["bufferView"]]
        size={"SCALAR":1,"VEC3":3,"VEC4":4}[a["type"]]
        kind={5126:np.float32,5123:np.uint16,5120:np.int8,5122:np.int16}[a["componentType"]]
        x=np.frombuffer(self.bin,kind,a["count"]*size,v.get("byteOffset",0)+a.get("byteOffset",0)).reshape(-1,size).astype(float)
        return x/32767. if kind==np.int16 and a.get("normalized") else x
    def at(self,name,when):
        """Every finger's turn at a share of the way through a motion."""
        out={}
        a=self.by[name]
        for c in a["channels"]:
            if c["target"]["path"]!="rotation": continue
            bone=self.j["nodes"][c["target"]["node"]]["name"]
            s=a["samplers"][c["sampler"]];t=self.read(s["input"])[:,0];q=self.read(s["output"])
            x=when*t[-1];i=int(np.clip(np.searchsorted(t,x)-1,0,len(t)-2))
            out[bone.rsplit("_",1)[0]]=slerp(q[i],q[i+1],np.clip((x-t[i])/(t[i+1]-t[i]),0,1))
        return out

class Thing:
    """Something solid to hold. Depth below zero lies inside it."""
    def __init__(self,spots,tris):
        self.spots,self.tris=np.asarray(spots,float),np.asarray(tris)
        self.tree=BVHTree.FromPolygons([tuple(p) for p in self.spots],[tuple(int(i) for i in t) for t in self.tris])
    def depth(self,points):
        out=np.zeros(len(points))
        for i,p in enumerate(points):
            q,n,_,d=self.tree.find_nearest(tuple(p))
            out[i]=d if (p-np.array(q))@np.array(n)>=0 else -d
        return out
    def join(self,spots,tris): return Thing(np.concatenate([self.spots,spots]),np.concatenate([self.tris,np.asarray(tris)+len(self.spots)]))

def press(hand,root,pose,thing,part,direction,give=.0015,reach=.06):
    """Move the hand until the palm rests on the thing."""
    d=unit(direction);pts=hand.skin(hand.place(root,pose),part)
    lo,hi=-reach,reach
    free=lambda s:thing.depth(pts+d*s).min()>-give
    steps=np.linspace(lo,hi,61);last=lo
    for s in steps:
        if not free(s): break
        last=s
    lo,hi=last,last+(steps[1]-steps[0])
    for _ in range(8):
        m=(lo+hi)/2
        if free(m): lo=m
        else: hi=m
    out=root.copy();out[:3,3]+=d*lo
    return out

def seat(hand,root,pose,thing,pads,reach=None,loose=.030,turn=.30,keep=6.,seed=3,rounds=900,parts=("hand","index_01","thumb_01")):
    """Settle a hand on a thing. pads are points of the hand that should touch, each with how much it matters;
    reach is a point the first finger has to get to."""
    r=np.random.default_rng(seed);part=hand.part(*parts);own=hand.skin(hand.place(np.eye(4),pose),part)
    spots=np.array([p[:3] for p in pads]);share=np.array([p[3] for p in pads])
    knuckle=hand.place(np.eye(4),pose)["index_01"][:3,3];middle=spots.mean(0)
    def apply(v):
        m=root.copy();R=root[:3,:3]@turn_x(v[3])@turn_y(v[4])@turn_z(v[5])
        m[:3,3]=root[:3,3]+root[:3,:3]@v[:3]+root[:3,:3]@middle-R@middle;m[:3,:3]=R
        return m
    def cost(v):
        m=apply(v)
        gap=np.abs(thing.depth(spots@m[:3,:3].T+m[:3,3]))*1000
        c=(gap*share).sum()+np.abs(v[3:])@np.array([keep,keep,keep])+np.linalg.norm(v[:3])*40
        if reach is not None: c+=max(0.,np.linalg.norm(m[:3,:3]@knuckle+m[:3,3]-reach)-.066)*2000
        if c<cost.best*1.0+1e-9 or cost.best>1e8: c+=max(0.,-thing.depth(own@m[:3,:3].T+m[:3,3]).min()*1000-2.)*4.
        return c
    cost.best=1e9
    size=np.array([*(loose if hasattr(loose,'__len__') else [loose]*3)]+[turn]*3);best=np.zeros(6);score=cost(best);cost.best=score
    for i in range(220):
        v=r.uniform(-1,1,6)*size;c=cost(v)
        if c<score: best,score=v,c;cost.best=c
    step=.35
    for i in range(rounds):
        v=np.clip(best+r.normal(size=6)*size*step,-size,size);c=cost(v)
        if c<score: best,score=v,c;cost.best=c
        step=max(.015,step*.994)
    hand.seat=[round(float(x),3) for x in best]+[round(float(score),1)]
    return apply(best)

def flex(hand,b,angle,yaw=0.,roll=0.):
    return hand.bind[b]@turn_z(yaw)@turn_x(roll)@turn_y(-angle)

def close(hand,root,thing,fingers=FINGERS,pose=None,start=(.0,.0,.0),spread=.2,give=.0012,most=LIMIT,pace=PACE,step=.035):
    """Curl the fingers, joint after joint, until they meet the thing."""
    pose=dict(pose or {});last=None
    for f in fingers:
        names=[f"{f}_0{i}" for i in (1,2,3)]
        x=hand.bind[names[0]][:,0];yaw=-math.atan2(x[1],x[0])*(1-spread)
        angle=[min(a,m) for a,m in zip(start,most)];held=[False]*3
        parts=[hand.part(n) for n in names]
        def shape(t): return {names[0]:flex(hand,names[0],t[0],yaw),names[1]:flex(hand,names[1],t[1]),names[2]:flex(hand,names[2],t[2])}
        while not all(held):
            for k in range(3):
                if held[k]: continue
                new=list(angle);new[k]=min(most[k],new[k]+step*pace[k])
                pose.update(shape(new));frames=hand.place(root,pose)
                touch=[thing.depth(hand.skin(frames,p)).min()<-give for p in parts[k:]]
                if any(touch) or new[k]>=most[k]:
                    held[k]=True
                    if touch and touch[-1] and len(touch)==1 and k==2: held=[True]*3
                else: angle[k]=new[k]
        if angle[0]>=most[0]*.95 and last: angle=last        # Nothing to hold: lie beside the next finger.
        last=list(angle)
        pose.update(shape(angle))
        hand.angles=getattr(hand,"angles",{});hand.angles[f]=[round(a,2) for a in angle]
    return pose

def thumb(hand,root,thing,pose,goal,lay=.0,seed=2,rounds=520):
    """Lay the thumb on the thing: a search near a known hold for the place where its pads rest."""
    names=["thumb_01","thumb_02","thumb_03"]
    rest=[body.quaternion(hand.bind[n]) for n in names]
    r=np.random.default_rng(seed);parts=hand.part(*names);other=hand.part("thumb_02","thumb_03")
    def shape(v):
        first=body.matrix(unit(slerp(rest[0],goal[names[0]],v[0])))
        return {names[0]:first@turn_z(v[1]),names[1]:flex(hand,names[1],v[2]),names[2]:flex(hand,names[2],v[3])}
    def cost(v):
        pose.update(shape(v));f=hand.place(root,pose)
        d=thing.depth(hand.skin(f,parts)).min()*1000
        pad=lambda n,x:(f[n]@np.array([hand.long[n]*x,0.,.0085,1.]))[:3]
        gap=np.abs(thing.depth(np.array([pad(names[2],.55),pad(names[1],.6)])))*1000
        return max(0.,-d-1.2)*3.+gap[0]+gap[1]*.35+abs(v[1])*3+abs(v[2]-.25-lay)*3+abs(v[3]-.2-lay)*3+abs(v[0]-.75)*2
    low,high=np.array([-.1,-.5,-.1,-.15]),np.array([1.35,.5,1.0,1.1])
    tries=r.uniform(low,high,(90,4));scores=[cost(v) for v in tries];best=tries[int(np.argmin(scores))];score=min(scores);size=.16
    for i in range(rounds):
        v=np.clip(best+r.normal(size=4)*size,low,high);c=cost(v)
        if c<score: best,score=v,c
        size=max(.012,size*.99)
    pose.update(shape(best))
    hand.thumb_way=[round(float(x),2) for x in best]+[round(float(score),1)]
    return pose

def point(hand,root,thing,pose,target,finger="index",seed=1,pad=.0078):
    """Put a fingertip on a point: a search over the finger's joints."""
    names=[f"{finger}_0{i}" for i in (1,2,3)]
    r=np.random.default_rng(seed)
    x=hand.bind[names[0]][:,0];yaw0=-math.atan2(x[1],x[0])
    parts=hand.part(*names)
    def shape(v): return {names[0]:flex(hand,names[0],v[0],yaw0+v[2]),names[1]:flex(hand,names[1],v[1]),names[2]:flex(hand,names[2],v[1]*.55)}
    def cost(v,solid):
        pose.update(shape(v));f=hand.place(root,pose)
        tip=f[names[2]]@np.array([hand.long[names[2]]*.55,0.,pad,1.])
        c=np.linalg.norm(tip[:3]-target)*1000
        if solid: c+=max(0.,-thing.depth(hand.skin(f,parts)).min()-.0015)*900
        return c+abs(v[2])*2.5
    best=min(((cost(v,False),tuple(v)) for v in np.stack([r.uniform(-.25,1.2,1500),r.uniform(0.,1.5,1500),r.uniform(-.35,.35,1500)],1)))[1]
    best=np.array(best);score=cost(best,True);size=.18
    for i in range(420):
        v=best+r.normal(size=3)*size*[1,1,.5];v=np.clip(v,[-.3,0.,-.4],[1.4,1.6,.4]);c=cost(v,True)
        if c<score: best,score=v,c
        size=max(.012,size*.988)
    pose.update(shape(best));hand.angles[finger]=[round(float(x),2) for x in best]+[round(score,2)]
    return pose

def frame(fingers,thumb_side,spot,anchor):
    """A hand whose fingers and thumb point the given ways, with the anchor on the spot."""
    x=unit(fingers);y=np.asarray(thumb_side,float);y=unit(y-x*(y@x))
    m=np.eye(4);m[:3,:3]=np.stack([x,y,np.cross(x,y)],1)
    m[:3,3]=np.asarray(spot,float)-m[:3,:3]@np.asarray(anchor,float)
    return m

def gun(path,leave=()):
    """A gun's solid parts, straight from the game file."""
    raw=open(path,"rb").read();n=struct.unpack("<I",raw[12:16])[0];j=json.loads(raw[20:20+n]);data=raw[20+n+8:]
    def read(i,kind,size):
        a=j["accessors"][i];v=j["bufferViews"][a["bufferView"]]
        return np.frombuffer(data,kind,a["count"]*size,v.get("byteOffset",0)+a.get("byteOffset",0)).reshape(-1,size)
    out={}
    for node in j["nodes"]:
        if "mesh" not in node or node["name"] in leave: continue
        p=j["meshes"][node["mesh"]]["primitives"][0]
        kind={5125:np.uint32,5123:np.uint16}[j["accessors"][p["indices"]]["componentType"]]
        out[node["name"]]=(read(p["attributes"]["POSITION"],np.float32,3).astype(float),read(p["indices"],kind,1).reshape(-1,3).astype(int))
    return out

def solid(parts,names,flip=False):
    spots=[];tris=[];at=0
    for n in names:
        p,t=parts[n]
        if flip: p=p@ACROSS;t=t[:,::-1]
        spots.append(p);tris.append(t+at);at+=len(p)
    return Thing(np.concatenate(spots),np.concatenate(tris))

def near(thing,low,high):
    """Only the part of the thing inside a box."""
    c=thing.spots[thing.tris].mean(1)
    return Thing(thing.spots,thing.tris[((c>np.array(low))&(c<np.array(high))).all(1)])

def mirrored(root,pose):
    """A left hand on the mirrored gun becomes the right hand on the real one."""
    m=np.eye(4);m[:3,:3]=ACROSS@root[:3,:3]@MIRROR;m[:3,3]=ACROSS@root[:3,3]
    return m,{b:MIRROR@r@MIRROR for b,r in pose.items()}
