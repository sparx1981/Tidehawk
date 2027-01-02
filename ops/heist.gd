extends "res://ops/op.gd"
# Take something the army misses at once, and bring it home a long way off. The hunt builds up: gun trucks
# behind, then a roadblock ahead, then a helicopter. Nobody may see which door it goes behind.
# The same file does it on a road and at sea. Everything ahead and behind is measured along one line.
const HUNT=6.              # Seconds until the first ones come.
const HOLD={"strongbox":14.,"slipper":15.}
const SWING=12.            # They come close, shoot, and fall back again.
const TOP=27.
const TIRED=22.6           # Boats race for a while, and then the smugglers are faster. Trucks never tire.
const RACE=36.
const SHAKEN=95.           # So far back for a while, and they give up.
const BLOCK=.45            # Shares of the way where each part of the hunt comes.
const MORE=.60
const AIR=.72
const STAY=42.             # Seconds the helicopter can stay.
const NEAR_DOOR=100.       # Nobody this close to the door, or to you, may see it open.
const OPEN=100.
const ALONE=25.
const ROAD=23              # The mountain road, and its ends.
const ENDS=[147,1560]
const SEA=[[2970.,-1020.],[1950.,-330.],[-120.,150.]]
var afloat=false
var home:Vector3           # The base, while center follows the prize.
var far_root:Node3D        # The garage is too far away to be drawn with the base.
var den:Transform3D        # Where the vehicle has to stand, in the garage.
var hatch:Door
var line:PackedVector3Array
var marks:=PackedFloat32Array()
var prize=null             # The thing while it stands at the base.
var mine=0.                # How far along the line it is.
var look=0.
var spare=0.               # Seconds without anybody at its wheel.
var hunters=[]
var blocked=false
var more=false
var copter=null
var flown=0.
var air=false
var astern={}              # Seconds each hunter has been left behind.
var born={}                # When each began to follow.

func lay(g):
 afloat=o.ride=="slipper"
 super(g)
 home=center

func furnish(g):
 if afloat: harbor(g)
 else: camp(g)
 trace_line(g)
 # The other end.
 var base=[root,frame,turn,stage,solid.duplicate(),center]
 far_root=Node3D.new()
 g.operations.add_child(far_root)
 root=far_root
 center=Vector3(o.to[0],g.height(o.to[0],o.to[1]),o.to[1])
 if afloat: turn=atan2(o.to[2],o.to[3])
 else:
  var p:Vector3=line[-1]
  turn=atan2(p.x-center.x,p.z-center.z)
 frame=Transform3D(Basis(Vector3.UP,turn),Vector3(center.x,0.,center.z))
 if afloat: boathouse(g)
 else: garage(g)
 root=base[0]
 frame=base[1]
 turn=base[2]
 stage=base[3]
 center=base[5]

# ---- Places ----

func camp(g):
 radius=30.
 clearing(g,Vector2(17.,13.),5.,3.6)
 track(g,[0.,14.],3.)
 fence(g,Vector2(20.,16.),0.,15)
 put(g,"command",-9.,-10.4,0.,2.6)
 put(g,"guardhouse",-14.,8.,PI*.5,2.4)
 put(g,"tent",14.4,-3.,-PI*.5)
 put(g,"tent",14.4,3.4,-PI*.5)
 put(g,"crates",5.,-9.6,.2)
 put(g,"crates",-4.4,-3.,1.3)
 put(g,"barrels",10.,11.6,.4)
 put(g,"gunrack",-9.6,6.6,PI)
 put(g,"table",8.6,-7.,.5)
 put(g,"bags",-4.6,18.6)
 put(g,"bags",4.6,18.6,.1)
 put(g,"floodlight",17.8,13.6,-2.3)
 put(g,"floodlight",-17.8,-13.6,.85)
 flag(g,-5.,13.)
 guard("tower",16.,11.,{"core":false})
 guard("flak",11.,-12.,{"core":false})
 guard("mast",-16.,-12.,{"core":false})
 for p in [["rifleman",-3.4,5.],["gunner",4.,7.4],["skirmisher",9.,0.],["elite",3.8,-3.],["comms",-9.,-4.4],["rocketeer",-10.,2.],["rifleman",0.,20.]]: guard(p[0],p[1],p[2],{"core":false})

func garage(g):
 var node=put(g,"hideaway",0.,0.,0.,5.)
 bare(g,[[0.,0.],[0.,-4.],[0.,4.]],6.5)
 var way=flat(frame.affine_inverse()*line[-1])
 for i in 8: bare(g,[[lerpf(0.,way.x,i/7.),lerpf(8.,way.y,i/7.)]],3.4)
 var y=node.position.y
 hatch=door("hideaway_door",at_height(0.,y+3.5,5.07),turn,Vector3.ZERO,Vector3(-1.45,0.,0.))
 den=Transform3D(frame.basis,at_height(0.,y+.06,0.))
 for z in [-3.,1.]: bulb(at_height(0.,y+3.2,z),1.,7.)

func harbor(g):
 radius=34.
 Offshore.piece(root,"berth",at_height(0.,0.,0.),turn)
 clearing(g,Vector2(12.,5.),5.,4.)
 bare(g,[[-10.,-24.],[-5.,-24.],[0.,-24.],[5.,-24.],[10.,-24.],[-10.,-30.],[0.,-30.],[10.,-30.]],4.4)
 house(g,"guardhouse",10.,-27.,0.,2.4)
 put(g,"tent",-10.,-28.,0.)
 put(g,"crates",-3.6,-21.,.3)
 put(g,"crates",4.,-29.,1.2)
 put(g,"barrels",5.4,-20.6,.7)
 put(g,"gunrack",-5.6,-27.,0.)
 put(g,"bags",-6.,-18.6,.1)
 put(g,"floodlight",13.,-20.,2.6)
 flag(g,2.8,-22.)
 for p in [["rifleman",-2.6,-24.],["gunner",7.,-23.],["rocketeer",-8.,-22.],["elite",2.4,-26.6],["comms",-6.,-30.]]: guard(p[0],p[1],p[2],{"core":false})
 for p in [["rifleman",.6,-4.],["skirmisher",-3.,9.]]: guard(p[0],p[1],p[2],{"core":false,"deck":1.})
 var ring=[]
 for i in 8:
  var p:Vector3=frame*Vector3(cos(TAU*i/8.)*46.,0.,58.+sin(TAU*i/8.)*26.)
  ring.append([p.x,p.z])
 var loop:PackedVector3Array=g.hostiles.raids.water(g,ring)
 for p in loop: if g.height(p.x,p.z)>-1.: g.operations.unplaced.append(o.id+"/shallow")
 guard("boat",0.,58.,{"core":false,"track":loop,"lane":0.,"loop":true,"at":.3,"pace":3.2})

func boathouse(g):
 Offshore.piece(root,"boat_shed",at_height(0.,0.,0.),turn)
 bare(g,[[0.,-13.],[0.,-17.]],3.)
 hatch=door("shed_gate",at_height(0.,3.4,6.4),turn,Vector3.ZERO,Vector3(-1.45,0.,0.))
 den=Transform3D(frame.basis,at_height(0.,0.,0.))

func trace_line(g):
 if afloat:
  for i in SEA.size()-1:
   var a=Vector3(SEA[i][0],0.,SEA[i][1])
   var b=Vector3(SEA[i+1][0],0.,SEA[i+1][1])
   var n=ceili(a.distance_to(b)/6.)
   for k in n: line.append(a.lerp(b,float(k)/n))
  line.append(Vector3(SEA[-1][0],0.,SEA[-1][1]))
  for p in line: if g.height(p.x,p.z)>-2.: g.operations.unplaced.append(o.id+"/route")
 else:
  var course:Array=g.roads.courses[ROAD]
  for k in range(ENDS[0],ENDS[1]+1): line.append(Vector3(course[0][k].x,course[1][k]+.03,course[0][k].y))
 marks.append(0.)
 for i in range(1,line.size()): marks.append(marks[i-1]+line[i].distance_to(line[i-1]))

func on_line(d:float) -> Vector3:
 var i=clampi(marks.bsearch(d)-1,0,line.size()-2)
 return line[i].lerp(line[i+1],clampf((d-marks[i])/maxf(.01,marks[i+1]-marks[i]),0.,1.))

func show(here:Vector3,far:float):
 root.visible=apart(here,home)<far
 far_root.visible=apart(here,den.origin)<far

# ---- State ----

func prepare(g):
 center=home
 hunters.clear()
 copter=null
 mine=0.
 spare=0.
 flown=0.
 blocked=false
 more=false
 air=false
 astern.clear()
 born.clear()
 var v=g.rover
 # A wreck stays where it burned.
 if not v.active and v.placed and v.kind==o.ride and not v.wrecked: v.remove(g)
 for ride in g.rides.rides.duplicate(): if ride.kind==o.ride and not ride.dead: g.rides.scrap(g,ride)
 prize=null
 set_door(g,hatch,false,true)
 if done(g): g.rides.stand(g,o.ride,parked(),true)
 else: prize=g.rides.stand(g,o.ride,waiting(g))

# Where it waits for its new owner: nose to the gate, or alongside the head of the jetty.
func waiting(g) -> Transform3D:
 if afloat: return Transform3D(Basis(Vector3.UP,turn-PI*.5),at_height(0.,0.,12.4))
 return Transform3D(Basis(Vector3.UP,turn+PI),spot(g,.4,3.))

# In its new home, nose first.
func parked() -> Transform3D: return den

func arrive(g): once(g,"heist_in",o.name)

# The vehicle wherever it is now: place, speed and who has it. Empty once it is lost.
func find(g) -> Dictionary:
 var v=g.rover
 if v.placed and v.kind==o.ride and not v.wrecked and v.hull>0.: return {"p":v.base,"pace":v.velocity.length(),"way":v.velocity.normalized(),"mine":v.active,"yaw":v.yaw}
 for ride in g.rides.rides: if ride.kind==o.ride and not ride.dead: return {"p":ride.node.position,"pace":0.,"way":Vector3.ZERO,"mine":false,"yaw":g.rides.heading(ride.node)}
 return {}

func run(g,dt:float):
 var it=find(g)
 if it.is_empty():
  fail(g,"THE %s IS LOST"%name_of(),"heist_lost")
  return
 var s=site(g)
 if step==0:
  if not it.mine: return
  step=1
  clock=0.
  rouse(g)
  tell(g,"heist_go")
  g.hostiles.say("THEY WILL COME AFTER YOU   /   FOLLOW THE TEAL MARK HOME",7.)
 if step==2:
  settle_in(g,it,dt)
  return
 clock+=dt
 center=it.p
 s.center=it.p
 s.radius=radius
 look-=dt
 if look<=0.:
  look=.15
  mine=along(it.p)
  forget(g,s,it.p)
 spare=spare+dt if not it.mine and apart(g.player.position,it.p)>60. else 0.
 if spare>ALONE:
  fail(g,"THEY TOOK THE %s BACK"%name_of(),"heist_lost")
  return
 hunt(g,s,it,dt)
 arrive_home(g,it)

func name_of() -> String: return "BOAT" if afloat else "TRUCK"

func along(p:Vector3) -> float:
 var best=INF
 var at=0
 for i in line.size():
  var d=line[i].distance_squared_to(p)
  if d<best:
   best=d
   at=i
 return marks[at]

# Those left behind are out of it.
func forget(g,s,here:Vector3):
 for u in s.units.duplicate():
  if u==copter or u in hunters and u.hp>0 and apart(u.node.position,here)<420.: continue
  if apart(u.node.position,here)<270.: continue
  u.node.queue_free()
  s.units.erase(u)
  hunters.erase(u)

func chasing() -> Array: return hunters.filter(func(u): return u.hp>0)

# ---- The hunt ----

func hunt(g,s,it:Dictionary,dt:float):
 var long=marks[-1]
 var share=mine/long
 if clock>HUNT and not said.has("first"):
  said.first=true
  for i in 2: chaser(g,s,mine-64.-i*13.)
 if share>BLOCK-.10 and not blocked:
  blocked=true
  block(g,s,long*BLOCK)
 if blocked and share<BLOCK and share>BLOCK-.10+(60./long): once(g,"heist_block")
 if share>MORE and not more:
  more=true
  for i in 2 if chasing().size()<2 else 1: chaser(g,s,mine-70.-i*13.)
 if share>AIR and not air:
  air=true
  var back=on_line(maxf(0.,mine-120.))
  copter=g.hostiles.recruit(g,s,"scout","",back+Vector3.UP*34.)
  copter.core=false
  tell(g,"heist_air")
 if copter!=null: shadow(g,s,it,dt)
 if not hunters.is_empty() or air: rouse(g)
 var i=-1
 for u in hunters.duplicate():
  i+=1
  if u.hp<=0: continue
  u.carry=it.way*clampf(u.pace*(1. if afloat or not s.alert else 1.35),0.,27.)
  if left_behind(g,u,it,dt): continue
  if afloat: steer(g,s,u,it,i,dt)
  elif u.track.size()>1:
   var want=mine-HOLD[o.ride]-i%3*9.-sway(i)
   # Everybody on a track goes faster once there is an alarm.
   u.pace=clampf((it.pace+(want-u.along)*.55)/(1.35 if s.alert else 1.),.05,TOP)

func sway(i:int) -> float: return (.5-.5*cos(clock*.55+i*2.1))*SWING

func left_behind(g,u,it:Dictionary,dt:float) -> bool:
 if u.has_meta("waits"): return false
 astern[u]=astern.get(u,0.)+dt if apart(u.node.position,it.p)>SHAKEN and clock>25. else 0.
 if astern[u]<7.: return false
 hunters.erase(u)
 u.track.clear()
 u.carry=Vector3.ZERO
 if chasing().is_empty(): g.hostiles.say("YOU HAVE SHAKEN THEM OFF",4.)
 return true

func chaser(g,s,at:float):
 if afloat:
  var back:Vector3=on_line(at) if at>30. else frame*Vector3(0.,0.,70.)
  # Off to one side, so that nobody appears in front of the bow.
  var q=back+Vector3(0.,0.,26.*(1. if hunters.size()%2 else -1.))
  if g.height(q.x,q.z)>-1.6: q=back
  var boat=g.hostiles.recruit(g,s,"runner" if hunters.size()%3==2 else "boat","",q)
  boat.core=false
  boat.node.rotation.y=atan2(q.x-center.x,q.z-center.z)
  hunters.append(boat)
  born[boat]=clock
  return
 var u=g.hostiles.recruit(g,s,"technical","",on_line(maxf(0.,at)))
 u.core=false
 g.hostiles.follow(s,u,{"track":line,"course":900+index,"lane":1.3 if hunters.size()%2 else -1.3,"loop":false},0.)
 u.way=1.
 u.side=u.lane
 u.along=clampf(at,0.,u.length-4.)
 g.hostiles.drive(s,u,0.)
 hunters.append(u)

# Across the whole width, with a gap that only somebody heavy makes.
func block(g,s,at:float):
 var p=on_line(at)
 var way=(on_line(at+4.)-on_line(at-4.)).normalized()
 var side=way.cross(Vector3.UP).normalized()
 if afloat:
  for i in 2:
   var boat=g.hostiles.recruit(g,s,"boat","",p+side*(i*2-1)*17.)
   boat.core=false
   boat.node.rotation.y=atan2(-side.x,-side.z)
   boat.set_meta("waits",true)
   hunters.append(boat)
  return
 for x in [-2.9,2.9]:
  var u=g.hostiles.recruit(g,s,"technical","",on_ground(g,p+side*x))
  u.core=false
  u.node.rotation.y=atan2(-side.x,-side.z)+(PI if x>0. else 0.)
 for q in [["rifleman",-6.4,5.],["gunner",6.4,4.],["rocketeer",-7.,9.],["rifleman",7.4,10.]]:
  var at_p=on_ground(g,p+side*q[1]+way*q[2])
  if g.impacts.solids.push(at_p+Vector3.UP*.9,.4,0.,.8)!=Vector3.ZERO: continue
  g.hostiles.recruit(g,s,q[0],"",at_p).core=false

func on_ground(g,p:Vector3) -> Vector3:
 p.y=maxf(g.height(p.x,p.z),g.roads.surface(Vector2(p.x,p.z),p.y+2.,-INF))
 return p

# Boats steer for a place behind the stern, and around the land.
func steer(g,s,u,it:Dictionary,i:int,dt:float):
 var p:Vector3=u.node.position
 if u.has_meta("waits"):
  if apart(p,it.p)>34. and mine<marks[-1]*BLOCK+20.: return
  u.remove_meta("waits")
  born[u]=clock
 var ahead=Vector3.FORWARD.rotated(Vector3.UP,it.yaw)
 var want:Vector3=it.p-ahead*(HOLD[o.ride]+i%3*7.+sway(i))+ahead.cross(Vector3.UP)*[2.,-2.,3.,-3.][i%4]
 var d:Vector3=(want-p).slide(Vector3.UP)
 # Keep off each other.
 for other in hunters:
  if other==u or other.hp<=0: continue
  var near:Vector3=(p-other.node.position).slide(Vector3.UP)
  if near.length()<9.: d+=near.normalized()*(9.-near.length())*3.
 var yaw=atan2(-d.x,-d.z) if d.length()>3. else it.yaw
 var heading=u.node.rotation.y
 for turn_by in [0.,.5,-.5,1.1,-1.1,1.8,-1.8]:
  var way=Vector3.FORWARD.rotated(Vector3.UP,heading+clampf(angle_difference(heading,yaw),-.6,.6)+turn_by)
  var a=p+way*12.
  var b=p+way*26.
  if g.height(a.x,a.z)<-1.2 and g.height(b.x,b.z)<-1.2:
   if turn_by!=0.: yaw=atan2(-way.x,-way.z)
   break
 u.node.rotation.y=rotate_toward(heading,yaw,dt*1.5)
 var pace=clampf(it.pace+(d.length()-4.)*.5,0.,TOP+2. if clock-born.get(u,0.)<RACE else TIRED) if d.dot(ahead)>-6. or d.length()>40. else it.pace*.5
 u.pace=move_toward(u.pace,pace,dt*9.)
 var q:Vector3=p+Vector3.FORWARD.rotated(Vector3.UP,u.node.rotation.y)*u.pace*dt
 if g.height(q.x,q.z)>-.9:
  u.pace=0.
  return
 u.node.position=q
 g.hostiles.float_boat(g,u,dt)

# The helicopter keeps up for a while, and then it has to go home.
func shadow(g,s,it:Dictionary,dt:float):
 if not is_instance_valid(copter.node) or not copter in s.units:
  copter=null
  return
 if copter.hp<=0: return
 flown+=dt
 var d:Vector3=(it.p-copter.node.position).slide(Vector3.UP)
 if flown>STAY:
  if not copter.off:
   copter.off=true
   g.hostiles.say("THE HELICOPTER TURNS BACK FOR FUEL",4.)
  return
 # It flies its circles around the vehicle, and moves along with it.
 # At speed most of its rounds fall behind, and a bend makes it worse.
 copter.node.position+=it.way*it.pace*dt
 copter.carry=it.way*it.pace*.7
 if d.length()>26.: copter.node.position+=d.normalized()*minf(dt*9.,d.length()-26.)

# ---- Home ----

func watchers() -> Array: return chasing().filter(func(u): return minf(apart(u.node.position,den.origin),apart(u.node.position,center))<NEAR_DOOR)+([copter] if copter!=null and copter.hp>0 and not copter.off else [])

func arrive_home(g,it:Dictionary):
 var far=apart(it.p,den.origin)
 if far<320.: once(g,"heist_near")
 if far>OPEN:
  if hatch.open and far>OPEN+25.: set_door(g,hatch,false)
  return
 if not watchers().is_empty() and far>14.:
  if hatch.open: set_door(g,hatch,false)
  once(g,"heist_lose")
  return
 if not hatch.open:
  set_door(g,hatch,true)
  g.hostiles.say("THE DOOR IS OPEN   /   DRIVE IN AND STOP",5.)
 var q:Vector3=den.affine_inverse()*it.p
 if absf(q.x)<1.8 and q.z>-2.6 and q.z<2.1 and it.pace<1.2:
  step=2
  clock=0.
  set_door(g,hatch,false)
  g.walker.say(g,"step",-8.,.5)

# The door comes down, and it is quiet.
func settle_in(g,it:Dictionary,dt:float):
 clock+=dt
 if clock<1.6: return
 finish(g,"NOBODY SAW IT   /   THE %s IS YOURS NOW"%name_of(),"heist_done")

func after(g):
 var s=site(g)
 if s: for u in s.units.duplicate():
  u.node.queue_free()
  s.units.erase(u)
 hunters.clear()
 copter=null
 step=3
 center=home

# The door opens for its owner.
func idle(g,dt:float):
 if apart(g.player.position,den.origin)>120.: return
 move_doors(dt,.9)
 if not done(g): return
 if step==3:
  # Out again once the news has sunk in.
  clock+=dt
  if clock<4.: return
 var close:bool=apart(g.player.position,den.origin)<(17. if g.rover.active else 11.) and not g.flying()
 if close!=hatch.open: set_door(g,hatch,close)

func rest(g):
 if step==3 and done(g):
  # It stays where the owner leaves it.
  if g.hostiles.sites.has(key): g.hostiles.retire(key)
  step=0
  return
 super(g)

func goal(_g) -> Vector3: return den.origin+Vector3.UP*3. if step>0 else waiting(_g).origin+Vector3.UP*2.5

func dots(g) -> Array:
 if site(g)==null: return []
 if step==0: return [[waiting(g).origin+Vector3.UP*(2.2 if afloat else 3.4),AMBER]] if gap<150. else []
 if step>1: return []
 var list=[]
 if apart(center,den.origin)>130.: list.append([on_line(minf(marks[-1],mine+(170. if afloat else 75.)))+Vector3.UP*2.2,TEAL])
 else: list.append([den*Vector3(0.,2.6,5.2),TEAL if watchers().is_empty() else RED])
 for u in chasing(): if apart(u.node.position,center)<160.: list.append([u.node.position+Vector3.UP*3.,RED])
 return list

func bars(_g) -> Array: return [["WAY HOME",mine/marks[-1],TEAL]] if step==1 else []

func orders(g) -> String:
 if step==0: return "TAKE THE %s"%("SMUGGLERS' BOAT" if afloat else "ARMORED TRUCK")
 if step>1: return "HIDDEN"
 if apart(center,den.origin)<150. and not watchers().is_empty(): return "LOSE THEM BEFORE YOU HIDE   /   MINES HELP"
 return "HIDE IT IN THE %s   /   %d M"%["BOATHOUSE" if afloat else "GARAGE",roundi(maxf(marks[-1]-mine,apart(center,den.origin)))]

func brief() -> String:
 if afloat: return "Take the smugglers' boat, shake off everybody behind you, and hide her at home."
 return "Take the armored truck, drive it home with the army behind you, and hide it."
