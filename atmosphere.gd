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
 mat.set_shader_parameter("smoke",is_smoke)
 proxy.material_override=mat
 add_child(proxy)
 proxy.position=center
 return proxy

func setup(sea,ground,initial):
 ocean=sea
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
 if sample_clock>=.18 or trail[0].distance_to(here)>5.:
  if trail[0].distance_to(here)>5.:
   trail.fill(here)
  else:
   for j in range(5,0,-1): trail[j]=trail[j-1]
   trail[0]=here
  sample_clock=fmod(sample_clock,.18)
 var v=Vector2(velocity.x,velocity.z)
 var power=clampf(1.1-(p.y-4.)*.1-v.length()*.031,.32,1.)
 waves.advance(dt,p,power)
 ocean.set_shader_parameter("aircraft",here)
 ocean.set_shader_parameter("velocity",v)
 ocean.set_shader_parameter("wake",trail)
 ocean.set_shader_parameter("power",power)
 ocean.set_shader_parameter("phase",elapsed)
 ocean.set_shader_parameter("since_sample",sample_clock)
 wash.position=Vector3(p.x,2.94,p.z)
 beam.position=craft.to_global(Vector3(0,-.74,-1.58))
 var aim=(craft.basis*Vector3(0,-1,-.54)).normalized()
 beam.look_at(beam.global_position+aim,Vector3.FORWARD)
 var mat=wash.material_override
 mat.set_shader_parameter("origin",p)
 mat.set_shader_parameter("velocity",v)
 mat.set_shader_parameter("lamp",beam.position)
 mat.set_shader_parameter("axis",aim)
 mat.set_shader_parameter("power",power)
 mat.set_shader_parameter("age",elapsed)
 for plume in plumes.duplicate():
  plume.age+=dt
  plume.volume.material_override.set_shader_parameter("age",plume.age)
  plume.light.light_energy=33.*exp(-plume.age*5.)+max(0.,1.-plume.age/6.)*(3.4+sin(plume.age*15.)*.92)
  if plume.age>=14.:
   plume.volume.queue_free()
   plume.light.queue_free()
   plumes.erase(plume)
