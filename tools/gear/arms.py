# The pilot's arm as it is seen in first person: leather glove, flight suit sleeve, cuff strap and watch.
import math,os
import bpy,bmesh
import numpy as np
import body
from smith import *

HERE=os.path.dirname(os.path.abspath(__file__))
BONES=body.BONES+["twist"]          # "twist" sits at the wrist end of the forearm and takes the roll of the hand.
PARENT=dict(body.PARENT,twist="lowerarm",hand="twist")
CUFF=-.0285                         # Where the sleeve ends, along the arm from the wrist.

def normals(spots,faces):
    out=np.zeros_like(spots)
    for f in faces:
        p=spots[f]
        n=np.cross(p[2]-p[0],p[(3 if len(f)>3 else 1)]-p[1]) if len(f)>3 else np.cross(p[1]-p[0],p[2]-p[0])
        for i in f: out[i]+=n
    return out/np.maximum(1e-12,np.linalg.norm(out,axis=1,keepdims=True))

def relax(spots,faces,which,rounds=4,share=.5):
    near={}
    for f in faces:
        for a,b in zip(f,f[1:]+f[:1]): near.setdefault(a,set()).add(b);near.setdefault(b,set()).add(a)
    for _ in range(rounds):
        new=spots.copy()
        for i in which: new[i]=spots[i]*(1-share)+share*np.mean([spots[j] for j in near[i]],0)
        spots=new
    return spots

def weights_of(a,index):
    """Shares per bone, with the forearm divided between its two ends."""
    w=a["weights"][index]
    out=np.zeros((len(index),len(BONES)))
    out[:,:len(body.BONES)]=w
    along=np.clip((a["spots"][index][:,0]+.20)/.17,0.,1.)
    f=out[:,1].copy()
    out[:,1]=f*(1-along);out[:,-1]=f*along
    # Leather under the cuff stays with the forearm. The wrist bends in front of it.
    stay=np.clip((-.004-a["spots"][index][:,0])/.014,0.,1.);stay=stay*stay*(3-2*stay)
    h=body.BONES.index("hand");k=out[:,h]*stay
    out[:,h]-=k;out[:,-1]+=k
    return out/np.maximum(1e-9,out.sum(1,keepdims=True))

def glove(a):
    """The hand itself, a little thicker, cut off under the sleeve."""
    w=a["weights"];P=a["spots"]
    inside=(w.sum(1)>.5)&(P[:,0]>-.066)
    both=[(f,c) for f,c in zip(a["faces"],a["corners"]) if all(inside[i] for i in f)]
    faces=[f for f,_ in both]
    uvs=[a["uvs"][i] for _,c in both for i in c]
    used=sorted({i for f in faces for i in f})
    new={v:k for k,v in enumerate(used)}
    faces=[[new[i] for i in f] for f in faces]
    spots=P[used].copy()
    tips=[k for k,v in enumerate(used) if max(w[v,body.BONES.index(f+"_03")] for f in body.FINGERS)>.3]
    spots=relax(spots,faces,tips,3)                  # No fingernails through leather.
    spots=spots+normals(spots,faces)*.0015
    return spots,faces,weights_of(a,np.array(used)),uvs

def cloth(mid,half):
    """The simulated sleeve, pressed flat where the strap goes round it."""
    R=np.load(os.path.join(HERE,"sleeve.npz"))["cloth"].astype(float)
    press=np.clip((R[...,0]-(CUFF-.0420))/.010,0.,1.)
    press=press*press*(3-2*press)
    q=np.sqrt(((R[...,1]-mid[1])/(half[1]+.0036))**2+((R[...,2]-mid[2])/(half[2]+.0036))**2)
    size=1+(np.minimum(1.,1/q)-1)*press
    for k in (1,2): R[...,k]=mid[k]+(R[...,k]-mid[k])*size
    return R

def thin(R,rows,cols):
    """Fewer rows and columns for the game, with more of them towards the hand."""
    n,m,_=R.shape
    t=np.linspace(0,1,rows);x=(t*.35+(1-(1-t)**1.7)*.65)*(n-1)
    i=np.minimum(np.floor(x).astype(int),n-2);f=(x-i)[:,None,None]
    y=np.linspace(0,m,cols,endpoint=False);j=np.floor(y).astype(int);h=(y-j)[None,:,None]
    row=lambda k:R[k][:,j%m]*(1-h)+R[k][:,(j+1)%m]*h
    return row(i)*(1-f)+row(i+1)*f,x

def sleeve_weights(a,spots):
    """Bends at the elbow over a hand's width."""
    elbow=a["at"]["lowerarm"]
    up=body.unit(a["at"]["lowerarm"]-a["at"]["upperarm"]);down=body.unit(a["at"]["hand"]-elbow)
    t=(spots-elbow)@body.unit(up+down)
    fore=np.clip(t/.11+.5,0.,1.);fore=fore*fore*(3-2*fore)
    along=np.clip((spots[:,0]+.20)/.17,0.,1.)
    out=np.zeros((len(spots),len(BONES)))
    out[:,0]=1-fore;out[:,1]=fore*(1-along);out[:,-1]=fore*along
    return out

def tube_faces(rows,cols,first=0):
    return [(first+r*cols+c,first+r*cols+(c+1)%cols,first+(r+1)*cols+(c+1)%cols,first+(r+1)*cols+c) for r in range(rows-1) for c in range(cols)]

def solid(name,spots,faces,uvs=None):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(p) for p in spots],[],[tuple(f) for f in faces])
    o=bpy.data.objects.new(name,mesh)
    bpy.context.scene.collection.objects.link(o)
    if uvs is not None:
        layer=mesh.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv",np.array(uvs,np.float32).reshape(-1))
    return o

def unroll(grid):
    """Flat cloth: how far around and along every point of a tube lies, in metres. The seam is closed by one more column."""
    closed=np.concatenate([grid,grid[:,:1]],1)
    around=np.linalg.norm(np.diff(closed,axis=1),axis=2).sum(1).mean()
    along=np.concatenate([[0.],np.cumsum(np.linalg.norm(np.diff(grid,axis=0),axis=2).mean(1))])
    n,m=closed.shape[:2]
    return np.stack([np.tile(np.linspace(0,around,m),(n,1)),np.tile(along[:,None],(1,m))],2)

def tube(name,grid):
    """A tube with its own flat layout."""
    n,m,_=grid.shape
    flat=unroll(grid)
    faces=tube_faces(n,m)
    uvs=[flat[r+dr,c+dc] for r in range(n-1) for c in range(m) for dr,dc in ((0,0),(0,1),(1,1),(1,0))]
    return solid(name,grid.reshape(-1,3),faces,uvs)

def cuff_ring(grid,share,by):
    """An outline around the sleeve near its end, pushed out a little."""
    n=len(grid)
    x=share*(n-1);i=min(int(x),n-2);ring=grid[i]*(1-(x-i))+grid[i+1]*(x-i)
    mid=ring.mean(0)
    d=ring-mid;d[:,0]=0
    return ring+d/np.linalg.norm(d,axis=1,keepdims=True)*by

def strap(a):
    """A band that pulls the sleeve tight over the glove, with a loose tab that closes it."""
    K=40
    hand=a["spots"][(a["weights"].sum(1)>.5)]
    near=hand[abs(hand[:,0]-(CUFF-.010))<.012]
    mid=near.mean(0)
    half=(near.max(0)-near.min(0))*.5
    def ring(x,out):
        return [(x,mid[1]+(half[1]+out)*math.cos(2*math.pi*i/K),mid[2]+(half[2]+out)*math.sin(2*math.pi*i/K)) for i in range(K)]
    x0,x1=CUFF-.0290,CUFF-.0020
    # It starts inside the glove, so that no light gets in between.
    band=np.array([ring(x1-.0070,-.0060),ring(x1-.0010,.0030),ring(x1+.0016,.0072),ring(x1+.0010,.0086),ring(x1,.0090),ring((x0+x1)/2,.0093),ring(x0,.0090),ring(x0-.0010,.0084),ring(x0-.0014,.0060)])
    # The tab: a curved tongue over the back of the wrist.
    tab=[]
    M=14
    for r,(f,lift) in enumerate(((.0,.0094),(.0,.0112),(.14,.0116),(.86,.0116),(1.,.0112),(1.,.0094))):
        row=[]
        for i in range(M):
            t=i/(M-1);ang=-2.45+t*1.35
            narrow=1.-.35*max(0.,(t-.82)/.18)**2
            x=(x0+x1)/2+(f-.5)*(x1-x0)*.86*narrow
            up=lift+.0016*max(0.,t-.75)*4.
            row.append((x,mid[1]+(half[1]+up)*math.cos(ang),mid[2]+(half[2]+up)*math.sin(ang)))
        tab.append(row)
    return band,np.array(tab),mid,half

def sheet(name,grid,ends=True):
    n,m,_=grid.shape
    faces=[(r*m+c,r*m+c+1,(r+1)*m+c+1,(r+1)*m+c) for r in range(n-1) for c in range(m-1)]
    if ends:
        faces.append(tuple(r*m for r in range(n)))
        faces.append(tuple(r*m+m-1 for r in reversed(range(n))))
    return solid(name,grid.reshape(-1,3),faces)

def watch(mid,half):
    """A pilot's watch on the back of the left wrist. Returns parts, and where the hands turn."""
    g=Gun("watch")
    x=CUFF-.0155
    face=(x,mid[1]+.002,mid[2]-half[2]-.0100)
    def disc(profile,sides=36):
        # Lathes turn around Z here; the face looks to -Z, away from the wrist.
        return lathe([(face[2]-h,r) for h,r in profile],(face[0],face[1]),sides)
    g.add(ease(disc([(-.0040,.0185),(.0020,.0198),(.0046,.0198),(.0052,.0190)]),.0005),"watch","case")
    bezel=disc([(.0050,.0196),(.0052,.0204),(.0070,.0204),(.0082,.0186),(.0082,.0160),(.0050,.0160)],36)
    g.add(ease(bezel,.0003),"watch","case")
    for i in range(12):
        t=i*math.pi/6
        g.add(ease(box((face[0]+.0206*math.cos(t),face[1]+.0206*math.sin(t),face[2]-.0060),(.0022,.0040,.0018),(0,0,t)),.0003),"watch","case")
    g.add(disc([(.0058,.0162),(.0060,.0162)]),"watch","dial")
    for i in range(12):
        t=i*math.pi/6
        long=.0036 if i%3==0 else .0022
        g.add(box((face[0]+(.0146-long*.5)*math.cos(t),face[1]+(.0146-long*.5)*math.sin(t),face[2]-.00615),(long,.0012 if i%3==0 else .0008,.0003),(0,0,t)),"watch","glow")
    for s in (0.,):
        g.add(ease(rod((face[0]+.0195,face[1],face[2]-.0030),(face[0]+.0235,face[1],face[2]-.0030),.0026,sides=14),.0004),"watch","case")
    # Lugs and strap around the wrist.
    K=34
    rows=[]
    for dx,lift in ((-.0098,.0098),(-.0094,.0116),(.0094,.0116),(.0098,.0098)):
        rows.append([(x+dx,mid[1]+(half[1]+lift)*math.cos(2*math.pi*i/K),mid[2]+(half[2]+lift)*math.sin(2*math.pi*i/K)) for i in range(K)])
    o=tube("band",np.array(rows))
    g.add(o,"watch","strap")
    for s in (-1,1): g.add(ease(box((x,face[1]+s*.0205,face[2]+.0010),(.0180,.0070,.0050),(s*.45,0,0)),.0010),"watch","case")
    # Hands point along +Y at twelve. They turn about the face's middle.
    at=(0.,0.,0.)
    for name,long,wide,lift in (("hour",.0080,.0016,.0000),("minute",.0125,.0011,.0005)):
        o=plate([(0,0),(0,1)],0,1) if False else sections([[(-wide*.5,-.0020,-lift),(wide*.5,-.0020,-lift),(wide*.35,long,-lift),(0.,long+.0012,-lift),(-wide*.35,long,-lift)],[(-wide*.5,-.0020,-lift-.0003),(wide*.5,-.0020,-lift-.0003),(wide*.35,long,-lift-.0003),(0.,long+.0012,-lift-.0003),(-wide*.35,long,-lift-.0003)]])
        g.add(o,name,"glow")
    return g,(face[0],face[1],face[2]-.0064)
