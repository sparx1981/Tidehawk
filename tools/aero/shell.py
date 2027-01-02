# The skin of an aircraft: smooth or flat-sided bodies with windows and doors cut out of them.
# Axes as in the game: X right, Y up, forward is -Z. Metres. Only the right half is made; the left is its mirror.
import numpy as np
from scipy.interpolate import PchipInterpolator

def unit(v): return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)

# ---- Distances to outlines. Less than zero is inside. ----

def polygon(points,round_by=0.):
    """A flat outline with rounded corners, as a function of two columns of numbers."""
    q=np.asarray(points,float)
    if (q[:,0]*np.roll(q[:,1],-1)-np.roll(q[:,0],-1)*q[:,1]).sum()<0: q=q[::-1]
    if round_by>0:                                   # Move each side in, then grow the whole again.
        d=unit(np.roll(q,-1,0)-q);n=np.c_[-d[:,1],d[:,0]];c=(n*q).sum(1)+round_by;out=[]
        for i in range(len(q)):
            a=np.array([n[i-1],n[i]]);out.append(q[i]+(n[i-1]+n[i])*round_by*.5 if abs(np.linalg.det(a))<1e-3 else np.linalg.solve(a,[c[i-1],c[i]]))
        q=np.array(out)
    def far(a,b):
        p=np.stack(np.broadcast_arrays(np.asarray(a,float),np.asarray(b,float)),-1);best=np.full(p.shape[:-1],1e9);inside=np.zeros(p.shape[:-1],bool)
        for i in range(len(q)):
            u,v=q[i],q[(i+1)%len(q)];e=v-u;w=p-u;t=np.clip((w@e)/max(1e-12,e@e),0,1);best=np.minimum(best,((w-t[...,None]*e)**2).sum(-1))
            up=(u[1]<=p[...,1])&(v[1]>p[...,1])|(v[1]<=p[...,1])&(u[1]>p[...,1])
            with np.errstate(divide="ignore",invalid="ignore"): x=u[0]+(p[...,1]-u[1])*e[0]/(e[1] if e[1] else 1e-12)
            inside^=up&(p[...,0]<x)
        return np.sqrt(best)*np.where(inside,-1,1)-round_by
    return far

def side(points,round_by=.05):
    """Seen from the right: [z, y] points."""
    f=polygon(points,round_by);return lambda p:f(p[...,2],p[...,1])
def front(points,round_by=.05,behind=None):
    """Seen from the front: [x, y] points, for what lies ahead of z = behind."""
    f=polygon(points,round_by);return lambda p:f(p[...,0],p[...,1]) if behind is None else np.maximum(f(p[...,0],p[...,1]),p[...,2]-behind)
def above(points,round_by=.05,over=None):
    """Seen from above: [z, x] points, for what lies over y = over."""
    f=polygon(points,round_by);return lambda p:f(p[...,2],p[...,0]) if over is None else np.maximum(f(p[...,2],p[...,0]),over-p[...,1])
def both(*fields): return lambda p:np.maximum.reduce([f(p) for f in fields])
def either(*fields): return lambda p:np.minimum.reduce([f(p) for f in fields])
def less(a,b): return lambda p:np.maximum(a(p),-b(p))
def grown(f,by): return lambda p:f(p)-by
def ahead(z): return lambda p:p[...,2]-z
def after(z): return lambda p:z-p[...,2]
def over(y): return lambda p:y-p[...,1]
def under(y): return lambda p:p[...,1]-y
def wide(x): return lambda p:x-p[...,0]
def along(z0,z1): return lambda p:np.maximum(z0-p[...,2],p[...,2]-z1)

# ---- Surfaces ----

class Patch:
    """A piece of surface known at every point of a fine table. Everything asks it for places between."""
    def __init__(self,table,creases=(0,0,0,0)):
        P=self.P=np.asarray(table,float);m,k=P.shape[:2];self.size=np.array([m-1,k-1.])
        du=np.gradient(P,axis=1);dv=np.gradient(P,axis=0);n=np.cross(dv,du);flat=np.linalg.norm(n,axis=-1)<1e-12
        n=unit(n)
        for _ in range(4):                            # Points where a row closes take their neighbours' direction.
            if not flat.any(): break
            s=sum(np.roll(np.where(flat[...,None],0,n),d,0) for d in (-1,1));n=np.where(flat[...,None],unit(s),n);flat=np.linalg.norm(n,axis=-1)<.5
        self.N=n
        ring=np.linalg.norm(np.diff(P,axis=1),axis=-1);run=np.linalg.norm(np.diff(P,axis=0),axis=-1)
        u=np.c_[np.zeros(m),np.cumsum(ring,1)];u-=u[:,[k//2]];v=np.cumsum(np.r_[0,run[:,k//2]])
        self.U=np.stack([u,np.repeat(v[:,None],k,1)],-1)
        # How far to the four sides, where those are sharp edges.
        far=np.full((m,k,4),9.)
        e=[u-u[:,[0]],u[:,[-1]]-u,np.repeat((v-v[0])[:,None],k,1),np.repeat((v[-1]-v)[:,None],k,1)]
        for i in range(4):
            if creases[i]: far[...,i]=e[i]
        self.E=far
    def read(self,table,st):
        x=np.clip(st,0,1)*self.size;i=np.minimum(x.astype(int),(self.size-1).astype(int));f=x-i;a,b=i[:,0],i[:,1];fa,fb=f[:,:1],f[:,1:]
        return (table[a,b]*(1-fb)+table[a,b+1]*fb)*(1-fa)+(table[a+1,b]*(1-fb)+table[a+1,b+1]*fb)*fa

class Skin:
    """Triangles on one or more patches. Every corner remembers its patch and its place on it."""
    def __init__(self): self.place=np.eye(4);self.patches=[];self.p=np.zeros(0,int);self.st=np.zeros((0,2));self.t=np.zeros((0,3),int);self.tag=np.zeros(0,int)
    def put(self,patch,rows,cols):
        """rows and cols are the places of the mesh lines, from 0 to 1."""
        k=len(self.patches);self.patches.append(patch);m,n=len(rows),len(cols);o=len(self.p)
        st=np.stack(np.meshgrid(rows,cols,indexing="ij"),-1).reshape(-1,2);a=(np.arange(m-1)[:,None]*n+np.arange(n-1)).reshape(-1)+o
        t=np.concatenate([np.c_[a,a+n,a+n+1],np.c_[a,a+n+1,a+1]]);self.p=np.r_[self.p,np.full(len(st),k)];self.st=np.vstack([self.st,st]);self.t=np.vstack([self.t,t]);self.tag=np.r_[self.tag,np.zeros(len(t),int)]
        return self
    def read(self,name,p=None,st=None):
        p=self.p if p is None else p;st=self.st if st is None else st;out=None
        for k,patch in enumerate(self.patches):
            w=p==k
            if w.any():
                x=patch.read(getattr(patch,name),st[w])
                if out is None: out=np.zeros((len(p),x.shape[1]))
                out[w]=x
        return out
    def spots(self): return self.read("P")
    def half(self,z,y,inset=0.):
        """How far the skin lies from the middle at this place."""
        best=0.
        for q in self.patches:
            if not q.P[0,0,2]-1e-6<=z<=q.P[-1,0,2]+1e-6: continue
            i=int(np.argmin(np.abs(q.P[:,0,2]-z)));x,h=q.P[i,:,0],q.P[i,:,1];o=np.argsort(h)
            if h[o[0]]<=y<=h[o[-1]]: best=max(best,float(np.interp(y,h[o],x[o])))
        return max(0.,best-inset)
    def contours(self,field,level=0.):
        """Lines on the skin where the field has this level."""
        from contourpy import contour_generator
        out=[]
        for q in self.patches:
            for f in ([field(q.P)] if callable(field) else [q.E[...,k] for k in range(4) if q.E[...,k].max()<8.9]):
                if not (f.min()<level<f.max()): continue
                for c in contour_generator(z=f).lines(level):
                    if len(c)>1: out.append(q.read(q.P,c[:,::-1]/q.size))
        return out
    def _split(self,cut,place):
        """New corners on the marked edges. cut: edges as rows of two corners; place: where on each, from 0 to 1."""
        e=np.sort(self.t[:,[0,1,1,2,2,0]].reshape(-1,2),1);n=len(self.p);key=e[:,0]*n+e[:,1];want=cut[:,0]*n+cut[:,1];order=np.argsort(want);want=want[order];place=place[order];cut=cut[order]
        at=np.searchsorted(want,key);at=np.minimum(at,len(want)-1);has=want[at]==key;mid=np.where(has,at+n,-1).reshape(-1,3)
        self.st=np.vstack([self.st,self.st[cut[:,0]]*(1-place[:,None])+self.st[cut[:,1]]*place[:,None]]);self.p=np.r_[self.p,self.p[cut[:,0]]]
        t=self.t;tag=self.tag;c=(mid>=0).sum(1);new=[t[c==0]];tags=[tag[c==0]]
        w=np.nonzero(c==1)[0]
        for k in range(3):
            i=w[mid[w,k]>=0];a,b,d,m=t[i,k],t[i,(k+1)%3],t[i,(k+2)%3],mid[i,k];new+=[np.c_[a,m,d],np.c_[m,b,d]];tags+=[tag[i]]*2
        w=np.nonzero(c==2)[0]
        for k in range(3):                            # The side without a new corner is k.
            i=w[mid[w,k]<0];a,b,d,m,q=t[i,k],t[i,(k+1)%3],t[i,(k+2)%3],mid[i,(k+1)%3],mid[i,(k+2)%3];new+=[np.c_[m,d,q],np.c_[a,b,m],np.c_[a,m,q]];tags+=[tag[i]]*3
        i=np.nonzero(c==3)[0];a,b,d=t[i].T;x,y,z=mid[i].T;new+=[np.c_[a,x,z],np.c_[x,b,y],np.c_[y,d,z],np.c_[x,y,z]];tags+=[tag[i]]*4
        self.t=np.concatenate(new);self.tag=np.concatenate(tags)
    def edges(self,pick=None):
        t=self.t if pick is None else self.t[pick];return np.unique(np.sort(t[:,[0,1,1,2,2,0]].reshape(-1,2),1),axis=0)
    def refine(self,field,size,tags=None):
        """Smaller triangles along an outline, so that it stays round."""
        for _ in range(5):
            v=self.spots();d=field(v);tri=d[self.t];s=v[self.t];long=np.linalg.norm(s-np.roll(s,-1,1),axis=-1)
            near=(np.abs(tri).min(1)<long.max(1)*.55)&(long.max(1)>size)
            if tags is not None: near&=np.isin(self.tag,tags)
            if not near.any(): break
            e=self.edges(near);length=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);e=e[length>size*.72]
            if not len(e): break
            self._split(e,np.full(len(e),.5))
        return self
    def carve(self,field,tag,size=.080,only=(0,)):
        """Cuts the triangles along the outline. Those inside get the tag."""
        self.refine(field,size,only);v=self.spots();d=field(v);d[np.abs(d)<6e-4]=0.
        keep=np.isin(self.tag,only);e=self.edges(keep);a,b=d[e[:,0]],d[e[:,1]];w=a*b<0;e=e[w]
        if len(e):
            lo=np.zeros(len(e));hi=np.ones(len(e));da=a[w];p=self.p[e[:,0]]
            for _ in range(14):
                m=(lo+hi)*.5;x=self.read("P",p,self.st[e[:,0]]*(1-m[:,None])+self.st[e[:,1]]*m[:,None]);s=field(x);same=s*da>0;lo=np.where(same,m,lo);hi=np.where(same,hi,m)
            n=len(self.p);self._split(e,(lo+hi)*.5);d=np.r_[d,np.zeros(len(self.p)-n)]
        q=d[self.t];middle=field(self.read("P",self.p[self.t[:,0]],self.st[self.t].mean(1)));inside=np.where(np.abs(q).max(1)>1e-9,q.sum(1)<0,middle<0)
        self.tag[np.isin(self.tag,only)&inside&(q.max(1)<=1e-9)]=tag
        return self
    def meet(self):
        """Both sides of a seam get the same corners, or daylight shows through it."""
        for k in range(len(self.patches)-1):
            a,b=self.patches[k].P[-1],self.patches[k+1].P[0]
            if a.shape!=b.shape or not np.allclose(a,b): continue
            for p,row,q,other in ((k,1.,k+1,0.),(k+1,0.,k,1.)):
                for _ in range(30):
                    mine=(self.p==p)&(np.abs(self.st[:,0]-row)<1e-9);have=np.sort(self.st[mine,1]);there=np.unique(self.st[(self.p==q)&(np.abs(self.st[:,0]-other)<1e-9),1])
                    extra=there[np.abs(there[:,None]-have).min(1)>1e-4]
                    if not len(extra): break
                    e=self.edges();e=e[mine[e[:,0]]&mine[e[:,1]]];x,y=self.st[e[:,0],1],self.st[e[:,1],1];lo,hi=np.minimum(x,y),np.maximum(x,y);at=np.searchsorted(extra,lo+1e-7);first=extra[np.minimum(at,len(extra)-1)];w=(first>lo+1e-7)&(first<hi-1e-7)
                    if not w.any(): break
                    self._split(e[w],(first[w]-x[w])/(y[w]-x[w]))
        return self
    def piece(self,tags,push=0.,back=False):
        """What carries one of these tags: corners, directions, flat places, distance to sharp edges, triangles."""
        pick=np.isin(self.tag,tags);t=self.t[pick];used,inv=np.unique(t,return_inverse=True);p,st=self.p[used],self.st[used]
        v=self.read("P",p,st);n=self.read("N",p,st);t=inv.reshape(-1,3);area=np.linalg.norm(np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]),axis=1);t=t[area>1e-9]
        v=v+n*push
        return dict(v=v,n=-n if back else n,uv=self.read("U",p,st),e=self.read("E",p,st),t=t[:,::-1] if back else t,patch=p)
    def lip(self,tags,deep,against=None):
        """The thickness of the skin around an opening: a strip inward from every edge between these tags and the rest."""
        pick=np.isin(self.tag,tags);a=self.t[pick][:,[0,1,1,2,2,0]].reshape(-1,2);o=~pick if against is None else np.isin(self.tag,against);b=self.t[o][:,[0,1,1,2,2,0]].reshape(-1,2);n=len(self.p)
        other=np.sort(b,1);k=np.sort(a,1);e=a[np.isin(k[:,0]*n+k[:,1],other[:,0]*n+other[:,1])]
        if not len(e): return None
        v=self.spots();m=self.read("N");x,y=v[e[:,0]],v[e[:,1]];nx,ny=m[e[:,0]],m[e[:,1]]
        q=np.stack([x,y,y-ny*deep,x-nx*deep],1);run=unit(y-x);face=unit(np.cross(run,(nx+ny)*.5));c=np.repeat(face[:,None],4,1)
        # A smooth turn around the corners.
        store={}
        for i,(s,t) in enumerate(e):
            for j in (s,t): store.setdefault(j,[]).append(i)
        for i,(s,t) in enumerate(e):
            for j,w in ((s,(0,3)),(t,(1,2))):
                near=[face[h] for h in store[j] if face[h]@face[i]>.5];c[i,list(w)]=unit(np.sum(near,0))
        length=np.linalg.norm(y-x,axis=1);start=np.cumsum(length)-length;uv=np.stack([np.c_[start,np.zeros(len(e))],np.c_[start+length,np.zeros(len(e))],np.c_[start+length,np.full(len(e),deep)],np.c_[start,np.full(len(e),deep)]],1)
        i=np.arange(len(e))*4;return dict(v=q.reshape(-1,3),n=c.reshape(-1,3),uv=uv.reshape(-1,2),e=np.full((len(e)*4,4),9.),t=np.r_[np.c_[i,i+2,i+1],np.c_[i,i+3,i+2]],patch=np.full(len(e)*4,-1))

def rows_between(rows,count,ends):
    """Smooth numbers between the given rows. ends: where the body closes in a round nose: 'nose', 'both' or ''."""
    r=np.asarray(rows,float);z0,z1=r[0,0],r[-1,0];x=(r[:,0]-z0)/(z1-z0)
    to={"nose":np.sqrt,"both":lambda x:np.arccos(1-2*x)/np.pi,"":lambda x:x}[ends];back={"nose":np.square,"both":lambda u:(1-np.cos(np.pi*u))*.5,"":lambda u:u}[ends]
    u=np.linspace(0,1,count);return z0+(z1-z0)*back(u),PchipInterpolator(to(np.clip(x,0,1)),r[:,1:],axis=0)(u),to(np.clip(x,0,1))

def body(rows,ends="nose",along=46,around=15,seams=()):
    """rows: [z, half width, top, bottom, height of the widest place, squareness above, squareness below]. 2 is round, 4 a soft box.
    seams: where a long body is cut so that it fits on the picture."""
    fine=520;z,q,keys=rows_between([list(r)+[2.2]*(7-len(r)) for r in rows],fine,ends);a=np.linspace(0,np.pi,481);s,c=np.sin(a),np.cos(a);P=np.zeros((fine,201,3))
    for i in range(fine):
        w,top,low,mid,up,dn=q[i];e=np.where(c>=0,2/up,2/dn);x=w*np.abs(s)**e;y=mid+np.where(c>=0,(top-mid)*np.abs(c)**e,(low-mid)*np.abs(c)**e)
        step=np.hypot(np.diff(x),np.diff(y));d=np.arctan2(np.diff(y),np.diff(x));turn=np.abs(np.r_[0,np.diff(np.unwrap(d))]);run=np.r_[0,np.cumsum(step+turn*.10*max(w,1e-4))];run/=max(run[-1],1e-12)
        g=np.linspace(0,1,201);P[i,:,0]=np.interp(g,run,x);P[i,:,1]=np.interp(g,run,y);P[i,:,2]=z[i]
    P[:,0,0]=P[:,-1,0]=0.
    whole=Patch(P);whole.N[:,0,0]=whole.N[:,-1,0]=0.;whole.N=unit(whole.N);s=Skin();cuts=[0]+[int(np.argmin(np.abs(z-x))) for x in seams]+[fine-1]
    for i,j in zip(cuts,cuts[1:]):
        part=Patch(P[i:j+1]);part.N=whole.N[i:j+1];s.put(part,np.linspace(0,1,max(3,round((j-i)/fine*along)+1)),np.linspace(0,1,around))
    return s

def facets(rows,smooth=()):
    """A body of flat panels. rows: [z, [[x, y], ... from the top down]]. Each panel has sharp edges, apart from the seams listed in smooth (corner numbers)."""
    s=Skin();k=len(rows[0][1])
    for (z0,a),(z1,b) in zip(rows,rows[1:]):
        for i in range(k-1):
            q=np.array([[*a[i],z0],[*a[i+1],z0],[*b[i+1],z1],[*b[i],z1]],float)
            if np.linalg.norm(np.cross(q[2]-q[0],q[3]-q[1]))<1e-6: continue
            f=np.linspace(0,1,65);u,v=f[None,:,None],f[:,None,None];P=(q[0]*(1-u)+q[1]*u)*(1-v)+(q[3]*(1-u)+q[2]*u)*v
            onaxis=lambda j:abs(a[j][0])<1e-6 and abs(b[j][0])<1e-6
            s.put(Patch(P,(i not in smooth and not onaxis(i),i+1 not in smooth and not onaxis(i+1),1,1)),np.linspace(0,1,3),np.linspace(0,1,3))
    return s
