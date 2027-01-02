# Makes everybody: python tools/cast/make.py DATA PACKS OUT
# DATA is MPFB2's data folder, PACKS the unpacked MakeHuman asset packs, OUT an empty working folder.
# Writes the sheets to cast/ and the raw meshes to OUT, where tools/cast/bake.gd picks them up.
import sys,os,json,pickle,hashlib,multiprocessing as mp
import numpy as np
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE);ROOT=os.path.dirname(os.path.dirname(HERE))
import bpy                              # mathutils comes with it.
from mathutils.bvhtree import BVHTree
import body,atlas,wardrobe,people,figures,heads,complexion
from clay import SLOTS

COLUMNS=31;SPAN=len(SLOTS)*3           # The table of movements: this many people side by side.
ARMS=[SLOTS.index(k+s) for k in ("clavicle","upperarm","lowerarm","hand") for s in ("_l","_r")]+[SLOTS.index("tool")]
RISE={"spine":.45,"chest":1.,"neck":1.,"head":1.}

def closet(data,packs,out):
    c=wardrobe.Closet(body.Source(data),packs,atlas.Sheet(4096,4096),atlas.Sheet(2048,1536));f=os.path.join(out,"closet.pkl")
    key=hashlib.md5(open(os.path.join(HERE,"atlas.py"),"rb").read()).hexdigest()
    if os.path.exists(f):
        k,at,hat,zones=pickle.load(open(f,"rb"))
        if k==key: c.sheet.at,c.hairs.at,c.zones=at,hat,zones;return c
    c.fill();byte=lambda a:Image.fromarray(np.uint8(np.clip(a,0,1)*255+.5));to=os.path.join(ROOT,"cast");os.makedirs(to,exist_ok=True)
    byte(c.sheet.color).save(os.path.join(to,"cloth.webp"),quality=93,method=4)
    byte(c.sheet.normal).resize((2048,2048),Image.BOX).save(os.path.join(to,"folds.webp"),quality=95,method=4)
    byte(np.dstack([c.hairs.color,c.hairs.alpha])).save(os.path.join(to,"hair.webp"),quality=93,method=4,exact=True)
    pickle.dump((key,c.sheet.at,c.hairs.at,c.zones),open(f,"wb"));return c

_d=None
def domes(count=24):
    """Directions over half a globe, more of them straight up."""
    global _d
    if _d is None: k=np.arange(count)+.5;r=np.sqrt(k/count);a=k*2.399963;_d=np.stack([r*np.cos(a),r*np.sin(a),np.sqrt(1-r*r)],1)
    return _d
def shade(v,n,t,reach=.26,least=.42):
    """How much of the sky each point sees past its own body."""
    tree=BVHTree.FromPolygons(v.tolist(),t.tolist());D=domes();out=np.ones(len(v));ref=np.where(np.abs(n[:,1:2])<.9,[[0,1.,0]],[[1.,0,0]]);a=body.unit(np.cross(ref,n));b=np.cross(n,a);ray=tree.ray_cast
    for i in range(len(v)):
        o=(v[i]+n[i]*.005).tolist();s=0.
        for d in (D[:,:1]*a[i]+D[:,1:2]*b[i]+D[:,2:]*n[i]).tolist():
            h=ray(o,d,reach)[3]
            if h is not None: s+=1.-h/reach*.6
        out[i]=1.-s/len(D)
    return least+(1-least)*np.clip(out*1.12,0,1)
def tangents(v,n,uv,t):
    p=v[t];q=uv[t];e1=p[:,1]-p[:,0];e2=p[:,2]-p[:,0];d1=q[:,1]-q[:,0];d2=q[:,2]-q[:,0];det=d1[:,0]*d2[:,1]-d1[:,1]*d2[:,0];k=np.where(np.abs(det)<1e-12,0.,np.sign(det))[:,None]
    T=(e1*d2[:,1:2]-e2*d1[:,1:2])*k;B=(e2*d1[:,:1]-e1*d2[:,:1])*k;A=np.zeros_like(v);C=np.zeros_like(v)
    for c in range(3): np.add.at(A,t[:,c],body.unit(T));np.add.at(C,t[:,c],body.unit(B))
    A=A-n*(A*n).sum(1)[:,None];bad=np.linalg.norm(A,axis=1)<1e-5;A[bad]=np.cross(n[bad],[.31,.77,.55]);A=body.unit(A)
    # Pictures have their top at 0, so up on the picture is against the second coordinate.
    return np.c_[A,np.where((np.cross(n,A)*-C).sum(1)<0,-1.,1.)]
def grasp(w):
    """The three bones that matter most to each point, and how much."""
    i=np.argsort(-w,1)[:,:3];k=np.take_along_axis(w,i,1);k/=k.sum(1,keepdims=True);q=np.round(k*255);q[:,0]+=255-q.sum(1);return i,q

def surface(bag,stiff):
    v,n,uv,c,w,t,a=bag.whole();k=np.ones(len(v))
    if stiff:
        held=w[:,SLOTS.index("tool")]>.5
        for part in (held,~held):
            f=t[part[t].all(1)]
            if len(f): ids=np.unique(f);at=np.zeros(len(v),int);at[ids]=np.arange(len(ids));k[ids]=shade(v[ids],n[ids],at[f])
    i,q=grasp(w);arm=w[:,ARMS].sum(1)+.85*w[:,SLOTS.index("head")]+.5*w[:,SLOTS.index("neck")];rise=w[:,ARMS].sum(1)+sum(w[:,SLOTS.index(b)]*r for b,r in RISE.items())
    # The pictures are lit by this shade too, so it is mixed in before they go back to screen values.
    ink=atlas.screen(np.clip(atlas.linear(c)*k[:,None],0,1));byte=lambda x:np.uint8(np.clip(np.round(x),0,255))
    return [(v*figures.SIZE).astype("<f4"),n.astype("<f4"),tangents(v,n,uv,t).astype("<f4"),uv.astype("<f4"),byte(np.c_[ink,a]*255),byte(np.c_[i,arm*255]),byte(np.c_[q,rise*255]),t[:,::-1].astype("<i4")]

def necks(c):
    """The colour of every skin just below the head, as the light bodies show it."""
    sheet=np.asarray(Image.open(os.path.join(ROOT,"cast/cloth.webp")).convert("RGB"))/255.;b=c.ref["m"];s=c.s;h=b.joint["neck"][1];ids=[j for f,k,g in zip(s.faces,s.corners,s.groups) if g=="body" and abs(b.spots[f].mean(0)[1]-h+.02)<.03 and abs(b.spots[f].mean(0)[0])<.09 for j in k if s.uvs[j][0]<.63]
    for name in atlas.SKINS: uv=c.sheet.place("body "+name,s.uvs[ids]);q=sheet[np.clip((uv[:,1]*len(sheet)).astype(int),0,len(sheet)-1),np.clip((uv[:,0]*len(sheet)).astype(int),0,len(sheet)-1)];heads.NECK[name]=[round(float(x),4) for x in atlas.linear(np.median(q,0))]
    # Brow and cheeks keep only a little of their redness next to the rest of the skin.
    near=np.asarray(Image.open(os.path.join(ROOT,"cast/near/skin.webp")).convert("RGB"))/255.;n=near.shape[1]
    for k,name in enumerate(atlas.SKINS):
        a=atlas.linear(near[k*n:(k+1)*n]);seen=np.median(np.concatenate([a[int(.547*n):int(.742*n),int(.29*n):int(.41*n)].reshape(-1,3),a[int(.32*n):int(.42*n),int(.41*n):int(.586*n)].reshape(-1,3)]),0);heads.EVEN[name]=[round(float(x),4) for x in np.clip((np.array(heads.NECK[name])/seen)**[1.,.85,.80],.8,1.35)]
def close(h):
    """The surfaces of a head, in the same form."""
    byte=lambda x:np.uint8(np.clip(np.round(x),0,255))
    for s in (h.skin,h.eye,h.strands,h.hair):
        if s is None: continue
        v,n,uv,w,t=s["v"],s["n"],s["uv"],s["w"],s["t"];i,q=grasp(w);arm=w[:,ARMS].sum(1)+.85*w[:,SLOTS.index("head")]+.5*w[:,SLOTS.index("neck")];rise=w[:,ARMS].sum(1)+sum(w[:,SLOTS.index(b)]*r for b,r in RISE.items())
        yield [(v*figures.SIZE).astype("<f4"),n.astype("<f4"),tangents(v,n,uv,t).astype("<f4"),uv.astype("<f4"),byte(np.clip(s["c"],0,1)*255),byte(np.c_[i,arm*255]),byte(np.c_[q,rise*255]),t[:,::-1].astype("<i4")]

def work(job):
    data,packs,out,names,part=job;c=closet(data,packs,out);kit=heads.Kit(c.s,c.ref["m"]);necks(c);all_=dict(figures.everyone());cards=[]
    with open(os.path.join(out,f"part{part}.bin"),"wb") as f:
        for name in names:
            g=people.Figure(c,all_[name]);M=g.moves();T=np.zeros((len(M),SPAN,4),np.float16);T[:]=M.reshape(len(M),SPAN,4);card=dict(name=name,part=part,at=f.tell(),rows=len(M),stride=g.stride*figures.SIZE,leap=g.leap*figures.SIZE,tall=g.person.body.tall*figures.SIZE,acts=g.acts,holds={k:v.tolist() for k,v in g.holds.items()},surfaces=[])
            if g.tip is not None:
                seen=dict(ready=1,low=0,**{k:a[0] for k,a in g.acts.items()});card["tips"]={k:(M[r][people.TOOL]@np.r_[np.asarray(g.tip)*figures.SIZE,1.]).tolist() for k,r in seen.items()}
            f.write(T.astype("<f2").tobytes())
            for bag,stiff in ((g.person.bag,True),(g.person.strands,False)):
                if not bag.count: continue
                s=surface(bag,stiff);card["surfaces"].append([len(s[0]),len(s[7])])
                for x in s: f.write(x.tobytes())
            if heads.shown(g.spec):
                h=heads.Head(kit,g.person);card["face"]=dict(h.look,surfaces=[])
                for s in close(h):
                    card["face"]["surfaces"].append([len(s[0]),len(s[7])])
                    for x in s: f.write(x.tobytes())
            cards.append(card);print(name,card["surfaces"],card["rows"],flush=True)
    return cards

def main(data,packs,out):
    os.makedirs(out,exist_ok=True);c=closet(data,packs,out);near=os.path.join(ROOT,"cast/near");f=os.path.join(out,"near.key")
    key=hashlib.md5(b"".join(open(os.path.join(HERE,n),"rb").read() for n in ("complexion.py",))+str(heads._u).encode()+str(heads._v).encode()).hexdigest()
    if not os.path.exists(f) or open(f).read()!=key: complexion.paint(heads.Kit(c.s,c.ref["m"]),packs,near);open(f,"w").write(key)
    people.SADDLES.update(json.load(open(os.path.join(HERE,"saddles.json"))))
    only=os.environ.get('ONLY');names=[n for n,_ in figures.everyone() if not only or n in only.split(',')];crews=3
    with mp.get_context("fork").Pool(crews) as pool: cards=sum(pool.map(work,[(data,packs,out,names[k::crews],k) for k in range(crews)]),[])
    cards.sort(key=lambda c:names.index(c["name"]));x=y=tall=0
    for c in cards:                     # Everybody's block on the table.
        if x==COLUMNS: x=0;y+=tall;tall=0
        c["block"]=[x*SPAN,y];x+=1;tall=max(tall,c["rows"])
    json.dump(dict(width=COLUMNS*SPAN,height=y+tall,span=SPAN,rows=people.ROWS,walk=people.WALK,run=people.RUN,fall=people.FALL,size=figures.SIZE,people=cards),open(os.path.join(out,"cast.json"),"w"))
    print("DONE",len(cards),"people, table",COLUMNS*SPAN,"x",y+tall)
if __name__=="__main__": main(*sys.argv[1:4])
