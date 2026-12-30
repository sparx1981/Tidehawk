"""Run in Blender with BlenderGIS on the addons path, with m.gz and m.osm in /tmp."""
import bpy, numpy as np, gzip, math
bpy.ops.preferences.addon_enable(module="BlenderGIS")
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
# Web Mercator grid centred on the Funchal drainage basin.
h=np.frombuffer(gzip.open('/tmp/m.gz').read(),dtype='>i2').reshape(3601,3601)
a=h[1082:1403,182:503]
x=-16.905*math.pi/180*6378137
y=6378137*math.asinh(math.tan(math.radians(32.655)))
cell=math.pi*6378137/648000
with open('/tmp/basin.asc','w') as f:
    f.write(f'ncols 321\nnrows 321\nxllcenter {x-160*cell}\nyllcenter {y-160*cell}\ncellsize {cell}\nNODATA_value -32768\n')
    for j in range(-160,161):
        lat=math.degrees(math.atan(math.sinh((y-j*cell)/6378137)))
        f.write(' '.join(map(str,a[round((33-lat)*3600)-1082]))+'\n')
print(bpy.ops.importgis.asc_file(filepath='/tmp/basin.asc',fileCRS="EPSG:3857"))
base=bpy.context.scene.objects[0]
from BlenderGIS.operators import io_import_osm as osm
osm.OSMTAGS=osm.getTags()
print(osm.OSMTAGS)
print(bpy.ops.importgis.osm_file(filepath='/tmp/m.osm',filterTags={'building','highway'},useElevObj=True,objElevLst='0',buildingsExtrusion=False))
for ob in bpy.context.scene.objects:
    print(ob.name,len(ob.data.vertices),ob.location,ob.dimensions)

# Isolate the road/bridge alignment from the surrounding city before kitbashing.
import json, xml.etree.ElementTree as ET
xml=ET.parse('/tmp/m.osm')
nodes={n.get('id'):((float(n.get('lon'))+16.905)*93800,(float(n.get('lat'))-32.655)*111000) for n in xml.iter('node')}
crossings=[]
for w in xml.iter('way'):
    tags={t.get('k'):t.get('v') for t in w.iter('tag')}
    if 'highway' in tags and 'bridge' in tags:
        crossings.append(np.mean([nodes[n.get('ref')] for n in w.iter('nd')],axis=0))
print('Bridge guide centres',len(crossings),np.median(crossings,axis=0))
# Bake independent cuts of two ridge systems into a new saddle.
dem=np.array([v.co.z for v in base.data.vertices]).reshape(321,321)
old=np.array(json.load(open('/tmp/base.json'))).reshape(41,41)
N=161
Z,X=np.mgrid[0:N,0:N]*798/160
def sample(grid,u,v):
    i,j=u.astype(int).clip(0,len(grid)-2),v.astype(int).clip(0,len(grid)-2)
    a,b=u-i,v-j
    return (1-a)*(1-b)*grid[j,i]+a*(1-b)*grid[j,i+1]+b*(1-a)*grid[j+1,i]+a*b*grid[j+1,i+1]
def ease(t):
    t=np.clip(t,0,1)
    return t*t*(3-2*t)
def cut(u,v,angle,scale):
    c,s=np.cos(angle),np.sin(angle)
    h=sample(dem,u+((X-399)*c-(Z-399)*s)*scale,v+((X-399)*s+(Z-399)*c)*scale)
    return (h-h.min())/(h.max()-h.min())
west=cut(90,90,.72,.139)
east=cut(223,96,-1.16,.146)
relief=43+119*(west+(east-west)*ease((X+Z*.24-351)/225))
# Switchback approach to the shelf and a low dry ravine under the crossing.
route=np.array([[820,-3110],[970,-3195],[1100,-3220],[1190,-3260],[1290,-3345],[1380,-3460],[1515,-3560],[1650,-3655]])
ox,oz=817.95,-3824.70
def distance(route):
    d=1e5
    for p,q in zip(route,route[1:]):
        a,b=q-p
        u,v=X+ox-p[0],Z+oz-p[1]
        t=np.clip((u*a+v*b)/(a*a+b*b),0,1)
        d=np.minimum(d,np.hypot(u-t*a,v-t*b))
    return d
spur=np.array([[1100,-3220],[1100,-3330],[1190,-3330],[1190,-3260]])
d=np.minimum(distance(route),distance(spur))
shelf=35+.048*(X-315)
relief=shelf+(relief-shelf)*ease((d-24)/180)
# Open a fan below the depot and preserve a wooded lower approach.
fan=ease((Z-515)/175)*ease((X-260)/150)
relief+=fan*(42-relief)*.76
district=np.maximum(abs(X+ox-1145)-65,abs(Z+oz+3280)-77)
relief+= (35-relief)*(1-ease(district/42))
relief-=19*(1-ease(abs(X+ox-1145)/25))*(1-ease(abs(Z+oz+3330)/51))
edge=ease(np.minimum.reduce([X,Z,798-X,798-Z])/105)
boundary=sample(old,X/19.95,Z/19.95)
height=boundary+(relief-boundary)*edge
print('Range',height.min(),height.max())
# Blender +Z up. Winding and NW-SE diagonal match Godot's flight sampler.
verts=list(zip(X.ravel(),-Z.ravel(),height.ravel()))
faces=[]
for j in range(N-1):
    for i in range(N-1):
        k=j*N+i
        faces.extend([(k,k+N+1,k+1),(k,k+N,k+N+1)])
mesh=bpy.data.meshes.new('Pass')
mesh.from_pydata(verts,[],faces)
mesh.update()
for f in mesh.polygons:
    f.use_smooth=True
obj=bpy.data.objects.new('Pass',mesh)
bpy.context.collection.objects.link(obj)
bpy.ops.object.select_all(action='DESELECT')
obj.select_set(True)
bpy.context.view_layer.objects.active=obj
uv=mesh.uv_layers.new()
for loop in mesh.loops:
    v=mesh.vertices[loop.vertex_index].co
    uv.data[loop.index].uv=(v.x/798,v.y/798)
bpy.ops.export_scene.gltf(filepath='pass.glb',use_selection=True,export_materials='NONE')
height.astype('<f4').tofile('pass.f32')
