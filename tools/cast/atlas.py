# One sheet for everything people wear, and a second one with holes for hair.
# Cloth is stored as grey folds and threads. A vertex colour gives it its colour, so one shirt makes many.
import functools,os
import numpy as np
from PIL import Image,ImageFilter
import body

GREY=.5                                 # What a tint of this value leaves as it is.
def linear(c): c=np.asarray(c,float);return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def screen(c): c=np.clip(np.asarray(c,float),0,None);return np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055)

def islands(corners,count):
    up=list(range(count))
    def find(a):
        while up[a]!=a: up[a]=up[up[a]];a=up[a]
        return a
    for c in corners:
        for i in c[1:]: up[find(i)]=find(c[0])
    out={}
    for k,c in enumerate(corners): out.setdefault(find(c[0]),[]).append(k)
    return sorted(out.values(),key=len,reverse=True)

def cover(uvs,corners,faces,size):
    """Which texels these faces use."""
    from PIL import ImageDraw
    im=Image.new("L",(size,size));d=ImageDraw.Draw(im)
    for k in faces: d.polygon([(uvs[i][0]%1.0001*size,(1-uvs[i][1]%1.0001)*size) for i in corners[k]],fill=255)
    return np.asarray(im)>0

@functools.lru_cache(64)
def load(path,size,mode="RGB"): return np.asarray(Image.open(path).convert(mode).resize((size,size),Image.LANCZOS)).astype(float)/255

def blur(a,r): return np.asarray(Image.fromarray(np.uint8(np.clip(a,0,1)*255)).filter(ImageFilter.GaussianBlur(r))).astype(float)/255

def noise(size,cells,seed,turns=4,ridge=False):
    """Soft noise that repeats at the edges."""
    r=np.random.default_rng(seed);out=np.zeros((size,size));total=0
    for o in range(turns):
        n=cells*2**o
        if n>size: break
        g=r.random((n,n));x=np.arange(size)*n/size;i=x.astype(int);f=x-i;f=f*f*(3-2*f);j=(i+1)%n;i%=n
        a=g[i][:,i]*(1-f)[:,None]*(1-f)[None]+g[j][:,i]*f[:,None]*(1-f)[None]+g[i][:,j]*(1-f)[:,None]*f[None]+g[j][:,j]*f[:,None]*f[None]
        if ridge: a=1-abs(2*a-1)
        out+=a*.55**o;total+=.55**o
    return out/total

def bumps(h,strength):
    """Normals of a height field, in the OpenGL sense."""
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*strength;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*strength
    n=np.stack([-dx,dy,np.ones_like(h)],-1);n/=np.linalg.norm(n,axis=-1,keepdims=True);return n*.5+.5

class Sheet:
    """Images packed on shelves. Each has a name, and turns its own places (0 to 1, up) into the sheet's."""
    def __init__(self,width,height,pad=4): self.w=width;self.h=height;self.pad=pad;self.items=[];self.at={}
    def add(self,name,color,normal=None,rough=.85,alpha=None,box=(0.,0.,1.,1.)):
        """color: rows from the top. box: the part of the picture's own 0 to 1 that it covers, u0 v0 u1 v1, v up."""
        h,w=color.shape[:2]
        if normal is None: normal=np.zeros((h,w,3))+[.5,.5,1.]
        if normal.shape[:2]!=(h,w): normal=np.stack([np.asarray(Image.fromarray(np.float32(normal[...,k])).resize((w,h),Image.BILINEAR)) for k in range(3)],-1)
        r=np.broadcast_to(np.asarray(rough,float),(h,w)) if np.ndim(rough)<2 else rough
        self.items.append((name,color,np.dstack([normal[...,:2],r]),np.ones((h,w)) if alpha is None else alpha,box))
    def pack(self):
        """Each picture goes as high as it fits on the skyline."""
        p=self.pad;line=np.zeros(self.w//8,int);most=0
        self.color=np.zeros((self.h,self.w,3),np.float32)+.5;self.normal=np.zeros((self.h,self.w,3),np.float32)+np.float32([.5,.5,.85]);self.alpha=np.zeros((self.h,self.w),np.float32)
        for name,c,n,a,box in sorted(self.items,key=lambda i:(-i[1].shape[0]*i[1].shape[1],-i[1].shape[1])):
            h,w=c.shape[:2];cells=-(-(w+2*p)//8)
            tops=np.lib.stride_tricks.sliding_window_view(line,cells).max(1);k=int(np.argmin(tops));x=k*8;y=int(tops[k])
            if y+h+2*p>self.h: raise SystemExit(f"the sheet is full at {name}")
            line[k:k+cells]=y+h+2*p;most=max(most,y+h+2*p)
            iy=np.clip(np.arange(-p,h+p),0,h-1);ix=np.clip(np.arange(-p,w+p),0,w-1)
            s=np.s_[y:y+h+2*p,x:x+w+2*p]
            self.color[s]=c[iy][:,ix];self.normal[s]=n[iy][:,ix];self.alpha[s]=a[iy][:,ix]
            self.at[name]=(x+p,y+p,w,h,box)
        return most
    def place(self,name,uv):
        x,y,w,h,(u0,v0,u1,v1)=self.at[name];uv=np.asarray(uv,float)
        u=(uv[...,0]-u0)/(u1-u0);v=(uv[...,1]-v0)/(v1-v0)
        u=np.clip(u,0,1);v=np.clip(v,0,1)
        return np.stack([(x+.5+u*(w-1))/self.w,(y+.5+(1-v)*(h-1))/self.h],-1)

# ---- Clothes ----

# Where each garment is, how large its picture becomes, and which islands make up which zone.
# "keep" leaves the colours of the picture, everything else turns grey.
CLOTHES={
 "fatigues":("system/clothes/male_casualsuit01",1024,{"legs":[0,2],"top":[1,3,4,5]},()),
 "jacket":("system/clothes/male_casualsuit05",1024,{"legs":[0,1],"shirt":[9,10,11,14],"top":[2,3,4,5,6,7,8,12,13,15,16,17,18,19,20]},()),
 "overalls":("system/clothes/male_worksuit01",768,{"shirt":[0],"top":[1,2,5,6],"trim":[3,4,7,8,9,10]},()),
 "tee":("system/clothes/male_casualsuit06",768,{"top":[0,1,4,5],"legs":[2,3]},()),
 "blouse":("system/clothes/female_elegantsuit01",768,{"top":[0,2,3,4,5,6,7,8,9],"legs":[1]},()),
 "cargo":("pants01/clothes/cortu_cargo_pants",512,{"legs":[0]},()),
 "shirt":("shirts01/clothes/toigo_basic_tucked_t-shirt",512,{"top":[0,1,2,3,4,5]},()),
 "polo":("shirts01/clothes/namuhekam_male_polo_shirt",512,{"top":[0,1,2,3,4,5,6],"trim":[7,8,9,10]},()),
 "skirt":("skirts01/clothes/toigo_long_full_skirt",512,{"legs":None},()),
 "dress":("dress01/clothes/toigo_dress_with_tiered_skirt",512,{"top":None},("top",)),
 "boots":("shoes01/clothes/toigo_ankle_boots_male",512,{"boots":None},("boots",)),
 "shoes":("system/clothes/shoes01",384,{"boots":[0,1,4,5],"socks":[2,3]},("boots",)),
 "flats":("shoes01/clothes/toigo_ballet_flats",256,{"boots":None},()),
 "straw":("system/clothes/fedora01",512,{"cap":None},()),
 "cap":("hats01/clothes/toigo_maga_hat",384,{"cap":None},()),
 "steel":("hats02/clothes/mrgreaterthan_m1_helmet",512,{"cap":None},()),
}
ROUGH={"boots":.58,"shoes":.45,"flats":.55,"steel":.72}

def pictures(folder):
    f=sorted(x for x in os.listdir(folder) if x.lower().endswith((".png",".jpg")))
    low=[x.lower() for x in f]
    color=[x for x,l in zip(f,low) if "diff" in l or "color" in l] or [x for x,l in zip(f,low) if not any(k in l for k in ("norm","spec","bump","_ao","height","rough"))]
    normal=[x for x,l in zip(f,low) if "norm" in l]
    return os.path.join(folder,color[0]),os.path.join(folder,normal[0]) if normal else None

def dress(sheet,packs,name,cloth):
    """Puts a garment's pictures on the sheet and returns the zone of each face."""
    path,size,zones,keep=CLOTHES[name];folder=os.path.join(packs,path);color,normal=pictures(folder)
    work=1024
    c=linear(load(color,work));parts=islands(cloth.corners,len(cloth.uvs))
    if name=="cap": c=np.zeros_like(c)+.2         # Plain cotton: only the shape of this cap is used.
    if name=="tee":                               # No print on the shirt.
        y,x=np.mgrid[:work,:work]/work
        for x0,y0,x1,y1 in ((.17,.09,.37,.18),(.44,.08,.70,.24)): c[(x>x0)&(x<x1)&(y>y0)&(y<y1)]=.60
    zone=np.empty(len(cloth.corners),object);done=np.zeros((work,work),bool);out=np.zeros_like(c)
    for z,ids in zones.items():
        faces=[k for i,isl in enumerate(parts) if ids is None or i in ids for k in isl]
        for k in faces: zone[k]=z
        mask=cover(cloth.uvs,cloth.corners,faces,work)
        grown=np.asarray(Image.fromarray(np.uint8(mask)*255).filter(ImageFilter.BoxBlur(6)))>0
        part=c if z in keep else np.repeat((c@[.35,.45,.20])[...,None],3,-1)
        mean=max(1e-4,(np.mean if name in ('blouse','jacket') else np.median)((part@[.3,.5,.2])[mask])) if z not in keep else (part@[.3,.5,.2])[mask].mean()
        if name=="skirt": part=mean*(1+(np.clip(part/mean,.2,2.)-1)*.22)     # Only a hint of its print.
        if name=="blouse" and z=="top" or name=="jacket" and z=="shirt": part=mean*(1+(np.clip(part/mean,.1,2.)-1)*.30)
        # Deep black and pure white keep some of their folds.
        part=linear(GREY)*(part/mean)**(.85 if z not in keep else 1.)
        use=grown&~done|mask;out[use]=part[use];done|=mask
    for k in range(len(zone)):
        if zone[k] is None: zone[k]=next(iter(zones))
    out[~done&(out.sum(-1)==0)]=linear(GREY)
    n=load(normal,work) if normal else None
    if name in ("cap","straw","shirt","skirt","dress") and n is None or name=="cap":
        y,x=np.mgrid[:work,:work]
        h=np.sin(x*.55)*np.sin(y*.55)*.5;n=bumps(h*.5+noise(work,8,5)*2.,.55)
    def small(a): return np.stack([np.asarray(Image.fromarray(np.float32(a[...,k])).resize((size,size),Image.LANCZOS)) for k in range(3)],-1)
    weave=noise(size,64,len(name),2)
    sheet.add(name,np.clip(screen(np.clip(small(out),0,1))*(.96+.08*weave[...,None]),0,1),None if n is None else small(n),ROUGH.get(name,.86)+.10*(weave-.5))
    return zone

# ---- Skin ----

SKINS={
 "m1":[("system/skins/young_caucasian_male",.45),("system/skins/young_african_male",.55)],
 "m2":[("system/skins/young_african_male",1.)],
 "m3":[("system/skins/young_asian_male",.6),("system/skins/young_caucasian_male",.4)],
 "m4":[("system/skins/middleage_caucasian_male",.55),("system/skins/middleage_african_male",.45)],
 "m5":[("system/skins/middleage_african_male",1.)],
 "m6":[("system/skins/old_african_male",.7),("system/skins/old_caucasian_male",.3)],
 "m7":[("system/skins/middleage_caucasian_male",.8),("system/skins/middleage_asian_male",.2)],
 "f1":[("system/skins/young_caucasian_female",.5),("system/skins/young_african_female",.5)],
 "f2":[("system/skins/young_african_female",1.)],
 "f3":[("system/skins/young_asian_female",.6),("system/skins/young_caucasian_female",.4)],
 "f4":[("system/skins/middleage_african_female",.7),("system/skins/middleage_caucasian_female",.3)],
 "f5":[("system/skins/old_african_female",.6),("system/skins/old_caucasian_female",.4)],
}
BEARDED={"m4":"full","m5":"full","m6":"grey","m7":"stubble","m1":"stubble"}
HEAD=(.632,.148,1.0,.842)               # Where the face lies in the skin's picture, v up.

def face_maps(source,body_,size):
    """Where the beard grows, painted into the skin's own layout."""
    from PIL import ImageDraw
    j=body_.joint;s=body_.spots;chin=s[source.cubes["joint-mouth"]].mean(0) if "joint-mouth" in source.cubes else j["head"]+[0,-.01,-.1]
    im=Image.new("L",(size,size));d=ImageDraw.Draw(im)
    top=j["head"]
    for f,c,g in zip(source.faces,source.corners,source.groups):
        if g!="body": continue
        p=s[f].mean(0);r=p-chin
        # Cheeks below a line from the ear to the corner of the mouth, chin, upper lip, and not the lips.
        front=p[2]<top[2]+.015
        line=chin[1]+.006+.42*max(0.,abs(p[0])-.022)+.06*max(0.,p[2]-chin[2])
        under=p[1]>chin[1]-.088
        lips=abs(p[0])<.026 and abs(r[1])<.0115 and p[2]<chin[2]+.030
        lip=abs(p[0])<.034 and 0.<r[1]<.021 and p[2]<chin[2]+.03
        if front and under and (p[1]<line or lip) and not lips and abs(p[0])<.095: d.polygon([(source.uvs[i][0]*size,(1-source.uvs[i][1])*size) for i in c],fill=255)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(size/95.))).astype(float)/255

def skins(sheet,packs,beard):
    work=beard.shape[0];hairs=np.clip((noise(work,256,3,3)-.36)*3.,0,1)
    for name,mix in SKINS.items():
        c=0
        for path,share in mix: c=c+share*linear(load(pictures(os.path.join(packs,path))[0],work))
        rough=np.zeros((work,work))+.56+.10*noise(work,128,9,2)
        if name in BEARDED:
            kind=BEARDED[name];tone={"full":(.020,.014,.011),"grey":(.13,.122,.115),"stubble":(.045,.034,.030)}[kind]
            k=np.clip(beard*1.5-.25-.30*(1-hairs)*(1-beard),0,1)*(.50+.30*hairs if kind!="stubble" else .20+.20*hairs);k=k[...,None]
            c=c*(1-k)+np.array(tone)*(.55+.9*hairs[...,None])*k;rough=rough*(1-k[...,0])+.9*k[...,0]
        c=screen(c)
        # Only heads, arms, hands and lower legs are ever seen. The rest is plain.
        y,x=np.mgrid[:work,:work]/work;plain=np.clip(np.minimum.reduce([x-.10,.64-x,y-.085,.66-y])*40,0,1)[...,None]
        plain=np.maximum(plain,(((x>.24)&(x<.42)&(y>.60)&(y<.845))|((x>.965)&(y>.74))).astype(float)[...,None])
        c=c*(1-plain)+np.median(c[int(.10*work):int(.2*work),int(.16*work):int(.56*work)],(0,1))*plain
        def part(box,w,h,tag):
            u0,v0,u1,v1=box;px=(int(u0*work),int((1-v1)*work),int(u1*work),int((1-v0)*work))
            cut=Image.fromarray(np.uint8(np.clip(c,0,1)*255)).crop(px).resize((w,h),Image.LANCZOS);r=Image.fromarray(np.float32(rough)).crop(px).resize((w,h),Image.BILINEAR)
            sheet.add(tag+name,np.asarray(cut).astype(float)/255,None,np.asarray(r),None,box)
        part(HEAD,448,840,"head ");part((0.,0.,1.,1.),448,448,"body ")
    # Gloves are the hands again, in leather.
    c=load(pictures(os.path.join(packs,"system/skins/young_caucasian_male"))[0],1024)@[.3,.5,.2]
    g=c/np.maximum(blur(c,24),.05);g=.5*(1+(g-1)*1.5)*(.86+.28*noise(1024,48,8,3));g=np.clip(g,0,1)[:,:,None].repeat(3,2)
    hide=bumps(noise(1024,96,12,2,True),2.2)
    def cut(a,w,h): return np.stack([np.asarray(Image.fromarray(np.float32(a[820:,:800,k])).resize((w,h),Image.LANCZOS)) for k in range(3)],-1)
    sheet.add("gloves",np.clip(cut(g,400,102),0,1),cut(hide,400,102),.60,None,(0.,0.,800/1024,1-820/1024))

def eyes(sheet,packs):
    for k in ("brown","brownlight","green"):
        c=load(os.path.join(packs,"system/eyes/materials",k+"_eye.png"),128);sheet.add("eye "+k,c,None,.18)

# ---- Cloth and metal for what is modelled here ----

PATCH=.36                               # Metres across one patch.
def patches(sheet):
    n=256;y,x=np.mgrid[:n,:n]
    def grey(v): return np.clip(np.repeat(np.asarray(v,float)[...,None],3,-1),0,1)
    dirt=noise(n,4,1);fine=noise(n,64,2,2);mid=noise(n,16,3,3)
    w=2*np.pi/n
    web=.5+.5*np.sin(x*w*64)*np.sin(y*w*64);sheet.add("cordura",grey(.5*(.72+.30*dirt+.09*web+.10*fine)),bumps(web*.4+mid*.8,.8),.90)
    seam=np.zeros((n,n));strips=.5+.5*np.sign(np.sin(y*w*9));seam=blur(strips,1.2)
    sheet.add("molle",grey(.5*(.70+.26*dirt+.08*web+.12*seam)),bumps(seam*1.6+web*.3,.9),.90)
    rib=.5+.5*np.sin(x*w*52);knit=rib*(.6+.4*np.sin(y*w*64+x*w*52));sheet.add("knit",grey(.5*(.74+.26*mid+.22*knit)),bumps(knit,1.3),.95)
    sheet.add("leather",grey(.5*(.66+.34*mid+.28*fine)),bumps(noise(n,40,4,2,True),1.6),.58)
    scratch=np.clip((noise(n,8,5,5,True)-.80)*4,0,1)
    sheet.add("metal",grey(.5*(.84+.20*dirt+.10*fine+.55*scratch)),bumps(mid*.5,.5),.42+.20*mid)
    sheet.add("paint",grey(.5*(.80+.22*dirt+.10*fine+.30*scratch)),bumps(mid*.5,.4),.66+.16*mid)
    grain=noise(n,3,6,5);g=.5+.5*np.sin((x*w*3+grain*9.)*3);sheet.add("wood",grey(.5*(.62+.34*g+.26*noise(n,32,7,3))),bumps(g,.5),.50)
    weave=(.5+.5*np.sin(x*w*24))*(np.sin(y*w*12)>0)+(.5+.5*np.sin(y*w*24))*(np.sin(y*w*12)<=0)
    sheet.add("wicker",grey(.5*(.55+.55*weave+.2*mid)),bumps(weave*2.,1.),.88)
    sheet.add("plain",grey(.5*(.94+.12*mid)),None,.60)
    sheet.add("glass",grey(.5*(.98+.04*mid)),None,.10)

# ---- Hair ----

HAIR={"short":"system/hair/short02","crop":"system/hair/short01","sleek":"system/hair/short04","afro":"system/hair/afro01","bob":"system/hair/bob01","tail":"system/hair/ponytail01","braid":"system/hair/braid01","long":"system/hair/long01",
 "bun":"hair01/clothes/rehmanpolanski_hair_bun_brown","brows":"system/eyebrows/eyebrow010","brows2":"system/eyebrows/eyebrow002"}

def hair_folder(packs,name):
    p=os.path.join(packs,HAIR[name])
    return p if os.path.isdir(p) else p.replace("/clothes/","/hair/")

def hair(sheet,packs,name):
    folder=hair_folder(packs,name);color,_=pictures(folder);size=128 if name.startswith("brows") else 496
    a=load(color,1024,"RGBA");alpha=a[...,3];c=linear(a[...,:3])@[.3,.5,.2];solid=alpha>.5
    mean=c[solid].mean();low=blur(np.where(solid,c,mean),40)
    c=.45*(c/mean)+.55*(c/np.maximum(low,1e-3));c=linear(GREY)*np.clip(c,.05,3.2)**.9
    # Strands keep their colour past their edge, so the cut is clean.
    def small(v): return np.asarray(Image.fromarray(np.float32(v)).resize((size,size),Image.LANCZOS))
    fill=blur(np.where(solid,c,linear(GREY)),8);c=np.where(solid,c,fill)
    sheet.add(name,np.clip(screen(np.repeat(small(c)[...,None],3,-1)),0,1),None,.62,np.clip((small(alpha)-.22)*2.2,0,1))
