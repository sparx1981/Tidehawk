"""blender -b -t 2 -P tools/roads/kit.py from the project root."""
import bpy, random, math, os
from math import sin, cos, tau
from mathutils import Vector
random.seed(46)
bpy.ops.wm.read_factory_settings(use_empty=True)
root='/tmp/road47'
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
for x in [-1.96,0,1.96]:
 box((x,0,.36),(.096,.105,1.21),wood,(0,random.uniform(-.02,.02),0))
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
# The X axis follows the road. Dark glazing, paired lamps and inset tyres
# stay legible in the overhead camera without separate material slots.
def cylinder(p,r,d,col,axis=(math.pi/2,0,0),sides=12):
 bpy.ops.mesh.primitive_cylinder_add(vertices=sides,radius=r,depth=d,location=p,rotation=axis)
 paint(col)
for name,body in [('Pickup',(.21,.255,.116,1)),('Freight',(.53,.19,.064,1))]:
 truck=name=='Freight'
 cab=.96 if truck else .41
 tire=(.018,.016,.014,1)
 glass=(.038,.085,.107,1)
 box((0,0,.45),(4.24,1.53,.27),tire)
 box((0,0,.80),(4.36,1.79,.55),body)
 box((cab,0,1.26),(1.49,1.71,.52),glass)
 box((cab,0,1.55),(1.54,1.78,.105),body)
 for side in [-1,1]:
  for x in [-.698,.22,.69]:
   box((x+cab,side*.851,1.29),(.065,.06,.49),body)
  box((cab+.6,side*.977,1.19),(.16,.22,.11),tire)
  for x in [-1.36,1.40]:
   cylinder((x,side*.848,.351),.38,.277,tire)
   cylinder((x,side*.996,.351),.23,.045,steel)
   cylinder((x,side*1.025,.351),.093,.045,tire)
  box((2.19,side*.644,.908),(.055,.365,.15),(.99,.82,.48,1))
  box((-2.19,side*.74,.85),(.046,.19,.29),(.94,.012,.004,1))
  box((2.19*side,0,.54),(.15,1.87,.13),steel)
 box((2.186,0,.845),(.03,.89,.24),tire)
 for z in [.78,.85,.92]:box((2.207,0,z),(.02,.82,.023),steel)
 if truck:
  box((-1,0,1.45),(2.38,1.86,1.55),(.36,.397,.376,1))
  for i in range(10):
   for side in [-1,1]:
    box((-2.09+i*.24,side*.942,1.45),(.045,.034,1.5),steel)
 else:
  box((-1.29,0,1.085),(1.64,1.52,.05),tire)
  for side in [-1,1]:box((-1.29,side*.834,1.16),(1.77,.115,.31),body)
  box((-2.12,0,1.15),(.12,1.75,.245),body)
 join(name)
# Cross-stacked bound hay, based on the construction in Rally and Maze3D.
box((0,0,.39),(1.67,.91,.82),(.56,.347,.089,1))
for x in [-.46,.46]:box((x,0,.39),(.043,.935,.841),(.21,.147,.051,1))
for i in range(17):
 x=random.uniform(-.8,.8)
 box((x,0,.80),(.03,.89,.018),(.71,.465,.129,1))
join("Bale")
# Bent lance leaves grouped into a cane stool.
for i in range(7):
 a=i*2.4
 x,y=.125*cos(a),.125*sin(a)
 h=random.uniform(.71,1.18)
 box((x,y,h*.43),(.041,.043,h),(.19,.23,.039,1))
 for k in [-1,1]:
  box((x+k*.108*cos(a),y+k*.108*sin(a),h*.84),(.43,.071,.025),(.255,.32,.045,1) if k==1 else (.115,.177,.025,1),(0,-k*.72,a))
join("Cane")
bpy.ops.export_scene.gltf(filepath=os.path.abspath('verge.glb'),export_vertex_color='ACTIVE',export_materials='NONE',export_all_vertex_colors=True)
