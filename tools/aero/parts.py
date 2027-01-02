# Shapes bolted to the skin, made with the tools of tools/gear/smith.py, and how everything is gathered.
import math,os,sys
import numpy as np
sys.path[:0]=[os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","gear")]
import bpy,bmesh
from mathutils import Matrix,Vector
from smith import *
import smith
from shell import unit

MIRROR=np.diag([-1.,1,1,1])
def at(p=(0,0,0),turn=(0,0,0),scale=1.): return np.array(Matrix.Translation(p)@euler(turn))@np.diag([scale,scale,scale,1.])
def ring(count,start=0.,axis="Z"): return [np.array(Matrix.Rotation(start+2*math.pi*i/count,4,axis)) for i in range(count)]

def sweep(path,radii,sides=10,flat=1.,up=(0,1,0),name="sweep",power=2.):
    """A tube along points. A radius may be a pair: across, and along the up side."""
    p=np.asarray(path,float);m=len(p);r=np.array([x if np.ndim(x) else (x,x*flat) for x in (radii if np.ndim(radii) else [radii]*m)],float)
    d=unit(np.gradient(p,axis=0) if m>2 else np.repeat((p[-1]-p[0])[None],m,0));up=np.asarray(up,float);rings=[];last=None
    for i in range(m):
        s=np.cross(d[i],up);s=unit(s) if np.linalg.norm(s)>.05 else last if last is not None else np.array([1.,0,0]);last=s;u=np.cross(s,d[i]);rings.append([tuple(p[i]+s*a*r[i,0]+u*b*r[i,1]) for a,b in smith.pill((1,1),sides=sides,power=power)])
    return sections(rings,True,name)

def bent(path,radius,sides=10,corner=.12,steps=5,**more):
    """A tube through points with rounded bends."""
    p=[np.asarray(x,float) for x in path];out=[p[0]]
    for a,b,c in zip(p,p[1:],p[2:]):
        r=min(corner,np.linalg.norm(a-b)*.48,np.linalg.norm(c-b)*.48);s,e=b+unit(a-b)*r,b+unit(c-b)*r
        out+=[(1-t)**2*s+2*t*(1-t)*b+t*t*e for t in np.linspace(0,1,steps)]
    return sweep(out+[p[-1]],radius,sides,**more)

def wing(rows,thick_at=.3,round_nose=True,points=9,name="wing"):
    """An aerofoil through [x, y, z of the front, chord, thickness] rows. It may also stand up, as a fin: see fin."""
    rings=[]
    f=(1-np.cos(np.linspace(0,np.pi,points)))*.5;half=5*(.2969*np.sqrt(f)-.126*f-.3516*f**2+.2843*f**3-.1036*f**4)
    for x,y,z,chord,thick in rows:
        up=[(x,y+h*thick,z+chord*a) for a,h in zip(f,half)];dn=[(x,y-h*thick,z+chord*a) for a,h in zip(f[1:-1],half[1:-1])];rings.append(up+dn[::-1])
    return sections(rings,True,name)

def fin(rows,x=0.,points=9):
    """Like wing, standing: [height, z of the front, chord, thickness]."""
    o=wing([(h,0.,z,c,t) for h,z,c,t in rows],points=points);o.data.transform(Matrix.Translation((x,0,0))@Matrix(((0,1,0,0),(1,0,0,0),(0,0,1,0),(0,0,0,1))));flip(o);return o

def flip(o):
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(o.data);bm.free();return o

def sheet(outline,thick,axis="x",place=0.,bevel=.004,parts=1):
    """A flat piece from an outline: along x as [z, y] points, along y as [x, z], along z as [x, y]."""
    h=thick*.5;o=plate(outline,place-h,place+h)
    if axis=="y": o.data.transform(Matrix(((0,0,1,0),(1,0,0,0),(0,1,0,0),(0,0,0,1))));
    if axis=="z": o.data.transform(Matrix(((0,0,1,0),(0,1,0,0),(1,0,0,0),(0,0,0,1))))
    return ease(flip(o),bevel,parts) if bevel else flip(o)

def turned(profile,p=(0,0,0),way=(0,0,-1),sides=20):
    """Turn [distance, radius] points around a line from p along way."""
    o=lathe(profile,sides=sides);o.data.transform(Matrix.Translation(p)@Vector((0,0,1)).rotation_difference(Vector(way)).to_matrix().to_4x4());return flip(o)

class Craft:
    """Every part once, with the places it stands at. All copies share one patch of the picture."""
    def __init__(self,name): self.name=name;self.parts=[];self.glass=[];self.marks=[];self.facts={}
    def line(self,s,field,rivets=(),level=0.,deep=1.,every=.046,only=None):
        """A joint between two panels where the field is at this level, with rows of rivets this far beside it."""
        self.marks.append(dict(skin=s,field=field,level=level,rivets=rivets,deep=deep,every=every,only=only));return self
    def ribs(self,s,zs,rivets=(-.014,.014),only=None,**more):
        """Joints around the body."""
        for z in zs: self.line(s,lambda p,z=z:p[...,2]-z,rivets,only=only,**more)
        return self
    def stringers(self,s,ys,rivets=(.014,),only=None,**more):
        """Joints along the body."""
        for y in ys: self.line(s,lambda p,y=y:p[...,1]-y,rivets,only=only,**more)
        return self
    def creases(self,s,at=.020,every=.050,only=None):
        """Rivets along the sharp edges of a flat-sided body."""
        self.marks.append(dict(skin=s,field="edges",level=0.,rivets=(at,),deep=0.,every=every,only=only));return self
    def hatch(self,s,field,every=.075): return self.line(s,field,(),0.,1.,every).line(s,field,(0.,),-.022,0.,every)
    def rim(self,s,field,at=.028,rivets=.013,every=.040):
        """The frame around an opening."""
        return self.line(s,field,(),at,.7).line(s,field,(0.,),rivets,0.,every)
    def hold(self,d,stuff,group="body",places=(None,),favour=1.,kind="",to=None):
        """to: the group of each copy, when they differ."""
        t=d["t"];t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])];d=compact(dict(d,t=t));weak=np.linalg.norm(d["n"],axis=1)<.5;d["n"]=np.where(weak[:,None],[0.,1,0],d["n"])
        self.parts.append(dict(d,stuff=stuff,group=group,places=[np.eye(4) if m is None else np.asarray(m) for m in places],favour=favour,kind=kind,to=to or [group]*len(places)));return self
    def skin(self,s,stuff="skin",tags=(0,),pair=True,places=None,**more):
        """A carved body, and its mirror."""
        return self.hold(s.meet().piece(tags),stuff,places=places or ((None,MIRROR) if pair else (None,)),kind="shell",**more)
    def panes(self,quads,frame=.030,stuff="skin",pair=True,group="glass",deep=.030):
        """Flat windows, each in its own frame. Corners run against the clock as seen from outside."""
        v=[];n=[];uv=[];e=[];t=[];at=0;u0=0.
        for quad in quads:
            q=np.asarray(quad[0] if isinstance(quad[0][0],(list,tuple)) else quad,float);w=quad[1] if isinstance(quad[0][0],(list,tuple)) else frame;k=len(q);m=q.mean(0);a=sum(np.cross(q[i]-m,q[(i+1)%k]-m) for i in range(k));a=a/np.linalg.norm(a)
            x=unit(q[1]-q[0]);y=np.cross(a,x);flat=np.stack([(q-m)@x,(q-m)@y],1);inner=inset(flat,w);back=lambda f:m+f[:,:1]*x+f[:,1:]*y;far=lambda f:np.stack([edge_distance(flat,i,f) for i in range(4)],1) if k>=4 else np.c_[np.stack([edge_distance(flat,i,f) for i in range(3)],1),np.full(len(f),9.)]
            I=back(inner);O=q
            # Outside of the frame, its thickness, and its inside.
            for A,B,N,flip_ in ((O,I,a,0),(O-a*deep,I-a*deep,-a,1)):
                v.append(np.concatenate([A,B]));n.append(np.tile(N,(2*k,1)));uv.append(np.concatenate([flat,inner])+[u0,0]);e.append(np.concatenate([far(flat),far(inner)]) if not flip_ else np.full((2*k,4),9.))
                for i in range(k): j=(i+1)%k;r=[[at+i,at+k+j,at+j],[at+i,at+k+i,at+k+j]];t+=[x[::-1] for x in r] if flip_ else r
                at+=2*k;u0+=np.ptp(flat[:,0])+.02
            for i in range(k):
                j=(i+1)%k;d=unit(I[j]-I[i]);N=np.cross(a,d);N=N if N@(I.mean(0)-I[i])>0 else -N;L=np.linalg.norm(I[j]-I[i]);s=[I[i],I[j],I[j]-a*deep,I[i]-a*deep];v.append(np.array(s));n.append(np.tile(N,(4,1)));uv.append(np.array([[u0,0],[u0+L,0],[u0+L,deep],[u0,deep]]));u0+=L+.02;e.append(np.full((4,4),9.));r=[[at,at+1,at+2],[at,at+2,at+3]]
                t+=r if np.cross(s[1]-s[0],s[2]-s[0])@N<0 else [x[::-1] for x in r];at+=4
            g=dict(v=I-a*.012,n=np.tile(a,(k,1)),uv=inner,t=np.array([[0,i+1,i] for i in range(1,k-1)]));c0=np.cross(g["v"][g["t"][0][1]]-g["v"][g["t"][0][0]],g["v"][g["t"][0][2]]-g["v"][g["t"][0][0]])
            if c0@a<0: g["t"]=g["t"][:,::-1]
            for M in ((np.eye(4),MIRROR) if pair else (np.eye(4),)): self.glass.append((group,g,M))
        t=np.array(t);V=np.concatenate(v);N=np.concatenate(n);f=np.cross(V[t[:,1]]-V[t[:,0]],V[t[:,2]]-V[t[:,0]]);bad=(f*N[t[:,0]]).sum(1)<0;t[bad]=t[bad][:,::-1]
        return self.hold(dict(v=V,n=N,uv=np.concatenate(uv),e=np.concatenate(e),t=t,patch=np.zeros(len(V),int)-1),stuff,places=(None,MIRROR) if pair else (None,),kind="shell")
    def window(self,s,tags,deep=.010,pair=True,group="glass"):
        d=s.piece(tags,-deep)
        for m in ((np.eye(4),MIRROR) if pair else (np.eye(4),)): self.glass.append((group,d,m))
        l=s.lip([0],.036,tags)
        if l: self.hold(l,"frame",places=(None,MIRROR) if pair else (None,),favour=.5)
        return self
    def liner(self,s,field,deep=.032,stuff="inside",tags=(0,),favour=.32,pair=True):
        """The inside of the skin where somebody can look in."""
        d=s.piece(tags,-deep,True);w=field(d["v"]+d["n"]*-deep)[d["t"]].max(1)<.02;d["t"]=d["t"][w]
        return self.hold(thin(compact(d),.34),stuff,places=(None,MIRROR) if pair else (None,),favour=favour)
    def add(self,o,stuff,group="body",places=(None,),favour=1.,sharp=42.,bevel=None,uv_angle=66.,to=None):
        """A Blender object. places: where its copies stand; 'pair' mirrors it."""
        if bevel: ease(o,bevel)
        if isinstance(places,str): places=(None,MIRROR)
        finish(o,sharp);d=unfolded(o,uv_angle);bpy.data.objects.remove(o);return self.hold(d,stuff,group,places,favour,to=to)
    def pair(self,o,stuff,group="body",**more): return self.add(o,stuff,group,places="pair",**more)

def edge_distance(q,i,f):
    a,b=q[i],q[(i+1)%len(q)];d=unit(b-a);return np.abs((f-a)[:,0]*d[1]-(f-a)[:,1]*d[0])
def inset(q,w):
    """The same outline, this much smaller on every side."""
    s=1. if (q[:,0]*np.roll(q[:,1],-1)-np.roll(q[:,0],-1)*q[:,1]).sum()>0 else -1.;d=unit(np.roll(q,-1,0)-q);n=np.c_[-d[:,1],d[:,0]]*s;c=(n*q).sum(1)+w
    return np.array([np.linalg.solve(np.array([n[i-1],n[i]]),[c[i-1],c[i]]) for i in range(len(q))])

def compact(d):
    used,inv=np.unique(d["t"],return_inverse=True);return {k:(x[used] if k!="t" else inv.reshape(-1,3)) for k,x in d.items()}

def thin(d,share):
    """Fewer triangles, for places that are only seen through a window."""
    mesh=bpy.data.meshes.new("thin");mesh.from_pydata(d["v"].tolist(),[],d["t"].tolist());mesh.uv_layers.new(name="UVMap");mesh.uv_layers.active.data.foreach_set("uv",d["uv"][d["t"]].astype(np.float32).reshape(-1));mesh.polygons.foreach_set("use_smooth",[True]*len(mesh.polygons))
    o=bpy.data.objects.new("thin",mesh);bpy.context.scene.collection.objects.link(o)
    # The rims of holes stay exactly where they are, or daylight shows beside the window frames.
    e=np.sort(np.concatenate([d["t"][:,[0,1]],d["t"][:,[1,2]],d["t"][:,[2,0]]]),1);e,n=np.unique(e,axis=0,return_counts=True);rim=set(e[n==1].reshape(-1).tolist());g=o.vertex_groups.new(name="inner");g.add([i for i in range(len(d["v"])) if i not in rim],1.,"REPLACE")
    use(o,"DECIMATE",ratio=share,vertex_group="inner",vertex_group_factor=1000.);out=taken(o);bpy.data.objects.remove(o);return out

def unfolded(o,angle=66.):
    """Corners, directions and a flat layout in metres."""
    mesh=o.data;bpy.ops.object.select_all(action="DESELECT");bpy.context.view_layer.objects.active=o;o.select_set(True);mesh.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT");bpy.ops.mesh.select_all(action="SELECT");bpy.ops.uv.smart_project(angle_limit=math.radians(angle),island_margin=.0,area_weight=.3,correct_aspect=True,scale_to_bounds=False);bpy.ops.uv.select_all(action="SELECT");bpy.ops.uv.average_islands_scale();bpy.ops.object.mode_set(mode="OBJECT");return taken(o,True)

def taken(o,even=False):
    """The corners, directions, flat places and triangles of a Blender object."""
    mesh=o.data;mesh.calc_loop_triangles();n=len(mesh.loop_triangles);loops=np.zeros(n*3,np.int32);mesh.loop_triangles.foreach_get("loops",loops)
    co=np.zeros(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get("co",co);vi=np.zeros(len(mesh.loops),np.int32);mesh.loops.foreach_get("vertex_index",vi)
    no=np.zeros(len(mesh.loops)*3,np.float32);mesh.corner_normals.foreach_get("vector",no);uv=np.zeros(len(mesh.loops)*2,np.float32);mesh.uv_layers.active.data.foreach_get("uv",uv)
    v=co.reshape(-1,3)[vi[loops]].astype(float);m=no.reshape(-1,3)[loops].astype(float);q=uv.reshape(-1,2)[loops].astype(float)
    a=np.linalg.norm(np.cross(v[1::3]-v[::3],v[2::3]-v[::3]),axis=1).sum();e,f=q[1::3]-q[::3],q[2::3]-q[::3];b=np.abs(e[:,0]*f[:,1]-e[:,1]*f[:,0]).sum();q*=math.sqrt(a/max(b,1e-12)) if even else 1.
    key=np.concatenate([np.round(v*2e5),np.round(m*2e3),np.round(q*2e4)],1).astype(np.int64);_,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True)
    return dict(v=v[first],n=m[first],uv=q[first],e=np.full((len(first),4),9.),t=inv.reshape(-1,3),patch=np.full(len(first),-1))
