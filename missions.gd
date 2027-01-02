extends RefCounted
# Small walled bases and the jobs inside them: blow up the power, take the plans, free the prisoners.
# A base wakes when the player comes near. Its guards walk their rounds until one of them is sure of what they see.
# hostiles.gd aims, shoots and hurts them. Here they get feet, eyes and ears.
const Sidework=preload("res://sidework.gd")
const Outposts=preload("res://outposts.gd")
const Cast=preload("res://cast.gd")
const KEY=300              # Site keys from here up are these bases.
const WAKE=150.
const SLEEP=215.
const AREA=17.
const CLEAR=45.            # The job is done this far from the middle.
const FIELD=Rect2i(-17,-16,35,36) # Ground the guards know, in metres around the middle.
const FUSE=22.
const ARM=2.2              # Reach for a job.
const BEHIND=1.55          # Reach for a guard.
const SURE=.62             # A guard this suspicious goes to look.
const TEAL=Color("35d6c4")
const INK=Color("081e27")
const NOWHERE=Vector2i(9999,9999)
const SECONDS={"PLANT CHARGE":1.6,"CUT POWER":1.2,"TAKE PLANS":1.5,"OPEN CAGE":2.1}
const WORK={"power":"Blow up both generators","plans":"Steal the plans from the tent","prisoners":"Free the two prisoners"}

# Yard metres. The gate is at x -2 in the front fence, at z 10. gap is the torn panel: which fence, and where along it.
# things are [model, x, z, turn]. rounds are the stops of each guard, in the order they are hired.
const LAYOUTS={
 "power":{"gap":["back",2.],"car":[3.6,7.4,1.],
  "things":[["genbay",8.,-6.8,0.],["genbay",-6.6,-7.,0.],["guardhouse",-9.,3.,PI*.5],["crates",1.2,-3.6,.1],["crates",5.,1.6,PI*.5],
   ["bags",.8,2.2,0.],["barrels",10.4,2.4,.4],["floodlight",10.9,8.9,-2.26],["floodlight",-11.,-9.,.88]],
  "rounds":[[[-5.,12.6],[1.,12.6]],[[-2.,6.],[8.,5.],[8.,-3.],[-1.,-1.]],[[-6.,-3.6],[1.,-.6],[3.6,-7.4]],[[-5.4,3.],[-5.4,7.4],[-3.,0.]],
   [[-14.,13.],[-14.,-12.6],[14.,-12.6],[14.,13.]],[[8.,-3.6],[3.,0.]],[[2.,8.],[10.,5.4]],[[-9.6,-3.],[-2.,-8.]]]},
 "plans":{"gap":["left",-4.],"car":[5.,7.6,1.],
  "things":[["command",6.,-6.2,0.],["guardhouse",-9.,3.,PI*.5],["genset",-9.4,-7.6,0.],["crates",1.6,-6.2,PI*.5],["crates",6.6,.4,.05],
   ["bags",.6,2.6,0.],["barrels",10.4,4.,.2],["crates",-4.6,-3.6,.3],["floodlight",10.9,8.9,-2.26],["floodlight",-11.,-9.,.88]],
  "rounds":[[[-5.,12.6],[1.,12.6]],[[1.,-1.],[9.,-1.6],[3.,-2.6]],[[-2.,6.],[9.,2.6],[1.,0.]],[[-5.4,3.],[-6.,-1.],[-2.,-6.]],
   [[-14.,13.],[-14.,-12.6],[14.,-12.6],[14.,13.]],[[6.,-3.4],[4.,-2.4]],[[-1.,-8.6],[-1.,1.]],[[2.,8.],[10.,1.]]]},
 "prisoners":{"gap":["back",-6.],"car":[3.8,7.6,1.],
  "things":[["cage",6.,-7.,0.],["guardhouse",9.,3.,-PI*.5],["genset",-9.6,-1.6,PI*.5],["crates",1.4,-6.,PI*.5],["crates",-5.,-6.2,0.],
   ["bags",1.6,.6,0.],["barrels",-10.2,5.4,.4],["crates",-6.4,3.,PI*.5],["floodlight",10.9,8.9,-2.26],["floodlight",-11.,-9.,.88]],
  "rounds":[[[-5.,12.6],[1.,12.6]],[[6.,-3.6],[9.,-3.],[3.,-3.]],[[5.4,2.6],[1.,5.],[-2.,7.]],[[-7.6,0.],[-8.,-4.4],[-1.,-3.]],
   [[-14.,13.],[-14.,-12.6],[14.,-12.6],[14.,13.]],[[-2.,5.],[-2.,-8.]],[[-9.,8.],[-3.,2.]],[[9.,-5.4],[4.,-1.]]]}
}
const RAISED={"genbay":Vector2(2.4,1.8),"command":Vector2(2.6,1.8),"cage":Vector2(2.,1.7),"guardhouse":Vector2(2.6,1.9),"genset":Vector2(1.2,.6)}

class Yard:
 var key=0
 var job:Dictionary
 var plan:Dictionary
 var center:Vector3
 var frame:Transform3D    # Yard metres to the world, flat.
 var turn=0.
 var root:Node3D
 var gens=[]              # {node, spot, charge, rest}
 var floods=[]
 var paper:Node3D
 var paper_spot:Vector3
 var switch:=Vector3.INF
 var door:Node3D
 var hinge:Transform3D
 var door_spot:Vector3
 var cage:Transform3D
 var captives:Array[Captive]=[]
 var trail:=PackedVector3Array()
 var road:=PackedVector3Array() # The road past the gate, in order.
 var near_gate=0          # The closest point of it.
 var lane=11.             # How far away that is.
 var grid:AStarGrid2D
 var drawn=0
 var powered=true
 var goal=false           # The work is done. Only the way out is left.
 var blown=false
 var fuse=-1.
 var seen=false
 var told=false
 var nagged=false
 var retry=0.
 var siren:AudioStreamPlayer3D
 var wail=0.

# What goes on in a guard's head.
class Beat:
 var stops:=PackedVector3Array()
 var at=0
 var path:=PackedVector3Array()
 var step=0
 var wait=0.
 var gaze=0.
 var mind=0.              # 0 at ease, 1 certain.
 var spot:Vector3
 var cool=0.
 var gone=0.
 var stare=0.
 var aside=Vector3.INF

class Captive:
 var node:MeshInstance3D
 var stall:Vector3        # Where they wait, in cage metres.
 var slot=0
 var free=false
 var aboard=false
 var at=0
 var was:Vector3
 var steps=0.
 var stride=0.
 var stuck=0.
 var look=0.
 var aimed=-1              # Which point of the way they head for, and how close they have been.
 var near=INF

var yards:Array[Yard]=[]
var offered=-1
var quiet=20.
var hold={}
var taught=false
var random=RandomNumberGenerator.new()
var ground:ShaderMaterial  # Wears the grass down around the two closest bases.
var tread=0.
var howl:=siren_wave()

# ---- Building ----

func build(g):
 random.seed=3307
 for i in Sidework.BASES.size():
  var y=Yard.new()
  y.key=KEY+i
  y.job=Sidework.BASES[i]
  y.plan=LAYOUTS[y.job.work]
  lay(g,y)
  yards.append(y)
 ground=g.full_world.terrain_material
 show_wear(g,g.HOME)

# The ground shader knows two bases at a time.
func show_wear(g,at:Vector3):
 var list=yards.duplicate()
 list.sort_custom(func(a,b): return apart(a.center,at)<apart(b.center,at))
 ground.set_shader_parameter("yards",list.slice(0,2).map(func(y): return Vector4(y.center.x,y.center.z,y.turn,y.lane)))

func world(g,y:Yard,x:float,z:float) -> Vector3:
 var p=y.frame*Vector3(x,0.,z)
 return Vector3(p.x,g.height(p.x,p.z),p.z)

func put(g,y:Yard,key:String,x:float,z:float,turn:float) -> MeshInstance3D:
 var p=world(g,y,x,z)
 if RAISED.has(key):
  for s in [Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,-1)]:
   var q=Vector2(x,z)+(RAISED[key]*s).rotated(-turn)
   p.y=maxf(p.y,world(g,y,q.x,q.y).y-.06)
 return Outposts.piece(y.root,key,p-Vector3.UP*.04,y.turn+turn)

func lay(g,y:Yard):
 var middle=Vector2(y.job.at[0],y.job.at[1])
 y.center=Vector3(middle.x,g.height(middle.x,middle.y),middle.y)
 passing(g,y,middle)
 var to=y.road[y.near_gate]-y.center if not y.road.is_empty() else Vector3.BACK
 y.turn=atan2(to.x,to.z)
 y.frame=Transform3D(Basis(Vector3.UP,y.turn),Vector3(middle.x,0.,middle.y))
 y.root=Node3D.new()
 g.add_child(y.root)
 var gap:Array=y.plan.gap
 for side in [["front",0.],["back",PI],["left",-PI*.5],["right",PI*.5]]:
  for along in ([-10.,-6.,2.,6.,10.] if side[0]=="front" else ([-10.,-6.,-2.,2.,6.,10.] if side[0]=="back" else [-8.,-4.,0.,4.,8.])):
   var spot={"front":Vector2(along,10.),"back":Vector2(along,-10.),"left":Vector2(-12.,along),"right":Vector2(12.,along)}[side[0]]
   var kind="fence_torn" if side[0]==gap[0] and along==gap[1] else ("fence_b" if posmod(roundi(along*.5)+roundi(middle.x),3)==0 else "fence")
   put(g,y,kind,spot.x,spot.y,side[1])
 put(g,y,"gate",-2.,10.,0.)
 for thing in y.plan.things:
  var node=put(g,y,thing[0],thing[1],thing[2],thing[3])
  var here:Transform3D=node.transform
  match thing[0]:
   "genbay":
    var gen=Outposts.piece(y.root,"genset",here*Vector3(0.,.14,-.62),here.basis.get_euler().y)
    y.gens.append({"node":gen,"spot":gen.transform*Vector3(0.,1.2,.45),"charge":null,"rest":gen.transform})
   "genset": y.switch=here*Vector3(1.05,1.15,.3)
   "floodlight","floodlight_off": y.floods.append(node)
   "command":
    y.paper_spot=here*Vector3(.34,.84,-.56)
    y.paper=Outposts.piece(y.root,"plans",y.paper_spot,here.basis.get_euler().y)
   "cage":
    y.cage=here
    y.hinge=here*Transform3D(Basis.IDENTITY,Vector3(-.55,0.,1.4))
    y.door_spot=here*Vector3(.2,1.1,1.5)
    y.door=Outposts.piece(y.root,"cage_door",y.hinge.origin,y.hinge.basis.get_euler().y)
  g.contact.stamp(here.origin,Vector2(1.6,1.2) if thing[0] in RAISED else Vector2.ONE*.7,.9,.5)
 if y.door:
  for i in 2:
   var c=Captive.new()
   c.slot=i
   c.stall=Vector3([-1.05,.65][i],.12,-.35)
   c.node=g.hostiles.kit.piece(y.root,"stray",y.cage*c.stall)
   y.captives.append(c)
 clearing(g,y)
 var car:Array=y.plan.car
 var dir:Vector3=y.frame.basis*Vector3.RIGHT*car[2]
 var stand=y.frame*Vector3(car[0],0.,car[1])
 g.roads.parking.leave(g,g.roads,["pickup","farmtruck","bluetruck"][y.key%3],Vector2(stand.x,stand.z),Vector2(dir.x,dir.z))

# The road that goes by: about fifty metres of it each way.
func passing(g,y:Yard,middle:Vector2):
 var best=INF
 var line=[]
 var at=0
 for course in g.roads.courses:
  for i in course[0].size():
   var d:float=middle.distance_squared_to(course[0][i])
   if d>=best: continue
   best=d
   line=course[0]
   at=i
 if best>80.*80.: return
 y.lane=sqrt(best)
 var from=at
 var to=at
 while from>0 and middle.distance_to(line[from-1])<y.lane+30.: from-=1
 while to<line.size()-1 and middle.distance_to(line[to+1])<y.lane+30.: to+=1
 for i in range(from,to+1): y.road.append(Vector3(line[i].x,0.,line[i].y))
 y.near_gate=at-from

# Bare earth inside the fence, a strip around it, and the way to the road.
func clearing(g,y:Yard):
 var bare=[]
 for x in range(-10,11,5):
  for z in range(-8,9,4): bare.append(flat(y.frame*Vector3(x,0.,z)))
 g.meadow.reserve(bare,3.4)
 var edge=[]
 for x in range(-15,16,5):
  for z in [-13.5,13.5]: edge.append(flat(y.frame*Vector3(x,0.,z)))
 for z in range(-10,11,5):
  for x in [-15.,15.]: edge.append(flat(y.frame*Vector3(x,0.,z)))
 g.meadow.reserve(edge,1.1)
 if y.road.is_empty(): return
 var door=flat(y.frame*Vector3(-2.,0.,11.))
 var out=flat(y.road[y.near_gate])
 var n=ceili(door.distance_to(out)/2.)
 var drive=[]
 for i in n: drive.append(door.lerp(out,float(i)/n))
 g.meadow.reserve(drive,1.9)

static func flat(p:Vector3) -> Vector2: return Vector2(p.x,p.z)

static func apart(a:Vector3,b:Vector3) -> float: return Vector2(a.x-b.x,a.z-b.z).length()

# ---- State ----

func done(g,y:Yard) -> bool: return g.world_zones.jobs.has(y.job.id)

func open(g,i:int) -> bool: return not done(g,yards[i])

func yard_of(key:int) -> Yard: return yards[key-KEY] if key>=KEY and key-KEY<yards.size() else null

# The base around the player, or null.
func here(g,margin=12.) -> Yard:
 for y in yards: if apart(g.player.position,y.center)<AREA+margin: return y
 return null

# A site whose generators are gone gets no help, and its missiles fly half blind.
func dark(g,rank:int) -> bool:
 for job in Sidework.BASES+Sidework.WORKS: if job.get("feeds",-1)==rank and g.world_zones.jobs.has(job.id): return true
 return false

# What the map shows: every open job that headquarters has talked about.
func listed(g) -> Array:
 return yards.filter(func(y): return g.world_zones.spotted.has(y.job.id) and not done(g,y)) if g.sortie_complete else []

func reset(g):
 tread=0.
 hold={}
 offered=-1
 quiet=maxf(quiet,9.)
 g.radio.clear()
 for y in yards: dress(g,y)

# Everything as it was before the pilot came, or as they left it.
func dress(g,y:Yard):
 var over=done(g,y)
 y.goal=over
 y.blown=over and y.job.work=="power"
 y.fuse=-1.
 y.seen=false
 y.told=false
 y.nagged=false
 y.retry=0.
 y.trail.clear()
 if g.hostiles.sites.has(y.key): g.hostiles.retire(y.key)
 for gen in y.gens:
  if gen.charge: gen.charge.queue_free()
  gen.charge=null
  gen.node.transform=gen.rest
  gen.node.material_override=Outposts.Mason.coats()[1]
  if y.blown: burn(g,gen)
 power(y,not over)
 if y.paper: y.paper.visible=not over
 if y.door: swing(g,y,over)
 for c in y.captives:
  c.free=false
  c.aboard=false
  c.at=0
  c.stuck=0.
  c.node.visible=not over
  c.node.position=y.cage*c.stall
  c.node.rotation.y=y.cage.basis.get_euler().y+PI+c.slot*.5-.2
  c.was=c.node.position
  Cast.step(c.node,0.,0.,0.,c.slot)
 if y.siren: y.siren.stop()

func power(y:Yard,on:bool):
 y.powered=on
 for node in y.floods: node.mesh=Outposts.mesh("floodlight" if on else "floodlight_off")

func burn(g,gen:Dictionary):
 gen.node.transform=gen.rest*Transform3D(Basis.from_euler(Vector3(.05,.16,-.09)).scaled(Vector3(1.03,.72,1.03)),Vector3.ZERO)
 gen.node.material_override=g.demolition.ashes()

func swing(g,y:Yard,wide:bool):
 var solids=g.impacts.solids
 for id in solids.close_to(y.hinge.origin,2.4): if solids.owner[id]==y.door: solids.remove(id)
 y.door.transform=y.hinge*Transform3D(Basis(Vector3.UP,-1.9 if wide else 0.),Vector3.ZERO)
 for box in y.door.mesh.get_meta("blocks"): solids.add(y.door.transform,box,false,y.door)
 if not y.grid: return
 for x in range(-3,4):
  for z in range(-2,5): survey(g,y,cell(y,y.cage*Vector3(x,0.,z)))

# ---- Each step ----

func advance(g,dt:float):
 tread-=dt
 if tread<=0. and ground:
  tread=1.
  show_wear(g,g.player.position)
 if not g.sortie_complete: return
 call_in(g,dt)
 for y in yards:
  var far=apart(g.player.position,y.center)
  var site=g.hostiles.sites.get(y.key)
  if site:
   if far>SLEEP:
    if not done(g,y) and (y.goal or y.fuse>0. or y.gens.any(func(gen): return gen.charge!=null)):
     g.radio.tell("left",y.job.name)
    dress(g,y)
    continue
   map_out(g,y)
   if not done(g,y): run(g,y,site,far,dt)
  elif far<WAKE and not done(g,y): wake(g,y)
  for c in y.captives: if c.free and not c.aboard: follow(g,y,c,dt)
 work(g,dt)

func wake(g,y:Yard):
 var h=g.hostiles
 var site=h.raids.gather(g,y.key,y.job,y.center,AREA)
 var count=clampi(4+(y.job.level-3)/2,5,y.plan.rounds.size())
 for i in count:
  var stops=y.plan.rounds[i]
  hire(g,y,site,post(y.job.level,i),world(g,y,stops[0][0],stops[0][1]),stops)

static func post(level:int,i:int) -> String:
 if level>=9 and i==1: return "gunner"
 if level>=9 and i==2: return "rocketeer"
 return "elite" if level>=12 and i%2==1 else "rifleman"

func hire(g,y:Yard,site,kind:String,at:Vector3,stops:Array):
 var u=g.hostiles.recruit(g,site,kind,"",at)
 var b=Beat.new()
 for s in stops: b.stops.append(y.frame*Vector3(s[0],0.,s[1]))
 b.wait=random.randf_range(.4,3.)
 b.gaze=y.turn
 b.gone=random.randf()*.1
 u.beat=b
 u.node.rotation.y=y.turn+PI
 return u

# One run of the base: the alarm, the fuse and the way out.
func run(g,y:Yard,site,far:float,dt:float):
 if far<AREA+10. and not y.told:
  y.told=true
  if offered!=y.key-KEY: offer(g,y.key-KEY,true)
  if not taught:
   taught=true
   g.hostiles.say("WHITE ARCS SHOW WHO IS LOOKING AT YOU   /   GET BEHIND SOMETHING",6.)
 if site.alert and not y.seen and not y.blown:
  y.seen=true
  y.wail=14.
  sound(g,y)
  g.radio.tell("seen")
 if y.siren and y.siren.playing:
  y.wail-=dt
  if y.wail<=0. or not y.powered or not site.alert: y.siren.stop()
 if y.fuse>0.:
  var before=ceili(y.fuse)
  y.fuse-=dt
  if ceili(y.fuse)!=before: g.walker.say(g,"click",-12. if y.fuse<6. else -20.,1.8)
  if y.fuse<=0.: blow(g,y)
 if not y.goal or far<CLEAR or (y.job.work=="power" and not y.blown): return
 if y.captives.any(func(c): return not c.aboard and apart(c.node.position,g.player.position)>16.): return
 y.retry-=dt
 if y.retry<=0.: finish(g,y)

func blow(g,y:Yard):
 y.blown=true
 y.fuse=-1.
 for gen in y.gens:
  if gen.charge: gen.charge.queue_free()
  gen.charge=null
  burn(g,gen)
  var p:Vector3=gen.spot
  g.weapons.burst(p,true,false,false)
  g.weapons.burst(p+Vector3.UP*1.4,true,false,true)
  g.blaze.detonate(g,p,7.5,12,null,"charge")
  # Nobody walks away from a fuel tank going up beside them.
  var gap:float=p.distance_to(g.player.position)
  if gap<8.: g.harm(lerpf(110.,15.,gap/8.))
  if g.atmosphere.plumes.size()<3: g.atmosphere.ignite(gen.node.position+Vector3.UP*.4)
 power(y,false)
 g.radio.tell("blown",y.job.name)
 g.radio.tell("dark","",true)

func finish(g,y:Yard):
 var z=g.world_zones
 var id:String=y.job.id
 var pin=z.waypoint
 z.jobs[id]=true
 if not y.seen: z.jobs[id+Sidework.HIDDEN]=true
 if pin is Vector2 and pin.distance_to(flat(y.center))<20.: z.waypoint=null
 var clue=reward(g,y)
 if g.save_checkpoint()!=OK:
  z.jobs.erase(id)
  z.jobs.erase(id+Sidework.HIDDEN)
  z.waypoint=pin
  y.retry=4.
  g.hangar.banner="SAVE FAILED    /    TRYING AGAIN"
  g.hangar.until=g.timer+4.
  return
 z.spotted.erase(id)
 g.hangar.banner="JOB DONE    /    +%d CR"%Sidework.BASE_PAY+("" if y.seen else "    /    NEVER SEEN  +%d CR"%Sidework.HIDDEN_PAY)
 g.hangar.until=g.timer+6.
 if clue!="": g.hostiles.say(clue,8.)
 g.radio.tell("done_seen" if y.seen else "done_hidden")
 g.music.celebrate()
 if offered==y.key-KEY: offered=-1
 quiet=16.

# Each kind of job helps in its own way.
func reward(g,y:Yard) -> String:
 if y.job.work=="power":
  var fed:int=y.job.feeds
  return "%s HAS LOST POWER   /   NO REINFORCEMENTS, AND MISSILES TRACK POORLY"%g.WorldZones.NAMES[fed].to_upper() if g.hostiles.contested(fed,g) else ""
 var first:String=g.salvage.tip(g,y.center)
 if first=="": return ""
 var second:String=g.salvage.tip(g,y.center) if y.job.work=="plans" else ""
 return ("THE PLANS MARK " if y.job.work=="plans" else "THEY TOLD US ABOUT A ")+first+(" AND "+second if second!="" else "")

# ---- Headquarters calls ----

func call_in(g,dt:float):
 if g.trial.index>0 or g.hostiles.engaged() or g.mayday.falling: return
 # Close to another base, that one comes first.
 for i in yards.size():
  if i!=offered and open(g,i) and not g.world_zones.spotted.has(yards[i].job.id) and apart(g.player.position,yards[i].center)<230.:
   offer(g,i,true)
   return
 if offered>=0 or g.operations.tracked!="" or g.operations.last!=null: return
 quiet-=dt
 if quiet>0.: return
 var best=-1
 for i in yards.size():
  if open(g,i) and (best<0 or apart(g.player.position,yards[i].center)<apart(g.player.position,yards[best].center)): best=i
 if best>=0: offer(g,best,false)
 else: quiet=1e9

func offer(g,i:int,close:bool):
 offered=i
 var y=yards[i]
 var job=y.job
 var fresh=not g.world_zones.spotted.has(job.id)
 if fresh:
  g.world_zones.spotted[job.id]=true
  g.save_checkpoint()
 g.radio.tell(("near/" if close else "offer/")+job.work,job.name)

# ---- Work on foot ----

# What the pilot could do from where they stand, closest guard first.
func chance(g) -> Dictionary:
 if not g.walker.active or not g.sortie_complete: return {}
 var y=here(g)
 if y==null or done(g,y): return {}
 var feet:Vector3=g.walker.feet
 var site=g.hostiles.sites.get(y.key)
 if site and not site.alert:
  for u in site.units:
   if u.hp>0 and u.beat and back_turned(u,feet): return {"what":"KNOCK OUT","thing":u,"yard":y}
 var best={}
 var short=ARM
 for item in tasks(y):
  var d=apart(feet,item.spot)
  if d>short or absf(feet.y+.8-item.spot.y)>1.7: continue
  # Not through a wall.
  var eye:Vector3=feet+Vector3.UP*1.2
  if g.impacts.solids.cast(eye,item.spot)<1.-.55/maxf(.56,eye.distance_to(item.spot)): continue
  short=d
  best=item
  best.yard=y
 return best

static func back_turned(u,feet:Vector3) -> bool:
 var to=(feet-u.node.position)
 if absf(to.y)>1.2 or Vector2(to.x,to.z).length()>BEHIND: return false
 return (-u.node.basis.z).dot(to.slide(Vector3.UP).normalized())<.1

func tasks(y:Yard) -> Array:
 var list=[]
 if not y.goal:
  for gen in y.gens: if gen.charge==null: list.append({"what":"PLANT CHARGE","spot":gen.spot,"thing":gen})
  if y.paper and y.paper.visible: list.append({"what":"TAKE PLANS","spot":y.paper_spot})
  if y.door: list.append({"what":"OPEN CAGE","spot":y.door_spot})
 if y.powered and y.switch!=Vector3.INF: list.append({"what":"CUT POWER","spot":y.switch})
 return list

func action(g) -> String:
 if not hold.is_empty(): return ""
 var pick=chance(g)
 return "" if pick.is_empty() else pick.what

func act(g):
 var pick=chance(g)
 if pick.is_empty(): return
 if pick.what=="KNOCK OUT":
  knock_out(g,pick.yard,pick.thing)
  return
 pick.time=0.
 pick.from=g.walker.feet
 hold=pick
 g.walker.say(g,"click",-16.)

func knock_out(g,y:Yard,u):
 u.hp=0
 g.hostiles.fell(g,g.hostiles.sites[y.key],u)
 u.down=26.                # Others may still find them.
 g.walker.say(g,"step",-9.,.7)
 g.haptics.pulse(g,.5,.09)

func work(g,dt:float):
 if hold.is_empty(): return
 if not g.walker.active or g.walker.firing or apart(g.walker.feet,hold.from)>.9 or not tasks(hold.yard).any(func(item): return item.what==hold.what and item.spot==hold.spot):
  hold={}
  return
 hold.time+=dt
 if fmod(hold.time,.42)<dt: g.walker.say(g,"click",-22.,.8)
 if hold.time<SECONDS[hold.what]: return
 var y:Yard=hold.yard
 var thing=hold.get("thing")
 var what:String=hold.what
 hold={}
 g.haptics.pulse(g,.4,.08)
 match what:
  "PLANT CHARGE":
   thing.charge=Outposts.piece(y.root,"charge",thing.spot+Vector3.UP*.06-y.frame.basis.z*.18,y.turn+.3)
   if y.gens.all(func(gen): return gen.charge!=null):
    y.goal=true
    y.fuse=FUSE
    g.radio.tell("both_charges")
   else: g.radio.tell("one_charge")
  "CUT POWER":
   power(y,false)
   g.hostiles.say("POWER CUT   /   NO REINFORCEMENTS FOR %s"%y.job.name.to_upper(),5.)
  "TAKE PLANS":
   y.paper.hide()
   y.goal=true
   g.radio.tell("plans_taken")
   g.radio.tell("plans_gone","",true)
  "OPEN CAGE":
   y.goal=true
   swing(g,y,true)
   y.trail=PackedVector3Array([y.cage*Vector3(.05,.12,.7),y.cage*Vector3(.1,0.,2.3)])
   for c in y.captives: c.free=true
   g.walker.say(g,"step",-10.,.6)
   g.radio.tell("cage_open")
   g.radio.tell("cage_empty","",true)

# ---- The prisoners ----

var refused=-99.         # When somebody last found no room.

# How many people are on their way home.
func carried() -> int:
 var count=0
 for y in yards: if y.goal and not y.blown: count+=y.captives.filter(func(c): return c.aboard).size()
 return count

func vehicle(g) -> Dictionary:
 if g.walker.active: return {}
 if g.rover.active: return {"p":g.rover.base,"reach":g.rover.shape.long*.5+2.2,"still":g.rover.velocity.length()<2.5,"full":g.rover.spec.get("seats",2)==0}
 return {"p":g.craft.position,"reach":4.6,"still":g.speed.length()<2.5 and (g.impacts.landed or g.craft.position.y-maxf(g.operations.top_at(flat(g.craft.position)),g.atmosphere.ground_at(flat(g.craft.position)))<4.)}

# y keeps a trail, and c is one who walks along it: a captive, or a guest of a mission.
func follow(g,y,c,dt:float):
 var w=g.walker
 if w.active and c.slot==0 and w.grounded and (y.trail.is_empty() or y.trail[-1].distance_to(w.feet)>.8): y.trail.append(w.feet)
 var p:Vector3=c.node.position
 var seat=vehicle(g)
 var aim:Vector3=w.feet
 var stop=1.7+c.slot*1.2
 if not seat.is_empty():
  aim=seat.p
  stop=seat.reach
  if apart(p,aim)<stop+.1:
   if seat.still and seat.get("full",false):
    pose(c,0.,dt)
    if g.hostiles.clock>refused+9.:
     refused=g.hostiles.clock
     g.hostiles.say("ONLY ONE SEAT   /   FETCH A CAR OR THE HELICOPTER",3.5)
   elif seat.still:
    if y is Yard: board(g,y,c)
    else: y.seated(g,c)
   else: pose(c,0.,dt)
   return
 elif apart(p,aim)<stop:
  c.node.rotation.y=rotate_toward(c.node.rotation.y,atan2(p.x-aim.x,p.z-aim.z),dt*4.)
  pose(c,0.,dt)
  return
 c.look-=dt
 if c.look<=0. and c.at>=2:
  # Straight over when nothing is in the way.
  c.look=.5
  if apart(p,aim)<12. and absf(p.y-aim.y)<2.5 and g.impacts.solids.cast(p+Vector3.UP*.8,Vector3(aim.x,maxf(aim.y,p.y)+.5,aim.z))>.999-stop*.5/maxf(stop,p.distance_to(aim)): c.at=y.trail.size()
 while c.at<y.trail.size() and apart(p,y.trail[c.at])<.45: c.at+=1
 var to:Vector3=y.trail[c.at] if c.at<y.trail.size() else aim
 var way=(to-p).slide(Vector3.UP)
 var pace=clampf((apart(p,aim)-stop)*1.5,1.5,6.2)
 var q=p+way.normalized()*minf(way.length(),pace*dt)
 q.y=w.floor_at(g,q.x,q.z,p.y)
 q+=g.impacts.solids.push(q+Vector3.UP*.56,.26,0.,.8).slide(Vector3.UP)
 if q.y<-.6 and p.y>-.6:
  # No further than the end of a jetty.
  if not seat.is_empty() and apart(p,aim)<stop+4.2 and seat.still and not seat.get("full",false) and not y is Yard: y.seated(g,c)
  else: pose(c,0.,dt)
  return
 # Stuck is who stands still, or gets no closer to the next point of the way.
 var slow=apart(p,q)<pace*dt*.25
 if c.at<y.trail.size():
  if c.at!=c.aimed or apart(q,to)<c.near-.05:
   c.aimed=c.at
   c.near=apart(q,to)
  else: slow=true
 c.stuck=c.stuck+dt if slow else 0.
 if c.stuck>2.: # A bush or a corner never ends a rescue.
  c.stuck=0.
  q=Vector3(to.x,w.floor_at(g,to.x,to.z,maxf(p.y,to.y)),to.z)
 c.node.position=q
 c.node.rotation.y=rotate_toward(c.node.rotation.y,atan2(-way.x,-way.z),dt*9.)
 pose(c,apart(p,q)/maxf(dt,.0001),dt)

func pose(c,pace:float,dt:float):
 c.stride=move_toward(c.stride,Cast.stride_at(pace),dt*5.)
 c.steps=fposmod(c.steps+pace*dt*TAU/Cast.carry(Cast.card(c.node),c.stride,pace),TAU)
 Cast.step(c.node,c.steps,c.stride,0.,.5+.5*sin(c.look*3.))

func board(g,y:Yard,c:Captive):
 c.aboard=true
 c.node.hide()
 g.walker.say(g,"step",-12.,.9)
 var left=y.captives.filter(func(o): return not o.aboard).size()
 g.hostiles.say("PRISONER ABOARD   /   ONE MORE" if left>0 else "BOTH ABOARD   /   GET AWAY FROM THE BASE",4.)

# ---- Where guards can walk ----

func cell(y:Yard,p:Vector3) -> Vector2i:
 var q=y.frame.affine_inverse()*p
 return Vector2i(roundi(q.x),roundi(q.z)).clamp(FIELD.position,FIELD.end-Vector2i.ONE)

func survey(g,y:Yard,at:Vector2i):
 if not FIELD.has_point(at): return
 var p=world(g,y,at.x,at.y)
 p.y=g.walker.floor_at(g,p.x,p.z,p.y+.1)
 y.grid.set_point_solid(at,p.y<.35 or not g.walker.room(g,p,.33))

# A little each step, so nobody feels it.
func map_out(g,y:Yard):
 var all=FIELD.size.x*FIELD.size.y
 if y.drawn>=all: return
 if y.grid==null:
  y.grid=AStarGrid2D.new()
  y.grid.region=FIELD
  y.grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
  y.grid.update()
 for i in mini(18,all-y.drawn):
  survey(g,y,FIELD.position+Vector2i(y.drawn%FIELD.size.x,y.drawn/FIELD.size.x))
  y.drawn+=1

func surveyed(y:Yard) -> bool: return y.drawn>=FIELD.size.x*FIELD.size.y

func free_cell(y:Yard,at:Vector2i) -> Vector2i:
 for ring in 5:
  for x in range(-ring,ring+1):
   for z in range(-ring,ring+1):
    var q=at+Vector2i(x,z)
    if maxi(absi(x),absi(z))==ring and FIELD.has_point(q) and not y.grid.is_point_solid(q): return q
 return NOWHERE

func route(y:Yard,from:Vector3,to:Vector3) -> PackedVector3Array:
 var path=PackedVector3Array()
 var a=free_cell(y,cell(y,from))
 var b=free_cell(y,cell(y,to))
 if a==NOWHERE or b==NOWHERE: return path
 for id in y.grid.get_id_path(a,b,true).slice(1): path.append(y.frame*Vector3(id.x,0.,id.y))
 return path

# ---- The guards ----

# True once a guard is certain. The meter fills faster close by and straight ahead.
func notices(g,site,u,cover:float,dt:float) -> bool:
 var b:Beat=u.beat
 b.gone+=dt
 if b.gone<.1: return false
 var span=b.gone
 b.gone=0.
 var gap:Vector3=g.player.position-u.node.position
 var far=gap.length()
 var level=Vector2(gap.x,gap.z).length()
 var air:bool=g.flying()
 var ahead:float=(-u.node.basis.z).dot(gap.slide(Vector3.UP).normalized())
 var reach:float=u.spec.sight*cover*(1.2 if air else (g.rover.noticed() if g.rover.active else g.walker.noticed()))
 if far<reach and (air or ahead>.34) and g.hostiles.in_view(g,u):
  b.mind=minf(1.,b.mind+span*lerpf(.4,2.8,pow(1.-far/reach,1.4))*(1. if air or ahead>.8 else .55))
  b.spot=g.player.position
  b.cool=2.2
  return b.mind>=1.
 var loud=0.
 if g.walker.active: loud=.8 if level<7.5 and g.walker.grounded and Vector2(g.walker.velocity.x,g.walker.velocity.z).length()>g.walker.WALK*1.25 else 0.
 elif g.rover.active: loud=.4 if level<g.rover.spec.get("heard",24.) and g.rover.velocity.length()>1.5 else 0.
 if loud>0. and b.mind<.66:
  b.mind=minf(.66,b.mind+span*loud)
  b.spot=g.player.position
  b.cool=1.6
 for other in site.units:
  if other.hp>0 or other.down<=0. or other==u: continue
  var to:Vector3=other.node.position-u.node.position
  if to.length()>11. or (-u.node.basis.z).dot(to.slide(Vector3.UP).normalized())<.3: continue
  if g.impacts.solids.cast(u.node.position+Vector3.UP*1.2,other.node.position+Vector3.UP*.5)<.98: continue
  b.mind+=span*.8
  b.spot=other.node.position
  b.cool=2.
 if b.mind>=1.: return true
 b.cool-=span
 if b.cool<=0.: b.mind=maxf(0.,b.mind-span*.24)
 return false

# A shot or a blast. Everyone within reach wants to know what that was.
func hear(g,point:Vector3,reach:float,alarm:float):
 for y in yards:
  var site=g.hostiles.sites.get(y.key)
  if site==null: continue
  # The bays are thick concrete. Rockets do nothing to what is inside.
  if alarm>=1. and not y.nagged and not y.goal and y.job.work=="power" and y.gens.any(func(gen): return gen.spot.distance_to(point)<6.):
   y.nagged=true
   g.radio.tell("concrete")
  if site.alert or apart(point,y.center)>reach+AREA+8.: continue
  for u in site.units:
   if u.hp<=0 or u.beat==null or apart(point,u.node.position)>reach: continue
   u.beat.mind+=alarm
   u.beat.spot=point
   u.beat.cool=3.
   if u.beat.mind>=1. and g.trial.index==0:
    g.hostiles.sound_alarm(g,site)
    break

func patrol(g,site,u,dt:float):
 var b:Beat=u.beat
 var y=yard_of(site.rank)
 if not surveyed(y): return
 if site.alert:
  b.mind=0.
  press(g,y,u,b,dt)
  return
 if b.mind>.34:
  # Stops and stares. If it goes on, walks over.
  b.stare+=dt
  if b.stare<dt*1.5: drop(b)
  if b.mind>SURE and b.stare>1. and b.path.is_empty() and apart(u.node.position,b.spot)>2.:
   b.path=route(y,u.node.position,b.spot)
   b.step=0
  if not stroll(g,u,b,1.7,dt,true): face(u,b.spot-u.node.position,dt*5.)
  return
 if b.stare>0.:
  b.stare=0.
  drop(b)
  b.wait=random.randf_range(.8,1.8)
  b.gaze=u.node.rotation.y
 if stroll(g,u,b,1.25,dt,true):
  b.gaze=u.node.rotation.y
  return
 b.wait-=dt
 u.node.rotation.y=rotate_toward(u.node.rotation.y,b.gaze+sin(g.hostiles.clock*.9+u.phase)*.8,dt*1.6)
 if b.wait>0. or b.stops.is_empty(): return
 b.wait=random.randf_range(1.8,4.6)
 b.at=(b.at+1)%b.stops.size()
 b.path=route(y,u.node.position,b.stops[b.at])
 b.step=0

func drop(b:Beat):
 b.path=PackedVector3Array()
 b.step=0

static func face(u,way:Vector3,by:float):
 if Vector2(way.x,way.z).length()>.05: u.node.rotation.y=rotate_toward(u.node.rotation.y,atan2(-way.x,-way.z),by)

# Along the path. False when there is none left.
func stroll(g,u,b:Beat,pace:float,dt:float,turn:bool) -> bool:
 var p:Vector3=u.node.position
 var left=pace*dt
 while b.step<b.path.size():
  var to=(b.path[b.step]-p).slide(Vector3.UP)
  if to.length()<.3:
   b.step+=1
   continue
  p+=to.normalized()*minf(left,to.length())
  p.y=g.walker.floor_at(g,p.x,p.z,p.y)
  u.node.position=p
  if turn: face(u,to,dt*7.)
  return true
 if b.step>0: drop(b)
 return false

# In a fight: to a spot with a clear shot, not too close, and not where somebody else is going.
func press(g,y:Yard,u,b:Beat,dt:float):
 var pace:float=clampf(u.spec.move*1.5,1.9,4.)
 var foe:Vector3=g.player.position
 var near=apart(foe,y.center)<AREA+18.
 if stroll(g,u,b,pace,dt,apart(foe,u.node.position)>24.): return
 b.wait-=dt
 if b.wait>0.: return
 b.wait=random.randf_range(1.2,3.2)
 if not near:
  if b.stops.is_empty(): return
  b.at=(b.at+1)%b.stops.size()
  b.path=route(y,u.node.position,b.stops[b.at])
  return
 var me:Vector3=u.node.position
 var want=13. if u.kind=="rocketeer" else 8.5
 var mates=[]
 var site=g.hostiles.sites[y.key]
 for other in site.units: if other!=u and other.hp>0 and other.beat and other.beat.aside!=Vector3.INF: mates.append(other.beat.aside)
 var best=me
 var high=-INF
 for i in 9:
  var at=cell(y,me+Vector3(random.randf_range(-9.,9.),0.,random.randf_range(-9.,9.))) if i>0 else cell(y,me)
  if y.grid.is_point_solid(at): continue
  var q=world(g,y,at.x,at.y)
  var score=-absf(apart(q,foe)-want)*.14-apart(q,me)*.05
  if g.impacts.solids.cast(q+Vector3.UP*1.15,foe)>.97: score+=1.4
  if g.impacts.solids.cast(q+Vector3.UP*.45,foe)<.97: score+=.5
  for m in mates: if apart(m,q)<2.2: score-=1.2
  if score>high:
   high=score
   best=q
 b.aside=best
 if apart(best,me)>1.: b.path=route(y,me,best)

# Help comes running down the road, from the side the pilot is not on.
func reinforce(g,site):
 var y=yard_of(site.rank)
 if y.road.size()<4: return
 var foe:Vector3=g.player.position
 var back=apart(foe,y.road[0])>=apart(foe,y.road[-1])
 var line=y.road.slice(0,y.near_gate+1) if back else y.road.slice(y.near_gate)
 if not back: line.reverse()
 if line.size()<3: return
 for i in 3:
  var stops=y.plan.rounds[(i+1)%y.plan.rounds.size()]
  var at=line[mini(i,line.size()-2)]
  var u=hire(g,y,site,post(y.job.level,i+1) if i>0 else "skirmisher",Vector3(at.x,g.walker.floor_at(g,at.x,at.z,g.height(at.x,at.z)+1.),at.z),stops)
  u.beat.path=line.slice(mini(i+1,line.size()-1))
  u.beat.path.append(y.frame*Vector3(-2.,0.,15.-i))
 g.hostiles.say("REINFORCEMENTS   /   CUT THE POWER TO STOP THEM",5.)

func siren_wave() -> AudioStreamWAV:
 var wave=AudioStreamWAV.new()
 var bytes=PackedByteArray()
 var rate=22050
 var count=int(rate*1.2)
 bytes.resize(count*2)
 var turn=0.
 for i in count:
  var t=float(i)/count
  turn+=TAU*(430.+250.*(.5-.5*cos(TAU*t)))/rate
  bytes.encode_s16(i*2,int((sin(turn)+.35*sin(turn*2.)+.2*sin(turn*3.))*9000.))
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate=rate
 wave.data=bytes
 wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
 wave.loop_end=count
 return wave

func sound(g,y:Yard):
 if not y.powered: return
 if y.siren==null:
  y.siren=AudioStreamPlayer3D.new()
  y.siren.stream=howl
  y.siren.unit_size=9.
  y.siren.max_distance=260.
  y.root.add_child(y.siren)
  y.siren.position=y.center+Vector3.UP*5.
 y.siren.volume_db=-8.+g.weapons.effects_db
 y.siren.play()

# Warm light under the floodlights after dark.
func glows(g) -> Array:
 var spots=[]
 for y in yards:
  if not y.powered or apart(g.player.position,y.center)>110.: continue
  for node in y.floods: spots.append(node.transform*Vector3(0.,5.2,4.6))
 return spots

# ---- Words and drawing ----

# The line under the name of the base.
func orders(g,key:int) -> String:
 var y=yard_of(key)
 if done(g,y): return "JOB DONE"
 if y.fuse>0.: return "GET CLEAR   %d s"%ceili(y.fuse)
 if y.goal:
  if y.captives.is_empty(): return "LEAVE THE BASE"
  var in_seat=y.captives.filter(func(c): return c.aboard).size()
  return "LEAVE THE BASE" if in_seat==2 else "LEAD THEM OUT  %d / 2"%in_seat
 match y.job.work:
  "power": return "PLANT CHARGES  %d / 2"%y.gens.filter(func(gen): return gen.charge!=null).size()
  "plans": return "TAKE THE PLANS"
 return "OPEN THE CAGE"

func hidden(key:int) -> bool: return not yard_of(key).seen

# A teal disc with a white ring. The sign inside tells the kind of job.
func symbol(g,p:Vector2,kind:String,s=1.):
 var hud=g.hud
 hud.draw_circle(p,15.*s,INK)
 hud.draw_circle(p,12.6*s,Color("128c80"))
 hud.draw_arc(p,12.*s,0.,TAU,32,Color.WHITE,2.2*s,true)
 match kind:
  "power": hud.draw_colored_polygon(PackedVector2Array([p+Vector2(2.4,-7.6)*s,p+Vector2(-5.,1.4)*s,p+Vector2(-.6,1.4)*s,p+Vector2(-2.4,7.6)*s,p+Vector2(5.,-1.6)*s,p+Vector2(.6,-1.6)*s]),Color.WHITE)
  "plans":
   hud.draw_rect(Rect2(p+Vector2(-4.6,-6.2)*s,Vector2(9.2,12.4)*s),Color.WHITE)
   for k in 3: hud.draw_rect(Rect2(p+Vector2(-2.9,-3.8+k*3.2)*s,Vector2(5.8,1.5)*s),Color("128c80"))
  _:
   hud.draw_circle(p+Vector2(0.,-3.6)*s,2.9*s,Color.WHITE)
   hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-4.8,6.4)*s,p+Vector2(-3.4,.4)*s,p+Vector2(3.4,.4)*s,p+Vector2(4.8,6.4)*s]),Color.WHITE)

func flight_hud(g,radar:Vector2):
 if not g.sortie_complete or g.trial.index>0: return
 var inside=here(g,16.)
 for i in yards.size():
  var y=yards[i]
  if done(g,y) or (i!=offered and y!=inside): continue
  var way=flat(y.center-g.player.position)
  symbol(g,radar+(way*1.65).limit_length(66.),y.job.work,.62)
  if y==inside or way.length()>900. or not g.world_zones.spotted.has(y.job.id): continue
  var p:Vector2=g.guide_position(y.center+Vector3.UP*4.,Rect2(60.,204.,g.hud.size.x-120.,g.hud.size.y-300.))
  symbol(g,p,y.job.work,.9)
  g.label(p+Vector2(0.,31.),y.job.name.to_upper()+"  "+g.distance_text(way.length()),14,TEAL.lightened(.35),true)
 if inside==null or done(g,inside): return
 draw_targets(g,inside)
 draw_looks(g,inside)
 var middle:Vector2=g.hud.size*.5
 if inside.fuse>0.:
  var hot=fmod(inside.fuse,1.)>.5 or inside.fuse<5.
  g.hud.draw_rect(Rect2(middle.x-120.,110.,240.,38.),Color(.42,.04,.02,.86) if hot else INK)
  g.label(Vector2(middle.x,135.),"GET CLEAR   %d"%ceili(inside.fuse),20,Color.WHITE,true)
 if hold.is_empty(): return
 var box=Rect2(middle+Vector2(-130.,74.),Vector2(260.,40.))
 g.hud.draw_rect(box,INK)
 g.label(box.get_center()+Vector2(0.,1.),hold.what,16,TEAL.lightened(.3),true)
 g.hud.draw_rect(Rect2(box.position+Vector2(0.,34.),Vector2(box.size.x*hold.time/SECONDS[hold.what],6.)),TEAL)

# Small diamonds on what is left to do, and on prisoners who fell behind.
func draw_targets(g,y:Yard):
 var spots=[]
 for item in tasks(y): spots.append([item.spot+Vector3.UP*.7,TEAL if item.what!="CUT POWER" else Color(1.,1.,1.,.55)])
 for c in y.captives: if c.free and not c.aboard and apart(c.node.position,g.player.position)>5.: spots.append([c.node.position+Vector3.UP*2.,Color("ffb45e")])
 var w:float=g.hud.size.x
 for s in spots:
  var p:Vector2=g.guide_position(s[0],Rect2(60.,168.,w-120.,g.hud.size.y-250.))
  g.hud.draw_colored_polygon(g.atlas.polygon(p,9.5,4,0.),INK)
  g.hud.draw_colored_polygon(g.atlas.polygon(p,6.5,4,0.),s[1])

# An arc on the side of each guard who has noticed something. It fills as they grow sure.
func draw_looks(g,y:Yard):
 var site=g.hostiles.sites.get(y.key)
 if site==null or site.alert: return
 var right:Vector3=g.cam.global_basis.x.slide(Vector3.UP).normalized()
 var ahead=Vector3.UP.cross(right)
 for u in site.units:
  if u.hp<=0 or u.beat==null or u.beat.mind<.04: continue
  var to:Vector3=u.node.position-g.player.position
  var at=Vector2(to.dot(right),-to.dot(ahead)).angle()
  var m:float=clampf(u.beat.mind,0.,1.)
  var tint=Color.WHITE if m<.34 else (Color("ffbf4d") if m<SURE else g.RED)
  var c:Vector2=g.hud.size*.5
  g.hud.draw_arc(c,172.,at-.24,at+.24,18,Color(0.,.04,.05,.62),13.,true)
  g.hud.draw_arc(c,172.,at-.21*m,at+.21*m,18,tint,7.,true)
