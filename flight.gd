extends Node3D

const WorldZones = preload("res://world_zones.gd")
const Landmarks=preload("res://landmarks.gd")
const Cast=preload("res://cast.gd")
const Mason=preload("res://walls/mason.gd")
const Terrain=preload("res://mainland.gd")
const FullWorld=preload("res://world_scale.gd")
const Soil=preload("res://land/soil.gd")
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
var defenses=preload("res://defenses.gd").new()
const Airframe=preload("res://airframe.gd")
var airframe=Airframe.new()
var sky=preload("res://heavens.gd").new()
var lamps=preload("res://lamps.gd").new()
var blaze=preload("res://blaze.gd").new()
var demolition=preload("res://demolition.gd").new()
var sway=preload("res://sway.gd").new()
var wildlife=preload("res://wildlife.gd").new()
var townsfolk=preload("res://townsfolk.gd").new()
var dents=preload("res://dents.gd").new()
var signals=preload("res://signals.gd").new()
var ambience=preload("res://ambience.gd").new()
var arrivals=preload("res://arrivals.gd").new()
var impacts=preload("res://impacts.gd").new()
var mayday=preload("res://mayday.gd").new()
var walker=preload("res://walker.gd").new()
var rover=preload("res://rover.gd").new()
var rides=preload("res://rides.gd").new()
var garage=preload("res://garage.gd").new()
var gunners=preload("res://door_guns.gd").new()
var player:Node3D               # The helicopter, or the pilot on foot.
var sights=false                # AIM is switched on by touch.
var engine_db=-17.
var weather_db=0.
var nature_db=0.
var alarm_db=0.
var hostiles=preload("res://hostiles.gd").new()
var salvage=preload("res://salvage.gd").new()
var missions=preload("res://missions.gd").new()
var operations=preload("res://operations.gd").new()
var hamlets=preload("res://hamlets.gd").new()
var graffiti=preload("res://graffiti.gd").new()
var radio=preload("res://radio.gd").new()
var music=preload("res://music.gd").new()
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
var occlusion:MeshInstance3D
var radiance=preload("res://radiance.gd").new()
var weather=CoastalWeather.new()
var recorder:Node3D
var recovery_cable:MeshInstance3D
var active_service=-1
var atlas=preload("res://atlas.gd").new()
var forest=preload("res://flora/island_forest.gd").new()
var roads=preload("res://roads.gd").new()
var meadow=preload("res://flora/meadow.gd").new()
var full_world=FullWorld.new()
var suppress_map_confirm=false
# Display colors. The MARKER COLORS setting can change them.
var GOLD = Color("ffbc59")
var BLUE = Color("75f9ed")
var RED = Color("ff6549")
var PIN = Color("eba3fb")
const MAIN_ROTOR_SPEED = Airframe.MAIN
const TAIL_ROTOR_SPEED = Airframe.FAN
const ROTOR_SHUTTER_SECONDS = 1. / 42.
enum CameraMode { TACTICAL, CHASE, NOSE }
const CAMERA_NAMES=["TACTICAL","CHASE","NOSE"]
const WEAR = preload("res://wear.png")
const RELIEF = preload("res://relief.png")
var craft = Node3D.new()
var rotor:Node3D
var tail:Node3D
var cam = Camera3D.new()
var camera_mode:int=CameraMode.TACTICAL
var camera_heading=0.
var camera_settings_path="user://flight-view.cfg"
var reflected = Camera3D.new()
var mirror = SubViewport.new()
const BRIGHT=1<<8         # Seen by the camera only.
const DIM=1<<9            # Seen by the mirror in the water only.
var dim:=DirectionalLight3D.new()
var hud = Control.new()
var touch = Control.new()      # Sticks and buttons, which fade on their own.
var noise = FastNoiseLite.new()
const Scenery=preload("res://scenery.gd")
var sea_material
var sea=MeshInstance3D.new()
var leaves
var contact=preload("res://contact.gd").new()
var atmosphere=preload("res://atmosphere.gd").new()
var heat_haze=preload("res://heat_haze.gd").new()
var rush=preload("res://rush.gd").new()
var optics=preload("res://optics.gd").new()
var droplets=preload("res://droplets.gd").new()
var closeup=preload("res://closeup.gd").new()
var elevation=Image.create(WorldZones.GRID_SIZE.x,WorldZones.GRID_SIZE.y,false,Image.FORMAT_R8)
var terrain_surface:Image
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
const Armory=preload("res://armory.gd")
var stage = 0
var winch = 0.
var timer = 0.
var cooldown = 0.
var reload_time = 0.
var state = "TIDEHAWK"
var airborne=false        # The pilot left this game for the title, and can come back to it.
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
const Saves=preload("res://saves.gd")
const Tuner=preload("res://tuner.gd")
var saves=Saves.new()
var haptics=preload("res://haptics.gd").new()
var sun:DirectionalLight3D
var environment:Environment
var right_stick=Vector2.ZERO
var altitude_trim=0.
enum TouchRole {MOVE,LOOK,GUN,ROCKET,DEFENSE,LEFT,RIGHT,GAS,BRAKE}
const THROW=112.          # Thumb travel of a touch stick, from the centre to full.
const HOVER=3.8           # Lowest flight above whatever lies below.
const CEILING=150.        # Highest flight above whatever lies below.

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
 m.set_shader_parameter("relief",RELIEF)
 return m

func height(x,z):
 var p=Vector2(x,z)
 if not FullWorld.contains_detail(p): return full_world.height_at(p)
 if terrain_surface: return FullWorld.sample_height(terrain_surface,p/Terrain.CELL+Vector2(WorldZones.GRID_ORIGIN))
 return shape_height(x,z)

# The height of the starting islands from their rules. tools/land/shelf.gd stores the result.
func shape_height(x:float,z:float) -> float:
 var p=Vector2(x,z)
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

func shape_islands() -> PackedFloat32Array:
 var size=WorldZones.GRID_SIZE
 var origin=WorldZones.GRID_ORIGIN
 var values=PackedFloat32Array()
 values.resize(size.x*size.y)
 for row in size.y:
  var z=(row-origin.y)*Terrain.CELL
  for col in size.x: values[row*size.x+col]=shape_height((col-origin.x)*Terrain.CELL,z)
 return values

func terrain():
 noise.frequency=.105
 add_child(full_world)
 full_world.prepare()
 forest.survey(full_world)
 var size=WorldZones.GRID_SIZE
 var origin=WorldZones.GRID_ORIGIN
 var values=FileAccess.get_file_as_bytes("res://land/shelf.f32").to_float32_array()
 if values.size()!=size.x*size.y: values=shape_islands()
 var encoded=PackedByteArray()
 encoded.resize(values.size())
 add_child(roads)
 full_world.beaches.carve_detail(values,size,origin,Terrain.CELL)
 roads.grade(values)
 for i in values.size(): encoded[i]=roundi(clampf((values[i]+8.)*.1,0.,1.)*255.)
 elevation=Image.create_from_data(size.x,size.y,false,Image.FORMAT_R8,encoded)
 terrain_surface=Image.create_from_data(size.x,size.y,false,Image.FORMAT_RF,values.to_byte_array())
 terrain_surface.convert(Image.FORMAT_RH)
 var ground=Soil.material(preload("res://land/land.gdshader"),full_world)
 # The ground goes on last, so what plants and buildings hide of it costs nothing.
 ground.render_priority=roads.LAST+1
 ground.set_shader_parameter("wear",WEAR)
 ground.set_shader_parameter("swell",preload("res://swell.png"))
 forest.bind_ground(ground)
 full_world.shelf=Node3D.new()
 add_child(full_world.shelf)
 Terrain.build_meshes(full_world.shelf,ground,values,size,origin,full_world.beaches)
 full_world.terrain_material=ground
 full_world.add_distance(ground,forest)
 full_world.refresh(HOME,25)
 full_world.district.add_landscape(full_world.terrain_material)
 full_world.beaches.build(full_world,full_world.terrain_material)
 full_world.gorge.build(self,full_world.terrain_material)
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
 hostiles.kit.weld()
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
   forest.anchor(p,forest.PALM,Vector3(spread*1.05,trunk*.15,spread*1.05),yaw)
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
    # One waves the helicopter in, the other waits.
    var person=hostiles.kit.piece(group,"castaway" if i<0 else "stray",Vector3(i*.55,.095,i*.12))
    person.rotation.y=PI+i*.35
   for i in [-1,1]:
    var gun=Node3D.new()
    add_child(gun)
    gun.position=center+Vector3(4*i,1.45,-1)
    contact.stamp(gun.position,Vector2.ONE*.94,.65,.6)
    guns.append({"node":gun,"id":WorldZones.EMPLACEMENTS[site][0 if i<0 else 1],"hp":6,"pending":0,"delay":randf(),"charge":0.,"wreck":null})
    Landmarks.piece(gun,"emplacement",Vector3.ZERO)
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
 defenses.build(self)
 trial.build(self)
 add_child(hostiles)
 add_child(signals)
 hostiles.build(self)
 missions.build(self)
 add_child(sway)
 sway.build(self)
 add_child(operations)
 operations.build(self)
 add_child(hamlets)
 hamlets.build(self)
 add_child(graffiti)
 graffiti.build(self)
 salvage.build(self)
 full_world.beaches.dress(self)
 full_world.beaches.litter(self,stone,shapes)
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
 Landmarks.piece(station,"operations",floor_point,PI)
 hq_operations_lamp=part(station,floor_point+Vector3(.54,1.11,-1.64),Vector3(.30,.136,.14),"af9878",1,true)

func survey_beacon(site:Node3D,marker:Vector3):
 contact.stamp(marker,Vector2.ONE*1.1,.52,.54)
 Landmarks.piece(site,"beacon",marker)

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
    var barn=surface_point(center,Vector2(-5.,-4.2))
    contact.stamp(barn,Vector2(2.9,2.4),.65,.59,false)
    Landmarks.piece(site,"barn",barn)
    var silo=surface_point(center,Vector2(.6,-5.))
    contact.stamp(silo,Vector2.ONE*1.05,.52,.64)
    Landmarks.piece(site,"silo",silo)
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
    Landmarks.piece(site,"airstrip",Vector3(-213.,2.385,24.))
    for slab in 11: contact.stamp(surface_point(center,Vector2(3.,-7.+slab*1.29)),Vector2(1.13,.64),.32,.36,false)
    var shed=surface_point(center,Vector2(-4.,-8.))
    contact.stamp(shed,Vector2(1.9,2.1),.46,.56,false)
    Landmarks.piece(site,"shed",shed)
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
    Landmarks.piece(site,"fieldhut",station)
    contact.stamp(station,Vector2(1.7,1.45),.54,.61,false)
   1:
    var deck=Vector3(center.x-9.,0.,center.z-4.)
    add_wetland_boardwalk(site,center+Vector3(-2.1,0.,-.8),deck,1.68)
    var station=Vector3(deck.x,2.38,deck.z)
    Landmarks.piece(site,"stilthut",Vector3(station.x,2.385,station.z))
   2:
    var gate_z=Terrain.river_z(center.x)
    for side in [-1.,1.]:
     for slab in 6:
      if side>0. and slab==2: continue
      var point=Vector3(center.x-5.5+float(slab)*1.9,.42,gate_z+side*4.12)
      Landmarks.piece(site,"lock",point,0. if side>0. else PI)
    var tower=surface_point(center,Vector2(3.8,-3.8))
    Landmarks.piece(site,"lockhouse",tower)

func build_frontier_scenery(stone:Material,shapes:Array,red_cargo:Material):
 for rank in range(WorldZones.FIRST_HIGHLAND,WorldZones.POSITIONS.size()):
  var center:Vector3=WorldZones.POSITIONS[rank]
  var site=Node3D.new()
  site.name=WorldZones.NAMES[rank].replace(" ","")
  add_child(site)
  var pad_center=surface_point(center,Vector2.ZERO)
  Landmarks.piece(site,"helipad",pad_center)
  var marker=surface_point(center,Vector2(5.,5.))
  survey_beacon(site,marker)
  match rank:
   WorldZones.MISTFALL:
    build_mistfall_station(site,center)
    var lookout=surface_point(center,Vector2(-17.,-8.))
    Landmarks.piece(site,"lookout",lookout)
   WorldZones.IRONCLAD:
    build_ironclad_supply(site,center)
    for side in [-1.,1.]:
     var gate=surface_point(center,Vector2(side*13.,-14.))
     Landmarks.piece(site,"gatehouse",gate,-side*PI*.5)
    # Ground-anchored shoulders keep the skyline irregular as the road enters the pass.
    var patches=[Vector2(-46,29),Vector2(-36,26),Vector2(-19,25),Vector2(-2,21),
     Vector2(18,25),Vector2(37,25),Vector2(48,31),Vector2(39,-17),Vector2(47,-31)]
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
     Landmarks.piece(site,"rampart",p)
   WorldZones.CLOUDSPIRE:
    build_cloudspire_relays(site,center)
    var station=surface_point(center,Vector2(17.,-14.))
    var block=Mason.raise("office 8.3 7.7 2 3.745 1 a o",Color("bdb6a0"),Mason.Trim.PLASTER)
    site.add_child(block)
    block.position=station
    Landmarks.piece(site,"mast",station+Vector3(1.6,block.mesh.get_meta("top"),-1.9))
   WorldZones.PORT_SOVEREIGN:
    for row in 3:
     for bay in 4:
      var shed=surface_point(center,Vector2(16.+bay*14.,-29.+row*16.))
      var hall=Mason.raise("hall 12.0 10.8 5.22 a 2 f",Color(["a08f78","6d7f84","8d5f48","7d8a72"][(row*3+bay)%4]),Mason.Trim.IRON)
      site.add_child(hall)
      hall.position=shed
      hall.rotation.y=PI if row==0 else 0.
    var pier_start=center+Vector3(36.,0.,63.)
    var pier_end=center+Vector3(108.,0.,63.)
    add_wetland_boardwalk(site,pier_start,pier_end,5.2)
    var crane=surface_point(center,Vector2(40.,58.))
    Landmarks.piece(site,"crane",crane)
    build_harbor_launch(site,center)
   WorldZones.CITADEL:
    site.add_child(citadel)
    citadel.build(pad_center,height,part)
    for i in citadel.planting.size(): forest.anchor(citadel.planting[i],[forest.Garden.LAUREL,forest.Garden.PERIWINKLE][i%2],Vector3.ONE*1.5,i*1.9)
    full_world.district.depot(height,part,red_cargo)
    full_world.network.build(height,part,red_cargo)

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
  Landmarks.piece(site,"buoy",mark,index*1.3)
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
  Landmarks.piece(site,"relay",mast,atan2(heading.x,heading.y))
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
 Landmarks.piece(site,"platform",staging)
 var dispatch=surface_point(staging,Vector2(10.6,-1.7))
 Landmarks.piece(site,"dispatch",dispatch)
 for v in [-1.,1.]:
  var post=surface_point(staging,Vector2(v*4.12,-4.7))
  Landmarks.piece(site,"yardlamp",post)
 var payload=Node3D.new()
 site.add_child(payload)
 Landmarks.piece(payload,"payload",Vector3.ZERO)
 var cable=part(self,Vector3.ZERO,Vector3(.025,1.,.025),"505c57",2)
 cable.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 supply.configure(payload,cable,platform+Vector3.UP*.77,surface_point(center,Vector2.ZERO)+Vector3.UP*1.)

func build_mistfall_station(site:Node3D,center:Vector3):
 var station=surface_point(center,Vector2(-9.,11.))
 Landmarks.piece(site,"ranger",station,PI)
 var ledge=Vector3(MISTFALL_PICKUP.x,height(MISTFALL_PICKUP.x,MISTFALL_PICKUP.y),MISTFALL_PICKUP.y)
 var deck=ledge+Vector3.UP*.58
 Landmarks.piece(site,"ledge",deck+Vector3.UP*.135)
 mistfall_crew=Node3D.new()
 site.add_child(mistfall_crew)
 mistfall_crew.position=deck+Vector3.UP*.14
 for side in [-1.,1.]:
  var person=hostiles.kit.piece(mistfall_crew,"ranger" if side<0. else "castaway",Vector3(side*.52,0.,.06))
  person.rotation.y=PI+side*.4

func add_wetland_boardwalk(site:Node3D,start:Vector3,end:Vector3,width:float):
 var displacement=end-start
 var facing=displacement.normalized()
 var side=Vector3(facing.z,0.,-facing.x)
 var yaw=atan2(facing.x,facing.z)
 var y=maxf(1.98,height(start.x,start.z)+.36)
 var key="walk_5.2" if width>4. else ("walk_2.1" if width>2. else "walk_1.68")
 var segments=maxi(1,roundi(displacement.length()/2.6))
 for i in segments:
  var station=start.lerp(end,(float(i)+.5)/float(segments))
  station.y=y
  Landmarks.piece(site,key,station,yaw+(PI if i%2 else 0.),Vector3(1.,1.,displacement.length()/segments/2.6))

func build_dustbowl_wreck(site:Node3D,center:Vector3):
 var landing=surface_point(center,RECORDER_OFFSET)
 var wreck=Node3D.new()
 site.add_child(wreck)
 wreck.position=landing
 wreck.rotation.y=-.63
 contact.stamp(landing,Vector2(.95,1.65),.8,.77,false)
 hostiles.kit.piece(wreck,"wreck_plane")
 contact.stamp(surface_point(center,RECORDER_OFFSET+Vector2(1.52,1.84)),Vector2(.58,.31),.36,.47,false)
 recorder=Node3D.new()
 site.add_child(recorder)
 recorder.position=surface_point(center,RECORDER_OFFSET+Vector2(.92,-.42))+Vector3.UP*.15
 hostiles.kit.piece(recorder,"recorder",Vector3.DOWN*.15)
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
   Landmarks.piece(landmark,"lighthouse",Vector3.ZERO)
  1:
   landmark.name="SaltmarshBoathouse"
   Landmarks.piece(landmark,"boathouse",Vector3.ZERO)
  2:
   landmark.name="BreakerRidgeRadar"
   Landmarks.piece(landmark,"radar",Vector3.ZERO)
 return landmark

func aircraft():
 add_child(craft)
 craft.position=HOME+Vector3.UP*5
 craft.rotation.y=.55
 airframe.display(self,"scout","")

func add_rotor_disk(parent:Node3D, diameter:float, angular_speed:float, chord_ratio:float, vertical:bool=false, blades:int=4, inner:float=.09) -> MeshInstance3D:
 var disk=MeshInstance3D.new()
 var plane=PlaneMesh.new()
 plane.size=Vector2.ONE
 disk.mesh=plane
 disk.scale=Vector3.ONE*diameter
 var material=shader(preload("res://blades.gdshader"))
 material.set_shader_parameter("shutter_angle", angular_speed * ROTOR_SHUTTER_SECONDS)
 material.set_shader_parameter("chord_ratio", chord_ratio)
 material.set_shader_parameter("blades", float(blades))
 material.set_shader_parameter("inner", inner)
 material.set_shader_parameter("sweep_direction", -1. if vertical else 1.)
 # Draw after the refractive water and before local mist.
 material.render_priority=1
 disk.material_override=material
 disk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if vertical: disk.rotation.z=PI/2.
 parent.add_child(disk)
 return disk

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
 sun.shadow_enabled=true
 sun.shadow_blur=1.2
 sun.shadow_bias=.06
 sun.shadow_normal_bias=.95
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 sun.directional_shadow_blend_splits=true
 sun.directional_shadow_split_1=.17
 sun.directional_shadow_split_2=.39
 sun.directional_shadow_split_3=.7
 sun.directional_shadow_max_distance=62
 add_child(sun)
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
 add_child(sky)
 sky.setup(sun,fill,env)
 add_child(cam)
 cam.current=true
 cam.fov=32
 cam.far=140
 mirror.size=Vector2i(get_viewport().get_visible_rect().size/2.5)
 add_child(mirror)
 mirror.add_child(reflected)
 reflected.fov=cam.fov
 reflected.cull_mask=1|4|DIM    # 4: trees as seen in the water.
 cam.cull_mask&=~(4|DIM)
 # The water gets a sun of its own without shadow maps, which nobody can see in the waves.
 sun.layers=BRIGHT
 dim.layers=DIM
 dim.shadow_enabled=false
 dim.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
 add_child(dim)
 reflected.far=140
 sea.mesh=PlaneMesh.new()
 sea.mesh.size=Vector2(168,168)
 sea.mesh.subdivide_width=191
 sea.mesh.subdivide_depth=191
 # Reserve the normal forward-view water bounds. Mountain views can extend these.
 sea.custom_aabb=AABB(Vector3(-850.,-2.,-850.),Vector3(1700.,4.,1700.))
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
 cam.add_child(fog)
 fog.position.z=-1
 occlusion=fog.duplicate()
 occlusion.material_override=shader(preload("res://occlusion.gdshader"))
 occlusion.material_override.render_priority=-100
 cam.add_child(occlusion)

# Stop drawing each object once it would cover only a few pixels.
# The ground, the sea, the sky and the plants look after themselves.
func trim_view(node:Node):
 if node in [sea,cam,sky,forest,meadow,full_world.shelf,full_world.distance]: return
 if node is GeometryInstance3D and node.visibility_range_end==0. and not node is GPUParticles3D:
  var size:float=(node.global_transform*node.get_aabb()).size.length()
  node.visibility_range_end=clampf(size*130.,300.,2400.)+size*.5
 for child in node.get_children(): trim_view(child)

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
 atmosphere.setup(sea_material,elevation,terrain_surface,craft.position,WorldZones.GRID_ORIGIN,full_world)
 atmosphere.roof_at=roof_at
 add_child(meadow)
 add_child(forest)
 if startup: await startup.stage(.80,"PREPARING VEGETATION AND WORLD DETAIL")
 forest.prepare()
 forest.scars=meadow.scars
 add_child(impacts)
 impacts.build(self)
 add_child(demolition)
 player=craft
 add_child(walker)
 walker.build(self)
 add_child(rover)
 rover.build(self)
 add_child(weapons)
 add_child(wildlife)
 wildlife.build(self)
 weapons.bang.connect(wildlife.startle)
 add_child(townsfolk)
 townsfolk.build(self)
 weapons.bang.connect(townsfolk.startle)
 weapons.bang.connect(func(point,reach): missions.hear(self,point,minf(reach*.8,45.),1.))
 add_child(rides)
 rides.build(self)
 add_child(ambience)
 ambience.build(self)
 weapons.bang.connect(ambience.startle)
 weapons.bang.connect(func(point,loud): if loud>60.: radiance.dazzle(self,point,.55))
 add_child(lamps)
 radiance.build(self)
 add_child(radiance)
 add_child(engine)
 engine.stream=preload("res://rotor.wav")
 engine.volume_db=-17
 Input.joy_connection_changed.connect(controller_changed)
 sync_controllers(Input.get_connected_joypads())
 engine.play()
 radio.build(self)
 add_child(music)
 music.build()
 add_child(heat_haze)
 add_child(rush)
 add_child(optics)
 add_child(droplets)
 add_child(closeup)
 add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud.draw.connect(display)
 add_child(touch)
 touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 touch.mouse_filter=Control.MOUSE_FILTER_IGNORE
 touch.draw.connect(draw_touch)
 atlas.setup(self)
 demolition.learn(self)
 preferences.restore(self)
 get_window().size_changed.connect(fit_screen)
 trim_view(self)
 if startup and DisplayServer.get_name()!="headless" and (preferences.fresh or Tuner.wanted):
  await startup.stage(.94,"CHOOSING THE BEST GRAPHICS FOR THIS PHONE")
  await Tuner.new().run(self)
 # The Android back button closes a screen or pauses. It only quits from the title.
 get_tree().quit_on_go_back=false
 var capturing=OS.has_feature("editor") and "--capture" in OS.get_cmdline_user_args()
 if not capturing:
  restore_checkpoint()
  if world_zones.outlook.size()==2 and sky.KINDS.has(world_zones.outlook[1]): sky.reset(world_zones.outlook[0],world_zones.outlook[1])
  if Saves.resume: state=""
 Saves.resume=false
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

func start_benchmark():
 # The test rebuilds the world when it ends, so keep what is done so far.
 if begun(): save_checkpoint()
 benchmark=preload("res://benchmark.gd").new()
 benchmark.begin(self)

func fit_screen(): preferences.detail(self)

# Start again, and look for the best graphics settings while the game loads.
func start_tuning():
 if begun(): save_checkpoint()
 Tuner.wanted=true
 saves.restart.call(self)

func _notification(what):
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  if benchmark and benchmark.running():
   benchmark.interrupted=true
   hud.queue_redraw()
  fingers.clear()
  atlas.touches.clear()
  if state=="" and not benchmark: state="PAUSED"
  haptics.stop(self)
 elif what==NOTIFICATION_WM_GO_BACK_REQUEST: go_back()

func go_back():
 if state=="TIDEHAWK" and not (hangar.opened or preferences.opened or saves.opened or saves.starting or changelog_open or benchmark):
  get_tree().quit()
  return
 var e=InputEventKey.new()
 e.keycode=KEY_ESCAPE
 e.pressed=true
 _input(e)

func controller_changed(_device,_connected):
 sync_controllers(Input.get_connected_joypads())

func sync_controllers(devices):
 var active=pad if devices.has(pad) else (-1 if devices.is_empty() else devices[0])
 if pad==active: return
 pad=active
 fingers.clear()
 stick=Vector2.ZERO
 right_stick=Vector2.ZERO
 atlas.touches.clear()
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
 if garage.opened:
  garage.handle(self,e,tap)
  hud.queue_redraw()
  return
 if preferences.opened:
  preferences.handle(self,e,tap)
  hud.queue_redraw()
  return
 if saves.opened:
  saves.handle(self,e,tap)
  hud.queue_redraw()
  return
 if saves.starting:
  saves.handle_starting(self,e,tap)
  hud.queue_redraw()
  return
 if state in ["TIDEHAWK","PAUSED"] and not changelog_open:
  if state=="TIDEHAWK" and under_way() and ((tap and title_button(5).has_point(e.position)) or (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_N) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_B)):
   saves.ask_new(self)
   hud.queue_redraw()
   return
  if (tap and saves_button_rect().has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_F5) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_X):
   saves.open(self)
   hud.queue_redraw()
   return
  if state=="PAUSED" and ((tap and menu_button_rect().has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_BACKSPACE) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_BACK)):
   to_menu()
   return
  if (tap and hangar_button_rect().has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_H) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_RIGHT_SHOULDER):
   hangar.opened=true
   hangar.settle(self)
   hud.queue_redraw()
   return
  var shortcut=e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_LEFT_SHOULDER
  if shortcut or (tap and settings_button_rect().has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_F2):
   preferences.opened=true
   hud.queue_redraw()
   return
 if state=="TIDEHAWK" and not changelog_open:
  if e is InputEventKey and e.pressed and e.keycode==KEY_F8:
   start_benchmark()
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
  atlas.handle(self,e,tap,map_key or close_map)
  return
 if state=="" and walker.handle(self,e,tap): return
 if state=="" and music.handle(self,e,tap): return
 if state=="" and pad>=0 and (e is InputEventScreenTouch or e is InputEventScreenDrag): return
 if state=="" and (map_key or (tap and e.position.distance_to(Vector2(hud.size.x-190,105))<78.)):
  atlas.open(self)
  fingers.clear()
  trigger_buffer=0.
  rocket_buffer=0.
  return
 var confirm=(e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A,JOY_BUTTON_START]) or (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_ESCAPE])
 if state!="":
  trigger_buffer=0.
  rocket_buffer=0.
  if confirm or (tap and (state!="TIDEHAWK" or title_button(0).has_point(e.position))):
   if state in ["TIDEHAWK","PAUSED","CREW RECOVERED","SURVEY DELIVERED","ISLAND FREE"]: state=""
   elif sortie_complete: respawn()
   else: get_tree().reload_current_scene()
  return
 if (tap and e.position.y<90 and e.position.x>hud.size.x-98) or (confirm and not (e is InputEventJoypadButton and e.button_index==JOY_BUTTON_A)):
  state="PAUSED"
  fingers.clear()
 elif (tap and camera_button_rect().has_point(e.position)) or (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_V) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_RIGHT_STICK):
  cycle_camera()
 elif (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_X):
  defenses.use(self)
 elif e is InputEventScreenTouch:
  if tap: capture_touch(e.index,e.position)
  else: fingers.erase(e.index)
 elif e is InputEventScreenDrag and fingers.has(e.index): fingers[e.index].point=e.position

func load_camera_mode():
 var settings=ConfigFile.new()
 if camera_settings_path.is_empty() or settings.load(camera_settings_path)!=OK: return
 var saved=settings.get_value("flight","camera",CameraMode.TACTICAL)
 if saved is int and saved>=0 and saved<CAMERA_NAMES.size(): camera_mode=saved

func cycle_camera(): set_camera((camera_mode+1)%CAMERA_NAMES.size())

func set_camera(mode:int):
 camera_mode=mode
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
  if flat>7.5 or (delta.y<1. and not impacts.landed) or delta.y>9. or speed.length()>=3.:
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
 var altitude_ok=(delta.y>=2.8 or impacts.landed) and delta.y<=8.4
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
 if Vector2(offset.x,offset.z).length()>3.1 or (offset.y<3.0 and not impacts.landed) or offset.y>8.5 or speed.length()>=2.6:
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
  if g==null and shot.met.has("hard"):
   var point:Vector3=shot.end+shot.met.out*(.3 if shot.heavy else .05)
   var way:Vector3=shot.start.direction_to(shot.end)
   weapons.burst(point,shot.heavy,false,false)
   if shot.heavy:
    if shot.met.tree!=null and not forest.downed.has(forest.tag(shot.met.tree)): blaze.fell(self,shot.met.tree,way.slide(Vector3.UP),true)
    blaze.detonate(self,point,Armory.blast(world_zones),shot.damage+Armory.blast_damage(world_zones)-4,null,"blast")
   else:
    demolition.nick(self,shot.met,way,shot.damage)
    hostiles.blast(self,shot.end,.9,shot.damage)
  elif g==null:
   var water=shot.end.y<=.001
   if water: atmosphere.waves.splash(shot.end,.84 if shot.heavy else .23)
   weapons.burst(shot.end,shot.heavy,water,false)
   if shot.heavy: blaze.detonate(self,shot.end,Armory.blast(world_zones),shot.damage+Armory.blast_damage(world_zones)-4,null,"blast")
   else: hostiles.blast(self,shot.end,.9,shot.damage)
  elif not g is Dictionary: hostiles.struck(self,g,shot.damage,shot.end,shot.heavy,shot.ammo,shot.grade)
  elif g.hp>0:
   g.hp=maxi(0,g.hp-shot.damage)
   if shot.ammo=="emp":
    g.charge+=Armory.CHARGE[shot.grade-1]
    if g.charge>=1.:
     g.charge=-1.
     g.delay=maxf(g.delay,Armory.STALL[shot.grade-1])
   weapons.burst(shot.end,g.hp==0,false,true)
   if shot.heavy: blaze.detonate(self,shot.end,Armory.blast(world_zones),Armory.blast_damage(world_zones))
   if g.hp==0: emplacement_down(g)

func emplacement_down(g:Dictionary):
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
 var built:float=full_world.gorge.top_at(p,margin)
 if built>0.: return AABB(Vector3(p.x-1.,0.,p.y-1.),Vector3(2.,built,2.))
 return full_world.network.roof_at(p,margin)

func flight_surface(p:Vector2) -> float:
 var ground=atmosphere.ground_at(p)
 ground=maxf(ground,maxf(operations.top_at(p),roof_at(p,CitadelDistrict.ROTOR_MARGIN).end.y))
 return maxf(roads.deck(p),maxf(ground,full_world.pass_roof(p)))

func advance_flight(axis:Vector2,dt:float):
 var frame=Armory.frame(world_zones)
 var pace=preferences.share("pace")
 speed=motion.horizontal(speed,axis,dt,frame.speed*pace,frame.thrust*pace)
 craft.position+=(speed+sky.push(speed.length()))*dt
 # Past the edge of the map frontier.gd takes over. This is where the sea really ends.
 var bounds=hostiles.frontier.sea()
 var here=Vector2(craft.position.x,craft.position.z)
 here=here.clamp(bounds.position,bounds.end)
 craft.position.x=here.x
 craft.position.z=here.y
 var velocity=Vector2(speed.x,speed.z)
 var clearance=4.85 if supply.carrying else HOVER
 clearance+=10.*smoothstep(8.,Motion.TOP_SPEED,velocity.length())
 # Hold the chosen extra height without compromising terrain or sling clearance.
 clearance=minf(clearance+maxf(0.,altitude_trim),CEILING)
 var desired=maxf(minf(5.+altitude_trim,CEILING),flight_surface(here)+clearance)
 # Progressive preview. A peak fades in at the far edge of the corridor.
 var ahead=velocity*1.4
 var count=clampi(ceili(ahead.length()/2.),1,45)
 var local=desired
 for i in range(1,count+1):
  var t=float(i)/count
  var surface=flight_surface(here+ahead*t)
  desired=maxf(desired,lerpf(surface+clearance,local,smoothstep(.44,1.,t)))
 # Rise over trunks and masts at speed, and over anything solid right below.
 desired=impacts.clear(self,craft.position,velocity,desired)
 desired=maxf(desired,impacts.solids.top(craft.position.x,craft.position.z,craft.position.y+.4)+3.)
 craft.position.y=motion.follow(craft.position.y,desired,dt)

# The height the pilot adds. High up, where the ground is no longer close, it changes faster.
static func raised(trim:float,change:float) -> float:
 return clampf(trim+change*(1.+.9*smoothstep(25.,70.,trim)),-1.2,CEILING-HOVER)

# A floating stick is centred where the thumb landed.
func stick_center(i):
 if i==TouchRole.MOVE:
  for finger in fingers.values(): if finger.role==i and finger.has("anchor"): return finger.anchor
 return Vector2(164. if i==TouchRole.MOVE else hud.size.x-164.,hud.size.y-160.)

func weapon_center(i):
 if i==TouchRole.DEFENSE: return hud.size-Vector2(456.,151.)
 return hud.size-Vector2(330.,218. if i==TouchRole.GUN else 85.)

func floats(point:Vector2) -> bool:
 return preferences.on("stick") and point.x<hud.size.x*.42 and point.y>hud.size.y*.34

func grip(role:int,point:Vector2) -> Dictionary:
 if role!=TouchRole.MOVE or not floats(point): return {"role":role,"point":point}
 return {"role":role,"point":point,"anchor":point.clamp(Vector2.ONE*(THROW+17.),hud.size-Vector2.ONE*(THROW+17.))}

func capture_touch(index,point):
 if floats(point):
  for finger in fingers.values(): if finger.role==TouchRole.MOVE: return
  fingers[index]=grip(TouchRole.MOVE,point)
  return
 # Weapon buttons come first. They sit right beside the turning stick.
 for role in [TouchRole.GUN,TouchRole.ROCKET,TouchRole.DEFENSE,TouchRole.MOVE,TouchRole.LOOK]:
  if role==TouchRole.DEFENSE and defenses.fitted(self)=="": continue
  if role==TouchRole.ROCKET and Armory.frame(world_zones).has("bare"): continue
  var center=stick_center(role) if role<=TouchRole.LOOK else weapon_center(role)
  if point.distance_to(center)>(THROW+18. if role<=TouchRole.LOOK else 60.): continue
  for finger in fingers.values():
   if finger.role==role: return
  fingers[index]={"role":role,"point":point}
  if role==TouchRole.DEFENSE: defenses.use(self)
  return

func filtered_axis(v:Vector2) -> Vector2:
 var dead=preferences.share("dead")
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
  if Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)>.4: defenses.use(self)
 for finger in fingers.values():
  match finger.role:
   TouchRole.MOVE: stick=filtered_axis((finger.point-stick_center(TouchRole.MOVE))/THROW)
   TouchRole.LOOK: right_stick=filtered_axis((finger.point-stick_center(TouchRole.LOOK))/THROW)
   TouchRole.GUN: cannon=true
   TouchRole.ROCKET: missile=true
 var climb=Motion.soft(right_stick.y,preferences.share("dead"))*(1. if preferences.on("vertical") else -1.)
 altitude_trim=0. if impacts.landed else raised(altitude_trim,climb*preferences.of("climb")*dt)
 var agility:float=Armory.frame(world_zones).turn
 if impacts.landed: motion.turning=0.
 else: craft.rotation.y-=motion.turn(Motion.soft(right_stick.x,preferences.share("dead"))*Motion.TURN*preferences.share("turn")*agility,dt)
 var axis=view_axis(stick)
 # Only deliberate yaw and firing at a locked target may change heading.
 var dir=Vector3.ZERO
 if not impacts.land(self,climb,axis,dt): advance_flight(axis,dt)
 impacts.advance(self,dt)
 var target=null
 var distance=18.
 var assisted:bool=preferences.on("aim")
 for g in guns+hostiles.marks(self):
  if g.hp<=g.pending: continue
  var d=craft.position.distance_to(g.node.position)
  if d>=18.: continue
  if not assisted:
   # Without help, the nose has to point at the target.
   var line:Vector3=g.node.position-craft.position
   if absf(angle_difference(craft.rotation.y,atan2(-line.x,-line.z)))>.17+1.2/maxf(3.,d): continue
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
 if locked and not impacts.landed and preferences.on("autofire"): cannon=true
 if cannon and (not cannon_held or cooldown<=0.): trigger_buffer=.6
 cannon_held=cannon
 if missile and reload_time<=0 and (not rocket_held or locked):
  rocket_buffer=.6
  free_rocket=not locked
 rocket_held=missile
 var want_rocket=rocket_buffer>0. and rockets>0 and (locked or free_rocket)
 var shooting=trigger_buffer>0. or want_rocket
 if locked and shooting and assisted: dir=target.node.position-craft.position
 var yaw=atan2(-dir.x,-dir.z)
 if Vector2(dir.x,dir.z).length()>.08 and not impacts.landed:
  # Swing to the target quickly, then settle on it.
  var gap=absf(angle_difference(craft.rotation.y,yaw))
  craft.rotation.y=rotate_toward(craft.rotation.y,yaw,dt*clampf(gap*9.,1.2,Motion.AIM)*agility)
 else: yaw=craft.rotation.y
 aim_point=target.node.position+Vector3.UP*hostiles.aim_height(target) if locked else free_aim()
 var aligned=impacts.landed or absf(angle_difference(craft.rotation.y,yaw))<.26
 var heavy=want_rocket and reload_time<=0
 if aligned and (heavy or (trigger_buffer>0. and cooldown<=0)):
  if heavy:
   rockets-=1
   reload_time=.65
   rocket_buffer=0.
  cooldown=.13 if heavy else Armory.value(world_zones,"cooling",.13)*Armory.frame(world_zones).get("pace",1.)
  trigger_buffer=0.
  var round_power=cannon_power(target)
  var ammo=Armory.ammo(world_zones)
  weapons.warhead=Armory.frame(world_zones).warhead
  haptics.pulse(self,.45 if heavy else .14,.12 if heavy else .04)
  # Without a target a round stops at the first wall, trunk or rock on its way.
  var met={}
  if target==null:
   if camera_mode!=CameraMode.TACTICAL:
    # Aim at what the sight rests on, beyond the aircraft itself.
    var eye=cam.global_position
    var gaze=eye.direction_to(aim_point)
    aim_point=demolition.stop(self,eye+gaze*(maxf(0.,(craft.position-eye).dot(gaze))+2.),aim_point,heavy).p
   met=demolition.stop(self,weapons.barrel(craft,heavy),aim_point,heavy)
   aim_point=met.p
  weapons.launch(craft,aim_point,target,heavy,round_power,ammo,world_zones.power(ammo) if ammo!="" else 0,met)
  gunshot(craft.position,70.)
  gunshot(aim_point,22.,craft.position)
 trigger_buffer-=dt
 rocket_buffer-=dt
 if impacts.landed:
  impacts.pose(self,dt)
  return
 var local= speed.rotated(Vector3.UP,-craft.rotation.y)
 var lean=motion.push.rotated(Vector3.UP,-craft.rotation.y)
 craft.rotation.x=lerpf(clampf(local.z*.0055+lean.z*.007,-.27,.27),craft.rotation.x,impacts.ease)
 craft.rotation.z=lerpf(clampf(-local.x*.007-lean.x*.010,-.36,.36),craft.rotation.z,impacts.ease)

# Anybody peaceful within reach of a gun or of where its round lands gets away from it.
# from is where the gun is, when the noise is that of a round that lands.
func gunshot(point:Vector3,reach:float,from=null):
 townsfolk.gunfire(point,reach,from)
 wildlife.startle(point,reach)

# Damage of the next cannon round, from the fitted ammo and High Ground.
func cannon_power(target) -> float:
 if target==null: return 1.
 # Compare stored world heights at the same Vector3 precision. Subtracting
 # rounded heights can otherwise miss the exact 8 m threshold.
 var above=craft.position.y>=(target.node.position+Vector3.UP*Armory.HEIGHT).y
 return Armory.cannon(world_zones,"flak" if target is Dictionary else target.kind,above)

func combat(dt):
 for g in guns:
  if g.hp<=0: continue
  var diff=player.position-g.node.position
  g.node.rotation.y=atan2(-diff.x,-diff.z)
  g.delay-=dt
  if diff.length()<20.*Armory.frame(world_zones).lock and g.delay<=0 and not defenses.hidden(self) and not defenses.jamming():
   g.delay=randf_range(1.15,1.82)
   var start=g.node.to_global(Vector3(0,1.19,-2.06))
   if not flying() and walker.covered(self,start,player.position): continue
   var direction=start.direction_to(player.position+speed*.19)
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
  var closest=Geometry3D.get_closest_point_to_segment(player.position,old,shot[0].position)
  if closest.distance_to(player.position)<girth()+.05:
   hit=.32
   harm(8.)
   if not flying(): walker.sting(self,-shot[1],false)
   if not walker.active: weapons.burst(closest,false,false,true)
   shot[2]=0
  if shot[2]<=0:
   shot[0].queue_free()
   shots.erase(shot)

# How close a round must pass to hit.
func girth() -> float: return .48 if walker.active else (1.25 if rover.active else Armory.frame(world_zones).size)

func facing() -> float: return walker.yaw if walker.active else (rover.yaw if rover.active else craft.rotation.y)

# The player is in the helicopter, not on foot or behind a wheel.
func flying() -> bool: return player==craft

# All damage arrives here, to the helicopter, the vehicle or the pilot on foot.
func harm(damage:float):
 if mayday.falling: return
 damage*=preferences.toll()
 haptics.pulse(self,clampf(.25+damage*.05,.25,1.),.10+minf(.2,damage*.02))
 if walker.active: walker.wound(self,damage*walker.WOUND)
 elif rover.active: rover.wound(self,damage)
 elif not defenses.absorbs(self,damage): hp-=damage*Armory.plating(world_zones)

func near(p):
 return Vector2(craft.position.x-p.x,craft.position.z-p.z).length()<3.35

func clear_zone():
 if stage==3: return true
 return guns[2*stage].hp<=0 and guns[2*stage+1].hp<=0

func show_emplacement_wreck(g:Dictionary):
 g.hp=0
 g.node.hide()
 if not is_instance_valid(g.wreck):
  g.wreck=Landmarks.piece(self,"emplacement",g.node.position-Vector3.UP*.16)
  g.wreck.material_override=hostiles.kit.charred
  g.wreck.rotation=Vector3(.14,g.node.rotation.y,.10)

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
 salvage.restore(self)
 missions.reset(self)
 sway.reset()
 operations.reset()
 defenses.reset(self)
 trial.reset()
 hostiles.reset()
 signals.reset()
 blaze.reset()
 lamps.reset()
 radiance.reset()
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
 world_zones.outlook=[snappedf(sky.hour,.01),sky.kind]
 var error=world_zones.write_checkpoint(checkpoint_path,stage,sortie_complete)
 if error!=OK: push_warning("Could not save Tidehawk checkpoint: "+error_string(error))
 else: hangar.saved(self)
 return error

# The aircraft has come down. The screen names the reason.
func lose():
 if supply.carrying or supply.hold>0.: supply.reset(world_zones.ironclad_supplied)
 if harbor_launch.travelled>0.: harbor_launch.restore(world_zones.port_legs)
 survey_handover_hold=0.
 state="AIRCRAFT LOST"
 hangar.reset_hover()
 trial.reset()

func mission(dt):
 if not flying():
  # On the ground the pilot picks things up and logs survey beacons.
  port_moving=false
  active_service=rover.service(self,dt)
  hangar.advance(self,dt)
  salvage.advance(self,dt)
  if survey_rank()>=0 and survey_rank() not in AIR_SURVEYS: update_survey(dt)
  else: survey_hold=0.
  return
 port_moving=false
 if mayday.falling: return
 if not impacts.landed: fuel-=dt*mayday.burn(speed.length())*preferences.thirst()*Armory.frame(world_zones).get("thirst",1.)
 active_service=world_zones.service_pad_at(craft.position,stage) if speed.length()<3. else -1
 if active_service>=0:
  fuel=min(100.,fuel+dt*28.)
  hp=min(100.,hp+dt*22.)
  rockets=Armory.rockets(world_zones)
  defenses.service(self)
 mayday.watch(self,dt)
 if hp<=0 or fuel<=0:
  mayday.begin(self,hp>0.)
  return
 hangar.advance(self,dt)
 salvage.advance(self,dt)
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
 salvage.play(self,WorldZones.DUSTBOWL)

func update_mistfall_rescue(dt:float):
 var delta:Vector3=craft.position-mistfall_target()
 if Vector2(delta.x,delta.z).length()>5.1 or (delta.y<1. and not impacts.landed) or delta.y>9. or speed.length()>=3.:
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

# These surveys need the helicopter for a lift, a rescue or a flight.
const AIR_SURVEYS=[WorldZones.IRONCLAD,WorldZones.MISTFALL,WorldZones.CLOUDSPIRE,WorldZones.PORT_SOVEREIGN,WorldZones.CITADEL]

func update_survey(dt:float):
 var rank=survey_rank()
 if rank<0: return
 var delta:Vector3=player.position-WorldZones.POSITIONS[rank]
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
 if benchmark:
  if not benchmark.running(): return
  benchmark.open()
 if state=="":
  timer+=dt
  cooldown-=dt
  hit=max(0.,hit-dt)
  reload_time-=dt
  weapons.update_particles(dt)
  resolve_impacts(dt)
  if benchmark: benchmark.lap("shots and smoke")
  var previous=craft.position
  if walker.active: walker.advance(self,dt)
  elif rover.active: rover.advance(self,dt)
  elif mayday.falling: mayday.fall(self,dt)
  elif benchmark: benchmark.fly(self,dt)
  else: controls(dt)
  if rover.placed and not rover.active and rover.water(): rover.sea.idle(rover,self,dt)
  rover.mines.advance(self,dt)
  gunners.advance(self,dt)
  if benchmark: benchmark.lap("flying and driving")
  combat(dt)
  hostiles.advance(self,dt)
  signals.advance(self,dt)
  arrivals.advance(self,dt)
  defenses.advance(self,dt)
  if benchmark: benchmark.lap("enemies")
  rides.advance(self,dt)
  dents.advance(dt)
  if benchmark: benchmark.lap("parked vehicles")
  blaze.advance(self,dt)
  lamps.advance(self,dt)
  if benchmark: benchmark.lap("fire and lamps")
  if benchmark:
   benchmark.shut()
   return
  mission(dt)
  if state=="" and flying() and not mayday.falling: trial.advance(self,previous,dt)
  if world_zones.scan(player.position): save_checkpoint()
  radio.advance(dt)
  radio.watch(self,dt)
 elif state=="AIRCRAFT LOST": mayday.smoulder(self,dt)

func _process(dt):
 if benchmark:
  benchmark.tick(self)
  if not benchmark.running(): return
  benchmark.open()
  update_view(minf(dt,.066))
  benchmark.shut()
  return
 dt=min(dt,.066)
 update_view(dt)
 music.advance(self,dt)
 radio.voice.stream_paused=state!=""

var air_strength=0.
func vegetation(hub:Vector3,strength:float,focus:Vector3,budget=1):
 air_strength=strength
 RenderingServer.global_shader_parameter_set("rotor_air",Vector4(hub.x,hub.y,hub.z,strength))
 var wind=atmosphere.COAST_WIND.normalized()+atmosphere.weather_wind.limit_length(1.25)
 RenderingServer.global_shader_parameter_set("coastal_air",wind)
 meadow.visible=strength>=0.
 if meadow.visible: meadow.stream(self,focus,budget)

func populate_forest(budget=1):
 forest.stream(self,cam.position,budget)
 var seen=state=="" and camera_mode!=CameraMode.NOSE and not walker.active and cam.position.distance_squared_to(player.position)>9.
 forest.part(player.position,(6.5 if player==craft else 4.5) if seen else 0.)

func update_view(dt):
 airframe.display(self,hangar.model(self),hangar.coat(self),hangar.squad(self))
 trial.refresh(self)
 roads.history.tick(player.position,dt)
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
 for group in survivors+[mistfall_crew]:
  if not group.visible or group.position.distance_squared_to(craft.position)>160.*160.: continue
  var wave=atmosphere.elapsed*5.5+group.position.x
  for k in group.get_child_count():
   Cast.step(group.get_child(k),0.,0.,0.,.5+.5*sin(wave*.1+k))
   if k==0: Cast.perform(group.get_child(k),"wave",wave*.11)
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
 if benchmark: benchmark.lap("markers")
 full_world.refresh(player.position)
 if benchmark: benchmark.lap("ground")
 engine.volume_db=engine_db+linear_to_db(maxf(.0001,minf(1.,impacts.spin/.22)/(1.+(maxf(0.,walker.flat(player.position,craft.position)-2.)*.12 if not flying() else 0.))))
 engine.pitch_scale=(.88+minf(speed.length(),34.)*.023)*lerpf(.62,1.,impacts.spin)
 airframe.animate(self,dt)
 walker.view(self,dt)
 rover.view(self,dt)
 rush.advance(self,dt)
 rover.ruts.advance(self,dt)
 update_camera(dt)
 rush.view(self)
 optics.view(self,dt)
 droplets.view(self,dt)
 closeup.view(cam,dt)
 if benchmark: benchmark.lap("camera and aircraft")
 populate_forest()
 if benchmark: benchmark.lap("plants")
 weather.steady=sky.rain if state!="TIDEHAWK" else 0.
 weather.advance(dt if state=="" else 0.,player.position,cam.position)
 sky.advance(self,dt if state=="" else 0.)
 radiance.advance(self,dt)
 atmosphere.night=sky.lamps
 if benchmark: benchmark.lap("weather and light")
 if state in ["","TIDEHAWK"]: wildlife.advance(self,dt,player.position if state=="" else cam.position)
 if benchmark: benchmark.lap("animals")
 if state=="": townsfolk.advance(self,dt)
 if benchmark: benchmark.lap("people and cars")
 graffiti.advance(self,dt)
 ambience.advance(self,dt)
 atmosphere.spin=impacts.spin
 atmosphere.weather_wind=Vector2(CoastalWeather.STREAK_VELOCITY.x,CoastalWeather.STREAK_VELOCITY.z)*weather.intensity*.24+sky.gust*.6
 var air_pose=craft.get_global_transform_interpolated() if is_physics_processing() else craft.global_transform
 var strength=0. if state=="AIRCRAFT LOST" else impacts.spin
 if benchmark: benchmark.lap("sounds and posters")
 vegetation(air_pose*rotor.position,strength,air_pose.origin if flying() else player.position)
 if benchmark: benchmark.lap("plants")
 atmosphere.update_effects(0. if state in ["PAUSED","WORLD MAP"] else dt,craft,speed if flying() else Vector3.ZERO,null if flying() else player.position)
 harbor_launch.update_water(self,sea_material,atmosphere.elapsed,dt if state in ["","AIRCRAFT LOST"] else 0.,port_moving)
 heat_haze.visible=not preferences.calm() and preferences.on("effects")
 if heat_haze.visible: heat_haze.update_effects(cam,craft,speed if flying() else Vector3.ZERO,atmosphere.plumes,atmosphere.elapsed)
 leaves.set_shader_parameter("wash_frame",atmosphere.wash_frame)
 leaves.set_shader_parameter("wash_flow",atmosphere.wash_flow)
 leaves.set_shader_parameter("wash_lean",atmosphere.wash_lean)
 leaves.set_shader_parameter("wash_time",atmosphere.elapsed)
 if benchmark: benchmark.lap("water and air")
 atlas.refresh(self,dt)
 if state!="WORLD MAP" or atlas.due(self,dt): hud.queue_redraw()
 var playing:bool=state=="" and not (hangar.opened or garage.opened or benchmark!=null)
 hud.modulate.a=preferences.share("hud") if playing else 1.
 touch.visible=playing and pad<0
 if touch.visible:
  touch.modulate.a=preferences.share("touch")
  touch.queue_redraw()

# Reflections cost a second view of the world, so they rest when no water is near.
const WATER_COLUMNS=12
const WATER_REACH=420.
var water_near=true
var mirrored=1.           # How strong the mirror shows in the water.
var water_column=0
var water_shift=Vector2(.5,.5)
var water_found=false
var water_misses=0        # Searches since the camera last saw water.
func reflect():
 var on:bool=preferences.on("water") and (water_near or mirrored>0.)
 mirror.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE if on else SubViewport.UPDATE_DISABLED
 sea_material.set_shader_parameter("mirrored",mirrored if on else 0.)

# The mirror draws the coast a second time, so it only runs while the camera really sees water.
# One column of sight lines each frame finds out, and the reflection fades in and out.
func look_for_water(view:Transform3D,fov:float,dt:float):
 var aspect:float=hud.size.aspect()
 var high=tan(deg_to_rad(fov)*.5)
 var across=(water_column+water_shift.x)/WATER_COLUMNS*2.-1.
 for row in 8:
  if water_found: break
  var ray=-view.basis.z+view.basis.x*(across*high*aspect)+view.basis.y*(((row+water_shift.y)/8.*2.-1.)*high)
  if ray.y>-.002 or view.origin.y<=0.: continue
  var far=view.origin.y/-ray.y
  if far*ray.length()>WATER_REACH: continue
  var end=view.origin+ray*far
  if height(end.x,end.z)>.3: continue
  water_found=true
  for share in [.97,.9,.78,.6,.35]:
   var p=view.origin+ray*far*share
   if height(p.x,p.z)>p.y:
    water_found=false
    break
 water_column+=1
 if water_found or water_column>=WATER_COLUMNS:
  water_misses=0 if water_found else water_misses+1
  water_found=false
  water_column=0
  water_shift=Vector2(randf(),randf())
 var wet=water_misses<3
 var goal=1. if wet else 0.
 if wet==water_near and mirrored==goal: return
 water_near=wet
 mirrored=move_toward(mirrored,goal,dt*2.2)
 reflect()

func update_camera(dt:float):
 var body=player if not hangar.opened and state!="TIDEHAWK" else craft
 var afoot:bool=walker.active and body==walker
 var driven:bool=rover.active and body==rover or garage.opened
 var pose=body.get_global_transform_interpolated() if is_physics_processing() else body.global_transform
 var heading=pose.basis.get_euler().y
 var outside=not FullWorld.contains_detail(Vector2(pose.origin.x,pose.origin.z))
 var mode=CameraMode.NOSE if afoot or driven else (CameraMode.TACTICAL if state=="TIDEHAWK" or hangar.opened else camera_mode)
 var forward_view=mode!=CameraMode.TACTICAL
 mist_material.set_shader_parameter("forward_view",forward_view)
 cam.fov=[32.,52.,63.][mode] if not afoot else walker.zoom()
 if driven: cam.fov=42. if garage.opened else rover.zoom(self)
 elif not afoot: cam.fov+=rush.kick(self,mode)
 var view_depth=5800. if outside or forward_view else 140.
 reflected.fov=cam.fov
 var mirror_depth=420. if outside or forward_view else 140.
 var reflection_size=Vector2i(get_viewport().get_visible_rect().size/(2.5 if preferences.of("water")!=1 else 5.))
 if mirror.size!=reflection_size: mirror.size=reflection_size
 # Move the water's mesh bounds with the aircraft while sampling waves in world space.
 sea.position=Vector3(pose.origin.x,0.,pose.origin.z)
 var spread=820. if forward_view else (580. if outside else 110.)
 var cruise_scale=smoothstep(12.,Motion.TOP_SPEED,speed.length()) if not preferences.calm() else .4
 var focus=pose.origin+speed.limit_length(26.)*.29-Vector3.UP*2.3
 var offset=Vector3(0.,24.,27.)*(1.+cruise_scale*.75)
 if hangar.opened:
  var shot=hangar.view(self,pose.origin,dt)
  focus=shot[0]
  offset=shot[1]
 elif state=="TIDEHAWK":
  focus=pose.origin
  offset=Vector3(7.,7.6,-10.)
 elif driven:
  var shot=garage.lens(self,dt) if garage.opened else rover.lens(self,pose,dt)
  focus=shot[0]
  offset=shot[1]
 elif afoot:
  var eye:Vector3=walker.eye(pose.origin)
  focus=eye+walker.gaze()*20.
  offset=eye-focus
 elif mode==CameraMode.CHASE:
  camera_heading=lerp_angle(camera_heading,heading,1.-exp(-dt*[5.,8.,16.][preferences.of("follow")]))
  var forward=Vector3.FORWARD.rotated(Vector3.UP,camera_heading)
  focus=pose.origin+forward*(3.1+4.*cruise_scale)+Vector3.UP*.25
  offset=Vector3.UP*(5.4+3.*cruise_scale)-forward*(13.5+11.*cruise_scale)
 elif mode==CameraMode.NOSE:
  var nose=pose*airframe.current().nose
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
 if afoot: cam.rotate_object_local(Vector3.BACK,walker.roll())
 if not forward_view and state!="TIDEHAWK" and not hangar.opened:
  var size=get_viewport().get_visible_rect().size
  var reach=tactical_water_reach(cam.transform,sea.position,cam.fov,size.aspect())
  view_depth=maxf(view_depth,reach.x)
  mirror_depth=maxf(mirror_depth,reach.x)
  # tide.gdshader maps the edge to 26 + outer_span metres.
  spread=maxf(spread,reach.y-26.)
 cam.far=view_depth
 look_for_water(cam.transform,cam.fov,dt)
 reflected.far=mirror_depth
 sea_material.set_shader_parameter("outer_span",spread)
 var open_sea=5000. if view_depth>1000. else 0.
 sea_material.set_shader_parameter("horizon_span",open_sea)
 if spread+open_sea+26.>sea.custom_aabb.end.x:
  var radius=ceilf((spread+open_sea+26.)/100.)*100.
  sea.custom_aabb=AABB(Vector3(-radius,-2.,-radius),Vector3(radius*2.,4.,radius*2.))
 var across_water=Vector3(1.,-1.,1.)
 reflected.position=cam.position*across_water
 reflected.look_at(focus*across_water)
 if mirrored>0.:
  dim.transform=sun.transform
  dim.light_color=sun.light_color
  dim.light_energy=sun.light_energy
  dim.visible=sun.visible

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
 projected=projected.clamp(limits.position,limits.end)
 return rover.pedals.aside(self,projected) if rover.active and pad<0 else projected

func label(p,t,size=20,color=Color.WHITE,center=false):
 var font=ThemeDB.fallback_font
 if center: p.x-=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
 hud.draw_string_outline(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color(0,0,0,.63*color.a))
 hud.draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func ring(p,r,c):
 hud.draw_arc(p,r,0,TAU,64,c,2.5,true)

# The row of buttons on the title, from left to right. Number 5, NEW GAME, stands beside RESUME.
func title_row() -> Array: return [0,5,1,2,3,4] if under_way() else [0,1,2,3,4]

func title_width(index:int) -> float:
 return [206.,184.,172.,158.,186.,186.][index] if under_way() else [232.,192.,186.,184.,192.,0.][index]

func title_button(index:int) -> Rect2:
 var row=title_row()
 var left=(hud.size.x-row.reduce(func(sum,i): return sum+title_width(i)+12.,-12.))*.5
 for i in row:
  if i==index: return Rect2(left,hud.size.y-91.,title_width(i),53.)
  left+=title_width(i)+12.
 return Rect2(-999.,-999.,0.,0.)

func hangar_button_rect() -> Rect2:
 return title_button(1) if state=="TIDEHAWK" else hangar.button()

func settings_button_rect() -> Rect2:
 return title_button(2) if state=="TIDEHAWK" else preferences.button(self)

func saves_button_rect() -> Rect2:
 return title_button(3) if state=="TIDEHAWK" else saves.button(self)

func menu_button_rect() -> Rect2: return Rect2(802.,44.,234.,60.)

# A game on file can be continued.
func begun() -> bool: return stage>0 or sortie_complete or not world_zones.destroyed.is_empty()

# There is a game to go back to: on file, or still in the air behind the title.
func under_way() -> bool: return begun() or airborne

# From the pause screen to the title. The game waits there, and progress goes on file.
func to_menu():
 if begun() and not checkpoint_path.is_empty(): save_checkpoint()
 airborne=true
 state="TIDEHAWK"
 hud.queue_redraw()

func draw_title():
 title_art.backdrop(hud,preferences.calm())
 var words={0:"RESUME  /  A" if under_way() else "START  /  A",5:"NEW GAME  /  B",1:"HQ HANGAR  /  RB",2:"SETTINGS  /  LB",3:"SAVES  /  X",4:"CHANGELOG  /  Y"}
 var row=title_row()
 var left=title_button(row[0]).position.x-28.
 var area=Rect2(left,hud.size.y-114.,hud.size.x-left*2.,114.)
 title_art.paper(hud,area)
 for index in row: title_art.button(hud,title_button(index),words[index],index==0)
 var note=release_label(0)
 if sortie_complete: note+="      /      YOUR GAME: %d OF %d SITES FREED"%[stage+world_zones.liberated.size(),world_zones.POSITIONS.size()-1]
 elif stage>0: note+="      /      YOUR GAME: %d OF 3 CREWS HOME"%stage
 title_art.caption(hud,area.position+Vector2(0.,100.),note,16,area.size.x)
 if saves.starting: saves.draw_starting(self)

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
 if garage.opened:
  garage.draw(self)
  return
 if preferences.opened:
  preferences.draw(self)
  return
 if saves.opened:
  saves.draw(self)
  return
 if changelog_open:
  display_changelog()
  return
 if state=="WORLD MAP":
  atlas.draw(self)
  return
 if state=="TIDEHAWK":
  draw_title()
  return
 if state!="":
  hud.draw_rect(Rect2(0,0,w,h),Color(.01,.04,.065,.25))
  hud.draw_rect(Rect2(0,h-217,w,217),dark)
  hud.draw_rect(Rect2(58,h-189,65,5),GOLD)
  if state in ["AIRCRAFT LOST","PILOT DOWN"]: label(Vector2(58,h-145),hostiles.cause(),25,Color("ffb35c"))
  else: label(Vector2(58,h-147),"KESTREL SOUND   /   "+release_label(0),19,BLUE)
  if state=="PAUSED":
   var service=hangar.button()
   hud.draw_rect(service,Color("12333e"))
   hud.draw_rect(service,GOLD,false,2.)
   label(service.get_center()+Vector2(0,7),"HQ HANGAR   /   RB",20,GOLD,true)
   var options=preferences.button(self)
   hud.draw_rect(options,Color("12333e"))
   hud.draw_rect(options,BLUE,false,2.)
   label(options.get_center()+Vector2(0,7),"SETTINGS   /   LB",20,BLUE,true)
   for extra in [[saves.button(self),"SAVE GAME   /   X"],[menu_button_rect(),"MAIN MENU   /   BACK"]]:
    hud.draw_rect(extra[0],Color("12333e"))
    hud.draw_rect(extra[0],Color(1.,1.,1.,.55),false,2.)
    label(extra[0].get_center()+Vector2(0,7),extra[1],20 if extra[1].length()<18 else 18,Color.WHITE,true)
  var notes=changelog_button_rect()
  hud.draw_rect(notes,Color("17404b"))
  label(notes.get_center()+Vector2(0,6),"CHANGELOG  /  Y",18,Color.WHITE,true)
  label(Vector2(54,h-76),state,57)
  var prompt="Clear the guns. Hover over each crew. Return to base."
  if state=="ISLAND FREE": prompt=operations.summary(self)
  elif state in ["AIRCRAFT LOST","PILOT DOWN"]: prompt="Continue from %s. Destroyed targets stay destroyed."%world_zones.pad_name(world_zones.nearest_pad(player.position,stage)) if sortie_complete else "Restart at Tidehawk Atoll from your last checkpoint."
  elif sortie_complete and survey_rank()>=0: prompt="All crews recovered. Clear hostile sites to open their pads, or follow the gold marker."
  elif state=="SURVEY DELIVERED": prompt="%d survey sites logged. %d Kestrel crews home."%[world_zones.surveyed,stage]
  elif survey_handover_ready(): prompt="Return to Tidehawk Atoll to hand over the mainland survey."
  elif sortie_complete: prompt="Mainland survey on file. Continue in free flight."
  label(Vector2(58,h-34),prompt,21)
  var button=Rect2(w-337,h-140,278,78)
  hud.draw_rect(button,GOLD)
  hud.draw_string(ThemeDB.fallback_font,button.position+Vector2(0,49),"CONTINUE    /    A" if state in ["PAUSED","CREW RECOVERED","SURVEY DELIVERED","ISLAND FREE"] else "RETRY    /    A",HORIZONTAL_ALIGNMENT_CENTER,278,24,Color("122127"))
  return
 if walker.scoped() and not optics.visible: walker.scope(self)
 if not flying(): walker.draw_pain(self)
 elif hit>0: hud.draw_rect(Rect2(0,0,w,h),Color(1,.07,.01,hit*preferences.share("flash")))
 hud.draw_rect(Rect2(32,24,314,86),dark)
 var names=["HEALTH","AMMO"] if walker.active else (["HULL","GUN" if rover.armed() else "SPEED"] if rover.active else ["HULL","FUEL"])
 var levels=[walker.health,100.*walker.loaded/walker.full()] if walker.active else ([rover.hull,100.*(1.-rover.heat) if rover.armed() else minf(100.,100.*rover.velocity.length()/rover.spec.top)] if rover.active else [hp,fuel])
 for i in 2:
  var amount=clampf(levels[i],0.,100.)
  var c=RED if amount<25 and names[i]!="SPEED" else [BLUE,GOLD][i]
  label(Vector2(49,58+i*34),names[i],17 if not walker.active else 15,c)
  hud.draw_rect(Rect2(117,46+i*34,158,9),Color("45585b"))
  hud.draw_rect(Rect2(117,46+i*34,1.58*amount,9),c)
  label(Vector2(286,58+i*34),str(walker.loaded if walker.active and i==1 else maxi(0,ceili(amount))),16)
 for i in Armory.plates(world_zones) if flying() else 0:
  # Reactive plates sit along the top of the hull bar.
  hud.draw_rect(Rect2(117.+i*40.,37.,34.,5.),Color("5fe0bd") if i<defenses.plates else Color("45585b"))
 var outlook:String=sky.label(weather.intensity)
 var wide=ThemeDB.fallback_font.get_string_size(outlook,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
 hud.draw_rect(Rect2(32.,115.,77.+wide,30.),dark)
 label(Vector2(46.,136.),sky.clock(),15,GOLD if sky.day>.2 else BLUE)
 label(Vector2(95.,136.),outlook,15,BLUE if weather.intensity>.28 or sky.fog>.5 else Color("dfe9ea"))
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
 var objective="%s   /   %s   /   %d m"%[task,zone.to_upper(),roundi((player.position-goal()).length())]
 # A mission that is tracked, or under way, takes the place of the survey.
 var op=operations.current(self)
 if op: objective="%s   /   %s   /   %s"%[op.title().to_upper(),op.o.name.to_upper(),distance_text(op.apart(player.position,op.goal(self)))]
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
 if op: status=op.orders(self) if op.site(self) else "FOLLOW THE GOLD MARKER"
 elif walker.active: status="ON FOOT"
 elif rover.active: status=rover.spec.name.to_upper()+("   /   REPAIRING" if active_service>=0 and rover.hull<100. else "")
 label(Vector2(mid.x,80),status,17,Color.WHITE,true)
 var hold=survey_hold if surveying else winch
 if op: hold=0.
 elif supplying: hold=supply.hold*1.65/supply.required_time()
 elif gorge: hold=mistfall_hold*1.65/(MISTFALL_UNLOAD_SECONDS if mistfall_carrying else RECOVERY_SECONDS)
 elif recovering: hold=recovery_hold*1.65/RECOVERY_SECONDS
 elif relaying: hold=cloudspire_hold*1.65/CLOUDSPIRE_TERMINAL_TIME
 elif escorting: hold=1.65*harbor_launch.travelled/harbor_launch.leg_lengths[harbor_launch.leg]
 elif scanning: hold=1.65*citadel_hold/CitadelDistrict.HOVER_SECONDS
 elif handing_over: hold=1.65*survey_handover_hold/SURVEY_HANDOVER_SECONDS
 if hold>0: hud.draw_rect(Rect2(mid.x-90,95,180*hold/1.65,7),BLUE)
 var radar=Vector2(w-190,105)
 if not preferences.on("radar"):
  # A plain button opens the map. Everything else the radar shows is drawn out of sight.
  var box=Rect2(radar-Vector2(66.,28.),Vector2(132.,56.))
  hud.draw_rect(box,dark)
  hud.draw_rect(box,BLUE,false,2.)
  label(radar+Vector2(0.,7.),"MAP",20,BLUE,true)
  radar.y=-4000.
 hud.draw_circle(radar,78,dark)
 ring(radar,78,BLUE)
 label(radar+Vector2(0,101),"WORLD MAP",15,BLUE,true)
 for rank in WorldZones.POSITIONS.size():
  if rank!=goal_rank() and not world_zones.discovered[rank]: continue
  var aimed:bool=rank==goal_rank() and op==null
  if op and rank==goal_rank() and not world_zones.discovered[rank]: continue
  var destination:Vector3=goal() if aimed else WorldZones.POSITIONS[rank]
  var relative=destination-player.position
  var blip=Vector2(relative.x,relative.z)*1.65
  if not aimed and blip.length()>65.: continue
  var loc=radar+blip.limit_length(65.)
  hud.draw_circle(loc,5,GOLD if aimed else Color.GRAY)
  if aimed: ring(loc,10,GOLD)
 if op:
  var to:Vector3=op.goal(self)-player.position
  var loc=radar+(Vector2(to.x,to.z)*1.65).limit_length(65.)
  hud.draw_circle(loc,5,GOLD)
  ring(loc,10,GOLD)
 if trial.index==0 and timer>=trial.until:
  hangar.flight_hud(self,radar)
  salvage.flight_hud(self,radar)
  missions.flight_hud(self,radar)
  operations.flight_hud(self,radar)
 if flying(): trial.draw_hud(self,radar)
 radio.draw(self)
 music.draw(self)
 hostiles.draw_hud(self,radar)
 signals.draw(self)
 arrivals.draw(self)
 if world_zones.waypoint!=null:
  var relative:Vector2=world_zones.waypoint-Vector2(player.position.x,player.position.z)
  var pin_offset=(relative*1.65).limit_length(64.)
  draw_waypoint_pin(radar+pin_offset,6.)
  label(radar+Vector2(0,124),"WAYPOINT  "+distance_text(relative.length()),15,PIN,true)
 hud.draw_circle(radar,4,BLUE)
 if not flying():
  if walker.active: rides.radar(self,radar)
  if walker.active and rover.placed and not rover.wrecked: walker.wheels_mark(self,radar+(Vector2(rover.base.x-player.position.x,rover.base.z-player.position.z)*1.65).limit_length(65.),.7)
  var parked=(Vector2(craft.position.x-player.position.x,craft.position.z-player.position.z)*1.65).limit_length(65.)
  walker.emblem(self,radar+parked,.7)
 var heading=Vector3.FORWARD.rotated(Vector3.UP,facing())
 hud.draw_line(radar,radar+Vector2(heading.x,heading.z)*11.,BLUE,2.,true)
 if pad<0: label(Vector2(w-65,63),"II",30,Color.WHITE,true)
 var dest=guide_position(op.goal(self) if op else goal()+Vector3.UP*1.6,Rect2(55.,204.,w-110.,h-274.))
 ring(dest,23+3*sin(timer*4),GOLD)
 label(dest+Vector2(0,6),"!" if op else ("H" if goal_rank()==0 else "+"),20,GOLD,true)
 if world_zones.waypoint!=null:
  var pin:Vector2=world_zones.waypoint
  var projected=Vector3(pin.x,maxf(0.,height(pin.x,pin.y))+1.5,pin.y)
  var hud_pin=guide_position(projected,Rect2(48.,204.,w-96.,h-290.))
  # Keep the objective readable when both guides point to the same site.
  if hud_pin.distance_to(dest)<32.:
   hud_pin.y=dest.y-35. if dest.y>189. else dest.y+35.
  draw_waypoint_pin(hud_pin,11.)
 for g in guns:
  if g.hp>0 and player.position.distance_to(g.node.position)<18:
   var marker:Vector3=g.node.position+Vector3.UP*2
   if not cam.is_position_behind(marker):
    var pos=cam.unproject_position(marker)
    hud.draw_rect(Rect2(pos.x-21,pos.y,g.hp*7,5),RED)
 if walker.active:
  walker.draw(self)
  return
 if rover.active:
  rover.draw(self)
  return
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
 label(Vector2(47,178),"AGL  %.1f m    %s"%[agl,"%+.1f"%altitude_trim if altitude_trim<CEILING-HOVER else "TOP"],17,RED if hostiles.skywatch.lock>0. else BLUE)
 impacts.draw(self)
 if pad>=0:
  if impacts.landed: label(Vector2(mid.x,hud.size.y-78.),"Y   GET OUT"+("      D-PAD UP   VEHICLES" if garage.pad_id(self)>=0 else ""),19,BLUE,true)
  label(Vector2(47,214),"ROCKETS  %d"%rockets if not Armory.frame(world_zones).has("bare") else "4 SOLDIERS",17,GOLD)
  var id=defenses.fitted(self)
  if id!="": label(Vector2(176,214),"X   %s"%Armory.ITEMS[id].tag if defenses.wait<=0. else "%s  %d s"%[Armory.ITEMS[id].tag,ceili(defenses.wait)],17,Color("5fe0bd") if defenses.wait<=0. else Color("c3ced2"))
  return

# Everything a thumb rests on, on a layer of its own. Helpers draw on hud, so it stands in.
func draw_touch():
 var main=hud
 hud=touch
 if walker.active: walker.draw_touch(self)
 elif rover.active: rover.draw_touch(self)
 else: draw_sticks()
 hud=main

func draw_sticks():
 var dark=Color(.018,.055,.074,.77)
 for i in 2:
  var base=stick_center(i)
  var accent=BLUE if i==0 else GOLD
  hud.draw_circle(base,THROW+3.,Color(.02,.07,.08,.48))
  ring(base,THROW+3.,Color(accent,.72))
  for axis in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
   hud.draw_line(base+axis*(THROW-15.),base+axis*(THROW-2.),accent,3.,true)
  hud.draw_circle(base+(stick if i==0 else right_stick)*(THROW-34.),34.,Color(accent,.72))
  label(base+Vector2(0,THROW+27.),["MOVE  /  STRAFE","TURN  /  ALTITUDE"][i],17,Color.WHITE,true)
 for i in 1 if Armory.frame(world_zones).has("bare") else 2:
  var p=weapon_center(TouchRole.GUN+i)
  hud.draw_circle(p,54,dark)
  ring(p,54,[BLUE,GOLD][i])
  label(p+Vector2(0,7),["GUN","RKT  "+str(rockets)][i],19,Color.WHITE,true)
  if i==0 and Armory.ammo(world_zones)!="": label(p+Vector2(0,29),Armory.ITEMS[Armory.ammo(world_zones)].tag,14,GOLD,true)
 if defenses.fitted(self)!="": defenses.draw(self,weapon_center(TouchRole.DEFENSE))
 if impacts.landed: walker.tag(self,walker.button(self),"E","GET OUT")
 if garage.pad_id(self)>=0: walker.tag(self,garage.button(self),"G","VEHICLES")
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

# The map and the actual jump share the same guard, including tap and gamepad.
func travel_blocker(rank:int) -> String:
 if not flying(): return "Get back in your helicopter to travel."
 if mistfall_carrying: return "Deliver the Mistfall crew before travelling."
 if supply.carrying: return "Deliver the Ironclad supplies before travelling."
 if rank<0: return "Select a service pad to travel."
 if rank>=WorldZones.POST:
  if not world_zones.pad_unlocked(rank,stage): return "Take this place first. Then you can travel here."
 elif sortie_complete and world_zones.contested(rank): return "Destroy every target here to open this pad."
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
 var destination:Vector3=world_zones.pad_point(rank)+Vector3.UP*5.
 if rank>=WorldZones.FIRST_SURVEY: destination.y=pad_floor(rank)+5.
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
 var rank=world_zones.nearest_pad(player.position,stage)
 if rover.wrecked: rover.remove(self)
 rides.reset()
 rover.mines.reset()
 gunners.reset()
 restore_checkpoint()
 hostiles.reset()
 signals.reset()
 missions.reset(self)
 sway.reset()
 operations.reset()
 blaze.reset()
 lamps.reset()
 radiance.reset()
 for shot in shots: shot[0].queue_free()
 shots.clear()
 for shot in weapons.missiles: shot.body.queue_free()
 weapons.missiles.clear()
 hp=100.
 fuel=100.
 rockets=Armory.rockets(world_zones)
 hit=0.
 winch=0.
 held_target=null
 place_at(rank)
 state=""
 music.reset()
 radio.tell("lost")

# The pad on the dam is far above the ground.
func pad_floor(rank:int) -> float:
 var p:Vector3=world_zones.pad_point(rank)
 return maxf(p.y if rank>=WorldZones.POST else 0.,atmosphere.ground_at(Vector2(p.x,p.z)))

func place_at(rank:int):
 walker.board(self)
 impacts.reset()
 mayday.reset(self)
 craft.position=world_zones.pad_point(rank)+Vector3.UP*5.
 if rank>=WorldZones.FIRST_SURVEY:
  craft.position.y=pad_floor(rank)+5.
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
