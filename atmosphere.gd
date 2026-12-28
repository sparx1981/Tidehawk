extends Node3D

const VOLUME = preload("res://volume.gdshader")
const WEAR = preload("res://wear.png")
var plumes=[]
var trail=PackedVector2Array()
var elapsed=0.
var sample_clock=0.
var wash
var beam=SpotLight3D.new()
var ocean
var heights
var waves=preload("res://waves.gd").new()
var wash_frame:=Vector4(0.,0.,3.45,0.)
var wash_flow:=Vector2.ZERO
var wash_lean:=Vector2.ZERO
var sunlight:=Vector3.UP

const COAST_WIND:=Vector2(.48,-.28)
const ROTOR_HEIGHT:=1.23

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
 mat.set_shader_parameter("to_sun",sunlight)
 mat.set_shader_parameter("smoke",is_smoke)
 proxy.material_override=mat
 add_child(proxy)
 proxy.position=center
 return proxy

func setup(sea,ground,initial,to_sun:Vector3):
 ocean=sea
 sunlight=to_sun
 waves.setup(ocean,ground,initial)
 heights=ImageTexture.create_from_image(ground)
 wash=box(Vector3(16,6,16),Vector3.ZERO,false)
 for i in 6: trail.append(Vector2(initial.x,initial.z))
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
 var smoke=box(Vector3(8,8,7),point+Vector3(1.2,3.8,-.5),true)
 smoke.material_override.set_shader_parameter("origin",point)
 var flare=OmniLight3D.new()
 flare.light_color=Color("ff8037")
 flare.omni_range=8.
 flare.light_energy=36.
 add_child(flare)
 flare.position=point+Vector3.UP*1.1
 plumes.append({"volume":smoke,"light":flare,"age":0.})

func update_effects(dt,craft,velocity):
 elapsed+=dt
 sample_clock+=dt
 var p=craft.position
 var here=Vector2(p.x,p.z)
 var v=Vector2(velocity.x,velocity.z)
 var ground_pixel=waves.grid(p)+waves.CENTER
 ground_pixel=ground_pixel.clamp(Vector2i.ZERO,waves.terrain.get_size()-Vector2i.ONE)
 var ground=maxf(0.,waves.terrain.get_pixelv(ground_pixel).r*10.-8.)
 var rotor_up:Vector3=craft.basis.y.normalized()
 var clearance=maxf(.5,p.y+rotor_up.y*ROTOR_HEIGHT-ground)
 var lean=Vector2(rotor_up.x,rotor_up.z)/maxf(.5,rotor_up.y)
 var drift=(COAST_WIND-v*.13)*.32
 var center=here+Vector2(rotor_up.x,rotor_up.z)*ROTOR_HEIGHT+(drift-lean)*clearance
 var radius=clampf(2.55+clearance*.16,2.75,5.2)
 var power=(1.-smoothstep(4.2,17.,clearance))*(1.-.52*smoothstep(0.,12.,v.length()))
 wash_flow=(COAST_WIND-v*.125).limit_length(.72)
 wash_lean=lean-drift
 wash_frame=Vector4(center.x,center.y,radius,power)
 if sample_clock>=.18 or trail[0].distance_to(center)>5.:
  if trail[0].distance_to(center)>5.:
   trail.fill(center)
  else:
   for j in range(5,0,-1): trail[j]=trail[j-1]
   trail[0]=center
  sample_clock=fmod(sample_clock,.18)
 waves.advance(dt,Vector3(center.x,0.,center.y),power,radius,wash_flow)
 ocean.set_shader_parameter("aircraft",here)
 ocean.set_shader_parameter("velocity",v)
 ocean.set_shader_parameter("wake",trail)
 ocean.set_shader_parameter("wash_frame",wash_frame)
 ocean.set_shader_parameter("wash_flow",wash_flow)
 ocean.set_shader_parameter("phase",elapsed)
 ocean.set_shader_parameter("since_sample",sample_clock)
 wash.position=Vector3(center.x,2.94,center.y)
 beam.position=craft.to_global(Vector3(0,-.74,-1.58))
 var aim=(craft.basis*Vector3(0,-1,-.54)).normalized()
 beam.look_at(beam.global_position+aim,Vector3.FORWARD)
 var mat=wash.material_override
 mat.set_shader_parameter("wash_frame",wash_frame)
 mat.set_shader_parameter("wash_flow",wash_flow)
 mat.set_shader_parameter("wash_lean",wash_lean)
 mat.set_shader_parameter("lamp",beam.position)
 mat.set_shader_parameter("axis",aim)
 mat.set_shader_parameter("age",elapsed)
 for plume in plumes.duplicate():
  plume.age+=dt
  plume.volume.material_override.set_shader_parameter("age",plume.age)
  plume.light.light_energy=33.*exp(-plume.age*5.)+max(0.,1.-plume.age/6.)*(3.4+sin(plume.age*15.)*.92)
  if plume.age>=14.:
   plume.volume.queue_free()
   plume.light.queue_free()
   plumes.erase(plume)
