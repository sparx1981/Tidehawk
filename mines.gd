extends RefCounted
# The jet ski's floating mines. Each one arms after a moment and goes off beside
# an enemy hull, or by itself when its time is up. A mooring fills the rack again.
const Swell=preload("res://swell.gd")
const ARM=1.1            # Seconds before it listens for a hull.
const LAST=14.
const NEAR=1.5           # Metres between the mine and a hull that set it off.
const BLAST=5.2
const HARM=15
const WAIT=.7            # Seconds between two drops.
class Mine extends RefCounted:
 var node:MeshInstance3D
 var age=0.
 var drift:=Vector3.ZERO
 var turn=0.
var stock=0
var afloat:Array[Mine]=[]
var wait=0.

func load(v): stock=v.spec.get("mines",0)

func view(v):
 if v.placed and v.spec.has("mines"): for i in v.shape.racks.size(): v.wheels[i].visible=i<stock

func drop(g,v):
 if wait>0.: return
 if stock<=0:
  g.hostiles.say("NO MINES LEFT   /   A MOORING HAS MORE",2.5)
  return
 stock-=1
 wait=WAIT
 var m=Mine.new()
 m.node=MeshInstance3D.new()
 m.node.mesh=v.saddle.mesh("tern","mine")
 m.node.material_override=g.hostiles.kit.paint
 m.node.visibility_range_end=260.
 g.add_child(m.node)
 g.hostiles.kit.settle(m.node,stock+3,.1,.3)
 m.node.position=v.base-v.facing()*1.9
 m.node.reset_physics_interpolation()
 m.drift=v.velocity*.25
 m.turn=randf()*TAU
 afloat.append(m)
 g.atmosphere.waves.splash(m.node.position,.16)
 v.say(g,g.impacts.thud,-18.,1.5)
 g.haptics.pulse(g,.25,.06)

# The closest enemy hull on the water, measured from its side.
func hull_near(g,p:Vector3) -> float:
 var least=INF
 for site in g.hostiles.sites.values():
  for u in site.units:
   if u.hp<=0 or not u.spec.has("sea"): continue
   var d:Vector3=(p-u.node.position).slide(Vector3.UP)
   var half:float=maxf(0.,u.spec.get("stern",2.7)-u.spec.r*.66)
   var line:Vector3=-u.node.basis.z.slide(Vector3.UP).normalized()
   d-=line*clampf(d.dot(line),-half,half)
   least=minf(least,d.length()-u.spec.r*.66)
 return least

func advance(g,dt:float):
 wait=maxf(0.,wait-dt)
 for m in afloat.duplicate():
  m.age+=dt
  m.drift=m.drift.lerp(Vector3.ZERO,1.-exp(-dt*1.6))
  var p:Vector3=m.node.position+m.drift*dt
  if g.height(p.x,p.z)>-.15: m.drift=Vector3.ZERO
  else: m.node.position=p
  m.node.position.y=Swell.height(g,m.node.position)-.02
  m.node.rotation=Vector3(sin(m.age*2.1+m.turn)*.13,m.turn,cos(m.age*1.7+m.turn)*.13)
  # It blinks, faster near the end.
  if m.age>ARM and fmod(m.age,lerpf(.9,.16,smoothstep(LAST-4.,LAST,m.age)))<dt: g.weapons.flash(m.node.position+Vector3.UP*.2,.5,1.4,.07)
  if m.age>ARM and hull_near(g,m.node.position)<NEAR or m.age>LAST: burst(g,m)

func burst(g,m:Mine):
 var p:Vector3=m.node.position+Vector3.UP*.3
 afloat.erase(m)
 m.node.queue_free()
 g.atmosphere.waves.splash(p,.9)
 g.weapons.burst(p,true,true,false)
 g.blaze.detonate(g,p,BLAST,HARM,null,"blast")

func reset():
 for m in afloat: m.node.queue_free()
 afloat.clear()
