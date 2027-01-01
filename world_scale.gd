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
var beaches=preload("res://beaches.gd").new()
var gorge=preload("res://gorge.gd").new()
var routes=[]
var erosion:PackedFloat32Array
const FRONTIER_ROADS=[
 [Vector2(-185,-214),Vector2(-189,-410),Vector2(-426,-720),Vector2(-865,-1010),
  Vector2(-1220,-1290),Vector2(-1440,-1368),Vector2(-1595,-1424),Vector2(-1712,-1540),Vector2(-1830,-1710),Vector2(-1810,-2120),
  Vector2(-1450,-2510),Vector2(-1070,-2760),Vector2(-580,-2910),Vector2(-40,-2960),Vector2(320,-2895),Vector2(470,-2876)],
 [Vector2(470,-2876),Vector2(610,-2952),Vector2(820,-3110),Vector2(970,-3195),Vector2(1100,-3220),Vector2(1190,-3260),Vector2(1290,-3345),Vector2(1380,-3460),Vector2(1472,-3499),Vector2(1616,-3597),Vector2(1758,-3690),Vector2(1907,-3795),Vector2(2118,-3986)],
 Pass.SPUR,
 [Vector2(470,-2876),Vector2(485,-2848),Vector2(488,-2812),Vector2(492,-2764),Vector2(530,-2696),Vector2(675,-2640),Vector2(1210,-2560),Vector2(1680,-2250),Vector2(2310,-2060),
  Vector2(2910,-2190),Vector2(3400,-2440),Vector2(3580,-2468),Vector2(3700,-2473),Vector2(3800,-2482),Vector2(3920,-2560),Vector2(4100,-2820),
  CITADEL+CitadelStreets.APPROACH+Vector2(-82.,78.),CITADEL+CitadelStreets.APPROACH+Vector2(-40.,8.),CITADEL+CitadelStreets.APPROACH]
]
var elevations:=PackedFloat32Array()
var depths:Image
var surface:Image
var terrain_material:Material
var tiles={}
var tile_focus:=Vector2i(-1,-1)
var pending:Array[Vector2i]=[]
var distance_material:ShaderMaterial
var shelf:Node3D             # The detailed islands at the start.
var distance:Node3D
var standing=Image.create(32,32,false,Image.FORMAT_R8)   # Tiles with fine ground.
var standing_texture:ImageTexture

func prepare():
 add_child(district)
 district.prepare(ORIGIN+Vector2(Pass.GRID)*CELL)
 add_child(network)
 network.prepare()
 routes=FRONTIER_ROADS+network.routes
 elevations=FileAccess.get_file_as_bytes("res://island.f32").to_float32_array()
 erosion=FileAccess.get_file_as_bytes("res://erosion.f32").to_float32_array()
 for row in 41:
  for col in 41:
   var k=(row+Pass.GRID.y)*SIZE.x+col+Pass.GRID.x
   elevations[k]=district.field.get_pixelv(Vector2i(col,row)*4).r
 add_child(beaches)
 beaches.setup()
 beaches.carve(self)
 add_child(gorge)
 gorge.carve(self)
 var water=PackedByteArray()
 water.resize(elevations.size())
 for row in SIZE.y:
  for col in SIZE.x:
   var i=row*SIZE.x+col
   water[i]=roundi(clampf((elevations[i]+8.)*.1,0.,1.)*255.)
 depths=Image.create_from_data(SIZE.x,SIZE.y,false,Image.FORMAT_R8,water)
 surface=Image.create_from_data(SIZE.x,SIZE.y,false,Image.FORMAT_RF,elevations.to_byte_array())

# Half the width of a road, by its place in the list of routes.
func width(i:int) -> float:
 if i<FRONTIER_ROADS.size(): return 3.1
 return 2.6 if i<FRONTIER_ROADS.size()+network.streets else 2.3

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
 var grid=(p-ORIGIN)/CELL
 var cell=Vector2i(grid.floor())
 if beaches.cells.has(cell): return beaches.height(self,p,cell)
 if gorge.square.has_point(cell): return gorge.height(self,p)
 return sample_height(surface,grid)

# Is there sea, a lake or a river this close? Looks at every third height.
func water_within(p:Vector2,reach:float) -> bool:
 var c=Vector2i(((p-ORIGIN)/CELL).round())
 var n=ceili(reach/CELL/3.)
 for j in range(-n,n+1):
  for i in range(-n,n+1):
   var k=c+Vector2i(i,j)*3
   if k.x<0 or k.y<0 or k.x>=SIZE.x or k.y>=SIZE.y: return true
   if i*i+j*j<=n*n and elevations[k.y*SIZE.x+k.x]<.3: return true
 return false

# The same, from the numbers the image is made of.
func grid_height(grid:Vector2) -> float:
 var i=Vector2i(grid.floor()).clamp(Vector2i.ZERO,SIZE-Vector2i(2,2))
 var uv=grid-Vector2(i)
 var k=i.y*SIZE.x+i.x
 if uv.x>=uv.y: return elevations[k]+uv.x*(elevations[k+1]-elevations[k])+uv.y*(elevations[k+SIZE.x+1]-elevations[k+1])
 return elevations[k]+uv.y*(elevations[k+SIZE.x]-elevations[k])+uv.x*(elevations[k+SIZE.x+1]-elevations[k+SIZE.x])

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

# The rest of the island, in less detail. Each tile folds away while its fine ground stands.
func add_distance(ground:ShaderMaterial,forest):
 distance_material=ground.duplicate()
 distance_material.set_shader_parameter("distant",true)
 standing_texture=ImageTexture.create_from_image(standing)
 distance_material.set_shader_parameter("standing",standing_texture)
 forest.bind_ground(distance_material)
 distance=Node3D.new()
 if ResourceLoader.exists("res://land/distant.scn"): distance=load("res://land/distant.scn").instantiate()
 for mesh in distance.get_children():
  mesh.material_override=distance_material
  mesh.layers=2
 add_child(distance)

func mark_standing():
 standing.fill(Color.BLACK)
 for key in tiles: standing.set_pixelv(key,Color.WHITE)
 if district.visible: for z in 2: for x in 2: standing.set_pixel(16+x,8+z,Color.WHITE)
 if shelf.visible: standing.set_pixel(31,31,Color.WHITE)
 standing_texture.update(standing)

# Squares of a tile that finer ground replaces.
func coverings(key:Vector2i) -> Array[Rect2i]:
 var list:Array[Rect2i]=[DETAIL_CELLS]
 for square in beaches.covers+[gorge.square]: if square.intersects(Rect2i(key*TILE,Vector2i.ONE*TILE)): list.append(square)
 return list

func refresh(point:Vector3,budget:int=2):
 var grid=(Vector2(point.x,point.z)-ORIGIN)/(CELL*TILE)
 var focus=Vector2i(grid.floor())
 var changed=false
 var pass_near=Rect2(district.origin,Vector2.ONE*798.).grow(1500.).has_point(Vector2(point.x,point.z))
 if district.visible!=pass_near:
  district.visible=pass_near
  changed=true
 var shelf_near=Rect2(DETAIL_MIN,DETAIL_MAX-DETAIL_MIN).grow(1100.).has_point(Vector2(point.x,point.z))
 if shelf!=null and shelf.visible!=shelf_near:
  shelf.visible=shelf_near
  changed=true
 if focus!=tile_focus:
  tile_focus=focus
  pending.clear()
  for key:Vector2i in tiles.keys():
   var offset=(key-focus).abs()
   if maxi(offset.x,offset.y)>RADIUS:
    tiles[key].queue_free()
    tiles.erase(key)
    changed=true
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
  var mesh=Terrain.make_tile(terrain_material,elevations,SIZE,ORIGIN,key*TILE,TILE,CELL,coverings(key))
  if mesh==null: continue
  add_child(mesh)
  tiles[key]=mesh
  mesh.create_trimesh_collision()
  changed=true
 if changed and standing_texture!=null: mark_standing()
