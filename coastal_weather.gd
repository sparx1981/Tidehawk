extends Node3D

const RAIN_SHADER=preload("res://rain.gdshader")
const RAIN_COUNT=1440
const RAIN_BOX=Vector3(56.,44.,56.)
const FRONT_EXTENT=Vector2(520.,312.)
const STREAK_VELOCITY=Vector3(-7.4,-26.,-4.9)
const CLEAR_SUN=Color("ffe3c1")
const OVERCAST_SUN=Color("ccd9e5")

var elapsed=0.
var origin:=Vector2.ZERO
var center:=Vector2.ZERO
var intensity=0.
var peak=0.
var sun:DirectionalLight3D
var rain=MultiMeshInstance3D.new()
var rain_material=ShaderMaterial.new()

func setup(light:DirectionalLight3D,port:Vector2):
 sun=light
 origin=port+Vector2(205.,80.)
 var drops=MultiMesh.new()
 drops.transform_format=MultiMesh.TRANSFORM_3D
 drops.use_custom_data=true
 drops.mesh=QuadMesh.new()
 drops.instance_count=RAIN_COUNT
 var rng=RandomNumberGenerator.new()
 rng.seed=60217
 for id in RAIN_COUNT:
  drops.set_instance_transform(id,Transform3D.IDENTITY)
  drops.set_instance_custom_data(id,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
 rain.multimesh=drops
 rain.custom_aabb=AABB(-RAIN_BOX*.5-Vector3.ONE,RAIN_BOX+Vector3.ONE*2.)
 rain.layers=2
 rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 rain_material.shader=RAIN_SHADER
 rain_material.render_priority=6
 rain_material.set_shader_parameter("rain_box",RAIN_BOX)
 rain_material.set_shader_parameter("streak_velocity",STREAK_VELOCITY)
 rain.material_override=rain_material
 rain.hide()
 add_child(rain)

func strength_at(point:Vector2) -> float:
 var offset=(point-center)/FRONT_EXTENT
 return peak*(1.-smoothstep(.12,1.,offset.length_squared()))

func advance(dt:float,aircraft:Vector3,camera:Vector3):
 elapsed+=dt
 center=origin+Vector2(sin(elapsed*.016)*102.,cos(elapsed*.013)*69.)
 peak=.84+.13*sin(elapsed*.049+.72)
 RenderingServer.global_shader_parameter_set("squall_field",Vector4(center.x,center.y,peak,elapsed))
 intensity=strength_at(Vector2(aircraft.x,aircraft.z))
 sun.light_energy=lerpf(1.82,.73,intensity)
 sun.light_color=CLEAR_SUN.lerp(OVERCAST_SUN,intensity)
 sun.shadow_opacity=lerpf(1.,.50,intensity)
 var air=strength_at(Vector2(camera.x,camera.z))
 rain.visible=air>.018
 if not rain.visible: return
 rain.position=camera
 rain_material.set_shader_parameter("rain_center",camera)
 rain_material.set_shader_parameter("rain_density",air)

func _exit_tree():
 RenderingServer.global_shader_parameter_set("squall_field",Vector4.ZERO)
