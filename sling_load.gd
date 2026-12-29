extends RefCounted

const PICKUP_TIME=2.
const DELIVERY_TIME=1.65
const CABLE_LENGTH=2.65
const MAX_SWAY=1.35
const LOAD_SPEED=23.

var pickup:Vector3
var delivery:Vector3
var crate:Node3D
var line:MeshInstance3D
var carrying=false
var hold=0.
var notice=0.
var sway=Vector2.ZERO
var sway_speed=Vector2.ZERO
var last_speed=Vector2.ZERO

func configure(payload:Node3D,cable:MeshInstance3D,source:Vector3,destination:Vector3):
 crate=payload
 line=cable
 pickup=source
 delivery=destination
 reset(false)

func reset(delivered:bool):
 carrying=false
 hold=0.
 notice=0.
 sway=Vector2.ZERO
 sway_speed=Vector2.ZERO
 last_speed=Vector2.ZERO
 crate.position=delivery if delivered else pickup
 crate.rotation=Vector3.ZERO
 line.hide()

func target() -> Vector3:
 return delivery if carrying else pickup

func required_time() -> float:
 return DELIVERY_TIME if carrying else PICKUP_TIME

func advance(dt:float,position:Vector3,velocity:Vector3) -> bool:
 var delta=position-target()
 var radius=3.7 if carrying else 2.65
 if Vector2(delta.x,delta.z).length()>radius or delta.y<2.3 or delta.y>7.5 or velocity.length()>=2.5 or (carrying and sway.length()>.8):
  hold=0.
  return false
 hold+=dt
 if hold<required_time(): return false
 if carrying:
  reset(true)
  notice=4.
  return true
 carrying=true
 hold=0.
 last_speed=Vector2(velocity.x,velocity.z)
 return false

func update_visual(dt:float,craft:Node3D,velocity:Vector3,terrain,show_line:bool):
 line.visible=show_line and (carrying or hold>0.)
 if not line.visible: return
 var hook=craft.to_global(Vector3(0.,-.89,.16))
 var cable:Vector3
 if carrying:
  var speed=Vector2(velocity.x,velocity.z)
  if dt>0.:
   var step=minf(dt,.066)
   var acceleration=((speed-last_speed)/step).limit_length(64.)
   sway_speed+=(-sway*14.-sway_speed*3.6-acceleration*.54)*step
   sway_speed=sway_speed.limit_length(8.)
   sway=(sway+sway_speed*step).limit_length(MAX_SWAY)
   last_speed=speed
  var hang=sqrt(CABLE_LENGTH*CABLE_LENGTH-sway.length_squared())
  var payload=hook+Vector3(sway.x,-hang-.48,sway.y)
  var ground=terrain.height_at(Vector2(payload.x,payload.z))
  payload.y=maxf(payload.y,ground+.53)
  crate.position=payload
  crate.rotation=Vector3(sway.y*.26,craft.rotation.y,-sway.x*.26)
  cable=payload+Vector3.UP*.48-hook
 else:
  cable=(pickup+Vector3.UP*.48-hook)*clampf(hold/.62,0.,1.)
 line.position=hook+cable*.5
 line.quaternion=Quaternion(Vector3.UP,cable.normalized()) if cable.length_squared()>.0001 else Quaternion.IDENTITY
 line.scale.y=maxf(.01,cable.length())
