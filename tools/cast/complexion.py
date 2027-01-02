# The skin of a face from close by: colour, pores, lines, and where hair grows. Everything is painted in
# millimetres on the head that all others come from, so pores keep their size over nose, cheek and brow.
import os
import numpy as np
import cv2
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter,distance_transform_edt
import atlas,heads
from atlas import linear,screen

N=1024
def soft(a,b,x): t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def bell(x,w): return np.exp(-(x/w)**2)
def unit(v): return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)

class Ground:
    """The head spread out flat: where each texel lies, in millimetres from between the eyes."""
    def __init__(self,kit):
        self.kit=kit;q=kit.ref[kit.point];self.o=.5*(kit.eye[0]+kit.eye[1])
        P,self.on=heads.raster(kit.uv,kit.full,q,N);self.P=(P-self.o)*1000;p=self.P
        self.x=np.abs(p[...,0]);self.y=p[...,1];self.z=p[...,2]             # z is negative in front.
        f=lambda v:(np.asarray(v)-self.o)*1000
        self.nose=f(kit.nose);self.mouth=f(kit.mouth);self.chin=f(kit.chin);self.eye=f(kit.eye[1]);self.out=f(kit.ref[kit.lids[1]][np.argmax(kit.ref[kit.lids[1]][:,0])])
        self.du=np.gradient(p,axis=1);self.dv=np.gradient(p,axis=0);self.su=np.maximum(np.linalg.norm(self.du,axis=-1),.08);self.sv=np.maximum(np.linalg.norm(self.dv,axis=-1),.08)
        y,x=np.mgrid[:N,:N]+.5;self.old=heads.back(np.stack([x/N,1-y/N],-1))
        self.area=self.su*self.sv*self.on
        lip=np.zeros((N,N),np.uint8);r=(kit.uv[np.isin(kit.point,kit.lips)]*[N,-N]+[0,N]);self.slit=r
        d=cKDTree(r).query(np.stack([x,y],-1).reshape(-1,2))[0].reshape(N,N)*.3
        # The lips: two arcs around their line.
        k=np.clip(1-(self.x/25.5)**2,0,1);bow=1-.16*bell(self.x,2.6);up=7.6*k**.62*bow;low=10.2*k**.55;h=self.y-self.mouth[1]
        self.lip=np.where(h>0,soft(up+1.2,up-1.2,h),soft(low+1.4,low-1.4,-h))*(self.z<self.mouth[2]+16)*(self.x<27);self.line=d
        self.face=soft(95,70,np.hypot(self.x*.95,(self.y+28)*.8))*soft(10,-25,self.z)
    def photo(self,path):
        a=cv2.cvtColor(cv2.imread(path),cv2.COLOR_BGR2RGB);n=a.shape[0];return cv2.remap(a,np.float32(self.old[...,0]*n-.5),np.float32((1-self.old[...,1])*n-.5),cv2.INTER_CUBIC).astype(float)/255
    def scatter(self,gap,seed,where=None):
        """Points about gap millimetres apart, no matter how the map is stretched."""
        r=np.random.default_rng(seed);w=self.area/(gap*gap)*(1. if where is None else where);y,x=np.nonzero(r.random((N,N))<w);return np.stack([y+r.random(len(y))-.5,x+r.random(len(y))-.5],1),r
    def at(self,yx,a): i=np.clip(np.round(yx).astype(int),0,N-1);return a[i[:,0],i[:,1]]
    def cells(self,gap,seed,even=2):
        """Distance to the closest and the second closest of many points."""
        yx,_=self.scatter(gap,seed);p=self.at(yx,self.P)+np.random.default_rng(seed).normal(0,gap*.12,(len(yx),3))
        d,_=cKDTree(p).query(self.P.reshape(-1,3),2,distance_upper_bound=gap*4,workers=4);d=np.minimum(d,gap*4);return d[:,0].reshape(N,N),d[:,1].reshape(N,N)
    def tilt(self,h):
        """Normals of a height in millimetres."""
        gx=np.gradient(h,axis=1)/self.su;gy=np.gradient(h,axis=0)/self.sv;n=np.stack([-gx,gy,np.ones_like(h)],-1);return unit(n)*.5+.5
    def wave(self,cell,seed):
        """Soft noise in the space around the head."""
        r=np.random.default_rng(seed);out=0.
        for _ in range(26): d=unit(r.normal(size=3))/cell*r.uniform(.35,1.7)*np.pi;out=out+np.sin(self.P@d+r.uniform(0,6.28))
        return out/26**.5*1.4
    def toward(self,d):
        """A direction on the head as a step on the map, for a millimetre."""
        return np.stack([(d*self.dv).sum(-1)/self.sv**2,(d*self.du).sum(-1)/self.su**2],-1)

def lines(g,pts,wide,depth,seed,wobble=.5):
    """A crease through these points, x and y in millimetres, on both sides of the face."""
    p=np.array(pts,float);t=np.linspace(0,1,80);k=np.linspace(0,1,len(p));c=np.stack([np.interp(t,k,p[:,0]),np.interp(t,k,p[:,1])],1)
    for _ in range(6): c[1:-1]=.25*c[:-2]+.5*c[1:-1]+.25*c[2:]
    r=np.random.default_rng(seed);c[:,1]+=np.interp(t,np.linspace(0,1,9),r.normal(0,wobble,9))
    q=np.stack([g.x+.35*g.wave(9,seed),g.y+.35*g.wave(9,seed+1)],-1);d,i=cKDTree(c).query(q.reshape(-1,2),workers=4);d=d.reshape(N,N);i=i.reshape(N,N)/79
    return depth*bell(d,wide)*np.clip(np.minimum(i,1-i)*5+.05,0,1)*(g.z<-5)

def relief(g,path,age,woman,seed):
    """Height of the skin in millimetres, how shiny it is, and how deep its hollows are."""
    h=np.zeros((N,N));e=g.eye;o=g.out;face=g.face
    # Big pores on the nose and the cheeks beside it, small ones elsewhere. Close by, the shader adds the finest.
    a,b=g.cells(1.25,seed);zone=np.clip(bell(np.hypot(g.x-10,g.y-g.nose[1]-4),24)+.55*bell(np.hypot(g.x,g.y-45),30)*(g.y>10)+.35*bell(np.hypot(g.x,g.y-g.chin[1]),18),0,1)*(1-g.lip);pore=bell(a,.34)*zone
    h-=pore*(.085 if not woman else .06)*(1+.5*age)
    c,d=g.cells(1.9,seed+1);h+=.022*soft(0,.55,d-c)*(.6+.4*age)*(1-.7*g.lip)
    c,d=g.cells(.95,seed+2);h+=.012*soft(0,.3,d-c)
    h+=.05*g.wave(3.2,seed+3)*.5+.05*g.wave(7,seed+4)*(1+age)
    # Lines that the photograph shows.
    k=np.log(np.maximum(linear(g.photo(path))@[.3,.55,.15],.004));k=gaussian_filter(k,1.3)-gaussian_filter(k,9.);h+=np.clip(k,-.3,.25)*(.22+1.1*age)*face*(1-.6*g.lip)
    f=lambda *q,**w: lines(g,*q,**w)
    lo=g.mouth
    for i,(y,s) in enumerate(((27,.5),(35,1.),(43,1.),(51,.8),(58,.4))): h-=f([(0,y+1),(14,y),(28,y+1.5),(40,y-1)],1.1,(.03+.34*age)*s,seed+10+i,wobble=1.1)
    for i,(t,s) in enumerate(((34,.8),(18,1.),(2,1.),(-15,1.),(-32,.8))):
        c,w=np.cos(np.radians(t)),np.sin(np.radians(t));r=12+5*np.cos(i*2.1);h-=f([(o[0]+5+k*c,o[1]+1+k*w*1.1) for k in (0,r*.5,r)],.55,(.02+.26*age)*s,seed+20+i,wobble=.4)
    for i,(k,s) in enumerate(((6.0,1.),(9.5,.8),(13,.6))): h-=f([(e[0]-15,e[1]-2-k*.55),(e[0]-5,e[1]-4-k),(e[0]+6,e[1]-3-k),(e[0]+15,e[1]-1-k*.5)],.8,(.05+.24*age)*s,seed+30+i,wobble=.3)
    h-=f([(6.5,8),(7.2,16),(6.2,25)],1.1,.02+.30*age*(not woman)+.10*age,seed+40)
    h-=f([(g.nose[0]+17,g.nose[1]+4),(g.nose[0]+22,g.nose[1]-6),(26.5,lo[1]+8),(30.5,lo[1]-1)],1.9,.10+.55*age,seed+41)
    h-=f([(26,lo[1]-3),(28.5,lo[1]-13),(28,lo[1]-24)],1.5,.02+.34*age,seed+42)
    h-=f([(0,lo[1]-15),(9,lo[1]-15),(16,lo[1]-12)],2.2,.14+.16*age,seed+43)
    for i,y in enumerate((-132,-118,-146)): h-=f([(0,y),(25,y+5),(48,y+14)],1.0,(.16+.34*age)*(1. if i==0 else .6),seed+44+i,wobble=1.2)
    # Lips: fine upright folds, and a soft rim.
    u=g.x*np.sign(g.P[...,0])+1.1*g.wave(6,seed+50);fold=np.abs(np.sin(u*1.55+.8*np.sin(u*.63+2)))**.6;h-=g.lip*(1-fold)*(.11+.08*age)
    rim=g.lip*(1-g.lip)*4;h+=.05*rim
    hollow=np.clip(1-pore*.35-np.clip(gaussian_filter(h,3)-h,0,.25)*1.9,.3,1)
    oil=np.clip(bell(np.hypot(g.x*.8,g.y-g.nose[1]-6),17)+.75*bell(g.y-38,20)*bell(g.x,30)+.5*bell(np.hypot(g.x,g.y-g.chin[1]),15)+.25*bell(np.hypot(g.x-34,g.y+18),14),0,1)
    rough=.60-.13*oil-.16*g.lip+.05*g.wave(5,seed+60)+.04*age+.05*(1-hollow)
    return h,np.clip(rough,.3,.8),hollow,pore

def colour(g,packs,mix,age,woman,pore,hollow,seed):
    c=0
    for path,share in mix: c=c+share*linear(g.photo(atlas.pictures(os.path.join(packs,path))[0]))
    lum=c@[.3,.55,.15];skin=np.median(c[g.on&(g.face>.6)],0);deep=1-np.clip(skin@[.3,.55,.15]/.35,0,1)
    # The photographs have short hair painted on the scalp, stretched here. Ours is drawn hair by hair.
    scalp=hairline(g);calm=gaussian_filter(c,(14,14,0));flat=skin*(.90+.10*(calm/np.maximum(calm.mean(-1,keepdims=True),1e-4)))
    wide=np.maximum(scalp,np.clip(gaussian_filter(scalp,16)*2.6,0,1)*(g.x>44))[...,None];c=c*(1-wide)+(.25*calm+.75*flat*.95)*wide
    # Blood under the skin, and where it is thin.
    red=.55*bell(np.hypot(g.x,g.y-g.nose[1]),11)+.38*bell(np.hypot(g.x-36,g.y+26),20)+.35*bell(np.hypot(g.x,g.y-g.chin[1]),11)+.5*soft(66,74,g.x)*(g.y>-60)*(g.y<25)+.30*bell(np.hypot(g.x-g.eye[0],g.y-3),13)+.10*g.wave(11,seed)+.06*g.wave(4,seed+1)
    c*=1+red[...,None]*np.array([.10,-.10,-.10])*(1-.55*deep)
    c*=1+(.05*g.wave(14,seed+2)+.035*g.wave(5,seed+3)+.03*g.wave(2.2,seed+4))[...,None]*np.array([.8,1.,1.1])
    under=bell(np.hypot((g.x-g.eye[0]+2)/1.5,g.y+11),6.5);c*=1-under[...,None]*np.array([.10,.15,.10])*(.7+.8*age)
    if not woman: jaw=beard_zone(g);c*=1-jaw[...,None]*np.array([.14,.095,.055])*(1-.6*deep)
    lips=c.mean(-1,keepdims=True)*(np.array([1.72,.80,.72]) if woman else np.array([1.52,.86,.78]));lips=c*.45+lips*.55*(1-.10*deep);k=(g.lip*(.85 if woman else .62))[...,None];c=c*(1-k)+lips*k*(1-.10*(1-hollow[...,None]))
    c*=1-.20*pore[...,None]*np.array([.7,1.,1.1]);c*=(.72+.28*hollow[...,None])**np.array([.7,1.,1.1])
    # Freckles, spots and a mole or two.
    yx,r=g.scatter(5.5 if age<.5 else 7.,seed+70,g.face);p=g.at(yx,g.P);d,i=cKDTree(p).query(g.P.reshape(-1,3),workers=4);size=r.uniform(.35,1.05,len(p))**1.3+(r.random(len(p))<.05*age)*r.uniform(.6,2.,len(p));dark=r.uniform(.03,.17,len(p))
    spot=(np.exp(-(d/size[i])**2)*dark[i]).reshape(N,N)
    for _ in range(r.integers(1,4)):
        j=r.integers(len(p));spot=np.maximum(spot,.72*soft(1.25,.55,np.linalg.norm(g.P-p[j],axis=-1)))
    c*=1-spot[...,None]*np.array([.75,1.05,1.15])
    return np.clip(c,0,1)

def hairline(g):
    """1 on the scalp."""
    x,y,z=g.x,g.y,g.z;w=2.2*g.wave(7,501)+1.5*g.wave(3,502)
    front=np.interp(x,[0,18,32,44,52,58,64,72,90],[66,65,60,50,33,24,-2,-16,-40])     # How high it starts, going round from the middle of the forehead.
    side=soft(-4,4,y-front+w)
    ear=np.hypot((z-34)/15,(y+14)/27);behind=soft(28,40,z+w)*soft(-94,-80,y+w);return np.clip(np.where(z>22,np.maximum(behind,side*(y>-30)),side)*soft(.9,1.25,np.maximum(ear,(x<62)*2)),0,1)

def beard_zone(g):
    """How thick a beard grows, from 0 to 1."""
    x,y,z=g.x,g.y,g.z;m=g.mouth;w=1.6*g.wave(8,601)+1.*g.wave(3.5,602)
    top=np.interp(x,[0,24,31,40,52,62,70],[m[1]+3,m[1]+3,m[1]-1,m[1]+7,m[1]+22,m[1]+44,m[1]+62])
    cheek=soft(3,-5,y-top+w)*soft(-118,-100,y+w-.10*x);lip=soft(2.2,0,np.abs(y-(m[1]+12.5-.11*x+.004*x*x))-5.2+.5*w)*soft(31,26,x)*(z<m[2]+20)
    bare=bell(np.hypot((x-13)/7,(y-m[1]+13.5)/3.6),1.)*.8;k=np.maximum(cheek*(1-bare),lip*.95)*(1-np.clip(g.lip*1.6,0,1))*soft(26,14,z)
    return np.clip(k,0,1)

def strokes(g,mask,gap,long_,way,seed,big=3,width=1,spread=.35,curl=0.):
    """Hairs, one by one: mask says how many grow and how long they are."""
    yx,r=g.scatter(gap,seed,mask);d=unit(g.at(yx,way)+r.normal(0,spread,(len(yx),3)));step=np.stack([(d*g.at(yx,g.dv)).sum(-1)/g.at(yx,g.sv)**2,(d*g.at(yx,g.du)).sum(-1)/g.at(yx,g.su)**2],1)
    n=np.hypot(*step.T);step*=np.minimum(1,6/np.maximum(n,1e-6))[:,None]
    size=long_*r.uniform(.55,1.15,len(yx))*(.4+.6*g.at(yx,mask));bend=np.stack([-step[:,1],step[:,0]],1)*r.normal(0,.25+curl,(len(yx),1))
    im=np.zeros((N*big,N*big),np.uint8);t=np.linspace(0,1,4)[:,None,None];a=(yx[None]+(step[None]*t+bend[None]*t*t)*size[None,:,None]+.5)*big
    val=(r.uniform(.45,1.,len(yx))*255).astype(int);line=np.round(a[...,::-1]*16).astype(np.int32)
    for j in range(len(yx)): cv2.polylines(im,[line[:,j].copy()],False,int(val[j]),width,cv2.LINE_AA,4)
    return cv2.resize(im,(N,N),interpolation=cv2.INTER_AREA).astype(float)/255

def growth(g):
    """Stubble, a longer beard, hair on the scalp, and how thick a beard grows."""
    z=np.zeros((N,N));s=np.sign(g.P[...,0]);beard=beard_zone(g);lip=(g.y>g.mouth[1]+4)&(g.x<32)
    down=np.where(lip[...,None],np.stack([s*.75*soft(0,9,g.x)+s*.05,z-.85,z-.1],-1),np.stack([s*(-.10*soft(0,40,g.x)),z-1,z+.35*soft(20,55,g.x)],-1))
    scalp=hairline(g);c=np.stack([s*.55,np.where(g.z>45,-1.,-.15*soft(40,-10,g.y)),np.where(g.y>40,-.9,-.1+.35*soft(0,-40,g.y))],-1)
    return np.stack([strokes(g,beard,.78,1.25,down,701,width=1),strokes(g,beard,.95,6.5,down,702,spread=.28,curl=.5),strokes(g,scalp,.82,3.4,c,703,spread=.3),beard],-1)

# ---- Brows ----

BROW=(.512,.4375,.15,.1333)             # Left, top, width and height of the patch with one brow, seen from above left.
#        start, peak and end (x, y from the eye's middle), thickness, hairs, length, how wild
BROWS=[((9.,14.5),(37,19.5),(53,14.),7.2,430,7.5,.16),((10.5,14.),(38,18.5),(51,14.),5.8,330,6.8,.14),((8.,14.5),(36,19.),(54,12.),9.2,520,9.0,.30),
 ((11.,15.),(38,21.),(53,15.),5.3,380,6.2,.12),((11.,14.5),(37,19.5),(52,14.),6.0,400,6.6,.14),((11.,14.5),(36,18.),(50,13.),5.0,170,6.2,.26)]
def brows(g,w=512,h=341,big=3):
    """One side; the other is its mirror image. Red and green tilt the light, blue is the shade below, alpha the hairs."""
    out=np.zeros((1024,1024,4));out[...,:2]=.5
    x0,y0,bw,bh=BROW;yy,xx=np.mgrid[:h*big,:w*big];mx=np.float32((x0+bw*(xx+.5)/(w*big))*N-.5);my=np.float32((y0+bh*(yy+.5)/(h*big))*N-.5)
    P=cv2.remap(np.float32(g.P),mx,my,cv2.INTER_LINEAR);q=P.reshape(-1,3);tree=cKDTree(q[:,:2][::7]);ids=np.arange(len(q))[::7]
    for k,(a,b,c,thick,count,long_,wild) in enumerate(BROWS):
        r=np.random.default_rng(900+k);im=np.zeros((h*big,w*big),np.float32);lit=np.zeros_like(im);t=np.linspace(0,1,40)
        # A smooth arch through three points.
        m=(b[0]-a[0])/(c[0]-a[0]);mid=(np.array(b)-np.array(a)*(1-m)**2-np.array(c)*m*m)/(2*m*(1-m));arc=lambda t:np.array(a)*((1-t)**2)[:,None]+mid*(2*t*(1-t))[:,None]+np.array(c)*(t*t)[:,None]
        for j in range(count):
            u=r.beta(1.05,1.25);v=np.clip(r.normal(0,.42),-1,1);p=arc(np.array([u]))[0];f=arc(np.array([min(u+.03,1.03)]))[0]-arc(np.array([u-.03]))[0];f/=np.hypot(*f);up=np.array([-f[1],f[0]])
            wide=thick*.5*np.interp(u,[0,.10,.35,.7,1.],[.55,.95,1.05,.75,.22]);root=p+up*wide*v
            # They rise near the nose, lie along the arch further out, and close in on its middle.
            ang=np.interp(u,[0,.12,.35,.7,1.],[74,56,27,11,3])-v*np.interp(u,[0,.3,1],[10,24,16])+r.normal(0,70*wild*.5);d=np.cos(np.radians(ang))*f+np.sin(np.radians(ang))*up
            size=long_*np.interp(u,[0,.15,.6,1],[.62,.92,1.,.62])*r.uniform(.6,1.12);s=np.linspace(0,1,9);bend=f*np.sign(np.cos(np.radians(ang)))*.35-up*.16*np.sign(ang)
            pts=root[None]+(d[None]*s[:,None]+bend[None]*(s*s)[:,None])*size;i=ids[tree.query(pts)[1]];yx=np.stack([i%(w*big),i//(w*big)],1).astype(float)
            for e in range(2): yx[1:-1]=.25*yx[:-2]+.5*yx[1:-1]+.25*yx[2:]
            tone=r.uniform(.55,1.)
            for e in range(len(yx)-1):
                one=np.zeros(0);n=max(1,int(round((1.7-1.15*s[e])*big/3*1.35)));cv2.line(im,*(tuple(int(z) for z in np.round(yx[z]*16)) for z in (e,e+1)),tone*(1-.45*s[e]),n,cv2.LINE_AA,4)
        im=cv2.resize(im,(w,h),interpolation=cv2.INTER_AREA);bump=gaussian_filter(im,.7);gx=np.gradient(bump,axis=1);gy=np.gradient(bump,axis=0);n=unit(np.stack([-gx*2.2,gy*2.2,np.ones_like(bump)],-1))*.5+.5
        y,x=(k//2)*341,(k%2)*512;out[y:y+h,x:x+w]=np.dstack([n[...,:2],np.clip(gaussian_filter(im,9)*1.5,0,1),np.clip(im*1.25,0,1)])
    return out

# ---- All of it ----

GROUPS=[("system/skins/young_caucasian_male",.0,False),("system/skins/middleage_caucasian_male",.55,False),("system/skins/old_caucasian_male",1.,False),("system/skins/young_caucasian_female",.0,True),("system/skins/old_caucasian_female",.95,True)]
AGE={"m1":0,"m2":0,"m3":0,"m4":1,"m5":1,"m6":2,"m7":1,"f1":3,"f2":3,"f3":3,"f4":3,"f5":4}
def byte(a): return Image.fromarray(np.uint8(np.clip(a,0,1)*255+.5))

_job=None
STYLES=["short","crop","sleek","afro","bob","tail","long","wedge"]
def strand_sheets(packs,to):
    """Lashes on one sheet, and every style of hair in full size on its own, in grey."""
    a=np.asarray(Image.open(os.path.join(packs,"system/eyelashes/eyelashes03/eyelashes03.png")).convert("RGBA").resize((512,512),Image.LANCZOS)).astype(float)/255;out=np.zeros((512,1024,4));out[...,:3]=.5;out[:,:512,3]=a[...,3];r=np.random.default_rng(3)
    # Locks for beards: a few hairs that start apart and lean together, root on top.
    for k in range(8):
        big=4;im=np.zeros((512*big,64*big),np.float32);sh=np.zeros_like(im)+.5;t=np.linspace(0,1,24);tip=r.uniform(20,44)
        for j in range(11):
            x0=r.uniform(6,58);end=r.uniform(.62,1.);x=x0+(tip+(x0-32)*.35-x0)*t**1.5+r.normal(0,3)*np.sin(t*np.pi*r.uniform(.8,2.2));y=6+t*end*498;v=r.uniform(.28,.95)
            for e in range(23): w=max(1,int(round((2.7-1.9*t[e])*big*.5)));p=(int(x[e]*big*16),int(y[e]*big*16));q=(int(x[e+1]*big*16),int(y[e+1]*big*16));cv2.line(im,p,q,float(1-.35*t[e]),w,cv2.LINE_AA,4);cv2.line(sh,p,q,v,w,cv2.LINE_AA,4)
        out[:,512+64*k:576+64*k,3]=cv2.resize(im,(64,512),interpolation=cv2.INTER_AREA);out[:,512+64*k:576+64*k,:3]=cv2.resize(sh,(64,512),interpolation=cv2.INTER_AREA)[...,None]
    byte(out).save(os.path.join(to,"strands.webp"),quality=92,method=3,exact=True)
    for name in STYLES:
        folder=atlas.hair_folder(packs,name);color,_=atlas.pictures(folder);a=atlas.load(color,2048,"RGBA");alpha=a[...,3];c=linear(a[...,:3])@[.3,.5,.2];solid=alpha>.35;mean=c[solid].mean()
        low=gaussian_filter(np.where(solid,c,mean),60);c=.35*(c/mean)+.65*(c/np.maximum(low,1e-3));c=.2159*np.clip(c,.05,4.)**.95;i=distance_transform_edt(~solid,return_distances=False,return_indices=True);c=c[i[0],i[1]]
        small=lambda v:cv2.resize(np.float32(v),(1024,1024),interpolation=cv2.INTER_AREA);byte(np.dstack([np.repeat(screen(small(c))[...,None],3,-1),np.clip(small(alpha),0,1)])).save(os.path.join(to,"hair_%s.webp"%name),quality=90,method=3,exact=True)
def iris(packs):
    """Four eyes on one picture: brown, hazel, green, and a darker brown."""
    out=[]
    for name in ("brown","brownlight","green","brown"):
        a=cv2.cvtColor(cv2.imread(os.path.join(packs,"system/eyes/materials",name+"_eye.png")),cv2.COLOR_BGR2RGB);n=a.shape[0];k=n/480;x,y,r=140*k,340*k,137*k;out.append(cv2.resize(a[int(y-r):int(y+r),int(x-r):int(x+r)],(512,512),interpolation=cv2.INTER_AREA).astype(float)/255)
    for k in (0,3): d=bell(np.hypot(*(np.mgrid[:512,:512]-255.5))/112,1.)[...,None]**.7;l=out[k].mean(-1,keepdims=True);out[k]=out[k]*(1-d)+np.clip(l*np.array([1.75,1.08,.62])*1.05,0,1)*d
    l=out[2].mean(-1,keepdims=True);out[2]=np.clip(out[2]*.35+l*np.array([.80,.84,.62])*.65,0,1)*.92
    out[3]*=np.array([.62,.58,.60])**bell(np.hypot(*(np.mgrid[:512,:512]-255.5))/106,1.)[...,None]
    return np.vstack([np.hstack(out[:2]),np.hstack(out[2:])])
def pore_tile(n=512,wide=15.):
    """The finest texture of skin, a tile of this many millimetres: tilt in red and green, height in blue."""
    r=np.random.default_rng(5);h=np.zeros((n,n));y,x=np.mgrid[:n,:n]*wide/n;q=np.stack([y,x],-1).reshape(-1,2)
    for gap,deep,pit in ((.62,.9,.17),(.38,.5,0.)):
        m=int(wide/gap);p=(np.stack(np.mgrid[:m,:m],-1).reshape(-1,2)+r.random((m*m,2))*.95)*wide/m;d,i=cKDTree(p,boxsize=wide).query(q,2,workers=4);h+=deep*soft(0,gap*.30,d[:,1]-d[:,0]).reshape(n,n)
        if pit: h-=(np.exp(-(d[:,0]/pit)**2)*r.uniform(.2,1.5,len(p))[i[:,0]]).reshape(n,n)
    h=gaussian_filter(h,1.,mode="wrap");h=(h-h.mean())/h.std();return np.dstack([atlas.bumps(h,.32)[...,:2],np.clip(.5+h*.17,0,1)])
def _run(what):
    g,packs=_job;cv2.setNumThreads(1);kind,k=what
    if kind=="relief": path,age,woman=GROUPS[k];h,rough,hollow,pore=relief(g,atlas.pictures(os.path.join(packs,path))[0],age,woman,100*k+7);n=g.tilt(h);return np.dstack([n[...,0],n[...,1],rough,hollow]),pore,hollow
    if kind=="skin":
        name=list(atlas.SKINS)[k];_,age,woman=GROUPS[AGE[name]];pore,hollow=_deep[AGE[name]];return screen(colour(g,packs,atlas.SKINS[name],age if name!="f4" else .5,woman,pore,hollow,1000+31*k))
    return growth(g) if kind=="growth" else brows(g)
def paint(kit,packs,to):
    """Writes the sheets. Layers lie below one another."""
    import multiprocessing as mp
    global _job,_deep
    g=Ground(kit);os.makedirs(to,exist_ok=True);_job=(g,packs);f=mp.get_context("fork")
    with f.Pool(4) as pool: first=pool.map(_run,[("relief",k) for k in range(len(GROUPS))]+[("growth",0),("brows",0)],chunksize=1)
    R=first[:len(GROUPS)];_deep=[(r[1],r[2]) for r in R]
    with f.Pool(4) as pool: C=pool.map(_run,[("skin",k) for k in range(len(atlas.SKINS))],chunksize=1)
    save=lambda a,n,q:byte(a).save(os.path.join(to,n+".webp"),quality=q,method=3,exact=True)
    save(np.concatenate([r[0] for r in R]),"relief",90);save(np.concatenate(C),"skin",92);save(first[-2],"growth",92);save(first[-1],"brows",93);save(iris(packs),"iris",93);save(pore_tile(),"pores",92);strand_sheets(packs,to);return g
