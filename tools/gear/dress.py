# Builds the pilot's arms: the mesh, the picture that covers it, and the skeleton that moves it.
import math,os,shutil
import bpy,bmesh
import numpy as np
from PIL import Image
import arms,body,layout,paint,smith
from glb import Glb,weld

SIZE=2048
ROWS,COLS=66,36

def relaxed(o,source):
    """Cut the glove along the seams of its source layout and flatten it again, evenly."""
    mesh=o.data
    bpy.context.view_layer.objects.active=o
    for other in bpy.context.selected_objects: other.select_set(False)
    o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.seams_from_islands(mark_seams=True,mark_sharp=False)
    bpy.ops.uv.unwrap(method="ANGLE_BASED",margin=0.)
    bpy.ops.uv.minimize_stretch(blend=0.,iterations=60)
    bpy.ops.object.mode_set(mode="OBJECT")

def clever(o,angle=66.):
    bpy.context.view_layer.objects.active=o
    for other in bpy.context.selected_objects: other.select_set(False)
    o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle),island_margin=0.,correct_aspect=True,scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")

def to_scale(o,favour):
    """One unit of the layout is one metre, times favour."""
    mesh=o.data
    uv=np.zeros(len(mesh.loops)*2,np.float32);mesh.uv_layers.active.data.foreach_get("uv",uv);uv=uv.reshape(-1,2)
    real=sum(p.area for p in mesh.polygons);flat=0.
    for p in mesh.polygons:
        q=uv[p.loop_start:p.loop_start+p.loop_total]
        r=np.roll(q,-1,0);flat+=abs((q[:,0]*r[:,1]-q[:,1]*r[:,0]).sum())*.5
    uv*=math.sqrt(real/max(flat,1e-12))*favour
    mesh.uv_layers.active.data.foreach_set("uv",uv.reshape(-1))

def pack(parts,margin=.004):
    bm=bmesh.new()
    for o in parts: bm.from_mesh(o.data)
    mesh=bpy.data.meshes.new("pack");bm.to_mesh(mesh);bm.free()
    whole=bpy.data.objects.new("pack",mesh);bpy.context.scene.collection.objects.link(whole)
    bpy.context.view_layer.objects.active=whole
    for other in bpy.context.selected_objects: other.select_set(False)
    whole.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT");bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True,rotate_method="ANY",scale=True,margin_method="FRACTION",margin=margin,shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    mesh=whole.data
    uv=np.zeros(len(mesh.loops)*2,np.float32);mesh.uv_layers.active.data.foreach_get("uv",uv);uv=uv.reshape(-1,2)
    at=0
    for o in parts:
        n=len(o.data.loops)
        o.data.uv_layers.active.data.foreach_set("uv",uv[at:at+n].reshape(-1).copy());at+=n
    bpy.data.objects.remove(whole)

def smooth(s,wrap=None):
    """One normal for every point of a soft surface."""
    p=s["spots"].reshape(-1,3,3)
    n=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
    key=np.round(s["spots"]*1e6).astype(np.int64)
    _,index=np.unique(key,axis=0,return_inverse=True);index=index.reshape(-1)
    total=np.zeros((index.max()+1,3))
    np.add.at(total,index,np.repeat(n,3,0))
    s["normals"]=(total/np.maximum(1e-15,np.linalg.norm(total,axis=1,keepdims=True)))[index].astype(np.float32)
    return s

def raster(s,size,values):
    """Spread values given at the corners of the triangles over the picture."""
    uv=s["uvs"].reshape(-1,3,2)*[size,size];uv=np.stack([uv[...,0],size-uv[...,1]],-1)
    values=values.reshape(len(uv),3,-1)
    out=np.zeros((size,size,values.shape[2]),np.float32);owner=np.full((size,size),-1,np.int32)
    for k,(t,v) in enumerate(zip(uv,values)):
        lo=np.maximum(np.floor(t.min(0)-1.5).astype(int),0);hi=np.minimum(np.ceil(t.max(0)+1.5).astype(int),size)
        if (hi<=lo).any(): continue
        x,y=np.meshgrid(np.arange(lo[0],hi[0])+.5,np.arange(lo[1],hi[1])+.5)
        a,b,c=t
        d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9: continue
        u=((b[1]-c[1])*(x-c[0])+(c[0]-b[0])*(y-c[1]))/d
        w=((c[1]-a[1])*(x-c[0])+(a[0]-c[0])*(y-c[1]))/d
        edge=1.2/max(1.,math.sqrt(abs(d)))
        inside=(u>-edge)&(w>-edge)&(1-u-w>-edge)
        strict=(u>=0)&(w>=0)&(1-u-w>=0)
        block=owner[lo[1]:hi[1],lo[0]:hi[0]]
        take=strict|(inside&(block<0))
        block[take]=k
        out[lo[1]:hi[1],lo[0]:hi[0]][take]=(u[...,None]*v[0]+w[...,None]*v[1]+(1-u-w)[...,None]*v[2])[take]
    return out,owner

def bump(d,width): return np.exp(-(d/width)**2)
def dash(t,period,fill=.62):
    """A row of stitches: 1 on the thread, 0 in the gaps, rounded at the ends."""
    f=np.abs((t/period)%1.-.5)*2
    return np.clip((fill-f)*5.,0.,1.)

def waves(p,scale,seed):
    """Cheap smooth noise from a few sines."""
    r=np.random.default_rng(seed);out=0.
    for k in range(5):
        d=r.normal(size=3);d/=np.linalg.norm(d)
        out=out+np.sin((p@d)*2*math.pi/scale*(.7+.3*k)+r.uniform(0,6.28))
    return out/5.

def detail(a,s,size,mid,half,cloth):
    """Seams, stitches and creases in millimetres of height, drawn where the shape of the hand says they belong."""
    w=s["weights"]
    lead=w.reshape(-1,3,w.shape[1]).sum(1).argmax(1)
    extra=s["flat"]
    field,owner=raster(s,size,np.concatenate([s["spots"],s["normals"],extra],1))
    p,n,flat=field[...,:3].astype(float),field[...,3:6].astype(float),field[...,6:8].astype(float)
    n/=np.maximum(1e-9,np.linalg.norm(n,axis=2,keepdims=True))
    have=owner>=0
    stuff=np.where(have,s["kind"][np.maximum(owner,0)],-1);bone=np.where(have,lead[np.maximum(owner,0)],-1)
    height=np.zeros((size,size));thread=np.zeros((size,size));crease=np.zeros((size,size));palm=np.zeros((size,size))
    names=arms.BONES
    kinds=s["kinds"]
    skin=stuff==kinds.index("glove")
    wobble=waves(p,.011,5)
    mm=.001
    for b,name in enumerate(names):
        if "_0" not in name: continue
        m=skin&(bone==b)
        if not m.any(): continue
        q=(p[m]-a["at"][name])@a["basis"][name];nn=n[m]@a["basis"][name]
        long=np.linalg.norm(a["end"][name]-a["at"][name])
        first=name.endswith("_01");last=name.endswith("_03");thumb=name.startswith("thumb")
        side=np.clip((.80-np.abs(nn[:,2]))*6.,0.,1.)
        run=np.where(np.abs(nn[:,0])>.75,q[:,1],q[:,0])
        h=height[m];t=thread[m];c=crease[m]
        # A welt along both sides and over the tip, sewn from both faces.
        d=q[:,2]-.0006*wobble[m]
        h+=.50*bump(d,1.0*mm)*side
        for o in (-1.9*mm,1.9*mm):
            st=dash(run+o*.3,2.5*mm)*bump(d-o,.42*mm)*side
            t=np.maximum(t,st);h+=.16*st-.20*bump(d-o,.8*mm)*side*(1-st)
        # Creases over the joints.
        back=np.clip(-nn[:,2]*2.2,0.,1.);front=np.clip(nn[:,2]*2.2,0.,1.)
        bend=q[:,0]+.0016*wobble[m]+.0018*np.cos(q[:,1]*190.)
        if not first or thumb:
            for k in range(-4,5):
                g=bump(bend-k*2.15*mm-.0004,.52*mm)*math.exp(-(k/2.6)**2)*back
                h-=.34*g;c=np.maximum(c,g*.8)
            for k in (-1.1,1.1):
                g=bump(bend-k*mm,.55*mm)*front
                h-=.40*g;c=np.maximum(c,g)
        height[m]=h;thread[m]=t;crease[m]=c
        palm[m]=np.maximum(palm[m],front*(1. if last else .55))
    # Back of the hand: three sewn ridges that run from between the fingers to the wrist.
    m=skin&(n[...,2]<-.15)&(p[...,0]<.112)&(p[...,0]>.020)
    q=p[m];shown=np.clip((-n[m][:,2]-.15)*4.,0.,1.)
    for f,g in (("index","middle"),("middle","ring"),("ring","pinky")):
        x1=.098 if f!="ring" else .090;x0=.036
        y1=(a["at"][f+"_01"][1]+a["at"][g+"_01"][1])*.5;y0=y1*.62+.001
        u=np.clip((q[:,0]-x0)/(x1-x0),0.,1.)
        d=q[:,1]-(y0+(y1-y0)*u)-.0004*wobble[m]
        ends=np.clip((q[:,0]-x0)/.004,0.,1.)*np.clip((x1-q[:,0])/.004,0.,1.)*shown
        height[m]+=.60*bump(d,1.15*mm)*ends
        for o in (-2.1*mm,2.1*mm):
            st=dash(q[:,0],2.6*mm)*bump(d-o,.42*mm)*ends
            thread[m]=np.maximum(thread[m],st);height[m]+=.15*st-.18*bump(d-o,.8*mm)*ends*(1-st)
    # Wrist: gathered by elastic between two rows of stitches.
    m=skin&(p[...,0]<.030)&(p[...,0]>-.030)
    q=p[m]
    ang=np.arctan2(q[:,1]-mid[1],q[:,2]-mid[2])
    belt=np.clip((q[:,0]+.012)/.003,0.,1.)*np.clip((.012-q[:,0])/.003,0.,1.)
    tuck=np.sin(ang*46.+waves(q,.02,9)*1.4)
    height[m]+=.42*tuck*belt*(.6+.4*waves(q,.013,3))
    crease[m]=np.maximum(crease[m],np.clip(-tuck-.45,0.,1.)*belt*.9)
    for x in (-.0125,.0125):
        d=q[:,0]-x
        st=dash(ang*.030,2.5*mm)*bump(d,.42*mm)
        thread[m]=np.maximum(thread[m],st);height[m]+=.15*st-.30*bump(d,1.1*mm)*(1-st)
    # Palm: folds where the hand closes, and wear.
    m=skin&(bone==names.index("hand"))&(n[...,2]>.1)
    q=p[m];front=np.clip((n[m][:,2]-.1)*2.5,0.,1.)
    for (x0,y0),(x1,y1),deep in (((.098,.034),(.088,-.040),.5),((.082,.040),(.070,-.036),.45),((.076,.040),(.030,.004),.55)):
        l=math.hypot(x1-x0,y1-y0);tx,ty=(x1-x0)/l,(y1-y0)/l
        u=(q[:,0]-x0)*tx+(q[:,1]-y0)*ty;d=(q[:,0]-x0)*ty-(q[:,1]-y0)*tx+.006*np.sin(np.clip(u/l,0,1)*math.pi)+.0012*wobble[m]
        g=bump(d,.8*mm)*front*np.clip(u/.008,0,1)*np.clip((l-u)/.008,0,1)
        height[m]-=deep*g;crease[m]=np.maximum(crease[m],g*.8)
    palm[m]=np.maximum(palm[m],front*.55)
    # Sleeve: a flat-felled seam down its length. flat holds metres around and along.
    m=stuff==kinds.index("sleeve")
    d=flat[m][:,0];round_=float(s["around"]);run=flat[m][:,1]
    d=np.where(d>round_*.5,d-round_,d)
    height[m]+=.45*np.clip((d+.001)/.0008,0.,1.)*np.clip((.0105-d)/.0008,0.,1.)
    for o in (.0016,.0088):
        st=dash(run,2.9*mm)*bump(d-o,.45*mm)
        thread[m]=np.maximum(thread[m],st);height[m]+=.12*st-.25*bump(d-o,.9*mm)*(1-st)
    # Strap and tab: sewn along their edges. flat holds metres around and across.
    for name in ("band","tab"):
        m=stuff==kinds.index(name)
        x=p[m][:,0];ang=np.arctan2(p[m][:,1]-mid[1],p[m][:,2]-mid[2])*.030
        x0,x1=arms.CUFF-.0290,arms.CUFF-.0020
        inset=.0030 if name=="band" else .0046
        for o in (x0+inset,x1-inset):
            st=dash(ang,2.7*mm)*bump(x-o,.45*mm)
            thread[m]=np.maximum(thread[m],st);height[m]+=.14*st-.25*bump(x-o,.9*mm)*(1-st)
    return height,thread,crease,palm,have

def save(array,path): Image.fromarray((np.clip(array,0.,1.)*65535).astype(np.uint16)).save(path)

def build(data,motions):
    """Every part of the arm with its place on the picture."""
    a=body.arm(data,os.path.join(motions,"bindings.json"))
    smith.clean()
    spots,faces,share,uvs=arms.glove(a)
    band,tab,mid,half=arms.strap(a)
    fine=arms.cloth(mid,half)
    grid,rows=arms.thin(fine,ROWS,COLS)
    parts=[];tall={}
    def add(o,group,stuff,weights,favour):
        to_scale(o,favour)
        parts.append([o,group,stuff,weights])
    o=arms.solid("glove",spots,faces,uvs);relaxed(o,uvs);add(o,"arm","glove",share,1.35)
    o=arms.tube("sleeve",grid);add(o,"arm","sleeve",arms.sleeve_weights(a,grid.reshape(-1,3)),.86)
    twist=lambda n:np.eye(len(arms.BONES))[[arms.BONES.index("twist")]*n]
    o=arms.tube("band",band);add(o,"arm","band",twist(len(o.data.vertices)),1.)
    o=arms.sheet("tab",tab);clever(o);add(o,"tab","tab",twist(len(o.data.vertices)),1.)
    g,at=arms.watch(mid,half)
    for o,group,stuff,_ in g.parts:
        clever(o);add(o,group,stuff,twist(len(o.data.vertices)),1.5 if stuff!="strap" else 1.1)
    pack([p[0] for p in parts])
    soups=[]
    kinds=["glove","sleeve","band","tab","case","dial","glow","strap"]
    flat=arms.unroll(grid)
    for o,group,stuff,weights in parts:
        soft=stuff in ("glove","sleeve")
        if not soft: smith.finish(o)
        n=len(o.data.polygons)
        s=layout.soup(o,np.array([group]*n),np.array([stuff]*n))
        if soft: smooth(s)
        s["weights"]=weights[s["vert"]]
        s["kind"]=np.array([kinds.index(stuff)]*len(s["group"]))
        # How far around and along the cloth lies. The seam needs both of its sides.
        f=np.zeros((len(s["vert"]),2))
        if stuff=="sleeve":
            r,c=s["vert"]//COLS,s["vert"]%COLS
            c=c.reshape(-1,3);wrap=(c.max(1)-c.min(1)>COLS//2)[:,None]&(c==0)
            c=np.where(wrap,COLS,c).reshape(-1)
            f=flat[r,c]
            s["param"]=np.stack([rows[r],c*fine.shape[1]/COLS],1)
        s["flat"]=f
        soups.append(s)
    whole={k:np.concatenate([s[k] for s in soups]) for k in ("spots","normals","uvs","group","stuff","weights","kind","flat")}
    whole["kinds"]=kinds;whole["around"]=flat[...,0].max()
    return a,whole,fine,mid,half,at

def high(s,fine,path):
    """The same parts with every fold of the simulated cloth, for SubCraft to look at."""
    n,m,_=fine.shape
    with open(path,"w") as f:
        at=1
        for kind in s["kinds"]:
            if kind=="sleeve":
                o=arms.tube("fine",fine)
                smith.use(o,"SUBSURF",levels=1,render_levels=1)
                mesh=o.data;mesh.calc_loop_triangles()
                v=np.zeros(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get("co",v);v=v.reshape(-1,3)
                t=np.zeros(len(mesh.loop_triangles)*3,np.int32);mesh.loop_triangles.foreach_get("vertices",t);t=t.reshape(-1,3)
                nn=np.zeros(len(mesh.vertices)*3,np.float32);mesh.vertex_normals.foreach_get("vector",nn);nn=nn.reshape(-1,3)
                bpy.data.objects.remove(o)
            else:
                pick=np.repeat(s["stuff"]==kind,3);v=s["spots"][pick];nn=s["normals"][pick];t=np.arange(len(v)).reshape(-1,3)
            f.write(f"o {kind}_high\n")
            f.write("".join("v %.6f %.6f %.6f\n"%tuple(x) for x in v))
            f.write("".join("vn %.5f %.5f %.5f\n"%tuple(x) for x in nn))
            f.write("".join("f %d//%d %d//%d %d//%d\n"%(a+at,a+at,b+at,b+at,c+at,c+at) for a,b,c in t))
            at+=len(v)

def make(program,scratch,data,motions):
    import make as shop
    folder=os.path.join(scratch,"arms")
    shutil.rmtree(folder,ignore_errors=True);os.makedirs(os.path.join(folder,"tex"))
    a,s,fine,mid,half,at=build(data,motions)
    low=dict(s,stuff=np.array([k+"_low" for k in s["stuff"]]))
    model=os.path.join(folder,"model.obj");layout.write_obj(model,low,[k+"_low" for k in s["kinds"]])
    rough=os.path.join(folder,"high.obj");high(s,fine,rough)
    height,thread,crease,palm,_=detail(a,s,SIZE,mid,half,fine)
    files=[os.path.join(folder,n+".png") for n in ("height","thread","crease","palm")]
    for picture,path in zip((height/2.+.5,thread,crease,palm),files): save(picture,path)
    p=paint.Painter(program,folder,model,SIZE,rough)
    paint.arm(p,*files)
    p.finish(os.path.join(folder,"tex"))
    p.close()
    shop.pictures(os.path.join(folder,"tex"),"arms",SIZE,SIZE//2)
    write(a,s,at,os.path.join(shop.OUT,"arms.glb"))

def write(a,s,at,path):
    """Left and right arm share the picture. The right one is the left in a mirror."""
    import make as shop
    file=Glb()
    for side in "lr":
        flip=np.array([1.,1.,1. if side=="l" else -1.])
        mirror=np.diag(flip)
        root=file.node("arm_"+side)
        world={};ids={}
        for b in sorted(arms.BONES,key=lambda b:depth(b)):
            if b=="twist": spot=a["at"]["hand"];turn=a["basis"]["lowerarm"]
            else: spot=a["at"][b];turn=a["basis"][b]
            # A mirrored frame stays right-handed when its own third axis turns round too.
            m=np.eye(4);m[:3,:3]=mirror@turn@mirror;m[:3,3]=mirror@spot
            world[b]=m
            up=arms.PARENT[b]
            local=m if up is None else np.linalg.inv(world[up])@m
            ids[b]=file.node(f"{b}_{side}",root if up is None else ids[up],translation=local[:3,3].tolist(),rotation=body.quaternion(local[:3,:3]).tolist())
        skin=file.skin("skin_"+side,[ids[b] for b in arms.BONES],[np.linalg.inv(world[b]) for b in arms.BONES])
        for group in (("arm","watch","hour","minute") if side=="l" else ("arm","tab")):
            pick=s["group"]==group;three=np.repeat(pick,3)
            p,n,uv=s["spots"][three]*flip,s["normals"][three]*flip,s["uvs"][three].copy()
            uv[:,1]=1-uv[:,1]
            col=shop.touch(s["stuff"][pick])
            glow=np.repeat(s["stuff"][pick]=="glow",3)
            w=s["weights"][three]
            order=np.argsort(-w,1)[:,:4];top=np.take_along_axis(w,order,1);top/=top.sum(1,keepdims=True)
            if side=="r": 
                turned=np.arange(len(p)).reshape(-1,3)[:,::-1].reshape(-1)
                p,n,uv,col,order,top,glow=[x[turned] for x in (p,n,uv,col,order,top,glow)]
            keep,index=weld(p,n,uv)
            color=np.concatenate([col,1.-glow[:,None]],1)[keep]
            if group in ("hour","minute"):
                file.node(group,root,mesh=file.mesh(group,p[keep],n[keep],uv[keep],index,colors=color),translation=[float(x) for x in at])
            else:
                file.node(f"{group}_{side}_skin",root,mesh=file.mesh(f"{group}_{side}",p[keep],n[keep],uv[keep],index,order[keep],top[keep],colors=color),skin=skin)
                print(group,side,len(index)//3,"triangles",flush=True)
    file.save(path)

def depth(b):
    n=0
    while arms.PARENT[b]: b=arms.PARENT[b];n+=1
    return n
