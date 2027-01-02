extends "res://ops/op.gd"
# The five leaders. Each fights in their own way, and each ends on their knees, waiting to be arrested.
const PICK_UP=2.6          # Seconds beside the raft.
var who:Dictionary
var need=[]                # What has to fall in this phase.
var chief=null             # The leader, once they are on their feet.
var machine=null           # What carries their name on the health bar.
var stand:Vector3          # Where they give up.
var waves=0
var holding=0.
var figure:MeshInstance3D
var raft:MeshInstance3D
var calmed=0.

func lay(g):
 who=Story.LEADERS[o.id]
 super(g)

func furnish(g):
 call("build_"+who.voice,g)

func prepare(_g):
 need=[]
 chief=null
 machine=null
 waves=0
 holding=0.
 calmed=0.
 if figure: figure.queue_free()
 if raft: raft.queue_free()
 figure=null
 raft=null

func arrive(g):
 once(g,who.voice+"_fight")
 g.hostiles.say("%s   /   %s"%[who.name.to_upper(),who.title.to_upper()],6.)
 call("begin_"+who.voice,g)

# A machine with their name on the bar.
func name_it(u,text:String,hp=0):
 u.spec=u.spec.duplicate()
 u.spec.boss=text
 if hp>0:
  u.hp=hp
  u.full=hp
 machine=u
 need.append(u)

func ring(g,rx:float,rz:float,offset=Vector2.ZERO) -> PackedVector3Array:
 var track_of=PackedVector3Array()
 for i in 65: track_of.append(spot(g,offset.x+cos(TAU*i/64.)*rx,offset.y+sin(TAU*i/64.)*rz,.03))
 return track_of

func roll(g,kind:String,track_of:PackedVector3Array,at:float,pace=0.):
 var s=site(g)
 var u=g.hostiles.recruit(g,s,kind,"",track_of[0])
 g.hostiles.follow(s,u,{"track":track_of,"course":700+index,"lane":0.,"loop":true},at)
 u.way=1.
 u.pace=pace
 return u

func fallen(g) -> bool:
 var s=site(g)
 return need.all(func(u): return u.hp<=0 or not u in s.units)

func run(g,dt:float):
 if step==9:
  calmed=minf(1.,calmed+dt*.8)
  if figure: Cast.perform(figure,"surrender",calmed)
  elif chief: Cast.perform(chief.figure,"surrender",calmed)
  if raft: float_raft(g,dt)
  return
 rouse_close(g)
 if machine and machine.hp>0 and machine.hp*2<machine.full: once(g,who.voice+"_low")
 call("run_"+who.voice,g,dt)

func rouse_close(g): if site(g).alert and gap<radius+50.: site(g).calm=0.

# They give up, here.
func yields(g,p:Vector3):
 step=9
 stand=p
 if chief==null:
  figure=Cast.person(root,"chief",who.person)
  figure.position=p
  var d:Vector3=g.player.position-p
  figure.rotation.y=atan2(-d.x,-d.z)
 tell(g,who.voice+"_caught")
 g.hostiles.say("%s GIVES UP   /   %s"%[who.name.to_upper(),"LAND AND MAKE THE ARREST" if raft==null else "STAY CLOSE OVER THE RAFT"],8.)
 for u in site(g).units: if u.hp>0 and u!=chief and not u.spec.has("sea"): u.clock=9.

# The leader in person: a soldier with a name and a health bar, who cannot be killed.
func on_foot(g,x:float,z:float,hp:int):
 chief=g.hostiles.recruit(g,site(g),"chief","",spot(g,x,z))
 Cast.dress(chief.figure,"chief",who.person)
 chief.least=1
 name_it(chief,who.name.to_upper(),hp)
 return chief

func beaten_on_foot(g) -> bool:
 if chief==null or chief.hp>chief.least: return false
 chief.bound=true
 chief.hp=1
 yields(g,chief.node.position)
 return true

func tasks(_g) -> Array: return [{"what":"ARREST","spot":stand+Vector3.UP*.9,"time":2.6,"id":"arrest","reach":2.8}] if step==9 and raft==null else []

func did(g,_item:Dictionary): finish(g,"","boss_done")

func goal(_g) -> Vector3: return stand+Vector3.UP*2.2 if step==9 else super(_g)
func dots(_g) -> Array: return [[stand+Vector3.UP*2.4,TEAL]] if step==9 else []
func bars(_g) -> Array: return [["ON BOARD",holding/PICK_UP,TEAL]] if holding>0. else []
func brief() -> String: return who.about
func title() -> String: return who.name

func orders(g) -> String:
 if step==9: return "HOVER LOW OVER THE RAFT" if raft else "ARREST %s ON FOOT"%who.name.to_upper()
 return call("orders_"+who.voice,g)

# ---- The Harvester: a farm, and a machine that goes round it ----

func build_varga(g):
 radius=40.
 reach=180.
 clearing(g,Vector2(17.,14.),5.,3.6)
 bare(g,range(32).map(func(i): return [cos(TAU*i/32.)*26.,sin(TAU*i/32.)*23.]),2.6)
 track(g,[0.,22.])
 house(g,"barn",-9.,-8.,.3,3.2)
 house(g,"casita",3.,-10.,0.,3.4)
 put(g,"silo",-14.4,-4.,0.,1.2)
 put(g,"silo",-14.,-.6,1.,1.2)
 put(g,"dryshed",11.,-4.,PI*.5,2.)
 put(g,"water_tank",8.6,-11.4)
 put(g,"bale",-4.,3.,.4)
 put(g,"bale",-5.6,4.4,1.5)
 put(g,"tent",11.5,6.,-PI*.5)
 put(g,"crates",5.,-4.6,.2)
 put(g,"barrels",-7.,-2.4,.8)
 flag(g,0.,-4.6)
 for p in [["flak",-12.,8.],["flak",12.6,-10.],["elite",3.,1.],["elite",-3.,-.6],["rocketeer",7.,2.],["gunner",-8.,2.6],["skirmisher",1.,7.],["medic",5.,-1.6]]: guard(p[0],p[1],p[2],{"core":false})

func begin_varga(g):
 var way_round=ring(g,26.,23.)
 name_it(roll(g,"juggernaut",way_round,0.,2.6),"THE HARVESTER")
 for i in 2: roll(g,"technical",way_round,.33+.33*i,4.2)

func run_varga(g,_dt:float):
 if fallen(g): yields(g,near(g,machine.node.position,4.2))

func orders_varga(_g) -> String: return "DESTROY THE HARVESTER"

# Open ground next to a wreck.
func near(g,p:Vector3,far:float) -> Vector3:
 for i in 12:
  var q=p+Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*(far+i*.12)
  if g.height(q.x,q.z)>.8 and g.impacts.solids.push(Vector3(q.x,g.height(q.x,q.z)+.8,q.z),.5,0.,.8)==Vector3.ZERO: return Vector3(q.x,g.height(q.x,q.z),q.z)
 return Vector3(p.x+far,g.height(p.x+far,p.z),p.z)

# ---- The Ferryman: a warship at sea ----

func build_renk(_g):
 center.y=0.
 radius=96.
 reach=260.

func begin_renk(g):
 var s=site(g)
 var course:Dictionary=g.hostiles.ring_track(g,flat(center),[0.,0.,56.,38.,.4])
 if course.is_empty():
  g.operations.unplaced.append(o.id+"/shallow")
  return
 var hull=g.hostiles.recruit(g,s,"frigate","",center)
 g.hostiles.follow(s,hull,course,.1)
 hull.way=1.
 hull.pace=3.
 for gun in [["deckgun",Vector3(0.,1.78,-8.2)],["deckgun",Vector3(0.,1.78,6.4)],["ciws",Vector3(-1.5,4.,.55)],["ciws",Vector3(1.5,4.,.55)]]:
  var u=g.hostiles.recruit(g,s,gun[0],"",gun[1])
  u.host=hull
  g.hostiles.ride(u)
 name_it(hull,"THE FERRYMAN'S SHIP")
 for i in 2:
  var u=g.hostiles.recruit(g,s,"boat","",center)
  g.hostiles.follow(s,u,{"track":course.track,"course":301+i,"lane":[12.,-12.][i],"loop":true},.25+.4*i)
  u.way=1.
  u.side=u.lane
  u.pace=5.

func run_renk(g,_dt:float):
 var s=site(g)
 if machine==null: return
 s.center=machine.node.position
 if not fallen(g): return
 s.center=center
 var p=machine.node.position+machine.node.basis.x*9.
 p.y=0.
 raft=g.hostiles.kit.piece(root,"raft",p)
 yields(g,p+Vector3.UP*.35)

func float_raft(g,dt:float):
 var wave_up:Array=g.hostiles.Swell.ride(g,raft.position,Vector3.FORWARD,1.2,1.)
 raft.position.y=wave_up[0]*.8
 figure.position=raft.position+Vector3.UP*.30
 stand=figure.position
 var seat:Dictionary=g.missions.vehicle(g)
 var low:bool=not g.flying() or g.craft.position.y<9.
 var close:bool=not seat.is_empty() and low and apart(seat.p,raft.position)<8.
 holding=holding+dt if close else maxf(0.,holding-dt)
 if holding>=PICK_UP:
  figure.hide()
  finish(g,"","boss_done")

func orders_renk(g) -> String:
 if machine and g.hostiles.guarded(site(g),machine): return "DESTROY THE SHIP'S GUNS"
 return "SINK THE FERRYMAN'S SHIP"

# ---- The Falconer: a ridge with a landing pad, and a machine in the air ----

func build_krow(g):
 radius=52.
 reach=210.
 clearing(g,Vector2(12.,10.),5.,3.6)
 put(g,"helipad",0.,2.,0.,5.4)
 put(g,"radar",-11.,-7.,.4,1.)
 put(g,"relay",10.,-9.,-.3,2.2)
 put(g,"tent",-11.,3.,PI*.5)
 put(g,"awning",11.,1.,-PI*.5,1.5)
 put(g,"table",11.,1.,-PI*.5)
 put(g,"crates",-6.5,-9.,.3)
 put(g,"barrels",7.6,-4.6,.9)
 put(g,"bags",-4.,11.)
 put(g,"bags",5.,11.)
 flag(g,-7.,-4.6)
 for p in [["sam",13.,8.],["flak",-14.,9.],["radar",-14.,-12.],["elite",-4.,9.],["elite",5.,9.6],["rocketeer",-8.,0.],["spotter",8.,-7.]]: guard(p[0],p[1],p[2],{"core":false})

func begin_krow(g):
 var s=site(g)
 var u=g.hostiles.recruit(g,s,"warden","",center+Vector3.UP*16.)
 name_it(u,"THE FALCON",58)

func run_krow(g,_dt:float):
 var s=site(g)
 if waves==0 and machine.hp*10<machine.full*6:
  waves=1
  for i in 2: g.hostiles.recruit(g,s,"scout","",center+Vector3([-60.,60.][i],22.,30.))
  g.hostiles.say("TWO MORE FROM THE EAST   /   HER FALCONS",4.)
 if fallen(g): yields(g,near(g,spot(g,0.,9.4),1.))

func orders_krow(_g) -> String: return "SHOOT DOWN THE FALCON"

# ---- The Architect: walls, cameras and guards, in person ----

func build_architect(g):
 radius=34.
 reach=170.
 clearing(g,Vector2(20.,16.))
 track(g,[0.,17.])
 fence(g,Vector2(20.,16.),0.,9)
 house(g,"command",0.,-11.,0.,2.7)
 put(g,"relay",-9.,-10.6,.2,2.2)
 put(g,"genbay",9.,-10.6,0.,2.)
 put(g,"dispatch",-15.,-4.,PI*.5,2.2)
 for c in [[-5.,-2.,PI*.5],[5.,-2.,.2],[-10.,5.,.1],[10.,4.,1.4],[0.,6.,0.]]: put(g,"crates",c[0],c[1],c[2])
 for c in [[-7.,9.,.3],[7.,9.,-.3],[0.,1.,0.]]: put(g,"bags",c[0],c[1],c[2])
 for c in [[18.4,14.2,-2.3],[-18.4,-14.2,.85],[18.4,-14.2,2.3]]: put(g,"floodlight",c[0],c[1],c[2])
 flag(g,-4.,-7.6)
 for p in [["bunker",-6.,21.],["tower",16.,11.],["tower",-16.,11.]]: guard(p[0],p[1],p[2],{"core":false,"wave":false})
 for p in [["elite",-3.,3.],["elite",3.,3.4],["elite",-8.,0.],["elite",8.,-3.],["gunner",0.,10.],["rocketeer",-12.,-7.],["comms",12.,-6.]]: guard(p[0],p[1],p[2])

func begin_architect(g): need=site(g).units.filter(func(u): return u.core)

func run_architect(g,_dt:float):
 if waves==0 and fallen(g):
  waves=1
  need.clear()
  tell(g,"architect_out")
  on_foot(g,0.,-6.4,30)
  for p in [[-4.,-5.],[4.,-5.],[-7.,-6.],[7.,-6.]]:
   var u=g.hostiles.recruit(g,site(g),"elite","",spot(g,p[0],p[1]))
   u.goal=spot(g,p[0]*1.4,p[1]+7.)
   u.home=u.goal
  rouse(g)
 elif waves==1: beaten_on_foot(g)

func orders_architect(g) -> String: return "BEAT THE GUARDS   /   %d LEFT"%need.filter(func(u): return u.hp>0).size() if waves==0 else "WEAR THE ARCHITECT DOWN"

# ---- The General: a fortress, his own gunship, and then himself ----

func build_moreno(g):
 radius=54.
 reach=230.
 clearing(g,Vector2(28.,24.),5.,3.8)
 track(g,[0.,26.])
 put(g,"palace",0.,-12.,0.,7.6)
 for x in range(-24,25,6): if absi(x)>0: put(g,"rampart_wall",x,24.)
 for x in range(-24,25,6): put(g,"rampart_wall",x,-26.,PI)
 for z in range(-21,22,6): for s in [-1.,1.]: put(g,"rampart_wall",s*27.,z-1.,s*PI*.5)
 for c in [[-27.,24.],[27.,24.],[-27.,-26.],[27.,-26.]]: put(g,"rampart_tower",c[0],c[1])
 put(g,"rampart_gate",0.,24.)
 for c in [[-8.,4.],[8.,4.],[-8.,12.],[8.,12.]]: put(g,"planter",c[0],c[1])
 for c in [[-4.,16.,.2],[4.,16.,-.2],[-16.,8.,.4],[16.,8.,-.4]]: put(g,"bags",c[0],c[1],c[2])
 for c in [[-20.,14.,.2],[20.,-2.,1.3],[-20.,-12.,.8]]: put(g,"crates",c[0],c[1],c[2])
 for c in [[-24.,21.,2.4],[24.,21.,-2.4],[24.,-22.,-.8]]: put(g,"floodlight",c[0],c[1],c[2])
 flag(g,-12.,2.)
 flag(g,12.,2.)
 for p in [["flak",-22.,4.],["flak",22.,10.],["sam",-20.,20.],["bunker",-9.,30.],["bunker",9.,30.],["tank",16.,16.]]: guard(p[0],p[1],p[2],{"wave":0})
 for p in [["elite",-5.,8.],["elite",5.,8.],["gunner",0.,13.],["rocketeer",-14.,-2.],["rocketeer",14.,0.],["skirmisher",-10.,16.],["medic",0.,5.],["comms",18.,-8.]]: guard(p[0],p[1],p[2],{"core":false})

func begin_moreno(g): need=site(g).units.filter(func(u): return u.core)

func run_moreno(g,_dt:float):
 var s=site(g)
 if waves==0 and fallen(g):
  waves=1
  need.clear()
  tell(g,"moreno_guard")
  name_it(g.hostiles.recruit(g,s,"warden","",spot(g,0.,-40.,26.)),"THE GENERAL'S GUNSHIP",66)
  rouse(g)
  g.hostiles.say("HIS GUNSHIP IS IN THE AIR",5.)
 elif waves==1 and fallen(g):
  waves=2
  need.clear()
  tell(g,"moreno_out")
  on_foot(g,0.,1.6,40)
  for p in [[-5.,1.],[5.,1.],[-3.,3.4],[3.,3.4],[0.,5.]]:
   var u=g.hostiles.recruit(g,s,"elite" if p[0]!=0. else "berserker","",spot(g,p[0],p[1]))
   u.home=spot(g,p[0]*1.8,p[1]+4.)
   u.goal=u.home
  rouse(g)
 elif waves==2: beaten_on_foot(g)

func orders_moreno(_g) -> String:
 return ["BREAK THE DEFENCES   /   %d LEFT"%need.filter(func(u): return u.hp>0).size(),"SHOOT DOWN HIS GUNSHIP","WEAR THE GENERAL DOWN"][waves]
