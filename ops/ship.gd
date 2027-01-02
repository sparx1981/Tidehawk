extends "res://ops/op.gd"
# A freighter full of weapons that does not stop for anybody. Land on her bow while she sails, or climb her side
# from a boat. Take the wheel, clear the deck, and she is ours.
# Everything aboard lives in the axes of the ship. Each step carries the crew, the pilot and the helicopter along.
const Solids=preload("res://solids.gd")
const PACE=3.6
const DECK=Offshore.DECK
const BRIDGE=Offshore.BRIDGE
const CREW=[["rifleman",-1.6,-21.6,DECK],["gunner",1.6,-6.2,DECK],["rocketeer",-3.9,-6.6,DECK],["skirmisher",4.1,-1.,DECK],["rifleman",-4.1,4.,DECK],["elite",-2.2,10.6,DECK],["rifleman",2.4,10.4,DECK],["skirmisher",3.2,25.6,DECK],["elite",4.3,19.4,DECK+3.],["rifleman",-2.,22.,DECK+3.],["gunner",1.6,15.6,BRIDGE+.05],["officer",-1.7,14.4,BRIDGE+.05]]
var hull:Node3D
var raft
var line:PackedVector3Array
var marks:=PackedFloat32Array()
var along=0.
var speed=PACE
var crew=[]
var wheel:Vector3
var stopped=false
var beat=0.

func furnish(g):
 radius=52.
 reach=230.
 stage=0.
 center.y=0.
 var ring=[]
 for i in 10: ring.append([center.x+cos(TAU*i/10.)*210.,center.z+sin(TAU*i/10.)*130.])
 line=g.hostiles.raids.water(g,ring)
 for p in line: if g.height(p.x,p.z)>-6.: g.operations.unplaced.append(o.id+"/shallow")
 marks=PackedFloat32Array([0.])
 for i in range(1,line.size()): marks.append(marks[i-1]+line[i].distance_to(line[i-1]))
 hull=Node3D.new()
 root.add_child(hull)
 loose.append(hull)
 var body=Offshore.piece(hull,"freighter",Vector3.ZERO,0.)
 loose.append(body)
 var helm=Offshore.piece(hull,"ship_wheel",Vector3(0.,BRIDGE+.05,13.25),0.)
 loose.append(helm)
 wheel=Vector3(0.,BRIDGE+1.1,13.75)
 raft=g.impacts.solids.raft(34.)
 for node in [body,helm]: for box in node.mesh.get_meta("blocks") if node.mesh.has_meta("blocks") else []: raft.solids.add(node.transform,box,false)
 for p in [[3.5,Color("ff5a34"),-4.7],[3.5,Color("7df0a0"),4.7]]:
  var lamp=bulb(Vector3.ZERO,.7,7.,p[1])
  lamp.reparent(hull,false)
  lamp.position=Vector3(p[2],DECK+1.6,-4.)
 for z in [-14.,10.5,24.]:
  var lamp=bulb(Vector3.ZERO,1.1,12.)
  lamp.reparent(hull,false)
  lamp.position=Vector3(0.,DECK+5.,z)
 var inner=bulb(Vector3.ZERO,1.1,7.)
 inner.reparent(hull,false)
 inner.position=Vector3(0.,BRIDGE+2.2,14.7)
 deck(g,0.,-1.,10.8,54.,DECK)
 deck(g,0.,.9,5.6,14.,DECK+5.2)
 deck(g,0.,16.6,8.4,9.6,BRIDGE+2.8)
 deck(g,0.,18.6,3.2,2.8,BRIDGE+4.)
 along=marks[-1]*.1
 sail_to(along)
 for p in CREW: guard(p[0],0.,0.,{"at":Vector3(p[1],p[3],p[2])})

# The ship's place at a distance along her course, bow forward.
func pose_at(d:float) -> Transform3D:
 var n=marks[-1]
 var ahead=sample(fposmod(d+9.,n))
 var back=sample(fposmod(d-9.,n))
 var way=ahead-back
 return Transform3D(Basis(Vector3.UP,atan2(-way.x,-way.z)),(ahead+back)*.5)

func sample(d:float) -> Vector3:
 var i=clampi(marks.bsearch(d)-1,0,line.size()-2)
 return line[i].lerp(line[i+1],clampf((d-marks[i])/maxf(.01,marks[i+1]-marks[i]),0.,1.))

func sail_to(d:float):
 var at=pose_at(d)
 hull.transform=at
 frame=at
 turn=at.basis.get_euler().y
 center=at.origin
 Solids.shift(raft,at)

func settle(_g,post:Dictionary): post.pos=Vector3.ZERO

func prepare(g):
 crew.clear()
 speed=0. if done(g) else PACE
 stopped=done(g)
 if done(g): sail_to(marks[-1]*.1)

func hire(g,post:Dictionary):
 post.pos=hull.transform*post.at
 var u=super(g,post)
 u.perch=true
 u.inside=post.at.y>BRIDGE
 crew.append(u)
 return u

func arrive(g):
 site(g).flares=0
 once(g,"ship_in",o.name)

# Near enough to somebody who would notice, she sails.
func idle(g,dt:float):
 if gap>1500. or speed<=0.: return
 var old:Transform3D=hull.transform
 along=fposmod(along+speed*dt,marks[-1])
 sail_to(along)
 var s=site(g)
 if s: s.center=center
 var step_on:Transform3D=hull.transform*old.affine_inverse()
 var swing=angle_difference(old.basis.get_euler().y,hull.transform.basis.get_euler().y)
 for u in crew:
  if not is_instance_valid(u.node): continue
  u.node.position=step_on*u.node.position
  u.node.rotation.y+=swing
  u.home=step_on*u.home
  u.goal=step_on*u.goal
  u.was=step_on*u.was
 carry(g,old,step_on,swing)
 wake_up(g,dt)

func over(p:Vector3,at:Transform3D,wide:float,low:float,high:float) -> bool:
 var q=at.affine_inverse()*p
 return absf(q.x)<wide and q.z>-29. and q.z<28.6 and q.y>low and q.y<high

# The pilot on deck, and the helicopter on it or close above it.
func carry(g,old:Transform3D,step_on:Transform3D,swing:float):
 var w=g.walker
 if w.active and over(w.feet,old,5.6,DECK-.6,BRIDGE+6.):
  w.feet=step_on*w.feet
  w.yaw+=swing
  w.place()
 if over(g.craft.position,old,6.5,DECK,DECK+13.) and (g.flying() or g.impacts.landed):
  g.craft.position=step_on*g.craft.position
  if g.impacts.landed: g.impacts.heading+=swing
  else: g.craft.rotation.y+=swing

func wake_up(g,dt:float):
 if gap>260.: return
 beat-=dt
 if beat>0.: return
 beat=.28
 var ahead=-hull.transform.basis.z
 if speed<1.: return
 for s in [-1.,1.]:
  var p=hull.transform*Vector3(s*2.6,.1,-26.)
  g.weapons.puff(p,hull.transform.basis.x*s*2.2+Vector3.UP*1.1,Color(.86,.93,.95,.5),1.1,.5,.9,2.6)
 g.weapons.puff(hull.transform*Vector3(randf_range(-2.,2.),.1,28.6),-ahead*1.5+Vector3.UP*.8,Color(.88,.94,.96,.5),1.6,.7,1.2,2.)
 g.weapons.puff(hull.transform*Vector3(0.,BRIDGE+4.1,18.6),Vector3.UP*2.4-ahead*1.2,Color(.16,.16,.15,.45),2.6,.6,1.3,1.4)

func run(g,dt:float):
 if step==1 and speed>0.:
  speed=maxf(0.,speed-dt*.45)
  if speed<=0.:
   stopped=true
   tell(g,"ship_stop")
   g.hostiles.say("SHE HAS STOPPED"+("   /   CLEAR THE DECK" if left(g)>0 else ""),5.)
 if stopped and left(g)==0: finish(g,"THE SHIP AND ALL HER WEAPONS ARE OURS","ship_done")

# Up the rope ladders amidships.
func ladder(_g,p:Vector3) -> Vector3:
 var q=hull.transform.affine_inverse()*p
 if absf(q.x)>10.5 or absf(q.z-8.)>7. or q.y>DECK-.4: return Vector3.INF
 return hull.transform*Vector3(signf(q.x)*4.1,DECK,8.)

func tasks(g) -> Array:
 var list=[]
 if step==0: list.append({"what":"TAKE THE WHEEL","spot":hull.transform*wheel,"time":1.2,"id":"wheel","open":true,"reach":2.})
 if g.walker.active and ladder(g,g.walker.feet)!=Vector3.INF: list.append({"what":"CLIMB THE LADDER","spot":g.walker.feet+Vector3.UP*.8,"time":0.,"id":"climb","open":true,"reach":3.})
 return list

func did(g,item:Dictionary):
 if item.id=="climb":
  g.walker.feet=ladder(g,g.walker.feet)
  g.walker.velocity=Vector3.ZERO
  g.walker.grounded=true
  g.walker.swimming=false
  g.walker.place()
  g.walker.reset_physics_interpolation()
  return
 step=1
 rouse(g)
 tell(g,"ship_wheel")
 g.hostiles.say("ENGINES STOP   /   SHE WILL DRIFT TO A HALT",5.)

func after(_g): speed=0.

func goal(_g) -> Vector3: return center+Vector3.UP*(BRIDGE+6.)

func dots(g) -> Array:
 if site(g)==null or gap>130.: return []
 if step==0: return [[hull.transform*(wheel+Vector3.UP*1.),AMBER]]
 return site(g).units.filter(func(u): return u.core and u.hp>0).map(func(u): return [u.node.position+Vector3.UP*2.2,RED])

func orders(g) -> String: return "LAND ON HER WHILE SHE SAILS, AND TAKE THE WHEEL" if step==0 else "CREW LEFT  %d"%left(g)
func brief() -> String: return "This ship never stops. Land on her bow or climb up from a boat, and take her over."
