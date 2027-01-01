extends RefCounted

const TOP_SPEED=42.
const ACCEL=16.          # Most pull at full stick, in m/s².
const BRAKE=24.
const REVERSE=30.
const GAIN=2.            # Share of the missing speed made up each second.
const HALT=3.2           # The same while slowing down, so hovering stays precise.
const EASE=12.           # How quickly the pull itself builds up and fades.
const TURN=1.7           # Turning at full stick, in radians a second.
const SWING=10.          # How quickly a turn starts and ends.
const AIM=5.5            # Fastest turn toward a target when firing.
const CLIMB=6.
const DESCENT=3.
var vertical_speed:=0.
var push:=Vector3.ZERO   # Current acceleration. It leans the aircraft too.
var turning:=0.          # Current turn rate.

# Speed eases toward what the stick asks for. Nothing jumps, in either direction.
# Each helicopter has its own top speed and thrust.
func horizontal(current:Vector3,input:Vector2,dt:float,top=TOP_SPEED,thrust=1.) -> Vector3:
 var axis=input.limit_length()
 # Cubic travel keeps the first half of a touch stick usable for hovering.
 var target=Vector3(axis.x,0.,axis.y)*axis.length_squared()*top
 if current==Vector3.ZERO and target==Vector3.ZERO: push=Vector3.ZERO
 var opposition=smoothstep(0.,1.,-current.normalized().dot(target.normalized()))
 var slowing=target.length_squared()<current.length_squared()
 var most=lerpf(BRAKE if slowing else ACCEL,REVERSE,opposition)*thrust
 var gain=HALT if slowing else lerpf(GAIN,HALT,opposition)
 push=push.lerp(((target-current)*gain).limit_length(most),1.-exp(-dt*EASE))
 var next=current+push*dt
 if next.distance_to(target)<.06 and push.length()<.5:
  push=Vector3.ZERO
  return target
 return next

# The stick's sideways travel past the dead zone, soft near the middle.
static func soft(value:float,dead:float) -> float:
 return signf(value)*pow(clampf((absf(value)-dead)/(1.-dead),0.,1.),1.6)

func turn(rate:float,dt:float) -> float:
 turning=lerpf(turning,rate,1.-exp(-dt*SWING))
 if rate==0. and absf(turning)<.004: turning=0.
 return turning*dt

# Exact integration of a critically damped spring for a constant target.
func follow(y:float,target:float,dt:float) -> float:
 var omega=CLIMB if target>y else DESCENT
 var error=y-target
 var slope=vertical_speed+omega*error
 var decay=exp(-omega*dt)
 vertical_speed=(vertical_speed-omega*slope*dt)*decay
 return target+(error+slope*dt)*decay
