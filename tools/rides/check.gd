extends SceneTree
# Vehicles found in the world: parked ones, moored boats, traffic, crews that run, swapping,
# handling, the tank's cannon, damage, the pad menu and the way home.
# godot --headless --path . --fixed-fps 60 -s tools/rides/check.gd
const STEP=1./60.
const ROAD=Vector3(-620.,0.,-900.)
var g
var v
var w
var r
var h

func _initialize(): call_deferred("run")

func close(a,b,by=.01) -> bool: return absf(a-b)<by

func flat(a:Vector3,b:Vector3) -> float: return Vector2(a.x-b.x,a.z-b.z).length()

# The pilot on foot beside a point.
func stand_at(p:Vector3):
 if v.active: v.leave()
 if g.player==g.craft: w.active=false
 g.state=""
 w.feet=p
 w.begin(g,0.)
 w.feet.y=maxf(-.86,w.floor_at(g,p.x,p.z,p.y+.3))

func beside(ride) -> Vector3:
 var s=r.outline(ride)
 var side=Vector3.RIGHT.rotated(Vector3.UP,r.heading(ride.node))
 return ride.node.position+side*(s.wide*.5+.7)+Vector3.UP*.2

func climb(ride):
 stand_at(beside(ride))
 var pick=r.offer(g,w.USE)
 assert(not pick.is_empty() and pick.thing==ride,ride.kind)
 assert(w.action(g)=="GET IN",ride.kind)
 w.act(g)
 assert(v.active and v.kind==ride.kind and g.player==v and not w.active,ride.kind)

func go(push:float,turn:float,seconds:float,hand=false):
 for i in roundi(seconds*60.):
  v.bump_wait=maxf(0.,v.bump_wait-STEP)
  v.told=maxf(0.,v.told-STEP)
  g.atmosphere.elapsed+=STEP
  if v.active: v.drive(g,push,turn,hand,STEP)

func speed() -> float: return v.velocity.slide(Vector3.UP).length()

func wait(seconds:float): for i in roundi(seconds*60.): r.advance(g,STEP)

# A long straight road away from everything, as a start and a heading.
func straight() -> Array:
 var best=[]
 var longest=0.
 for course in g.roads.courses:
  var line:PackedVector2Array=course[0]
  for i in range(20,line.size()-140,25):
   var a=line[i]
   var b=line[i+100]
   var bend=0.
   for k in range(10,100,10): bend=maxf(bend,Geometry2D.get_closest_point_to_segment(line[i+k],a,b).distance_to(line[i+k]))
   if bend<1.3 and a.distance_to(b)>longest:
    longest=a.distance_to(b)
    best=[Vector3(a.x,g.roads.deck(a),a.y),atan2(a.x-b.x,a.y-b.y)]
 return best

func put(kind:String,p:Vector3,heading:float):
 w.active=false
 g.state=""
 g.forest.stream(g,p,100000)
 v.station(g,kind,p,heading)
 v.enter(g)
 v.bump_wait=0.

# ---- Checks ----

func table():
 for kind in r.SPECS:
  var s=r.SPECS[kind]
  for key in ["top","rough","power","grip","turn","travel","land","hull","ram","sway","tone","hp"]: assert(s[key]>0.,str(kind,key))
  assert(s.name!="" and s.about!="" and s.about==s.about.to_upper() and s.about.length()<56,kind)
  if s.has("gun"): for key in ["pace","reach","swing"]: assert(s[key]>0.,str(kind,key))
  assert(not g.world_zones.Armory.VEHICLES.has(kind) and not kind in g.garage.list(),kind)
  var id="skiff0" if kind=="skiff" else kind
  var shape=r.shape_of(id)
  var made=r.parts(g,id)
  var box:AABB=made[0].get_aabb()
  # The outline matches the model, within a hand or two.
  assert(absf(box.size.z*shape.scale-shape.long)<.75 and absf(box.size.x*shape.scale-shape.wide)<.75,str(kind,box.size*shape.scale,shape.long,shape.wide))
  assert(made[2]!=null if s.has("gun") else made[2]==null,kind)
 # Nothing found in the world can be bought, and nothing of it is saved.
 assert(g.world_zones.Armory.read_modules({"tank":1.},[])==null)
 print("PASS %d kinds of found vehicle, none of them for sale"%r.SPECS.size())

func world():
 var parked=r.rides.filter(func(x): return not r.wet(x))
 var moored=r.rides.filter(func(x): return r.wet(x))
 assert(parked.size()==g.roads.parking.fleet.size() and parked.size()>50)
 assert(moored.size()>14,str(moored.size()))
 for ride in r.rides:
  var p:Vector3=ride.node.position
  assert(ride.solids.size()==1 and not ride.loose and ride.home!=null,ride.kind)
  assert(not g.impacts.solids.close_to(p+Vector3.UP*.4,.3).is_empty(),ride.kind)
 for ride in moored:
  var p:Vector3=ride.node.position
  assert(g.height(p.x,p.z)<-.7 and r.floats(g,p) or g.height(p.x,p.z)<-.7,str(p))
  # Shallow enough to reach, or next to the shore.
  var near=false
  for i in 16: near=near or g.height(p.x+cos(TAU*i/16.)*45.,p.z+sin(TAU*i/16.)*45.)>.1
  assert(near,str(p))
 print("PASS %d parked vehicles and %d moored boats, solid and within reach"%[parked.size(),moored.size()])

func borrowing():
 var ride=r.rides.filter(func(x): return x.kind=="pickup")[0]
 var home:Vector3=ride.node.position
 var worn=ride.node.get_instance_shader_parameter("history")
 climb(ride)
 assert(flat(v.base,home)<.1 and not ride in r.rides and v.hull==100.)
 assert(v.bodywork.get_instance_shader_parameter("history")==worn and not v.armed())
 assert(r.homes.size()==1)
 # The place it left is open ground again.
 assert(g.impacts.solids.close_to(home+Vector3.UP*.5,.3).is_empty())
 go(1.,0.,1.5)
 assert(speed()>5.)
 go(0.,0.,2.,true)
 assert(w.action(g)=="GET OUT")
 w.act(g)
 assert(w.active and not v.active and v.placed and v.gap(w.feet)<2.2)
 # Getting back in needs no walk.
 assert(w.action(g)=="GET IN")
 w.act(g)
 assert(v.active and v.kind=="pickup")
 # Another one: the pickup stays where it was left, and is solid.
 var at:Vector3=v.base
 var second=r.rides.filter(func(x): return x.kind=="freight" and flat(x.node.position,at)>30.)[0]
 w.act(g)
 climb(second)
 var left=r.rides[-1]
 assert(left.kind=="pickup" and left.loose and flat(left.node.position,at)<.2 and left.solids.size()==1)
 assert(left.node is MeshInstance3D and left.node.mesh==g.hostiles.kit.mesh("pickup"))
 assert(left.node.get_instance_shader_parameter("history")==worn)
 # Its owner finds it at home again once the player is far away.
 r.scrap(g,left)
 v.remove(g)
 w.active=true
 g.player=w
 w.feet=home+Vector3(700.,0.,0.)
 w.place()
 r.tidy(g)
 assert(r.homes.is_empty(),str(r.homes.size()))
 var back=r.rides.filter(func(x): return flat(x.node.position,home)<.5)
 assert(back.size()==1 and back[0].kind=="pickup" and not back[0].loose)
 r.homes.clear()
 print("PASS take one, drive it, leave it, take another, and parked cars return home")

func handling():
 var road=straight()
 var quick={}
 for kind in ["pickup","farmtruck","freight","technical","truck","tanker","tank","siege","juggernaut"]:
  put(kind,road[0],road[1])
  go(1.,0.,1.2)
  var early=speed()
  go(1.,0.,3.5)
  quick[kind]=[early,speed()]
  assert(speed()>v.spec.rough*.55 and speed()<v.spec.top*1.1,str(kind,speed()))
  assert(v.bodywork.get_instance_shader_parameter("motion").x!=0.,kind)
  # Brakes work, and heavier ones need longer.
  go(0.,0.,2.6,true)
  assert(speed()<.6,str(kind,speed()))
 assert(quick.pickup[1]>quick.freight[1] and quick.freight[1]>quick.tank[1] and quick.tank[1]>quick.juggernaut[1],str(quick))
 assert(quick.pickup[0]>quick.freight[0]*1.4,str(quick))
 # A tank turns on the spot. A truck cannot.
 put("tank",road[0],road[1])
 go(0.,1.,1.5)
 assert(absf(angle_difference(v.yaw,road[1]))>.8 and flat(v.base,road[0])<.6,str(angle_difference(v.yaw,road[1])))
 put("truck",road[0],road[1])
 go(0.,1.,1.5)
 assert(absf(angle_difference(v.yaw,road[1]))<.02)
 # Found vehicles ride on the ground, not in it.
 assert(close(v.bodywork.global_position.y,w.floor_at(g,v.base.x,v.base.z,v.base.y+.2),.2))
 v.remove(g)
 print("PASS nine land vehicles, each with its own speed, and tanks turn on the spot")

func afloat():
 var boat=r.rides.filter(func(x): return r.wet(x))[0]
 stand_at(beside(boat))
 climb(boat)
 assert(v.water() and not v.armed() and v.sea.crew.position==v.shape.helm)
 var from:Vector3=v.base
 # Out to sea, whichever way that is.
 var out=Vector3.ZERO
 for i in 16:
  var way=Vector3.FORWARD.rotated(Vector3.UP,TAU*i/16.)
  if g.height(from.x+way.x*40.,from.z+way.z*40.)<-2.5: out+=way
 v.yaw=atan2(-out.x,-out.z)
 go(1.,0.,5.)
 assert(flat(v.base,from)>18. and speed()>6. and speed()<12.5,str(flat(v.base,from),speed()))
 assert(absf(v.base.y)<2.)
 go(0.,0.,5.)
 # Over the side, and the boat stays afloat as it is.
 w.act(g)
 assert(w.active and w.feet.y<0.)
 v.sea.idle(v,g,STEP)
 var skiff:String=v.kind
 r.leave(g)
 var ride=r.rides[-1]
 assert(ride.kind==skiff and r.wet(ride) and not v.placed)
 wait(1.)
 assert(absf(ride.node.position.y)<1.5 and not ride.dead)
 # A rocket sinks it.
 g.cam.position=ride.node.position+Vector3.UP*5.
 r.blast(g,ride.node.position,3.,14.)
 assert(ride.dead)
 wait(7.)
 assert(not ride in r.rides)
 r.homes.clear()
 print("PASS fishing boats sail, drift and sink")

func garrison(kind:String) -> Array:
 for rank in h.layouts:
  if not h.sites.has(rank): h.raise(g,rank)
  for u in h.sites[rank].units: if u.kind==kind and u.hp>0: return [u,h.sites[rank]]
  h.retire(rank)
 return []

func crews():
 for rank in h.layouts: g.world_zones.liberated.erase(rank)
 h.reset()
 var seen=[]
 for kind in ["technical","truck","tanker","tank","siege","juggernaut","boat"]:
  var pick=garrison(kind)
  assert(not pick.is_empty(),kind)
  var u=pick[0]
  var site=pick[1]
  var paid:int=g.world_zones.destroyed.size()
  g.craft.position=u.node.position+Vector3(0.,40.,30.)
  g.player=g.craft
  w.active=false
  h.struck(g,u,999,u.node.position,false)
  # Beaten, off the books and standing there for the taking.
  assert(u.hp==0 and not u in site.units and is_instance_valid(u.node),kind)
  assert(not u.core or u.id=="" or g.world_zones.destroyed.size()==paid+1 and g.world_zones.destroyed.has(u.id),kind)
  var ride=r.rides[-1]
  assert(ride.kind==kind and ride.node==u.node and ride.hull>35. and ride.hull<70. and not ride.dead,kind)
  if kind!="boat": assert(r.runners.size()>0)
  var was:Vector3=ride.node.position
  g.cam.position=was+Vector3.UP*8.
  wait(4.)
  assert(ride.glide==Vector3.ZERO and ride.solids.size()>=1 and flat(ride.node.position,was)<9.,str(kind,ride.glide))
  seen.append(ride)
  wait(4.)
  assert(r.runners.is_empty())
  h.retire(site.rank)
  # In, and away.
  climb(ride)
  assert(v.hull<70. and v.kind==kind)
  assert(v.armed()==(not kind in ["truck","tanker"]),kind)
  go(1.,0.,.6)
  v.remove(g)
  w.active=true
  g.player=w
 # Rockets leave nothing to drive.
 var pick=garrison("truck")
 var count:int=r.rides.size()
 h.struck(g,pick[0],999,pick[0].node.position,true)
 assert(pick[0].hp==0 and pick[0] in pick[1].units and r.rides.size()==count)
 h.reset()
 for rank in h.layouts: g.world_zones.liberated[rank]=true
 print("PASS crews run from gunfire and leave trucks, tanks and boats behind. Rockets wreck them")

# The ends of a long enemy truck stop a bumper as well as its middle does.
func bumpers():
 var road=straight()
 var ahead=Vector3.FORWARD.rotated(Vector3.UP,road[1])
 g.world_zones.liberated.erase(4)
 g.world_zones.destroyed.clear()
 h.raise(g,4)
 for kind in ["truck","technical"]:
  var u=null
  for x in h.sites[4].units: if x.kind==kind and u==null: u=x
  u.node.position=road[0]+ahead*20.
  u.node.position.y=w.floor_at(g,u.node.position.x,u.node.position.z,u.node.position.y+1.)
  u.node.rotation=Vector3(0.,road[1],0.)
  put("pickup",road[0],road[1])
  for i in 150: go(.5,0.,STEP)
  var room=flat(v.base,u.node.position)-v.shape.long*.5-r.shape_of(kind).long*.5
  assert(room>-.35 and room<1.2,str(kind," ",room))
  v.remove(g)
 h.reset()
 g.world_zones.liberated[4]=true
 print("PASS bumpers stop at the ends of enemy trucks")

func cannon():
 g.world_zones.liberated.erase(4)
 h.raise(g,4)
 var site=h.sites[4]
 var goal=null
 for u in site.units: if u.kind in ["checkpoint","depot","flak"]: goal=u
 assert(goal!=null)
 var at:Vector3=goal.node.position+Vector3(0.,0.,26.)
 at.y=w.floor_at(g,at.x,at.z,g.height(at.x,at.z)+1.)
 put("tank",at,0.)
 assert(v.spec.has("shell") and v.noticed()<.4)
 # A shot straight at it, by way of the sight.
 var before:int=goal.hp
 v.target={"foe":goal,"point":goal.node.position+Vector3.UP*goal.aim}
 v.firing=true
 v.shell(g,v.target.point)
 assert(goal.hp<before and v.cooldown>2. and v.noticed()>=1.)
 assert(v.muzzle().distance_to(v.position)>2.)
 v.target=null
 v.gunnery(g,STEP)
 assert(v.heat>.9)                                 # Still loading.
 # The barrel lifts, the turret turns, and both shape where the round leaves.
 var low:Vector3=v.muzzle()
 v.lift=.4
 assert(v.muzzle().y>low.y+.6)
 # Armor: the same hit hurts a tank far less than a pickup.
 v.hull=100.
 v.wound(g,20.)
 var thick:float=100.-v.hull
 put("pickup",at,0.)
 v.wound(g,20.)
 assert(100.-v.hull>thick*4.)
 v.remove(g)
 h.reset()
 g.world_zones.liberated[4]=true
 for shot in g.weapons.missiles: shot.body.queue_free()
 g.weapons.missiles.clear()
 print("PASS the tank's cannon, its loading time and its armor")

func damage():
 var road=straight()
 put("pickup",road[0],road[1])
 w.act(g)
 var ride=r.leave(g)
 # Rifle rounds wear it down. They are stopped by it in the first place.
 var from:Vector3=ride.node.position+Vector3.FORWARD.rotated(Vector3.UP,road[1])*12.+Vector3.UP
 var met=g.demolition.stop(g,from,ride.node.position+Vector3.UP*.8,false)
 assert(met.get("thing")==ride.node and flat(met.p,ride.node.position)<3.)
 g.demolition.nick(g,met,Vector3.FORWARD,.5)
 assert(ride.hull<100. and ride.hull>90.)
 g.craft.position=ride.node.position+Vector3.UP*60.
 g.demolition.nick(g,met,Vector3.FORWARD,40.)
 assert(ride.dead and ride.node.material_override==g.hostiles.kit.charred and ride.solids.size()==1)
 stand_at(beside(ride))
 assert(r.offer(g,w.USE).is_empty() or r.offer(g,w.USE).thing!=ride)
 # The pilot's own wreck stays behind as well.
 put("technical",road[0]+Vector3.FORWARD.rotated(Vector3.UP,road[1])*30.,road[1])
 v.hull=0.
 v.blow_up(g)
 assert(v.wrecked and w.active and w.health>0.)
 var wreck=r.leave(g)
 assert(wreck.dead and not v.placed)
 # Far off and out of sight, the oldest make way.
 for i in 20:
  put("pickup",road[0]+Vector3.FORWARD.rotated(Vector3.UP,road[1])*(6.*i),road[1])
  v.leave()
  r.leave(g)
 w.active=true
 g.player=w
 w.feet=road[0]+Vector3(900.,0.,900.)
 w.place()
 g.cam.position=w.feet
 r.tidy(g)
 assert(r.rides.filter(func(x): return x.loose).size()<=r.MOST)
 for x in r.rides.filter(func(x): return x.loose): r.scrap(g,x)
 g.blaze.reset()
 print("PASS parked vehicles take damage, burn out and are cleared away")

# Lamps, glass and bumpers break, engines burn, and drivers leave cars that are shot at.
func dents():
 var road=straight()
 var f=Vector3.FORWARD.rotated(Vector3.UP,road[1])
 var left=f.cross(Vector3.UP)*-1.
 put("pickup",road[0],road[1])
 w.act(g)
 var ride=r.leave(g)
 var s=r.outline(ride)
 assert(ride.dents.whole())
 var nose:Vector3=ride.node.position+f*s.long*.5
 r.pierce(g,ride,nose+left*s.wide*.36+Vector3.UP*.75,1.)
 assert(not ride.dents.lit(0) and ride.dents.lit(1) and ride.dents.lit(2) and ride.dents.marks[2]>0. and ride.dents.marks[3]==0.)
 r.pierce(g,ride,nose+Vector3.UP*1.3,1.)
 assert(ride.dents.bits&16 and not ride.dents.bits&4096)          # Cracked, then out.
 r.pierce(g,ride,nose+Vector3.UP*1.3,1.)
 assert(ride.dents.bits&4096)
 for i in 3: r.pierce(g,ride,nose+Vector3.UP*.4,1.)
 assert(ride.dents.bits&256 and not ride.dents.bits&512)
 assert(ride.node.get_instance_shader_parameter("harm").x==ride.dents.bits and ride.node.get_instance_shader_parameter("marks").z>0.)
 # Whoever gets in drives it as it is, and it stays so when left again.
 var bits:int=ride.dents.bits
 climb(ride)
 assert(v.dents.bits==bits and v.bodywork.get_instance_shader_parameter("harm").x==bits)
 w.act(g)
 ride=r.leave(g)
 assert(ride.dents.bits==bits and ride.node.get_instance_shader_parameter("harm").x==bits)
 # Shot down far enough, it burns for a few seconds and blows up.
 r.harm(g,ride,(ride.hull-20.)*r.spec_of("pickup").hp*.01)
 assert(ride.alight and not ride.dead)
 stand_at(beside(ride))
 assert(r.offer(g,w.USE).is_empty() or r.offer(g,w.USE).thing!=ride)
 w.feet+=left*60.
 w.place()
 wait(2.)
 assert(not ride.dead)
 wait(2.5)
 assert(ride.dead and ride.node.material_override==g.hostiles.kit.charred)
 r.scrap(g,ride)
 # A crash: the same speed hurts the nose of both.
 put("pickup",road[0],road[1])
 w.act(g)
 ride=r.leave(g)
 put("freight",road[0]-f*14.,road[1])
 v.velocity=f*17.
 for i in 60:
  v.bump_wait=maxf(0.,v.bump_wait-STEP)
  v.drive(g,1.,0.,false,STEP)
  r.advance(g,STEP)
 assert(ride.dents.tail>.05 and not ride.dents.lit(2) and v.dents.nose>.05 and not (v.dents.lit(0) and v.dents.lit(1)),str([ride.dents.tail,ride.dents.bits,v.dents.nose,v.dents.bits]))
 # A pad makes it whole again.
 v.hull=99.99
 var pad:Vector3=g.world_zones.pad_point(4)
 v.base=pad
 v.position=pad+Vector3.UP
 v.velocity=Vector3.ZERO
 v.service(g,1.)
 assert(v.hull==100. and v.dents.whole())
 v.remove(g)
 # A fire on board gives a few seconds to get out, and a repair stops it.
 put("pickup",road[0],road[1])
 v.hull=14.
 v.smolder(g,STEP)
 assert(v.alight)
 v.smolder(g,1.)
 assert(v.hull<12.)
 v.hull=60.
 v.smolder(g,STEP)
 assert(not v.alight)
 v.remove(g)
 # Traffic: one round stops the car and its driver runs.
 var t=g.townsfolk
 w.active=true
 g.player=w
 for c in t.cars.duplicate():
  c.node.queue_free()
  t.cars.erase(c)
 t.focus=road[0]
 var car=null
 for i in 40:
  t.arrive(g,20.)
  if not t.cars.is_empty(): break
 car=t.cars[0]
 var folk:int=t.people.size()
 var ahead=Vector3.FORWARD.rotated(Vector3.UP,car.yaw)
 var met=g.demolition.stop(g,car.p+ahead*20.+Vector3.UP,car.p+Vector3.UP*.8,false)
 assert(met.get("car")==car and absf(met.p.distance_to(car.p)-car.size.long*.5)<.9,str(met))
 g.demolition.nick(g,met,-ahead,1.)
 assert(not car in t.cars and r.rides[-1].node==car.node and r.rides[-1].hull<100. and r.rides[-1].dents.marks[2]>0. and t.people.size()==folk+1 and t.people[-1].doing=="run")
 wait(3.)
 assert(r.rides[-1].glide==Vector3.ZERO and not r.rides[-1].solids.is_empty())
 for x in r.rides.filter(func(x): return x.loose): r.scrap(g,x)
 w.active=false
 g.blaze.reset()
 print("PASS lamps, glass and bumpers break, engines burn, and drivers leave cars that are hit")

func shoving():
 var road=straight()
 var ahead=Vector3.FORWARD.rotated(Vector3.UP,road[1])
 var moved={}
 for pair in [["pickup","pickup"],["freight","pickup"],["pickup","tank"],["tank","pickup"]]:
  put(pair[1],road[0]+ahead*14.,road[1]+.5)
  v.leave()
  var ride=r.leave(g)
  var was:Vector3=ride.node.position
  put(pair[0],road[0],road[1])
  v.velocity=ahead*(12. if pair[0]!="tank" else 6.)
  for i in 180:
   go(1.,0.,STEP)
   r.advance(g,STEP)
  moved[pair[0]+pair[1]]=flat(ride.node.position,was)
  if pair==["tank","pickup"]: assert(ride.crushed and ride.dead and ride.solids.is_empty() and flat(v.base,road[0])>18.,str(ride.dead))
  else: assert(not ride.crushed)
  v.remove(g)
  for x in r.rides.filter(func(x): return x.loose): r.scrap(g,x)
 assert(moved.freightpickup>moved.pickuppickup and moved.pickuppickup>1. and moved.pickuptank==0.,str(moved))
 g.blaze.reset()
 print("PASS heavy vehicles push lighter ones, and tanks flatten them %s"%moved)

func menu():
 var z=g.world_zones
 var id=4
 var p:Vector3=z.pad_point(id)
 g.craft.position=p+Vector3(300.,40.,0.)
 var m=g.garage
 m.pad=id
 g.player=w
 var spot=[]
 w.active=true
 w.feet=p
 w.place()
 spot=m.parking(g)
 put("tank",spot[0],spot[1])
 v.hull=71.
 assert(m.pad_id(g)==id)
 m.open(g)
 assert(m.opened and m.stowed!=null and m.stowed.kind=="tank" and m.selected==0)
 m.pick(g,1)
 assert(v.placed and v.kind=="badger" and not v.active)
 m.close(g)
 assert(v.active and v.kind=="tank" and v.hull==71. and g.player==v and g.state=="")
 # Swap it for the Scout: the tank stays by the pad.
 m.open(g)
 m.pick(g,1)
 m.choose(g)
 assert(v.active and v.kind=="badger" and r.rides[-1].kind=="tank" and flat(r.rides[-1].node.position,p)<20.)
 # Out of the Scout, into the tank. The Scout waits, and comes back whole from the pad.
 var tank=r.rides[-1]
 w.act(g)
 climb(tank)
 var scout=r.rides[-1]
 assert(scout.kind=="badger" and scout.node.get_child_count()>=6 and r.title(g,"badger")=="Scout 4x4")
 m.open(g)
 m.pick(g,1)
 m.choose(g)
 assert(v.kind=="badger" and not scout in r.rides)
 v.remove(g)
 w.board(g)
 for x in r.rides.filter(func(x): return x.loose): r.scrap(g,x)
 print("PASS the pad menu parks a found vehicle and gives it back")

func traffic():
 var t=g.townsfolk
 var road=straight()
 w.active=true
 g.player=w
 stand_at(road[0]+Vector3.UP*.2)
 t.focus=w.feet
 g.cam.position=w.feet+Vector3(0.,2.,0.)
 for i in 60:
  if not t.cars.is_empty(): break
  t.arrive(g,20.)
 assert(not t.cars.is_empty())
 var c=t.cars[0]
 c.speed=8.
 stand_at(c.p+Vector3.RIGHT.rotated(Vector3.UP,c.yaw)*1.6)
 assert(r.offer(g,w.USE).is_empty() or r.offer(g,w.USE).thing!=c)   # Not while it moves.
 c.speed=0.
 var kind:String=c.kind
 var people:int=t.people.size()
 var cars:int=t.cars.size()
 assert(w.action(g)=="GET IN")
 w.act(g)
 assert(v.active and v.kind==kind and t.cars.size()==cars-1 and t.people.size()==people+1)
 assert(t.people[-1].doing=="run" and flat(t.people[-1].p,v.base)<3.)
 # A horn in place of a gun.
 g.ambience.played.clear()
 v.firing=true
 v.gunnery(g,STEP)
 v.gunnery(g,STEP)
 assert(g.ambience.played.count("horn")==1 and v.target==null)
 v.firing=false
 v.gunnery(g,STEP)
 # Drivers mind what the player leaves on the road.
 v.leave()
 var ride=r.leave(g)
 assert(t.hazards(g).any(func(x): return x[0]==ride.node.position))
 r.scrap(g,ride)
 # A fisher lends the boat and turns up on the beach again.
 var shore=null
 for n in t.places.size(): if t.places[n].kind=="shore" and shore==null: shore=n
 t.focus=t.places[shore].at
 g.sky.hour=11.
 t.settle(g,shore)
 var b=t.boats[-1]
 var fisher=b.fisher
 stand_at(b.p+Vector3.RIGHT.rotated(Vector3.UP,b.yaw)*1.8)
 assert(r.offer(g,w.USE).thing==b)
 w.act(g)
 assert(v.active and v.water() and not b in t.boats and fisher.aboard==null and not fisher.node.visible and flat(fisher.p,t.places[shore].at)<.1)
 v.remove(g)
 w.board(g)
 print("PASS drivers and fishers lend what they have, and the horn sounds")

func speedy():
 # Cheap enough to run on every step of a phone.
 w.active=true
 g.player=w
 var from=Time.get_ticks_usec()
 for i in 60: r.offer(g,r.SEE)
 var ask=(Time.get_ticks_usec()-from)/60.
 from=Time.get_ticks_usec()
 for i in 60: r.advance(g,STEP)
 var step=(Time.get_ticks_usec()-from)/60.
 w.board(g)
 assert(ask<900. and step<1500.,str(ask," ",step))
 print("PASS looking for a vehicle takes %d us, a step %d us"%[ask,step])

func run():
 root.size=Vector2i(1280,720)
 g=load("res://flight.gd").new()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 await process_frame
 g.set_process(false)
 g.set_physics_process(false)
 g.stage=3
 g.sortie_complete=true
 g.state=""
 w=g.walker
 v=g.rover
 r=g.rides
 h=g.hostiles
 g.world_zones.surveyed=12
 for rank in g.world_zones.POSITIONS.size(): g.world_zones.discovered[rank]=true
 for rank in h.layouts: g.world_zones.liberated[rank]=true
 h.reset()
 table()
 world()
 borrowing()
 handling()
 afloat()
 crews()
 bumpers()
 cannon()
 damage()
 dents()
 shoving()
 menu()
 traffic()
 speedy()
 g.queue_free()
 await process_frame
 quit()
