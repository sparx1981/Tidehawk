extends Node
# The helicopter against the world: bumps, crashes, clearing trees, landing and taking off.
const Armory=preload("res://armory.gd")
const Solids=preload("res://solids.gd")
const REACH=1.55         # Body radius used against trunks and walls.
const SOLID=.60          # Share of a tree that is trunk. Crowns only rustle.
const GAP=.55            # Seconds between two bumps that can hurt.
const FLAT=.85           # Most height difference allowed under the skids.
const LANDING=3.         # Hover at least this slowly to land.
const LEVEL=-1.15
var solids=Solids.new()
var landed=false
var settling=false
var spin=1.              # Rotor speed, slower on the ground.
var deck=0.              # Height of the surface under the skids.
var tilt=Basis.IDENTITY
var held=0.
var lift=0.
var wait=0.
var rustle=0.
var told=0.
var hinted=false
var heading=0.
var ease=0.              # Levels the fuselage over a moment after take-off.
var struck=""            # What was hit last, for the loss screen.
var skids={}
var thud:=AudioStreamPlayer.new()
var crack:=AudioStreamPlayer.new()

func build(g):
 solids.build(g)
 thud.stream=noise(.42,92.,.55)
 crack.stream=noise(.34,310.,.92)
 add_child(thud)
 add_child(crack)

func noise(span:float,pitch:float,grit:float) -> AudioStreamWAV:
 var wave=AudioStreamWAV.new()
 var bytes=PackedByteArray()
 var rate=22050
 var count=int(rate*span)
 bytes.resize(count*2)
 var random=RandomNumberGenerator.new()
 random.seed=int(pitch)
 var slow=0.
 for i in count:
  var t=float(i)/count
  slow=lerpf(slow,random.randf_range(-1.,1.),.16+.5*grit)
  var body=sin(TAU*pitch*(1.-.35*t)*i/rate)*exp(-t*7.)
  var bits=slow*exp(-t*(9. if grit<.8 else 13.))*(1. if fmod(t*9.,1.)<.55 or grit<.8 else .35)
  bytes.encode_s16(i*2,int(clampf(body*(1.-grit*.6)+bits*grit*1.6,-1.,1.)*15000.))
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate=rate
 wave.data=bytes
 return wave

func say(g,player:AudioStreamPlayer,volume:float):
 player.volume_db=volume+g.weapons.effects_db
 player.pitch_scale=randf_range(.9,1.1)
 player.play()

func reset():
 landed=false
 settling=false
 spin=1.
 tilt=Basis.IDENTITY
 held=0.
 lift=0.
 wait=0.
 struck=""

# How far the skids hang below the middle of the fitted helicopter.
func gear(g) -> float:
 var id:String=g.airframe.flown
 if not skids.has(id):
  var low=0.
  var body=g.airframe.current()
  if body.legs: body.legs.position.y=0.
  for m in body.root.find_children("*","MeshInstance3D",true,false):
   if m.mesh==null or m.has_meta("card") or body.rotor.is_ancestor_of(m) or body.tail.is_ancestor_of(m): continue
   var t=Transform3D.IDENTITY
   var n=m
   while n!=g.craft:
    t=n.transform*t
    n=n.get_parent()
   low=minf(low,(t*m.mesh.get_aabb()).position.y)
  skids[id]=-low
 return skids[id]

# ---- Staying clear ----

# Height needed to pass over trunks, masts and walls ahead. Slow flight stays low.
func clear(g,here:Vector3,velocity:Vector2,need:float) -> float:
 if velocity.length()<1.: return need
 var ahead=velocity*1.4
 var span=maxf(ahead.length(),.01)
 var way=ahead/span
 var from=Vector2(here.x,here.z)
 var high=need
 var found=obstacles(g,from,ahead,here.y)
 # Over thick forest stay above the leaves. A near stop still sinks between them.
 var quick=lerpf(smoothstep(3.,8.,velocity.length()),smoothstep(1.,4.,velocity.length()),thick)
 if quick<=0.: return need
 for spot in found:
  var gap:Vector2=spot[0]-from
  var along=gap.dot(way)
  var beside=gap.length()<spot[1]+3.2
  if not beside and (along<-2. or along>span or absf(gap.cross(way))>spot[1]+2.3): continue
  var over:float=spot[2]+1.5
  if over<=high: continue
  high=maxf(high,over if beside else lerpf(over,need,smoothstep(.44,1.,along/span)))
 return lerpf(need,high,quick)

var thick=0.               # How close the trees stand, from single trees (0) to jungle (1).

# Tall things near a path, as [middle, radius, top].
func obstacles(g,from:Vector2,ahead:Vector2,level:float) -> Array:
 var found=[]
 var middle=from+ahead*.5
 var reach=ahead.length()*.5+4.
 var woods=g.forest.trees_near(middle,reach)
 thick=smoothstep(.004,.012,woods.size()/(PI*reach*reach))
 var share=lerpf(SOLID,1.05,thick)
 for item in woods:
  var size:Vector2=g.forest.trunk(item)
  found.append([Vector2(item[0].origin.x,item[0].origin.z),size.x,item[0].origin.y+size.y*share])
 var steps=ceili(ahead.length()/10.)
 for i in steps+1:
  var p=from+ahead*float(i)/maxf(1.,steps)
  for id in solids.close_to(Vector3(p.x,level,p.y),5.):
   var m=solids.middle[id]
   found.append([Vector2(m.x,m.z),minf(solids.spread[id],9.),solids.rise[id]])
 for u in standing(g): found.append([Vector2(u.node.position.x,u.node.position.z),u.spec.r,u.node.position.y+height(u)])
 return found

# Enemy masts and towers are tall enough to hit from a hover.
func standing(g) -> Array:
 var found=[]
 for site in g.hostiles.sites.values():
  for u in site.units:
   if u.hp>0 and u.kind in ["mast","tower"]: found.append(u)
 return found

func height(u) -> float: return 7.6 if u.kind=="mast" else 5.6

# The engine winds down once the pilot has left.
func rest(dt:float): spin=move_toward(spin,0.,dt*.16)

# ---- Contact ----

func advance(g,dt:float):
 wait=maxf(0.,wait-dt)
 rustle=maxf(0.,rustle-dt)
 told=maxf(0.,told-dt)
 ease=maxf(0.,ease-dt*2.)
 spin=move_toward(spin,.22 if landed else 1.,dt*(.28 if landed else .7))
 if landed or g.hp<=0.: return
 if not hinted and g.active_service>=0 and g.speed.length()<1. and g.hostiles.clock>=g.hostiles.notice_until and g.sortie_complete:
  hinted=true
  g.hostiles.say("HOLD ALTITUDE DOWN TO LAND",3.5)
 var p:Vector3=g.craft.position
 trees(g,p)
 var out:Vector3=solids.push(g.craft.position,REACH,.7,1.1)
 if out!=Vector3.ZERO: bump(g,out,"a wall")
 for u in standing(g):
  var gap:Vector3=g.craft.position-u.node.position
  if gap.y>height(u)+.6: continue
  gap.y=0.
  var near=gap.length()
  if near<u.spec.r*.6+REACH: bump(g,(gap/near if near>.01 else Vector3.RIGHT)*(u.spec.r*.6+REACH-near),"a mast" if u.kind=="mast" else "a tower")
 fliers(g)

func trees(g,p:Vector3):
 for item in g.forest.trees_near(Vector2(p.x,p.z),3.4):
  var size:Vector2=g.forest.trunk(item)
  var gap:Vector3=p-item[0].origin
  var up:float=gap.y-.7
  if up>size.y: continue
  gap.y=0.
  var near=gap.length()
  if up>size.y*SOLID:
   # Blades clip the crown: leaves fly, nothing breaks.
   if rustle<=0. and g.speed.length()>3.:
    rustle=.16
    for i in 3: g.weapons.puff(p+Vector3(randf_range(-2.,2.),randf_range(-.6,.4),randf_range(-2.,2.)),g.speed*.25+Vector3(randf_range(-2.,2.),1.2,randf_range(-2.,2.)),Color(.24,.38,.14,.85),.9,.13,.05,2.4)
   continue
  var reach=size.x+REACH*.72
  if near>=reach: continue
  var way=gap/near if near>.01 else Vector3.RIGHT
  var into=-g.speed.dot(way)
  # Young trees snap. Old ones only fall to a real crash.
  var tough=size.x*size.y
  if into>lerpf(5.,26.,smoothstep(.6,6.,tough)):
   g.forest.drop(g,item,-way)
   say(g,crack,-5.)
   hurt(g,minf(12.,1.+into*.12)+maxf(0.,into-20.)*minf(tough,10.)*.8,"a tree",into)
   g.speed*=.72 if tough<1.6 else .4
   continue
  bump(g,way*(reach-near),"a tree")

# Ramming an aircraft hurts both.
func fliers(g):
 for site in g.hostiles.sites.values():
  for u in site.units:
   if u.hp<=0 or not u.spec.has("air") or g.hostiles.RUNS.has(u.kind): continue
   var gap:Vector3=g.craft.position-u.node.position
   var near=gap.length()
   var reach:float=u.spec.r+1.5
   if near>=reach: continue
   var way=gap.slide(Vector3.UP).normalized() if gap.slide(Vector3.UP).length()>.05 else Vector3.RIGHT
   var first=wait<=0.
   bump(g,way*(reach-near),"an enemy aircraft",12.)
   if first: g.hostiles.struck(g,u,7,u.node.position,false)

func bump(g,out:Vector3,what:String,least=0.):
 var way=out.normalized()
 g.craft.position+=out
 if absf(way.y)>.7:
  g.motion.vertical_speed=maxf(0.,g.motion.vertical_speed) if way.y>0. else minf(0.,g.motion.vertical_speed)
  return
 way=way.slide(Vector3.UP).normalized()
 var into=maxf(0.,-g.speed.dot(way))
 if into>0.: g.speed+=way*into*(1.+(.45 if into>2. else .1))
 if settling: settling=false
 if wait>0. or maxf(into,least)<1.2: return
 # Two aircraft glance off each other.
 hurt(g,cost(maxf(into,least) if least==0. else clampf(into,least,20.)),what,into)

# Hull lost for a hit at this speed: 1 at a touch, about 22 at 20 m/s, a wreck above 37.
static func cost(into:float) -> float: return 1.+maxf(0.,into-3.)*.12+into*into*.05*(1.+maxf(0.,into-20.)*.027)

func hurt(g,damage:float,what:String,into:float):
 if wait>0.: return
 wait=GAP
 struck=what
 g.hostiles.last_by="crash"
 g.hostiles.crashed=what
 g.hit=maxf(g.hit,.13 if damage<6. else .32)
 g.hp-=damage*Armory.plating(g.world_zones)
 if damage>=3. and g.hp>0.: g.hostiles.say("YOU HIT %s   /   HULL %d%%"%[what.to_upper(),ceili(g.hp)],2.5)
 say(g,thud,lerpf(-15.,-3.,clampf(into/24.,0.,1.)))
 g.haptics.pulse(g,clampf(.3+into*.04,.3,1.),.2)
 if g.hp>0.: g.radio.tell("bump")
 var at:Vector3=g.craft.position-g.speed.normalized()*1.2
 if damage>=6.: g.weapons.burst(at,damage>24.,false,true)
 else:
  for i in 5: g.weapons.puff(at,Vector3(randf_range(-3.,3.),randf_range(.5,3.),randf_range(-3.,3.)),Color(5.,2.6,.8,.9),.22,.07,0.,7.)

# ---- Landing ----

# Ground, road, roof or deck under a point, from the aircraft down.
func surface(g,p:Vector2,from:float) -> float:
 var ground:float=g.atmosphere.ground_at(p)
 var road:float=g.roads.deck(p)
 if road<=from: ground=maxf(ground,road)
 return maxf(ground,solids.top(p.x,p.y,from))

# Empty when the spot is good, otherwise what is wrong with it.
func trouble(g) -> String:
 if g.supply.carrying: return "SET THE CARGO DOWN FIRST"
 var p:Vector3=g.craft.position
 var middle=Vector2(p.x,p.z)
 var low=INF
 var high=-INF
 for i in 9:
  var q=middle if i==0 else middle+Vector2.from_angle(TAU*i/8.)*1.25
  var y=surface(g,q,p.y)
  low=minf(low,y)
  high=maxf(high,y)
 if low<=.06 and g.height(p.x,p.z)<=.03 and high<=.3: return "YOU CANNOT LAND ON WATER"
 if high-low>FLAT: return "TOO STEEP TO LAND HERE"
 for item in g.forest.trees_near(middle,3.2):
  if item[0].origin.distance_to(Vector3(p.x,low,p.z))<g.forest.trunk(item).x+2.: return "TREES ARE TOO CLOSE TO LAND"
 return ""

# The way the skids rest on a slope, keeping the heading.
func slope(g,p:Vector3) -> Basis:
 var s=1.1
 var at=func(x,z): return Vector3(x,surface(g,Vector2(p.x+x,p.z+z),p.y+.3),z)
 var up:Vector3=(at.call(0.,s)-at.call(0.,-s)).cross(at.call(s,0.)-at.call(-s,0.)).normalized()
 if up.y<0.: up=-up
 return Basis(Quaternion(Vector3.UP,up.slerp(Vector3.UP,.1)))

# Runs before normal flight. Returns true while the skids are down or going down.
func land(g,climb:float,axis:Vector2,dt:float) -> bool:
 if landed:
  lift=lift+dt if climb>.3 or axis.length()>.55 else 0.
  g.speed=Vector3.ZERO
  if lift>.18: take_off(g)
  return landed
 if settling:
  if climb>.3 or axis.length()>.4 or g.speed.length()>LANDING+1.:
   settling=false
   return false
  g.speed=g.speed.move_toward(Vector3.ZERO,dt*9.)
  g.craft.position+=g.speed*dt
  var p:Vector3=g.craft.position
  deck=surface(g,Vector2(p.x,p.z),p.y)
  var want:float=deck+gear(g)
  g.craft.position.y=move_toward(p.y,want,dt*clampf((p.y-want)*1.5,.7,3.4))
  g.motion.vertical_speed=0.
  if g.craft.position.y<=want+.01: touch_down(g)
  return true
 var ready:bool=climb<-.5 and g.altitude_trim<=LEVEL and g.speed.length()<LANDING and g.craft.position.y-g.flight_surface(Vector2(g.craft.position.x,g.craft.position.z))<6.
 held=held+dt if ready else 0.
 if held<.3: return false
 var problem=trouble(g)
 if problem!="":
  if told<=0.:
   told=3.
   g.hostiles.say(problem,1.8)
  return false
 held=0.
 settling=true
 return true

func touch_down(g):
 settling=false
 landed=true
 lift=0.
 g.speed=Vector3.ZERO
 g.altitude_trim=0.
 heading=g.craft.rotation.y
 tilt=slope(g,g.craft.position)
 say(g,thud,-19.)
 for i in 10:
  var way=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/10.)
  g.weapons.puff(Vector3(g.craft.position.x,deck+.15,g.craft.position.z)+way*1.1,way*2.4+Vector3.UP*.4,Color(.62,.57,.48,.34),.8,.35,1.2)
 # Nobody stays under the skids.
 for site in g.hostiles.sites.values():
  for u in site.units.duplicate():
   if u.hp>0 and u.spec.has("foot") and Vector2(u.node.position.x-g.craft.position.x,u.node.position.z-g.craft.position.z).length()<1.5: g.hostiles.struck(g,u,9,u.node.position,false)

func take_off(g):
 landed=false
 settling=false
 lift=0.
 held=0.
 ease=1.
 g.altitude_trim=0.
 g.motion.vertical_speed=.6

# The fuselage lies with the ground while it is down.
func pose(g,dt:float):
 var want:Basis=tilt*Basis(Vector3.UP,heading)
 g.craft.basis=g.craft.basis.orthonormalized().slerp(want,minf(1.,dt*9.)) if g.craft.basis.get_rotation_quaternion().angle_to(want.get_rotation_quaternion())>.002 else want

func draw(g):
 if landed: g.label(Vector2(g.hud.size.x*.5,g.hud.size.y-46.),"LANDED   /   CLIMB TO TAKE OFF",17,g.BLUE,true)
 elif settling: g.label(Vector2(g.hud.size.x*.5,g.hud.size.y-46.),"LANDING",17,g.BLUE,true)
