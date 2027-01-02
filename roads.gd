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
var kit={}
var groups={}
var piers:Array[Transform3D]=[]  # Columns under bridges: along the road, up, across.
var pavement=ShaderMaterial.new()
var metrics=[]
var farms=preload("res://road_farms.gd").new()
var paths=[]
# Finished centre lines for vehicle patrols: points, deck heights, half width.
var courses=[]
var history=preload("res://road_history.gd").new()
# A temporary 2D index of stations, to keep props clear of other roads.
const BIN=12.
var corridors={}
var neighbours=[]
var joints=preload("res://road_junctions.gd").new()
var wear=preload("res://road_wear.gd").new()

func register_route(points,width,route_id):
 for p in points:
  var cell=Vector2i((p/BIN).floor())
  if not corridors.has(cell): corridors[cell]={}
  var bin=corridors[cell]
  if not bin.has(route_id): bin[route_id]=[]
  bin[route_id].append(Vector3(p.x,p.y,width))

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

# Rails, signs and piers are solid. solids.gd takes the list.
const STANDING=["Bend","Bale","Rail","Pier"]
const LAST=20             # Roads are drawn after everything that stands on them, and the ground after the roads.
var standing=[]
var parking=preload("res://parking.gd").new()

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
 for n in joints.nodes: if n.pos.distance_to(p)<n.radius+4.: return true
 for arm in joints.ends: if arm.strip.at(arm.at).distance_to(p)<5.: return true
 return false

func build(g):
 pavement.shader=preload("res://road.gdshader")
 pavement.render_priority=LAST
 pavement.set_shader_parameter("macro_map",preload("res://materials/road/Macro.png"))
 pavement.set_shader_parameter("detail_map",preload("res://materials/road/Detail.png"))
 pavement.set_shader_parameter("grain",g.WEAR)
 pavement.set_shader_parameter("turf",preload("res://scans/aerial_grass_rock_Diffuse.jpg"))
 pavement.set_shader_parameter("aggregate",preload("res://materials/road/BaseColor.png"))
 pavement.set_shader_parameter("relief",preload("res://materials/road/Normal.png"))
 pavement.set_shader_parameter("orm",preload("res://materials/road/ORM.png"))
 pavement.set_shader_parameter("skins",preload("res://materials/road/skins.webp"))
 pavement.set_shader_parameter("bumps",preload("res://materials/road/bumps.webp"))
 pavement.set_shader_parameter("cracks",preload("res://materials/road/cracks.webp"))
 var scene=preload("res://verge.glb").instantiate()
 for node in scene.find_children("*","MeshInstance3D",true,false):
  # Vehicles come from motor_pool.gd.
  if not node.name in ["Pickup","Freight"]: kit[node.name]=node.mesh
 scene.free()
 kit["Bale"]=g.hostiles.kit.mesh("bale")
 var column=BoxMesh.new()
 kit["Pier"]=column
 var w=g.full_world
 var paved:int=w.FRONTIER_ROADS.size()
 var towns=[]
 for town in w.network.towns: towns.append(town.center)
 for i in w.routes.size():
  var route=w.routes[i]
  var points=path(route,2. if i<paved else 3.,route==w.Pass.SPUR or route.size()==2)
  joints.add(points,PackedFloat32Array(),w.width(i),i,true,1. if i<paved or route.size()==2 else .56)
 for i in lanes.size(): joints.add(lanes[i][0],lanes[i][1],1.14,i,false,.07)
 joints.plan(towns)
 for strip in joints.strips:
  register_route(strip.points,strip.width,strip.index if strip.large else -1-strip.index)
  if strip.large: paths.append(strip.points)
  survey(g,strip)
 joints.level(g)
 wear.setup(g,towns)
 joints.wear=wear
 wear.paved=paved
 kit["Stones"]=wear.stones()
 for strip in joints.strips:
  wear.lay(strip)
  ribbon(g,strip)
  litter(g,strip)
 for n in joints.nodes:
  if n.rings.is_empty(): continue
  show_surface(joints.patch(n,g.height)).name="Junction"
  remember_square(n.outline,n.height)
  g.meadow.reserve(n.outline,1.6)
 for arm in joints.ends:
  var i:int=arm.strip.index
  if not arm.strip.large or i<paved or i>=paved+w.network.streets: continue
  show_surface(joints.cap(arm,g.height)).name="Cap"
  # A bend sign closes the end of the street.
  var out:Vector2=-arm.strip.way(arm.at)*arm.way
  var q:Vector2=arm.strip.at(arm.at)+out*5.2
  props("Bend",Vector3(q.x,g.height(q.x,q.y),q.y),out,Vector3.ONE)
 # The freight bridge: its deck, kerbs and piers, as pass_district.gd draws them.
 var beams=[AABB(Vector3(1118.,33.7,-3334.),Vector3(54.,1.5,8.))]
 for side in [-1.,1.]:
  beams.append(AABB(Vector3(1118.,35.2,-3330.18+side*3.8),Vector3(54.,.9,.36)))
  for x in [10.,21.]: beams.append(AABB(Vector3(1144.+side*x,5.,-3333.5),Vector3(2.,30.,7.)))
 for box in beams: standing.append([box,Transform3D.IDENTITY])
 add_child(parking)
 farms.build(g,self)
 parking.build(g,self)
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
   var material={"Pier":concrete,"Rail":metal,"Bend":vehicles,"Bale":g.hostiles.kit.paint}.get(kind,paint)
   preload("res://scenery.gd").batch_instances(self,kit[kind],material,cluster[kind])
   get_child(-1).visibility_range_end=520. if kind!="Pier" else 810.
 for cell in loose.values():
  var stones=preload("res://scenery.gd")
  stones.batch_instances(self,kit["Stones"],paint,cell)
  get_child(-1).visibility_range_end=130.
  get_child(-1).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 loose.clear()
 for cluster in groups.values(): piers.append_array(cluster.get("Pier",[]))
 groups.clear()

# Every stretch of road by 8 metre cell, for feet, wheels, boats and shots.
const SHOULDER=1.36      # The bank beside a road ends this many half widths from the middle.
var spans={}
var tops=PackedVector3Array()
var flanks=PackedFloat32Array()
var tilts=PackedFloat32Array() # How much higher the right edge is, at both ends.
var makes=PackedColorArray() # Setts, wear, stones and asphalt.
var hollows={}           # Stretches with holes: distance along the road, and the holes.
var earth=PackedByteArray() # Stands on a bank of earth, so there is no room below it.
var squares=[]           # Junctions: outline and height.

func remember(a:Vector3,b:Vector3,width:float,solid:bool,tilt=Vector2.ZERO,from=0.,pits=[],make=Color(0.,0.,0.,1.)):
 var id=tops.size()/2
 makes.append(make)
 tilts.append_array([tilt.x,tilt.y])
 if not pits.is_empty(): hollows[id]=[from,pits]
 tops.append_array([a,b])
 flanks.append(width)
 earth.append(int(solid))
 var wide=width*SHOULDER if solid else width+.1
 var low=(Vector2(minf(a.x,b.x),minf(a.z,b.z))-Vector2.ONE*wide)/8.
 var high=(Vector2(maxf(a.x,b.x),maxf(a.z,b.z))+Vector2.ONE*wide)/8.
 for z in range(floori(low.y),floori(high.y)+1):
  for x in range(floori(low.x),floori(high.x)+1):
   var key=Vector2i(x,z)
   if not spans.has(key): spans[key]=PackedInt32Array()
   spans[key].append(id)

# The height of the road over a point, or zero where there is none.
func deck(p:Vector2) -> float: return surface(p,INF,NAN)

# The same for somebody at a height: what they stand on. Bridges further up are passed below.
# With the height of the ground, the bank beside the road counts too.
func surface(p:Vector2,reach:float,ground:float) -> float:
 var key=Vector2i((p/8.).floor())
 if not spans.has(key): return 0.
 var y=0.
 var rest=0.
 var slack=INF
 for id in spans[key]:
  if id<0:
   var square=squares[-1-id]
   if square[1]>y and Geometry2D.is_point_in_polygon(p,square[0]): y=square[1]
   continue
  var a=tops[id*2]
  var b=tops[id*2+1]
  var run=Vector2(b.x-a.x,b.z-a.z)
  var far=run.length()
  if far<.001: continue
  run/=far
  var from=p-Vector2(a.x,a.z)
  var along=from.dot(run)
  # Corners between two stretches belong to whichever is closer.
  var past=maxf(0.,maxf(-along,along-far))
  var wide=flanks[id]+.1
  var off=from.distance_to(run*clampf(along,0.,far))
  var solid=earth[id]==1
  if off>=(wide if is_nan(ground) or not solid else flanks[id]*SHOULDER): continue
  var h=lerpf(a.y,b.y,clampf(along/far,0.,1.))
  if h>reach and not solid: continue
  if solid:
   var across=from.dot(Vector2(run.y,-run.x))
   h+=lerpf(tilts[id*2],tilts[id*2+1],clampf(along/far,0.,1.))*clampf(across/flanks[id],-1.,1.)
   if hollows.has(id): h-=wear.down(hollows[id][1],hollows[id][0]+along,across).x
  if off>wide: h=maxf(0.,lerpf(h-.04,minf(ground,h),(off-wide)/(flanks[id]*SHOULDER-wide)))
  if past<.02: y=maxf(y,h)
  elif past<slack:
   slack=past
   rest=h
 return y if y>0. else rest

# How rough the road is under a wheel, from 0 on good asphalt to 1 on setts.
func rattle(p:Vector2) -> float:
 var rough=0.
 for id in spans.get(Vector2i((p/8.).floor()),PackedInt32Array()):
  if id<0: continue
  var q=Geometry2D.get_closest_point_to_segment(p,Vector2(tops[id*2].x,tops[id*2].z),Vector2(tops[id*2+1].x,tops[id*2+1].z))
  if q.distance_to(p)>flanks[id]: continue
  var k=makes[id]
  rough=maxf(rough,maxf(k.r,(1.-smoothstep(.1,.6,k.a))*(.45+.3*k.g+.2*k.b)+.16*k.g))
 return rough

func remember_square(outline:PackedVector2Array,y:float):
 var box=Rect2(outline[0],Vector2.ZERO)
 for p in outline: box=box.expand(p)
 squares.append([outline,y])
 for z in range(floori(box.position.y/8.),floori(box.end.y/8.)+1):
  for x in range(floori(box.position.x/8.),floori(box.end.x/8.)+1):
   var key=Vector2i(x,z)
   if not spans.has(key): spans[key]=PackedInt32Array()
   spans[key].append(-squares.size())

# The lowest level each station may have, from the ground under its width.
func survey(g,s):
 var count=s.points.size()
 for i in count:
  var p:Vector2=s.points[i]
  var across:Vector2=s.facing(i)
  var high=-INF
  var low=INF
  for j in [-1.,-.5,0.,.5,1.]:
   var q=p+across*s.width*j
   var h=g.height(q.x,q.y)
   high=maxf(high,h)
   low=minf(low,h)
  var flyover=s.large and s.index==2 and absf(p.y+3330.)<.1 and absf(p.x-1145.)<27.
  var bridge=low<.43 or (not s.large and s.index==2 and p.y< -183.) or flyover
  s.banks.append(low)
  s.wet.append(bridge)
  var floor_y=maxf(1.65,high+.315) if s.large else maxf(s.levels[i]+.082,high+.11)
  s.heights.append(maxf(35.24,floor_y) if flyover else floor_y)

# Stones that wheels have thrown aside: round the holes, and along roads without asphalt.
var loose={}
func litter(g,s):
 if not s.large: return
 var rng=RandomNumberGenerator.new()
 rng.seed=5100+s.index
 var spots=[]
 for q in s.pits: if q.kind==0 and rng.randf()<.7: spots.append([q.at+rng.randf_range(-.8,.8)*q.radius,q.off+q.radius*rng.randf_range(.6,1.)*signf(q.off),.8])
 var at=3.
 while at<s.length()-3.:
  var i=clampi(s.along.bsearch(at),0,s.points.size()-1)
  var bare:float=1.-smoothstep(.1,.5,s.seal[i])
  if not s.wet[i] and not s.filled(at) and rng.randf()<.08+.75*maxf(bare,s.made[i].b*.45): spots.append([at,s.width*rng.randf_range(.78,1.2)*(-1. if rng.randf()<.5 else 1.),1.])
  at+=6.
 for q in spots:
  var i=clampi(s.along.bsearch(q[0]),1,s.points.size()-1)
  var p:Vector2=s.at(clampf(q[0],0.,s.length()))+s.facing(i)*q[1]
  var y=surface(p,INF,g.height(p.x,p.y))
  if y<.3: continue
  var cell=Vector2i((p/72.).floor())
  if not loose.has(cell):
   var list:Array[Transform3D]=[]
   loose[cell]=list
  loose[cell].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*q[2]*rng.randf_range(.7,1.35)),Vector3(p.x,y-.012,p.y)))

func show_surface(mesh:ArrayMesh) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh
 node.layers|=history.ROAD
 node.material_override=pavement
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(node)
 return node

func ribbon(g,s):
 var points:PackedVector2Array=s.points
 var heights:PackedFloat32Array=s.heights
 var along:PackedFloat32Array=s.along
 var width:float=s.width
 var large:bool=s.large
 var index:int=s.index
 var count=points.size()
 g.meadow.reserve(points,width*1.36)
 courses.append([points,heights,width])
 var peak=0.
 var crossings=0
 var last_pier=-100.
 var rail_start=-1
 var last_post=0.
 var st:SurfaceTool
 var first=0
 var base=0
 var segments=0
 for i in count:
  var p=points[i]
  var y=heights[i]
  var gap:float=y-s.banks[i]
  var bridge:bool=s.wet[i]
  var after=i>0 and s.filled((along[i]+along[i-1])*.5)
  var before=i<count-1 and s.filled((along[i]+along[i+1])*.5)
  if i>0:
   peak=maxf(peak,absf(y-heights[i-1])/maxf(.0001,along[i]-along[i-1]))
   remember(Vector3(points[i-1].x,heights[i-1],points[i-1].y),Vector3(p.x,y,p.y),maxf(s.wide[i],s.wide[i-1]),not (bridge or s.wet[i-1]),Vector2(s.slant[i-1],s.slant[i]),along[i-1],wear.between(s,along[i-1],along[i]),Color(s.made[i].r,s.made[i].g,s.made[i].b,1. if bridge else s.seal[i]))
  if after: rail_start=-1
  if after and before: continue
  var across:Vector2=s.facing(i)
  var forward=-across.orthogonal()
  if bridge and (not i or not s.wet[i-1]):
   crossings+=1
   if not large: history.transfer(Vector3(p.x,y,p.y),forward)
  var flyover=large and index==2
  if bridge and along[i]-last_pier>width*3.3 and not flyover:
   last_pier=along[i]
   props("Pier",Vector3(p.x,y-gap*.5-.24,p.y),forward,Vector3(width*.37,gap+.18,width*1.64))
  var protected_edge=(bridge or gap>1.1) and not flyover
  if protected_edge and rail_start<0: rail_start=i
  if rail_start>=0 and (not protected_edge or i==count-1 or before or along[i]-along[rail_start]>=3.8):
   for sign_x in [-1.,1.]:
    var a:Vector2=points[rail_start]+s.facing(rail_start)*s.wide[rail_start]*.96*sign_x
    var b:Vector2=p+across*s.wide[i]*.96*sign_x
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
   var pos=p+across*width*1.64*sign_x
   var ground=g.height(pos.x,pos.y)
   var kind=["Riprap","Bend","Riprap","Bend","Riprap"][segments%5]
   if segments%5 in [1,2,3] and neighbours.is_empty() and ground>.68 and g.roof_at(pos,1.).size.y==0. and pos.distance_to(STRIP)>10. and not near_junction(pos):
    if not large: g.contact.stamp(Vector3(pos.x,ground,pos.y),Vector2.ONE*.29,.35,.6)
    props(kind,Vector3(pos.x,ground,pos.y),across*sign_x if kind=="Bend" else forward,Vector3.ONE*(1. if large else .72))
   segments+=1
  if st==null or after:
   st=joints.fresh()
   first=i
   base=0
  if i>first:
   var pits:Array=wear.between(s,along[i-1],along[i])
   if not pits.is_empty(): base=broken(st,s,i,pits,base,g)
   else:
    for j in 4:
     var k=base+5+j
     for t in [k-5,k-4,k,k-4,k+1,k]: st.add_index(t)
    base+=5
  row(st,s,i,across,g)
  if i==count-1 or before or along[i]-along[first]>260.:
   if i>first:
    st.generate_normals()
    st.generate_tangents()
    show_surface(st.commit())
   st=joints.fresh()
   row(st,s,i,across,g)
   first=i
   base=0
 metrics.append([large,index,along[-1],peak,crossings])

func row(st,s,i:int,across:Vector2,g):
 var bridge:bool=s.wet[i]
 var verge=1.03 if bridge else 1.36
 var y:float=s.heights[i]
 st.set_color(Color(1. if bridge else s.seal[i],float(bridge),float(s.large),s.kind[i]/5.))
 var fan:float=wear.fans(s.points[i])
 for u in [-verge,-1.,0.,1.,verge]:
  var q:Vector2=s.points[i]+across*u*s.wide[i]
  var h=y+.018*(1.-minf(1.,absf(u)))+s.slant[i]*clampf(u,-1.,1.)
  st.set_custom(0,s.made[i])
  st.set_custom(1,Color(0.,fan,s.width/8.,0.))
  if absf(u)>1.:
   h=y-.24 if bridge else minf(h-.042,g.height(q.x,q.y)-.08)
  st.set_uv(Vector2(u,s.along[i]/s.width))
  st.set_uv2(Vector2(0.,s.mark[i]))
  st.add_vertex(Vector3(q.x,h,q.y))

# The stretch before a station in small squares, so that its holes and dips are real.
# The last row starts at index "base"; returns where the row after it will start.
func broken(st,s,i:int,pits:Array,base:int,g) -> int:
 var columns=PackedFloat32Array([-1.36,-1.,0.,1.,1.36])
 var steps=ceili(s.width/wear.ROWS)
 for k in range(1-steps,steps):
  var u=float(k)/steps
  if k and pits.any(func(q): return absf(u*s.width-q.off)<q.radius*1.25+wear.ROWS): columns.append(u)
 columns.sort()
 var wide=columns.size()
 var far:float=s.along[i]-s.along[i-1]
 var parts=ceili(far/wear.ROWS)
 var rows=PackedFloat32Array([0.])
 for k in range(1,parts):
  var at:float=s.along[i-1]+far*k/parts
  if pits.any(func(q): return absf(at-q.at)<q.radius*1.25+wear.ROWS): rows.append(float(k)/parts)
 rows.append(1.)
 var start=base+5
 var sides=[s.facing(i-1),s.facing(i)]
 var fan:float=wear.fans(s.points[i])
 # Both ends of every column, so that the rows between need no more looking up.
 var ends=[]
 for k in 2:
  var n=i-1+k
  for u in columns:
   var q:Vector2=s.points[n]+sides[k]*u*s.wide[n]
   var h:float=s.heights[n]+.018*(1.-minf(1.,absf(u)))+s.slant[n]*clampf(u,-1.,1.)
   if absf(u)>1.: h=s.heights[n]-.24 if s.wet[n] else minf(h-.042,g.height(q.x,q.y)-.08)
   ends.append(Vector3(q.x,h,q.y))
 for r in rows.size():
  var t=rows[r]
  var along=lerpf(s.along[i-1],s.along[i],t)
  var half=lerpf(s.wide[i-1],s.wide[i],t)
  st.set_color(Color(lerpf(s.seal[i-1],s.seal[i],t),0.,float(s.large),s.kind[i-1]/5.))
  st.set_custom(0,s.made[i-1].lerp(s.made[i],t))
  st.set_uv2(Vector2(0.,lerpf(s.mark[i-1],s.mark[i],t)))
  for c in wide:
   var u=columns[c]
   var down:Vector2=wear.down(pits,along,u*half) if absf(u)<1. else Vector2.ZERO
   st.set_custom(1,Color(down.y,fan,s.width/8.,clampf(down.x*8.,0.,1.)))
   st.set_uv(Vector2(u,along/s.width))
   st.add_vertex(ends[c].lerp(ends[wide+c],t)+Vector3.DOWN*down.x)
  if r:
   for c in wide-1:
    var k=start+r*wide+c
    for v in [k-wide,k-wide+1,k,k-wide+1,k+1,k]: st.add_index(v)
 return start+rows.size()*wide
