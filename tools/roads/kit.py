"""blender -b -t 2 -P tools/roads/kit.py from the project root."""
import bpy, random, math, os
from math import sin, cos, tau
from mathutils import Vector
random.seed(46)
bpy.ops.wm.read_factory_settings(use_empty=True)
root='/tmp/road46'
os.makedirs(root,exist_ok=True)
# Tileable compacted aggregate. Subcraft bakes the actual crevice and wear masks.
N=144
verts=[]
waves=[(random.randint(3,62),random.randint(-60,60),random.random()*tau) for _ in range(32)]
for j in range(N+1):
 for i in range(N+1):
  u,v=i/N,j/N
  h=sum(sin(tau*(a*u+b*v)+ph) for a,b,ph in waves)
  verts.append((u-.5,v-.5,.00032*h-.002*max(0,cos(42*u*tau)+sin(39*v*tau)-1)))
faces=[]
for j in range(N):
 for i in range(N):
  k=j*(N+1)+i
  faces.append((k,k+1,k+N+2,k+N+1))
m=bpy.data.meshes.new('Aggregate')
m.from_pydata(verts,[],faces)
uv=m.uv_layers.new()
for l in m.loops:
 x,y,z=verts[l.vertex_index]
 uv.data[l.index].uv=x+.5,y+.5
obj=bpy.data.objects.new('Aggregate',m)
m.materials.append(bpy.data.materials.new('Aggregate'))
bpy.context.collection.objects.link(obj)
bpy.ops.export_scene.gltf(filepath=root+'/Aggregate.glb')
bpy.data.objects.remove(obj,do_unlink=True)
steel=(.27,.31,.30,1)
wood=(.26,.15,.07,1)
black=(.023,.021,.017,1)
gold=(.99,.48,.038,1)
parts=[]
def paint(col):
 o=bpy.context.object
 parts.append(o)
 c=o.data.color_attributes.new(name='COLOR_0',type='FLOAT_COLOR',domain='POINT')
 for k in c.data:k.color=col
 return o
def box(p,size,col,rot=(0,0,0)):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p,rotation=rot)
 o=paint(col)
 o.scale=size
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
def join(name):
 bpy.ops.object.select_all(action='DESELECT')
 for o in parts:o.select_set(True)
 bpy.context.view_layer.objects.active=parts[0]
 bpy.ops.object.join()
 bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
 bpy.context.object.name=name
 parts.clear()
# Segments run along local X with their origin at ground level.
for x in [-1.34,0,1.34]:
 box((x,0,.34),(.088,.09,1.01),steel)
 box((x,0,.82),(.094,.098,.083),gold)
for h in [.47,.62]:
 box((0,-.062,h),(4,.054,.132),steel,(.24 if h<.5 else -.24,0,0))
join('Rail')
for x in [-1,1]:
 box((x,0,.36),(.096,.105,1.21),wood,(0,random.uniform(-.07,.07),0))
for h in [.32,.72]: box((0,0,h),(4,.06,.12),(.38,.24,.125,1))
join('Fence')
box((0,0,.65),(.065,.065,1.65),steel)
box((0,0,1.38),(.78,.06,.78),black,(0,math.pi/4,0))
box((0,-.036,1.38),(.696,.02,.696),gold,(0,math.pi/4,0))
for i in [-1,1]: box((0,-.055,1.38+.107*i),(.35,.015,.099),black,(0,.68*i,0))
join('Bend')
for i in range(3):
 bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=.45,location=(i*.46-.46,.12*sin(i*4),.07))
 o=paint((.23,.20,.15,1))
 for v in o.data.vertices:
  v.co*=random.uniform(.74,1.15)*(1-.23*i)
  v.co.z*=.72
join('Riprap')
bpy.ops.export_scene.gltf(filepath=os.path.abspath('verge.glb'),export_vertex_color='ACTIVE',export_materials='NONE',export_all_vertex_colors=True)
