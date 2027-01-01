# Whole people out of the MakeHuman base body and its clothes (all CC0, makehumancommunity.org).
# A person stands at the origin in metres, looks along negative Z and has the left hand at negative X.
import gzip,json,os,functools
import numpy as np

# The bones the game moves. Everything else follows its parent here.
BONES=["pelvis","spine","chest","neck","head"]+[b+s for s in ("_l","_r") for b in ("clavicle","upperarm","lowerarm","hand","thigh","calf","foot","ball")]
PARENT={"pelvis":None,"spine":"pelvis","chest":"spine","neck":"chest","head":"neck"}
for s in ("_l","_r"):
    PARENT.update({"clavicle"+s:"chest","upperarm"+s:"clavicle"+s,"lowerarm"+s:"upperarm"+s,"hand"+s:"lowerarm"+s,"thigh"+s:"pelvis","calf"+s:"thigh"+s,"foot"+s:"calf"+s,"ball"+s:"foot"+s})
ALIAS={"Root":"pelvis","spine_01":"spine","spine_02":"spine","spine_03":"chest","neck_01":"neck"}
RIG={"spine":"spine_01","chest":"spine_03","neck":"neck_01"}
FINGERS=["thumb","index","middle","ring","pinky"]
TURN=np.array([-1.,1.,-1.])*.1          # Decimetres facing +Z, to metres facing -Z.

def unit(v):
    v=np.asarray(v,float)
    return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)

class Source:
    """The base body: points, faces, the shape targets and the weights of each bone."""
    def __init__(self,data):
        self.data=data
        spots=[];uvs=[];faces=[];corners=[];cubes={};group="";groups=[]
        for line in open(os.path.join(data,"3dobjs/base.obj")):
            p=line.split()
            if not p: continue
            if p[0]=="v": spots.append([float(x) for x in p[1:4]])
            elif p[0]=="vt": uvs.append([float(x) for x in p[1:3]])
            elif p[0]=="g": group=p[1]
            elif p[0]=="f":
                ring=[int(x.split("/")[0])-1 for x in p[1:]]
                if group.startswith("joint-"): cubes.setdefault(group,set()).update(ring)
                else:
                    faces.append(ring);corners.append([int(x.split("/")[1])-1 for x in p[1:]]);groups.append(group)
        self.spots=np.array(spots);self.uvs=np.array(uvs);self.faces=faces;self.corners=corners;self.groups=groups
        self.cubes={k:sorted(v) for k,v in cubes.items()}
        self.rig=json.load(open(os.path.join(data,"rigs/standard/rig.game_engine.json")))
        raw=json.load(open(os.path.join(data,"rigs/standard/weights.game_engine.json")))["weights"]
        self.fine=sorted(raw)                 # Every bone, fingers too.
        self.weights=np.zeros((len(spots),len(self.fine)))
        for k,name in enumerate(self.fine):
            for i,w in raw[name]: self.weights[i,k]=w
        self.weights/=np.maximum(self.weights.sum(1,keepdims=True),1e-9)
    @functools.lru_cache(None)
    def target(self,name):
        out=np.zeros_like(self.spots)
        with gzip.open(os.path.join(self.data,"targets",name+".target.gz"),"rt") as f:
            for line in f:
                p=line.split()
                if len(p)==4 and p[0][0]!="#": out[int(p[0])]=[float(x) for x in p[1:]]
        return out

def mix(sex,age,muscle,weight,roots,height=.5,proportion=.5):
    """The macro sliders. sex 0 is a woman and 1 a man; age runs from 25 (0) to 90 (1); the rest from 0 to 1."""
    out={}
    def add(name,share):
        if abs(share)>1e-4: out[name]=out.get(name,0.)+share
    sexes=[("female",1-sex),("male",sex)]
    ages=[("young",1-age),("old",age)]
    def three(v,names): return [(names[0],max(0.,1-2*v)),(names[1],1-abs(2*v-1)),(names[2],max(0.,2*v-1))]
    muscles=three(muscle,["minmuscle","averagemuscle","maxmuscle"])
    weights=three(weight,["minweight","averageweight","maxweight"])
    for s,a in sexes:
        for y,b in ages:
            for r,c in roots.items(): add(f"macrodetails/{r}-{s}-{y}",a*b*c)
            for m,d in muscles:
                for w,e in weights:
                    k=a*b*d*e
                    add(f"macrodetails/universal-{s}-{y}-{m}-{w}",k)
                    if height!=.5: add(f"macrodetails/height/{s}-{y}-{m}-{w}-{'maxheight' if height>.5 else 'minheight'}",k*abs(2*height-1))
                    if proportion!=.5: add(f"macrodetails/proportions/{s}-{y}-{m}-{w}-{'idealproportions' if proportion>.5 else 'uncommonproportions'}",k*abs(2*proportion-1))
    return out

class Body:
    def __init__(self,source,shape,tall=None):
        """tall scales the whole person to this height in metres."""
        self.source=source
        p=source.spots.copy()
        for name,share in shape.items(): p+=share*source.target(name)
        self.raw=p                            # In the units that the clothes expect.
        self.spots=p*TURN
        skin=np.array(sorted({i for f,g in zip(source.faces,source.groups) if g=="body" for i in f}))
        self.skin=skin
        floor=self.spots[skin,1].min()
        self.spots[:,1]-=floor
        self.scale=1. if tall is None else tall/self.spots[skin,1].max()
        self.spots*=self.scale
        self.floor=floor
        self.tall=self.spots[skin,1].max()
        def joint(end):
            if "cube_name" in end: return self.spots[source.cubes[end["cube_name"]]].mean(0)
            ring=end.get("vertex_indices") or [end["vertex_index"]]
            return self.spots[ring].mean(0)
        self.head={};self.tail={}
        for b in source.rig:
            self.head[b]=joint(source.rig[b]["head"]);self.tail[b]=joint(source.rig[b]["tail"])
        self.joint={b:self.head[RIG.get(b,b)] for b in BONES}
    def coarse(self,weights):
        """Weights of all bones, gathered into those the game moves."""
        out=np.zeros((len(weights),len(BONES)))
        for k,name in enumerate(self.source.fine):
            n=ALIAS.get(name,name)
            if n not in BONES: n="hand"+n[-2:]
            out[:,BONES.index(n)]+=weights[:,k]
        return out

class Part:
    """Points, faces with a texture place for each corner, weights of every bone, and a name for its paint."""
    def __init__(self,spots,faces,uvs,corners,weights,stuff,tint=(1,1,1)):
        self.spots=np.asarray(spots,float);self.faces=faces;self.uvs=np.asarray(uvs,float);self.corners=corners
        self.weights=np.asarray(weights,float);self.stuff=stuff;self.tint=tint

def skin_part(body,keep,stuff):
    """The skin where keep(face index, middle) says so."""
    s=body.source
    faces=[];corners=[]
    for f,c,g in zip(s.faces,s.corners,s.groups):
        if g=="body" and keep(f): faces.append(f);corners.append(c)
    return compact(body.spots,faces,s.uvs,corners,s.weights,stuff)

def compact(spots,faces,uvs,corners,weights,stuff,tint=(1,1,1)):
    used=sorted({i for f in faces for i in f});at={v:i for i,v in enumerate(used)}
    seen=sorted({i for f in corners for i in f});to={v:i for i,v in enumerate(seen)}
    return Part(spots[used],[[at[i] for i in f] for f in faces],uvs[seen],[[to[i] for i in f] for f in corners],weights[used],stuff,tint)

class Cloth:
    """One garment in the MakeHuman format. It can be put on any body."""
    def __init__(self,folder):
        name=next(f for f in sorted(os.listdir(folder)) if f.endswith(".mhclo"))
        self.name=name[:-6]
        self.refs=[];self.shares=[];self.offsets=[];self.scales={};self.hides=set()
        mode="";obj=None
        for line in open(os.path.join(folder,name),encoding="utf8",errors="replace"):
            p=line.split()
            if not p or p[0][0]=="#": continue
            if p[0]=="verts": mode="verts"; continue
            if p[0]=="delete_verts": mode="delete"; continue
            if p[0]=="weights": mode="skip"; continue
            if p[0]=="obj_file": obj=p[1]; continue
            if p[0] in ("x_scale","y_scale","z_scale"): self.scales["xyz".index(p[0][0])]=(int(p[1]),int(p[2]),float(p[3])); continue
            if mode=="verts" and p[0].lstrip("-").isdigit():
                if len(p)==1: self.refs.append([int(p[0])]*3);self.shares.append([1.,0.,0.]);self.offsets.append([0.]*3)
                else:
                    self.refs.append([int(x) for x in p[:3]]);self.shares.append([float(x) for x in p[3:6]])
                    self.offsets.append([float(x) for x in p[6:9]] if len(p)>=9 else [0.]*3)
            elif mode=="delete" and p[0].isdigit():
                i=0
                while i<len(p):
                    if i+2<len(p) and p[i+1]=="-":
                        self.hides.update(range(int(p[i]),int(p[i+2])+1));i+=3
                    else: self.hides.add(int(p[i]));i+=1
        self.refs=np.array(self.refs);self.shares=np.array(self.shares);self.offsets=np.array(self.offsets)
        uvs=[];self.faces=[];self.corners=[]
        for line in open(os.path.join(folder,obj)):
            p=line.split()
            if not p: continue
            if p[0]=="vt": uvs.append([float(x) for x in p[1:3]])
            elif p[0]=="f":
                self.faces.append([int(x.split("/")[0])-1 for x in p[1:]]);self.corners.append([int(x.split("/")[1])-1 for x in p[1:]])
        self.uvs=np.array(uvs)
    def on(self,body,stuff=None,tint=(1,1,1)):
        raw=body.raw
        size=np.ones(3)
        for axis,(a,b,by) in self.scales.items(): size[axis]=abs(raw[a,axis]-raw[b,axis])/by
        p=(raw[self.refs]*self.shares[...,None]).sum(1)+self.offsets*size
        p=p*TURN;p[:,1]-=body.floor;p*=body.scale
        w=(body.source.weights[self.refs]*self.shares[...,None]).sum(1)
        w=np.maximum(w,0.);w/=np.maximum(w.sum(1,keepdims=True),1e-9)
        return Part(p,self.faces,self.uvs,self.corners,w,stuff or self.name,tint)
