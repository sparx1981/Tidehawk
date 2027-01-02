extends "res://ops/op.gd"
# A missile under a lid that no rocket can break. Cut its air and its power from outside.
# That opens the bunker, and starts a clock: two consoles inside stop the launch.
const TIME=150.
const HOLE=[0.,-7.]
const DEN=[-12.5,9.]
const AIR=[[-17.,-15.],[14.5,-16.5],[-21.5,-3.]]
const POWER=[[20.5,-7.],[20.5,1.]]
const DESKS=[[-1.7,-3.3],[1.7,-3.3]]
const INSIDE=[["elite",-4.9,2.6],["gunner",4.9,2.4],["rifleman",-4.8,-1.6],["elite",3.6,-1.4]]
var entry:Door
var lids=[]
var missile:MeshInstance3D
var floor_of=0.
var keys=[]
var due=TIME
var beat=0.
var ground=0.
var glow:OmniLight3D

func furnish(g):
 radius=34.
 clearing(g,Vector2(25.,21.),5.,3.6)
 track(g,[9.,24.])
 fence(g,Vector2(28.,24.),8.,20)
 put(g,"silo_collar",HOLE[0],HOLE[1],0.,7.)
 ground=(root.get_child(-1) as Node3D).position.y
 deck(g,HOLE[0],HOLE[1],10.,10.,ground+1.8)
 for i in 2:
  var lid=part("silo_lid",Vector3(0.,0.,0.),turn+PI*i)
  lid.position=at_height(HOLE[0],ground,HOLE[1])
  lids.append(lid)
 missile=part("silo_missile",at_height(HOLE[0],ground-.5,HOLE[1]),turn)
 missile.visibility_range_end=1400.
 missile.hide()
 var den=put(g,"silo_bunker",DEN[0],DEN[1],0.,5.)
 floor_of=den.position.y+.14
 entry=door("silo_door",at_height(DEN[0],den.position.y,DEN[1]+4.5),turn,Vector3.UP*-2.6)
 for p in DESKS:
  var desk=Sites.piece(root,"console",at_height(DEN[0]+p[0],floor_of,DEN[1]+p[1]),turn)
  keys.append({"node":desk,"spot":desk.transform*Vector3(0.,1.,.62),"safe":false})
 for p in [[-3.,2.6],[3.2,-1.6]]: bulb(at_height(DEN[0]+p[0],floor_of+2.5,DEN[1]+p[1]),1.2,8.)
 glow=bulb(at_height(HOLE[0],ground+2.,HOLE[1]),0.,26.,Color("ffb060"))
 glow.distance_fade_enabled=false
 glow.hide()
 put(g,"bags",3.,19.,.1)
 put(g,"bags",13.5,19.4,-.1)
 put(g,"crates",3.4,10.6,.3)
 put(g,"barrels",15.,7.4,.8)
 put(g,"gunrack",-2.6,17.6,PI)
 put(g,"tent",21.6,9.6,-PI*.5)
 put(g,"floodlight",25.8,21.4,-2.4)
 put(g,"floodlight",-25.8,-21.6,.8)
 put(g,"floodlight",-25.6,20.,2.3)
 flag(g,3.2,21.)
 for p in AIR: guard("vent",p[0],p[1],{"fixed":true})
 for p in POWER: guard("generator",p[0],p[1],{"fixed":true})
 guard("tower",24.6,16.6,{"core":false})
 guard("tower",-24.4,-18.6,{"core":false})
 guard("flak",4.6,-20.4,{"core":false})
 guard("sam",-8.,-20.,{"core":false})
 for p in [["rifleman",4.,14.],["gunner",9.,18.6],["rocketeer",12.,-3.],["skirmisher",-9.,-16.],["elite",-4.6,16.],["rifleman",16.,13.],["comms",18.,10.]]: guard(p[0],p[1],p[2],{"core":false})
 for p in INSIDE: guard(p[0],DEN[0]+p[1],DEN[1]+p[2],{"core":false,"deck":floor_of,"inside":true})

func prepare(g):
 due=TIME
 beat=0.
 for k in keys: k.safe=done(g)
 set_door(g,entry,done(g),true)
 settle_lids(0.)
 missile.hide()
 glow.hide()

func settle_lids(share:float):
 for i in 2: lids[i].position=at_height(HOLE[0]+(-3.6 if i==0 else 3.6)*share,ground,HOLE[1])

func arrive(g): once(g,"silo_in",o.name)

func outside(g) -> Array:
 var s=site(g)
 return [] if s==null else s.units.filter(func(u): return u.kind in ["vent","generator"] and u.hp>0)

func safe() -> int: return keys.filter(func(k): return k.safe).size()

func run(g,dt:float):
 if step==3:
  launch(g,dt)
  return
 if step==0:
  if not outside(g).is_empty(): return
  step=1
  rouse(g)
  set_door(g,entry,true)
  tell(g,"silo_open")
  g.hostiles.say("THE BUNKER IS OPEN, AND THEY START THE LAUNCH   /   GO IN AND STOP IT",7.)
 due-=dt
 if due<45.: once(g,"silo_hurry")
 beat-=dt
 if beat<=0.:
  beat=2. if due>45. else .8
  if gap<90.: g.walker.say(g,"click",-10. if g.walker.active else -18.,.55)
 if due<=0.:
  step=3
  clock=0.
  tell(g,"silo_away")
  g.hostiles.say("IT IS LAUNCHING   /   GET AWAY FROM THE LID",5.)

# The lid slides apart, and there it goes.
func launch(g,dt:float):
 var was=clock
 clock+=dt
 settle_lids(smoothstep(0.,1.,clock/2.4))
 var t=clock-2.5
 if t<0.: return
 if was<2.5:
  missile.show()
  glow.show()
  g.ambience.play(g,"flare",lids[0].position)
  g.blaze.detonate(g,at_height(HOLE[0],ground+1.,HOLE[1]),8.,14)
 var high=ground-1.+3.2*t+5.*t*t
 missile.position=at_height(HOLE[0],high,HOLE[1])
 missile.reset_physics_interpolation()
 var foot=missile.position-Vector3.UP*12.6
 glow.position=Vector3(foot.x,maxf(ground+2.,foot.y),foot.z)
 glow.light_energy=5.+2.*sin(clock*47.)
 if fmod(clock,.05)<dt:
  for i in 3: g.weapons.puff(foot+Vector3(randf_range(-.6,.6),0.,randf_range(-.6,.6)),Vector3(randf_range(-3.,3.),-9.,randf_range(-3.,3.)),Color(7.,3.6,1.,.9),.35,.5,.6,2.)
  for i in 3: g.weapons.puff(Vector3(foot.x,maxf(foot.y,ground+.6),foot.z),Vector3(randf_range(-8.,8.),randf_range(.5,2.),randf_range(-8.,8.)),Color(.78,.76,.72,.75),3.4,.9,1.6,1.6)
 if t>6.5: fail(g,"THE MISSILE IS GONE   /   THEY BRING ANOTHER","silo_lost")

func tasks(_g) -> Array: return keys.filter(func(k): return not k.safe).map(func(k): return {"what":"SHUT IT DOWN","spot":k.spot,"time":2.4,"id":k.spot,"thing":k,"open":true,"reach":1.9}) if step==1 else []

func did(g,item:Dictionary):
 item.thing.safe=true
 g.walker.say(g,"click",-6.,.7)
 if safe()<keys.size():
  tell(g,"silo_one")
  g.hostiles.say("ONE CONSOLE IS OFF   /   ONE TO GO",4.)
  return
 finish(g,"THE LAUNCH IS STOPPED","silo_done")
 if not done(g): item.thing.safe=false

func goal(_g) -> Vector3: return entry.node.position+Vector3.UP*2.5 if step==1 else super(_g)

func dots(g) -> Array:
 if site(g)==null or gap>150.: return []
 if step==0: return outside(g).map(func(u): return [u.node.position+Vector3.UP*3.2,AMBER])
 return keys.filter(func(k): return not k.safe).map(func(k): return [k.spot+Vector3.UP*.8,RED]) if step==1 else []

func bars(g) -> Array: return [["LAUNCH IN  %d:%02d"%[floori(maxf(0.,due)/60.),int(maxf(0.,due))%60],due/TIME,RED if due<45. else AMBER]] if site(g) and step==1 else []

func orders(g) -> String:
 if step==3: return "GET AWAY FROM THE LID"
 return "GO INSIDE ON FOOT AND STOP THE LAUNCH  %d / 2"%safe() if step==1 else "AIR VENTS AND GENERATORS LEFT  %d / %d"%[outside(g).size(),AIR.size()+POWER.size()]
func brief() -> String: return "The lid is rocket-proof. Destroy vents and generators, then stop the launch inside."
