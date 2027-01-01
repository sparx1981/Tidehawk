extends Node3D

const Terrain=preload("res://mainland.gd")
const Zones=preload("res://world_zones.gd")
const CELL=Terrain.CELL
const STRIP=Vector2(-213.,24.)
# The north road connects the farm road to the frontier across the river.
const NORTH=[Vector2(-193,-15),Vector2(-184,-59),Vector2(-183,-93),Vector2(-185,-139),Vector2(-183,-176),Vector2(-185,-214)]
const BASIN=[Vector2(-185,-139),Vector2(-161,-134),Vector2(-142,-141),Vector2(-127,-151)]
const LOCK=[Vector2(-183,-93),Vector2(-203,-99),Vector2(-205,-116)]
const LOCAL=[Terrain.ROAD,Terrain.WETLAND_ROAD,NORTH,BASIN,LOCK]
var lanes=[]
var spans={}
var kit={}
var groups={}
var pavement=ShaderMaterial.new()
var metrics=[]
var north_join=0.
var farms=preload("res://road_farms.gd").new()
var paths=[]
# Finished centre lines for vehicle patrols: points, deck heights, half width.
var courses=[]
var history=preload("res://road_history.gd").new()
# A temporary 2D index of stations. Vertex attributes describe neighbouring
# carriageways without changing a single station, triangle or height.
const BIN=12.
var corridors={}
var neighbours=[]
var junction_rows=0

func register_route(points,width,route_id,seal):
 for p in points:
  var cell=Vector2i((p/BIN).floor())
  if not corridors.has(cell): corridors[cell]={}
  var bin=corridors[cell]
  if not bin.has(route_id): bin[route_id]=[]
  bin[route_id].append(Vector4(p.x,p.y,width,seal))

func approach(p:Vector2,width:float,route_id:int):
 neighbours.clear()
 var cell=Vector2i((p/BIN).floor())
 for z in range(cell.y-1,cell.y+2):
  for x in range(cell.x-1,cell.x+2):
   var bin=corridors.get(Vector2i(x,z))
   if bin==null: continue
   for other in bin:
    if other==route_id: continue
    for q in bin[other]:
     var radius=width*1.4+q.z*2.3
     if p.distance_squared_to(Vector2(q.x,q.y))<radius*radius:
      neighbours.append(q)
 if not neighbours.is_empty(): junction_rows+=1

func junction(q:Vector2) -> Vector2:
 var mask=Vector2.ZERO
 for v in neighbours:
  var d=q.distance_to(Vector2(v.x,v.y))/v.z
  var influence=1.-smoothstep(1.18,2.24,d)
  mask=mask.max(Vector2(influence,v.w*influence))
 return mask

static func path(route:Array,step:float,straight=false):
 var curve=Curve2D.new()
 for i in route.size():
  var tangent:Vector2=(route[mini(i+1,route.size()-1)]-route[maxi(i-1,0)])/6.
  if straight: tangent=Vector2.ZERO
  curve.add_point(route[i],-tangent,tangent)
 curve.bake_interval=step
 return curve.get_baked_points()

# Set station levels independently of the hills. Interpolate by distance to
# keep cuts, culverts and embankments on the same continuous alignment.
func grade(values:PackedFloat32Array):
 var profiles=[
  [2.,2.4,2.9,3.,2.7,2.6,3.,3.6,3.2,3.7,3.4,3.,2.77,2.4,2.4,2.1],
  [3.2,2.94,2.52,2.,1.74,1.55,1.48],
  [3.,2.15,2.04,2.04,2.,maxf(1.6,values[165])],
  [2.04,1.94,1.82,1.6],
  [2.04,1.85,1.62]]
 var distances=PackedFloat32Array()
 distances.resize(values.size())
 distances.fill(INF)
 var raw=values.duplicate()
 for r in LOCAL.size():
  var route=LOCAL[r]
  var points=path(route,.48)
  var targets=PackedFloat32Array()
  var station=0
  for i in points.size():
   var p=points[i]
   if station<route.size()-2 and p.distance_to(route[station+1])<.001: station+=1
   var a=p.distance_to(route[station])
   var b=p.distance_to(route[station+1])
   var y=lerpf(profiles[r][station],profiles[r][station+1],a/(a+b))
   targets.append(y)
   var middle=Vector2i((p/CELL).round())+Zones.GRID_ORIGIN
   for dz in range(-11,12):
    for dx in range(-11,12):
     var cell=middle+Vector2i(dx,dz)
     if cell.y<1 or cell.x<1 or cell.y>=Zones.GRID_SIZE.y-1 or cell.x>=Zones.GRID_SIZE.x-1: continue
     var k=cell.y*Zones.GRID_SIZE.x+cell.x
     var q=Vector2(cell-Zones.GRID_ORIGIN)*CELL
     var d=p.distance_to(q)
     if d>=distances[k] or d>6.: continue
     distances[k]=d
     # Preserve water below the deck and taper the bank into each abutment.
     var dry=smoothstep(.16,.86,raw[k])
     values[k]=lerpf(raw[k],y,dry*(1.-smoothstep(2.,6.,d)))
  lanes.append([points,targets])
 # Continuous runway apron. Its markings share this datum.
 for z in range(400,436):
  for x in range(104,130):
   var k=z*Zones.GRID_SIZE.x+x
   var q=(Vector2(Vector2i(x,z)-Zones.GRID_ORIGIN)*CELL-STRIP).abs()
   var edge=(q-Vector2(1.56,7.48)).max(Vector2.ZERO).length()
   values[k]=lerpf(values[k],2.4,1.-smoothstep(0.,1.7,edge))

# Parked vehicles, rails, signs and piers are solid. solids.gd takes the list.
const STANDING=["Pickup","Freight","Bend","Bale","Rail","Pier"]
var standing=[]

func props(kind:String,p:Vector3,dir:Vector2,size:Vector3):
 var axis=Vector3(dir.x,0,dir.y)
 var basis=Basis(axis,Vector3.UP,axis.cross(Vector3.UP)).scaled_local(size)
 place(kind,p,basis)

func place(kind:String,p:Vector3,basis:Basis):
 var key=Vector2i((Vector2(p.x,p.z)/320.).floor())
 if not groups.has(key): groups[key]={}
 var cluster=groups[key]
 if not cluster.has(kind):
  var transforms:Array[Transform3D]=[]
  cluster[kind]=transforms
 cluster[kind].append(Transform3D(basis,p))
 if kind in STANDING: standing.append([kit[kind].get_aabb(),Transform3D(basis,p)])

func clear_lot(pos:Vector2,radius:float) -> bool:
 approach(pos,radius,-999)
 for q in neighbours:
  if pos.distance_to(Vector2(q.x,q.y))<q.z*1.36+radius: return false
 return true

func near_junction(p:Vector2) -> bool:
 for route in LOCAL:
  for end in [route.front(),route.back()]:
   if p.distance_squared_to(end)<5.*5.: return true
 return false

func build(g):
 pavement.shader=preload("res://road.gdshader")
 pavement.set_shader_parameter("macro_map",preload("res://materials/road/Macro.png"))
 pavement.set_shader_parameter("detail_map",preload("res://materials/road/Detail.png"))
 pavement.set_shader_parameter("grain",g.WEAR)
 pavement.set_shader_parameter("turf",preload("res://scans/aerial_grass_rock_Diffuse.jpg"))
 pavement.set_shader_parameter("aggregate",preload("res://materials/road/BaseColor.png"))
 pavement.set_shader_parameter("relief",preload("res://materials/road/Normal.png"))
 pavement.set_shader_parameter("orm",preload("res://materials/road/ORM.png"))
 var scene=preload("res://verge.glb").instantiate()
 for node in scene.find_children("*","MeshInstance3D",true,false): kit[node.name]=node.mesh
 scene.free()
 var column=BoxMesh.new()
 kit["Pier"]=column
 var w=g.full_world
 for i in w.routes.size():
  var route=w.routes[i]
  var local=i>=w.FRONTIER_ROADS.size()
  var points=path(route,3. if local else 2.,route==w.Pass.SPUR or route.size()==2)
  paths.append(points)
  register_route(points,2.6 if local else 3.1,i,.56 if local else 1.)
 for i in lanes.size(): register_route(lanes[i][0],1.14,-1-i,.07)
 for i in paths.size():
  ribbon(g,paths[i],PackedFloat32Array(),2.6 if i>=w.FRONTIER_ROADS.size() else 3.1,i,true)
 for i in lanes.size():
  ribbon(g,lanes[i][0],lanes[i][1],1.14,i,false)
 farms.build(g,self)
 add_child(history)
 history.setup(g,self)
 paths.clear()
 corridors.clear()
 neighbours.clear()
 var paint=StandardMaterial3D.new()
 paint.vertex_color_use_as_albedo=true

 var metal=StandardMaterial3D.new()
 metal.vertex_color_use_as_albedo=true
 metal.metallic=.88
 metal.roughness=.2
 var vehicles=ShaderMaterial.new()
 vehicles.shader=preload("res://road_vehicle.gdshader")
 paint.roughness=.89
 var concrete=StandardMaterial3D.new()
 concrete.albedo_color=Color("706e65")
 for cluster in groups.values():
  for kind in cluster:
   var material={"Pier":concrete,"Rail":metal,"Bend":vehicles,"Freight":vehicles,"Pickup":vehicles}.get(kind,paint)
   preload("res://scenery.gd").batch_instances(self,kit[kind],material,cluster[kind])
   get_child(-1).visibility_range_end=520. if kind!="Pier" else 810.
   get_child(-1).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 groups.clear()

func remember(p:Vector2,width:float,y:float):
 var key=Vector2i((p/8.).floor())
 for dz in range(-1,2):
  for dx in range(-1,2):
   var k=key+Vector2i(dx,dz)
   if not spans.has(k): spans[k]=[]
   spans[k].append(Vector4(p.x,p.y,width*width,y))

func deck(p:Vector2) -> float:
 var key=Vector2i((p/8.).floor())
 if not spans.has(key): return 0.
 var y=0.
 for v in spans[key]:
  if p.distance_squared_to(Vector2(v.x,v.y))<v.z: y=maxf(y,v.w)
 return y

func ribbon(g,points:PackedVector2Array,levels:PackedFloat32Array,width:float,index:int,large:bool):
 var count=points.size()
 if count<2: return
 g.meadow.reserve(points,width*1.36)
 var side=PackedVector2Array()
 var heights=PackedFloat32Array()
 var banks=PackedFloat32Array()
 var along=PackedFloat32Array()
 var wet=[]
 var length=0.
 var grade_limit=.105 if large else .085
 for i in count:
  var p=points[i]
  if i: length+=p.distance_to(points[i-1])
  along.append(length)
  var across=(points[mini(i+1,count-1)]-points[maxi(i-1,0)]).normalized().orthogonal()
  side.append(across)
  var high=-INF
  var low=INF
  for j in [-1.,-.5,0.,.5,1.]:
   var q=p+across*width*j
   var h=g.height(q.x,q.y)
   high=maxf(high,h)
   low=minf(low,h)
  banks.append(low)
  var bridge=low<.43 or (not large and index==2 and p.y< -183.) or (large and index==2 and absf(p.y+3330.)<.1 and absf(p.x-1145.)<27.)
  wet.append(bridge)
  var floor_y=maxf(1.65,high+.315) if large else maxf(levels[i]+.082,high+.11)
  if large and index==2 and bridge: floor_y=maxf(35.24,floor_y)
  if not large and index==2 and i==count-1: floor_y=maxf(floor_y,north_join)
  heights.append(floor_y)
 # The least upper envelope with bounded grade clears both road edges.
 # Symmetric tangents prevent isolated terrain spikes producing vertical steps.
 for pass_index in 2:
  for i in range(1,count):
   heights[i]=maxf(heights[i],heights[i-1]-grade_limit*(along[i]-along[i-1]))
  for i in range(count-2,-1,-1):
   heights[i]=maxf(heights[i],heights[i+1]-grade_limit*(along[i+1]-along[i]))
  if pass_index==0:
   var smooth=heights.duplicate()
   for i in range(2,count-2):
    smooth[i]=maxf(heights[i],(heights[i-2]+heights[i-1]+heights[i]+heights[i+1]+heights[i+2])*.2)
   heights=smooth
 if large and index==0: north_join=heights[0]
 courses.append([points,heights,width])
 var peak=0.
 var crossings=0
 var last_pier=-100.
 var rail_start=-1
 var last_post=0.
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var first=0
 var segments=0
 for i in count:
  var p=points[i]
  var y=heights[i]
  var forward=-side[i].orthogonal()
  var gap=y-banks[i]
  var bridge=wet[i]
  if i>0:
   peak=maxf(peak,absf(y-heights[i-1])/maxf(.0001,along[i]-along[i-1]))
  if bridge and (not i or not wet[i-1]):
   crossings+=1
   if not large: history.transfer(Vector3(p.x,y,p.y),forward)
  if bridge or gap>.62: remember(p,width+.35,y)
  if bridge and along[i]-last_pier>width*3.3 and not (large and index==2):
   last_pier=along[i]
   props("Pier",Vector3(p.x,y-gap*.5-.24,p.y),forward,Vector3(width*.37,gap+.18,width*1.64))
  var protected_edge=(bridge or gap>1.1) and not (large and index==2)
  if protected_edge and rail_start<0: rail_start=i
  if rail_start>=0 and (not protected_edge or i==count-1 or along[i]-along[rail_start]>=3.8):
   for sign_x in [-1.,1.]:
    var a=points[rail_start]+side[rail_start]*width*.96*sign_x
    var b=p+side[i]*width*.96*sign_x
    var middle=(a+b)*.5
    if a.distance_to(b)>.12:
     var pos=Vector3(middle.x,(y+heights[rail_start])*.5,middle.y)
     var tangent=a.direction_to(b)
     var axis=Vector3(tangent.x,0.,tangent.y)
     var slope=Vector3.UP*(y-heights[rail_start])
     place("Rail",pos,Basis((axis*a.distance_to(b)+slope)*.253,Vector3.UP*(.83 if large else .55),axis.cross(Vector3.UP)*.8))
   rail_start=i if protected_edge else -1
  approach(p,width,index if large else -1-index)
  if not bridge and along[i]-last_post>(66. if large else 11.):
   last_post=along[i]
   var sign_x=1. if segments%2 else -1.
   var pos=p+side[i]*width*1.64*sign_x
   var ground=g.height(pos.x,pos.y)
   var kind=["Riprap","Bend","Riprap","Bend","Riprap"][segments%5]
   if segments%5 in [1,2,3] and neighbours.is_empty() and ground>.68 and g.roof_at(pos,1.).size.y==0. and pos.distance_to(STRIP)>10. and not near_junction(pos):
    if not large: g.contact.stamp(Vector3(pos.x,ground,pos.y),Vector2.ONE*.29,.35,.6)
    props(kind,Vector3(pos.x,ground,pos.y),side[i]*sign_x if kind=="Bend" else forward,Vector3.ONE*(1. if large else .72))
   segments+=1
  var seal=1. if large and index<4 else (.56 if large else .07)
  if bridge: seal=1.
  var verge=1.03 if bridge else 1.36
  row(st,p,side[i],width,y,verge,bridge,along[i],seal,large,g)
  if i>first:
   for j in 4:
    var k=(i-first)*5+j
    for t in [k-5,k-4,k,k-4,k+1,k]: st.add_index(t)
  if i==count-1 or along[i]-along[first]>260.:
   st.generate_normals()
   st.generate_tangents()
   var node=MeshInstance3D.new()
   node.mesh=st.commit()
   node.layers|=history.ROAD
   node.material_override=pavement
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   add_child(node)
   if i<count-1:
    st=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    row(st,p,side[i],width,y,verge,bridge,along[i],seal,large,g)
    first=i
 metrics.append([large,index,length,peak,crossings])

func row(st,p,across,width,y,verge,bridge,meters,seal,large,g):
 for u in [-verge,-1.,0.,1.,verge]:
  var q=p+across*u*width
  var h=y+.018*(1.-minf(1.,absf(u)))
  if absf(u)>1.:
   h=y-.24 if bridge else minf(y-.042,g.height(q.x,q.y)-.08)
  st.set_uv(Vector2(u,meters/width))
  st.set_uv2(junction(q))
  st.set_color(Color(seal,float(bridge),float(large),1.))
  st.add_vertex(Vector3(q.x,h,q.y))
