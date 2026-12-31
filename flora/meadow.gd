extends Node3D

# A rotating pool of fixed world cells. The nearest missing cell fills first.
const SIDE=15.
const COUNT=300
const Zones=preload("res://world_zones.gd")
var cells={}
var pool=[]
var roads={}
var noise=FastNoiseLite.new()
var center=Vector2i(-9999,-9999)
var pending=[]
var rng=RandomNumberGenerator.new()

func reserve(points,radius):
 for p in points:
  var key=Vector2i((p/4.).floor())
  if not roads.has(key): roads[key]=[]
  roads[key].append(Vector3(p.x,p.y,radius*radius))

func tuft():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 rng.seed=483
 for i in 9:
  var dir=Vector3.FORWARD.rotated(Vector3.UP,i*2.4)
  var base=dir*rng.randf_range(.015,.21)
  var tip=Vector3.UP*rng.randf_range(.29,.62)
  var width=dir.cross(Vector3.UP)*rng.randf_range(.018,.037)
  var lean=dir*rng.randf_range(.085,.29)
  var mid=base+tip*.57+lean*.26
  var vertices=[base-width,base+width,mid-width*.76,mid+width*.76,base+tip+lean]
  for j in 5:
   st.set_normal(Vector3.UP)
   st.set_uv(Vector2(i/9.,[0.,0.,.5,.5,1.][j]))
   st.add_vertex(vertices[j])
  for k in [0,1,2,2,1,3,2,3,4]: st.add_index(i*5+k)
 return st.commit()

func _ready():
 noise.frequency=.12
 var mesh=tuft()
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://flora/grass.gdshader")
 for i in 25:
  var node=MultiMeshInstance3D.new()
  var m=MultiMesh.new()
  m.transform_format=MultiMesh.TRANSFORM_3D
  m.use_colors=true
  m.mesh=mesh
  m.instance_count=COUNT
  m.visible_instance_count=0
  node.multimesh=m
  node.material_override=mat
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.extra_cull_margin=1.
  node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
  add_child(node)
  pool.append(node)

func fill(g,key,node):
 rng.seed=hash(key)
 var m=node.multimesh
 var n=0
 var low=INF
 var high=-INF
 var corner=Vector2(key)*SIDE
 var road=[]
 var pads=[]
 for site in Zones.POSITIONS:
  var pad=Vector2(site.x,site.z)
  if Rect2(corner,Vector2.ONE*SIDE).grow(6.).has_point(pad): pads.append(pad)
 for z in range(floori((corner.y-5.)/4.),floori((corner.y+SIDE+5.)/4.)+1):
  for x in range(floori((corner.x-5.)/4.),floori((corner.x+SIDE+5.)/4.)+1):
   var k=Vector2i(x,z)
   if roads.has(k): road.append_array(roads[k])
 var middle=corner+Vector2.ONE*SIDE*.5
 var elevation=g.atmosphere.ground_at(middle)
 var zone=g.forest.biome(middle,elevation,g.forest.patches.get_noise_2dv(middle))
 var cover=[.54,1.,.76,.39,.87,.47,.21][zone]*(1.-smoothstep(205.,315.,elevation))
 var blade=Color(["748143","426844","77853f","a18b4d","456832","627146","6c853e"][zone])
 for i in roundi(COUNT*cover):
  var p=corner+Vector2(rng.randf(),rng.randf())*SIDE
  var patch=noise.get_noise_2dv(p)
  if rng.randf()>.76+patch: continue
  var y=g.atmosphere.ground_at(p)
  if y<.62: continue
  var blocked=false
  for pad in pads:
   if p.distance_squared_to(pad)<25.: blocked=true; break
  if blocked: continue
  for mark in road:
   if p.distance_squared_to(Vector2(mark.x,mark.y))<mark.z: blocked=true; break
  if p.distance_squared_to(g.citadel.center)<170.*170. and g.citadel.streets.reserves(Rect2(p-Vector2.ONE*.4,Vector2.ONE*.8)): continue
  if blocked or g.roof_at(p,.4).size.y>0.: continue
  var slope=Vector2(g.atmosphere.ground_at(p+Vector2(.45,0))-y,g.atmosphere.ground_at(p+Vector2(0,.45))-y)
  if slope.length_squared()>.048: continue
  var scale_factor=rng.randf_range(.6,1.28)*clampf(.92+patch,.54,1.26)
  var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale_factor)
  m.set_instance_transform(n,Transform3D(basis,Vector3(p.x,y-.045,p.y)))
  m.set_instance_color(n,blade.lerp(Color("84713c"),clampf(.24-patch,0.,1.)).srgb_to_linear()*rng.randf_range(.62,1.17))
  low=minf(low,y)
  high=maxf(high,y)
  n+=1
 # Keep unused instances at the world origin out of the bounds.
 if n:
  m.custom_aabb=AABB(Vector3(corner.x,low-.15,corner.y),Vector3(SIDE,high-low+1.3,SIDE))
 m.visible_instance_count=n

func stream(g,focus:Vector3,budget=1):
 var key=Vector2i((Vector2(focus.x,focus.z)/SIDE).floor())
 if center!=key:
  center=key
  pending.clear()
  for old in cells.keys():
   if absi(old.x-center.x)<=2 and absi(old.y-center.y)<=2: continue
   cells[old].multimesh.visible_instance_count=0
   pool.append(cells[old])
   cells.erase(old)
  for j in range(-2,3):
   for i in range(-2,3):
    var k=center+Vector2i(i,j)
    if not cells.has(k): pending.append(k)
  pending.sort_custom(func(a,b): return a.distance_squared_to(center)>b.distance_squared_to(center))
 for i in mini(budget,pending.size()):
  var k=pending.pop_back()
  var node=pool.pop_back()
  fill(g,k,node)
  cells[k]=node
