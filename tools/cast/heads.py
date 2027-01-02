# Heads for close up: the same face as the light one of wardrobe.py, but smooth, with its own skin map.
# Everybody's head has the same points in the same order, so one layout and one set of pictures fits all.
import os,functools
import numpy as np
import scipy.sparse as sp
import meshoptimizer.simplifier as meshopt
import body as B,atlas
from body import unit
from wardrobe import smooth_normals

# ---- Smooth surface ----

def refine(faces,count):
    """One step of Catmull-Clark: a matrix from old points to new ones, and the new faces, four for each old one."""
    F=np.array(faces);m=len(F);edges={};ids=np.empty((m,4),int);own=[]
    for k,f in enumerate(F):
        for c in range(4):
            a,b=int(f[c]),int(f[(c+1)%4]);key=(a,b) if a<b else (b,a)
            i=edges.setdefault(key,len(edges));ids[k,c]=i
            if i==len(own): own.append([])
            own[i].append(k)
    E=np.array(list(edges));n=len(E);R=[];C=[];V=[]
    def put(r,c,v): R.append(r);C.append(c);V.append(v)
    fp=sp.csr_matrix((np.full(m*4,.25),(np.repeat(np.arange(m),4),F.ravel())),(m,count))
    inner=np.array([len(o)==2 for o in own]);side=np.array([o if len(o)==2 else [o[0],o[0]] for o in own])
    half=sp.csr_matrix((np.full(n*2,.5),(np.repeat(np.arange(n),2),E.ravel())),(n,count))
    mid=.5*(fp[side[:,0]]+fp[side[:,1]]);w=sp.diags(np.where(inner,.5,0.));ep=w@mid+(sp.eye(n)-w)@half
    used=np.unique(F);deg=np.bincount(F.ravel(),minlength=count);rim=np.zeros(count,bool);rim[E[~inner].ravel()]=True
    VF=sp.csr_matrix((np.ones(m*4),(F.ravel(),np.repeat(np.arange(m),4))),(count,m));VE=sp.csr_matrix((np.ones(n*2),(E.ravel(),np.repeat(np.arange(n),2))),(count,n))
    val=np.maximum(np.asarray(VE.sum(1)).ravel(),1);d=np.maximum(deg,1)
    smooth=sp.diags(1/(d*val))@(VF@fp)+sp.diags(2/(val*val))@(VE@half)+sp.diags(np.maximum(val-3,0)/val)
    VB=sp.csr_matrix((np.ones((~inner).sum()*2),(E[~inner].ravel(),np.repeat(np.flatnonzero(~inner),2))),(count,n))
    hard=sp.diags(np.full(count,.5))+.25*(VB@half)*1.
    keep=sp.diags((~rim).astype(float));vp=keep@smooth+(sp.eye(count)-keep)@hard
    M=sp.vstack([vp,ep,fp]).tocsr();out=[]
    for k,f in enumerate(F):
        for c in range(4): out.append([int(f[c]),count+int(ids[k,c]),count+n+k,count+int(ids[k,(c+3)%4])])
    return M,np.array(out)

# ---- The layout of the skin map ----

# The face gets most of the picture: two curves stretch it at the cost of the scalp and the neck.
A=(.641,.994);V=(.149,.818)
def _curve(points):
    x=np.linspace(0,1,2049);w=np.interp(x,[p[0] for p in points],[p[1] for p in points]);k=np.ones(97)/97;w=np.convolve(np.pad(w,48,mode="edge"),k,"valid")
    c=np.r_[0,np.cumsum((w[1:]+w[:-1])/2)];return x,c/c[-1]
_u=_curve([(0,1.),(.22,1.),(.32,2.9),(.66,2.9),(.74,1.3),(1,1.1)]);_v=_curve([(0,1.),(.235,1.),(.27,2.4),(.33,3.2),(.67,3.2),(.73,2.4),(.765,1.),(1,1.)])
MARGIN=.012
def lay(uv):
    """From the place in the MakeHuman picture to the place in ours, both with v up. Ours has the crown on top."""
    a=np.interp((uv[...,0]-A[0])/(A[1]-A[0]),*_u);b=np.interp((uv[...,1]-V[0])/(V[1]-V[0]),*_v)
    return np.stack([1-b,1-a],-1)*(1-2*MARGIN)+MARGIN
def back(xy):
    q=(np.asarray(xy)-MARGIN)/(1-2*MARGIN);a=np.interp(1-q[...,1],_u[1],_u[0]);b=np.interp(1-q[...,0],_v[1],_v[0])
    return np.stack([A[0]+a*(A[1]-A[0]),V[0]+b*(V[1]-V[0])],-1)

class Kit:
    """What all heads share."""
    def __init__(self,source,ref,target=10500):
        s=self.s=source;faces=[];corners=[]
        for f,c,g in zip(s.faces,s.corners,s.groups):
            if g=="body": faces.append(f);corners.append(c)
        isl=atlas.islands(corners,len(s.uvs));mine=set();mouth=set();socket=[]
        for k in isl:
            u=s.uvs[sorted({i for q in k for i in corners[q]})];lo=u.min(0);hi=u.max(0)
            if lo[0]>.63 and lo[1]>.14: mine|=set(k)
            elif lo[0]>.74 and hi[1]<.145: mouth|=set(k)
            elif hi[0]<.16 and .52<lo[1]<.66: socket.append(k)
        pts={i for k in mine for i in faces[k]}
        # A ring of neighbours keeps the surface smooth over the edge of the picture.
        near=[k for k in range(len(faces)) if k not in mine and pts&set(faces[k])];use=sorted(mine)+near
        M,sub=refine([faces[k] for k in use],len(s.spots));n=len(mine)*4;order=sorted(mine)
        # Places in the picture, in a straight line between the old ones.
        uv=s.uvs[np.array([corners[k] for k in order])];mid=.5*(uv+np.roll(uv,-1,1));c=uv.mean(1);quad=np.empty((len(order),4,4,2))
        for q in range(4): quad[:,q,0]=uv[:,q];quad[:,q,1]=mid[:,q];quad[:,q,2]=c;quad[:,q,3]=mid[:,(q+3)%4]
        quad=quad.reshape(-1,4,2);F=sub[:n];self.M=M;self.all=sub
        key={};point=[];place=[];T=[]
        for f,u in zip(F,quad):
            ids=[]
            for i,w in zip(f,u):
                k=(int(i),round(w[0]*1e5),round(w[1]*1e5))
                if k not in key: key[k]=len(point);point.append(int(i));place.append(w)
                ids.append(key[k])
            T+=[(ids[0],ids[1],ids[2]),(ids[0],ids[2],ids[3])]
        self.point=np.array(point);self.uv=lay(np.array(place));T=np.array(T,np.uint32);self.full=T.astype(int)
        # Landmarks on the body everybody starts from.
        e=sum(np.linalg.norm(s.target(f"ears/{x}-ear-scale-incr"),axis=1) for x in "lr");self.ear=np.clip(M@(e/e.max())*6,0,1)
        p=self.smooth(ref);self.ref=p;q=p[self.point]
        ring=lambda part: sorted({i for k in part for i in faces[k]}&pts)
        self.lips=ring(mouth);self.lids=[ring(k) for k in sorted(socket,key=lambda k:ref.spots[faces[k[0]]][:,0].mean())]
        self.eye=[ref.spots[s.cubes["joint-%s-eye"%x]].mean(0) for x in "lr"];self.mouth=p[self.lips].mean(0)
        mid=np.abs(q[:,0])<.003;low=mid&(q[:,1]<self.eye[0][1]-.012)&(q[:,1]>self.mouth[1]+.012);self.nose=q[low][np.argmin(q[low][:,2])]
        chin=mid&(q[:,1]<self.mouth[1]-.02)&(q[:,1]>self.mouth[1]-.065);self.chin=q[chin][np.argmin(q[chin][:,2])]
        # Fewer triangles where nobody looks: the scalp, the back of the neck and inside the ears.
        e=.5*(self.eye[0]+self.eye[1]);front=np.clip((-.055-q[:,2])/.04,0,1)*np.clip((q[:,1]-self.mouth[1]+.075)/.03,0,1)*np.clip((e[1]+.075-q[:,1])/.03,0,1)
        fine=.42+1.0*front+.8*np.exp(-(np.min([np.linalg.norm(q-x,axis=1) for x in self.eye+[self.mouth]+[self.nose]],0)/.020)**2)
        pos=np.ascontiguousarray((q*fine[:,None]),np.float32);N=smooth_normals(p,sub)[self.point];attr=np.ascontiguousarray(np.c_[self.uv*.5,N*.012],np.float32);out=np.zeros(T.size,np.uint32)
        k=meshopt.simplify_with_attributes(out,T.reshape(-1).copy(),pos,attr,np.array([.15,.15,1.,1.,1.],np.float32),target_index_count=target*3,target_error=1.,options=meshopt.SIMPLIFY_LOCK_BORDER)
        self.tris=out[:k].reshape(-1,3).astype(int)
    def smooth(self,body_): return self.M@body_.spots
    def points(self,body_):
        """Places and normals of a head on this body, one for each point of the layout."""
        p=self.smooth(body_);return p,smooth_normals(p,self.all)

def raster(uv,tris,values,size):
    """Values at every texel (rows from the top) and where there are any."""
    from scipy.interpolate import LinearNDInterpolator,NearestNDInterpolator
    from PIL import Image,ImageDraw
    im=Image.new("L",(size,size));d=ImageDraw.Draw(im);q=np.c_[uv[:,0]*size,(1-uv[:,1])*size]
    for t in tris: d.polygon([tuple(q[i]) for i in t],fill=255)
    inside=np.asarray(im)>0;y,x=np.mgrid[:size,:size]+.5
    out=np.full((size,size,values.shape[1]),np.nan);own=np.zeros((size,size),np.int32)-1
    P=np.stack([x,y],-1)
    for k,t in enumerate(tris):
        a,b,c=q[t];x0,y0=np.floor(np.minimum(np.minimum(a,b),c)-.5).astype(int);x1,y1=np.ceil(np.maximum(np.maximum(a,b),c)+.5).astype(int)
        x0,y0=max(x0,0),max(y0,0);s=np.s_[y0:min(y1,size),x0:min(x1,size)];r=P[s]-a
        e=b-a;f=c-a;det=e[0]*f[1]-e[1]*f[0]
        if abs(det)<1e-9: continue
        i=(r[...,0]*f[1]-r[...,1]*f[0])/det;j=(e[0]*r[...,1]-e[1]*r[...,0])/det;w=(i>=-.02)&(j>=-.02)&(i+j<=1.02)
        out[s][w]=(values[t[0]]*(1-i-j)[...,None]+values[t[1]]*i[...,None]+values[t[2]]*j[...,None])[w]
    from scipy.ndimage import distance_transform_edt
    gone=np.isnan(out[...,0]);idx=distance_transform_edt(gone,return_distances=False,return_indices=True);return out[idx[0],idx[1]],~gone

# ---- One head ----

def _dome(n):
    k=np.arange(n)+.5;r=np.sqrt(k/n);a=k*2.399963;return np.stack([r*np.cos(a),r*np.sin(a),np.sqrt(1-r*r)],1)
def sky(tree,v,n,reach,dirs):
    """How much of half a globe each point sees."""
    out=np.ones(len(v));ref=np.where(np.abs(n[:,1:2])<.9,[[0,1.,0]],[[1.,0,0]]);a=unit(np.cross(ref,n));b=np.cross(n,a);cast=tree.ray_cast
    for i in range(len(v)):
        o=(v[i]+n[i]*.0007).tolist();s=0.
        for d in (dirs[:,:1]*a[i]+dirs[:,1:2]*b[i]+dirs[:,2:]*n[i]).tolist():
            h=cast(o,d,reach)[3]
            if h is not None: s+=1-(h/reach)**.7*.8
        out[i]=1-s/len(dirs)
    return out

IRIS=.0057                              # Metres from the middle of the eye to the rim of its colour.
ZONES={}
class Head:
    """The head of a dressed person. Surfaces: skin, eyes, and what is made of hair."""
    def __init__(self,kit,person):
        from mathutils.bvhtree import BVHTree
        from clay import SLOTS,Bag,bone
        self.kit=kit;self.person=person;b=person.body;spec=person.spec;g=spec.get;M=kit.M
        r=np.random.default_rng(g("face",1)*13+5);i=kit.point;raw=b.spots
        # Lids rest a little lower than on the model, each person's their own way.
        for s in "lr": raw=raw+b.source.target(f"eyes/{s}-eye-height2-decr")*B.TURN*b.scale*r.uniform(.55,1.)
        p=M@raw;n=smooth_normals(p,kit.all)
        # No face is the same on both sides.
        e=.5*(b.spots[b.source.cubes["joint-l-eye"]].mean(0)+b.spots[b.source.cubes["joint-r-eye"]].mean(0));q=p-e;push=0.
        for _ in range(5): d=unit(r.normal(size=3))*r.uniform(18,48);push=push+np.sin(q@d+r.uniform(0,6.28))
        p=p+n*(push*.00042*np.clip(1-np.abs(q[:,1]+.02)/.11,0,1)*(q[:,2]<.03))[:,None]
        self.lids=np.concatenate([p[k] for k in kit.lids]);p=person.crush(p);under=np.clip(M@person.under.astype(float),0,1);p=p-n*(.008*under)[:,None];n=smooth_normals(p,kit.all)
        w=M@person.coarse;w=np.maximum(w,0);w/=np.maximum(w.sum(1,keepdims=True),1e-9)
        t=kit.tris.copy();keep=np.ones(len(t),bool);at=p[i]
        if g("hat"):
            rim=b.tall-{"steel":.062,"tactical":.080,"flight":.065,"cap":.070,"straw":.062,"hood":.040,"beret":.040,"peaked":.046}[g("hat")[0]];keep&=~(at[t][:,:,1]>rim+.004).all(1)
        wool=[x for x in g("gear",()) if x[0]=="balaclava"]
        if wool:
            eyes=(wool[0][2:]+(.016,-.030))[:2] if len(wool[0])<4 else wool[0][2:4];q=at-e;hole=(q[:,1]<eyes[0]+.018)&(q[:,1]>eyes[1]-.006)&(np.abs(q[:,0])<.068)&(q[:,2]<.085);keep&=hole[t].any(1)|(at[t][:,:,1]<b.joint["neck"][1]+.004).all(1)
        keep&=~((M@person.gone.astype(float))[i][t]>.98).all(1);t=t[keep]
        self.eyes=[];eye=Bag()
        src=person.closet.cloth["eyes"].on(b).spots
        for s,side in enumerate((-1,1)):
            k=src[src[:,0]*side>0];lo=k.min(0);hi=k.max(0);rad=.5*(hi[1]-lo[1])*1.005;c=.5*(lo+hi);c[2]=lo[2]+rad-.0004;self.eyes.append((c,rad));self.ball(eye,c,rad,side,p,i,bone("head"))
        # What is behind open lips.
        q=p[kit.lips];c=q.mean(0);half=.5*np.ptp(q[:,0])*.94;f=np.linspace(0,2*np.pi,15)[:-1];m=np.r_[[[0,0,0]],np.c_[np.cos(f)*half,np.sin(f)*.0085,.010*np.cos(f)**2]]+[c[0],c[1]-.0005,q[:,2].min()+.0105];tri=np.array([(0,a+1,(a+1)%14+1) for a in range(14)])
        if np.cross(m[tri[0,1]]-m[0],m[tri[0,2]]-m[0])[2]>0: tri=tri[:,::-1]
        eye.add(m,np.broadcast_to([0,0,-1.],m.shape),m[:,:2]*0+.5,[0,.25,.4],bone("head"),tri)
        used=np.unique(t);to=np.zeros(len(i),int);to[used]=np.arange(len(used));t=to[t];i=i[used];v=p[i];m=n[i]
        # What shades the face: the face itself, hats, collars and gear.
        bv,_,_,_,bw,bt,ba=person.bag.whole();solid=bt[~((ba[bt]>.3)&(ba[bt]<.45)).any(1)];ev,en,eu,ec,ew,et,ea=eye.whole()
        V=np.concatenate([v,bv,ev]);F=np.concatenate([t,solid+len(v),et+len(v)+len(bv)]);tree=BVHTree.FromPolygons(V.tolist(),F.tolist())
        far=sky(tree,v,m,.22,_dome(20));near=sky(tree,v,m,.030,_dome(20));thin=np.zeros(len(v))
        for j in range(len(v)):
            h=tree.ray_cast((v[j]-m[j]*.0008).tolist(),(-m[j]).tolist(),.016)[3]
            if h is not None: thin[j]=np.clip(1-h/.016,0,1)*(np.abs(v[j,0])>.055 or v[j,2]<kit.nose[2]+.030)
        # Where the head ends its colour becomes that of the body. Below half this channel counts the distance, above it how thin a place is.
        edges=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1);_,first,many=np.unique(edges,axis=0,return_index=True,return_counts=True);rim=np.unique(edges[first[many==1]]);rim=rim[v[rim][:,1]<b.joint["neck"][1]+.045]
        from scipy.spatial import cKDTree
        fade=np.clip(cKDTree(v[rim]).query(v)[0]/.040,0,1) if len(rim) else np.ones(len(v));ear=.5*fade+.5*thin
        # How much hair lies over the scalp.
        grow=self.zone(2,np.c_[kit.uv[used][:,0],1-kit.uv[used][:,1]],5,.05,.30)*(1-np.clip(kit.ear[i]*1.5,0,1));cover=grow
        if person.locks:
            cover=np.ones(len(v))
            style,_,hv,_,hu,_,ht=person.locks[0];alpha=self.sheet("hair_"+style,3);roof=BVHTree.FromPolygons(hv.tolist(),ht.tolist())
            for j in range(len(v)):
                o=v[j]-m[j]*.004;left=.026;seen=0.
                for _ in range(5):
                    at_,_,f,d=roof.ray_cast(o.tolist(),m[j].tolist(),left)
                    if at_ is None: break
                    A=hv[ht[f]];k=np.linalg.lstsq(np.r_[A.T,[[1,1,1]]],np.r_[np.array(at_),1],rcond=None)[0]@hu[ht[f]];seen=max(seen,alpha[int(np.clip((1-k[1])*len(alpha),0,len(alpha)-1)),int(np.clip(k[0]*len(alpha),0,len(alpha)-1))]);o=np.array(at_)+m[j]*.0003;left-=d+.0003
                    if seen>.9 or left<=0: break
                cover[j]=seen
            cover*=self.zone(2,np.c_[kit.uv[used][:,0],1-kit.uv[used][:,1]],14,.03,.16)*(1-np.clip(kit.ear[i]*1.5,0,1))
            around=sp.csr_matrix((np.ones(len(t)*6),(np.r_[t[:,0],t[:,1],t[:,2],t[:,1],t[:,2],t[:,0]],np.r_[t[:,1],t[:,2],t[:,0],t[:,0],t[:,1],t[:,2]])),(len(v),len(v)));around=sp.diags(1/np.maximum(np.asarray(around.sum(1)).ravel(),1))@around
            for _ in range(3): cover=.5*cover+.5*(around@cover)
        self.skin=dict(v=v,n=m,uv=np.c_[kit.uv[used][:,0],1-kit.uv[used][:,1]],c=np.c_[far,near,ear,cover],w=w[i],t=t)
        self.eye=dict(v=ev,n=en,uv=eu,c=np.c_[np.clip(sky(tree,ev,en,.030,_dome(28)),0,1),ec[:,1],ec[:,2],np.ones(len(ev))],w=ew,t=et)
    def sheet(self,name,channel,blur=3):
        from PIL import Image
        from scipy.ndimage import gaussian_filter
        key=(name,channel,blur)
        if key not in ZONES: here=os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),"cast/near",name+".webp");ZONES[key]=gaussian_filter(np.asarray(Image.open(here).convert("RGBA"))[...,channel]/255.,blur)
        return ZONES[key]
    def zone(self,channel,uv,blur,low,high):
        """How much of a kind of hair grows at these places of the sheet."""
        z=self.sheet("growth",channel,blur);return soft_(low,high,z[np.clip((uv[:,1]*len(z)).astype(int),0,len(z)-1),np.clip((uv[:,0]*len(z)).astype(int),0,len(z)-1)])
    def ball(self,bag,c,rad,side,p,i,w):
        """An eye that looks straight ahead: white, a bulge over the colour, and the wet line along the lower lid."""
        rows=15;cols=28;edge=np.radians(82);ring=np.arcsin(IRIS/rad);a=np.linspace(0,1,rows)**.85*edge;f=np.linspace(0,2*np.pi,cols,endpoint=False)
        A,Q=np.meshgrid(a,f,indexing="ij");bulge=.0011*np.clip(1-(A/(ring*1.12))**2,0,1)**1.0;R=rad+bulge;look=np.radians([-2.,side*1.5])
        v=np.stack([np.sin(A)*np.cos(Q),np.sin(A)*np.sin(Q),-np.cos(A)],-1)*R[...,None];uv=np.stack([A/edge*np.cos(Q),A/edge*np.sin(Q)],-1)
        cx,sx=np.cos(look[0]),np.sin(look[0]);cy,sy=np.cos(look[1]),np.sin(look[1]);T=np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]])@np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]])
        v=(v@T.T).reshape(-1,3);t=[]
        for r_ in range(rows-1):
            for k in range(cols): q=[r_*cols+k,r_*cols+(k+1)%cols,(r_+1)*cols+(k+1)%cols,(r_+1)*cols+k];t+=[(q[0],q[1],q[2]),(q[0],q[2],q[3])]
        t=np.array(t);n=smooth_normals(v,t.tolist())
        if (n[cols*3]@v[cols*3])<0: t=t[:,::-1];n=-n
        n[:cols]=unit(n[:cols].mean(0));bag.add(v+c,n,uv.reshape(-1,2)*.5+.5,[1,0,ring/edge],w,t)
        # The lower lid, from corner to corner.
        lid=self.kit.lids[0 if side<0 else 1];q=p[lid];mid=q.mean(0);ang=np.arctan2(q[:,1]-mid[1],q[:,0]-mid[0]);q=q[np.argsort(ang)];q=q[q[:,1]<np.interp(q[:,0],[q[:,0].min(),q[:,0].max()],[mid[1]+.0006]*2)];q=q[np.argsort(q[:,0])]
        x=np.linspace(0,1,15);s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))];s/=s[-1];q=np.stack([np.interp(x,s,q[:,k]) for k in range(3)],1);d=unit(q-c);up=q+[0,.0011,0];on=c+unit(up-c)*(rad+.00005);out=q+d*.00035
        mid=.5*(out+on)+d*.00035;P=np.concatenate([out,mid,on]);N=np.concatenate([unit(d+[0,-.1,0]),unit(d+[0,.45,0]),unit(d+[0,1.1,0])]);t=[]
        for r_ in range(2):
            for k in range(14): a_=r_*15+k;t+=[(a_,a_+1,a_+16),(a_,a_+16,a_+15)]
        t=np.array(t);e1=np.cross(P[t[0,1]]-P[t[0,0]],P[t[0,2]]-P[t[0,0]])
        if e1@N[0]<0: t=t[:,::-1]
        bag.add(P,N,np.c_[np.tile(x,3),np.repeat([0,.5,1],15)],[1,1,ring/edge],w,t)

SHAVEN={"m1":(.55,0.),"m2":(.30,0.),"m3":(.22,0.),"m4":(1.,.85),"m5":(1.,.95),"m6":(1.,.9),"m7":(.85,0.)}
EVEN={}
NECK={}                                 # The colour of each skin at the collar, set by make.py from the sheet of the light bodies.
def shown(spec): return spec.get("covered")!="all" and not any(x[0]=="gasmask" for x in spec.get("gear",()))

def _look(self):
    """What the materials of this head need to know."""
    import complexion as X
    g=self.person.spec.get;skin=g("skin","m1");woman=g("sex",1.)<.5;age=g("age",.1);r=np.random.default_rng(g("face",1)*17+3)
    color=(g("hair") or ("",g("browtone","1b1512")))[1];tone=np.array([int(color[i:i+2],16) for i in (0,2,4)])/255.;grey=tone.mean()>.38
    if not g("hair") and age>.5: tone=np.array([.50,.48,.46]);grey=True
    brow=tone*.55+.45*np.array([.20,.17,.15]) if grey else tone
    style=int(r.choice([3,4,4]) if woman else 2 if age>.5 or r.random()<.25 else r.choice([0,1,1,5]))
    stub,beard=(0.,0.) if woman else SHAVEN[skin];beard*=r.uniform(.75,1.);stub*=r.uniform(.7,1.15)
    white=np.array([.58,.56,.54]) if age>.5 else tone*.8+.04
    lin=lambda c:[round(float(x),5) for x in atlas.linear(np.clip(c,0,1))]
    t=self.person.spec.get("tan","808080");t=np.array([int(t[i:i+2],16) for i in (0,2,4)])/255.
    return dict(neck=NECK[skin],even=EVEN[skin],layers=[list(atlas.SKINS).index(skin),X.AGE[skin],style],tan=[round(float(x)*3.6,4) for x in atlas.linear(t)],hair=lin(brow),whiskers=lin(white),grown=[round(float(min(stub,1)),3),round(float(beard),3),.9 if not woman or g("hair") else .8],eye={"brown":[0,3][int(r.random()<.5)],"brownlight":1,"green":2}[g("eyes","brown")],style=self.style)
Head.look=property(_look)

def _beard(self):
    """Locks of a few hairs each, all over the jaw."""
    look=self.look;amount=look["grown"][1]
    if amount<.3: return
    from PIL import Image
    import complexion as X
    here=os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),"cast/near/growth.webp");zone=np.asarray(Image.open(here).convert("RGBA"))[...,3]/255.
    k=self.skin;v,n,uv,t,w=k["v"],k["n"],k["uv"],k["t"],k["w"];r=np.random.default_rng(self.person.spec.get("face",1)+77);a,b,c=v[t[:,0]],v[t[:,1]],v[t[:,2]];area=.5*np.linalg.norm(np.cross(b-a,c-a),axis=1)
    count=int(area.sum()/.0021**2);f=r.choice(len(t),count,p=area/area.sum());x,y=r.random(count),r.random(count);flip=x+y>1;x[flip],y[flip]=1-x[flip],1-y[flip];B3=np.c_[1-x-y,x,y];mix=lambda q:(q[t[f]]*B3[...,None]).sum(1)
    P,N,Q,W=mix(v),unit(mix(n)),mix(uv),mix(w);z=zone[np.clip((Q[:,1]*len(zone)).astype(int),0,len(zone)-1),np.clip((Q[:,0]*len(zone)).astype(int),0,len(zone)-1)];keep=r.random(count)<soft_(.12,.85,z)*min(1.,amount*1.1);P,N,Q,W,z=P[keep],N[keep],Q[keep],W[keep],z[keep];m=len(P)
    e=.5*(self.eyes[0][0]+self.eyes[1][0]);mouth=e+self.kit.mouth-.5*(self.kit.eye[0]+self.kit.eye[1]);q=P-mouth;side=np.sign(q[:,0]);lip=(q[:,1]>.003)&(np.abs(q[:,0])<.032)
    d=np.where(lip[:,None],np.c_[side*.75,-.75*np.ones(m),-.05*np.ones(m)],np.c_[-side*.15*np.ones(m),-np.ones(m),-.10+.5*np.clip((P[:,2]-mouth[2]-.03)/.04,0,1)]);d=unit(d+r.normal(0,.22,(m,3)));d=unit(d-N*(d*N).sum(1)[:,None]*.9)
    chin=np.exp(-((q[:,0]/.030)**2+((q[:,1]+.040)/.022)**2));long_=(.0065+.0070*chin+.0015*lip)*(.30+.85*z)*r.uniform(.75,1.2,m)*(.7+.45*amount);wide=r.uniform(.0028,.0044,m);across=unit(np.cross(d,N)+N*r.normal(0,.5,(m,1)));tile=r.integers(0,8,m);turn=r.random(m)<.5
    V=[];NN=[];U=[];C=[];T=[]
    for s in range(3):
        h=s/2;centre=P-N*.0004+d*(h*.92)*long_[:,None]+N*(long_*(.50*h-.22*h*h))[:,None]
        for k_,o in enumerate((-.5,.5)):
            V.append(centre+across*(o*wide*(1-.25*h))[:,None]);NN.append(unit(N*.9+d*.25+across*o*.5));u=(k_==1)^turn;U.append(np.c_[.5+(tile+.03+.94*u)/16.,np.full(m,.02+.94*h)]);C.append(np.full(m,.30+.70*h**.7))
    V=np.stack(V,1).reshape(-1,3);NN=np.stack(NN,1).reshape(-1,3);U=np.stack(U,1).reshape(-1,2);C=np.stack(C,1).ravel();base=np.arange(m)[:,None]*6
    for q_ in ((0,1,3),(0,3,2),(2,3,5),(2,5,4)): T.append(base+np.array(q_))
    T=np.concatenate(T);tint=atlas.screen(np.array(look["whiskers"]))*r.uniform(.8,1.2,(m,1));o=self.strands;g=len(o["v"]);self.strands=dict(v=np.r_[o["v"],V],n=np.r_[o["n"],NN],uv=np.r_[o["uv"],U],c=np.r_[o["c"],np.c_[np.repeat(tint,6,0),C]],w=np.r_[o["w"],np.repeat(W,6,0)],t=np.r_[o["t"],T+g])
def soft_(a,b,x): t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)

def _fur(self):
    """Lashes, and every lock of hair."""
    from clay import SLOTS,bone
    from mathutils.bvhtree import BVHTree
    per=self.person;b=per.body;g=per.spec.get;c=per.closet
    if "lashes" not in c.cloth: c.cloth["lashes"]=B.Cloth(os.path.join(c.packs,"system/eyelashes/eyelashes03"))
    from wardrobe import Shape
    from scipy.spatial import cKDTree
    from clay import tone
    lash=c.cloth["lashes"];p=lash.on(b).spots;root=self.lids[cKDTree(self.lids).query(p)[1]];p=root+(p-root)*(.85 if g("sex",1.)<.5 else .55);sh=Shape(lash.faces,lash.corners,lash.uvs,p,0);n=np.broadcast_to([0,.35,-.94],p.shape);woman=g("sex",1.)<.5
    k=len(sh.point);uv=sh.uv*[.5,1.];uv[:,1]=1-uv[:,1];self.strands=dict(v=p[sh.point],n=n[sh.point],uv=uv,c=np.c_[np.broadcast_to([.055,.045,.04],(k,3)),np.full(k,.8)],w=np.broadcast_to(bone("head"),(k,len(SLOTS))),t=sh.tris)
    self.hair=None;self.style="";_beard(self)
    if per.locks:
        name,color,v,n,uv,w,t=per.locks[0];self.style=name;used=np.unique(t);to=np.zeros(len(v),int);to[used]=np.arange(len(used));v,n,uv,w,t=v[used],n[used],uv[used].copy(),w[used],to[t];uv[:,1]=1-uv[:,1]
        bv,_,_,_,_,bt,_=per.bag.whole();tree=BVHTree.FromPolygons(np.concatenate([bv,v]).tolist(),np.concatenate([bt,t+len(bv)]).tolist());open_=sky(tree,v,n,.06,_dome(16))
        self.hair=dict(v=v,n=n,uv=uv,c=np.c_[np.broadcast_to(tone(color),(len(v),3)),np.clip(open_*1.15,0,1)],w=w,t=t)
_init=Head.__init__
def _whole(self,kit,person): _init(self,kit,person);_fur(self)
Head.__init__=_whole
