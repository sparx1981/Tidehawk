# Dresses a body: skin, clothes, hair, and the gear a soldier carries.
import os,functools,ctypes
import numpy as np
import meshoptimizer.simplifier as meshopt
import body as B,atlas,hands
from body import BONES,unit
from clay import Bag,Maker,Around,SLOTS,bone,tone,fold
from motion import rx,ry,rz,about

_f=ctypes.POINTER(ctypes.c_float);_u=ctypes.POINTER(ctypes.c_uint);_n=ctypes.c_size_t
meshopt.lib.meshopt_simplifyWithAttributes.argtypes=[_u,_u,_n,_f,_n,_n,_f,_n,_f,_n,ctypes.POINTER(ctypes.c_ubyte),_n,ctypes.c_float,ctypes.c_uint,_f]
meshopt.lib.meshopt_simplifyWithAttributes.restype=_n

HEAD=.40                                # Marks what the head of heads.py takes the place of.
def smooth_normals(p,faces):
    n=np.zeros_like(p)
    for k in (3,4):
        f=np.array([x for x in faces if len(x)==k])
        if len(f):
            m=np.cross(p[f[:,2]]-p[f[:,0]],p[f[:,3 if k==4 else 1]]-p[f[:,1 if k==4 else 0]])
            if k==3: m=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])
            for c in range(k): np.add.at(n,f[:,c],m)
    return unit(n)

class Shape:
    """A mesh with a light version of itself. Every point of the light one is a point of the full one."""
    def __init__(self,faces,corners,uvs,spots,target,importance=None,firm=False):
        self.faces=faces;at={};self.point=[];self.corner=[];tris=[];self.home=[]
        for k,(f,c) in enumerate(zip(faces,corners)):
            ids=[]
            for i,j in zip(f,c):
                key=(i,j)
                if key not in at: at[key]=len(self.point);self.point.append(i);self.corner.append(j);self.home.append(k)
                ids.append(at[key])
            for q in range(1,len(ids)-1): tris.append((ids[0],ids[q],ids[q+1]))
        self.point=np.array(self.point);self.corner=np.array(self.corner);self.home=np.array(self.home);tris=np.array(tris,np.uint32)
        self.full=tris
        if target and len(tris)>target:
            p=np.asarray(spots,np.float32)[self.point]
            if importance is not None: p=p*np.asarray(importance(p),np.float32)
            p=np.ascontiguousarray(p,np.float32);attr=np.ascontiguousarray(np.asarray(uvs)[self.corner],np.float32)
            out=np.zeros(tris.size,np.uint32)
            count=meshopt.simplify_with_attributes(out,tris.reshape(-1).copy(),p,attr,np.array([.12,.12],np.float32),target_index_count=int(target*3),target_error=1.,options=meshopt.SIMPLIFY_LOCK_BORDER if firm else 0)
            tris=out[:count].reshape(-1,3)
        self.tris=tris.astype(int);self.uv=np.asarray(uvs)[self.corner]

class Closet:
    """Everything that does not depend on who wears it."""
    def __init__(self,source,packs,sheet,hairs):
        self.s=source;self.packs=packs;self.sheet=sheet;self.hairs=hairs;self.zones={};self.cloth={}
        self.ref={"m":B.Body(source,B.mix(1.,.1,.55,.5,{"caucasian":1.}),1.78),"f":B.Body(source,B.mix(0.,.1,.5,.5,{"caucasian":1.}),1.68)}
        for name in atlas.CLOTHES: self.cloth[name]=B.Cloth(os.path.join(packs,atlas.CLOTHES[name][0]))
        for name in atlas.HAIR: self.cloth["hair "+name]=B.Cloth(atlas.hair_folder(packs,name))
        self.cloth["eyes"]=B.Cloth(os.path.join(packs,"system/eyes/low-poly"))
    def fill(self):
        for name in atlas.CLOTHES: self.zones[name]=atlas.dress(self.sheet,self.packs,name,self.cloth[name])
        atlas.skins(self.sheet,self.packs,atlas.face_maps(self.s,self.ref["m"],1024));atlas.eyes(self.sheet,self.packs);atlas.patches(self.sheet);self.sheet.pack()
        for name in atlas.HAIR: atlas.hair(self.hairs,self.packs,name)
        self.hairs.pack()
    @functools.lru_cache(None)
    def shape(self,name,target):
        c=self.cloth[name];faces=c.faces;corners=c.corners;zone=self.zones.get(name)
        b=self.ref["f" if name in ("blouse","skirt","dress","flats") else "m"];p=c.on(b).spots
        if name=="steel":                       # The shell, its rim and the chin strap, without its nets and buckles.
            keep=sorted(k for i,isl in enumerate(atlas.islands(corners,len(c.uvs))) if i in (0,2,5,7) for k in isl)
            faces=[faces[k] for k in keep];corners=[corners[k] for k in keep];zone=[zone[k] for k in keep]
        s=Shape(faces,corners,c.uvs,p,target,None,name.startswith('hair ') or name in ('dress','skirt'));s.zone=None if zone is None else np.array([zone[k] for k in s.home]);return s
    @functools.lru_cache(None)
    def skin(self,target=5600):
        s=self.s;b=self.ref["m"];faces=[];corners=[]
        for f,c,g in zip(s.faces,s.corners,s.groups):
            if g!="body": continue
            u=s.uvs[c].mean(0)
            if (u[0]>.74 and u[1]<.145) or (u[0]<.16 and .52<u[1]<.66): continue     # The inside of the mouth and the eyes' sockets.
            faces.append(f);corners.append(c)
        head=b.joint["head"][1]-.06;box=atlas.HEAD;face=set()
        for isl in atlas.islands(corners,len(s.uvs)):
            ids=sorted({i for k in isl for i in corners[k]});u=s.uvs[ids]
            if (u[:,0]>box[0]).all() and (u[:,1]>box[1]).all() and (u[:,1]<box[3]).all(): face.update(ids)
        self.face=face
        return Shape(faces,corners,s.uvs,b.spots,target,lambda p:np.where(p[:,1:2]>head,2.3,np.where(np.abs(p[:,:1])>.40,1.5,.75)))

class Person:
    def __init__(self,closet,spec):
        self.closet=closet;self.spec=spec;s=closet.s;sheet=closet.sheet
        g=spec.get
        shape=B.mix(g("sex",1.),g("age",.1),g("muscle",.6),g("weight",.5),g("roots",{"african":.5,"caucasian":.5}))
        shape.update(face(s,g("face",1),g("sex",1.)));self.body=b=B.Body(s,shape,g("tall",1.78))
        for side in ("_l","_r"): hands.bend(b,side,g("hands",("loose","loose"))[side=="_r"])
        self.coarse=np.hstack([b.coarse(s.weights),np.zeros((len(s.weights),1))])
        self.bag=Bag();self.strands=Bag();self.maker=Maker(self.bag,sheet)
        self.hides=set();self.worn=[];self.cloths=[]
        for name,*_ in spec["wear"]: self.hides|=closet.cloth[name].hides
        self.around=None
        for item in spec["wear"]: self.wear(*item)
        self.torso();self.skin()
        for item in g("gear",()): getattr(self,item[0])(*item[1:])
        if g("hat"): k=len(self.bag.v);getattr(self,g("hat")[0])(*g("hat")[1:]);self.felt(k)
        self.locks=[]
        if g("hair"): self.hair(*g("hair"))
        if g("brows",True) and not g("covered"): self.hair(g("brow","brows"),g("hair",("",g("browtone","1b1512")))[1],220)
    def lift(self,w): return np.hstack([self.body.coarse(w),np.zeros((len(w),1))])
    def wear(self,name,tints,target):
        """tints gives the colour of each zone."""
        c=self.closet.cloth[name];shape=self.closet.shape(name,target);part=c.on(self.body);p=part.spots;n=smooth_normals(p,c.faces)
        if name=="straw": p,n=self.brim(p,n)
        if name=="steel": c0=p.mean(0);p=c0+(p-c0)*[1.09,1.10,1.09]+[0,-.010,.003]
        if name=="overalls":
            under=np.zeros(len(p),bool)
            for f,z in zip(c.faces,self.closet.zones[name]): under[f]|=z=="shirt"
            p=p-n*(under*.0045)[:,None]
        w=self.lift(part.weights)
        if name in ("straw","cap","steel"): w=np.broadcast_to(bone("head"),w.shape)
        i=shape.point;colors=np.array([tone(tints.get(z,tints.get("*","808080"))) for z in shape.zone])
        # Folds under the arms and between the legs are darker in the shade pass, not here.
        self.bag.add(p[i],n[i],self.closet.sheet.place(name,shape.uv),colors,w[i],shape.tris,.5)
        if name not in ("straw","cap","steel","boots","shoes","flats"): self.worn.append((p,w))
        if name not in ("straw","cap","steel"): self.cloths.append((p,c.faces))
    def brim(self,p,n):
        """A farmer's hat: the fedora with a wide, slightly drooping brim."""
        h=self.body.joint["head"];c=p.mean(0);r=p-c;q=np.hypot(r[:,0],r[:,2]);edge=np.percentile(q,58);k=np.clip((q-edge)/(q.max()-edge),0,1)
        out=p.copy();out[:,0]+=r[:,0]*k*.55;out[:,2]+=r[:,2]*k*.48;out[:,1]-=.022*k*k;return out,n
    def torso(self):
        """What gear lies on."""
        b=self.body;self.tall=b.tall/1.78
        skin=self.closet.s;use=sorted({i for f,g in zip(skin.faces,skin.groups) if g=="body" for i in f});P=[b.spots[use]];W=[self.coarse[use]]
        for p,w in self.worn: P.append(p);W.append(w)
        P=np.concatenate(P);W=np.concatenate(W);arm=[SLOTS.index(x+s) for x in ("upperarm","lowerarm","hand") for s in ("_l","_r")];leg=[SLOTS.index(x+s) for x in ("calf","foot","ball") for s in ("_l","_r")]
        trunk=W[:,arm].sum(1)<.30;keep=trunk&(W[:,leg].sum(1)<.1);self.cloud=(P,W)
        j=b.joint;self.hip=j["pelvis"][1];self.neck=j["neck"][1];z=.5*(j["chest"][2]+j["spine"][2])-.01
        w=W[keep].copy();w[:,arm]=0;w/=w.sum(1,keepdims=True)
        self.around=Around(P[keep],w,self.hip-.16,self.neck+.02,(0.,z))
    def near(self,p):
        """The weights of the closest clothes."""
        P,W=self.cloud;out=[]
        for q in np.atleast_2d(p): d=((P-q)**2).sum(1);i=np.argpartition(d,4)[:4];k=1/(d[i]+1e-5);out.append((W[i]*k[:,None]).sum(0)/k.sum())
        return np.array(out)
    def covered(self):
        """Skin that lies under cloth."""
        from mathutils.bvhtree import BVHTree
        s=self.closet.s;b=self.body;faces=[f for f,k in zip(s.faces,s.groups) if k=="body"];n=smooth_normals(b.spots,faces);V=[];F=[];k=0
        for p,f in self.cloths: V+=p.tolist();F+=[tuple(i+k for i in q) for q in f];k+=len(p)
        tree=BVHTree.FromPolygons(V,F);under=np.zeros(len(b.spots),bool)
        for i in sorted({i for f in faces for i in f}): under[i]=tree.ray_cast((b.spots[i]-n[i]*.012).tolist(),n[i].tolist(),.040)[0] is not None
        open_=np.zeros(len(under),bool)
        for f in faces:
            if not under[f].all(): open_[f]=True
        return under&~open_,under
    def felt(self,k):
        """The hat as something hair can lie under. k is where it starts in the bag."""
        from mathutils.bvhtree import BVHTree
        start=sum(len(v) for v in self.bag.v[:k]);self.cloak=BVHTree.FromPolygons(np.concatenate(self.bag.v[k:]).tolist(),(np.concatenate(self.bag.t[k:])-start).tolist())
    def tuck(self,p,h):
        """Hair that would come out through the hat goes under it. Says what is hidden there."""
        out=p.copy();hidden=np.zeros(len(p),bool)
        for i,q in enumerate(p):
            d=q-h;l=np.linalg.norm(d);d/=l;at=self.cloak.ray_cast(h.tolist(),d.tolist(),.30)
            if at[0] is None: continue
            hidden[i]=True
            if at[3]<l+.004: out[i]=h+d*max(.06,at[3]-.006)
        return out,hidden
    def crush(self,p):
        """A soft hat presses on the head, so that no skin comes through it."""
        if (self.spec.get("hat") or ("",))[0] not in ("cap","straw"): return p.copy()
        k=np.clip((p[:,1]-self.body.tall+.108)/.026,0,1);h=self.body.joint["head"];p=p.copy();p[:,0]*=1-.085*k*k*(3-2*k);p[:,2]=h[2]+(p[:,2]-h[2])*(1-.05*k*k*(3-2*k));return p
    def skin(self):
        b=self.body;s=self.closet.s;g=self.spec.get;sheet=self.closet.sheet;shape=self.closet.skin()
        n=smooth_normals(b.spots,[f for f,k in zip(s.faces,s.groups) if k=="body"]);hide=np.zeros(len(b.spots),bool);hide[list(self.hides)]=True;deep,under=self.covered();hide|=deep
        cover=g("covered")
        hw=self.coarse[:,SLOTS.index("head")]+self.coarse[:,SLOTS.index("neck")]
        if cover=="all": hide|=hw>.5
        i=shape.point;t=shape.tris;t=t[~hide[i[t]].all(1)];self.head_skin=(shape,n)
        if g("hat"):                            # Nobody sees the scalp under a hat.
            rim=b.tall-{"steel":.062,"tactical":.080,"flight":.065,"cap":.070,"straw":.062,"hood":.040,"beret":.040,"peaked":.046}[g("hat")[0]];t=t[~(b.spots[i[t]][:,:,1]>rim).all(1)]
        wool=[x for x in g("gear",()) if x[0]=="balaclava"]
        if wool: gone=set(map(tuple,self.woollen(*wool[0][2:])[0]));t=np.array([q for q in t if tuple(q) not in gone])
        used=np.unique(t);at=np.zeros(len(i),int);at[used]=np.arange(len(used));t=at[t]
        i=i[used];uv=shape.uv[used]
        inside=np.array([c in self.closet.face for c in shape.corner[used]])
        name=g("skin","m1");place=np.where(inside[:,None],sheet.place("head "+name,uv),sheet.place("body "+name,uv))
        color=np.broadcast_to(tone(g("tan","808080")),(len(i),3)).copy()
        w=self.coarse[i];handy=w[:,[SLOTS.index("hand"+x) for x in ("_l","_r")]].sum(1)
        p=self.crush(b.spots[i]);m=n[i];p-=m*(np.where(hide|under,.008,0.)[i])[:,None]     # Nothing shows through the cloth.
        if g("gloves"):
            low=(uv[:,1]<.1984)&(uv[:,0]<.78)&(handy>.25);place=np.where(low[:,None],sheet.place("gloves",uv),place);color[low]=tone(g("gloves"));p[low]+=m[low]*.0022
        self.skin_part=len(self.bag.v);self.bag.add(p,m,place,color,w,t,np.where(inside,HEAD,.5));self.under=hide|under;self.gone=hide
        # Eyes
        if cover!="all":
            c=self.closet.cloth["eyes"];e=c.on(b);sh=self.closet.shape("eyes",0);m=smooth_normals(e.spots,c.faces)
            self.bag.add(e.spots[sh.point],m[sh.point],sheet.place("eye "+g("eyes","brown"),sh.uv),tone("808080"),bone("head"),sh.tris,HEAD)
    def hair(self,name,color,target=1700):
        c=self.closet.cloth["hair "+name];sh=self.closet.shape("hair "+name,target);part=c.on(self.body);p=part.spots;n=smooth_normals(p,c.faces)
        if name.startswith("brows"): p=p+n*.0012;w=np.broadcast_to(bone("head"),(len(p),len(SLOTS)))
        else: w=self.lift(part.weights)
        if name in ("tail","braid"): p=p+n*.0055
        # Hair is lit as a whole, not strand by strand.
        h=self.body.joint["head"]+[0,.07,-.01];round_=unit(p-h);n=unit(n*.45+round_*.75)
        t=sh.tris;hat=self.spec.get("hat")
        if hat and not name.startswith("brows"):  # Only what shows below the hat.
            p,hidden=self.tuck(p,h);t=t[~hidden[sh.point][t].all(1)]
        if not name.startswith("brows"): self.roots(p,color,hat)
        self.strands.add(p[sh.point],n[sh.point],self.closet.hairs.place(name,sh.uv),tone(color),w[sh.point],t,.5)
        if not name.startswith("brows"):        # All of it, for close up.
            full=self.closet.shape("hair "+name,0);t=full.tris
            if hat: t=t[~hidden[full.point][t].all(1)]
            self.locks.append((name,color,p[full.point],n[full.point],full.uv,w[full.point],t))

    def roots(self,p,color,hat):
        """The scalp under the hair takes its colour, so no skin shines through between the strands."""
        from mathutils.kdtree import KDTree
        tree=KDTree(len(p));[tree.insert(q,i) for i,q in enumerate(p.tolist())];tree.balance();cube=self.closet.s.cubes;b=self.body
        e=.5*(b.spots[cube["joint-l-eye"]].mean(0)+b.spots[cube["joint-r-eye"]].mean(0));ear=b.joint["head"][2];v=self.bag.v[self.skin_part];c=self.bag.c[self.skin_part];w=self.bag.w[self.skin_part][:,SLOTS.index("head")]
        for i in np.flatnonzero(w>.55):
            r=v[i]-e
            if not (r[1]>.052 or v[i][2]>ear-.005 and r[1]>-.075): continue
            k=np.clip((.030-tree.find(v[i].tolist())[2])/.012,0,1)
            c[i]=c[i]*(1-k)+tone(color)*.9*k

    # ---- Gear, placed on the clothes ----

    def y(self,share): return self.hip+(self.neck-self.hip)*share
    def plate(self,y0,y1,a0,a1,thick,color,stuff="molle",rows=7,cols=9,dip=None):
        """A panel that follows the chest. dip lowers its top edge by direction."""
        m=self.maker;A=self.around;m.frame().on(lambda p:A.weights(p));a=np.linspace(a0,a1,cols);P=[]
        for k in np.linspace(0,1,rows):
            top=y1-(0 if dip is None else dip(a));y=y0+(top-y0)*k;edge=thick*min(1.,.35+4*min(k,1-k));side=np.clip(np.minimum(a-a0,a1-a)*9+.35,0,1);P.append(A.out(y,a,0.)+A.facing(y,a)*(edge*side)[:,None])
        P=np.array(P);n=np.cross(P[1,0]-P[0,0],P[0,1]-P[0,0]);out=A.facing(y0,a0);m.grid(P,color,stuff,flip=np.cross(P[0,1]-P[0,0],P[1,0]-P[0,0]).dot(out)<0)
        inner=lambda y,a:A.out(y,a,-.012)
        for edge,pts in ((P[0],inner(np.full(cols,y0),a)),(P[-1],inner(y1-(0 if dip is None else dip(a)),a)),(P[:,0],inner(P[:,0,1],np.full(rows,a0))),(P[:,-1],inner(P[:,-1,1],np.full(rows,a1)))):
            q=np.array([edge,pts]);mid=q.mean((0,1));c=P.mean((0,1));nrm=np.cross(q[0,1]-q[0,0],q[1,0]-q[0,0]);m.grid(q,color,stuff,flip=nrm.dot(mid-c)<0)
    def pouch(self,y,a,size,color,stuff="cordura",flap=True,off=0.):
        """size: across, up, out."""
        m=self.maker;A=self.around;R=A.basis(y,a);o=A.out(y,a)+R[:,2]*(size[2]/2+off);w=A.weights(o[None])[0];m.frame(o,R).on(w)
        m.box((0,0,0),size,color,stuff,bevel=.008,taper=(.94,.92))
        if flap: m.box((0,size[1]*.30,size[2]*.06),(size[0]*1.05,size[1]*.44,size[2]*1.05),tone(color)*.90,stuff,bevel=.007);m.box((0,size[1]*.06,size[2]*.60),(.016,.022,.006),"2a2925","plain")
        m.frame()
    def column(self,x,y,back,lift):
        """Points on the clothes at this distance from the middle, in front or behind."""
        A=self.around;y=np.asarray(y,float);a=np.zeros(len(y))+(np.pi if back else 0.)
        for _ in range(6): r=np.maximum(A._at(A.R,y,a),.03);t=np.arcsin(np.clip((x-A.axis[0])/r,-.95,.95));a=np.pi-t if back else t
        return A.out(y,a)+A.facing(y,a)*lift
    def strap(self,x,y0,y1,wide,color,stuff="cordura",lift=.016):
        """Over the shoulder: up the front from y0, and down the back to y1."""
        A=self.around;P,W=self.cloud;y=self.y;rim=y(.84)
        front=self.column(x,np.linspace(y0,rim,max(2,int((rim-y0)/.055)+1)),False,lift);back=self.column(x,np.linspace(rim,y1,max(2,int((rim-y1)/.055)+1)),True,lift)
        arm=W[:,[SLOTS.index(k) for k in ("upperarm_l","upperarm_r")]].sum(1);up=W[:,SLOTS.index("head")]+.6*W[:,SLOTS.index("neck")];Q=P[(np.abs(P[:,0]-x)<.028)&(P[:,1]>rim-.05)&(arm<.6)&(up<.2)];c=np.array([rim,.5*(front[-1,2]+back[0,2])])
        d=Q[:,1:]-c;th=np.arctan2(-d[:,1],d[:,0]);r=np.hypot(d[:,0],d[:,1]);over=[]
        for t in np.radians([58,30,2,-26,-54]):    # 0 is straight up, forward is positive.
            near=r[np.abs(th-t)<.30];q=(near.max() if len(near) else .09)+lift*.9;over.append([x,c[0]+q*np.cos(t),c[1]-q*np.sin(t)])
        s=np.concatenate([front,over,back]);m=s.copy();m[1:-1]=.6*s[1:-1]+.2*(s[:-2]+s[2:]);m[:,0]=x+(m[:,0]-x)*.5
        self.ribbon(m,wide,color,stuff,np.array([0.,rim-.10,c[1]]))
    def ribbon(self,s,wide,color,stuff,middle,thick=.007):
        """A flat band whose outside looks away from the middle."""
        s=np.asarray(s,float);d=unit(np.gradient(s,axis=0));out=s-middle;out[:,0]*=.25;n=unit(out-d*(out*d).sum(1)[:,None]);r=np.cross(d,n);h=wide/2
        P=np.stack([s-r*h-n*thick,s-r*h*.94,s+r*h*.94,s+r*h-n*thick],1);m=self.maker.frame().on(self.near);m.grid(P,color,stuff,flip=np.cross(P[1,2]-P[1,1],P[2,1]-P[1,1]).dot(n[1])<0)
    def vest(self,color,trim=None,mags=3,sides=True,heavy=False):
        y=self.y;trim=trim or tone(color)*.88;t=.030 if heavy else .020
        neck=lambda a:.055*np.exp(-(a/.45)**2)+.05*np.clip(np.abs(a)-.55,0,1)**1.
        back=lambda a:.03*np.exp(-(a/.5)**2)
        self.plate(y(.20),y(.86),-.95,.95,t,color,dip=neck,rows=8,cols=11);self.plate_back(y(.20),y(.90),.92,t,color,back)
        for s in (-1,1):
            self.plate(y(.20),y(.46),s*1.45-.62,s*1.45+.62,t*.62,trim,"cordura",4,8);self.strap(s*.088,y(.74),y(.78),.056,trim,lift=.024 if not heavy else .032)
        for k in range(mags):
            a=(k-(mags-1)/2)*.40;self.pouch(y(.40),a,(.066,.135,.036),trim,off=t)
        if sides:
            self.pouch(y(.33),1.18,(.075,.105,.045),trim,off=t*.6);self.pouch(y(.33),-1.22,(.09,.12,.05),trim,off=t*.6);self.pouch(y(.66),-.52,(.05,.085,.028),"2b2c28","plain",False,off=t)
            self.maker.frame()
    def plate_back(self,y0,y1,a,thick,color,dip):
        A=self.around;turned=lambda q:np.pi-q
        m=self.maker;m.frame().on(lambda p:A.weights(p));cols=11;rows=8;q=np.linspace(-a,a,cols);P=[]
        for k in np.linspace(0,1,rows):
            y=y0+(y1-dip(q)-y0)*k;edge=thick*min(1.,.35+4*min(k,1-k));side=np.clip(np.minimum(q+a,a-q)*9+.35,0,1);P.append(A.out(y,np.pi+q)+A.facing(y,np.pi+q)*(edge*side)[:,None])
        P=np.array(P);out=A.facing(y0,np.pi-a);m.grid(P,color,"molle",flip=np.cross(P[0,1]-P[0,0],P[1,0]-P[0,0]).dot(out)<0)
        for edge in (P[0],P[-1],P[:,0],P[:,-1]):
            ang=np.arctan2(edge[:,0]-A.axis[0],-(edge[:,2]-A.axis[1]));pts=A.out(edge[:,1],ang,-.012);e=np.array([edge,pts]);nrm=np.cross(e[0,1]-e[0,0],e[1,0]-e[0,0]);m.grid(e,color,"molle",flip=nrm.dot(e.mean((0,1))-P.mean((0,1)))<0)
    def belt(self,color="2e2a22",pouches=True):
        y=self.y(.085);A=self.around;m=self.maker.frame().on(lambda p:A.weights(p));a=np.linspace(-np.pi,np.pi,29)
        P=np.array([A.out(y+h,a,o) for h,o in ((-.028,.002),(-.024,.012),(.0,.014),(.024,.012),(.028,.002))]);m.grid(P,color,"cordura",flip=np.cross(P[2,1]-P[2,0],P[3,0]-P[2,0]).dot(A.facing(y,-np.pi))<0,wrap=True)
        self.pouch(y,0.,(.055,.042,.012),"4a4b48","metal",False,off=.010)
        if pouches:
            for s in (-1,1): self.pouch(y-.035,s*1.35,(.085,.10,.05),color)
            self.pouch(y-.05,1.95,(.10,.13,.055),color)
    def pack(self,kind,color):
        A=self.around;y=self.y;m=self.maker;z=A.out(y(.55),np.pi)[2]+.018;w=A.weights(np.array([[0.,y(.6),z]]))[0];m.on(w).frame((0,y(.55),z))
        dark=tone(color)*.84
        if kind in ("radio","medic","rucksack","light"):
            size={"radio":(.31,.42,.15),"medic":(.33,.43,.17),"rucksack":(.32,.44,.18),"light":(.26,.33,.10)}[kind];d=size[2]
            m.box((0,0,d/2),size,color,"cordura",bevel=.032,taper=(.90,.86))
            m.box((0,size[1]*.40,d*.50),(size[0]*.94,size[1]*.22,d*1.02),dark,"cordura",bevel=.030)
            if kind!="medic":
                for x in (-.27,.27): m.box((x*size[0],-size[1]*.20,d+.016),(size[0]*.40,size[1]*.44,.05),dark,"cordura",bevel=.014);m.box((x*size[0],-size[1]*.06,d+.040),(size[0]*.42,size[1]*.14,.012),color,"cordura")
            for x in (-.30,.30): m.box((x*size[0],.02,d*.52),(.022,size[1]*1.03,d*1.06),tone(color)*.70,"cordura",bevel=.004)
            if kind=="rucksack": m.tube([(-.20,size[1]*.56,d*.45),(.20,size[1]*.56,d*.45)],.062,tone(color)*1.18,"cordura",12)
            if kind=="medic":
                for a,b in (((.17,.052,.008),0),((.052,.17,.008),0)): m.box((0,.015,d*.94),a,"2f9d84","plain")
                m.tube([(-.17,-size[1]*.56,d*.5),(.17,-size[1]*.56,d*.5)],.058,"b9b6a2","cordura",12)
            if kind=="radio":
                m.box((.03,size[1]*.47,d*.5),(.19,.06,.10),"33352c","paint");m.tube([(.11,size[1]*.47,d*.5),(.11,size[1]*.47+.16,d*.5)],.011,"23231f");m.tube([(.11,size[1]*.47+.16,d*.5),(.115,size[1]*.47+.60,d*.5+.02),(.13,size[1]*.47+1.02,d*.5+.06)],[.006,.0045,.003],"1c1c1a",sides=6)
                m.ball((.13,size[1]*.47+1.03,d*.5+.06),.014,"ffd05a","plain",a=0.,rings=4,sides=6)
        elif kind=="tanks":
            for x in (-.092,.092):
                m.tube([(x,-.20,.10),(x,-.17,.10),(x,.17,.10),(x,.21,.10),(x,.225,.10)],[.045,.080,.080,.052,.024],color,"paint",14);m.tube([(x,.225,.10),(x,.28,.10)],.016,"3a3935")
                for h in (-.10,.10): m.tube([(x,h-.012,.10),(x,h+.012,.10)],.084,"3a3935","metal",14)
            m.tube([(-.092,.27,.10),(.092,.27,.10)],.012,"3a3935");m.box((0,0,.03),(.24,.36,.03),"2f2d28","cordura",bevel=.01)
        elif kind=="axe":
            R=rz(41);m.tube([R@np.array([0,-.34,0])+[0,0,.04],R@np.array([0,.34,0])+[0,0,.04]],[(.016,.012),(.018,.013)],"7a5230","wood",8)
            m.box(R@np.array([.05,.30,0])+[0,0,.04],(.14,.11,.022),"8a8d8c","metal",turn=R,taper=(.8,.5),bevel=.004)
        m.frame()
        if kind not in ("axe",):
            for s in (-1,1): self.strap(s*.108,self.y(.52),self.y(.66),.040,tone(color)*.72,lift=.038)
    def pouch_row(self,color):
        """A chest rig without plates."""
        y=self.y;self.plate(y(.34),y(.60),-1.0,1.0,.012,color,"cordura",4,11)
        for k in range(4): self.pouch(y(.47),(k-1.5)*.42,(.062,.120,.034),color,off=.010)
        for s in (-1,1): self.strap(s*.088,y(.56),y(.40),.036,tone(color)*.85,lift=.012)
    def bandolier(self,color="3a3226"):
        A=self.around;y=self.y;t=np.linspace(0,1,24);a=np.linspace(1.0,-1.25,24);h=y(.98)+(y(.10)-y(.98))*t
        p=A.out(h,a)+A.facing(h,a)*.030;m=self.maker.frame().on(lambda q:A.weights(q));m.tube(p,[(.030,.005)]*24,color,"cordura",6,up=[0,0,-1.])
        d=unit(np.gradient(p,axis=0));n=A.facing(h,a)
        for k in range(1,23): s=unit(np.cross(n[k],d[k]));c=p[k]+n[k]*.009;m.tube([c-s*.034,c+s*.014,c+s*.034],[.0075,.0075,.002],"c69a3d","metal",6)
    def scarf(self,color,low=-.060,high=.022,thick=.024):
        b=self.body;j=b.joint;P,W=self.cloud;nk=j["neck"]*.45+j["head"]*.55;a=np.linspace(-np.pi,np.pi,25);rows=[]
        sel=(W[:,SLOTS.index("neck")]+W[:,SLOTS.index("chest")]*.7+W[:,SLOTS.index("head")]>.45)&(np.hypot(P[:,0]-nk[0],P[:,2]-nk[2])<.115)
        A=Around(P[sel],W[sel],nk[1]-.09,nk[1]+.10,(nk[0],nk[2]),rows=12,cols=30,soft=3);rng=np.random.default_rng(3)
        for k,t in enumerate(np.linspace(0,1,7)):
            y=nk[1]+low+(high-low)*t+.014*np.cos(a)*(-1 if t<.5 else .4);r=thick*np.sin(np.pi*min(1,.14+t*.86))**.6+.005*np.sin(a*5+k*2.1)+.004*np.sin(a*9-k*3.);rows.append(A.out(y-.020*np.exp(-(a/.7)**2)*(1-t),a,r))
        P_=np.array(rows);m=self.maker.frame().on(lambda p:A.weights(p));m.grid(P_,color,"knit",flip=np.cross(P_[3,1]-P_[3,0],P_[4,0]-P_[3,0]).dot([np.sin(a[0]),0,-np.cos(a[0])])<0,wrap=True)
    def skull(self):
        """How far the head reaches in every direction from its middle."""
        if hasattr(self,"_skull"): return self._skull
        b=self.body;c=b.joint["head"]+np.array([0,.055,-.005]);i=[k for k in b.skin if self.coarse[k,SLOTS.index("head")]>.6];d=b.spots[i]-c;r=np.linalg.norm(d,axis=1)
        keep=np.abs(d[:,0])<.072;d=d[keep];r=r[keep];la=np.arcsin(d[:,1]/r);lo=np.arctan2(d[:,0],-d[:,2]);R=np.full((18,36),0.);np.maximum.at(R,(np.clip(((la/np.pi+.5)*18).astype(int),0,17),((lo/(2*np.pi)+.5)*36).astype(int)%36),r)
        for _ in range(12): g=np.maximum(np.roll(R,1,1),np.roll(R,-1,1));e=np.vstack([R[:1],R,R[-1:]]);R=np.where(R==0,np.maximum(g,np.maximum(e[:-2],e[2:])),R)
        for _ in range(3): e=np.vstack([R[:1],R,R[-1:]]);R=.4*R+.15*(np.roll(R,1,1)+np.roll(R,-1,1)+e[:-2]+e[2:])
        self._skull=(c,R);return self._skull
    def over(self,la,lo,off):
        """Points above the scalp: height angle, direction (0 is forward), and distance."""
        c,R=self.skull();la,lo=np.broadcast_arrays(np.asarray(la,float),np.asarray(lo,float));i=np.clip((la/np.pi+.5)*18-.5,0,16.999);j=(lo/(2*np.pi)+.5)*36-.5;i0=i.astype(int);j0=np.floor(j).astype(int);f=i-i0;g=j-j0
        r=(R[i0,j0%36]*(1-g)+R[i0,(j0+1)%36]*g)*(1-f)+(R[i0+1,j0%36]*(1-g)+R[i0+1,(j0+1)%36]*g)*f+off
        return c+np.stack([r*np.cos(la)*np.sin(lo),r*np.sin(la),-r*np.cos(la)*np.cos(lo)],-1)
    def cap_of(self,rim,off,color,stuff,rows=9,cols=26,lo=None,lip=.006,close=True,flare=None):
        """A shell over the head down to rim(direction), an angle."""
        lo=np.linspace(-np.pi,np.pi,cols) if lo is None else lo;m=self.maker.frame().on("head");r=rim(lo);P=[]
        for k in np.linspace(0,1,rows): la=np.pi/2*.999+(r-np.pi/2*.999)*k;P.append(self.over(la,lo,off+(0 if flare is None else flare(k,lo))))
        P=np.array(P);mid=P[rows//2,cols//2];c=self.skull()[0];wrap=abs(lo[-1]-lo[0]-2*np.pi)<1e-6
        flip=np.cross(P[rows//2,cols//2+1]-mid,P[rows//2+1,cols//2]-mid).dot(mid-c)<0;m.grid(P,color,stuff,flip=flip,wrap=wrap)
        edge=self.over(r,lo,off-.014);q=np.array([P[-1],edge]);m.grid(q,tone(color)*.6,stuff,flip=np.cross(q[0,cols//2+1]-q[0,cols//2],q[1,cols//2]-q[0,cols//2]).dot([0,-1,0])<0,wrap=wrap)
        return P
    def steel(self,color,cross=False,goggles=None):
        self.wear("steel",{"cap":color},620)
        if cross:
            m=self.maker.on("head")
            for lo in (0.,np.pi/2,-np.pi/2):
                o=self.over(.62,lo,.036);n=unit(o-self.skull()[0]);r=unit(np.cross([0,1.,0],n));m.frame(o,np.stack([r,np.cross(n,r),n],1));m.box((0,0,0),(.07,.022,.006),"2f9d84","plain");m.box((0,0,0),(.022,.07,.006),"2f9d84","plain")
            m.frame()
        if goggles: self.goggles(.50,.036,goggles)
    def tactical(self,color,visor=None,mount=True):
        rim=lambda lo:.16-.34*np.exp(-((np.abs(lo)-1.65)/.75)**2)*1.+.0*lo-.28*np.clip(np.abs(lo)-2.,0,1)
        self.cap_of(rim,.026,color,"paint",10,30);m=self.maker.on("head")
        for s in (-1,1):                      # Rails and ear covers.
            lo=np.linspace(.9,2.1,7)*s;m.frame();m.tube(self.over(np.full(7,.16),lo,.034),[(.005,.011)]*7,"1a1b1b","paint",6,up=[0,1,0])
            o=self.over(-.30,s*1.62,.024);m.frame(o,ry(-s*90));m.box((0,0,0),(.066,.084,.036),"1f2122","plain",bevel=.016);m.frame();m.tube([o+[0,-.01,-.02],o+[-s*.015,-.05,-.075],self.over(-.62,s*.16,.022)],.004,"161717","plain",6)
        if mount: o=self.over(.52,0.,.034);m.frame(o,rx(28));m.box((0,0,0),(.045,.05,.022),"161717","metal");m.box((0,.01,-.018),(.026,.03,.02),"232424","metal");m.frame()
        o=self.over(.74,np.pi,.034);m.frame(o,rx(-44));m.box((0,0,0),(.07,.045,.022),"232625","paint",bevel=.007);m.frame()
        if visor: self.lens(.10,-.24,1.02,.026,visor)
    def flight(self,color,visor="1a1612",mark=None,down=True):
        """A pilot's helmet with a dark visor, a boom microphone and a chin strap."""
        rim=lambda lo:np.where(np.abs(lo)<1.02,.42,.42-1.02*np.clip((np.abs(lo)-1.02)/.30,0,1)+.14*np.clip(np.abs(lo)-2.,0,1))
        self.cap_of(rim,.034,color,"plain",11,38,flare=lambda k,lo:.014*np.exp(-((np.abs(lo)-1.57)/.45)**2)*np.clip(k*1.6-.6,0,1));m=self.maker.on("head")
        if mark:
            for x in (-.016,.016): m.frame();lo=np.linspace(.50,1.57,9);p=np.concatenate([self.over(lo,np.zeros(9),.0375)+[x,0,0],self.over(lo[::-1][1:],np.full(8,np.pi),.0375)+[x,0,0]]);m.tube(p,[(.009,.0016)]*17,mark,"plain",6,up=[0,1,.01])
        self.lens(.44,-.20,1.06,.038,visor,rim=True) if down else self.lens(.95,.48,1.06,.043,visor,rim=True)
        o=self.over(-.42,-1.25,.030);m.frame();m.tube([o,self.over(-.62,-.72,.040),self.over(-.60,-.14,.026)],[.004,.004,.003],"161717","metal",6);m.ball(self.over(-.60,-.10,.024),(.014,.010,.010),"121212","cordura",rings=4,sides=8)
        for s in (-1,1): m.ball(self.over(-.22,s*1.60,.040),(.014,.050,.044),tone(color)*.85,"plain",rings=5,sides=12)
        self.chin("1e1d1a")
    def chin(self,color):
        m=self.maker.frame().on("head");p=[self.over(-.35-.55*np.sin(k*np.pi/10),1.45-.29*k,.008+.006*np.sin(k*np.pi/10)) for k in range(11)];m.tube(p,[(.009,.0022)]*11,color,"cordura",6,up=[0,0,-1.])
    def lens(self,top,low,wide,off,color,rim=False,glow=None):
        """Dark glass in front of the eyes, curved like the face."""
        lo=np.linspace(-wide,wide,13);m=self.maker.frame().on("head");c=self.skull()[0];P=[]
        for k in np.linspace(0,1,5):
            la=top+(low-top)*k+.10*k*np.cos(lo*1.4)*0;q=self.over(la,lo*(1-.10*k*k),off);flat=self.over(top,lo,off);P.append(c+unit(q-c)*(.55*np.linalg.norm(q-c,axis=1)+.45*np.linalg.norm(flat-c,axis=1).mean())[:,None])
        P=np.array(P);m.grid(P,color,"glass",flip=np.cross(P[2,7]-P[2,6],P[3,6]-P[2,6]).dot(P[2,6]-c)<0)
        m.grid(P-unit(P-c)*.004,tone(color)*.5,"glass",flip=np.cross(P[2,7]-P[2,6],P[3,6]-P[2,6]).dot(P[2,6]-c)>0)
        if rim: m.tube(P[-1],.003,"141414","plain",6);m.tube(P[0],.005,"141414","plain",6)
    def goggles(self,la=-.02,off=.018,color="2b2418"):
        m=self.maker.frame().on("head");lo=np.linspace(-np.pi,np.pi,29);m.tube(self.over(np.full(29,la+.05),lo,off-.006),[(.015,.003)]*29,"2e2c27","cordura",6,up=[0,1,0],caps=False)
        c=self.skull()[0];q=np.linspace(-.66,.66,11);ring=[];P=[]
        for k in np.linspace(-1,1,5): P.append(self.over(la+k*.155*np.clip(1.15-np.abs(q)*.55,0,1)+.04*np.exp(-(q/.14)**2)*(k<0),q,off+.014))
        P=np.array(P);m.grid(P,color,"glass",flip=np.cross(P[2,6]-P[2,5],P[3,5]-P[2,5]).dot(P[2,5]-c)<0);loop=np.concatenate([P[0],P[1:,-1],P[-1][::-1][1:],P[1:-1,0][::-1],P[0][:1]]);m.tube(loop-unit(loop-c)*.006,[(.0055,.011)]*len(loop),"24231f","plain",6,caps=False,up=[0,0,1.])
    def woollen(self,eyes=(.016,-.030)):
        """The part of the head that the wool covers, and where the wool lies."""
        shape,n=self.head_skin;b=self.body;p=b.spots.copy();hw=self.coarse[:,SLOTS.index("head")]+self.coarse[:,SLOTS.index("neck")]
        cube=self.closet.s.cubes;e=.5*(b.spots[cube["joint-l-eye"]].mean(0)+b.spots[cube["joint-r-eye"]].mean(0));c,_=self.skull()
        # Ears lie flat under the wool.
        d=p-c;ear=(np.abs(d[:,0])>.066)&(hw>.6);q=p+n*.0045;q[ear,0]=c[0]+np.sign(d[ear,0])*(.066+.18*(np.abs(d[ear,0])-.066)+.0045)
        r=p-e;hole=(r[:,1]<eyes[0]+.012)&(r[:,1]>eyes[1])&(np.abs(r[:,0])<.062)&(r[:,2]<.075)
        i=shape.point;t=shape.tris;ok=(hw[i[t]]>.55).all(1)&(p[i[t]][:,:,1]>b.joint["neck"][1]-.01).all(1)&~hole[i[t]].any(1);return t[ok],q
    def balaclava(self,color,*eyes):
        """The head again, a little larger and in wool, open around the eyes."""
        t,q=self.woollen(*eyes);shape,n=self.head_skin;hat=self.spec.get("hat")
        if hat: t=t[~(q[shape.point[t]][:,:,1]>self.body.tall-.060).all(1)]
        c,_=self.skull();used=np.unique(t);at=np.zeros(len(shape.point),int);at[used]=np.arange(len(used));i=shape.point[used]
        v=q[i];u=np.c_[np.arctan2(v[:,0]-c[0],-(v[:,2]-c[2]))*.10,v[:,1]]/.20;self.bag.add(v,n[i],self.closet.sheet.place("knit",fold(u)),tone(color),self.coarse[i],at[t],.5)
    def gasmask(self,color="2b2b28"):
        m=self.maker.on("head").frame();e=self.over(.02,0.,.0);c=self.skull()[0];lo=np.linspace(-1.15,1.15,13);P=np.array([self.over(.24-k*1.18,lo*(1-.34*k*k),.012+.020*np.sin(np.pi*min(1,k*1.1))) for k in np.linspace(0,1,7)])
        m.grid(P,color,"leather",flip=np.cross(P[3,7]-P[3,6],P[4,6]-P[3,6]).dot(P[3,6]-c)<0)
        for s in (-1,1): o=self.over(-.07,s*.36,.026);n=unit(o-c);m.tube([o-n*.012,o+n*.006],[.031,.029],"1b1b1a","metal",14);m.ball(o+n*.004,(.026,.026,.010),"4f6a5a","glass",turn=ry(-np.degrees(np.arctan2(n[0],-n[2]))),rings=4,sides=12)
        o=self.over(-.52,0.,.036);n=unit(o-c);m.tube([o-n*.01,o+n*.030],[.036,.034],"3b3c36","paint",14);m.tube([o+n*.030,o+n*.052],[.044,.044],"56583f","paint",16)
        o=self.over(-.44,.62,.026);n=unit(o-c);m.tube([o,o+n*.030],[.034,.034],"56583f","paint",14)
        for la in (.05,.45): q=np.linspace(-np.pi,np.pi,25);m.tube(self.over(np.full(25,la),q,.010),[(.011,.003)]*25,"262521","cordura",6,caps=False,up=[0,1,0])
    def hood(self,color,wrap="c9b28a"):
        """Loose cloth over the head and shoulders, open at the face."""
        rim=lambda lo:np.where(np.abs(lo)<.95,.34,.34-1.50*np.clip((np.abs(lo)-.95)/.55,0,1)**.8);self.cap_of(rim,.017,color,"knit",11,34,flare=lambda k,lo:.004*np.sin(lo*7)+.006*np.sin(lo*3+k*5));self.scarf(wrap,-.065,.035,.030)
    def cap(self,color): self.wear("cap",{"cap":color},1700)
    def straw(self,color): self.wear("straw",{"cap":color},1300)
    def beret(self,color,badge="c69a3d",side=1.):
        """Soft wool, pulled down over one ear."""
        self.cap_of(lambda lo:.40+.10*np.cos(lo),.010,color,"knit",13,38,flare=lambda k,lo:.010*np.sin(np.pi*min(1.,k))+.040*np.sin(np.pi*np.clip(k*1.05,0,1))*np.clip(.30+.70*np.cos(lo-side*1.75),0,1))
        m=self.maker.on("head").frame();lo=np.linspace(-np.pi,np.pi,33);m.tube(self.over(.40+.10*np.cos(lo),lo,.008),[(.008,.005)]*33,"1b1a19","leather",6,caps=False,up=[0,1,0]);o=self.over(.66,-side*.34,.026);m.ball(o,(.015,.019,.008),badge,"metal",rings=5,sides=10)
    def peaked(self,color,band="1d1d1c",badge="c69a3d"):
        """An officer's cap: a stiff band, a wide crown that rises in front, and a dark peak."""
        m=self.maker.on("head").frame();lo=np.linspace(-np.pi,np.pi,41);base=self.over(np.full(41,.34),lo,.010);c=self.skull()[0];out=unit((base-c)*[1.,0,1.]);f=(.5+.5*np.cos(lo))[:,None];up=np.array([0,1.,0]);base=base*[1,0,1]+up*(base[:,1].mean()-.010*(1-f));top=base+up*.036
        def sheet(P,tint,stuff): P=np.array(P);k=len(P)//2;i=20;n=np.cross(P[k,i+1]-P[k,i],P[min(k+1,len(P)-1),i]-P[k,i] if k+1<len(P) else P[k,i]-P[k-1,i]);m.grid(P,tint,stuff,flip=n.dot(out[i])<0,wrap=True)
        sheet([top,base+up*.018+out*.001,base],band,"cordura");rise=up*(.022+.030*f);wide=top+rise+out*.034;mid=wide.mean(0)+up*.006
        sheet([top+rise*.55+out*.026,top-up*.004-out*.001],color,"cordura");sheet([wide+up*.010-out*.008,wide,top+rise*.55+out*.026],color,"cordura")
        P=np.array([mid*(1-k)+(wide+up*.010-out*.008)*k+up*.006*(1-k*k) for k in (0.,.35,.7,1.)]);m.grid(P,color,"cordura",flip=np.cross(P[1,21]-P[1,20],P[2,20]-P[1,20]).dot(up)<0,wrap=True)
        q=np.linspace(-.98,.98,15);b=self.over(np.full(15,.34),q,.008)*[1,0,1]+up*base[20,1];d=unit((b-c)*[1.,0,1.]);reach=.060*np.clip(np.cos(q*1.45),0,1)**.55
        P=np.array([b+d*(reach*k)[:,None]-up*(.030*k*k+.006*k)+up*.004*(1-k) for k in (0.,.4,.75,1.)])
        for lift,side in ((.0015,1.),(-.0015,-1.)): P_=P+up*lift;n=np.cross(P_[1,8]-P_[1,7],P_[2,7]-P_[1,7]);m.grid(P_,"121212","leather",flip=(n.dot(up)*side)<0)
        o=top[20]+rise[20]*.35+out[20]*.022;m.ball(o,(.020,.017,.008),badge,"metal",rings=5,sides=12);m.tube([base[20]+up*.014+out[20]*.006+[x,0,abs(x)*.5] for x in (-.05,-.025,0,.025,.05)],.0035,badge,"metal",6)
    def medals(self,rows=2):
        """Ribbons and medals over the heart."""
        rng=np.random.default_rng(8);y=self.y
        for r in range(rows):
            for k in range(4):
                a=-.30-.13*k;h=y(.72-.10*r);tint=("b8402e","2f5f86","d8c25a","e6e2d2","3f6f48")[rng.integers(5)];self.pouch(h,a,(.024,.016,.006),tint,"plain",False,off=.002)
                if r==rows-1: self.pouch(h-.030,a,(.018,.022,.006),"d2a83c","metal",False,off=.003)
    def headset(self):
        m=self.maker.on("head").frame();lo=np.linspace(-1.5,1.5,13);p=np.array([self.over(np.pi/2-abs(x)*1.02,np.sign(x)*np.pi/2+1e-6,.020) for x in lo]);m.tube(p,[(.010,.004)]*13,"20201e","plain",6,up=[0,0,1.])
        for s in (-1,1): o=self.over(-.12,s*1.57,.020);m.ball(o,(.016,.038,.034),"262623","cordura",rings=5,sides=10)
        m.tube([self.over(-.2,-1.5,.022),self.over(-.52,-.75,.030),self.over(-.55,-.16,.022)],.0035,"161616","metal",6)
    def harness(self,color):
        """Straps of a flight suit's survival vest."""
        y=self.y
        for s in (-1,1): self.strap(s*.095,y(.20),y(.20),.045,color,lift=.010);self.pouch(y(.52),s*.52,(.075,.105,.032),color,off=.006);self.pouch(y(.24),s*.62,(.085,.09,.035),color,off=.006)
        self.pouch(y(.62),0.,(.03,.05,.015),"4a4b48","metal",False,off=.004)

FACES=[("head/head-oval",.6),("head/head-round",.7),("head/head-rectangular",.5),("head/head-square",.6),("head/head-triangular",.5),("head/head-diamond",.5),
 ("nose/nose-hump-incr",.7),("nose/nose-hump-decr",.6),("nose/nose-scale-horiz-incr",.7),("nose/nose-scale-horiz-decr",.5),("nose/nose-width2-incr",.7),("nose/nose-scale-vert-incr",.5),("nose/nose-point-up",.5),("nose/nose-curve-convex",.6),
 ("chin/chin-width-incr",.7),("chin/chin-width-decr",.6),("chin/chin-prominent-incr",.6),("chin/chin-height-incr",.5),("chin/chin-jaw-drop-incr",.5),("mouth/mouth-scale-horiz-incr",.5),("mouth/mouth-scale-horiz-decr",.4),("mouth/mouth-upperlip-volume-incr",.6),("mouth/mouth-lowerlip-volume-incr",.6),
 ("forehead/forehead-trans-backward",.5),("forehead/forehead-scale-vert-incr",.5),("cheek/@-cheek-bones-incr",.8),("cheek/@-cheek-volume-decr",.7),("cheek/@-cheek-volume-incr",.6),("eyes/@-eye-scale-incr",.4),("eyes/@-eye-scale-decr",.4),("eyes/@-eye-corner2-down",.6),("eyes/@-eye-bag-incr",.6)]

def face(source,seed,sex):
    """Every number is another face."""
    r=np.random.default_rng(seed*7+1);out={}
    for k in r.permutation(len(FACES))[:9]:
        name,most=FACES[k]
        for s in ("l","r") if "@" in name else ("",):
            n=name.replace("@",s)
            if os.path.exists(os.path.join(source.data,"targets",n+".target.gz")): out[n]=most*r.uniform(.45,1.)*(1. if sex>.5 else .7)
    return out
