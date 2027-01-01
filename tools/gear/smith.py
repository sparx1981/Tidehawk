# Shapes metal, plastic and wood with Blender as a Python module (pip install bpy).
# Everything uses the game's axes: X right, Y up, and forward is -Z. Metres.
import math
import bpy,bmesh
import numpy as np
from mathutils import Matrix,Vector

def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)

class Gun:
    def __init__(self,name):
        self.name=name
        self.parts=[]            # [object, what it moves with, what it is made of, how many equal copies it holds]
    def add(self,o,group,stuff,same=1):
        self.parts.append([o,group,stuff,same])
        return o

def link(name,bm):
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    mesh=bpy.data.meshes.new(name)
    bm.to_mesh(mesh);bm.free()
    o=bpy.data.objects.new(name,mesh)
    bpy.context.scene.collection.objects.link(o)
    return o

def plate(outline,x0,x1,name="plate"):
    """A side view, as [z, y] points, given thickness from x0 to x1."""
    bm=bmesh.new()
    a=[bm.verts.new((x0,y,z)) for z,y in outline]
    b=[bm.verts.new((x1,y,z)) for z,y in outline]
    bm.faces.new(a);bm.faces.new(b)
    for i in range(len(a)):
        j=(i+1)%len(a)
        bm.faces.new((a[i],a[j],b[j],b[i]))
    return link(name,bm)

def box(c,s,turn=(0,0,0),name="box"):
    bm=bmesh.new()
    bmesh.ops.create_cube(bm,size=1.)
    m=Matrix.Translation(c)@euler(turn)@Matrix.Diagonal((*s,1.))
    bmesh.ops.transform(bm,matrix=m,verts=bm.verts)
    return link(name,bm)

def euler(turn): return Matrix.Rotation(turn[1],4,'Y')@Matrix.Rotation(turn[0],4,'X')@Matrix.Rotation(turn[2],4,'Z')

def sections(rings,closed=True,name="loft"):
    """Skin over rings of points that all have the same count."""
    bm=bmesh.new()
    rows=[[bm.verts.new(p) for p in ring] for ring in rings]
    n=len(rows[0])
    for a,b in zip(rows,rows[1:]):
        for i in range(n): bm.faces.new((a[i],a[(i+1)%n],b[(i+1)%n],b[i]))
    if closed: bm.faces.new(rows[0]);bm.faces.new(rows[-1])
    return link(name,bm)

def lathe(profile,c=(0.,0.),sides=24,name="lathe",phase=0.):
    """Turn [z, radius] points around a line along Z through x, y = c."""
    rings=[[(c[0]+r*math.cos(2*math.pi*(i+phase)/sides),c[1]+r*math.sin(2*math.pi*(i+phase)/sides),z) for i in range(sides)] for z,r in profile]
    return sections(rings,True,name)

def pipe(profile,inner,c=(0.,0.),sides=24,name="pipe"):
    """Like lathe, with a hole of the given radius all the way through."""
    rings=[[(c[0]+r*math.cos(2*math.pi*i/sides),c[1]+r*math.sin(2*math.pi*i/sides),z) for i in range(sides)] for z,r in profile]
    z0,z1=profile[0][0],profile[-1][0]
    rings+=[[(c[0]+inner*math.cos(2*math.pi*i/sides),c[1]+inner*math.sin(2*math.pi*i/sides),z) for i in range(sides)] for z in (z1,z0)]
    bm=bmesh.new()
    rows=[[bm.verts.new(p) for p in ring] for ring in rings]
    for a,b in zip(rows,rows[1:]+rows[:1]):
        for i in range(sides): bm.faces.new((a[i],a[(i+1)%sides],b[(i+1)%sides],b[i]))
    return link(name,bm)

def rod(a,b,r0,r1=None,sides=12,name="rod"):
    a,b=Vector(a),Vector(b)
    o=lathe([(0.,r0),((b-a).length,r0 if r1 is None else r1)],sides=sides,name=name)
    m=Matrix.Translation(a)@Vector((0,0,1)).rotation_difference(b-a).to_matrix().to_4x4()
    o.data.transform(m)
    return o

def pill(half,round_by=.5,sides=20,power=2.6):
    """A rounded outline: half sizes [across, along]."""
    out=[]
    for i in range(sides):
        t=2*math.pi*i/sides
        c,s=math.cos(t),math.sin(t)
        out.append((half[0]*math.copysign(abs(c)**(2/power),c),half[1]*math.copysign(abs(s)**(2/power),s)))
    return out

def loft(stations,sides=20,power=2.6,name="loft"):
    """Stations down a grip or stock: [z, y, half width, half depth, tilt]. Depth lies along Z turned by tilt."""
    rings=[]
    for z,y,w,d,tilt in stations:
        c,s=math.cos(tilt),math.sin(tilt)
        rings.append([(a,y-b*s,z+b*c) for a,b in pill((w,d),sides=sides,power=power)])
    return sections(rings,True,name)

def smooth_stations(rows,steps):
    """More stations between the given ones, on a soft curve."""
    rows=np.array(rows,float)
    t=np.linspace(0,len(rows)-1,steps)
    out=[]
    for x in t:
        i=min(int(x),len(rows)-2);f=x-i
        p=[rows[max(0,min(len(rows)-1,k))] for k in (i-1,i,i+1,i+2)]
        out.append(.5*(2*p[1]+(p[2]-p[0])*f+(2*p[0]-5*p[1]+4*p[2]-p[3])*f*f+(3*p[1]-p[0]-3*p[2]+p[3])*f**3))
    return [tuple(r) for r in out]

def move(o,by=(0,0,0),turn=None,about=(0,0,0)):
    m=Matrix.Translation(by)
    if turn: m=m@Matrix.Translation(about)@euler(turn)@Matrix.Translation(-Vector(about))
    o.data.transform(m)
    return o

def use(o,kind,**settings):
    m=o.modifiers.new("m",kind)
    for k,v in settings.items(): setattr(m,k,v)
    bake(o)
    return o

def bake(o):
    deps=bpy.context.evaluated_depsgraph_get()
    mesh=bpy.data.meshes.new_from_object(o.evaluated_get(deps),preserve_all_data_layers=True,depsgraph=deps)
    old=o.data
    o.modifiers.clear()
    o.data=mesh
    bpy.data.meshes.remove(old)

def cut(o,*tools):
    for t in tools:
        use(o,"BOOLEAN",operation="DIFFERENCE",solver="EXACT",object=t)
        bpy.data.objects.remove(t)
    return o

def merge(o,*tools):
    for t in tools:
        use(o,"BOOLEAN",operation="UNION",solver="EXACT",object=t)
        bpy.data.objects.remove(t)
    return o

def ease(o,width=.0008,parts=1,angle=32.):
    """Break the sharp edges. Real parts catch the light there."""
    bm=bmesh.new();bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6)
    bmesh.ops.dissolve_limit(bm,angle_limit=math.radians(1.),verts=bm.verts,edges=bm.edges)
    bm.to_mesh(o.data);bm.free()
    if width>0.: use(o,"BEVEL",width=width,segments=parts,limit_method="ANGLE",angle_limit=math.radians(angle),use_clamp_overlap=True,miter_outer="MITER_SHARP")
    return o

def copies(make,count):
    out=[make(i) for i in range(count)]
    return join(out)

def join(list_of):
    first=list_of[0]
    bm=bmesh.new()
    for o in list_of:
        bm.from_mesh(o.data)
    bm.to_mesh(first.data);bm.free()
    for o in list_of[1:]: bpy.data.objects.remove(o)
    return first

def finish(o,sharp=52.):
    """Flat faces stay flat and the broken edges carry the turn."""
    mesh=o.data
    for p in mesh.polygons: p.use_smooth=True
    mesh.set_sharp_from_angle(angle=math.radians(sharp))
    use(o,"WEIGHTED_NORMAL",keep_sharp=True,weight=80)
    return o

def triangles(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)
