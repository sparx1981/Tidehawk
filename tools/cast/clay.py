# Shapes for what people carry. Everything goes into a Bag: points with normals, a place on the
# sheet, a colour, and how much each bone moves them.
import numpy as np
from body import BONES,unit
from motion import rx,ry,rz,about

SLOTS=BONES+["tool"]                    # The last one is what the hands hold.
def bone(name): w=np.zeros(len(SLOTS));w[SLOTS.index(name)]=1;return w

class Bag:
    def __init__(self): self.v=[];self.n=[];self.uv=[];self.c=[];self.w=[];self.t=[];self.count=0;self.a=[]
    def add(self,v,n,uv,c,w,t,a=.5):
        """a is what it is made of: 0 a lamp, .5 cloth or skin, 1 metal."""
        v=np.asarray(v,float);m=len(v)
        self.v.append(v);self.n.append(unit(n));self.uv.append(np.asarray(uv,float))
        self.c.append(np.broadcast_to(np.asarray(c,float),(m,3)).copy());self.w.append(np.broadcast_to(np.asarray(w,float),(m,len(SLOTS))).copy())
        self.a.append(np.broadcast_to(np.asarray(a,float),(m,)).copy());self.t.append(np.asarray(t,int).reshape(-1,3)+self.count);self.count+=m
    def whole(self):
        """Everything in one, without the points that no face uses."""
        v,n,uv,c,w,t,a=(np.concatenate(x) for x in (self.v,self.n,self.uv,self.c,self.w,self.t,self.a));used=np.unique(t);at=np.zeros(len(v),int);at[used]=np.arange(len(used))
        return v[used],n[used],uv[used],c[used],w[used],at[t],a[used]

def tone(h):
    if not isinstance(h,str): return np.asarray(h,float)
    return np.array([int(h[i:i+2],16) for i in (0,2,4)])/255.

def fold(u): u=np.mod(u,2.);return 1-np.abs(1-u)        # Back and forth across a patch, without a seam.

class Maker:
    """Builds in a local frame: at is the frame, in metres."""
    def __init__(self,bag,sheet,patch=.36): self.bag=bag;self.sheet=sheet;self.patch=patch;self.R=np.eye(3);self.o=np.zeros(3);self.w=bone("chest");self.seed=0
    def frame(self,o=(0,0,0),R=None): self.o=np.asarray(o,float);self.R=np.eye(3) if R is None else R;return self
    def on(self,w): self.w=bone(w) if isinstance(w,str) else w;return self
    def put(self,v,n,uv,color,stuff,t,a=None):
        v=np.asarray(v,float)@self.R.T+self.o;n=np.asarray(n,float)@self.R.T
        w=self.w(v) if callable(self.w) else self.w
        k=(1. if stuff in("metal",) else .5) if a is None else a
        self.bag.add(v,n,self.sheet.place(stuff,fold(np.asarray(uv,float))),tone(color),w,t,k)
    def jog(self): self.seed+=1;return np.array([self.seed*.37%2,self.seed*.61%2])
    def box(self,c,size,color,stuff="cordura",turn=None,bevel=None,taper=(1.,1.),a=None):
        """taper narrows the top in x and z."""
        h=np.asarray(size,float)/2;b=min(h)*.45 if bevel is None else min(bevel,min(h)*.9)
        T=np.eye(3) if turn is None else turn;v=[];n=[];uv=[];at={};jog=self.jog()
        for axis in range(3):
            for s in (-1,1):
                for i in (-1,1):
                    for k in (-1,1):
                        q=np.zeros(3);o=[x for x in range(3) if x!=axis]
                        q[axis]=s*h[axis];q[o[0]]=i*(h[o[0]]-b);q[o[1]]=k*(h[o[1]]-b)
                        f=(q[1]/h[1]+1)/2;q[0]*=1+(taper[0]-1)*f;q[2]*=1+(taper[1]-1)*f
                        m=np.zeros(3);m[axis]=s;at[axis,s,i,k]=len(v);v.append(q);n.append(m);p=[q[o[1]],q[o[0]]] if axis==0 else [q[o[0]],q[o[1]]];uv.append(np.array(p)/self.patch+jog)
        t=[]
        def quad(a,b_,c_,d):
            p=[np.asarray(v[i]) for i in (a,b_,c_,d)];m=sum(np.asarray(n[i]) for i in (a,b_,c_,d))
            if np.cross(p[2]-p[0],p[3]-p[1]).dot(m)<0: a,b_,c_,d=d,c_,b_,a
            t.extend([[a,b_,c_],[a,c_,d]])
        for axis in range(3):
            for s in (-1,1): quad(at[axis,s,-1,-1],at[axis,s,1,-1],at[axis,s,1,1],at[axis,s,-1,1])
        for x,y,z in ((0,1,2),(0,2,1),(1,2,0)):          # Edges along z between the faces of x and y.
            for s in (-1,1):
                for r in (-1,1):
                    def corner(face,side,other,e):
                        o=[q for q in range(3) if q!=face];k={other[0]:other[1],z:e};return at[face,side,k[o[0]],k[o[1]]]
                    quad(corner(x,s,(y,r),-1),corner(x,s,(y,r),1),corner(y,r,(x,s),1),corner(y,r,(x,s),-1))
        for s in (-1,1):
            for r in (-1,1):
                for e in (-1,1):
                    tri=[at[0,s,r,e],at[1,r,s,e],at[2,e,s,r]];p=[np.asarray(v[i]) for i in tri]
                    if np.cross(p[1]-p[0],p[2]-p[0]).dot([s,r,e])<0: tri=tri[::-1]
                    t.append(tri)
        self.put(np.array(v)@T.T+np.asarray(c,float),np.array(n)@T.T,uv,color,stuff,t,a);return self
    def tube(self,path,radii,color,stuff="metal",sides=10,caps=True,a=None,up=None):
        """Along the path. A radius may be a pair: across and along the up side."""
        p=np.asarray(path,float);m=len(p);r=np.array([x if np.ndim(x) else (x,x) for x in (radii if np.ndim(radii) else [radii]*m)],float)
        d=np.gradient(p,axis=0) if m>2 else np.repeat((p[-1]-p[0])[None],m,0);d=unit(d)
        ref=np.array([0,1.,0]) if up is None else np.asarray(up,float)
        if abs(d[0].dot(unit(ref)))>.97: ref=np.array([1.,0,0]) if up is None else ref
        side=None;v=[];n=[];uv=[];t=[];jog=self.jog();run=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
        ang=np.linspace(0,2*np.pi,sides+1);girth=2*np.pi*r.mean()
        for i in range(m):
            s=np.cross(d[i],ref) if side is None or up is not None else side-d[i]*side.dot(d[i]);side=unit(s);u=np.cross(side,d[i])
            v.append(p[i]+np.cos(ang)[:,None]*side*r[i,0]+np.sin(ang)[:,None]*u*r[i,1]);n.append(np.cos(ang)[:,None]*side/r[i,0]+np.sin(ang)[:,None]*u/r[i,1])
            uv.append(np.c_[ang/(2*np.pi)*max(.2,girth/self.patch),np.full(sides+1,run[i]/self.patch)]+jog)
        k=sides+1
        for i in range(m-1):
            for j in range(sides): a0=i*k+j;t+=[[a0,a0+1,a0+k+1],[a0,a0+k+1,a0+k]]
        v=np.concatenate(v);n=unit(np.concatenate(n));uv=np.concatenate(uv);t=np.array(t)
        mid=v[t[:,0]];face=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])
        if (face*n[t[:,0]]).sum()<0: t=t[:,::-1]
        # Slopes show in the normals.
        slope=np.gradient(r.mean(1),np.maximum(run,1e-6)+np.arange(m)*1e-9) if m>1 else np.zeros(m);n=unit(n-np.repeat(slope,k)[:,None]*np.repeat(d,k,0))
        self.put(v,n,uv,color,stuff,t,a)
        if caps:
            for i,s in ((0,-1.),(m-1,1.)):
                ring=v[i*k:i*k+sides];c=p[i];q=np.vstack([ring,c]);f=[[j,(j+1)%sides,sides] for j in range(sides)]
                g=np.cross(q[f[0][1]]-q[f[0][0]],q[f[0][2]]-q[f[0][0]])
                if g.dot(d[i]*s)<0: f=[x[::-1] for x in f]
                self.put(q,np.repeat((d[i]*s)[None],len(q),0),(q-c)[:,:2]/self.patch+jog,color,stuff,f,a)
        return self
    def ball(self,c,size,color,stuff="metal",turn=None,rings=6,sides=10,a=None,top=1.,bottom=-1.):
        size=np.asarray(size,float)*np.ones(3);T=np.eye(3) if turn is None else turn
        la=np.linspace(np.arcsin(bottom),np.arcsin(top),rings+1);lo=np.linspace(0,2*np.pi,sides+1)
        d=np.array([[np.cos(a_)*np.cos(b),np.sin(a_),np.cos(a_)*np.sin(b)] for a_ in la for b in lo]);k=sides+1
        t=[]
        for i in range(rings):
            for j in range(sides): a0=i*k+j;t+=[[a0,a0+k,a0+k+1],[a0,a0+k+1,a0+1]]
        uv=np.c_[np.tile(lo,rings+1)*size.mean(),np.repeat(la,k)*size.mean()]/self.patch+self.jog()
        self.put((d*size)@T.T+np.asarray(c,float),(d/size)@T.T,uv,color,stuff,t,a);return self
    def grid(self,P,color,stuff="cordura",flip=False,a=None,uv=None,wrap=False):
        """A sheet of points, rows by columns."""
        P=np.asarray(P,float);m,k=P.shape[:2]
        du=np.gradient(P,axis=1) if k>1 else 0;dv=np.gradient(P,axis=0)
        if wrap: du[:,0]=du[:,-1]=P[:,1]-P[:,-2]
        n=np.cross(du,dv);n=unit(n if not flip else -n)
        if uv is None:
            u=np.cumsum(np.r_[0,np.linalg.norm(np.diff(P[m//2],axis=0),axis=1)]);v=np.cumsum(np.r_[0,np.linalg.norm(np.diff(P[:,k//2],axis=0),axis=1)])
            uv=np.stack(np.meshgrid(u,v),-1)/self.patch+self.jog()
        t=[]
        for i in range(m-1):
            for j in range(k-1): a0=i*k+j;q=[[a0,a0+1,a0+k+1],[a0,a0+k+1,a0+k]];t+=[x[::-1] for x in q] if flip else q
        self.put(P.reshape(-1,3),n.reshape(-1,3),np.asarray(uv).reshape(-1,2),color,stuff,t,a);return self

class Around:
    """How far clothes reach around an axis, by height and direction, so gear can lie on them."""
    def __init__(self,spots,weights,low,high,axis=(0.,0.),rows=34,cols=72,soft=2):
        x=spots[:,0]-axis[0];z=spots[:,2]-axis[1];y=spots[:,1];keep=(y>low)&(y<high)
        a=np.arctan2(x,-z)[keep];r=np.hypot(x,z)[keep];i=np.clip(((y[keep]-low)/(high-low)*rows).astype(int),0,rows-1);j=((a/(2*np.pi)+.5)*cols).astype(int)%cols
        R=np.full((rows,cols),-1.);np.maximum.at(R,(i,j),r);W=np.zeros((rows,cols,len(SLOTS)));np.add.at(W,(i,j),weights[keep])
        for _ in range(30):                    # Fill what no point reached.
            gap=R<0
            if not gap.any(): break
            s=np.zeros_like(R);c=np.zeros_like(R)
            for di,dj in ((0,1),(0,-1),(1,0),(-1,0)):
                q=np.roll(R,dj,1);ii=np.clip(np.arange(rows)+di,0,rows-1);q=q[ii];g=q>=0;s+=np.where(g,q,0);c+=g
            R=np.where(gap&(c>0),s/np.maximum(c,1),R)
        for _ in range(soft):
            m=np.maximum.reduce([R,np.roll(R,1,1),np.roll(R,-1,1)]);R=.5*m+.25*(np.roll(m,1,1)+np.roll(m,-1,1));e=np.vstack([R[:1],R,R[-1:]]);R=.5*R+.25*(e[:-2]+e[2:])
        for _ in range(6): e=np.concatenate([W[:1],W,W[-1:]]);W=W+.5*(np.roll(W,1,1)+np.roll(W,-1,1)+e[:-2]+e[2:])
        self.R=R;self.W=W/np.maximum(W.sum(-1,keepdims=True),1e-9);self.low=low;self.high=high;self.axis=axis;self.rows=rows;self.cols=cols
    def _at(self,M,y,a):
        i=np.clip((np.asarray(y,float)-self.low)/(self.high-self.low)*self.rows-.5,0,self.rows-1.001);j=(np.asarray(a,float)/(2*np.pi)+.5)*self.cols-.5
        i0=i.astype(int);j0=np.floor(j).astype(int);fi=i-i0;fj=j-j0
        if M.ndim==3: fi=fi[...,None];fj=fj[...,None]
        g=lambda p,q:M[p,q%self.cols]
        return (g(i0,j0)*(1-fj)+g(i0,j0+1)*fj)*(1-fi)+(g(i0+1,j0)*(1-fj)+g(i0+1,j0+1)*fj)*fi
    def out(self,y,a,off=0.):
        y,a=np.broadcast_arrays(np.asarray(y,float),np.asarray(a,float));r=self._at(self.R,y,a)+off
        return np.stack([self.axis[0]+r*np.sin(a),y,self.axis[1]-r*np.cos(a)],-1)
    def facing(self,y,a):
        y,a=np.broadcast_arrays(np.asarray(y,float),np.asarray(a,float));e=.02;du=self.out(y,a+.12)-self.out(y,a-.12);dv=self.out(y+e,a)-self.out(y-e,a);n=unit(np.cross(du,dv));o=np.stack([np.sin(a),0*np.asarray(y,float),-np.cos(a)],-1)
        return np.where((n*o).sum(-1,keepdims=True)<0,-n,n)
    def weights(self,p):
        x=p[:,0]-self.axis[0];z=p[:,2]-self.axis[1];return self._at(self.W,p[:,1],np.arctan2(x,-z))
    def basis(self,y,a):
        """Right, up and outward for something lying here."""
        n=self.facing(y,a);r=unit(np.cross([0,1.,0],n));return np.stack([r,np.cross(n,r),n],1)
