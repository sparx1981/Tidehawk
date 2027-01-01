extends RefCounted
# The touch buttons for driving: two arrows on the left, and gas, brake and horn on the
# right. A vehicle with a gun or mines shows that in place of the horn.

const ARROW=72.            # Radius of an arrow.
const SETTLE=.30           # Seconds of brake at a standstill before it reverses.
const NUDGE=.50            # An arrow starts with this much lock,
const FULL=.42             # and reaches all of it after this many seconds.

var held=0.                # Seconds the same arrow has been down.
var side=0.
var halt=0.

# What the third button does.
func extra(v) -> String:
 if v.armed(): return "FIRE"
 return "MINE" if v.spec.has("mines") else "HORN"

func roles(g) -> Array: return [g.TouchRole.LEFT,g.TouchRole.RIGHT,g.TouchRole.GAS,g.TouchRole.BRAKE,g.TouchRole.GUN]

func center(g,role:int) -> Vector2:
 var far:Vector2=g.hud.size
 match role:
  g.TouchRole.LEFT: return Vector2(104.,far.y-104.)
  g.TouchRole.RIGHT: return Vector2(274.,far.y-104.)
  g.TouchRole.GAS: return far-Vector2(106.,102.)
  g.TouchRole.BRAKE: return far-Vector2(256.,86.)
 return far-Vector2(68.,236.)

func radius(g,role:int) -> float:
 match role:
  g.TouchRole.GAS: return 74.
  g.TouchRole.BRAKE: return 60.
  g.TouchRole.GUN: return 50.
 return ARROW

# The button under a finger, or -1. Each one reaches past its edge, and the closest wins.
func under(g,point:Vector2) -> int:
 var best=-1
 var least=1.
 for role in roles(g):
  var near=point.distance_to(center(g,role))/(radius(g,role)+(34. if role in [g.TouchRole.LEFT,g.TouchRole.RIGHT] else 16.))
  if near<least:
   least=near
   best=role
 return best

# A thumb may slide from one arrow to the other, and between gas and brake.
func slide(g,finger:Dictionary):
 for pair in [[g.TouchRole.LEFT,g.TouchRole.RIGHT],[g.TouchRole.GAS,g.TouchRole.BRAKE]]:
  if not finger.role in pair: continue
  var now=under(g,finger.point)
  if now in pair: finger.role=now

func down(g,role:int) -> bool:
 for finger in g.fingers.values(): if finger.role==role: return true
 return false

# Steering and power from the buttons, or null when none of them is touched.
func read(g,v,dt:float):
 var want=float(down(g,g.TouchRole.RIGHT))-float(down(g,g.TouchRole.LEFT))
 held=held+dt if want!=0. and want==side else 0.
 side=want
 var gas=down(g,g.TouchRole.GAS)
 var brake=down(g,g.TouchRole.BRAKE)
 if want==0. and not gas and not brake:
  halt=0.
  return null
 var out=Vector2(want*lerpf(NUDGE,1.,minf(1.,held/FULL)),1. if gas else 0.)
 if not brake:
  halt=0.
  return out
 # Both pedals together make it slide. The brake alone stops first, then reverses.
 v.braking=true
 if gas: return out
 var along:float=v.velocity.dot(v.facing())
 if halt>=SETTLE or along<-.8:
  v.braking=false
  halt=SETTLE
  out.y=-1.
 elif absf(along)<.9: halt+=dt
 return out

func reversing(g) -> bool: return halt>=SETTLE and down(g,g.TouchRole.BRAKE)

# A marker that would lie on a button moves up, just clear of them all.
func aside(g,p:Vector2) -> Vector2:
 for i in 2:
  for role in roles(g):
   var c=center(g,role)
   var r=radius(g,role)+44.
   var d=p-c
   if d.length()<r: p.y=c.y-sqrt(r*r-d.x*d.x)
 return p

# ---- Display ----

func draw(g,v):
 for role in roles(g):
  var p=center(g,role)
  var r=radius(g,role)
  var on=down(g,role)
  var tint:Color=g.GOLD if role==g.TouchRole.BRAKE else g.BLUE
  g.hud.draw_circle(p,r,Color(tint,.34) if on else Color(.018,.055,.074,.72))
  g.ring(p,r,Color(tint,1. if on else .78))
  match role:
   g.TouchRole.LEFT: arrow(g,p,-1.,on)
   g.TouchRole.RIGHT: arrow(g,p,1.,on)
   g.TouchRole.GAS: words(g,p,"GAS",25)
   g.TouchRole.BRAKE: words(g,p,"REVERSE" if reversing(g) else "BRAKE",18 if reversing(g) else 21)
   _:
    var name=extra(v)
    words(g,p,name,19)
    if name=="MINE": g.label(p+Vector2(0.,26.),str(v.mines.stock),15,g.GOLD,true)

func words(g,p:Vector2,text:String,size:int): g.label(p+Vector2(0.,size*.36),text,size,Color.WHITE,true)

func arrow(g,p:Vector2,way:float,on:bool):
 var s=1.08 if on else 1.
 var shape=PackedVector2Array()
 for q in [Vector2(35.,0.),Vector2(-3.,-36.),Vector2(-3.,-14.),Vector2(-33.,-14.),Vector2(-33.,14.),Vector2(-3.,14.),Vector2(-3.,36.)]: shape.append(p+Vector2(q.x*way,q.y)*s)
 g.hud.draw_colored_polygon(shape,Color.WHITE if on else Color(.86,.98,.96,.9))
