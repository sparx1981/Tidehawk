extends Node3D

const LEG_COUNT=preload("res://world_zones.gd").PORT_LEG_COUNT
const ESCORT_RADIUS=24.
const CRUISE_SPEED=8.
const OFFSETS=[Vector3(129.,0.,104.),Vector3(186.,0.,112.),
 Vector3(248.,0.,144.),Vector3(326.,0.,153.)]

var route:Array[Vector3]=[]
var leg_lengths:Array[float]=[]
var leg=0
var travelled=0.
var wake_strength=0.
var wake_segments:=PackedVector4Array()
var wake_distances:=Vector3.ZERO
var body=Node3D.new()
var lamps:Array[MeshInstance3D]=[]

func setup(center:Vector3):
 for offset in OFFSETS: route.append(center+offset)
 for index in LEG_COUNT: leg_lengths.append(route[index].distance_to(route[index+1]))
 add_child(body)
 wake_segments.resize(LEG_COUNT)
 restore(0)

func restore(completed_legs:int):
 leg=completed_legs
 travelled=0.
 wake_strength=0.
 position=route[leg]
 var heading=mini(leg,LEG_COUNT-1)
 var direction=route[heading+1]-route[heading]
 rotation.y=atan2(-direction.x,-direction.z)

func in_formation(aircraft:Vector3) -> bool:
 var offset=aircraft-position
 return offset.y>=1. and offset.y<=25. and Vector2(offset.x,offset.z).length()<=ESCORT_RADIUS

func advance(dt:float,aircraft:Vector3) -> bool:
 if leg>=LEG_COUNT or not in_formation(aircraft): return false
 var distance=leg_lengths[leg]
 travelled=minf(travelled+CRUISE_SPEED*dt,distance)
 position=route[leg].lerp(route[leg+1],travelled/distance)
 var direction=route[leg+1]-route[leg]
 rotation.y=rotate_toward(rotation.y,atan2(-direction.x,-direction.z),dt*1.8)
 wake_strength=move_toward(wake_strength,1.,dt*2.8)
 if travelled<distance: return false
 leg+=1
 travelled=0.
 return true

func update_water(ocean:ShaderMaterial,phase:float,dt:float,moving:bool):
 # Roll and heave stay on the visual body. The escort position stays on the route.
 body.position.y=.083*sin(position.x*.43+position.z*.63-phase*2.74)
 body.position.y+=.046*sin(position.x*.94+position.z*.45-phase*3.2)
 body.rotation=Vector3(.028*sin(phase*2.1),0.,.041*sin(phase*1.76+1.4))
 if not moving: wake_strength=move_toward(wake_strength,0.,dt*.73)
 ocean.set_shader_parameter("harbor_wake_strength",wake_strength)
 if wake_strength<=0.: return
 var behind=0.
 for index in range(LEG_COUNT-1,-1,-1):
  var length=leg_lengths[index] if index<leg else (travelled if index==leg else 0.)
  var start=route[index]
  var end=start.lerp(route[index+1],length/leg_lengths[index])
  wake_segments[index]=Vector4(start.x,start.z,end.x,end.z)
  wake_distances[index]=behind
  behind+=length
 ocean.set_shader_parameter("harbor_wake_segments",wake_segments)
 ocean.set_shader_parameter("harbor_wake_distances",wake_distances)
