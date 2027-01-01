extends RefCounted

const TOP_SPEED=64.
const ACCEL=32.
const BRAKE=48.
const REVERSE=72.
const CLIMB=6.
const DESCENT=3.
var vertical_speed:=0.

# Each helicopter has its own top speed and thrust.
static func horizontal(current:Vector3,input:Vector2,dt:float,top=TOP_SPEED,thrust=1.) -> Vector3:
 var axis=input.limit_length()
 # Cubic travel keeps the first half of a touch stick usable for hovering.
 var target=Vector3(axis.x,0.,axis.y)*axis.length_squared()*top
 var opposition=-current.normalized().dot(target.normalized())
 var rate=BRAKE if target.length_squared()<current.length_squared() else ACCEL
 rate=lerpf(rate,REVERSE,smoothstep(0.,1.,opposition))
 return current.move_toward(target,rate*thrust*dt)

# Exact integration of a critically damped spring for a constant target.
func follow(y:float,target:float,dt:float) -> float:
 var omega=CLIMB if target>y else DESCENT
 var error=y-target
 var slope=vertical_speed+omega*error
 var decay=exp(-omega*dt)
 vertical_speed=(vertical_speed-omega*slope*dt)*decay
 return target+(error+slope*dt)*decay
