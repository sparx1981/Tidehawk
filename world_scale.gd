extends Node3D

const Terrain=preload("res://mainland.gd")
const Zones=preload("res://world_zones.gd")
const CitadelStreets=preload("res://citadel_streets.gd")
const CELL=Terrain.CELL*35.
const SIZE=Vector2i(557,404)
const DETAIL_CELLS=Rect2i(265,341,18,16)
# Exact overlap with the detailed grid. Its outer row blends to the coarse mesh.
const DETAIL_MIN=-Vector2(Zones.GRID_ORIGIN)*Terrain.CELL
const DETAIL_MAX=Vector2(Zones.GRID_SIZE-Zones.GRID_ORIGIN-Vector2i.ONE)*Terrain.CELL
const ORIGIN=DETAIL_MIN-Vector2(DETAIL_CELLS.position)*CELL
const TILE=20
const RADIUS=2
const PORT=Vector2(3700.,-2420.)
const CITADEL=Vector2(4320.,-3070.)
const Pass=preload("res://pass_district.gd")
var district=Pass.new()
var network=preload("res://island_network.gd").new()
var routes=[]
var erosion:PackedFloat32Array
const FRONTIER_ROADS=[
 [Vector2(-185,-214),Vector2(-189,-410),Vector2(-426,-720),Vector2(-865,-1010),
  Vector2(-1220,-1290),Vector2(-1580,-1450),Vector2(-1830,-1710),Vector2(-1810,-2120),
  Vector2(-1450,-2510),Vector2(-1070,-2760),Vector2(-580,-2910),Vector2(-40,-2960),Vector2(460,-2830)],
 [Vector2(460,-2830),Vector2(820,-3110),Vector2(970,-3195),Vector2(1100,-3220),Vector2(1190,-3260),Vector2(1290,-3345),Vector2(1380,-3460),Vector2(1515,-3560),Vector2(2150,-4010)],
 Pass.SPUR,
 [Vector2(460,-2830),Vector2(496,-2710),Vector2(675,-2640),Vector2(1210,-2560),Vector2(1680,-2250),Vector2(2310,-2060),
  Vector2(2910,-2190),Vector2(3400,-2440),PORT,Vector2(3920,-2560),Vector2(4100,-2820),
  CITADEL+CitadelStreets.APPROACH+Vector2(-22.,0.),CITADEL+CitadelStreets.APPROACH]
]
var elevations:=PackedFloat32Array()
var depths:Image
var surface:Image
var chart:ImageTexture
var terrain_material:Material
var tiles={}
var tile_focus:=Vector2i(-1,-1)
var pending:Array[Vector2i]=[]

func prepare():
 add_child(district)
 district.prepare(ORIGIN+Vector2(Pass.GRID)*CELL)
 add_child(network)
 network.prepare()
 routes=FRONTIER_ROADS+network.routes
 elevations=FileAccess.get_file_as_bytes("res://island.f32").to_float32_array()
 erosion=FileAccess.get_file_as_bytes("res://erosion.f32").to_float32_array()
 var water=PackedByteArray()
 water.resize(elevations.size())
 var paper=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGB8)
 for row in SIZE.y:
  for col in SIZE.x:
   var i=row*SIZE.x+col
   var uv=Vector2i(col,row)-Pass.GRID
   var y=district.field.get_pixelv(uv*4).r if Rect2i(0,0,41,41).has_point(uv) else elevations[i]
   elevations[i]=y
   water[i]=roundi(clampf((y+8.)*.1,0.,1.)*255.)
   var pixel=Color("123447").lerp(Color("34767e"),smoothstep(-28.,0.,y))
   if y>=0.:
    pixel=Color("a6aa79").lerp(Color("45674d"),smoothstep(0.,29.,y))
    pixel=pixel.lerp(Color("887c65"),smoothstep(69.,365.,y))
    if col>0:
     pixel*=clampf(1.+(elevations[i-1]-y)*.017,.62,1.24)
   paper.set_pixel(col,row,pixel)
 depths=Image.create_from_data(SIZE.x,SIZE.y,false,Image.FORMAT_R8,water)
 surface=Image.create_from_data(SIZE.x,SIZE.y,false,Image.FORMAT_RF,elevations.to_byte_array())

 chart=ImageTexture.create_from_image(paper)

static func profile(p:Vector2,noise:FastNoiseLite) -> float:
 # The central landmass includes a low south cape and a large eastern harbor.
 var coast=Terrain.coast_distance(p,Vector2(-180,-3250),Vector2(4650,3070))
 coast=maxf(coast,Terrain.coast_distance(p,Vector2(-2770,-2360),Vector2(2080,1610)))
 coast=maxf(coast,Terrain.coast_distance(p,Vector2(3350,-2770),Vector2(1470,1510)))
 coast=maxf(coast,Terrain.coast_distance(p,Vector2(-186,-396),Vector2(126,217)))
 coast=minf(coast,-Terrain.coast_distance(p,Vector2(4710,-2080),Vector2(1120,390)))
 coast=minf(coast,-Terrain.coast_distance(p,Vector2(-2890,-6350),Vector2(1170,720)))
 coast=minf(coast,-Terrain.coast_distance(p,Vector2(-4020,-830),Vector2(1230,680)))
 var broad=noise.get_noise_2dv(p*.42)
 var rough=noise.get_noise_2dv(p)
 coast+=broad*138.+rough*61.
 var bank=smoothstep(-112.,145.,coast)
 var land=-25.+bank*50.
 var inland=smoothstep(70.,430.,coast)
 var ridge_mask=1.-smoothstep(.18,1.1,((p-Vector2(810,-3430))/Vector2(2670,1740)).length())
 var ridges=pow(maxf(.04,1.-absf(noise.get_noise_2dv(p*.63))*1.8),2.4)*145.
 var summits=240.*(1.-smoothstep(.05,1.,((p-Vector2(2130,-4270))/Vector2(940,780)).length()))
 var valley=1.-smoothstep(.055,.32,absf(p.x+1370.+sin(p.y*.004)*136.)/330.)
 var gorge=valley*(1.-smoothstep(160.,740.,absf(p.y+1620.)))*64.
 land+=inland*(rough*25.+broad*46.+ridge_mask*ridges+summits-gorge)
 # Keep the south strait open except for the wetland causeway at its west end.
 if p.y>-460.:
  var connection=1.-smoothstep(18.,78.,absf(p.x+185.))
  var join=connection*(1.-smoothstep(-217.,-180.,p.y))
  var open_strait=1.-smoothstep(-460.,-320.,p.y)
  var cape=lerpf(-25.,maxf(3.,land),join)
  land=maxf(lerpf(-25.,land,open_strait),cape)
 # Keep the wharf on a dry shelf while the harbor basin opens eastward.
 var basin=Terrain.coast_distance(p,PORT+Vector2(222.,114.),Vector2(166.,131.))
 basin=maxf(basin,Terrain.coast_distance(p,PORT+Vector2(485.,142.),Vector2(305.,196.)))
 if basin>-40.: land=lerpf(land,minf(land,-15.),smoothstep(-40.,12.,basin))
 var harbor=smoothstep(.08,.96,1.-((p-PORT)/Vector2(420,280)).length())*smoothstep(.3,4.,land)
 var city=smoothstep(.12,.96,1.-((p-CITADEL)/Vector2(410,340)).length())
 return lerpf(lerpf(land,3.8,harbor),15.,city)

static func contains_detail(p:Vector2) -> bool:
 return p.x>=DETAIL_MIN.x and p.y>=DETAIL_MIN.y and p.x<=DETAIL_MAX.x and p.y<=DETAIL_MAX.y

func pass_roof(p:Vector2) -> float:
 return district.clearance(p)

func height_at(p:Vector2) -> float:
 if Rect2(district.origin,Vector2.ONE*798.).has_point(p):
  return sample_height(district.field,(p-district.origin)/Pass.STEP)
 return sample_height(surface,(p-ORIGIN)/CELL)

static func sample_height(image:Image,coord:Vector2) -> float:
 var sample=coord.clamp(Vector2.ZERO,Vector2(image.get_size()-Vector2i(2,2))+Vector2.ONE*.999)
 var i=Vector2i(sample.floor())
 var uv=sample-Vector2(i)
 var nw=image.get_pixelv(i).r
 var se=image.get_pixelv(i+Vector2i.ONE).r
 if uv.x>=uv.y:
  return nw+uv.x*(image.get_pixelv(i+Vector2i.RIGHT).r-nw)+uv.y*(se-image.get_pixelv(i+Vector2i.RIGHT).r)
 var sw=image.get_pixelv(i+Vector2i.DOWN).r
 return nw+uv.y*(sw-nw)+uv.x*(se-sw)

func blend_detail(p:Vector2,detail:float) -> float:
 var edge=minf(minf(p.x-DETAIL_MIN.x,DETAIL_MAX.x-p.x),minf(p.y-DETAIL_MIN.y,DETAIL_MAX.y-p.y))
 # Apply the fine volcanic residual away from the waterline and pad elevations.
 var pixel=Vector2i((p-DETAIL_MIN)/(DETAIL_MAX-DETAIL_MIN)*Vector2(SIZE-Vector2i.ONE))
 detail+=erosion[pixel.y*SIZE.x+pixel.x]*smoothstep(.92,2.8,detail)*.88
 if edge>=24.: return detail
 if p.y<-169.:
  var bridge=(1.-smoothstep(15.,43.,absf(p.x+185.)))*(1.-smoothstep(-192.,-169.,p.y))
  detail=maxf(detail,lerpf(-6.,3.,bridge))
 return lerpf(height_at(p),detail,smoothstep(0.,24.,edge))

func refresh(point:Vector3,budget:int=2):
 var grid=(Vector2(point.x,point.z)-ORIGIN)/(CELL*TILE)
 var focus=Vector2i(grid.floor())
 district.visible=Rect2(district.origin,Vector2.ONE*798.).grow(1500.).has_point(Vector2(point.x,point.z))
 if focus!=tile_focus:
  tile_focus=focus
  pending.clear()
  for key:Vector2i in tiles.keys():
   var offset=(key-focus).abs()
   if maxi(offset.x,offset.y)>RADIUS:
    tiles[key].queue_free()
    tiles.erase(key)
  for radius in range(RADIUS+1):
   for z in range(-radius,radius+1):
    for x in range(-radius,radius+1):
     if maxi(absi(x),absi(z))!=radius: continue
     var key=focus+Vector2i(x,z)
     var start=key*TILE
     if start.x<0 or start.y<0 or start.x>=SIZE.x-1 or start.y>=SIZE.y-1 or tiles.has(key): continue
     if not Rect2i(16,8,2,2).has_point(key): pending.append(key)
 for i in mini(budget,pending.size()):
  var key=pending.pop_front()
  var mesh=Terrain.make_tile(terrain_material,elevations,SIZE,ORIGIN,key*TILE,TILE,CELL,DETAIL_CELLS)
  if mesh==null: continue
  add_child(mesh)
  tiles[key]=mesh
  mesh.create_trimesh_collision()
  network.grove(mesh,self,key*TILE)


func build_roads(meadow=null):
 district.add_landscape(terrain_material)
 build_gorge_woodland(district,Pass.YARD,Pass.YARD,true)
 var gravel=StandardMaterial3D.new()
 gravel.albedo_color=Color("8c785b")
 gravel.roughness=.96
 gravel.cull_mode=BaseMaterial3D.CULL_DISABLED
 for route in routes:
  var local_road=route not in FRONTIER_ROADS
  var joins_citadel=route.back()==CITADEL+CitadelStreets.APPROACH
  var curve=Curve2D.new()
  for i in route.size():
   var tangent:Vector2=(route[mini(i+1,route.size()-1)]-route[maxi(i-1,0)])/6.
   if route==Pass.SPUR or route.size()==2: tangent=Vector2.ZERO
   curve.add_point(route[i],-tangent,tangent)
  curve.bake_interval=4. if local_road else 2.
  var points=curve.get_baked_points()
  if meadow: meadow.reserve(points,4.2)
  var tool=SurfaceTool.new()
  tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  var previous_wet=true
  for i in points.size():
   var p=points[i]
   var lift=lerpf(.14,.42,smoothstep(0.,18.,p.distance_to(route.back()))) if joins_citadel else .42
   var side=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized().orthogonal()*3.1
   if local_road:
    side*=.84
    lift=.29
   var wet=false
   for edge in [p-side,p,p+side]:
    var height=height_at(edge)
    if route==Pass.SPUR and absf(p.y+3330.)<.05 and absf(p.x-1145.)<27.: height=35.
    wet=wet or height<.35
    tool.add_vertex(Vector3(edge.x,height+lift,edge.y))
   if i>0 and not previous_wet and not wet:
    var j=i*3
    for strip in 2:
     var k=j+strip
     for index in [k-3,k,k+1,k-3,k+1,k-2]:
      tool.add_index(index)
   previous_wet=wet
  tool.generate_normals()
  var road=MeshInstance3D.new()
  road.mesh=tool.commit()
  road.material_override=gravel
  road.visibility_range_end=1550. if local_road else 0.
  road.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(road)

func build_gorge_woodland(parent:Node3D,station:Vector2,landing:Vector2,highlands:bool=false):
 var rng=RandomNumberGenerator.new()
 rng.seed=28467
 var coverage=FastNoiseLite.new()
 coverage.seed=1973
 coverage.frequency=.014 if highlands else .034
 var canopy=SphereMesh.new()
 canopy.radial_segments=8
 canopy.rings=4
 var trunk=CylinderMesh.new()
 trunk.height=1.
 trunk.radial_segments=6
 trunk.top_radius=.33
 trunk.bottom_radius=.5
 var bark=StandardMaterial3D.new()
 bark.albedo_color=Color("51463a")
 bark.roughness=.97
 var deep=StandardMaterial3D.new()
 deep.albedo_color=Color("385a3f")
 deep.roughness=.88
 var exposed=StandardMaterial3D.new()
 exposed.albedo_color=Color("617f4e")
 exposed.roughness=.92
 var corners=[Vector2(-1730,-1550),Vector2(-1600,-1560),Vector2(-1730,-1430),Vector2(-1600,-1430)]
 if highlands:
  corners.clear()
  for i in 4:
   for j in 4: corners.append(Vector2(965,-3550)+Vector2(i,j)*122.)
 if highlands:
  deep.albedo_color=Color("313f2a")
  exposed.albedo_color=Color("52623b")
 var route=FRONTIER_ROADS[1 if highlands else 0]
 for corner in corners:
  var stems:Array[Transform3D]=[]
  var inner:Array[Transform3D]=[]
  var bright:Array[Transform3D]=[]
  var samples=17 if highlands else 11
  for row in samples:
   for col in samples:
    var p:Vector2=corner+Vector2(col,row)*11.+Vector2(rng.randf_range(-3.5,3.5),rng.randf_range(-3.5,3.5))
    if p.distance_squared_to(station)<23.*23. or p.distance_squared_to(landing)<12.*12.: continue
    if highlands:
     p=corner+Vector2(rng.randf()*122.,rng.randf()*122.)
     var edge=maxf(absf(p.x-1209.),absf(p.y+3306.))
     if coverage.get_noise_2dv(p)<.07+smoothstep(168.,245.,edge)*.58: continue
    if highlands and Rect2(1055,-3350,180,153).has_point(p): continue
    var y=height_at(p)
    var slope=maxf(absf(height_at(p+Vector2(3.,0.))-y),absf(height_at(p+Vector2(0.,3.))-y))
    if y<1. or slope>1.58 or coverage.get_noise_2dv(p)<-.23: continue
    var by_road=false
    for i in range(1,route.size()):
     if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,route[i-1],route[i]))<43.:
      by_road=true
      break
    if by_road: continue
    var base=Vector3(p.x,y-.12,p.y)
    var height=rng.randf_range(2.8,6.8)
    var radius=rng.randf_range(1.85,3.48)
    if highlands: radius*=1.38
    var crown=base+Vector3.UP*height
    stems.append(Transform3D(Basis.from_scale(Vector3(.31,height,.31)),base+Vector3.UP*height*.5))
    for lobe in 3:
     var angle=float(lobe)*TAU/3.+rng.randf_range(-.55,.55)
     var offset=Vector3(cos(angle),rng.randf_range(.25,.83),sin(angle))*radius*.34
     var leaf=Transform3D(Basis.from_scale(Vector3(radius*1.32,radius*.77,radius*1.34)),crown+offset)
     if lobe==0: bright.append(leaf)
     else: inner.append(leaf)
  if stems.is_empty(): continue
  Terrain.draw_woodland_batch(parent,trunk,bark,stems)
  Terrain.draw_woodland_batch(parent,canopy,deep,inner)
  Terrain.draw_woodland_batch(parent,canopy,exposed,bright)
