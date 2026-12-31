extends Node3D

const WorldZones = preload("res://world_zones.gd")
const Terrain=preload("res://mainland.gd")
const FullWorld=preload("res://world_scale.gd")
const MAP_CENTER = Vector2(-100,-54)
const MAP_SPAN = Vector2(364,324)
const RECORDER_OFFSET = Vector2(-5.,2.4)
const RECOVERY_SECONDS = 2.
const MISTFALL_PICKUP = Vector2(-1508.,-1476.)
const MISTFALL_UNLOAD_SECONDS = 1.4
const IRONCLAD_STAGING = Vector2(574.,-2806.)
const SlingLoad=preload("res://sling_load.gd")
const HarborLaunch=preload("res://harbor_launch.gd")
const CitadelDistrict=preload("res://citadel_district.gd")
const CoastalWeather=preload("res://coastal_weather.gd")
const CLOUDSPIRE_OFFSETS=[Vector2(-168.,59.),Vector2(-58.,-87.),Vector2(128.,-146.)]
const CLOUDSPIRE_TERMINAL_TIME=1.5
const LANDMARK_OFFSETS = [Vector3(-1.4,0,-7.1),Vector3(6.9,0,-3.4),Vector3(.4,0,-7.2)]
const HOME = WorldZones.POSITIONS[0]
const HQ_OPERATIONS_OFFSET=Vector2(5.5,3.6)
const SURVEY_HANDOVER_SECONDS=1.65
const SITES = [WorldZones.POSITIONS[1],WorldZones.POSITIONS[2],WorldZones.POSITIONS[3]]
var world_zones=WorldZones.new()
var trial=preload("res://blueprint_run.gd").new()
var hangar=preload("res://hangar.gd").new()
var hostiles=preload("res://hostiles.gd").new()
var checkpoint_path="user://kestrel-checkpoint.json"
var sortie_complete=false
var survey_hold=0.
var recovery_hold=0.
var recovery_notice=0.
var mistfall_crew:Node3D
var mistfall_carrying=false
var mistfall_hold=0.
var mistfall_notice=0.
var supply=SlingLoad.new()
var cloudspire_gates:Array[MeshInstance3D]=[]
var cloudspire_lamps:Array[MeshInstance3D]=[]
var cloudspire_hold=0.
var cloudspire_notice=0.
var cloudspire_station:Vector3
var harbor_launch=HarborLaunch.new()
var port_notice=0.
var port_moving=false
var citadel=CitadelDistrict.new()
var citadel_hold=0.
var citadel_notice=0.
var survey_handover_hold=0.
var hq_operations_lamp:MeshInstance3D
var mist_material:ShaderMaterial
var weather=CoastalWeather.new()
var recorder:Node3D
var recovery_cable:MeshInstance3D
var active_service=-1
var map_selection=0
var regional_chart=true
var district_chart=false
var chart_zoom=1.
var chart_pan=Vector2.ZERO
var chart_cursor=Vector2.ZERO
var chart_touch=-1
var chart_touch_start=Vector2.ZERO
var chart_dragged=false
var forest=preload("res://flora/island_forest.gd").new()
var roads=preload("res://roads.gd").new()
var meadow=preload("res://flora/meadow.gd").new()
var full_world=FullWorld.new()
var suppress_map_confirm=false
const GOLD = Color("ffbc59")
const BLUE = Color("75f9ed")
const RED = Color("ff6549")
const PIN = Color("eba3fb")
const MAIN_ROTOR_SPEED = 24.
const TAIL_ROTOR_SPEED = 32.
const ROTOR_SHUTTER_SECONDS = 1. / 42.
enum CameraMode { TACTICAL, CHASE, NOSE }
const CAMERA_NAMES=["TACTICAL","CHASE","NOSE"]
const WEAR = preload("res://wear.png")
const RELIEF = preload("res://relief.png")
var craft = Node3D.new()
var rotor = Node3D.new()
var tail = Node3D.new()
var cam = Camera3D.new()
var camera_mode:int=CameraMode.TACTICAL
var camera_heading=0.
var camera_settings_path="user://flight-view.cfg"
var reflected = Camera3D.new()
var mirror = SubViewport.new()
var hud = Control.new()
var noise = FastNoiseLite.new()
const Scenery=preload("res://scenery.gd")
var sea_material
var sea=MeshInstance3D.new()
var leaves
var sun_vector=Vector3.UP
var contact=preload("res://contact.gd").new()
var atmosphere=preload("res://atmosphere.gd").new()
var heat_haze=preload("res://heat_haze.gd").new()
var elevation=Image.create(WorldZones.GRID_SIZE.x,WorldZones.GRID_SIZE.y,false,Image.FORMAT_R8)
var terrain_surface:Image
var chart_terrain:ImageTexture
var surfaces = {}
var guns = []
var survivors = []
var starter_landmarks:Array[Node3D]=[]
var shots = []
const Motion=preload("res://flight_motion.gd")
var motion=Motion.new()
var speed = Vector3.ZERO
var fuel = 100.
var hp = 100.
var rockets = 8
var stage = 0
var winch = 0.
var timer = 0.
var cooldown = 0.
var reload_time = 0.
var state = "TIDEHAWK"
var release_history:Array=[]
var changelog_open=false
var changelog_page=0
var fingers = {}
var stick = Vector2.ZERO
var weapons=preload("res://ordnance.gd").new()
var rocket_held=false
var cannon_held=false
var trigger_buffer=0.
var rocket_buffer=0.
var free_rocket=false
var aim_point=Vector3.ZERO
var locked=false
var held_target=null
var engine = AudioStreamPlayer.new()
var hit = 0.
var pad = -1
var preferences=preload("res://flight_settings.gd").new()
var sun:DirectionalLight3D
var environment:Environment
var right_stick=Vector2.ZERO
var altitude_trim=0.
enum TouchRole {MOVE,LOOK,GUN,ROCKET}

func material(code,light=false):
 var key = str(code)+str(light)
 if surfaces.has(key): return surfaces[key]
 var m = StandardMaterial3D.new()
 m.albedo_color = Color(code)
 m.roughness = .85
 m.metallic = .32
 m.roughness_texture = WEAR
 m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
 m.ao_enabled = true
 m.ao_texture = WEAR
 m.normal_enabled = true
 m.normal_texture = RELIEF
 m.normal_scale = .22
 m.rim_enabled = true
 m.rim = .29
 if light:
  m.emission_enabled = true
  m.emission = Color(code)
  m.emission_energy_multiplier = 4.
 if code=="183544":
  m.metallic=.78
  m.roughness=.16
  m.normal_scale=.025
 if code=="678339":
  surfaces[key]=shader(preload("res://foliage.gdshader"))
  return surfaces[key]
 surfaces[key]=m
 return m

func part(parent,p,s,c,type=0,glow=false):
 var node=MeshInstance3D.new()
 var mesh
 if type==1:
  mesh=SphereMesh.new()
  mesh.radial_segments=16
  mesh.rings=8
 elif type==2:
  mesh=CylinderMesh.new()
  mesh.height=1.
  mesh.top_radius=.5
  mesh.bottom_radius=.5
  mesh.radial_segments=16
 else: mesh=BoxMesh.new()
 node.mesh=mesh
 node.material_override=material(c,glow)
 parent.add_child(node)
 node.position=p
 node.scale=s
 return node

func shader(resource):
 var m=ShaderMaterial.new()
 m.shader=resource
 m.set_shader_parameter("wear",WEAR)
 m.set_shader_parameter("swell",preload("res://swell.png"))
 m.set_shader_parameter("to_sun",sun_vector)
 m.set_shader_parameter("relief",RELIEF)
 return m

func height(x,z):
 var p=Vector2(x,z)
 if not FullWorld.contains_detail(p): return full_world.height_at(p)
 if terrain_surface: return FullWorld.sample_height(terrain_surface,p/Terrain.CELL+Vector2(WorldZones.GRID_ORIGIN))
 var h=-6.
 var coast=noise.get_noise_2d(x*1.34+12,z*1.34)*4.7
 for center in SITES+[HOME]:
  var d=Vector2(x-center.x,z-center.z).length()
  var radius=d+coast*smoothstep(4.5,10.,d)
  h=max(h,1.22-2.6*smoothstep(5.,14.,radius)-4.6*smoothstep(11.,24.,radius))
 if x<-30.:
  h=maxf(h,Terrain.height_at(Vector2(x,z),noise,coast))
 var n=noise.get_noise_2d(x,z)
 var ridge=SITES[2]+LANDMARK_OFFSETS[2]
 var spine=Vector2((x-ridge.x)*.65,z-ridge.z).length()
 h+=1.47*(1.-smoothstep(.65,3.3,spine))
 h+=lerpf(1.2,.14,smoothstep(.9,1.45,h))*n+.12*noise.get_noise_2d(x*7,z*7)
 return full_world.blend_detail(p,h)

func terrain():
 noise.frequency=.105
 add_child(full_world)
 full_world.prepare()
 var size=WorldZones.GRID_SIZE
 var origin=WorldZones.GRID_ORIGIN
 var values=PackedFloat32Array()
 values.resize(size.x*size.y)
 var encoded=PackedByteArray()
 encoded.resize(values.size())
 for row in size.y:
  var z=(row-origin.y)*Terrain.CELL
  for col in size.x:
   var index=row*size.x+col
   var y=height((col-origin.x)*Terrain.CELL,z)
   values[index]=y
 add_child(roads)
 roads.grade(values)
 for i in values.size(): encoded[i]=roundi(clampf((values[i]+8.)*.1,0.,1.)*255.)
 elevation=Image.create_from_data(size.x,size.y,false,Image.FORMAT_R8,encoded)
 terrain_surface=Image.create_from_data(size.x,size.y,false,Image.FORMAT_RF,values.to_byte_array())
 terrain_surface.convert(Image.FORMAT_RH)
 chart_terrain=ImageTexture.create_from_image(Terrain.chart(values,size))
 var ground=shader(preload("res://land.gdshader"))
 forest.bind_ground(ground)
 ground.set_shader_parameter("shore_height",preload("res://scans/shore_height.png"))
 Scenery.maps(ground,"sand","coast_sand_02")
 Scenery.maps(ground,"grass","aerial_grass_rock")
 Scenery.maps(ground,"rock","coast_land_rocks_01")
 Terrain.build_meshes(self,ground,values,size,origin)
 full_world.terrain_material=FullWorld.Pass.basalt(ground)
 forest.bind_ground(full_world.terrain_material)
 full_world.refresh(HOME,25)
 full_world.district.add_landscape(full_world.terrain_material)
 var stone=Scenery.pbr("coast_land_rocks_01")
 stone.uv1_triplanar=true
 stone.uv1_world_triplanar=true
 stone.uv1_scale=Vector3.ONE*.43
 stone.albedo_color=Color("bec7cc")
 var shapes=[]
 for i in 8: shapes.append(Scenery.boulder(81+i))
 var concrete=shader(preload("res://pad.gdshader"))
 Scenery.maps(concrete,"slab","hangar_concrete_floor")
 leaves=shader(preload("res://foliage.gdshader"))
 # Skip the old three procedural crowns without shifting the seeded rock layout.
 for sample in 3*15*43: randf_range(0.,1.)

 var red_cargo=shader(preload("res://cargo_subcraft.gdshader"))
 red_cargo.set_shader_parameter("baked_color",preload("res://materials/subcraft/color.png"))
 red_cargo.set_shader_parameter("baked_normal",preload("res://materials/subcraft/normal.png"))
 red_cargo.set_shader_parameter("baked_orm",preload("res://materials/subcraft/orm.png"))
 var cargo_materials=[red_cargo]
 for paint in ["395463","997849"]:
  var cargo=shader(preload("res://cargo.gdshader"))
  cargo.set_shader_parameter("paint",Color(paint))
  cargo_materials.append(cargo)
 var rib_mesh=BoxMesh.new()
 var beacon_mesh=CylinderMesh.new()
 beacon_mesh.height=1.
 beacon_mesh.radial_segments=16
 # Keep batches local so the camera and reflection pass can cull each island.
 for center in SITES+[HOME]:
  var rocks={}
  var site=SITES.find(center)
  var landmark=center+LANDMARK_OFFSETS[site] if site>=0 else center
  for i in 12:
   var axis=Vector3.RIGHT.rotated(Vector3.UP,randf()*TAU)
   var anchor=center+axis*randf_range(6.,10.5)
   if anchor.z-center.z>3 and abs(anchor.x-center.x)<4: continue
   for j in 5:
    var p=anchor+Vector3(randf_range(-1.,1.),0,randf_range(-1.,1.))
    if site<0 and Vector2(p.x-center.x,p.z-center.z).distance_to(HQ_OPERATIONS_OFFSET)<2.5: continue
    if site>=0 and p.distance_to(landmark)<2.45: continue
    p.y=height(p.x,p.z)-.08
    var r=randf_range(1.,2.9) if j==0 else randf_range(.21,1.27)
    var shape=shapes.pick_random()
    if not rocks.has(shape):
     var instances:Array[Transform3D]=[]
     rocks[shape]=instances
    contact.stamp(p,Vector2.ONE*r*.32,.27+r*.28,.58)
    var rotation_angles=Vector3(randf()*.32,randf()*6,randf()*.28)
    var axes=Basis.from_euler(rotation_angles).scaled_local(Vector3(r,r*.94,r*1.43))
    rocks[shape].append(Transform3D(axes,p))
  for shape in rocks:
   Scenery.batch_instances(self,shape,stone,rocks[shape])
  for i in 10:
   var axis=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/10.+randf()*.33)
   var p=center+axis*randf_range(5.1,7.8)
   if p.z-center.z>3 and abs(p.x-center.x)<4: continue
   if site<0 and Vector2(p.x-center.x,p.z-center.z).distance_to(HQ_OPERATIONS_OFFSET)<2.8: continue
   if site>=0 and p.distance_to(landmark)<2.65: continue
   p.y=height(p.x,p.z)-.18
   if p.y<.12: continue
   contact.stamp(p,Vector2.ONE*.17,.72,.56)
   var trunk=randf_range(2.4,4.55)
   # Preserve the procedural sequence for landmarks and combat.
   randf()
   randi()
   var yaw=randf()*TAU
   var spread=randf_range(.72,1.12)*.48
   forest.anchor(p,forest.PALM,Vector3(spread,trunk*.122,spread),yaw)
  var base=center+Vector3.UP*1.19
  contact.stamp(base,Vector2.ONE*2.95,.76,.62)
  var pad_mesh=part(self,base,Vector3(6,.54,6),"404644",2)
  pad_mesh.mesh.radial_segments=64
  pad_mesh.material_override=concrete
  var lights:Array[Transform3D]=[]
  for j in 8:
   var beacon=base+Vector3.UP*.3+Vector3.RIGHT.rotated(Vector3.UP,j*PI/4.)*2.68
   lights.append(Transform3D(Basis.from_scale(Vector3(.105,.064,.105)),beacon))
  Scenery.batch_instances(self,beacon_mesh,material("ffe1a2",true),lights)
  base.y=1.37
  if site>=0:
   landmark.y=maxf(.04,height(landmark.x,landmark.z))
   starter_landmarks.append(build_starter_landmark(site,landmark))
   var group=Node3D.new()
   add_child(group)
   group.position=base
   survivors.append(group)
   for i in [-1,1]:
    part(group,Vector3(i*.55,.68,0),Vector3(.38,1,.32),"ff782d")
    part(group,Vector3(i*.55,1.31,0),Vector3.ONE*.36,"ffcb62",1,true)
   for i in [-1,1]:
    var gun=Node3D.new()
    add_child(gun)
    gun.position=center+Vector3(4*i,1.45,-1)
    contact.stamp(gun.position,Vector2.ONE*.94,.65,.6)
    guns.append({"node":gun,"id":WorldZones.EMPLACEMENTS[site][0 if i<0 else 1],"hp":6,"pending":0,"delay":randf(),"wreck":null})
    part(gun,Vector3.ZERO,Vector3(2,.72,2),"312e29",2)
    part(gun,Vector3.UP*.64,Vector3(1.35,.88,1.65),"904532")
    part(gun,Vector3(0,.89,-1.12),Vector3(.21,.22,2),"302c29").rotation.x=.31
    part(gun,Vector3(0,1.2,0),Vector3.ONE*.25,"ff3515",1,true)
  for i in 3:
   var q=center+Vector3(-3+i*2,1.56,4)
   var color=["88462d","395463","997849"][i]
   contact.stamp(q,Vector2(.86,1.64),.58,.66,false)
   part(self,q,Vector3(1.8,1.45,3.4),color).material_override=cargo_materials[i]
   var ribs:Array[Transform3D]=[]
   for j in 9:
    ribs.append(Transform3D(Basis.from_scale(Vector3(1.76,.038,.064)),q+Vector3(0,.74,j*.36-1.44)))
   Scenery.batch_instances(self,rib_mesh,material(color),ribs)
 build_hq_operations()
 build_agricultural_scenery(stone,shapes)
 build_wetland_scenery()
 build_frontier_scenery(stone,shapes,red_cargo)
 roads.build(self)
 hangar.build(self)
 trial.build(self)
 add_child(hostiles)
 hostiles.build(self)
 Terrain.build_mangroves(self,terrain_surface,origin,contact,forest)
 ground.set_shader_parameter("contact",ImageTexture.create_from_image(contact.mask))
 ground.set_shader_parameter("contact_origin",contact.ORIGIN)

func surface_point(center:Vector3,offset:Vector2) -> Vector3:
 var point=center+Vector3(offset.x,0,offset.y)
 point.y=height(point.x,point.z)
 return point

func build_hq_operations():
 var station=Node3D.new()
 station.name="HqOperations"
 add_child(station)
 var floor_point=surface_point(HOME,HQ_OPERATIONS_OFFSET)
 contact.stamp(floor_point,Vector2(1.9,1.4),.46,.56)
 part(station,floor_point+Vector3.UP*.075,Vector3(3.65,.31,2.65),"858475")
 part(station,floor_point+Vector3.UP*.91,Vector3(3.10,1.75,2.15),"7e8b85")
 part(station,floor_point+Vector3.UP*1.84,Vector3(3.44,.18,2.61),"5f655d")
 part(station,floor_point+Vector3(0.,1.48,-1.11),Vector3(2.26,.31,.07),"183544")
 part(station,floor_point+Vector3(-.79,.59,-1.11),Vector3(.67,1.10,.09),"344e4a")
 part(station,floor_point+Vector3(.58,1.03,-1.31),Vector3(1.09,.105,.62),"8c7352")
 part(station,floor_point+Vector3(1.29,2.46,.36),Vector3(.087,1.18,.09),"585d54",2)
 part(station,floor_point+Vector3(1.29,2.85,.36),Vector3(.79,.10,.085),"bab29b").rotation.y=.68
 hq_operations_lamp=part(station,floor_point+Vector3(.54,1.11,-1.64),Vector3(.30,.136,.14),"af9878",1,true)

func survey_beacon(site:Node3D,marker:Vector3):
 contact.stamp(marker,Vector2.ONE*1.1,.52,.54)
 part(site,marker+Vector3.UP*.08,Vector3(1.75,.36,1.75),"55564f",2)
 part(site,marker+Vector3.UP*.44,Vector3(.2,.68,.2),"525b56")
 part(site,marker+Vector3.UP*.84,Vector3(.24,.18,.24),"ffbc59",1,true)

func build_agricultural_scenery(stone,shapes:Array):
 for offset in WorldZones.WESTERN_COUNT:
  var center:Vector3=WorldZones.POSITIONS[WorldZones.FIRST_SURVEY+offset]
  var site=Node3D.new()
  site.name=WorldZones.NAMES[WorldZones.FIRST_SURVEY+offset].replace(" ","")
  add_child(site)
  survey_beacon(site,surface_point(center,Vector2.ZERO))
  if offset==1: center=Vector3(-110,0,14) # Retain the original barn and silo frontage.
  match offset:
   0:
    pass # Instanced cane and fencing are built together in road_farms.gd.
   1:
    var barn=surface_point(center,Vector2(-3.7,-3.6))
    contact.stamp(barn,Vector2(2.2,1.8),.65,.59,false)
    part(site,barn+Vector3.UP*.94,Vector3(4.08,1.96,3.19),"853d2e")
    part(site,barn+Vector3(0,.8,1.62),Vector3(1.37,1.58,.12),"42352b")
    for side in [-1,1]:
     part(site,barn+Vector3(0,2.15,side*.78),Vector3(4.42,.14,2.03),"554637").rotation.x=side*.46
    var silo=surface_point(center,Vector2(.07,-4.5))
    contact.stamp(silo,Vector2.ONE*.82,.52,.64)
    part(site,silo+Vector3.UP*1.29,Vector3(1.54,2.57,1.54),"a5a598",2)
    part(site,silo+Vector3.UP*2.58,Vector3(1.57,.68,1.57),"aaa899",1)
   2:
    for outcrop in 9:
     var ledge=Vector2(-7.6+sin(outcrop*2.)*2.,-8.+outcrop*.84)
     var rock=MeshInstance3D.new()
     rock.mesh=shapes[outcrop%shapes.size()]
     rock.material_override=stone
     site.add_child(rock)
     rock.position=surface_point(center,ledge)-Vector3.UP*.15
     rock.rotation.y=float(outcrop)*1.7
     rock.scale=Vector3(1.55,.88,1.34)
     contact.stamp(rock.position,Vector2.ONE*.63,.42,.57)
   3:
    # One continuous strip on the level apron.
    part(site,Vector3(-213.,2.385,24.),Vector3(2.35,.18,14.2),"585752")
    for slab in 11:
     var strip=surface_point(center,Vector2(3.,-7.+slab*1.29))
     contact.stamp(strip,Vector2(1.13,.64),.32,.36,false)
     strip.y=2.32
     if slab%2==0:
      part(site,strip+Vector3.UP*.18,Vector3(.12,.026,.56),"d3be87")
    var shed=surface_point(center,Vector2(-3.9,-4.2))
    contact.stamp(shed,Vector2(1.2,1.4),.46,.56,false)
    part(site,shed+Vector3.UP*.65,Vector3(2.29,1.43,2.73),"74634b")
    part(site,shed+Vector3.UP*1.41,Vector3(2.5,.18,2.96),"553b30").rotation.z=.13
    build_dustbowl_wreck(site,center)

func build_wetland_scenery():
 for rank in range(WorldZones.FIRST_WETLAND,WorldZones.POSITIONS.size()):
  var center:Vector3=WorldZones.POSITIONS[rank]
  var site=Node3D.new()
  site.name=WorldZones.NAMES[rank].replace(" ","")
  add_child(site)
  survey_beacon(site,surface_point(center,Vector2.ZERO))
  match rank-WorldZones.FIRST_WETLAND:
   0:
    var dock_start=center+Vector3(4.,0.,-3.5)
    var dock_end=Vector3(dock_start.x,0.,Terrain.river_z(dock_start.x)+1.8)
    add_wetland_boardwalk(site,dock_start,dock_end,2.1)
    var station=surface_point(center,Vector2(-4.,1.8))
    part(site,station+Vector3.UP*1.06,Vector3(3.45,1.9,2.86),"938668")
    part(site,station+Vector3.UP*2.11,Vector3(3.86,.17,3.29),"646751").rotation.z=-.13
    contact.stamp(station,Vector2(1.7,1.45),.54,.61,false)
   1:
    var deck=Vector3(center.x-9.,0.,center.z-4.)
    add_wetland_boardwalk(site,center+Vector3(-2.1,0.,-.8),deck,1.68)
    var station=Vector3(deck.x,2.38,deck.z)
    part(site,station,Vector3(3.2,.21,2.62),"88734f")
    part(site,station+Vector3.UP*.72,Vector3(2.82,1.09,2.2),"747d69")
    part(site,station+Vector3.UP*1.32,Vector3(3.12,.16,2.55),"47594b")
    for dx in [-1.24,1.24]:
     for dz in [-.94,.94]:
      var footing=station+Vector3(dx,0.,dz)
      var reach=footing.y-height(footing.x,footing.z)+.22
      part(site,footing+Vector3.DOWN*reach*.5,Vector3(.24,reach,.24),"60513e",2)
   2:
    var gate_z=Terrain.river_z(center.x)
    for side in [-1.,1.]:
     for slab in 6:
      if side>0. and slab==2: continue
      var point=Vector3(center.x-5.5+float(slab)*1.9,.42,gate_z+side*4.12)
      var bottom=minf(-.35,height(point.x,point.z)-.24)
      var wall_height=1.48-bottom
      part(site,Vector3(point.x,bottom+wall_height*.5,point.z),Vector3(1.91,wall_height,.82),"76796e")
      part(site,point+Vector3.UP*1.11,Vector3(1.94,.27,1.05),"b5ac8d")
      if slab in [0,5]: part(site,point+Vector3.UP*1.6,Vector3(.47,1.22,.47),"665845",2)
    var tower=surface_point(center,Vector2(3.8,-3.8))
    part(site,tower+Vector3.UP*1.27,Vector3(1.23,2.55,1.47),"6a6e60")
    part(site,tower+Vector3.UP*2.63,Vector3(1.62,.36,1.75),"8a7659")

func build_frontier_scenery(stone:Material,shapes:Array,red_cargo:Material):
 for rank in range(WorldZones.FIRST_HIGHLAND,WorldZones.POSITIONS.size()):
  var center:Vector3=WorldZones.POSITIONS[rank]
  var site=Node3D.new()
  site.name=WorldZones.NAMES[rank].replace(" ","")
  add_child(site)
  var pad_center=surface_point(center,Vector2.ZERO)
  part(site,pad_center+Vector3.UP*.18,Vector3(12.,.9,12.),"555851",2)
  for side in [-1.,1.]:
   part(site,pad_center+Vector3(side*1.6,.66,0.),Vector3(.21,.05,3.7),"e9e1bc")
   part(site,pad_center+Vector3(side*4.5,.67,3.3),Vector3(.25,.2,.25),"ffb951",1,true)
  part(site,pad_center+Vector3(0.,.66,0.),Vector3(3.24,.055,.24),"e9e1bc")
  var marker=surface_point(center,Vector2(5.,5.))
  survey_beacon(site,marker)
  match rank:
   WorldZones.MISTFALL:
    build_mistfall_station(site,center)
    var lookout=surface_point(center,Vector2(-17.,-8.))
    part(site,lookout+Vector3.UP*4.6,Vector3(4.2,9.2,4.2),"706756",2)
    part(site,lookout+Vector3.UP*9.2,Vector3(7.1,.6,6.5),"b39465")
    part(site,lookout+Vector3.UP*10.2,Vector3(6.9,.18,6.3),"6a644e")
    for x in [-3.,3.]:
     part(site,lookout+Vector3(x,9.8,0.),Vector3(.19,1.35,6.1),"514d40")
   WorldZones.IRONCLAD:
    build_ironclad_supply(site,center)
    for side in [-1.,1.]:
     var gate=surface_point(center,Vector2(side*13.,-14.))
     part(site,gate+Vector3.UP*2.2,Vector3(9.1,5.,9.2),"64635c")
     part(site,gate+Vector3.UP*5.03,Vector3(9.9,.53,10.2),"a29b82")
    # Ground-anchored shoulders keep the skyline irregular as the road enters the pass.
    var patches=[Vector2(-46,29),Vector2(-36,26),Vector2(-19,25),Vector2(-2,21),
     Vector2(18,25),Vector2(37,25),Vector2(48,31),Vector2(28,-26),Vector2(44,-29)]
    for i in patches.size():
     var outcrop=MeshInstance3D.new()
     outcrop.mesh=shapes[i%shapes.size()]
     outcrop.material_override=stone
     site.add_child(outcrop)
     outcrop.position=surface_point(center,patches[i])+Vector3.UP*.55
     outcrop.rotation=Vector3(.12*sin(i),i*1.47,.14*cos(i))
     outcrop.scale=Vector3(4.3+float(i%3),3.1+float(i%4)*.54,3.4+float(i%2))
    for i in 5:
     var p=surface_point(center,Vector2(-21.+i*4.3,12.8))
     part(site,p+Vector3.UP*.78,Vector3(4.29,2.,.75),"77786b")
     part(site,p+Vector3.UP*1.87,Vector3(4.32,.19,1.),"a59d86")
   WorldZones.CLOUDSPIRE:
    build_cloudspire_relays(site,center)
    var station=surface_point(center,Vector2(17.,-14.))
    part(site,station+Vector3.UP*3.8,Vector3(8.3,8.,7.7),"b0ab97")
    part(site,station+Vector3.UP*13.8,Vector3(.6,13.,.63),"515c5c",2)
    part(site,station+Vector3.UP*17.8,Vector3(7.,3.,.8),"dfd0ad").rotation.y=.7
    part(site,station+Vector3.UP*20.6,Vector3(.45,.45,.45),"ff714a",1,true)
   WorldZones.PORT_SOVEREIGN:
    for row in 3:
     for bay in 4:
      var shed=surface_point(center,Vector2(16.+bay*14.,-29.+row*16.))
      part(site,shed+Vector3.UP*2.45,Vector3(12.,5.2,10.8),"8e8070" if bay%2==0 else "6a7777")
      part(site,shed+Vector3.UP*5.05,Vector3(12.55,.38,11.5),"766956")
    var pier_start=center+Vector3(36.,0.,63.)
    var pier_end=center+Vector3(108.,0.,63.)
    add_wetland_boardwalk(site,pier_start,pier_end,5.2)
    var crane=surface_point(center,Vector2(40.,58.))
    for side in [-1.,1.]:
     part(site,crane+Vector3(side*6.,7.8,0.),Vector3(.74,15.9,.82),"9a663a")
    part(site,crane+Vector3(0.,15.4,0.),Vector3(16.,.72,.69),"ad793e")
    part(site,crane+Vector3(0.,11.7,0.),Vector3(.18,7.3,.2),"574a3d")
    build_harbor_launch(site,center)
   WorldZones.CITADEL:
    site.add_child(citadel)
    var facade=shader(preload("res://citadel_facade.gdshader"))
    citadel.build(pad_center,height,part,facade)
    full_world.district.depot(height,part,facade,red_cargo)
    full_world.network.build(height,part,facade,red_cargo)

func build_harbor_launch(site:Node3D,center:Vector3):
 site.add_child(harbor_launch)
 harbor_launch.setup(center)
 var body=harbor_launch.body
 Scenery.loft(body,[[-4.1,.06,.24,.47],[-3.25,.78,.55,.36],[-2.05,1.42,.71,.3],
  [.1,1.48,.75,.25],[3.52,1.34,.63,.18],[3.61,.06,.08,.25]],material("344f62"))
 part(body,Vector3(0.,.93,.79),Vector3(2.38,.17,4.87),"585e5e")
 part(body,Vector3(0.,1.32,-.59),Vector3(1.93,.74,2.62),"efdfc8")
 part(body,Vector3(0.,1.91,-.66),Vector3(1.87,.65,2.34),"183544")
 part(body,Vector3(0.,2.27,-.65),Vector3(2.16,.16,2.61),"ece2ce")
 part(body,Vector3(0.,2.86,-.16),Vector3(.09,1.12,.09),"555e59",2)
 part(body,Vector3(0.,3.44,-.16),Vector3(.25,.21,.25),"ffe2a6",1,true)
 part(body,Vector3(0.,1.09,2.27),Vector3(.88,.29,.89),"bc7852")
 for side in [-1.,1.]:
  var lamp="fa6043" if side<0. else "54d6a3"
  part(body,Vector3(side*.97,2.21,-.7),Vector3(.16,.15,.19),lamp,1,true)
  part(body,Vector3(side*1.15,1.21,1.75),Vector3(.07,.06,3.02),"929a94")
  for z in [.27,1.71,3.18]:
   part(body,Vector3(side*1.15,1.05,z),Vector3(.065,.34,.065),"929a94",2)
 for index in WorldZones.PORT_LEG_COUNT:
  var direction=(harbor_launch.route[index+1]-harbor_launch.route[index]).normalized()
  var side=Vector3(direction.z,0.,-direction.x)
  var mark=harbor_launch.route[index+1]+side*7.
  part(site,mark+Vector3.UP*.08,Vector3(1.58,.59,1.58),"994d34",2)
  part(site,mark+Vector3.UP*.79,Vector3(.34,1.48,.34),"d17c44",2)
  part(site,mark+Vector3.UP*1.38,Vector3(.61,.22,.61),"e5cf9b",2)
  harbor_launch.lamps.append(part(site,mark+Vector3.UP*1.67,Vector3(.41,.37,.41),"ba7a36",1,true))

func build_cloudspire_relays(site:Node3D,center:Vector3):
 cloudspire_station=surface_point(center,Vector2.ZERO)
 var ring_mesh=TorusMesh.new()
 ring_mesh.inner_radius=10.8
 ring_mesh.outer_radius=11.1
 ring_mesh.rings=40
 ring_mesh.ring_segments=7
 var glow=StandardMaterial3D.new()
 glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 glow.cull_mode=BaseMaterial3D.CULL_DISABLED
 glow.albedo_color=Color(1.,.66,.23,.62)
 for index in CLOUDSPIRE_OFFSETS.size():
  var platform=surface_point(center,CLOUDSPIRE_OFFSETS[index])
  var next=surface_point(center,CLOUDSPIRE_OFFSETS[index+1]) if index+1<CLOUDSPIRE_OFFSETS.size() else cloudspire_station
  var heading=Vector2(next.x-platform.x,next.z-platform.z).normalized()
  var side=Vector2(-heading.y,heading.x)
  var mast=surface_point(platform,side*13.5)
  part(site,mast+Vector3.UP*.19,Vector3(5.3,.74,5.15),"817e72")
  part(site,mast+Vector3.UP*3.41,Vector3(.63,6.8,.63),"555a54",2)
  for foot in [-1.,1.]:
   var brace=part(site,mast+Vector3(side.x*foot*.94,2.02,side.y*foot*.94),Vector3(.19,4.75,.21),"6c6860")
   brace.rotation.z=foot*.35
  var panel=part(site,mast+Vector3.UP*5.64,Vector3(3.15,1.42,.21),"c4c7bc")
  panel.rotation.y=atan2(heading.x,heading.y)
  part(site,mast+Vector3.UP*1.02,Vector3(.97,1.64,1.04),"767d72")
  cloudspire_lamps.append(part(site,mast+Vector3.UP*6.86,Vector3(.55,.55,.55),"ff9c40",1,true))
  var gate=MeshInstance3D.new()
  gate.mesh=ring_mesh
  gate.material_override=glow
  gate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  gate.position=platform+Vector3.UP*7.
  gate.rotation=Vector3(PI*.5,atan2(heading.x,heading.y),0.)
  site.add_child(gate)
  gate.hide()
  cloudspire_gates.append(gate)
 mist_material.set_shader_parameter("highland_station",cloudspire_station)

func build_ironclad_supply(site:Node3D,center:Vector3):
 var ground=height(IRONCLAD_STAGING.x,IRONCLAD_STAGING.y)
 var staging=Vector3(IRONCLAD_STAGING.x,ground,IRONCLAD_STAGING.y)
 var platform=staging+Vector3.UP*.21
 part(site,platform,Vector3(9.3,.58,7.4),"777365")
 for z in [-2.9,2.9]:
  part(site,platform+Vector3(0.,.3,z),Vector3(7.4,.042,.16),"d2b969")
 for x in [-3.9,3.9]:
  for z in [-2.8,2.8]:
   var foot=platform+Vector3(x,0.,z)
   var post=maxf(.72,foot.y-height(foot.x,foot.z)+.38)
   part(site,foot-Vector3.UP*post*.5,Vector3(.42,post,.42),"615744")
 var dispatch=surface_point(staging,Vector2(10.6,-1.7))
 part(site,dispatch+Vector3.UP*1.06,Vector3(4.1,2.3,3.16),"a18d72")
 part(site,dispatch+Vector3.UP*2.24,Vector3(4.48,.23,3.43),"65717a")
 for v in [-1.,1.]:
  var post=surface_point(staging,Vector2(v*4.12,-4.7))
  part(site,post+Vector3.UP*1.08,Vector3(.17,2.15,.17),"716553")
  part(site,post+Vector3.UP*2.17,Vector3(.23,.18,.23),"ffc044",1,true)
 var payload=Node3D.new()
 site.add_child(payload)
 part(payload,Vector3.ZERO,Vector3(1.55,.91,1.22),"596247")
 for z in [-.41,.41]:
  part(payload,Vector3(0.,.467,z),Vector3(1.56,.038,.105),"e6ae48")
 for x in [-.81,.81]:
  part(payload,Vector3(x,0.,0.),Vector3(.065,.54,.74),"8d815a")
 part(payload,Vector3(0.,.51,0.),Vector3(.31,.17,.29),"303a34",2)
 var cable=part(self,Vector3.ZERO,Vector3(.025,1.,.025),"505c57",2)
 cable.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 supply.configure(payload,cable,platform+Vector3.UP*.77,surface_point(center,Vector2.ZERO)+Vector3.UP*1.)

func build_mistfall_station(site:Node3D,center:Vector3):
 var station=surface_point(center,Vector2(-9.,11.))
 part(site,station+Vector3.UP*1.1,Vector3(5.4,2.3,3.9),"8a7863")
 part(site,station+Vector3.UP*2.3,Vector3(5.9,.26,4.35),"5a6763").rotation.z=.12
 part(site,station+Vector3(0.,1.02,-1.99),Vector3(1.26,1.67,.16),"423e33")
 part(site,station+Vector3(1.46,1.89,-2.03),Vector3(.77,.31,.17),"8ff6d7",0,true)
 var ledge=Vector3(MISTFALL_PICKUP.x,height(MISTFALL_PICKUP.x,MISTFALL_PICKUP.y),MISTFALL_PICKUP.y)
 var deck=ledge+Vector3.UP*.58
 part(site,deck,Vector3(6.2,.27,4.5),"80684a")
 for dx in [-2.67,2.67]:
  for dz in [-1.81,1.81]:
   var p=deck+Vector3(dx,0.,dz)
   var footing_y=height(p.x,p.z)-.25
   var span=maxf(.74,p.y-footing_y)
   part(site,p-Vector3.UP*span*.5,Vector3(.28,span,.28),"57483b",2)
 mistfall_crew=Node3D.new()
 site.add_child(mistfall_crew)
 mistfall_crew.position=deck+Vector3.UP*.14
 for side in [-1.,1.]:
  part(mistfall_crew,Vector3(side*.52,.54,.06),Vector3(.37,.82,.31),"ea7933")
  part(mistfall_crew,Vector3(side*.52,1.08,.06),Vector3(.31,.32,.31),"f7d897",1)
  part(mistfall_crew,Vector3(side*.52,.1,.06),Vector3(.36,.2,.29),"3b4e47")
 part(site,deck+Vector3(2.42,.29,-1.12),Vector3(.35,.28,.4),"ffc052",0,true)

func add_wetland_boardwalk(site:Node3D,start:Vector3,end:Vector3,width:float):
 var displacement=end-start
 var facing=displacement.normalized()
 var side=Vector3(facing.z,0.,-facing.x)
 var yaw=atan2(facing.x,facing.z)
 var y=maxf(1.98,height(start.x,start.z)+.36)
 var segments=ceili(displacement.length()/.52)
 for i in segments:
  var station=start.lerp(end,(float(i)+.5)/float(segments))
  station.y=y
  part(site,station,Vector3(width,.14,.49),"8c7653" if i%3 else "756549").rotation.y=yaw
  if i%5!=0: continue
  for sign_x in [-1.,1.]:
   var footing=station+side*sign_x*width*.43
   var depth=height(footing.x,footing.z)
   var post=maxf(.62,footing.y-depth+.25)
   part(site,footing+Vector3.DOWN*post*.5,Vector3(.19,post,.19),"60513e",2)

func build_dustbowl_wreck(site:Node3D,center:Vector3):
 var landing=surface_point(center,RECORDER_OFFSET)
 var wreck=Node3D.new()
 site.add_child(wreck)
 wreck.position=landing
 wreck.rotation.y=-.63
 contact.stamp(landing,Vector2(.95,1.65),.8,.77,false)
 part(wreck,Vector3(0,.38,0),Vector3(.78,.64,3.04),"3f4240",1).rotation.x=.12
 part(wreck,Vector3(0,.53,-.67),Vector3(.57,.43,.95),"2d4248",1)
 part(wreck,Vector3(-.79,.4,.11),Vector3(1.43,.11,.78),"696352").rotation.z=.26
 part(wreck,Vector3(.34,.3,1.1),Vector3(.1,.65,.53),"795f40").rotation.z=-.53
 var wing=surface_point(center,RECORDER_OFFSET+Vector2(1.52,1.84))
 part(site,wing+Vector3.UP*.1,Vector3(1.66,.08,.64),"585243").rotation.y=.82
 contact.stamp(wing,Vector2(.58,.31),.36,.47,false)
 recorder=Node3D.new()
 site.add_child(recorder)
 recorder.position=surface_point(center,RECORDER_OFFSET+Vector2(.92,-.42))+Vector3.UP*.15
 part(recorder,Vector3.ZERO,Vector3(.34,.22,.24),"de6b31")
 part(recorder,Vector3(0,.14,0),Vector3(.14,.072,.12),"ffbf51",0,true)
 recovery_cable=part(self,Vector3.ZERO,Vector3(.025,1.,.025),"53564f",2)
 recovery_cable.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 recovery_cable.hide()

func build_starter_landmark(site:int,anchor:Vector3) -> Node3D:
 # Keep navigational silhouettes distinct while sharing the existing part palette.
 var landmark=Node3D.new()
 landmark.position=anchor
 add_child(landmark)
 contact.stamp(anchor,Vector2(1.05,1.05),.55,.56)
 match site:
  0:
   landmark.name="BeaconCayLighthouse"
   part(landmark,Vector3(0,.19,0),Vector3(2.55,.42,2.55),"6f6759",2)
   for level in 3:
    var diameter=1.75-float(level)*.17
    var wall=part(landmark,Vector3(0,.93+float(level)*1.23,0),Vector3(diameter,1.24,diameter),
     "a84f36" if level==1 else "ded1b1",2)
    wall.mesh.top_radius=.46
   part(landmark,Vector3(0,3.93,0),Vector3(1.7,.28,1.7),"303a39",2)
   part(landmark,Vector3(0,4.39,0),Vector3(.96,.68,.96),"ffe1a2",2,true)
   for i in 4:
    var corner=Vector3.RIGHT.rotated(Vector3.UP,TAU*float(i)/4.)*.46
    part(landmark,corner+Vector3.UP*4.39,Vector3(.07,.69,.07),"303a39")
   var roof=part(landmark,Vector3(0,4.93,0),Vector3(1.43,.44,1.43),"8a3e30",2)
   roof.mesh.top_radius=.05
  1:
   landmark.name="SaltmarshBoathouse"
   for x in [-1.23,1.23,2.8,4.]:
    for z in [-.96,.96]:
     part(landmark,Vector3(x,.15,z),Vector3(.17,1.24,.17),"59473a")
   part(landmark,Vector3(.18,.72,0),Vector3(3.28,.18,2.38),"8c7251")
   part(landmark,Vector3(0,1.46,0),Vector3(2.73,1.51,2.02),"7c8571")
   part(landmark,Vector3(1.38,1.32,0),Vector3(.07,1.16,1.34),"34433c")
   for side in [-1,1]:
    part(landmark,Vector3(0,2.31,side*.53),Vector3(2.98,.12,1.28),"665448").rotation.x=side*.37
   for plank in 9:
    part(landmark,Vector3(1.72+float(plank)*.31,.73,0),Vector3(.29,.13,1.96),"9d8059")
  2:
   landmark.name="BreakerRidgeRadar"
   part(landmark,Vector3(0,.16,0),Vector3(2.35,.38,2.13),"696b61")
   part(landmark,Vector3(0,1.01,0),Vector3(1.61,1.38,1.51),"75786a")
   part(landmark,Vector3(0,2.08,0),Vector3(.23,1.54,.23),"344243")
   part(landmark,Vector3(0,2.77,0),Vector3(2.55,.15,.28),"35464a")
   part(landmark,Vector3(0,3.15,0),Vector3(2.52,.87,.23),"9ca899").rotation.x=-.29
   for i in 5:
    part(landmark,Vector3(-1.+float(i)*.5,3.16,.14),Vector3(.046,.86,.043),"465750").rotation.x=-.29
   part(landmark,Vector3(0,3.65,0),Vector3(.19,.17,.19),"ff9d51",1,true)
 return landmark

func aircraft():
 add_child(craft)
 craft.position=HOME+Vector3.UP*5
 craft.rotation.y=.55
 var olive="515b4e"
 var paint=Scenery.pbr("green_metal_rust")
 paint.rim_enabled=true
 paint.rim=.31
 paint.metallic=.2
 paint.normal_scale=.6
 paint.uv1_triplanar=true
 paint.uv1_scale=Vector3.ONE*.73
 surfaces[olive+str(false)]=paint
 var steel="222728"
 var hull=shader(preload("res://hull.gdshader"))
 Scenery.maps(hull,"skin","green_metal_rust")
 var glass=shader(preload("res://glass.gdshader"))
 surfaces["183544"+str(false)]=glass
 Scenery.loft(craft,[
  [-2.51,.02,.02,-.32],[-2.43,.32,.17,-.3],[-2.12,.59,.32,-.27],
  [-1.48,.76,.47,-.22],[-.68,.83,.57,-.15],[-.4,.84,.69,-.06],
  [.57,.8,.73,-.028],[1.29,.61,.58,.015],[1.94,.34,.35,.07],
  [2.46,.248,.23,.12],[4.83,.108,.134,.36],[5.22,.04,.068,.4]
 ],hull)
 Scenery.loft(craft,[
  [-2.32,.27,.091,-.095],[-2.09,.555,.272,.016],
  [-1.35,.738,.51,.18],[-.83,.756,.535,.22],[-.48,.71,.409,.24],[-.26,.33,.27,.23]
 ],glass)
 # Cockpit frames, avionics and sensor turret.
 part(craft,Vector3(0,.437,-1.774),Vector3(.054,.078,1.18),steel).rotation.x=-.57
 part(craft,Vector3(0,.737,-.99),Vector3(.088,.062,.68),steel).rotation.x=-.09
 part(craft,Vector3(0,-.53,-2.18),Vector3(.48,.42,.48),steel,1)
 part(craft,Vector3(0,-.51,-2.398),Vector3(.21,.19,.076),"183544",1)
 part(craft,Vector3(0,1.09,0),Vector3(.43,.14,.43),"84827a",2)
 for z in [3.55,3.75]:
  part(craft,Vector3(0,.25,z),Vector3(.38,.39,.079),"e6c67b",2).rotation.x=PI/2
 part(craft,Vector3(0,.65,5.04),Vector3(.16,1.69,.64),olive).rotation.x=.37
 part(craft,Vector3(0,.32,4.13),Vector3(2.24,.11,.47),olive)
 part(craft,Vector3(0,1.46,5.35),Vector3(.16,.16,.23),"ff2816",1,true)
 part(craft,Vector3(0,.84,0),Vector3(.19,.78,.19),steel,2)
 part(craft,Vector3(0,-.61,-2.14),Vector3(.15,.15,1.42),steel)
 for i in [-1,1]:
  part(craft,Vector3(i*.687,.32,-1.38),Vector3(.052,.67,.064),steel).rotation.z=i*.44
  part(craft,Vector3(i*.77,.08,-.01),Vector3(.135,.695,.92),olive)
  part(craft,Vector3(i*.839,.19,-.013),Vector3(.021,.42,.706),"183544")
  part(craft,Vector3(i*.862,-.083,.255),Vector3(.038,.04,.18),"b6b4a4")
  for j in 6:
   part(craft,Vector3(i*.6,.844,.36+j*.093),Vector3(.255,.03,.045),steel)
   var angle=j*TAU/6.
   part(craft,Vector3(i*1.86+cos(angle)*.137,-.31+sin(angle)*.137,-.866),Vector3(.087,.058,.087),"101413",2).rotation.x=PI/2
  part(craft,Vector3(i*.61,.57,1.85),Vector3(.354,.052,.354),"101413",2).rotation.x=PI/2
  part(craft,Vector3(i*.58,.56,.53),Vector3(.62,.61,2.33),olive,1)
  part(craft,Vector3(i*.58,.57,1.49),Vector3(.42,.45,.7),steel,2).rotation.x=PI/2
  part(craft,Vector3(i*1.25,-.1,.1),Vector3(2,.15,.84),olive)
  part(craft,Vector3(i*1.86,-.31,0),Vector3(.47,1.71,.47),steel,2).rotation.x=PI/2
  part(craft,Vector3(i*2.18,0,0),Vector3(.13,.12,.18),"ff3018" if i<0 else "31ffb6",1,true)
  part(craft,Vector3(i*.58,.58,-.515),Vector3(.43,.23,.43),steel,2).rotation.x=PI/2
  part(craft,Vector3(i*.71,-.69,-1.57),Vector3(.122,.117,.339),steel).rotation.x=.39
  part(craft,Vector3(i*1.24,.006,.13),Vector3(.108,.031,.81),"e7c575")
  part(craft,Vector3(i*.71,-.75,.01),Vector3(.13,.13,2.96),steel)
  for z in [-.8,.78]:
   part(craft,Vector3(i*.61,-.51,z),Vector3(.1,.62,.11),steel).rotation.z=-i*.42
 craft.add_child(rotor)
 rotor.position.y=1.23
 add_rotor_disk(rotor, 9.1, MAIN_ROTOR_SPEED, .079)
 craft.add_child(tail)
 tail.position=Vector3(.21,.89,5.12)
 add_rotor_disk(tail, 1.48, TAIL_ROTOR_SPEED, .13, true)
 part(tail,Vector3.ZERO,Vector3(.16,.085,.16),steel,2).rotation.z=PI/2.
 for j in 4:
  var a=j*PI/2
  var v=Vector3.RIGHT.rotated(Vector3.UP,a)
  part(rotor,v*.29,Vector3(.54,.105,.132),"797974").rotation.y=a

func add_rotor_disk(parent:Node3D, diameter:float, angular_speed:float, chord_ratio:float, vertical:bool=false):
 var disk=MeshInstance3D.new()
 var plane=PlaneMesh.new()
 plane.size=Vector2.ONE
 disk.mesh=plane
 disk.scale=Vector3.ONE*diameter
 var material=shader(preload("res://blades.gdshader"))
 material.set_shader_parameter("shutter_angle", angular_speed * ROTOR_SHUTTER_SECONDS)
 material.set_shader_parameter("chord_ratio", chord_ratio)
 material.set_shader_parameter("sweep_direction", -1. if vertical else 1.)
 # Draw after the refractive water and before local mist.
 material.render_priority=1
 disk.material_override=material
 disk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if vertical: disk.rotation.z=PI/2.
 parent.add_child(disk)

func lighting():
 var world=WorldEnvironment.new()
 var env=Environment.new()
 environment=env
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 var daylight=ShaderMaterial.new()
 daylight.shader=preload("res://daylight.gdshader")
 daylight.set_shader_parameter("panorama",preload("res://scans/ivy_beach_afternoon.hdr"))
 daylight.set_shader_parameter("weather_map",WEAR)
 env.sky_rotation=Vector3(0,-.84,0)
 env.sky.sky_material=daylight
 env.sky.radiance_size=Sky.RADIANCE_SIZE_128
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.background_color=Color("79afbf")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 env.ambient_light_sky_contribution=.76
 env.ambient_light_color=Color("d5edff")
 env.ambient_light_energy=.54
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.glow_enabled=true
 env.glow_intensity=.89
 env.glow_bloom=.005
 world.environment=env
 add_child(world)
 sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-32,-53,0)
 sun.light_energy=1.82
 sun.light_color=CoastalWeather.CLEAR_SUN
 sun.shadow_enabled=true
 sun.shadow_blur=1.94
 sun.shadow_bias=.035
 sun.shadow_normal_bias=.95
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 sun.directional_shadow_blend_splits=true
 sun.directional_shadow_split_1=.17
 sun.directional_shadow_split_2=.39
 sun.directional_shadow_split_3=.7
 sun.directional_shadow_max_distance=62
 add_child(sun)
 sun_vector=sun.global_basis.z
 add_child(weather)
 var port:Vector3=WorldZones.POSITIONS[WorldZones.PORT_SOVEREIGN]
 weather.setup(sun,Vector2(port.x,port.z))
 # Cool skylight from the seaward side to lift the shaded canopy and tail.
 var fill=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-29,137,0)
 fill.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
 fill.light_energy=.23
 fill.light_color=Color("c4e4ff")
 fill.light_specular=.42
 add_child(fill)
 add_child(cam)
 cam.current=true
 cam.fov=32
 cam.far=140
 mirror.size=Vector2i(get_viewport().get_visible_rect().size/2.5)
 add_child(mirror)
 mirror.add_child(reflected)
 reflected.fov=cam.fov
 reflected.cull_mask=1
 reflected.far=140
 sea.mesh=PlaneMesh.new()
 sea.mesh.size=Vector2(168,168)
 sea.mesh.subdivide_width=191
 sea.mesh.subdivide_depth=191
 # Reserve the normal forward-view water bounds. Mountain views can extend these.
 sea.custom_aabb=AABB(Vector3(-850.,-1.,-850.),Vector3(1700.,2.,1700.))
 sea.layers=2
 sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 sea.material_override=shader(preload("res://tide.gdshader"))
 sea_material=sea.material_override
 sea_material.set_shader_parameter("mirror",mirror.get_texture())
 add_child(sea)
 var fog=MeshInstance3D.new()
 fog.mesh=QuadMesh.new()
 fog.mesh.size=Vector2(2,2)
 fog.layers=2
 fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 fog.extra_cull_margin=200
 mist_material=shader(preload("res://mist.gdshader"))
 fog.material_override=mist_material
 fog.material_override.render_priority=5
 fog.material_override.set_shader_parameter("to_sun",sun.global_basis.z)
 cam.add_child(fog)
 fog.position.z=-1

var startup
var title_art=preload("res://title_art.gd").new()

func _ready():
 if startup:
  set_process(false)
  set_physics_process(false)
  set_process_input(false)
  await startup.stage(.24,"BUILDING TERRAIN AND SHORELINES")
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://release_notes.json"))
 if manifest is Dictionary and manifest.get("releases") is Array:
  release_history=manifest.releases
 load_camera_mode()
 seed(92)
 lighting()
 terrain()
 if startup: await startup.stage(.64,"PREPARING AIRCRAFT AND FLIGHT SYSTEMS")
 aircraft()
 craft.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_ON
 craft.reset_physics_interpolation()
 camera_heading=craft.rotation.y
 add_child(atmosphere)
 atmosphere.setup(sea_material,elevation,terrain_surface,craft.position,sun_vector,WorldZones.GRID_ORIGIN,full_world)
 atmosphere.roof_at=roof_at
 add_child(meadow)
 add_child(forest)
 if startup: await startup.stage(.80,"PREPARING VEGETATION AND WORLD DETAIL")
 forest.prepare()
 add_child(weapons)
 add_child(engine)
 engine.stream=preload("res://rotor.wav")
 engine.volume_db=-17
 preferences.restore(self)
 Input.joy_connection_changed.connect(controller_changed)
 sync_controllers(Input.get_connected_joypads())
 engine.play()
 add_child(heat_haze)
 add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud.draw.connect(display)
 var capturing=OS.has_feature("editor") and "--capture" in OS.get_cmdline_user_args()
 if not capturing: restore_checkpoint()
 if startup:
  await startup.stage(1.,"FLIGHT CHECK COMPLETE")
  startup.finish()
  startup=null
  set_process(true)
  set_physics_process(true)
  set_process_input(true)
 if capturing:
  checkpoint_path=""
  set_process(false)
  set_physics_process(false)
  await capture_effects()
  get_tree().quit()

func capture_effects():
 update_view(.016)
 await snapshot("launch05")
 state=""
 aim_point=goal()
 await advance_capture(6)
 await snapshot("coast05")
 craft.position=Vector3(0,5,0)
 craft.rotation.y=-PI*.5
 aim_point=Vector3(11,0,0)
 atmosphere.update_effects(.05,craft,Vector3.ZERO)
 weapons.launch(craft,aim_point,null,true)
 await advance_capture(13)
 await snapshot("rocket05")
 await advance_capture(24)
 await snapshot("splash05")
 await advance_capture(19)
 await snapshot("ripples05")
 craft.position=SITES[0]+Vector3(-15,5,-2)
 var g=guns[0]
 aim_point=g.node.position+Vector3.UP*.7
 locked=true
 craft.rotation.y=atan2(craft.position.x-aim_point.x,craft.position.z-aim_point.z)
 weapons.launch(craft,aim_point,g,false)
 await advance_capture(3)
 await snapshot("cannon05")
 await advance_capture(5)
 weapons.launch(craft,aim_point,g,true)
 await advance_capture(33)
 await snapshot("detonation05")
 await advance_capture(105)
 await snapshot("smoke05")

func advance_capture(frames):
 for i in frames:
  weapons.update_particles(1./60.)
  resolve_impacts(1./60.)
  update_view(1./60.)
 weapons.update_particles(0.)
 await get_tree().process_frame

func snapshot(label_name):
 for i in 2: await RenderingServer.frame_post_draw
 var output=ProjectSettings.globalize_path("res://../"+label_name+".png")
 get_viewport().get_texture().get_image().save_png(output)

func _exit_tree():
 engine.stop()
 for sound in weapons.sound_bank.values(): sound.stop()

var benchmark

func benchmark_rect():
 if state=="TIDEHAWK": return title_button(3)
 return Rect2(hud.size.x-588.,hud.size.y-202.,234.,48.)

func _notification(what):
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  if benchmark and benchmark.phase<2:
   benchmark.interrupted=true
   hud.queue_redraw()
  fingers.clear()
  chart_touch=-1
  if state=="": state="PAUSED"

func controller_changed(_device,_connected):
 sync_controllers(Input.get_connected_joypads())

func sync_controllers(devices):
 var active=pad if devices.has(pad) else (-1 if devices.is_empty() else devices[0])
 if pad==active: return
 pad=active
 fingers.clear()
 stick=Vector2.ZERO
 right_stick=Vector2.ZERO
 chart_touch=-1
 trigger_buffer=0.
 rocket_buffer=0.
 cannon_held=false
 rocket_held=false
 hud.queue_redraw()

func _input(e):
 if e is InputEventJoypadButton and e.pressed and Input.get_connected_joypads().has(e.device):
  sync_controllers([e.device])
 var tap=e is InputEventScreenTouch and e.pressed
 if benchmark:
  benchmark.input(self,e,tap)
  return
 if hangar.opened:
  hangar.handle(self,e,tap)
  hud.queue_redraw()
  return
 if preferences.opened:
  preferences.handle(self,e,tap)
  hud.queue_redraw()
  return
 if state in ["TIDEHAWK","PAUSED"] and not changelog_open:
  if (tap and hangar_button_rect().has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_H) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_RIGHT_SHOULDER):
   hangar.opened=true
   hud.queue_redraw()
   return
  var shortcut=e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_LEFT_SHOULDER
  if shortcut or (tap and settings_button_rect().has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_F2):
   preferences.opened=true
   hud.queue_redraw()
   return
 if state=="TIDEHAWK" and not changelog_open:
  if (tap and benchmark_rect().has_point(e.position)) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_X) or (e is InputEventKey and e.pressed and e.keycode==KEY_F8):
   benchmark=preload("res://grove_benchmark.gd").new()
   benchmark.begin(self)
   return
 var map_key=(e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_M) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_BACK)
 var close_map=e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE
 if changelog_open:
  if (tap and changelog_close_rect().has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE) or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_B,JOY_BUTTON_BACK]):
   changelog_open=false
  elif tap:
   if changelog_page_rect(-1).has_point(e.position): change_changelog_page(-1)
   elif changelog_page_rect(1).has_point(e.position): change_changelog_page(1)
  elif e is InputEventKey and e.pressed and not e.echo:
   if e.keycode==KEY_LEFT: change_changelog_page(-1)
   elif e.keycode==KEY_RIGHT: change_changelog_page(1)
  elif e is InputEventJoypadButton and e.pressed:
   if e.button_index==JOY_BUTTON_DPAD_LEFT: change_changelog_page(-1)
   elif e.button_index==JOY_BUTTON_DPAD_RIGHT: change_changelog_page(1)
  return
 if state!="" and state!="WORLD MAP":
  var notes_key=e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_C
  var notes_button=e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_Y
  if notes_key or notes_button or (tap and changelog_button_rect().has_point(e.position)):
   changelog_open=not release_history.is_empty()
   changelog_page=0
   return
 if state=="WORLD MAP":
  handle_chart_input(e,tap,map_key or close_map)
  return
 if state=="" and pad>=0 and (e is InputEventScreenTouch or e is InputEventScreenDrag): return
 if state=="" and (map_key or (tap and e.position.distance_to(Vector2(hud.size.x-190,105))<78.)):
  state="WORLD MAP"
  district_chart=false
  var current_pad=world_zones.service_pad_at(craft.position,stage)
  map_selection=current_pad%WorldZones.CAMP if current_pad>=0 else maxi(goal_rank(),0)
  regional_chart=map_selection<WorldZones.FIRST_HIGHLAND and FullWorld.contains_detail(Vector2(craft.position.x,craft.position.z))
  reset_chart_view()
  fingers.clear()
  trigger_buffer=0.
  rocket_buffer=0.
  return
 var confirm=(e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A,JOY_BUTTON_START]) or (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_ESCAPE])
 if state!="":
  trigger_buffer=0.
  rocket_buffer=0.
  if confirm or (tap and (state!="TIDEHAWK" or title_button(0).has_point(e.position))):
   if state in ["TIDEHAWK","PAUSED","CREW RECOVERED","SURVEY DELIVERED"]: state=""
   elif sortie_complete: respawn()
   else: get_tree().reload_current_scene()
  return
 if (tap and e.position.y<90 and e.position.x>hud.size.x-98) or (confirm and not (e is InputEventJoypadButton and e.button_index==JOY_BUTTON_A)):
  state="PAUSED"
  fingers.clear()
 elif (tap and camera_button_rect().has_point(e.position)) or (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_V) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_RIGHT_STICK):
  cycle_camera()
 elif e is InputEventScreenTouch:
  if tap: capture_touch(e.index,e.position)
  else: fingers.erase(e.index)
 elif e is InputEventScreenDrag and fingers.has(e.index): fingers[e.index].point=e.position

func load_camera_mode():
 var settings=ConfigFile.new()
 if camera_settings_path.is_empty() or settings.load(camera_settings_path)!=OK: return
 var saved=settings.get_value("flight","camera",CameraMode.TACTICAL)
 if saved is int and saved>=0 and saved<CAMERA_NAMES.size(): camera_mode=saved

func cycle_camera():
 camera_mode=(camera_mode+1)%CAMERA_NAMES.size()
 camera_heading=craft.rotation.y
 if camera_settings_path.is_empty(): return
 var settings=ConfigFile.new()
 settings.set_value("flight","camera",camera_mode)
 var error=settings.save(camera_settings_path)
 if error!=OK: push_warning("Could not save Tidehawk camera preference: "+error_string(error))

func down(button):
 return pad>=0 and Input.is_joy_button_pressed(pad,button)

func survey_rank() -> int:
 if not sortie_complete or world_zones.surveyed>=WorldZones.SURVEY_COUNT: return -1
 return WorldZones.FIRST_SURVEY+world_zones.surveyed

func goal_rank() -> int:
 if tracking_supply(): return WorldZones.IRONCLAD
 if tracking_mistfall(): return WorldZones.MISTFALL
 if tracking_recovery(): return WorldZones.DUSTBOWL
 if tracking_cloudspire(): return WorldZones.CLOUDSPIRE
 if tracking_port(): return WorldZones.PORT_SOVEREIGN
 if tracking_citadel(): return WorldZones.CITADEL
 var survey=survey_rank()
 if survey>=0: return survey
 return 0 if stage==3 else stage+1

func goal():
 if tracking_supply(): return supply.target()
 if tracking_mistfall(): return mistfall_target()
 if tracking_recovery(): return recorder.position
 if tracking_cloudspire(): return cloudspire_target()
 if tracking_port(): return harbor_launch.position+Vector3.UP
 if tracking_citadel(): return citadel_target()
 if survey_handover_ready(): return HOME+Vector3.UP*1.46
 var rank=goal_rank()
 var point:Vector3=WorldZones.POSITIONS[rank]
 if rank>=WorldZones.FIRST_SURVEY: point.y=height(point.x,point.z)
 return point

func tracking_recovery() -> bool:
 if not sortie_complete or world_zones.collected_black_boxes.has(WorldZones.DUSTBOWL_RECORDER):
  return false
 var delta=craft.position-recorder.position
 return Vector2(delta.x,delta.z).length()<14.

func mistfall_available() -> bool:
 return sortie_complete and world_zones.surveyed>=WorldZones.MISTFALL-WorldZones.FIRST_SURVEY and not world_zones.mistfall_rescued

func tracking_mistfall() -> bool:
 if not mistfall_available(): return false
 if mistfall_carrying: return true
 var center:Vector3=WorldZones.POSITIONS[WorldZones.MISTFALL]
 var to_station=Vector2(craft.position.x-center.x,craft.position.z-center.z)
 var to_crew=Vector2(craft.position.x-mistfall_crew.position.x,craft.position.z-mistfall_crew.position.z)
 return to_station.length()<105. or to_crew.length()<54.

func mistfall_target() -> Vector3:
 if not mistfall_carrying: return mistfall_crew.position
 var point:Vector3=WorldZones.POSITIONS[WorldZones.MISTFALL]
 point.y=height(point.x,point.z)
 return point

func supply_available() -> bool:
 return sortie_complete and not mistfall_carrying and world_zones.surveyed>=WorldZones.IRONCLAD-WorldZones.FIRST_SURVEY and not world_zones.ironclad_supplied

func tracking_supply() -> bool:
 if not supply_available(): return false
 if supply.carrying: return true
 var position=Vector2(craft.position.x,craft.position.z)
 var at_dispatch=position.distance_to(Vector2(supply.pickup.x,supply.pickup.z))<85.
 var at_relay=position.distance_to(Vector2(supply.delivery.x,supply.delivery.z))<105.
 return at_dispatch or at_relay

func cloudspire_available() -> bool:
 return sortie_complete and world_zones.surveyed>=WorldZones.CLOUDSPIRE-WorldZones.FIRST_SURVEY and world_zones.cloudspire_links<WorldZones.CLOUDSPIRE_ONLINE

func tracking_cloudspire() -> bool:
 if not cloudspire_available() or supply.carrying or mistfall_carrying: return false
 var offset=craft.position-cloudspire_station
 return Vector2(offset.x,offset.z).length()<290.

func cloudspire_target() -> Vector3:
 var next=world_zones.cloudspire_links
 return cloudspire_gates[next].position if next<WorldZones.CLOUDSPIRE_RELAY_COUNT else cloudspire_station

func update_cloudspire(dt:float):
 var linked=world_zones.cloudspire_links
 var delta=craft.position-cloudspire_target()
 var flat=Vector2(delta.x,delta.z).length()
 if linked<WorldZones.CLOUDSPIRE_RELAY_COUNT:
  if flat>11. or absf(delta.y)>9. or speed.length()<3.: return
 else:
  if flat>7.5 or delta.y<1. or delta.y>9. or speed.length()>=3.:
   cloudspire_hold=0.
   return
  cloudspire_hold+=dt
  if cloudspire_hold<CLOUDSPIRE_TERMINAL_TIME: return
  cloudspire_hold=0.
 world_zones.cloudspire_links+=1
 world_zones.discovered[WorldZones.CLOUDSPIRE]=true
 if world_zones.cloudspire_links==WorldZones.CLOUDSPIRE_ONLINE:
  cloudspire_notice=4.
  if survey_rank()==WorldZones.CLOUDSPIRE: world_zones.surveyed+=1
 save_checkpoint()

func port_available() -> bool:
 return sortie_complete and world_zones.surveyed>=WorldZones.PORT_SOVEREIGN-WorldZones.FIRST_SURVEY and world_zones.port_legs<WorldZones.PORT_LEG_COUNT

func tracking_port() -> bool:
 if not port_available() or supply.carrying or mistfall_carrying: return false
 var port:Vector3=WorldZones.POSITIONS[WorldZones.PORT_SOVEREIGN]
 var approach=Vector2(craft.position.x-port.x,craft.position.z-port.z)
 var launch_offset=craft.position-harbor_launch.position
 return approach.length()<195. or Vector2(launch_offset.x,launch_offset.z).length()<120.

func update_port(dt:float):
 port_moving=harbor_launch.in_formation(craft.position)
 if not harbor_launch.advance(dt,craft.position): return
 world_zones.port_legs=harbor_launch.leg
 world_zones.discovered[WorldZones.PORT_SOVEREIGN]=true
 if world_zones.port_legs==WorldZones.PORT_LEG_COUNT:
  port_notice=4.
  if survey_rank()==WorldZones.PORT_SOVEREIGN: world_zones.surveyed+=1
 save_checkpoint()

func citadel_available() -> bool:
 return sortie_complete and world_zones.surveyed>=WorldZones.CITADEL-WorldZones.FIRST_SURVEY and world_zones.citadel_stops<WorldZones.CITADEL_COMPLETE

func tracking_citadel() -> bool:
 if not citadel_available() or supply.carrying or mistfall_carrying: return false
 return Vector2(craft.position.x,craft.position.z).distance_squared_to(citadel.center)<260.*260.

func citadel_target() -> Vector3:
 var next=world_zones.citadel_stops
 return citadel.rooftops[next] if next<WorldZones.CITADEL_ROOF_COUNT else citadel.plaza

func update_citadel(dt:float):
 var delta=craft.position-citadel_target()
 var altitude_ok=delta.y>=2.8 and delta.y<=8.4
 if Vector2(delta.x,delta.z).length()>5.6 or not altitude_ok or speed.length()>=2.6:
  citadel_hold=0.
  return
 citadel_hold+=dt
 if citadel_hold<CitadelDistrict.HOVER_SECONDS: return
 citadel_hold=0.
 world_zones.citadel_stops+=1
 world_zones.discovered[WorldZones.CITADEL]=true
 if world_zones.citadel_stops==WorldZones.CITADEL_COMPLETE:
  citadel_notice=5.
  if survey_rank()==WorldZones.CITADEL: world_zones.surveyed+=1
 save_checkpoint()

func survey_handover_ready() -> bool:
 return sortie_complete and world_zones.surveyed==WorldZones.SURVEY_COUNT and not world_zones.survey_delivered

func update_survey_handover(dt:float):
 var offset=craft.position-HOME
 if Vector2(offset.x,offset.z).length()>3.1 or offset.y<3.0 or offset.y>8.5 or speed.length()>=2.6:
  survey_handover_hold=0.
  return
 survey_handover_hold+=dt
 if survey_handover_hold<SURVEY_HANDOVER_SECONDS: return
 survey_handover_hold=0.
 world_zones.survey_delivered=true
 fingers.clear()
 state="SURVEY DELIVERED"
 save_checkpoint()

func resolve_impacts(dt):
 hostiles.lead(weapons.missiles)
 for shot in weapons.advance(dt):
  if shot.heavy and shot.end.y>.001: roads.history.scorch(shot.end)
  var g=shot.target
  if g==null:
   var water=shot.end.y<=.001
   if water: atmosphere.waves.splash(shot.end,.84 if shot.heavy else .23)
   weapons.burst(shot.end,shot.heavy,water,false)
   hostiles.blast(self,shot.end,2.6 if shot.heavy else .9,shot.damage)
  elif not g is Dictionary: hostiles.struck(self,g,shot.damage,shot.end,shot.heavy)
  elif g.hp>0:
   g.hp=maxi(0,g.hp-shot.damage)
   weapons.burst(shot.end,g.hp==0,false,true)
   if g.hp==0:
    atmosphere.ignite(g.node.position)
    show_emplacement_wreck(g)
    world_zones.destroyed[g.id]=true
    save_checkpoint()

func sight_pixel() -> Vector2:
 return get_viewport().get_visible_rect().size*Vector2(.5,.43 if camera_mode==CameraMode.CHASE else .5)

func sight_height(p:Vector3) -> float:
 var flat=Vector2(p.x,p.z)
 return maxf(roads.deck(flat),maxf(roof_at(flat).end.y,maxf(0.,height(p.x,p.z))))

func forward_aim() -> Vector3:
 # Fire along the last displayed sight ray, including Chase lag and the
 # actual Nose camera offset. Refine the closest crossing to subpixel accuracy.
 var ray=cam.project_ray_normal(sight_pixel())
 var start=cam.global_position
 var last=0.
 var reach=minf(cam.far,760.)
 var d=.5
 while d<=reach:
  var point=start+ray*d
  if point.y<=sight_height(point):
   for j in 10:
    var mid=(last+d)*.5
    var probe=start+ray*mid
    if probe.y<=sight_height(probe): d=mid
    else: last=mid
   point=start+ray*d
   if absf(point.y)<.001: point.y=0.
   return point
  last=d
  d+=clampf(point.y*.047,.55,2.5)
 return start+ray*reach

func free_aim():
 if camera_mode!=CameraMode.TACTICAL: return forward_aim()
 var ahead=Vector3.FORWARD.rotated(Vector3.UP,craft.rotation.y)
 # Follow the sight line down to the first terrain or sea intersection.
 for i in range(1,31):
  var point=craft.position+ahead*i*.5
  var surface=maxf(0.,height(point.x,point.z))
  if craft.position.y*(1.-float(i)/30.)<=surface:
   point.y=surface
   return point
 return craft.position+ahead*15.-Vector3.UP*craft.position.y

func roof_at(p:Vector2,margin:float=0.) -> AABB:
 if p.distance_squared_to(citadel.center)<170.*170.: return citadel.roof_at(p,margin)
 if p.distance_squared_to(full_world.district.center)<120.*120.:
  return full_world.district.roof_at(p,margin)
 return full_world.network.roof_at(p,margin)

func flight_surface(p:Vector2) -> float:
 var ground=atmosphere.ground_at(p)
 ground=maxf(ground,roof_at(p,CitadelDistrict.ROTOR_MARGIN).end.y)
 return maxf(roads.deck(p),maxf(ground,full_world.pass_roof(p)))

func advance_flight(axis:Vector2,dt:float):
 speed=Motion.horizontal(speed,axis,dt)
 craft.position+=speed*dt
 var bounds=WorldZones.FOOTPRINT
 craft.position.x=clampf(craft.position.x,bounds.position.x,bounds.end.x)
 craft.position.z=clampf(craft.position.z,bounds.position.y,bounds.end.y)
 var here=Vector2(craft.position.x,craft.position.z)
 var velocity=Vector2(speed.x,speed.z)
 var clearance=4.85 if supply.carrying else 3.8
 clearance+=10.*smoothstep(8.,Motion.TOP_SPEED,velocity.length())
 # Hold the chosen extra height without compromising terrain or sling clearance.
 clearance+=maxf(0.,altitude_trim)
 var desired=maxf(5.+altitude_trim,flight_surface(here)+clearance)
 # Progressive preview. A peak fades in at the far edge of the corridor.
 var ahead=velocity*1.4
 var count=clampi(ceili(ahead.length()/2.),1,45)
 var local=desired
 for i in range(1,count+1):
  var t=float(i)/count
  var surface=flight_surface(here+ahead*t)
  desired=maxf(desired,lerpf(surface+clearance,local,smoothstep(.44,1.,t)))
 craft.position.y=motion.follow(craft.position.y,desired,dt)

func stick_center(i):
 return Vector2(157. if i==TouchRole.MOVE else hud.size.x-157.,hud.size.y-143.)

func weapon_center(i):
 return hud.size-Vector2(330.,218. if i==TouchRole.GUN else 85.)

func capture_touch(index,point):
 for role in [TouchRole.MOVE,TouchRole.LOOK,TouchRole.GUN,TouchRole.ROCKET]:
  var center=stick_center(role) if role<=TouchRole.LOOK else weapon_center(role)
  if point.distance_to(center)>(109. if role<=TouchRole.LOOK else 60.): continue
  for finger in fingers.values():
   if finger.role==role: return
  fingers[index]={"role":role,"point":point}
  return

func filtered_axis(v:Vector2) -> Vector2:
 var dead=preferences.values[2][3]*.01
 return v.limit_length() if v.length()>dead else Vector2.ZERO

func view_axis(axis:Vector2) -> Vector2:
 match camera_mode:
  CameraMode.CHASE: return axis.rotated(-camera_heading)
  CameraMode.NOSE: return axis.rotated(-craft.rotation.y)
 return axis

func controls(dt):
 right_stick=Vector2(float(Input.is_key_pressed(KEY_E))-float(Input.is_key_pressed(KEY_Q)),
  float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
 var primary=down(JOY_BUTTON_A)
 if not primary: suppress_map_confirm=false
 var cannon=(primary and not suppress_map_confirm) or down(JOY_BUTTON_RIGHT_SHOULDER) or Input.is_key_pressed(KEY_SPACE)
 var missile=down(JOY_BUTTON_B) or down(JOY_BUTTON_LEFT_SHOULDER) or Input.is_key_pressed(KEY_R)
 stick=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 if pad>=0:
  var v=Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
  if v.length_squared()>0.: stick=filtered_axis(v)
  var look=filtered_axis(Vector2(Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y)))
  if look!=Vector2.ZERO: right_stick=look
  cannon=cannon or Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)>.4
 for finger in fingers.values():
  match finger.role:
   TouchRole.MOVE: stick=filtered_axis((finger.point-stick_center(TouchRole.MOVE))/88.)
   TouchRole.LOOK: right_stick=filtered_axis((finger.point-stick_center(TouchRole.LOOK))/88.)
   TouchRole.GUN: cannon=true
   TouchRole.ROCKET: missile=true
 var tuning=preferences.values[2]
 var climb=right_stick.y*(1. if tuning[2] else -1.)
 altitude_trim=clampf(altitude_trim+climb*tuning[1]*dt,-1.2,60.)
 craft.rotation.y-=right_stick.x*dt*2.2*tuning[0]*.01
 var axis=view_axis(stick)
 # Only deliberate yaw and firing at a locked target may change heading.
 var dir=Vector3.ZERO
 advance_flight(axis,dt)
 var target=null
 var distance=18.
 for g in guns+hostiles.marks(self):
  if g.hp<=g.pending: continue
  var d=craft.position.distance_to(g.node.position)
  if d>=18.: continue
  if camera_mode!=CameraMode.TACTICAL:
   var offset:Vector3=g.node.position-craft.position
   if offset.dot(-cam.global_basis.z.slide(Vector3.UP).normalized())<2.: continue
   var screen=cam.unproject_position(g.node.position+Vector3.UP*.7)
   if screen.distance_to(sight_pixel())>hud.size.y*.23: continue
  # Stay on the current target unless another is clearly closer or matters more.
  d*=hostiles.weight(g)*(.84 if is_same(g,held_target) else 1.)
  if d<distance:
   target=g
   distance=d
 locked=target!=null
 held_target=target
 if cannon and (not cannon_held or cooldown<=0.): trigger_buffer=.41
 cannon_held=cannon
 if missile and reload_time<=0 and (not rocket_held or locked):
  rocket_buffer=.42
  free_rocket=not locked
 rocket_held=missile
 var want_rocket=rocket_buffer>0. and rockets>0 and (locked or free_rocket)
 var shooting=trigger_buffer>0. or want_rocket
 if locked and shooting: dir=target.node.position-craft.position
 var yaw=atan2(-dir.x,-dir.z)
 if Vector2(dir.x,dir.z).length()>.08:
  craft.rotation.y=rotate_toward(craft.rotation.y,yaw,dt*9.)
 else: yaw=craft.rotation.y
 aim_point=target.node.position+Vector3.UP*hostiles.aim_height(target) if locked else free_aim()
 var aligned=absf(angle_difference(craft.rotation.y,yaw))<.26
 var heavy=want_rocket and reload_time<=0
 if aligned and (heavy or (trigger_buffer>0. and cooldown<=0)):
  if heavy:
   rockets-=1
   reload_time=.65
   rocket_buffer=0.
  cooldown=.09 if not heavy and world_zones.cannon_perk=="cooling" else .13
  trigger_buffer=0.
  weapons.launch(craft,aim_point,target,heavy,world_zones.cannon_perk=="high_ground")
 trigger_buffer-=dt
 rocket_buffer-=dt
 var local= speed.rotated(Vector3.UP,-craft.rotation.y)
 craft.rotation.x=clampf(local.z*.014,-.27,.27)
 craft.rotation.z=clampf(-local.x*.021,-.36,.36)

func combat(dt):
 for g in guns:
  if g.hp<=0: continue
  var diff=craft.position-g.node.position
  g.node.rotation.y=atan2(-diff.x,-diff.z)
  g.delay-=dt
  if diff.length()<20 and g.delay<=0:
   g.delay=randf_range(1.15,1.82)
   var start=g.node.to_global(Vector3(0,1.19,-2.06))
   var direction=start.direction_to(craft.position+speed*.19)
   weapons.muzzle(start,direction,false,true)
   var b=Node3D.new()
   add_child(b)
   b.position=start
   weapons.piece(b,Vector3.ZERO,Vector3(.116,.116,.94),"ff3514",true)
   weapons.piece(b,Vector3(0,0,-.42),Vector3(.14,.14,.27),"ffac54",true)
   b.look_at(start+direction,Vector3.FORWARD if absf(direction.y)>.98 else Vector3.UP)
   shots.append([b,direction*13.,2.])
 for shot in shots.duplicate():
  var old=shot[0].position
  shot[0].position+=shot[1]*dt
  shot[2]-=dt
  var closest=Geometry3D.get_closest_point_to_segment(craft.position,old,shot[0].position)
  if closest.distance_to(craft.position)<1.45:
   hit=.32
   hp-=6 if world_zones.installed.has("composite") else 8
   weapons.burst(closest,false,false,true)
   shot[2]=0
  if shot[2]<=0:
   shot[0].queue_free()
   shots.erase(shot)

func near(p):
 return Vector2(craft.position.x-p.x,craft.position.z-p.z).length()<3.35

func clear_zone():
 if stage==3: return true
 return guns[2*stage].hp<=0 and guns[2*stage+1].hp<=0

func show_emplacement_wreck(g:Dictionary):
 g.hp=0
 g.node.hide()
 if not is_instance_valid(g.wreck):
  g.wreck=part(self,g.node.position,Vector3(2,.38,2),"211e19",2)

func restore_checkpoint():
 var saved=world_zones.read_checkpoint(checkpoint_path)
 if saved.is_empty(): return
 stage=saved.rescued
 sortie_complete=saved.completed
 for i in stage:
  survivors[i].hide()
 for gun in guns:
  if world_zones.destroyed.has(gun.id): show_emplacement_wreck(gun)
 recorder.visible=not world_zones.collected_black_boxes.has(WorldZones.DUSTBOWL_RECORDER)
 hangar.restore(self)
 trial.reset()
 hostiles.reset()
 mistfall_crew.visible=not world_zones.mistfall_rescued
 mistfall_carrying=false
 mistfall_hold=0.
 supply.reset(world_zones.ironclad_supplied)
 cloudspire_hold=0.
 citadel_hold=0.
 survey_handover_hold=0.
 harbor_launch.restore(world_zones.port_legs)
 port_moving=false

func save_checkpoint() -> Error:
 var error=world_zones.write_checkpoint(checkpoint_path,stage,sortie_complete)
 if error!=OK: push_warning("Could not save Tidehawk checkpoint: "+error_string(error))
 else: hangar.saved(self)
 return error

func mission(dt):
 port_moving=false
 var away=not FullWorld.contains_detail(Vector2(craft.position.x,craft.position.z))
 var burn=.12+speed.length()*.0025 if sortie_complete and away else .35+speed.length()*.032
 fuel-=dt*burn
 active_service=world_zones.service_pad_at(craft.position,stage) if speed.length()<3. else -1
 if active_service>=0:
  fuel=min(100.,fuel+dt*28.)
  hp=min(100.,hp+dt*22.)
  rockets=8
 if hp<=0 or fuel<=0:
  if supply.carrying or supply.hold>0.: supply.reset(world_zones.ironclad_supplied)
  if harbor_launch.travelled>0.: harbor_launch.restore(world_zones.port_legs)
  survey_handover_hold=0.
  state="AIRCRAFT LOST"
  hangar.reset_hover()
  trial.reset()
  return
 hangar.advance(self,dt)
 if sortie_complete:
  if tracking_supply():
   survey_hold=0.
   recovery_hold=0.
   mistfall_hold=0.
   if supply.advance(dt,craft.position,speed):
    world_zones.ironclad_supplied=true
    world_zones.discovered[WorldZones.IRONCLAD]=true
    if survey_rank()==WorldZones.IRONCLAD: world_zones.surveyed+=1
    save_checkpoint()
  elif tracking_mistfall():
   supply.hold=0.
   survey_hold=0.
   recovery_hold=0.
   update_mistfall_rescue(dt)
  elif tracking_recovery():
   supply.hold=0.
   mistfall_hold=0.
   survey_hold=0.
   update_recovery(dt)
  elif tracking_cloudspire():
   supply.hold=0.
   recovery_hold=0.
   mistfall_hold=0.
   survey_hold=0.
   update_cloudspire(dt)
  elif tracking_port():
   supply.hold=0.
   recovery_hold=0.
   mistfall_hold=0.
   survey_hold=0.
   update_port(dt)
  elif tracking_citadel():
   supply.hold=0.
   recovery_hold=0.
   mistfall_hold=0.
   survey_hold=0.
   update_citadel(dt)
  elif survey_handover_ready():
   update_survey_handover(dt)
  else:
   supply.hold=0.
   recovery_hold=0.
   mistfall_hold=0.
   update_survey(dt)
  if not tracking_cloudspire(): cloudspire_hold=0.
  if not tracking_citadel(): citadel_hold=0.
  cloudspire_notice=maxf(0.,cloudspire_notice-dt)
  port_notice=maxf(0.,port_notice-dt)
  citadel_notice=maxf(0.,citadel_notice-dt)
  supply.notice=maxf(0.,supply.notice-dt)
  mistfall_notice=maxf(0.,mistfall_notice-dt)
  recovery_notice=maxf(0.,recovery_notice-dt)
  return
 if near(goal()) and clear_zone() and speed.length()<3:
  winch+=dt
  if winch>=1.65:
   if stage==3:
    sortie_complete=true
    state="CREW RECOVERED"
   else:
    survivors[stage].hide()
    world_zones.discovered[stage+1]=true
    stage+=1
   winch=0.
   save_checkpoint()
 else: winch=0.

func update_recovery(dt:float):
 if not near(recorder.position) or speed.length()>=3.:
  recovery_hold=0.
  return
 recovery_hold+=dt
 if recovery_hold<RECOVERY_SECONDS: return
 recovery_hold=0.
 recovery_notice=4.
 recorder.hide()
 world_zones.discovered[WorldZones.DUSTBOWL]=true
 world_zones.collected_black_boxes[WorldZones.DUSTBOWL_RECORDER]=true
 save_checkpoint()

func update_mistfall_rescue(dt:float):
 var delta:Vector3=craft.position-mistfall_target()
 if Vector2(delta.x,delta.z).length()>5.1 or delta.y<1. or delta.y>9. or speed.length()>=3.:
  mistfall_hold=0.
  return
 mistfall_hold+=dt
 var required=MISTFALL_UNLOAD_SECONDS if mistfall_carrying else RECOVERY_SECONDS
 if mistfall_hold<required: return
 mistfall_hold=0.
 if not mistfall_carrying:
  mistfall_carrying=true
  mistfall_crew.hide()
  return
 mistfall_carrying=false
 mistfall_notice=4.
 world_zones.mistfall_rescued=true
 world_zones.discovered[WorldZones.MISTFALL]=true
 if survey_rank()==WorldZones.MISTFALL: world_zones.surveyed+=1
 save_checkpoint()

func update_survey(dt:float):
 var rank=survey_rank()
 if rank<0: return
 var delta:Vector3=craft.position-WorldZones.POSITIONS[rank]
 var limit=7.5 if rank>=WorldZones.FIRST_HIGHLAND else 3.35
 if Vector2(delta.x,delta.z).length()>=limit or speed.length()>=3.:
  survey_hold=0.
  return
 survey_hold+=dt
 if survey_hold>=1.65:
  survey_hold=0.
  world_zones.discovered[rank]=true
  world_zones.surveyed+=1
  save_checkpoint()

func _physics_process(dt):
 if state=="":
  timer+=dt
  cooldown-=dt
  hit=max(0.,hit-dt)
  reload_time-=dt
  weapons.update_particles(dt)
  resolve_impacts(dt)
  var previous=craft.position
  controls(dt)
  combat(dt)
  hostiles.advance(self,dt)
  mission(dt)
  if state=="": trial.advance(self,previous,dt)
  if world_zones.scan(craft.position): save_checkpoint()

func _process(dt):
 if benchmark:
  benchmark.tick(self)
  return
 dt=min(dt,.066)
 if state=="WORLD MAP":
  move_chart_pointer(dt)
 update_view(dt)

var air_strength=0.
func vegetation(hub:Vector3,strength:float,focus:Vector3,budget=1):
 air_strength=strength
 RenderingServer.global_shader_parameter_set("rotor_air",Vector4(hub.x,hub.y,hub.z,strength))
 var wind=atmosphere.COAST_WIND.normalized()+atmosphere.weather_wind.limit_length(1.25)
 RenderingServer.global_shader_parameter_set("coastal_air",wind)
 meadow.visible=strength>=0.
 if meadow.visible: meadow.stream(self,focus,budget)

func populate_forest(budget=2):
 forest.visible=state!="GROVE TEST"
 if forest.visible: forest.stream(self,cam.position,budget)

func update_view(dt):
 trial.refresh(self)
 roads.history.tick(craft.position,dt)
 var hq_light="65d1bb" if world_zones.survey_delivered else ("ffbe63" if survey_handover_ready() else "af9878")
 hq_operations_lamp.material_override=material(hq_light,true)
 var linked=world_zones.cloudspire_links
 var show_relays=tracking_cloudspire()
 for i in cloudspire_gates.size():
  cloudspire_gates[i].visible=show_relays and i==linked
  cloudspire_lamps[i].material_override=material("59eac0" if i<linked else "ff9c40",true)
 var show_launch=tracking_port()
 for i in harbor_launch.lamps.size():
  var lamp="54d6a3" if i<world_zones.port_legs else ("ffbb5d" if i==world_zones.port_legs and show_launch else "ba7a36")
  harbor_launch.lamps[i].material_override=material(lamp,true)
 var show_citadel=tracking_citadel()
 for i in citadel.beacons.size():
  var lamp="54d6a3" if i<world_zones.citadel_stops else ("ffbb5d" if i==world_zones.citadel_stops and show_citadel else "b38b53")
  citadel.beacons[i].material_override=material(lamp,true)
 supply.update_visual(dt if state=="" else 0.,craft,speed,full_world,state!="AIRCRAFT LOST")
 var gorge_winch=mistfall_hold>0. and not mistfall_carrying
 recovery_cable.visible=(recovery_hold>0. or gorge_winch) and state!="AIRCRAFT LOST"
 if recovery_cable.visible:
  var hook=craft.to_global(Vector3(0,-.72,.18))
  var target:Vector3=mistfall_crew.position if gorge_winch else recorder.position
  var progress=mistfall_hold if gorge_winch else recovery_hold
  var deployed=clampf(progress/.65,0.,1.)
  var cable=hook.lerp(target,deployed)-hook
  recovery_cable.position=hook+cable*.5
  recovery_cable.quaternion=Quaternion(Vector3.UP,cable.normalized())
  recovery_cable.scale.y=cable.length()
 full_world.refresh(craft.position)
 engine.pitch_scale=.88+minf(speed.length(),34.)*.023
 rotor.rotation.y+=dt*MAIN_ROTOR_SPEED
 tail.rotation.x+=dt*TAIL_ROTOR_SPEED
 update_camera(dt)
 populate_forest()
 weather.advance(dt if state=="" else 0.,craft.position,cam.position)
 atmosphere.weather_wind=Vector2(CoastalWeather.STREAK_VELOCITY.x,CoastalWeather.STREAK_VELOCITY.z)*weather.intensity*.24
 var air_pose=craft.get_global_transform_interpolated() if is_physics_processing() else craft.global_transform
 var strength=0. if state=="AIRCRAFT LOST" else 1.
 if state!="GROVE TEST": vegetation(air_pose*rotor.position,strength,air_pose.origin)
 atmosphere.update_effects(0. if state in ["PAUSED","WORLD MAP"] else dt,craft,speed)
 harbor_launch.update_water(sea_material,atmosphere.elapsed,dt if state in ["","AIRCRAFT LOST"] else 0.,port_moving)
 heat_haze.update_effects(cam,craft,speed,atmosphere.plumes,atmosphere.elapsed)
 leaves.set_shader_parameter("wash_frame",atmosphere.wash_frame)
 leaves.set_shader_parameter("wash_flow",atmosphere.wash_flow)
 leaves.set_shader_parameter("wash_lean",atmosphere.wash_lean)
 leaves.set_shader_parameter("wash_time",atmosphere.elapsed)
 hud.queue_redraw()

func update_camera(dt:float):
 var pose=craft.get_global_transform_interpolated() if is_physics_processing() else craft.global_transform
 var heading=pose.basis.get_euler().y
 var outside=not FullWorld.contains_detail(Vector2(pose.origin.x,pose.origin.z))
 var mode=CameraMode.TACTICAL if state=="TIDEHAWK" else camera_mode
 var forward_view=mode!=CameraMode.TACTICAL
 mist_material.set_shader_parameter("forward_view",forward_view)
 cam.fov=[32.,52.,63.][mode]
 var view_depth=780. if outside or forward_view else 140.
 reflected.fov=cam.fov
 var mirror_depth=420. if outside or forward_view else 140.
 var reflection_size=Vector2i(get_viewport().get_visible_rect().size/2.5)
 if mirror.size!=reflection_size: mirror.size=reflection_size
 # Move the water's mesh bounds with the aircraft while sampling waves in world space.
 sea.position=Vector3(pose.origin.x,0.,pose.origin.z)
 var spread=820. if forward_view else (580. if outside else 110.)
 var cruise_scale=smoothstep(12.,Motion.TOP_SPEED,speed.length())
 var focus=pose.origin+speed.limit_length(26.)*.29-Vector3.UP*2.3
 var offset=Vector3(0.,24.,27.)*(1.+cruise_scale*.75)
 if state=="TIDEHAWK":
  focus=pose.origin
  offset=Vector3(7.,7.6,-10.)
 elif mode==CameraMode.CHASE:
  camera_heading=lerp_angle(camera_heading,heading,1.-exp(-dt*8.))
  var forward=Vector3.FORWARD.rotated(Vector3.UP,camera_heading)
  focus=pose.origin+forward*(3.1+4.*cruise_scale)+Vector3.UP*.25
  offset=Vector3.UP*(5.4+3.*cruise_scale)-forward*(13.5+11.*cruise_scale)
 elif mode==CameraMode.NOSE:
  var nose=pose*Vector3(0.,.22,-2.64)
  nose.y=maxf(nose.y,maxf(roof_at(Vector2(nose.x,nose.z)).end.y,height(nose.x,nose.z))+1.1)
  var forward=Vector3.FORWARD.rotated(Vector3.UP,heading)
  focus=nose+forward*22.-Vector3.UP*5.1
  offset=nose-focus
 if state!="TIDEHAWK" and mode!=CameraMode.NOSE and (outside or forward_view):
  var under_focus=maxf(height(focus.x,focus.z),roof_at(Vector2(focus.x,focus.z)).end.y)
  focus.y=maxf(focus.y,under_focus+.8)
  # Keep the sightline above ridges between the aircraft and the camera.
  for sample in range(1,7):
   var fraction=float(sample)/6.
   var point=focus+offset*fraction
   var surface=maxf(height(point.x,point.z),roof_at(Vector2(point.x,point.z)).end.y)
   var clearance=surface+.8-point.y
   offset.y+=maxf(0.,clearance/fraction)
 cam.position=focus+offset
 cam.look_at(focus)
 if not forward_view and state!="TIDEHAWK":
  var size=get_viewport().get_visible_rect().size
  var reach=tactical_water_reach(cam.transform,sea.position,cam.fov,size.aspect())
  view_depth=maxf(view_depth,reach.x)
  mirror_depth=maxf(mirror_depth,reach.x)
  # tide.gdshader maps the edge to 26 + outer_span metres.
  spread=maxf(spread,reach.y-26.)
 cam.far=view_depth
 reflected.far=mirror_depth
 sea_material.set_shader_parameter("outer_span",spread)
 if spread+26.>sea.custom_aabb.end.x:
  var radius=ceilf((spread+26.)/100.)*100.
  sea.custom_aabb=AABB(Vector3(-radius,-1.,-radius),Vector3(radius*2.,2.,radius*2.))
 var across_water=Vector3(1.,-1.,1.)
 reflected.position=cam.position*across_water
 reflected.look_at(focus*across_water)

# Tactical view has no roll. Intersect both screen edges with a plane
# below the wave troughs. The ray parameter measures camera depth, while
# the square ocean mesh needs the largest horizontal offset from its centre.
static func tactical_water_reach(view:Transform3D,center:Vector3,fov:float,aspect:float) -> Vector2:
 var half_height=tan(deg_to_rad(fov)*.5)
 var right=view.basis.x.abs()*half_height*aspect
 var depth=0.
 var radius=0.
 for side in [-1.,1.]:
  var ray=-view.basis.z+view.basis.y*(side*half_height)
  var distance=(view.origin.y+1.)/maxf(-ray.y,.001)
  var extent=(view.origin-center+ray*distance).abs()+right*distance
  radius=maxf(radius,maxf(extent.x,extent.z))
  depth=maxf(depth,distance)
 return Vector2(depth+8.,radius+4.)

func camera_button_rect() -> Rect2:
 return Rect2(hud.size.x-274.,244.,168.,62.)

func guide_position(point:Vector3,limits:Rect2) -> Vector2:
 var projected=cam.unproject_position(point)
 if cam.is_position_behind(point):
  var relative=cam.to_local(point)
  var horizontal=clampf(relative.x/maxf(8.,relative.z),-1.,1.)
  projected=Vector2(limits.get_center().x+horizontal*limits.size.x*.5,limits.end.y)
 return projected.clamp(limits.position,limits.end)

func label(p,t,size=20,color=Color.WHITE,center=false):
 var font=ThemeDB.fallback_font
 if center: p.x-=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
 hud.draw_string_outline(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color(0,0,0,.63))
 hud.draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func ring(p,r,c):
 hud.draw_arc(p,r,0,TAU,64,c,2.5,true)

func title_button(index:int) -> Rect2:
 var widths=[232.,192.,186.,184.,192.]
 var left=(hud.size.x-1034.)*.5
 for previous in index: left+=widths[previous]+12.
 return Rect2(left,hud.size.y-91.,widths[index],53.)

func hangar_button_rect() -> Rect2:
 return title_button(1) if state=="TIDEHAWK" else hangar.button()

func settings_button_rect() -> Rect2:
 return title_button(2) if state=="TIDEHAWK" else preferences.button(self)

func draw_title():
 title_art.backdrop(hud)
 var area=Rect2((hud.size.x-1090.)*.5,hud.size.y-114.,1090.,114.)
 title_art.paper(hud,area)
 var captions=["LAUNCH  /  A","HQ HANGAR  /  RB","SETTINGS  /  LB","GROVE TEST  /  X","CHANGELOG  /  Y"]
 for index in captions.size():
  title_art.button(hud,title_button(index),captions[index],index==0)
 title_art.caption(hud,area.position+Vector2(0.,100.),release_label(0),16,area.size.x)

func display():
 if benchmark:
  benchmark.draw(self)
  return
 var w=hud.size.x
 var h=hud.size.y
 var dark=Color(.018,.055,.074,.77)
 var mid=Vector2(w,h)/2
 if hangar.opened:
  hangar.draw(self)
  return
 if preferences.opened:
  preferences.draw(self)
  return
 if changelog_open:
  display_changelog()
  return
 if state=="WORLD MAP":
  display_world_map()
  return
 if state=="TIDEHAWK":
  draw_title()
  return
 if state!="":
  hud.draw_rect(Rect2(0,0,w,h),Color(.01,.04,.065,.25))
  hud.draw_rect(Rect2(0,h-217,w,217),dark)
  hud.draw_rect(Rect2(58,h-189,65,5),GOLD)
  label(Vector2(58,h-147),"KESTREL SOUND   /   "+release_label(0),19,BLUE)
  if state=="PAUSED":
   var service=hangar.button()
   hud.draw_rect(service,Color("12333e"))
   hud.draw_rect(service,GOLD,false,2.)
   label(service.get_center()+Vector2(0,7),"HQ HANGAR   /   RB",20,GOLD,true)
   var options=preferences.button(self)
   hud.draw_rect(options,Color("12333e"))
   hud.draw_rect(options,BLUE,false,2.)
   label(options.get_center()+Vector2(0,7),"SETTINGS   /   LB",21,BLUE,true)
  var notes=changelog_button_rect()
  hud.draw_rect(notes,Color("17404b"))
  label(notes.get_center()+Vector2(0,6),"CHANGELOG  /  Y",18,Color.WHITE,true)
  label(Vector2(54,h-76),state,57)
  var prompt="Clear the guns. Hover over each crew. Return to base."
  if state=="AIRCRAFT LOST": prompt=("" if hp>0. else hostiles.cause())+"Continue from %s. Destroyed targets stay destroyed."%world_zones.pad_name(world_zones.nearest_pad(craft.position,stage)) if sortie_complete else "Restart at Tidehawk Atoll from your last checkpoint."
  elif sortie_complete and survey_rank()>=0: prompt="All crews recovered. Clear hostile sites to open their pads, or follow the gold marker."
  elif state=="SURVEY DELIVERED": prompt="%d survey sites logged. %d Kestrel crews home."%[world_zones.surveyed,stage]
  elif survey_handover_ready(): prompt="Return to Tidehawk Atoll to hand over the mainland survey."
  elif sortie_complete: prompt="Mainland survey on file. Continue in free flight."
  label(Vector2(58,h-34),prompt,21)
  var button=Rect2(w-337,h-140,278,78)
  hud.draw_rect(button,GOLD)
  hud.draw_string(ThemeDB.fallback_font,button.position+Vector2(0,49),"CONTINUE    /    A" if state in ["PAUSED","CREW RECOVERED","SURVEY DELIVERED"] else "RETRY    /    A",HORIZONTAL_ALIGNMENT_CENTER,278,24,Color("122127"))
  return
 if hit>0: hud.draw_rect(Rect2(0,0,w,h),Color(1,.07,.01,hit))
 hud.draw_rect(Rect2(32,24,314,86),dark)
 for i in 2:
  var amount=[hp,fuel][i]
  var c=RED if amount<25 else [BLUE,GOLD][i]
  label(Vector2(49,58+i*34),["HULL","FUEL"][i],17,c)
  hud.draw_rect(Rect2(117,46+i*34,158,9),Color("45585b"))
  hud.draw_rect(Rect2(117,46+i*34,1.58*amount,9),c)
  label(Vector2(286,58+i*34),str(ceili(amount)),16)
 if weather.intensity>.28:
  hud.draw_rect(Rect2(32.,115.,168.,30.),dark)
  label(Vector2(46.,137.),"COASTAL SQUALL",15,BLUE)
 var supplying=tracking_supply()
 var gorge=tracking_mistfall()
 var recovering=tracking_recovery()
 var relaying=tracking_cloudspire()
 var escorting=tracking_port()
 var scanning=tracking_citadel()
 var handing_over=survey_handover_ready()
 var surveying=survey_rank()>=0
 var zone=WorldZones.NAMES[goal_rank()]
 var task="FREE FLIGHT" if sortie_complete else ("RETURN TO BASE" if stage==3 else ("HOVER OVER CREW" if clear_zone() else "CLEAR GUNS"))
 if supplying: task="DELIVER SUPPLIES" if supply.carrying else "LIFT SUPPLIES"
 elif gorge: task="DELIVER CREW" if mistfall_carrying else "WINCH CREW"
 elif recovering: task="RECOVER BLACK BOX"
 elif relaying: task="LINK RELAY" if world_zones.cloudspire_links<WorldZones.CLOUDSPIRE_RELAY_COUNT else "ACTIVATE NETWORK"
 elif escorting: task="ESCORT SURVEY LAUNCH"
 elif scanning: task="SCAN ROOFTOP" if world_zones.citadel_stops<WorldZones.CITADEL_ROOF_COUNT else "SUBMIT SURVEY"
 elif surveying: task="SURVEY BEACON"
 elif handing_over: task="DELIVER SURVEY"
 var objective="%s   /   %s   /   %d m"%[task,zone.to_upper(),roundi((craft.position-goal()).length())]
 var title_width=ThemeDB.fallback_font.get_string_size(objective,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
 var title_size=mini(24,floori(maxf(220.,w-720.)*24./maxf(1.,title_width)))
 label(Vector2(mid.x,50),objective,title_size,GOLD,true)
 var status="CREWS    %d / 3"%stage
 if sortie_complete: status="SURVEYS    %d / %d"%[world_zones.surveyed,WorldZones.SURVEY_COUNT]
 if active_service>=0: status="PAD SERVICES ACTIVE"
 if supplying: status="STEADY THE LOAD OVER THE PASS PAD" if supply.carrying else "HOVER OVER THE STAGING CRATE"
 elif supply.notice>0.: status="IRONCLAD SUPPLIES DELIVERED"
 elif gorge: status="HOVER AT THE RELAY PAD" if mistfall_carrying else "HOVER OVER THE RIVER PLATFORM"
 elif mistfall_notice>0.: status="MISTFALL CREW DELIVERED"
 elif recovering: status="HOVER OVER THE WRECK"
 elif recovery_notice>0.: status="FLIGHT RECORDER RECOVERED"
 elif relaying:
  var count=world_zones.cloudspire_links
  status="FLY THROUGH RELAY %d / %d"%[count+1,WorldZones.CLOUDSPIRE_RELAY_COUNT] if count<WorldZones.CLOUDSPIRE_RELAY_COUNT else "HOVER OVER THE SUMMIT PAD"
 elif cloudspire_notice>0.: status="CLOUDSPIRE NETWORK ONLINE"
 elif escorting:
  status="HOLD FORMATION" if harbor_launch.in_formation(craft.position) else "FLY CLOSE ABOVE THE LAUNCH"
  status+="   /   LEG %d OF %d"%[world_zones.port_legs+1,WorldZones.PORT_LEG_COUNT]
 elif port_notice>0.: status="HARBOR SURVEY COMPLETE"
 elif scanning:
  var next=world_zones.citadel_stops
  status="HOVER OVER "+CitadelDistrict.ROOF_NAMES[next].to_upper()+"   /   %d OF %d"%[next+1,WorldZones.CITADEL_ROOF_COUNT] if next<WorldZones.CITADEL_ROOF_COUNT else "HOVER OVER THE CIVIC PAD"
 elif citadel_notice>0.: status="CITADEL SURVEY COMPLETE"
 elif handing_over: status="HOVER OVER THE HQ PAD TO HAND OVER THE SURVEY"
 label(Vector2(mid.x,80),status,17,Color.WHITE,true)
 var hold=survey_hold if surveying else winch
 if supplying: hold=supply.hold*1.65/supply.required_time()
 elif gorge: hold=mistfall_hold*1.65/(MISTFALL_UNLOAD_SECONDS if mistfall_carrying else RECOVERY_SECONDS)
 elif recovering: hold=recovery_hold*1.65/RECOVERY_SECONDS
 elif relaying: hold=cloudspire_hold*1.65/CLOUDSPIRE_TERMINAL_TIME
 elif escorting: hold=1.65*harbor_launch.travelled/harbor_launch.leg_lengths[harbor_launch.leg]
 elif scanning: hold=1.65*citadel_hold/CitadelDistrict.HOVER_SECONDS
 elif handing_over: hold=1.65*survey_handover_hold/SURVEY_HANDOVER_SECONDS
 if hold>0: hud.draw_rect(Rect2(mid.x-90,95,180*hold/1.65,7),BLUE)
 var radar=Vector2(w-190,105)
 hud.draw_circle(radar,78,dark)
 ring(radar,78,BLUE)
 label(radar+Vector2(0,101),"WORLD MAP",15,BLUE,true)
 for rank in WorldZones.POSITIONS.size():
  if rank!=goal_rank() and not world_zones.discovered[rank]: continue
  var destination:Vector3=goal() if rank==goal_rank() else WorldZones.POSITIONS[rank]
  var relative=destination-craft.position
  var blip=Vector2(relative.x,relative.z)*1.65
  if rank!=goal_rank() and blip.length()>65.: continue
  var loc=radar+blip.limit_length(65.)
  hud.draw_circle(loc,5,GOLD if rank==goal_rank() else Color.GRAY)
  if rank==goal_rank(): ring(loc,10,GOLD)
 if trial.index==0 and timer>=trial.until: hangar.flight_hud(self,radar)
 trial.draw_hud(self,radar)
 hostiles.draw_hud(self,radar)
 if world_zones.waypoint!=null:
  var relative:Vector2=world_zones.waypoint-Vector2(craft.position.x,craft.position.z)
  var pin_offset=(relative*1.65).limit_length(64.)
  draw_waypoint_pin(radar+pin_offset,6.)
  label(radar+Vector2(0,124),"WAYPOINT  "+distance_text(relative.length()),15,PIN,true)
 hud.draw_circle(radar,4,BLUE)
 var heading=Vector3.FORWARD.rotated(Vector3.UP,craft.rotation.y)
 hud.draw_line(radar,radar+Vector2(heading.x,heading.z)*11.,BLUE,2.,true)
 if pad<0: label(Vector2(w-65,63),"II",30,Color.WHITE,true)
 var dest=guide_position(goal()+Vector3.UP*1.6,Rect2(55.,154.,w-110.,h-224.))
 ring(dest,23+3*sin(timer*4),GOLD)
 label(dest+Vector2(0,6),"H" if goal_rank()==0 else "+",20,GOLD,true)
 if world_zones.waypoint!=null:
  var pin:Vector2=world_zones.waypoint
  var projected=Vector3(pin.x,maxf(0.,height(pin.x,pin.y))+1.5,pin.y)
  var hud_pin=guide_position(projected,Rect2(48.,154.,w-96.,h-240.))
  # Keep the objective readable when both guides point to the same site.
  if hud_pin.distance_to(dest)<32.:
   hud_pin.y=dest.y-35. if dest.y>189. else dest.y+35.
  draw_waypoint_pin(hud_pin,11.)
 for g in guns:
  if g.hp>0 and craft.position.distance_to(g.node.position)<18:
   var marker:Vector3=g.node.position+Vector3.UP*2
   if not cam.is_position_behind(marker):
    var pos=cam.unproject_position(marker)
    hud.draw_rect(Rect2(pos.x-21,pos.y,g.hp*7,5),RED)
 var fixed_sight=not locked and camera_mode!=CameraMode.TACTICAL
 if fixed_sight or not cam.is_position_behind(aim_point):
  var sight=sight_pixel() if fixed_sight else cam.unproject_position(aim_point)
  if sight.y>115 and sight.y<h-52 and sight.x>70 and sight.x<w-70:
   var c=GOLD if locked else Color(1,1,1,.64)
   for j in 4:
    var axis=Vector2.RIGHT.rotated(j*PI/2.)
    hud.draw_line(sight+axis*7,sight+axis*16,Color(0.,.045,.055,.72),4.,true)
    hud.draw_line(sight+axis*8,sight+axis*15,c,2.,true)
 var agl=craft.position.y-atmosphere.ground_at(Vector2(craft.position.x,craft.position.z))
 hud.draw_rect(Rect2(32,153,211,36),dark)
 label(Vector2(47,178),"AGL  %.1f m    %+.1f"%[agl,altitude_trim],17,BLUE)
 if pad>=0:
  label(Vector2(47,214),"ROCKETS  %d"%rockets,17,GOLD)
  return
 for i in 2:
  var base=stick_center(i)
  var accent=BLUE if i==0 else GOLD
  hud.draw_circle(base,91,Color(.02,.07,.08,.48))
  ring(base,91,Color(accent,.72))
  for axis in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
   hud.draw_line(base+axis*73.,base+axis*86.,accent,3.,true)
  hud.draw_circle(base+(stick if i==0 else right_stick)*60.,30.,Color(accent,.72))
  label(base+Vector2(0,122),["MOVE  /  STRAFE","TURN  /  ALTITUDE"][i],17,Color.WHITE,true)
 for i in 2:
  var p=weapon_center(TouchRole.GUN+i)
  hud.draw_circle(p,54,dark)
  ring(p,54,[BLUE,GOLD][i])
  label(p+Vector2(0,7),["GUN","RKT  "+str(rockets)][i],19,Color.WHITE,true)
 var camera_button=camera_button_rect()
 hud.draw_rect(camera_button,dark)
 hud.draw_rect(camera_button,Color(.46,.98,.93,.6),false,1.5)
 label(camera_button.get_center()+Vector2(0.,-7.),"VIEW  /  R3",14.,BLUE,true)
 label(camera_button.get_center()+Vector2(0.,17.),CAMERA_NAMES[camera_mode],19.,Color.WHITE,true)

func release_label(page:int) -> String:
 if release_history.is_empty(): return "BUILD UNKNOWN"
 var release:Dictionary=release_history[page]
 return "VERSION %s   ·   BUILD %d"%[release.version,release.build]

func change_changelog_page(delta:int):
 changelog_page=clampi(changelog_page+delta,0,release_history.size()-1)

func changelog_button_rect() -> Rect2:
 if state=="TIDEHAWK": return title_button(4)
 return Rect2(hud.size.x-337.,hud.size.y-202.,278.,48.)

func changelog_close_rect() -> Rect2:
 return Rect2(hud.size.x-224.,42.,170.,54.)

func changelog_page_rect(delta:int) -> Rect2:
 var x=54. if delta<0 else hud.size.x-250.
 return Rect2(x,hud.size.y-99.,196.,54.)

func display_changelog():
 hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.024,.071,.096,.98))
 label(Vector2(54,90),"CHANGELOG",46)
 label(Vector2(56,142),release_label(changelog_page),23,BLUE)
 var close=changelog_close_rect()
 hud.draw_rect(close,Color("17404b"))
 label(close.get_center()+Vector2(0,7),"BACK  /  B",20,Color.WHITE,true)
 var release:Dictionary=release_history[changelog_page]
 var y=218.
 for change in release.changes:
  hud.draw_circle(Vector2(61.,y-7.),4.,GOLD)
  var paragraph=TextParagraph.new()
  paragraph.add_string(change,ThemeDB.fallback_font,25)
  paragraph.width=hud.size.x-160.
  paragraph.draw(hud.get_canvas_item(),Vector2(82.,y-29.))
  y+=paragraph.get_size().y+30.
 for delta in [-1,1]:
  var button=changelog_page_rect(delta)
  var enabled=changelog_page+delta>=0 and changelog_page+delta<release_history.size()
  hud.draw_rect(button,Color("17404b") if enabled else Color("152832"))
  label(button.get_center()+Vector2(0,7),"NEWER  ←" if delta<0 else "OLDER  →",19,Color.WHITE if enabled else Color("8199a4"),true)
 label(Vector2(hud.size.x*.5,hud.size.y-64.),"%d / %d"%[changelog_page+1,release_history.size()],20,BLUE,true)

func map_close_rect() -> Rect2:
 return Rect2(hud.size.x-194,40,150,58)

func map_chart_rect() -> Rect2:
 return Rect2(44,151,hud.size.x*.62-58,hud.size.y-315)

func chart_toggle_rect() -> Rect2:
 return Rect2(hud.size.x-415.,40,208.,58.)

func district_toggle_rect() -> Rect2:
 return Rect2(hud.size.x-596.,40.,168.,58.)

func district_chart_available() -> bool:
 return district_chart or (not regional_chart and map_selection==WorldZones.CITADEL and (world_zones.discovered[WorldZones.CITADEL] or citadel_available()))

func map_rank_visible(rank:int) -> bool:
 if district_chart: return rank==WorldZones.CITADEL
 return (rank<WorldZones.FIRST_HIGHLAND) if regional_chart else (rank==0 or rank>=WorldZones.FIRST_HIGHLAND)

func handle_chart_input(event:InputEvent,tap:bool,close:bool):
 var key=event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
 var button=event.button_index if event is InputEventJoypadButton and event.pressed else -1
 if close or (tap and map_close_rect().has_point(event.position)):
  chart_touch=-1
  state=""
  return
 if key==KEY_TAB or button==JOY_BUTTON_Y or (tap and chart_toggle_rect().has_point(event.position)):
  district_chart=false
  regional_chart=not regional_chart
  reset_chart_view()
  return
 if regional_chart and (key==KEY_T or button==JOY_BUTTON_RIGHT_STICK or (tap and trial.button(self).has_point(event.position))):
  trial.focus(self)
  return
 if regional_chart and not world_zones.found_caches.is_empty() and (key==KEY_L or button==JOY_BUTTON_LEFT_STICK or (tap and district_toggle_rect().has_point(event.position))):
  hangar.cycle(self)
  return
 if district_chart_available() and (key==KEY_D or button==JOY_BUTTON_LEFT_STICK or (tap and district_toggle_rect().has_point(event.position))):
  district_chart=not district_chart
  select_chart_rank(WorldZones.CITADEL)
  reset_chart_view()
  return
 if key==KEY_W or button==JOY_BUTTON_X or (tap and waypoint_button_rect().has_point(event.position)):
  set_chart_waypoint()
  return
 if key==KEY_BACKSPACE or button==JOY_BUTTON_B or (tap and clear_waypoint_rect().has_point(event.position)):
  clear_waypoint()
  return
 if key==KEY_EQUAL or button==JOY_BUTTON_RIGHT_SHOULDER or (tap and zoom_button_rect(1).has_point(event.position)):
  zoom_chart(1)
  return
 if key==KEY_MINUS or button==JOY_BUTTON_LEFT_SHOULDER or (tap and zoom_button_rect(-1).has_point(event.position)):
  zoom_chart(-1)
  return
 if key==KEY_HOME or button==JOY_BUTTON_RIGHT_STICK or (tap and recenter_chart_rect().has_point(event.position)):
  center_chart_on_craft()
  return
 if key==KEY_ENTER or button==JOY_BUTTON_A or (tap and travel_button_rect().has_point(event.position)):
  if travel_to(map_selection) and button==JOY_BUTTON_A: suppress_map_confirm=true
  return
 if key in [KEY_LEFT,KEY_UP] or button in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP]:
  move_map_selection(-1)
 elif key in [KEY_RIGHT,KEY_DOWN] or button in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN]:
  move_map_selection(1)
 elif event is InputEventScreenTouch:
  if tap and chart_touch<0 and map_chart_rect().has_point(event.position):
   chart_touch=event.index
   chart_touch_start=event.position
   chart_dragged=false
  elif not tap and event.index==chart_touch:
   chart_touch=-1
   if not chart_dragged and map_chart_rect().has_point(event.position): select_chart_point(event.position)
 elif event is InputEventScreenDrag and event.index==chart_touch:
  if not chart_dragged and event.position.distance_to(chart_touch_start)<9.: return
  var delta:Vector2=event.relative if chart_dragged else event.position-chart_touch_start
  chart_dragged=true
  chart_pan-=delta/chart_scale(map_chart_rect())
  bound_chart_pan()

func reset_chart_view():
 chart_zoom=1.
 chart_pan=Vector2.ZERO
 chart_touch=-1
 if map_selection<0 or not map_rank_visible(map_selection): map_selection=0
 select_chart_rank(map_selection)

func select_chart_rank(rank:int):
 map_selection=rank
 var point:Vector3=WorldZones.POSITIONS[rank]
 if rank==WorldZones.CITADEL and citadel_available(): point=citadel_target()
 chart_cursor=Vector2(point.x,point.z)

func select_chart_point(position:Vector2):
 if regional_chart and chart_screen(trial.start()).distance_to(position)<11.:
  trial.focus(self)
  return
 if hangar.chart_icons(self,position): return
 var closest=18.
 var selected=-1
 for rank in WorldZones.POSITIONS.size():
  if not map_rank_visible(rank): continue
  var marker=map_marker(rank)
  if not map_chart_rect().has_point(marker): continue
  var distance=marker.distance_to(position)
  if distance<closest:
   closest=distance
   selected=rank
 if selected>=0:
  select_chart_rank(selected)
 else:
  map_selection=-1
  if world_zones.waypoint!=null and chart_screen(world_zones.waypoint).distance_to(position)<12.:
   chart_cursor=world_zones.waypoint
  else:
   var bounds=chart_bounds().intersection(WorldZones.FOOTPRINT) if district_chart else WorldZones.FOOTPRINT
   chart_cursor=chart_world(position).clamp(bounds.position,bounds.end)
   if district_chart:
    for roof in citadel.rooftops:
     var roof_point=Vector2(roof.x,roof.z)
     if chart_screen(roof_point).distance_to(position)<11.:
      chart_cursor=roof_point
      break

func move_map_selection(delta:int):
 var selected=map_selection if map_selection>=0 else 0
 for _step in WorldZones.POSITIONS.size():
  selected=posmod(selected+delta,WorldZones.POSITIONS.size())
  if map_rank_visible(selected):
   select_chart_rank(selected)
   reveal_chart_cursor()
   return

func move_chart_pointer(dt:float):
 if pad<0: return
 var axis=Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
 if axis.length()<.20: return
 map_selection=-1
 var bounds=chart_bounds().intersection(WorldZones.FOOTPRINT)
 chart_cursor=(chart_cursor+axis.limit_length()*dt*380./chart_scale(map_chart_rect())).clamp(bounds.position,bounds.end)
 reveal_chart_cursor()

func chart_bounds() -> Rect2:
 if district_chart: return Rect2(citadel.center+CitadelDistrict.CHART_EXTENT.position,CitadelDistrict.CHART_EXTENT.size)
 if regional_chart: return Rect2(MAP_CENTER-MAP_SPAN*.5,MAP_SPAN)
 return WorldZones.FOOTPRINT.grow(80.)

func chart_center() -> Vector2:
 return chart_bounds().get_center()+chart_pan

func chart_screen(point:Vector2) -> Vector2:
 var chart=map_chart_rect()
 return chart.get_center()+(point-chart_center())*chart_scale(chart)

func chart_world(point:Vector2) -> Vector2:
 var chart=map_chart_rect()
 return chart_center()+(point-chart.get_center())/chart_scale(chart)

func map_marker(rank:int) -> Vector2:
 var point:Vector3=WorldZones.POSITIONS[rank]
 return chart_screen(Vector2(point.x,point.z))

func chart_scale(chart:Rect2) -> float:
 var span=chart_bounds().size
 return minf(chart.size.x/span.x,chart.size.y/span.y)*chart_zoom

func bound_chart_pan():
 var bounds=chart_bounds()
 var chart=map_chart_rect()
 var extent=(bounds.size-chart.size/chart_scale(chart)).max(Vector2.ZERO)*.5
 chart_pan=chart_pan.clamp(-extent,extent)

func reveal_chart_cursor():
 var chart=map_chart_rect()
 var screen=chart_screen(chart_cursor)
 var safe=screen.clamp(chart.position+Vector2.ONE*28.,chart.end-Vector2.ONE*28.)
 chart_pan+=(screen-safe)/chart_scale(chart)
 bound_chart_pan()

func zoom_chart(direction:int):
 var chart=map_chart_rect()
 var anchor=chart_screen(chart_cursor)
 if not chart.has_point(anchor): anchor=chart.get_center()
 var fixed=chart_world(anchor)
 chart_zoom=clampf(chart_zoom*pow(1.5,direction),1.,5.0625)
 chart_pan+=fixed-chart_world(anchor)
 bound_chart_pan()

func center_chart_on_craft():
 var point=Vector2(craft.position.x,craft.position.z)
 if not chart_bounds().has_point(point):
  if district_chart: chart_zoom=1.
  district_chart=false
  regional_chart=false
 chart_pan=point-chart_bounds().get_center()
 bound_chart_pan()

func set_chart_waypoint():
 if WorldZones.waypoint_in_world(chart_cursor) and (world_zones.waypoint==null or chart_cursor!=world_zones.waypoint):
  world_zones.waypoint=chart_cursor
  save_checkpoint()

func clear_waypoint():
 if world_zones.waypoint==null: return
 world_zones.waypoint=null
 save_checkpoint()

func travel_button_rect() -> Rect2:
 var chart=map_chart_rect()
 return Rect2(chart.end.x-202.,chart.end.y+19.,188.,43.)

func waypoint_button_rect() -> Rect2:
 var chart=map_chart_rect()
 var width=188. if world_zones.waypoint==null else 132.
 return Rect2(chart.end.x-202.,chart.end.y+68.,width,43.)

func clear_waypoint_rect() -> Rect2:
 if world_zones.waypoint==null: return Rect2()
 var chart=map_chart_rect()
 return Rect2(chart.end.x-66.,chart.end.y+68.,52.,43.)

func recenter_chart_rect() -> Rect2:
 var chart=map_chart_rect()
 return Rect2(chart.end.x-183.,chart.position.y+10.,80.,37.)

func zoom_button_rect(direction:int) -> Rect2:
 var chart=map_chart_rect()
 return Rect2(chart.end.x-(54. if direction>0 else 99.),chart.position.y+10.,40.,37.)

# The map and the actual jump share the same guard, including tap and gamepad.
func travel_blocker(rank:int) -> String:
 if mistfall_carrying: return "Deliver the Mistfall crew before travelling."
 if supply.carrying: return "Deliver the Ironclad supplies before travelling."
 if rank<0: return "Select a service pad to travel."
 if sortie_complete and world_zones.contested(rank): return "Destroy every target here to open this pad."
 if rank>=WorldZones.FIRST_SURVEY and rank<WorldZones.FIRST_HIGHLAND and not world_zones.pad_unlocked(rank,stage):
  return "Reach this survey beacon by flying."
 if not world_zones.pad_unlocked(rank,stage):
  return "Survey the beacon to unlock this pad." if rank>=WorldZones.FIRST_HIGHLAND else "Rescue the crew to unlock this pad."
 var source=world_zones.service_pad_at(craft.position,stage)
 if source==rank: return "You are already at this pad."
 if source<0 or speed.length()>=3.:
  return "Slow down over HQ, an open pad or a camp."
 if source!=0 and rank!=0: return "Travel through Tidehawk Atoll."
 if hp<=0. or fuel<=0. or winch>0. or not shots.is_empty() or not weapons.missiles.is_empty() or hostiles.engaged():
  return "Travel is unavailable during combat or rescue."
 var destination:Vector3=WorldZones.POSITIONS[rank]+Vector3.UP*5.
 if rank>=WorldZones.FIRST_SURVEY: destination.y=atmosphere.ground_at(Vector2(destination.x,destination.z))+5.
 for gun in guns:
  if gun.hp>0 and (gun.node.position.distance_to(craft.position)<20. or gun.node.position.distance_to(destination)<20.):
   return "Hostile guns are in range."
 return ""

func travel_to(rank:int) -> bool:
 if state!="WORLD MAP" or not travel_blocker(rank).is_empty(): return false
 place_at(rank)
 save_checkpoint()
 state=""
 return true

# Continue from the closest open pad without reloading the world.
func respawn():
 var rank=world_zones.nearest_pad(craft.position,stage)
 restore_checkpoint()
 hostiles.reset()
 for shot in shots: shot[0].queue_free()
 shots.clear()
 for shot in weapons.missiles: shot.body.queue_free()
 weapons.missiles.clear()
 hp=100.
 fuel=100.
 rockets=8
 hit=0.
 winch=0.
 held_target=null
 place_at(rank)
 state=""

func place_at(rank:int):
 craft.position=world_zones.pad_point(rank)+Vector3.UP*5.
 if rank>=WorldZones.FIRST_SURVEY:
  craft.position.y=atmosphere.ground_at(Vector2(craft.position.x,craft.position.z))+5.
 full_world.refresh(craft.position,25)
 craft.rotation.x=0.
 craft.rotation.z=0.
 motion.vertical_speed=0.
 altitude_trim=0.
 craft.reset_physics_interpolation()
 speed=Vector3.ZERO
 stick=Vector2.ZERO
 fingers.clear()
 trigger_buffer=0.
 rocket_buffer=0.
 active_service=rank
 trial.reset()
 hangar.reset_hover()

func distance_text(metres:float) -> String:
 if metres>=1000.: return "%.1f km"%(metres/1000.)
 return "%d m"%roundi(metres)

func draw_waypoint_pin(position:Vector2,radius:float):
 var corners=PackedVector2Array([position+Vector2.UP*radius,position+Vector2.RIGHT*radius,
  position+Vector2.DOWN*radius,position+Vector2.LEFT*radius,position+Vector2.UP*radius])
 hud.draw_polyline(corners,Color("241b35"),5.,true)
 hud.draw_polyline(corners,PIN,2.,true)

func draw_chart_controls():
 for direction in [-1,1]:
  var button=zoom_button_rect(direction)
  hud.draw_rect(button,Color("17404b"))
  label(button.get_center()+Vector2(0.,6.),"+" if direction>0 else "−",24,Color.WHITE,true)
 var center_button=recenter_chart_rect()
 hud.draw_rect(center_button,Color("17404b"))
 label(center_button.get_center()+Vector2(0.,5.),"CENTER",13,Color.WHITE,true)

func draw_chart_terrain(chart:Rect2):
 var texture=chart_terrain if regional_chart else full_world.chart
 var grid_start=(-Vector2(WorldZones.GRID_ORIGIN)-Vector2.ONE*.5)*Terrain.CELL if regional_chart else FullWorld.ORIGIN-Vector2.ONE*FullWorld.CELL*.5
 var grid_span=Vector2(WorldZones.GRID_SIZE)*Terrain.CELL if regional_chart else Vector2(FullWorld.SIZE)*FullWorld.CELL
 var raster=Rect2(chart_screen(grid_start),grid_span*chart_scale(chart))
 var visible=raster.intersection(chart)
 if visible.has_area():
  var source_scale=Vector2(texture.get_size())/raster.size
  var source=Rect2((visible.position-raster.position)*source_scale,visible.size*source_scale)
  hud.draw_texture_rect_region(texture,visible,source)
 var outline=PackedVector2Array([chart.position,Vector2(chart.end.x,chart.position.y),
  chart.end,Vector2(chart.position.x,chart.end.y)])
 var routes=roads.LOCAL if regional_chart else full_world.routes+roads.LOCAL
 for route in routes:
  var road=PackedVector2Array()
  for point:Vector2 in route: road.append(chart_screen(point))
  for segment in Geometry2D.intersect_polyline_with_polygon(road,outline):
   hud.draw_polyline(segment,Color("bfac82"),1.4,true)
 if not regional_chart and not district_chart:
  for town in full_world.network.towns:
   var centre=chart_screen(town.center)
   if chart.grow(-6.).has_point(centre):
    hud.draw_rect(Rect2(centre-Vector2.ONE*3.,Vector2.ONE*6.),Color("edd4a6"))
  for range_fraction in [.97,.74]:
   var front=PackedVector2Array()
   for i in 40:
    var point=weather.center+Vector2.from_angle(TAU*float(i)/40.)*CoastalWeather.FRONT_EXTENT*range_fraction
    front.append(chart_screen(point))
   for visible_part in Geometry2D.intersect_polygons(front,outline):
    hud.draw_colored_polygon(visible_part,Color(.48,.73,.92,.16))
 if not regional_chart and (district_chart or chart_zoom>=3.375) and (world_zones.discovered[WorldZones.CITADEL] or citadel_available()):
  draw_citadel_chart(chart)

func draw_citadel_chart(chart:Rect2):
 var area=Rect2(citadel.center+CitadelDistrict.CHART_EXTENT.position,CitadelDistrict.CHART_EXTENT.size)
 var scale=chart_scale(chart)
 if not Rect2(chart_screen(area.position),area.size*scale).intersects(chart): return
 for street in citadel.streets.roadways:
  draw_chart_surface(street.grow(citadel.Streets.SIDEWALK_WIDTH),chart,scale,Color("a3a092"))
 draw_chart_surface(citadel.streets.plaza,chart,scale,Color("ada897"))
 for street in citadel.streets.roadways:
  draw_chart_surface(street,chart,scale,Color("465451"))
 for block in citadel.buildings:
  var footprint=Rect2(Vector2(block.position.x,block.position.z),Vector2(block.size.x,block.size.z))
  draw_chart_surface(footprint,chart,scale,Color("b5bcaf"))
 if not district_chart: return
 for index in citadel.rooftops.size():
  var roof:Vector3=citadel.rooftops[index]
  var position=chart_screen(Vector2(roof.x,roof.z))
  if not chart.grow(-12.).has_point(position): continue
  var color=BLUE if index<world_zones.citadel_stops else (GOLD if index==world_zones.citadel_stops else Color("cad2c8"))
  hud.draw_circle(position,9.,Color("162f39"))
  ring(position,9.,color)
  label(position+Vector2(0.,4.),str(index+1),12,color,true)

func draw_chart_surface(footprint:Rect2,chart:Rect2,scale:float,color:Color):
 var clipped=Rect2(chart_screen(footprint.position),footprint.size*scale).intersection(chart)
 if clipped.has_area(): hud.draw_rect(clipped,color)

func display_world_map():
 var w=hud.size.x
 var h=hud.size.y
 hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.024,.071,.096,.97))
 label(Vector2(44,81),"WORLD MAP",40)
 var chart_name="CITADEL CORE  /  DISTRICT" if district_chart else ("KESTREL SOUND  /  SOUTH MAINLAND" if regional_chart else "TIDEHAWK  /  88 km²")
 label(Vector2(46,117),chart_name,18,BLUE)
 var close=map_close_rect()
 hud.draw_rect(close,Color("17404b"))
 label(close.get_center()+Vector2(0,6),"BACK  /  M",17,Color.WHITE,true)
 var toggle=chart_toggle_rect()
 hud.draw_rect(toggle,Color("17404b"))
 label(toggle.get_center()+Vector2(0,6),"WORLD VIEW  /  Y" if regional_chart else "REGIONAL VIEW  /  Y",16,Color.WHITE,true)
 if regional_chart and not world_zones.found_caches.is_empty():
  var cache_button=district_toggle_rect()
  hud.draw_rect(cache_button,Color("17404b"))
  label(cache_button.get_center()+Vector2(0,6),"CACHES  /  L3",16,GOLD,true)
 if district_chart_available():
  var detail_button=district_toggle_rect()
  hud.draw_rect(detail_button,Color("17404b"))
  label(detail_button.get_center()+Vector2(0.,6.),"WORLD  /  L3" if district_chart else "DISTRICT  /  L3",16.,Color.WHITE,true)
 var chart=map_chart_rect()
 hud.draw_rect(chart,Color("0d2936"))
 draw_chart_terrain(chart)
 for rank in WorldZones.POSITIONS.size():
  if not map_rank_visible(rank): continue
  var pos=map_marker(rank)
  if not chart.grow(-12.).has_point(pos): continue
  var cleared=rank>0 and world_zones.pad_unlocked(rank,stage)
  var logged=rank>=WorldZones.FIRST_SURVEY and rank<WorldZones.FIRST_SURVEY+world_zones.surveyed
  var known=world_zones.discovered[rank] or cleared or rank==goal_rank()
  var color=BLUE if rank==0 or cleared or logged else (GOLD if rank==goal_rank() else Color("aebfc3"))
  if sortie_complete and known and world_zones.contested(rank):
   color=RED
   hostiles.draw_danger(self,rank,pos)
  hud.draw_circle(pos,11.,Color("122935"))
  ring(pos,11.,color)
  if rank==map_selection: ring(pos,16.,GOLD)
  label(pos+Vector2(0,5),"H" if rank==0 or cleared else (str(rank) if known else "?"),14,color,true)
 trial.draw_chart(self)
 hangar.chart_icons(self)
 if world_zones.waypoint!=null:
  var pin_pos=chart_screen(world_zones.waypoint)
  if chart.grow(-12.).has_point(pin_pos): draw_waypoint_pin(pin_pos,10.)
 if map_selection<0:
  var crosshair=chart_screen(chart_cursor)
  if chart.grow(-7.).has_point(crosshair):
   for axis in [Vector2.RIGHT,Vector2.DOWN]:
    hud.draw_line(crosshair-axis*8.,crosshair+axis*8.,Color.WHITE,1.6,true)
 var plane=chart_screen(Vector2(craft.position.x,craft.position.z))
 if chart.grow(-8.).has_point(plane):
  var forward=Vector3.FORWARD.rotated(Vector3.UP,craft.rotation.y)
  var heading=Vector2(forward.x,forward.z)
  hud.draw_line(plane,plane+heading*11.,Color.WHITE,2.,true)
  hud.draw_circle(plane,4.,Color.WHITE)
 draw_chart_controls()
 var card_y=chart.end.y+12.
 hud.draw_rect(Rect2(chart.position.x,card_y,chart.size.x,120.),Color("102c39"))
 var known=map_selection>=0 and (map_selection<=stage or world_zones.discovered[map_selection] or map_selection==goal_rank())
 var title="Map location" if map_selection<0 else (WorldZones.NAMES[map_selection] if known else "Undiscovered site")
 if trial.selected(self):
  title="Heron Run   /   8 gates in 18 seconds"
  var reward="Unlock High Ground at HQ" if world_zones.run_best_ms==0 else "High Ground unlocked    /    Best %.2f s"%(world_zones.run_best_ms*.001)
  label(Vector2(chart.position.x+13.,card_y+57.),reward,15.,BLUE)
 var cache=hangar.selected_cache(self)
 if cache>=0:
  title=WorldZones.CACHE_NAMES[cache]+"   /   Supply cache"
  var reward="Recovered" if world_zones.collected_caches.has(WorldZones.CACHE_IDS[cache]) else "350 CR   +   1 blueprint"
  label(Vector2(chart.position.x+13.,card_y+57.),reward,15.,GOLD)
 if cache<0 and not trial.selected(self) and known: title+=hostiles.summary(self,map_selection)
 label(Vector2(chart.position.x+13.,card_y+32.),title,20.)
 if map_selection==0 and (survey_handover_ready() or world_zones.survey_delivered):
  var hq_status="Mainland survey on file" if world_zones.survey_delivered else "Ready for survey handover"
  label(Vector2(chart.position.x+13.,card_y+57.),hq_status,15.,BLUE)
 if map_selection==WorldZones.DUSTBOWL and sortie_complete and known:
  var recorder_status="Flight recorder recovered" if world_zones.collected_black_boxes.has(WorldZones.DUSTBOWL_RECORDER) else "Flight recorder at the wreck west of the runway"
  label(Vector2(chart.position.x+13.,card_y+57.),recorder_status,15.,BLUE)
 if map_selection==WorldZones.MISTFALL and known:
  var rescue_status="Ranger crew delivered" if world_zones.mistfall_rescued else "Rescue the ranger crew at the river platform"
  label(Vector2(chart.position.x+13.,card_y+57.),rescue_status,15.,BLUE)
 if map_selection==WorldZones.IRONCLAD and known:
  var supply_status="Supplies delivered" if world_zones.ironclad_supplied else "Sling the staging crate to the pass station"
  label(Vector2(chart.position.x+13.,card_y+57.),supply_status,15.,BLUE)
 if map_selection==WorldZones.CLOUDSPIRE and known:
  var links=world_zones.cloudspire_links
  var relay_status="Relay network online" if links>=WorldZones.CLOUDSPIRE_ONLINE else "Relays linked  %d / %d"%[links,WorldZones.CLOUDSPIRE_RELAY_COUNT]
  label(Vector2(chart.position.x+13.,card_y+57.),relay_status,15.,BLUE)
 if map_selection==WorldZones.PORT_SOVEREIGN and known:
  var survey_status="Harbor survey complete" if world_zones.port_legs==WorldZones.PORT_LEG_COUNT else "Channel legs surveyed  %d / %d"%[world_zones.port_legs,WorldZones.PORT_LEG_COUNT]
  var port:Vector3=WorldZones.POSITIONS[WorldZones.PORT_SOVEREIGN]
  if weather.strength_at(Vector2(port.x,port.z))>.28: survey_status+="   /   Coastal squall"
  label(Vector2(chart.position.x+13.,card_y+57.),survey_status,15.,BLUE)
 if map_selection==WorldZones.CITADEL and known:
  var stops=world_zones.citadel_stops
  var survey_status="District survey submitted" if stops==WorldZones.CITADEL_COMPLETE else "Roofs scanned  %d / %d"%[stops,WorldZones.CITADEL_ROOF_COUNT]
  label(Vector2(chart.position.x+13.,card_y+57.),survey_status,15.,BLUE)
 var blocked=travel_blocker(map_selection)
 var detail="Travel is available." if blocked.is_empty() else blocked
 if map_selection>=WorldZones.FIRST_SURVEY:
  if not sortie_complete: detail="Complete the Kestrel Sound rescue to unlock surveys."
  elif map_selection==WorldZones.DUSTBOWL and tracking_recovery(): detail="Hover over the wreck to recover the flight recorder."
  elif map_selection<WorldZones.FIRST_HIGHLAND and map_selection<WorldZones.FIRST_SURVEY+world_zones.surveyed and not WorldZones.Strongholds.ZONES.has(map_selection): detail="Survey logged."
  elif map_selection==WorldZones.MISTFALL and mistfall_available():
   detail="Return to the relay pad." if mistfall_carrying else "Winch the crew and return to the relay pad."
  elif map_selection==WorldZones.IRONCLAD and supply_available():
   detail="Settle the load above the pass pad." if supply.carrying else "Fly southeast of the station to the staging platform."
  elif map_selection==WorldZones.CLOUDSPIRE and cloudspire_available():
   detail="Fly through the marked relay gates." if world_zones.cloudspire_links<WorldZones.CLOUDSPIRE_RELAY_COUNT else "Hover over the summit pad to activate the network."
  elif map_selection==WorldZones.PORT_SOVEREIGN and port_available():
   detail="Stay close above the launch as it surveys the harbor."
  elif map_selection==WorldZones.CITADEL and citadel_available():
   var next=world_zones.citadel_stops
   detail="Hover over "+CitadelDistrict.ROOF_NAMES[next]+"." if next<WorldZones.CITADEL_ROOF_COUNT else "Return to the civic pad to submit the survey."
  elif map_selection==survey_rank(): detail="Hover over this beacon to log the survey."
 if trial.selected(self): detail="Fly west through the cyan gate near Heron Delta, then follow the river."
 if cache>=0:
  detail="Already collected. Install upgrades at Tidehawk Atoll." if world_zones.collected_caches.has(WorldZones.CACHE_IDS[cache]) else "Hover below 8 m over the amber crate to recover it."
 label(Vector2(chart.position.x+13.,card_y+82.),detail,15.)
 if world_zones.waypoint!=null:
  var live=Vector2(craft.position.x,craft.position.z)
  label(Vector2(chart.position.x+13.,card_y+106.),"WAYPOINT  /  "+distance_text(live.distance_to(world_zones.waypoint)),15.,PIN)
 else:
  label(Vector2(chart.position.x+13.,card_y+106.),"Choose a site or an open spot to mark it.",14.,BLUE)
 var travel=travel_button_rect()
 hud.draw_rect(travel,GOLD if blocked.is_empty() else Color("344b55"))
 label(travel.get_center()+Vector2(0,6),"TRAVEL  /  A",17,Color("14232a") if blocked.is_empty() else Color.WHITE,true)
 var pin_button=waypoint_button_rect()
 hud.draw_rect(pin_button,Color("4f3658"))
 label(pin_button.get_center()+Vector2(0,5),"WAYPOINT / X",15,Color.WHITE,true)
 if world_zones.waypoint!=null:
  var clear_button=clear_waypoint_rect()
  hud.draw_rect(clear_button,Color("263d46"))
  label(clear_button.get_center()+Vector2(0,4),"CLEAR",12,Color.WHITE,true)
 var x=chart.end.x+29.
 label(Vector2(x,174),"TERRITORIES",22,BLUE)
 var y=210.
 for territory in WorldZones.TERRITORIES.size():
  label(Vector2(x,y),WorldZones.TERRITORIES[territory],18,Color.WHITE)
  var entries=PackedStringArray()
  for rank in WorldZones.NAMES.size():
   if WorldZones.TERRITORY_BY_RANK[rank]==territory:
    entries.append(("%02d  "%rank if rank>0 else "")+WorldZones.NAMES[rank])
  for start in range(0,entries.size(),2):
   var row=entries[start]
   if start+1<entries.size(): row+="  ·  "+entries[start+1]
   label(Vector2(x,y+23),row,15,BLUE)
   y+=23.
  y+=26.
 label(Vector2(x,minf(y+7,h-41)),"Drag to pan  /  Stick moves cursor",14,Color("a4b9bf"))
 label(Vector2(x,minf(y+28,h-20)),"D-pad selects sites  /  Bumpers zoom",14,Color("a4b9bf"))
