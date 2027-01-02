# Paint for the helicopters. Joints, rivets and frames are drawn from the real shape, in metres; SubCraft lays
# the paint, wear, soot and dirt on top. Skin stays neutral grey: the game multiplies it with the paint job.
import math,os,shutil,sys
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy import ndimage
import bpy
import paint
from paint import Painter,solid,grain,shape,pattern,around,picture
from dress import raster

GREY="#bcbcbc"                                     # Half in linear light: times two it leaves the paint job as it is.
# colour, metal, roughness from..to, bumps [kind, scale, low, high, repeats], worn [colour, metal, roughness], edge level, amount
STUFF={
 "skin":(GREY,0.,(.46,.60),("clouds",30,-.003,.003,2),("#8d8c86",1.,.38),.84,.70),
 "accent":("#7c1410",0.,(.44,.60),("clouds",30,-.003,.003,2),("#8d8c86",1.,.38),.80,.7),
 "white":("#c9c8bf",0.,(.44,.60),("clouds",30,-.003,.003,2),("#8d8c86",1.,.38),.80,.5),
 "olive":("#3f4229",0.,(.50,.66),("clouds",30,-.003,.003,3),("#87867f",1.,.38),.74,.8),
 "frame":("#26292a",0.,(.50,.66),("clouds",30,-.003,.003,3),("#7c7c78",1.,.40),.78,.5),
 "inside":("#3c403d",0.,(.60,.76),("speckles",50,-.006,.006,4),("#8a8a84",1.,.45),.80,.5),
 "cloth":("#34372a",0.,(.82,.94),("weave",60,-.03,.03,6),("#5b5f4b",0.,.90),.62,.4),
 "strap":("#8a8468",0.,(.82,.92),("weave",60,-.03,.03,8),None,0,0),
 "black":("#1b1d1e",.15,(.46,.62),("pores",46,-.008,.006,5),("#6d6e6e",1.,.40),.80,.6),
 "steel":("#3c4043",.90,(.36,.52),("clouds",40,-.005,.005,4),("#a2a2a0",1.,.28),.80,.7),
 "bright":("#a5a6a4",1.,(.22,.38),("brushed",40,-.010,.010,3),("#cfcec9",1.,.16),.80,.6),
 "barrel":("#26292c",.94,(.30,.44),("brushed",40,-.004,.004,4),None,0,0),
 "burnt":("#4a3f36",.92,(.46,.66),("clouds",24,-.006,.006,3),("#8a7460",1.,.34),.74,.6),
 "brass":("#b08637",1.,(.24,.42),("clouds",30,-.004,.004,4),None,0,0),
 "yellow":("#b98a14",0.,(.44,.60),("clouds",30,-.003,.003,4),("#87867f",1.,.38),.76,.5),
 "red":("#8d1b14",0.,(.38,.54),("clouds",30,-.003,.003,4),None,0,0),
 "rubber":("#171717",0.,(.78,.92),("speckles",46,-.012,.012,5),("#33312e",0.,.9),.66,.5),
 "blade":("#1d2022",.10,(.52,.68),("clouds",30,-.003,.003,3),("#82827d",1.,.36),.72,.9),
 "lens":("#04070c",0.,(.04,.06),None,None,0,0),
 "screen":("#05100f",0.,(.10,.12),None,None,0,0),
 "lamp_red":("#ff2010",0.,(.14,.16),None,None,0,0),"lamp_green":("#18ff5a",0.,(.14,.16),None,None,0,0),"lamp_white":("#fff6dd",0.,(.10,.12),None,None,0,0),
}
PAINTED=("skin",)
GLOWS={"screen":.45,"lamp_red":1.,"lamp_green":1.,"lamp_white":.8}

def pack(parts,margin=.0020):
    """Places for every part on one square picture. Gives the corners there, and how many pictures wide a metre is for each part."""
    spots=[];uvs=[];faces=[];n=0;spans=[]
    for p in parts:
        uv=p["uv"]*p["favour"];key=np.concatenate([np.round(p["v"]*1e5),np.round(uv*1e5)],1).astype(np.int64);_,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True);inv=inv.reshape(-1)
        t=inv[p["t"]];good=(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2]);p["t"]=p["t"][good];t=t[good]
        spots.append(p["v"][first]);faces.append(t+n);uvs.append(uv[p["t"]]);spans.append(len(t));n+=len(first)
    v=np.concatenate(spots);f=np.concatenate(faces);uv=np.concatenate(uvs).reshape(-1,2);mesh=bpy.data.meshes.new("flat");mesh.from_pydata(v.tolist(),[],f.tolist());assert len(mesh.polygons)==len(f)
    mesh.uv_layers.new(name="UVMap");mesh.uv_layers.active.data.foreach_set("uv",uv.astype(np.float32).reshape(-1));o=bpy.data.objects.new("flat",mesh);bpy.context.scene.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT");bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.mode_set(mode="EDIT");bpy.ops.mesh.select_all(action="SELECT");bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True,rotate_method="AXIS_ALIGNED",scale=True,merge_overlap=False,margin_method="FRACTION",margin=margin,shape_method="CONCAVE");bpy.ops.object.mode_set(mode="OBJECT")
    out=np.zeros(len(f)*6,np.float32);o.data.uv_layers.active.data.foreach_get("uv",out);out=out.reshape(-1,3,2).astype(float);bpy.data.objects.remove(o)
    a,b=uv.reshape(-1,3,2),out;size=lambda q:np.linalg.norm(q[:,1]-q[:,0],axis=1).sum();scale=size(b)/size(a);i=0
    for p,k in zip(parts,spans): p["flat"]=out[i:i+k];p["scale"]=scale*p["favour"];i+=k
    return scale,np.abs(np.cross(out[:,1]-out[:,0],out[:,2]-out[:,0])).sum()*.5 if 0 else .5*np.abs((out[:,1,0]-out[:,0,0])*(out[:,2,1]-out[:,0,1])-(out[:,1,1]-out[:,0,1])*(out[:,2,0]-out[:,0,0])).sum()

def walk(line,every):
    """Points at even steps along a line."""
    d=np.linalg.norm(np.diff(line,axis=0),axis=1);run=np.r_[0,np.cumsum(d)];n=max(1,int(run[-1]/every));at=(np.arange(n)+.5)*run[-1]/n if run[-1]>every else np.array([run[-1]*.5]);return np.stack([np.interp(at,run,line[:,k]) for k in range(3)],1)

def clouds(p,scale,seed,steps=4):
    """Soft noise from 0 to 1 at places in space."""
    r=np.random.default_rng(seed);out=np.zeros(len(p));total=0.
    for k in range(steps):
        g=r.random((32,32,32)).astype(np.float32);q=(p/scale*2**k+r.uniform(0,31,3));w=.5**k;out+=w*ndimage.map_coordinates(g,q.T,order=1,mode="grid-wrap");total+=w
    return np.clip((out/total-.5)*1.9+.5,0,1)

def drawn(c,parts,size):
    """What the shape says about every dot of the picture: bumps in metres, and masks."""
    flat=np.concatenate([p["flat"] for p in parts]);own=np.concatenate([np.full(len(p["flat"]),k) for k,p in enumerate(parts)])
    first=lambda p:p["places"][0];turn=lambda p,x:x@first(p)[:3,:3].T;values=[]
    for p in parts: m=first(p);values.append(np.concatenate([turn(p,p["v"])+m[:3,3],p["n"]@np.linalg.inv(m[:3,:3]),p["e"],p["uv"]],1)[p["t"]].reshape(-1,12))
    grid,owner=raster({"uvs":flat.reshape(-1,2)},size,np.concatenate(values));on=owner>=0;part=np.where(on,own[owner],-1);spot,nor,edge,uv=grid[...,:3],grid[...,3:6],grid[...,6:10].min(-1),grid[...,10:]
    shell=np.isin(part,[k for k,p in enumerate(parts) if p["kind"]=="shell"]);kind=np.array([p["stuff"] for p in parts]+[""],object)
    h=np.zeros((size,size),np.float32);line=np.zeros_like(h);rivet=np.zeros_like(h);near=np.zeros_like(h);idx=np.nonzero(shell.reshape(-1))[0];q=spot.reshape(-1,3)[idx];n=nor.reshape(-1,3)[idx]
    joints=[];heads=[]
    for m in c.marks:
        home=m["skin"].place;put=lambda p:p@home[:3,:3].T+home[:3,3];pick=(lambda p:p) if m["only"] is None else (lambda p:p[m["only"](p)<0])
        for l in m["skin"].contours(m["field"],m["level"]):
            d=walk(l,.0016);d=pick(d)
            if m["deep"] and len(d): joints.append(np.c_[put(d),np.full(len(d),m["deep"])])
        for side in m["rivets"]:
            for l in m["skin"].contours(m["field"],m["level"]+side):
                d=pick(walk(l,m["every"]))
                if len(d): heads.append(put(d))
    if joints:
        j=np.concatenate(joints);d,i=cKDTree(j[:,:3]).query(q,distance_upper_bound=.05,workers=3);ok=np.isfinite(d);w=np.where(ok,j[np.minimum(i,len(j)-1),3],0);d=np.where(ok,d,.05)
        g=np.exp(-(d/.0026)**2)*w;h.reshape(-1)[idx]-=g*.0019;line.reshape(-1)[idx]=np.exp(-(d/.0034)**2)*w;near.reshape(-1)[idx]=np.exp(-(d/.016)**2)
        # Skins laid over each other leave one side a little higher.
        h.reshape(-1)[idx]+=.0005*np.exp(-(d/.012)**2)
    if heads:
        j=np.concatenate(heads);d,_=cKDTree(j).query(q,distance_upper_bound=.016,workers=3);d=np.minimum(d,.016);r=.0052;h.reshape(-1)[idx]+=np.where(d<r,.0016*np.sqrt(np.clip(1-(d/r)**2,0,1)),0)-.0006*np.exp(-((d-r*1.25)/.0018)**2);rivet.reshape(-1)[idx]=np.exp(-((d-r*1.15)/.0022)**2);near.reshape(-1)[idx]=np.maximum(near.reshape(-1)[idx],.8*np.exp(-(d/.008)**2))
    # Thin skin between its ribs is never quite flat.
    wave=clouds(q*[1,1,.8],.22,5,3)-.5;h.reshape(-1)[idx]+=wave*.0045
    # Sharp edges are a few millimetres round.
    e=edge.reshape(-1)[idx];h.reshape(-1)[idx]-=.0035*np.clip(1-e/.011,0,1)**2;near.reshape(-1)[idx]=np.maximum(near.reshape(-1)[idx],np.exp(-(e/.010)**2))
    # Streaks run down and back from joints, and soot from the exhausts.
    streak=np.zeros_like(h);soot=np.zeros_like(h)
    s=clouds(np.c_[q[:,2]*9.,q[:,1]*.9,q[:,0]*2.],.30,9,3);streak.reshape(-1)[idx]=np.clip((s-.56)*3.4,0,1)*np.clip(1-np.abs(n[:,1]),0,1)
    for p,way,reach,wide in c.facts.get("soot",[]):
        d=q-np.array([abs(p[0]),p[1],p[2]]);w=np.asarray(way,float);w=w/np.linalg.norm(w);t=d@w;off=np.linalg.norm(d-t[:,None]*w,axis=1);f=np.exp(-(off/(wide*(1+.9*np.clip(t,0,None)/reach)))**2)*np.clip(1-t/reach,0,1)**1.4*np.clip((t+wide)/wide,0,1);soot.reshape(-1)[idx]=np.maximum(soot.reshape(-1)[idx],f*(.45+.55*clouds(q*[1,1,.35],.12,3)))
    # Screens show a horizon, scales and a few rows of figures.
    glow=np.zeros((size,size,3),np.float32)
    for k,p in enumerate(parts):
        if p["stuff"]!="screen": continue
        w=part==k;u=uv[w];t=p["uv"][p["t"]].reshape(-1,3,2);area=np.abs((t[:,1,0]-t[:,0,0])*(t[:,2,1]-t[:,0,1])-(t[:,1,1]-t[:,0,1])*(t[:,2,0]-t[:,0,0]));big=t[area>area.max()*.5].reshape(-1,2);lo,hi=big.min(0),big.max(0);x=(u-lo)/np.maximum(hi-lo,1e-6)*2-1
        if hi[0]-lo[0]<hi[1]-lo[1]: x=x[:,::-1]
        a=np.abs(x);r=np.hypot(x[:,0]*1.3,x[:,1]);horizon=x[:,1]<.12*x[:,0]-.05;tone=np.where(horizon[:,None],[.10,.12,.05],[.03,.16,.24]);ink=(np.abs(r-.62)<.02)|((a[:,0]<.5)&(a[:,1]<.018))|((a[:,0]>.80)&(np.sin(x[:,1]*34)>.45))|((x[:,1]>.80)&(np.sin(x[:,0]*40)>.2));tone=np.where(ink[:,None],[.25,1.,.55],tone);tone[(a>.97).any(1)]=0;glow[w]=tone
    return dict(h=h,line=line,rivet=rivet,near=near,streak=streak,soot=soot,glow=glow,on=on,part=part,owner=owner,spot=spot,kind=kind)

def spread(a,on,reach=10):
    """Carry the rims of the patches a little outward."""
    far,i=ndimage.distance_transform_edt(~on,return_indices=True);return np.where((far<reach)[...,None] if a.ndim>2 else far<reach,a[i[0],i[1]],a*0)

def relief(h,on,scales,size):
    """Bumps in metres as a picture of directions. scales: pictures per metre for every dot."""
    h=spread(h,on);k=(np.roll(h,-1,1)-np.roll(h,1,1))*.5*size*scales;j=(np.roll(h,1,0)-np.roll(h,-1,0))*.5*size*scales;return np.clip(-k,-1.6,1.6),np.clip(-j,-1.6,1.6)

def write_obj(path,parts):
    """First copies only, one object for each material."""
    with open(path,"w") as f:
        n=1
        for kind in STUFF:
            mine=[p for p in parts if p["stuff"]==kind]
            if not mine: continue
            f.write(f"o {kind}\n")
            for p in mine:
                m=p["places"][0];a=(p["v"]@m[:3,:3].T+m[:3,3])[p["t"]].reshape(-1,3);b=(p["n"]@np.linalg.inv(m[:3,:3]))[p["t"]].reshape(-1,3);u=p["flat"].reshape(-1,2)
                f.write("".join("v %.5f %.5f %.5f\n"%tuple(x) for x in a));f.write("".join("vt %.6f %.6f\n"%tuple(x) for x in u));f.write("".join("vn %.4f %.4f %.4f\n"%tuple(x) for x in b));f.write("".join("f %d/%d/%d %d/%d/%d %d/%d/%d\n"%(i,i,i,i+1,i+1,i+1,i+2,i+2,i+2) for i in range(n,n+len(a),3)));n+=len(a)

def save(a,path): Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).save(path);return path

def lay(program,folder,model,size,d,seed=1,worn_=1.):
    """All the layers. worn_ thins out the faded and chipped ones."""
    p=Painter.__new__(Painter);p.craft=paint.SubCraft(program,folder);p.craft("project_new",model_path=model,resolution=size,split="single",template="pbr_metal_rough",normal_format="opengl",channels=["base_color","roughness","metallic","normal","height","ambient_occlusion"])
    p.craft("bake_mesh_maps",maps=["ambient_occlusion","curvature","position","world_space_normal"],ao_samples=64,ao_distance=.28,curvature_radius=.016,size=min(size,2048));import json
    found=json.loads(p.craft("parts_list",kind="object"));p.parts={}
    for x in (found["parts"] if isinstance(found,dict) else found): p.parts.setdefault(x["name"],[]).append(x["id"])
    mask={k:save(d[k],os.path.join(folder,k+".png")) for k in ("line","rivet","near","streak","soot")}
    have=[k for k in STUFF if k in p.parts]
    for k in have:
        tone,metal,(r0,r1),bumps,worn,edge,much=STUFF[k];p.layer(k,{"base_color":solid(tone),"metallic":solid(metal),"roughness":grain("grunge",6,r0,r1,seed),"height":solid(0.)},[k],around(3))
        if bumps: p.layer(k+" grain",{"height":grain(bumps[0],bumps[1],bumps[2]*.5,bumps[3]*.5,seed+3)},[k],around(bumps[4]*2))
    skins=[k for k in ("skin","accent","white","olive") if k in have]
    # Sun fades the paint, and panels were never painted on one day.
    p.layer("faded",{"base_color":solid("#d2d2ce"),"roughness":solid(.68)},["skin"],None,[("normal",.26*worn_,pattern("clouds",4,seed+1,1,.50,.35))])
    p.layer("dull",{"base_color":solid("#a2a19c")},["skin"],None,[("normal",.22,pattern("clouds",5,seed+2,2,.46,.30))])
    p.layer("streaks",{"base_color":solid("#4b463c"),"roughness":solid(.80)},skins,None,[("normal",.42,picture(mask["streak"])),("multiply",.9,pattern("grunge",7,seed+4,2,.56,.35))])
    for k in have:
        tone,metal,_,_,worn,edge,much=STUFF[k]
        if not worn: continue
        p.layer(k+" wear",{"base_color":solid(worn[0]),"metallic":solid(worn[1]),"roughness":solid(worn[2])},[k],None,[("normal",much,shape("curvature",edge,.10)),("multiply",.95,pattern("grunge",9,seed+5,4,.46,.50))])
    # Chips around joints, rivets and edges.
    p.layer("chips",{"base_color":solid("#85847d"),"metallic":solid(1.),"roughness":solid(.40)},skins,None,[("normal",.70*worn_,picture(mask["near"])),("multiply",1.,pattern("grunge",11,seed+6,5,.33,.72)),("multiply",1.,pattern("clouds",5,seed+7,2,.42,.7))])
    p.layer("joints",{"base_color":solid("#2b2924"),"roughness":solid(.86),"metallic":solid(0.)},None,None,[("normal",.80,picture(mask["line"]))])
    p.layer("rivets",{"base_color":solid("#4a463d"),"roughness":solid(.80)},None,None,[("normal",.55,picture(mask["rivet"]))])
    p.layer("grime",{"base_color":solid("#4a4437"),"metallic":solid(0.),"roughness":solid(.88)},[k for k in have if k not in GLOWS and k!="lens"],None,[("normal",.60,shape("ambient_occlusion",.46,.34,True,.3)),("multiply",.80,pattern("dirt",8,seed+15,3,.56,.3))])
    p.layer("soot",{"base_color":solid("#16130f"),"metallic":solid(0.),"roughness":solid(.92)},skins+[k for k in ("frame","steel","black") if k in have],None,[("normal",.90,picture(mask["soot"]))])
    out=os.path.join(folder,"tex");os.makedirs(out,exist_ok=True);p.finish(out);p.close();return out

def coat(c,program,folder,size=2048,seed=1):
    """Lays out, draws and paints a craft. Returns the three pictures as arrays."""
    shutil.rmtree(folder,ignore_errors=True);os.makedirs(folder);parts=c.parts;scale,fill=pack(parts);d=drawn(c,parts,size);model=os.path.join(folder,"model.obj");write_obj(model,parts);tex=lay(program,folder,model,size,d,seed,c.facts.get("wear",1.));found={}
    for f in os.listdir(tex):
        for key in ("BaseColor","Normal","Roughness","Metallic","AO"):
            if f.endswith(key+".png"): found[key]=np.asarray(Image.open(os.path.join(tex,f)).convert("RGB" if key in("BaseColor","Normal") else "L"),np.float32)/255.
    scales=spread(np.array([p["scale"] for p in parts]+[0.])[d["part"]],d["on"]).astype(np.float32);x,y=relief(d["h"],d["on"],scales,size);n=found["Normal"][...,:2]*2-1;n=np.stack([n[...,0]+x,n[...,1]+y,np.ones_like(x)],-1);n/=np.linalg.norm(n,axis=-1,keepdims=True)
    shade=found["AO"];shade=np.minimum(shade,1-.45*spread(d["line"],d["on"]));color=found["BaseColor"]*(.70+.30*shade)[...,None];w=np.isin(d["kind"][d["part"]],["screen"]);color[w]=d["glow"][w]
    print("  %.0f dots per metre, %.0f%% of the picture used"%(scale*size,fill*100),flush=True)
    return color,n*.5+.5,np.stack([shade,found["Roughness"],found["Metallic"]],-1)
