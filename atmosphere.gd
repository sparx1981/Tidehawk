extends Node3D

const VOLUME = preload("res://volume.gdshader")
const WEAR = preload("res://wear.png")
const SHORE_PROFILE = preload("res://shore_profile.gd")
var plumes=[]
var trail:=PackedVector4Array()
var elapsed=0.
var sample_clock=0.
var wash
var beam=SpotLight3D.new()
var ocean
var heights
var terrain_surface:Image
var full_world
var world_heights:ImageTexture
var waves=preload("res://waves.gd").new()
var wash_frame:=Vector4(0.,0.,3.45,0.)
var wash_flow:=Vector2.ZERO
var weather_wind:=Vector2.ZERO
var spin=1.                 # Rotor speed, from impacts.gd.
var night=0.                # Lamps lit, from heavens.gd.
var wash_advection:=Vector2.ZERO
var wash_lean:=Vector2.ZERO
var wash_offset:=Vector2.ZERO
var previous_aircraft:=Vector2.ZERO
var previous_emission:=0.
var have_footprint:=false
var roof_at:Callable

const COAST_WIND:=Vector2(.48,-.28)
const ROTOR_HEIGHT:=1.23
const WAKE_INTERVAL:=.16
const WAKE_SAMPLES:=8

func box(size,center,is_smoke):
 var proxy=MeshInstance3D.new()
 proxy.mesh=BoxMesh.new()
 proxy.mesh.size=size
 proxy.layers=2
 proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat=ShaderMaterial.new()
 mat.shader=VOLUME
 mat.render_priority=3 if is_smoke else 2
 mat.set_shader_parameter("extent",size*.5)
 mat.set_shader_parameter("wear",WEAR)
 mat.set_shader_parameter("terrain_height",heights)
 mat.set_shader_parameter("terrain_origin",Vector2(waves.terrain_origin)+Vector2.ONE*.5)
 mat.set_shader_parameter("world_terrain_height",world_heights)
 mat.set_shader_parameter("world_origin",full_world.ORIGIN)
 mat.set_shader_parameter("world_cell",full_world.CELL)
 mat.set_shader_parameter("smoke",is_smoke)
 proxy.material_override=mat
 add_child(proxy)
 proxy.position=center
 return proxy

func setup(sea,ground,surface:Image,initial,grid_origin:Vector2i,world):
 ocean=sea
 full_world=world
 world_heights=ImageTexture.create_from_image(world.surface)
 waves.world_depths=world.depths
 waves.world_origin=world.ORIGIN
 waves.world_cell=world.CELL
 waves.setup(ocean,ground,initial,grid_origin)
 ocean.set_shader_parameter("world_shore_profile",ImageTexture.create_from_image(SHORE_PROFILE.bake(world.depths,world.CELL)))
 ocean.set_shader_parameter("world_origin",world.ORIGIN)
 ocean.set_shader_parameter("world_cell",world.CELL)
 terrain_surface=surface
 heights=ImageTexture.create_from_image(surface)
 var shore=ImageTexture.create_from_image(SHORE_PROFILE.bake(ground,waves.CELL))
 ocean.set_shader_parameter("shore_profile",shore)
 ocean.set_shader_parameter("terrain_origin",Vector2(grid_origin)+Vector2.ONE*.5)
 wash=box(Vector3(16,6,16),Vector3.ZERO,false)
 trail.resize(WAKE_SAMPLES)
 ocean.set_shader_parameter("wake_interval",WAKE_INTERVAL)
 beam.light_color=Color("ffe4b5")
 beam.light_energy=14.
 beam.spot_range=8.
 beam.spot_angle=18.5
 beam.spot_attenuation=1.4
 beam.light_specular=.48
 beam.shadow_enabled=true
 beam.shadow_bias=.045
 add_child(beam)

func ignite(point):
 var smoke=box(Vector3(10,8,10),point+Vector3(.75,3.8,-.25),true)
 smoke.material_override.set_shader_parameter("origin",point)
 var flare=OmniLight3D.new()
 flare.light_color=Color("ff8037")
 flare.omni_range=8.
 flare.light_energy=36.
 add_child(flare)
 flare.position=point+Vector3.UP*1.1
 plumes.append({"volume":smoke,"light":flare,"source":point,"age":0.,
  "bend":Vector2.ZERO,"stir":0.})

var isles=[]               # Floors out at sea that count as land. Missions put them here.
func ground_at(point:Vector2) -> float:
 for isle in isles:
  var q:Vector3=isle[0]*Vector3(point.x,0.,point.y)
  if isle[1].has_point(Vector2(q.x,q.z)): return isle[2]
 if not full_world.contains_detail(point): return maxf(0.,full_world.height_at(point))
 var image=terrain_surface
 var sample=(point/waves.CELL+Vector2(waves.terrain_origin)).clamp(Vector2.ZERO,Vector2(image.get_size()-Vector2i(2,2)))
 var pixel=Vector2i(sample.floor())
 var blend=sample-Vector2(pixel)
 var north=lerpf(image.get_pixelv(pixel).r,image.get_pixelv(pixel+Vector2i.RIGHT).r,blend.x)
 var south=lerpf(image.get_pixelv(pixel+Vector2i.DOWN).r,image.get_pixelv(pixel+Vector2i.ONE).r,blend.x)
 return maxf(0.,lerpf(north,south,blend.y))

# focus: where the player is, when that is not the helicopter.
func update_effects(dt,craft,velocity,focus=null):
 elapsed+=dt
 var p=craft.position
 var here=Vector2(p.x,p.z)
 var v=Vector2(velocity.x,velocity.z)
 var rotor_up:Vector3=craft.basis.y.normalized()
 var roof:AABB=roof_at.call(here) if roof_at.is_valid() else AABB()
 var clearance=maxf(.5,p.y+rotor_up.y*ROTOR_HEIGHT-maxf(roof.end.y,ground_at(here)))
 var lean=Vector2(rotor_up.x,rotor_up.z)/maxf(.5,rotor_up.y)
 var wind=COAST_WIND+weather_wind
 var drift=(wind-v*.13)*.32
 var radius=clampf(2.55+clearance*.16,2.75,5.2)
 var power=(1.-smoothstep(4.2,17.,clearance))*(1.-.52*smoothstep(0.,12.,v.length()))
 var target=(Vector2(rotor_up.x,rotor_up.z)*ROTOR_HEIGHT+(drift-lean)*clearance).limit_length(1.2)
 var reset=not have_footprint or here.distance_to(previous_aircraft)>5.
 # The hub follows position immediately. Only the airflow offset relaxes.
 var blend=1. if reset else 1.-exp(-maxf(0.,dt)*7.5)
 wash_offset=wash_offset.lerp(target,blend)
 wash_flow=wash_flow.lerp((wind-v*.125).limit_length(.72),blend)
 wash_lean=wash_lean.lerp(lean-drift,blend)
 # Integrate drift over time so changing speed cannot jump the noise phase.
 wash_advection+=wash_flow*maxf(0.,dt)
 var center=here+wash_offset
 var previous=wash_frame
 power*=spin
 wash_frame=Vector4(center.x,center.y,radius,power)
 var emission=power*smoothstep(.55,9.,v.length())
 sample_clock+=dt
 var samples=floori(sample_clock/WAKE_INTERVAL)
 if reset or samples>=WAKE_SAMPLES:
  trail.fill(Vector4(center.x,center.y,radius,0.))
  sample_clock=0.
 elif samples>0:
  sample_clock-=samples*WAKE_INTERVAL
  for j in range(WAKE_SAMPLES-1,samples-1,-1): trail[j]=trail[j-samples]
  for j in samples:
   var fraction=clampf(1.-(sample_clock+j*WAKE_INTERVAL)/maxf(dt,.001),0.,1.)
   var point=previous.lerp(wash_frame,fraction)
   point.w=lerpf(previous_emission,emission,fraction)
   trail[j]=point
 previous_aircraft=here
 previous_emission=emission
 have_footprint=true
 if focus==null: waves.advance(dt,Vector3(center.x,0.,center.y),power,radius,wash_flow)
 else: waves.advance(dt,focus,0.)
 ocean.set_shader_parameter("aircraft",here if focus==null else Vector2(focus.x,focus.z))
 ocean.set_shader_parameter("wake",trail)
 ocean.set_shader_parameter("wash_frame",wash_frame)
 ocean.set_shader_parameter("wash_flow",wash_flow)
 ocean.set_shader_parameter("wash_advection",wash_advection)
 ocean.set_shader_parameter("phase",elapsed)
 ocean.set_shader_parameter("since_sample",sample_clock)
 var wash_roof:AABB=roof_at.call(center) if roof_at.is_valid() else AABB()
 wash.position=Vector3(center.x,2.94+maxf(wash_roof.end.y,ground_at(center)),center.y)
 beam.position=craft.to_global(Vector3(0,-.74,-1.58))
 # After dark the landing light becomes a longer, wider lamp aimed ahead.
 beam.light_energy=lerpf(14.,46.,night)
 beam.spot_range=lerpf(8.,30.,night)
 beam.spot_angle=lerpf(18.5,29.,night)
 var aim=(craft.basis*Vector3(0,-1,lerpf(-.54,-1.25,night))).normalized()
 beam.look_at(beam.global_position+aim,Vector3.FORWARD)
 var mat=wash.material_override
 mat.set_shader_parameter("wash_roof_height",wash_roof.end.y)
 mat.set_shader_parameter("wash_roof_bounds",Vector4(wash_roof.position.x,wash_roof.position.z,wash_roof.end.x,wash_roof.end.z))
 mat.set_shader_parameter("wash_frame",wash_frame)
 mat.set_shader_parameter("wash_flow",wash_flow)
 mat.set_shader_parameter("wash_advection",wash_advection)
 mat.set_shader_parameter("wash_lean",wash_lean)
 mat.set_shader_parameter("lamp",beam.position)
 mat.set_shader_parameter("axis",aim)
 mat.set_shader_parameter("age",elapsed)
 for plume in plumes.duplicate():
  plume.age+=dt
  var source:Vector3=plume.source
  var offset=Vector2(source.x,source.z)-center
  var distance=offset.length()
  var separation=p.y+ROTOR_HEIGHT-source.y
  var reach=(1.-smoothstep(radius*.5,radius+3.1,distance))
  var overlap=smoothstep(.6,2.8,separation)*(1.-smoothstep(8.,13.,separation))
  var agitation=power*reach*overlap
  # A coherent radial outflow bends the lower plume. Retain some movement
  # after the aircraft passes instead of resetting its shape immediately.
  var outward=offset+COAST_WIND*.7
  outward/=maxf(.8,outward.length())
  var response=1.-exp(-maxf(0.,dt)*3.7)
  plume.bend=plume.bend.lerp((outward*2.65+wash_flow*.9)*agitation,response)
  plume.stir=lerpf(plume.stir,agitation,response)
  var smoke_material:ShaderMaterial=plume.volume.material_override
  smoke_material.set_shader_parameter("age",plume.age)
  smoke_material.set_shader_parameter("plume_bend",plume.bend)
  smoke_material.set_shader_parameter("plume_stir",plume.stir)
  plume.light.light_energy=33.*exp(-plume.age*5.)+max(0.,1.-plume.age/6.)*(3.4+sin(plume.age*15.)*.92)
  if plume.age>=14.:
   plume.volume.queue_free()
   plume.light.queue_free()
   plumes.erase(plume)
