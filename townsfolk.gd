extends Node3D
# The people of the island: villagers, farm hands, fishers, and the traffic on the roads.
# Nobody here can be hurt. They wave at a calm pilot, run from gunfire and stop for you.
const Villagers=preload("res://villagers.gd")
const Foundry=preload("res://foundry.gd")
const Motors=preload("res://motor_pool.gd")
const Swell=preload("res://swell.gd")
const SHARE=[.45,.7,1.,1.25,1.]
const CROWD=9             # Villagers out at once, and the cars below, on HIGH.
const TRAFFIC=5
const SEE=165.
const LOSE=215.
const SPEED=1.15
const DASH=4.9
const MOTOR=6.5           # A frightened fisher's boat, metres a second.
const BIN=64.
const COATS=["pickup","bluetruck","farmtruck","freight"]
const FARMHAND=4
const FISHER=5
const Cast=preload("res://cast.gd")
const Dents=preload("res://dents.gd")
const KINDS=["walker","market","man","woman","farmhand","fisher"]

class Person:
 var node:MeshInstance3D
 var look=0
 var p:Vector3
 var yaw=0.
 var home:Vector3
 var doing="walk"         # walk, rest, work, wave, run, inside
 var street=-1            # The town street they walk, or -1.
 var at=0
 var way=1
 var side=1.
 var left=0.
 var steps=0.
 var stride=0.
 var goal:Vector3
 var greeted=0.
 var waving=false
 var shelter=null
 var aboard=null          # The boat they stand in.
 var steady=0.
 var busy=0.              # How far into a wave or a stroke of the hoe.
 var roam=Vector2(3.,2.5) # How far they wander while they work.

class Car:
 var node:MeshInstance3D
 var dents=Dents.State.new()
 var kind=""
 var size:Dictionary
 var p:Vector3
 var yaw=0.
 var tilt=0.
 var lean=0.
 var speed=0.
 var course=0
 var at=0.
 var way=1
 var lane=1.5
 var steps=0.
 var steer=0.
 var halted=0.
 var honked=0.
 var scared=0.
 var done=false
 var cross=null           # The crossroads it is coming to or driving over.
 var yields=false
 var check=0.
 var bold=0.              # Seconds to edge past a car that blocks the way.
 var threat:Vector3       # Where the last shot or blast was.
 var turned=0.            # Seconds until it may turn round again.
 var driver:MeshInstance3D
 var shock=0.             # Seconds that the driver sits still with both feet on the brake.
 var flee=0.              # Seconds of driving for dear life.
 var fled=0.              # How long this escape has lasted, for the swerves.
 var swing=0.             # Metres beside the lane.
 var dive=0.              # How far the nose dips under the brakes.

# Cars take turns where roads meet.
class Cross:
 var p:Vector3
 var owner=null

class Boat:
 var node:MeshInstance3D
 var p:Vector3
 var yaw=0.
 var turn=0.
 var speed=0.
 var scared=0.
 var threat:Vector3
 var fisher:Person

var people:Array[Person]=[]
var cars:Array[Car]=[]
var boats:Array[Boat]=[]
var places=[]             # Everywhere people live: point, kind and streets.
var live={}               # Places with people out now.
var bins={}               # Road samples in large squares, for traffic.
var meshes={}
var random=RandomNumberGenerator.new()
var focus=Vector3.ZERO
var sweep=0.
var spawn=0.
var upset=0.              # Seconds until the town dares to come out again.
var heard=[]              # The latest gunshots: where, how far they carried and seconds left.
var share=1.
var calls=[]              # Sounds for ambience.gd: kind and point.
var crossings:Array[Cross]=[]
var leads={}              # Course and direction of every road that runs on into another.
const LINE=13.            # Cars wait this far from the middle of a crossroads.

func build(g):
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 random.seed=5150
 var group=Villagers.catalogue()
 meshes=Foundry.supply(group.name,group.sources,group.keys,group.shape)
 chart(g)

func chart(g):
 var courses:Array=g.roads.courses
 for c in courses.size():
  if courses[c][2]<2.5: continue
  var line:PackedVector2Array=courses[c][0]
  for end in [line[0],line[-1]]:
   var p=Vector3(end.x,0.,end.y)
   var known=crossings.filter(func(x): return flat(x.p,p)<16.)
   if known.is_empty():
    var x=Cross.new()
    x.p=p
    crossings.append(x)
  for i in range(3,line.size()-3,10):
   var key=Vector2i((line[i]/BIN).floor())
   if not bins.has(key): bins[key]=[]
   bins[key].append([c,i])
 for c in courses.size():
  if courses[c][2]<2.5 or courses[c][0].size()<12: continue
  for way in [1,-1]: leads[Vector2i(c,way)]=exits(g,c,way)
 # Twice, as a road into a dead end is one too.
 for turn in 2:
  for key in leads: leads[key]=leads[key].filter(func(x): return not leads.get(Vector2i(x[0],x[2]),[]).is_empty() or courses[x[0]][0].size()>200)
 for n in g.full_world.network.towns.size():
  var center:Vector2=g.full_world.network.towns[n].center
  var streets=[]
  for c in courses.size():
   var line:PackedVector2Array=courses[c][0]
   if courses[c][2]>=2.5 and line.size()<40 and line.size()>8 and line[line.size()/2].distance_to(center)<95.: streets.append(c)
  if streets.is_empty(): continue
  places.append({"kind":"town","at":Vector3(center.x,g.height(center.x,center.y),center.y),"streets":streets,"town":n})
 for spot in [[Vector2(-61.5,-37.),"farm",4],[Vector2(-113.,2.),"farm",5],[Vector2(-194.,-86.),"farm",10]]:
  places.append({"kind":spot[1],"at":Vector3(spot[0].x,g.height(spot[0].x,spot[0].y),spot[0].y),"rank":spot[2]})
 for site in g.full_world.beaches.SITES:
  var out:Vector2=site[1]
  if site[3]<.8: continue
  # Waist deep for a fisher on the sand, and deep enough to float a boat.
  for reach in range(0,90,3):
   var q:Vector2=site[0]+out*reach
   if g.height(q.x,q.y)<.55:
    places.append({"kind":"shore","at":Vector3(q.x,g.height(q.x,q.y),q.y),"out":out})
    break

# A few people live at every place of hamlets.gd.
func hamlet(at:Vector3,frame:Transform3D,half:Vector2,folk:int): places.append({"kind":"hamlet","at":at,"frame":frame,"half":half,"folk":folk})

func clear():
 for x in people+cars+boats: x.node.queue_free()
 people.clear()
 cars.clear()
 boats.clear()
 live.clear()
 calls.clear()
 for x in crossings: x.owner=null
 upset=0.

static func flat(a:Vector3,b:Vector3) -> float: return Vector2(a.x-b.x,a.z-b.z).length()

static func heading(d:Vector3) -> float: return atan2(-d.x,-d.z)

static func forward(yaw:float) -> Vector3: return Vector3(-sin(yaw),0.,-cos(yaw))

func cry(kind:String,p:Vector3):
 if calls.size()<4: calls.append([kind,p])

# Most people stay in at night and in heavy rain.
func indoors(g) -> bool: return g.sky.hour<5.6 or g.sky.hour>20.8 or g.sky.rain>.55

func floor_at(g,p:Vector3) -> float:
 var y:float=g.height(p.x,p.z)
 var road:float=g.roads.deck(Vector2(p.x,p.z))
 return road if road>y and road>.05 and road<p.y+2.5 else y

# ---- Who is out ----

func settle(g,n:int):
 var place=places[n]
 live[n]=true
 random.seed=n*97+int(g.sky.hour)
 # Farm hands come back the moment their land is free.
 if place.has("rank") and g.hostiles.contested(place.rank,g):
  live.erase(n)
  return
 match place.kind:
  "town":
   var count=ceili(CROWD*share*(.25 if indoors(g) else 1.))
   for i in count:
    var person=newcomer([0,1,2,3][random.randi()%4])
    person.street=place.streets[random.randi()%place.streets.size()]
    var line:PackedVector2Array=g.roads.courses[person.street][0]
    person.at=random.randi_range(2,line.size()-3)
    person.way=1 if random.randf()<.5 else -1
    person.side=1. if random.randf()<.5 else -1.
    person.p=verge(g,person,person.at)
    person.home=person.p
    person.goal=person.p
    person.left=random.randf_range(4.,20.)
    stand(g,person)
  "farm":
   if indoors(g): return
   for i in ceili(2*share):
    var person=newcomer(FARMHAND if i==0 else 1)
    person.home=place.at+Vector3(random.randf_range(-3.,3.),0.,random.randf_range(-2.5,2.5))
    person.home.y=g.height(person.home.x,person.home.z)
    person.p=person.home
    person.goal=person.home
    person.doing="work"
    person.left=random.randf_range(6.,16.)
    person.yaw=random.randf()*TAU
    stand(g,person)
  "hamlet":
   if indoors(g): return
   for i in ceili(place.folk*minf(share,1.)):
    var person=newcomer([2,1,3,0,2][(n+i)%5])
    person.roam=Vector2(place.half.x*.34,1.6)
    person.home=place.frame*Vector3(random.randf_range(-.5,.5)*place.half.x,0.,random.randf_range(-.1,.35)*place.half.y)
    person.home.y=g.height(person.home.x,person.home.z)
    person.home+=g.impacts.solids.push(person.home+Vector3.UP*.56,.4,0.,.9).slide(Vector3.UP)
    person.p=person.home
    person.goal=person.home
    person.doing="work"
    person.left=random.randf_range(3.,16.)
    person.yaw=random.randf()*TAU
    stand(g,person)
  "shore":
   if indoors(g): return
   var person=newcomer(FISHER)
   person.home=place.at
   person.p=place.at
   person.goal=place.at
   person.doing="work"
   person.left=1e9
   person.yaw=heading(Vector3(place.out.x,0.,place.out.y))
   stand(g,person)
   launch(g,place)

func launch(g,place:Dictionary):
 for reach in range(8,90,4):
  var q:Vector3=place.at+Vector3(place.out.x,0.,place.out.y)*reach+Vector3(place.out.y,0.,-place.out.x)*random.randf_range(14.,26.)
  if g.height(q.x,q.z)>-2.1: continue
  var b=Boat.new()
  b.p=q
  b.yaw=random.randf()*TAU
  b.turn=random.randf_range(-.03,.03)
  b.node=MeshInstance3D.new()
  b.node.mesh=meshes[["boat",Villagers.HULLS[random.randi()%3]]]
  b.node.material_override=g.hostiles.kit.paint
  g.hostiles.kit.settle(b.node,boats.size()*3+1,.35,1.)
  add_child(b.node)
  b.fisher=newcomer(FISHER)
  b.fisher.aboard=b
  b.fisher.doing="work"
  boats.append(b)
  return

func newcomer(look:int) -> Person:
 var person=Person.new()
 person.look=look
 person.node=Cast.person(self,KINDS[look],-1,LOSE)
 person.node.scale=Vector3.ONE*random.randf_range(.95,1.04)
 people.append(person)
 return person

func stream(g):
 share=SHARE[g.preferences.quality()]
 for n in places.size():
  var gap=flat(places[n].at,focus)
  if live.has(n):
   if gap>LOSE+60.: live.erase(n)
  elif gap<SEE: settle(g,n)
 for person in people.duplicate():
  if person.aboard==null and flat(person.home,focus)>LOSE+50.:
   person.node.queue_free()
   people.erase(person)
 for b in boats.duplicate():
  if flat(b.p,focus)>LOSE+50.:
   b.node.queue_free()
   b.fisher.node.queue_free()
   people.erase(b.fisher)
   boats.erase(b)

# ---- Every frame ----

func startle(point:Vector3,reach:float,from=null):
 if flat(point,focus)>LOSE+60.: return
 for person in people:
  if person.doing!="inside" and person.aboard==null and flat(person.p,point)<reach*1.15: flee(person,point)
 for c in cars:
  if flat(c.p,point)<reach:
   scare(c,point if from==null else from)
 for b in boats:
  if flat(b.p,point)<reach:
   b.scared=7.
   b.threat=point
 upset=maxf(upset,16.)

# A gun goes off, or a round lands. The same gun is not heard again for a moment.
func gunfire(point:Vector3,reach:float,from=null):
 for shot in heard:
  if point.distance_squared_to(shot[0])<36. and reach<=shot[1]: return
 if heard.size()>7: heard.pop_front()
 heard.append([point,reach,.3])
 startle(point,reach,from)

# Shot at from the front, a driver stamps on the brake and sits there. Shot at from behind, they race off.
func scare(c:Car,from:Vector3):
 var gap=(from-c.p).slide(Vector3.UP)
 var ahead=gap.length()>1. and gap.normalized().dot(forward(c.yaw))>.1
 c.scared=5.
 c.threat=from
 if ahead:
  if c.shock<=0.:
   if c.speed>5.: cry("skid",c.p)
   c.shock=random.randf_range(3.4,5.2)
  else: c.shock=maxf(c.shock,2.6)     # It goes on, so the head stays down.
  c.flee=0.
 else:
  if c.flee<=0.: c.fled=random.randf()*3.
  c.flee=random.randf_range(8.,11.)
  c.shock=0.

func advance(g,dt:float):
 var eye:Vector3=g.player.position
 if flat(eye,focus)>500.: clear()
 focus=eye
 upset=maxf(0.,upset-dt)
 for shot in heard: shot[2]-=dt
 while not heard.is_empty() and heard[0][2]<=0.: heard.pop_front()
 sweep-=dt
 if sweep<=0.:
  sweep=.5
  stream(g)
 for person in people: live_on(g,person,dt)
 for b in boats: drift(g,b,dt)
 drive_all(g,dt)

# ---- People ----

func verge(g,person:Person,i:int) -> Vector3:
 var course:Array=g.roads.courses[person.street]
 var line:PackedVector2Array=course[0]
 i=clampi(i,0,line.size()-1)
 var dir:Vector2=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
 var q=line[i]+dir.orthogonal()*(course[2]*1.36+.55)*person.side
 return Vector3(q.x,maxf(g.height(q.x,q.y),g.roads.deck(q)),q.y)

func flee(person:Person,from:Vector3):
 # Anybody still on the way keeps going. In the open they run on if it follows them.
 var again=person.doing=="run"
 if again and (person.shelter!=null or flat(person.p,person.goal)>1.): return
 person.doing="run"
 person.left=0. if again else random.randf_range(0.,.3)
 greet(person,false)
 # The closest wall with a door, or simply away.
 person.shelter=null
 var away=(person.p-from).slide(Vector3.UP).normalized()
 if away==Vector3.ZERO: away=Vector3.RIGHT
 person.goal=person.p+away.rotated(Vector3.UP,random.randf_range(-.4,.4))*34.
 if person.street>=0:
  var best=60.
  for lot in get_parent().full_world.network.lots:
   if get_parent().demolition.fallen(Vector2(lot[1],lot[2])): continue
   var middle=Vector3(lot[1],person.p.y,lot[2])
   var gap=flat(middle,person.p)
   if (middle-person.p).dot(away)<0.: gap+=14.
   if gap<best:
    best=gap
    person.shelter=lot
  if person.shelter!=null:
   var lot=person.shelter
   var half=Vector2(lot[3],lot[4])*.5
   var d=Vector2(person.p.x-lot[1],person.p.z-lot[2])
   var edge=d.clamp(-half,half)
   person.goal=Vector3(lot[1]+edge.x,person.p.y,lot[2]+edge.y)

# A house is coming down. Whoever hid inside is already out of the back door.
func evacuate(g,middle:Vector2,reach:float):
 for person in people:
  if person.shelter==null or Vector2(person.shelter[1],person.shelter[2]).distance_to(middle)>reach: continue
  if person.doing=="inside":
   var out=(Vector2(person.p.x,person.p.z)-middle).normalized()*(reach+3.)+middle
   person.p=Vector3(out.x,g.atmosphere.ground_at(out),out.y)
   person.node.show()
  person.doing="walk"
  flee(person,Vector3(middle.x,person.p.y,middle.y))

func greet(person:Person,on:bool):
 if person.waving==on: return
 person.waving=on
 if not on: Cast.perform(person.node,"")

# Something friendly close by that is worth a wave.
func guest(g,person:Person) -> bool:
 if upset>0. or g.hostiles.engaged(): return false
 var gap=person.p.distance_to(g.player.position)
 if g.walker.active: return gap<8.
 if g.rover.active: return gap<14. and g.rover.velocity.length()<9.
 return gap<34. and gap>7. and g.speed.length()<9.

func live_on(g,person:Person,dt:float):
 person.left-=dt
 person.greeted-=dt
 if person.aboard: return
 var pace=0.
 match person.doing:
  "inside":
   if person.left<=0. and upset<=0. and not (indoors(g) and person.steady>.4):
    person.doing="walk" if person.street>=0 else "work"
    person.left=random.randf_range(6.,18.)
    person.node.show()
   return
  "run":
   if person.left<=0.: pace=DASH
   if flat(person.p,person.goal)<.7:
    if person.shelter!=null:
     person.doing="inside"
     person.left=random.randf_range(8.,22.)
     person.node.hide()
     return
    pace=0.
   if upset<=0. and person.shelter==null:
    person.doing="walk" if person.street>=0 else "work"
    person.goal=person.home
  "wave":
   face(person,g.player.position,dt)
   if person.left<=0. or not guest(g,person):
    greet(person,false)
    person.doing="walk" if person.street>=0 else "work"
    person.left=random.randf_range(5.,14.)
  "rest":
   if person.left<=0.:
    person.doing="walk"
    person.left=random.randf_range(9.,26.)
  "work":
   if flat(person.p,person.goal)>.6: pace=SPEED
   elif person.left<=0.:
    person.left=random.randf_range(7.,18.)
    person.goal=person.home+Vector3(random.randf_range(-1.,1.)*person.roam.x,0.,random.randf_range(-1.,1.)*person.roam.y)
  "walk":
   pace=SPEED
   if flat(person.p,person.goal)<.8:
    var size:int=g.roads.courses[person.street][0].size()
    person.at+=person.way
    if person.at<2 or person.at>size-3:
     # At the corner they cross over and come back.
     person.way=-person.way
     person.side=-person.side
     person.at=clampi(person.at,2,size-3)
    person.goal=verge(g,person,person.at)
   if person.left<=0.:
    person.doing="rest"
    person.left=random.randf_range(3.,10.)
    if indoors(g) and person.street>=0: flee(person,person.p+forward(person.yaw))
 if person.doing in ["walk","rest","work"] and person.greeted<=0. and guest(g,person):
  person.doing="wave"
  person.left=random.randf_range(2.6,4.4)
  person.greeted=random.randf_range(18.,40.)
  greet(person,true)
  if random.randf()<.4: cry("hello",person.p)
 # Step out of the way of a car, or of a helicopter coming down.
 var d=(person.p-g.player.position).slide(Vector3.UP)
 if g.rover.active and g.rover.velocity.length()>4. and d.length()<7. and d.dot(g.rover.velocity)>0. or g.flying() and g.impacts.spin>.3 and person.p.distance_to(g.craft.position)<6.5:
  person.p+=d.normalized()*dt*4.
  pace=maxf(pace,.1)
  person.stride=1.
 if pace>0.:
  var to=(person.goal-person.p).slide(Vector3.UP)
  if to.length()>.05:
   face(person,person.goal,dt)
   person.p+=to.normalized()*minf(pace*dt,to.length())
   person.steady-=dt
   if person.steady<=0.:
    person.steady=random.randf_range(.1,.2)
    if person.doing!="run": person.p+=g.impacts.solids.push(person.p+Vector3.UP*.56,.3,0.,.9).slide(Vector3.UP)
 stand(g,person,pace,dt)

func face(person:Person,at:Vector3,dt:float):
 var d=(at-person.p).slide(Vector3.UP)
 if d.length_squared()>.01: person.yaw=rotate_toward(person.yaw,heading(d),dt*5.)

func stand(g,person:Person,pace=0.,dt=0.):
 person.stride=move_toward(person.stride,Cast.stride_at(pace),dt*4.)
 person.steps=fposmod(person.steps+pace*dt*TAU/Cast.carry(Cast.card(person.node),person.stride,pace),TAU)
 if pace>0. or dt==0. or person.stride>0.:
  var y=floor_at(g,person.p)
  person.p.y=y if dt==0. else lerpf(person.p.y,y,1.-exp(-dt*12.))
 person.node.position=person.p
 person.node.rotation.y=person.yaw
 var t:float=g.atmosphere.elapsed+person.home.x
 # Standing, they shift their weight from one leg to the other.
 var cast_up=.06*sin(t*.8)+.25*maxf(0.,sin(t*.37)-.93)*10. if person.look==FISHER and pace<=0. else 0.
 Cast.step(person.node,person.steps,person.stride,cast_up,.5+.5*sin(t*.45) if pace<=0. else 0.)
 person.busy=move_toward(person.busy,1. if person.waving or person.look==FARMHAND and person.doing=="work" and pace<=0. and sin(t*.21)<.7 else 0.,dt*3.)
 if person.waving: Cast.perform(person.node,"wave",t*.62,person.busy)
 elif person.look==FARMHAND: Cast.perform(person.node,"dig",t*.42,person.busy)

# ---- Fishing boats ----

func drift(g,b:Boat,dt:float):
 b.scared=maxf(0.,b.scared-dt)
 if b.scared>0. or b.speed>.05: escape(g,b,dt)
 else: b.yaw+=b.turn*dt
 var f=forward(b.yaw)
 var pose:Array=Swell.ride(g,b.p,f,2.,.7)
 b.node.transform=pose_of(b.p,f,pose)
 var person:Person=b.fisher
 person.node.transform=b.node.transform*Transform3D(Basis(Vector3.UP,.9),Vector3(.1,.16,.55))
 person.p=person.node.position
 var wave:bool=guest(g,person) and person.greeted<=0.
 if wave and not person.waving:
  greet(person,true)
  person.left=4.
 elif person.waving and person.left<=0.:
  greet(person,false)
  person.greeted=25.
 var t:float=g.atmosphere.elapsed+b.p.x
 person.busy=move_toward(person.busy,1. if person.waving else 0.,dt*3.)
 Cast.step(person.node,0.,0.,.06*sin(t*.8),.5+.5*sin(t*.45))
 Cast.perform(person.node,"wave",t*.62,person.busy)

# Away from the shooting under power, along the coast when land is in the way.
func escape(g,b:Boat,dt:float):
 var away=(b.p-b.threat).slide(Vector3.UP).normalized()
 if away==Vector3.ZERO: away=forward(b.yaw)
 var way=Vector3.ZERO
 for turn in [0.,.5,-.5,1.,-1.,1.6,-1.6]:
  var q=away.rotated(Vector3.UP,turn)
  if clear_water(g,b.p,q):
   way=q
   break
 var want=MOTOR if b.scared>0. and way!=Vector3.ZERO else 0.
 if way!=Vector3.ZERO: b.yaw=rotate_toward(b.yaw,heading(way),dt*1.5*clampf(b.speed/3.,.35,1.))
 var f=forward(b.yaw)
 if not clear_water(g,b.p,f,9.): want=minf(want,.8)
 b.speed=move_toward(b.speed,want,dt*(2.6 if want>b.speed else 1.6))
 if g.height(b.p.x+f.x*3.,b.p.z+f.z*3.)>-.9: b.speed=0.
 b.p+=f*b.speed*dt
 if b.speed>2. and random.randf()<dt*9.: g.atmosphere.waves.splash(Vector3(b.p.x,0.,b.p.z)-f*2.2,.10+.02*b.speed)

func clear_water(g,p:Vector3,way:Vector3,far=24.) -> bool:
 for reach in [far*.33,far*.66,far]:
  var q=p+way*reach
  if g.height(q.x,q.z)>-1.3 or g.roads.deck(Vector2(q.x,q.z))>.05: return false
 return true

# ---- Lending a vehicle ----

func hull_of(b:Boat) -> int:
 for i in Villagers.HULLS.size(): if b.node.mesh==meshes[["boat",Villagers.HULLS[i]]]: return i
 return 0

# The fisher goes over the side and swims home. They turn up on the beach again in a while.
func ashore(g,b:Boat):
 var person:Person=b.fisher
 var best=LOSE*9.
 for place in places:
  if place.kind=="shore" and flat(place.at,b.p)<best:
   best=flat(place.at,b.p)
   person.home=place.at
 person.p=person.home
 person.goal=person.home
 person.aboard=null
 person.doing="inside"
 person.left=18.
 person.greeted=30.
 greet(person,false)
 person.node.hide()
 g.atmosphere.waves.splash(b.p+forward(b.yaw).cross(Vector3.UP)*1.4,.3)
 cry("hello",b.p)
 b.node.queue_free()
 boats.erase(b)

# A driver gets out, waves and walks off the road.
func step_down(g,c:Car,keep=false):
 var side=-forward(c.yaw).cross(Vector3.UP)
 var person=newcomer([0,2,4][random.randi()%3])
 person.p=c.p+side*(c.size.wide*.5+.5)
 person.home=c.p+side*(c.size.wide*.5+4.5)
 person.goal=person.home
 person.doing="run"
 person.left=.2
 person.yaw=heading(side)
 stand(g,person)
 cry("hello",person.p)
 if c.cross and c.cross.owner==c: c.cross.owner=null
 if not keep: c.node.queue_free()
 elif c.driver: c.driver.queue_free()
 c.driver=null
 cars.erase(c)

# The first car on the way of a round, and where it goes in.
func along(from:Vector3,to:Vector3) -> Dictionary:
 var best={}
 var least=INF
 for c in cars:
  if c.node==null or Geometry3D.get_closest_point_to_segment(c.p,from,to).distance_squared_to(c.p)>16.: continue
  var into=Transform3D(Basis(Vector3.UP,c.yaw),c.p).affine_inverse()
  var tall:float=2.4 if c.kind=="freight" else 1.5
  var met=AABB(Vector3(-c.size.wide*.5,.15,-c.size.long*.5),Vector3(c.size.wide,tall-.15,c.size.long)).intersects_segment(into*from,into*to)
  if met==null: continue
  var p:Vector3=into.affine_inverse()*met
  if p.distance_squared_to(from)<least:
   least=p.distance_squared_to(from)
   best={"p":p,"car":c}
 return best

static func pose_of(p:Vector3,f:Vector3,pose:Array) -> Transform3D:
 var at=Transform3D(Basis.looking_at(f),Vector3(p.x,pose[0],p.z))
 at.basis=at.basis*Basis.from_euler(Vector3(pose[1],0.,pose[2]))
 return at

# ---- Traffic ----

# Spots for a new car: on a paved road, out of sight and clear of everything.
func arrive(g,near:float):
 for attempt in 8:
  var q=Vector2(focus.x,focus.z)+Vector2.from_angle(random.randf()*TAU)*random.randf_range(near,SEE+10.)
  var bin=bins.get(Vector2i((q/BIN).floor()))
  if bin==null: continue
  var pick=bin[random.randi()%bin.size()]
  var course:Array=g.roads.courses[pick[0]]
  var line:PackedVector2Array=course[0]
  if line.size()<30: continue
  var p=Vector3(line[pick[1]].x,course[1][pick[1]],line[pick[1]].y)
  var gap=flat(p,focus)
  if gap<near or gap>SEE+20. or (gap<SEE*.9 and near>60. and g.cam.is_position_in_frustum(p)): continue
  if cars.any(func(o): return flat(o.p,p)<34.): continue
  if g.hostiles.sites.values().any(func(s): return flat(s.center,p)<s.radius+12. or s.units.any(func(u): return flat(u.node.position,p)<26.)): continue
  var c=Car.new()
  c.kind=COATS[random.randi()%COATS.size()]
  c.size=Motors.SIZES["freight" if c.kind=="freight" else "pickup"]
  c.course=pick[0]
  c.at=pick[1]
  # Drive towards the player, so the road ahead is not empty.
  var dir=(line[pick[1]+1]-line[pick[1]-1]).normalized()
  c.way=1 if dir.dot(Vector2(focus.x-p.x,focus.z-p.z))>0. else -1
  if leads.get(Vector2i(c.course,c.way),[]).is_empty(): c.way=-c.way
  c.lane=course[2]*.56
  c.p=road_point(g,c,c.at)
  c.yaw=heading(Vector3(dir.x,0.,dir.y)*c.way)
  c.speed=7.
  c.steps=random.randf()*9.
  c.node=MeshInstance3D.new()
  var kit=g.hostiles.kit
  c.node.mesh=kit.mesh(c.kind)
  c.driver=kit.seat(c.node,c.kind,["driver_a","driver_b","driver_c","driver_d"].pick_random())
  kit.settle(c.node,cars.size()*3+2,.05,.9)
  c.node.lod_bias=kit.LESS
  add_child(c.node)
  cars.append(c)
  roll(g,c,0.)
  return

# A point in the right-hand lane.
func road_point(g,c:Car,at:float) -> Vector3:
 var course:Array=g.roads.courses[c.course]
 var line:PackedVector2Array=course[0]
 var i=clampi(floori(at),0,line.size()-2)
 var t=clampf(at-i,0.,1.)
 var dir:Vector2=(line[i+1]-line[i]).normalized()*c.way
 var q:Vector2=line[i].lerp(line[i+1],t)+Vector2(-dir.y,dir.x)*(c.lane+c.swing)
 return Vector3(q.x,lerpf(course[1][i],course[1][i+1],t),q.y)

# Everything on the road that a driver has to mind: point and radius.
func hazards(g) -> Array:
 var found=[]
 for ride in g.rides.rides: if ride.loose and flat(ride.node.position,focus)<LOSE: found.append([ride.node.position,1.5,false])
 if g.walker.active: found.append([g.walker.feet,.5,true])
 if g.rover.placed: found.append([g.rover.base,1.5,g.rover.active])
 if g.craft.position.y-maxf(0.,g.height(g.craft.position.x,g.craft.position.z))<2.8: found.append([g.craft.position,2.6,g.flying()])
 for site in g.hostiles.sites.values():
  for u in site.units:
   if u.spec.has("air") or u.spec.has("sea") or flat(u.node.position,focus)>LOSE: continue
   if u.hp>0 or not u.spec.has("foot"): found.append([u.node.position,u.spec.r*.8,false])
 return found

func drive_all(g,dt:float):
 spawn-=dt
 var wanted=ceili(TRAFFIC*share*(.4 if g.sky.hour<5. or g.sky.hour>21.5 else 1.))
 if spawn<=0.:
  spawn=1.3
  if cars.size()<wanted: arrive(g,95.)
 var risks=hazards(g) if not cars.is_empty() else []
 for c in cars.duplicate():
  if flat(c.p,focus)>LOSE or c.done and (flat(c.p,focus)>40. and not g.cam.is_position_in_frustum(c.p)):
   if c.cross and c.cross.owner==c: c.cross.owner=null
   c.node.queue_free()
   cars.erase(c)
  else: roll(g,c,dt,risks)

func roll(g,c:Car,dt:float,risks=[]):
 var course:Array=g.roads.courses[c.course]
 var line:PackedVector2Array=course[0]
 if c.turned>8.: c.at=beside(line,c)
 var i=clampi(floori(c.at),0,line.size()-2)
 var step=maxf(.2,line[i].distance_to(line[i+1]))
 var ahead=road_point(g,c,c.at+c.way*(3.5+c.speed*.44)/step)
 var f=forward(c.yaw)
 # Hold the lane through a bend instead of cutting it.
 var drifted=road_point(g,c,c.at)-c.p
 ahead+=(drifted-f*drifted.dot(f)).limit_length(1.5)*.8
 var bend=wrapf(heading(ahead-c.p)-c.yaw,-PI,PI)
 var want:float=(8.5 if c.kind=="freight" else 11.5)*(.8 if course[2]<2.8 else 1.)*(1.-.62*clampf(absf(bend)*1.7,0.,1.))
 c.scared=maxf(0.,c.scared-dt)
 c.turned=maxf(0.,c.turned-dt)
 var frozen=c.shock>0.
 c.shock=maxf(0.,c.shock-dt)
 c.flee=maxf(0.,c.flee-dt)
 if c.shock>0.: want=0.
 elif frozen:
  # Out of the shock: round and away if there is room, or on past it as fast as they dare.
  var at=c.threat-c.p
  if c.turned<=0. and at.length()<120. and room(g,c): about(c)
  c.flee=7.
 var swerve=0.
 if c.flee>0.:
  c.fled+=dt
  want*=1.75
  # Swerves inside the lane, and wide round whatever is slower.
  swerve=(-.30+.62*sin(c.fled*2.5))*clampf(c.speed/9.,0.,1.)*clampf(course[2]-2.,0.,1.)
  if passing(c,f): swerve=-c.lane*1.9
 c.swing=lerpf(c.swing,swerve,1.-exp(-dt*2.6))
 if c.done: want=0.
 # Brake for whatever is in the lane ahead.
 var side=f.cross(Vector3.UP)
 var nose:float=c.size.long*.5
 var stop=2.2+c.speed*c.speed*.085
 var player=false
 for o in cars:
  if o==c or c.bold>0. and forward(o.yaw).dot(f)<.5 or (c.cross and c.cross.owner==c and o.yields): continue
  var d:Vector3=o.p-c.p
  var along=d.dot(f)-nose-o.size.long*.4
  if d.dot(f)>0. and along<stop+2. and absf(d.dot(side))<(.8 if forward(o.yaw).dot(f)<-.5 else 1.75): want=minf(want,maxf(0.,(along-1.6)*.9))
 if give_way(c,f,dt) and c.flee<=0.: want=0.
 for r in risks:
  var d:Vector3=r[0]-c.p
  if absf(d.y)>3.5: continue
  var along=d.dot(f)-nose-r[1]
  if d.dot(f)>0. and along<stop+3. and absf(d.dot(side))<1.+r[1]:
   want=minf(want,maxf(0.,(along-1.4)*.9))
   player=player or r[2]
 if dt<=0.: c.speed=want
 else:
  var was=c.speed
  c.speed=move_toward(c.speed,want,dt*((6.2 if c.flee>0. else 3.2) if want>c.speed else (15. if c.shock>0. else 11.)))
  c.dive=lerpf(c.dive,clampf((c.speed-was)/dt*.0042,-.058,.03),1.-exp(-dt*9.))
 c.halted=c.halted+dt if c.speed<.3 and not c.done else 0.
 c.bold=5. if c.halted>6. else maxf(0.,c.bold-dt)
 c.honked-=dt
 if player and c.halted>1.6 and c.honked<=0.:
  c.honked=random.randf_range(5.,9.)
  cry("horn",c.p)
 var base:float=c.size.axles[-1]-c.size.axles[0]
 var steer=clampf(atan2(2.*base*sin(bend),3.5+c.speed*.44),-.62,.62)
 c.steer=steer if dt<=0. else lerpf(c.steer,steer,1.-exp(-dt*7.))
 c.yaw=wrapf(c.yaw+c.speed/base*tan(c.steer)*dt,-PI,PI)
 f=forward(c.yaw)
 c.p+=f*c.speed*dt
 c.steps=fposmod(c.steps+c.speed*dt,900.)
 c.at+=c.way*c.speed*dt*clampf(cos(bend),.3,1.)/step
 if not c.done and (c.at<4. and c.way<0 or c.at>line.size()-5. and c.way>0): onward(c)
 side=f.cross(Vector3.UP)
 var front=surface(g,c.p+f*base*.5)
 var back=surface(g,c.p-f*base*.5)
 # A wheel over the edge of a raised road does not drop all the way to the field below.
 var middle=(front+back)*.5
 var right=clampf(surface(g,c.p+side*c.size.track),middle-.16,middle+.16)
 var left=clampf(surface(g,c.p-side*c.size.track),middle-.16,middle+.16)
 var tilt=atan2(front-back,base)
 var lean=atan2(right-left,c.size.track*2.)
 var k=1. if dt<=0. else 1.-exp(-dt*9.)
 c.tilt=lerpf(c.tilt,tilt,k)
 c.lean=lerpf(c.lean,lean,k)
 c.p.y=lerpf(c.p.y,(front+back)*.5,1. if dt<=0. else 1.-exp(-dt*15.))
 c.node.transform=Transform3D(Basis.from_euler(Vector3(c.tilt+c.dive,c.yaw,c.lean)),c.p)
 c.node.set_instance_shader_parameter("motion",Vector4(c.steps,c.steer,c.size.get("front",c.size.track),0.))

# A slower car ahead in this lane, and nobody coming the other way.
func passing(c:Car,f:Vector3) -> bool:
 var side=f.cross(Vector3.UP)
 var slow=false
 for o in cars:
  if o==c: continue
  var d:Vector3=o.p-c.p
  var along=d.dot(f)
  var across=absf(d.dot(side)+c.swing)
  if forward(o.yaw).dot(f)>.5:
   if along>-o.size.long and along<22. and across<2.2 and o.speed<c.speed+2.: slow=true
  elif along>0. and along<60.: return false
 return slow and c.cross==null

# True while another car is on the crossroads ahead.
func give_way(c:Car,f:Vector3,dt:float) -> bool:
 c.check-=dt
 if c.check<=0.:
  c.check=.2
  var best=LINE+16.
  var found=null
  for x in crossings:
   var gap=flat(x.p,c.p)
   if gap<best:
    best=gap
    found=x
  if c.cross and c.cross!=found:
   if c.cross.owner==c: c.cross.owner=null
  c.cross=found
 c.yields=false
 if c.cross==null: return false
 var d:Vector3=(c.cross.p-c.p).slide(Vector3.UP)
 var gap=d.length()
 var coming=d.dot(f)>0.
 if c.cross.owner==c:
  if not coming and gap>LINE-3.: c.cross.owner=null
  return false
 if not coming and gap>5. or gap>LINE+c.speed*.6: return false
 if c.cross.owner==null or not is_instance_valid(c.cross.owner) or not c.cross.owner in cars:
  c.cross.owner=c
  return false
 # Too late to stop: carry on through.
 if gap<LINE-5.: return false
 c.yields=true
 return true

func surface(g,p:Vector3) -> float:
 var road:float=g.roads.deck(Vector2(p.x,p.z))
 return road if road>.05 else g.height(p.x,p.z)

# Roads that start or pass where this one ends: course, sample and direction.
func exits(g,course:int,way:int) -> Array:
 var courses:Array=g.roads.courses
 var line:PackedVector2Array=courses[course][0]
 var here:Vector2=line[0] if way<0 else line[-1]
 var dir:Vector2=(here-(line[5] if way<0 else line[-6])).normalized()
 var options=[]
 for k in courses.size():
  if k==course or courses[k][2]<2.5: continue
  var other:PackedVector2Array=courses[k][0]
  var best=-1
  var gap=12.
  for i in range(0,other.size(),3):
   var d=other[i].distance_to(here)
   if d<gap:
    gap=d
    best=i
  if best<0: continue
  for on in [1,-1]:
   var left=other.size()-best if on>0 else best
   if left<14: continue
   var i=clampi(best+on*4,0,other.size()-1)
   if (other[clampi(i+on*3,0,other.size()-1)]-other[i]).normalized().dot(dir)>-.55: options.append([k,i,on])
 return options

# At the end of a road, turn into another one. Streets that lead nowhere are left alone.
# Is the verge on the left open and level enough to swing round on?
func room(g,c:Car) -> bool:
 if c.cross!=null or c.done: return false
 var f=forward(c.yaw)
 var side=f.cross(Vector3.UP)
 var r:float=(c.size.axles[-1]-c.size.axles[0])/tan(.60)
 for turn in [.6,1.2,1.8,2.4,3.]:
  var q:Vector3=c.p+f*r*sin(turn)-side*r*(1.-cos(turn))
  if g.height(q.x,q.z)<.25 or absf(surface(g,q)-c.p.y)>1.3: return false
  if g.impacts.solids.push(q+Vector3.UP*.6,c.size.wide*.6,0.,.9)!=Vector3.ZERO: return false
  if not g.forest.trees_near(Vector2(q.x,q.z),c.size.wide*.7).is_empty(): return false
  for o in cars: if o!=c and flat(o.p,q)<5.: return false
 return true

# Where along the road a turning car is now.
func beside(line:PackedVector2Array,c:Car) -> float:
 var p=Vector2(c.p.x,c.p.z)
 var best=c.at
 var least=INF
 for i in range(maxi(0,floori(c.at)-7),mini(line.size()-1,floori(c.at)+8)):
  var d=line[i+1]-line[i]
  var t=clampf((p-line[i]).dot(d)/maxf(d.length_squared(),.01),0.,1.)
  var gap=p.distance_squared_to(line[i]+d*t)
  if gap<least:
   least=gap
   best=i+t
 return best

func about(c:Car):
 c.way=-c.way
 c.turned=14.

func onward(c:Car):
 var options=leads.get(Vector2i(c.course,c.way),[])
 # Somebody who runs takes the road that leads away.
 if c.flee>0. and options.size()>1:
  var courses:Array=get_parent().roads.courses
  var away=Vector2(c.p.x-c.threat.x,c.p.z-c.threat.z).normalized()
  var lead=func(o) -> float:
   var line:PackedVector2Array=courses[o[0]][0]
   return (line[clampi(o[1]+o[2]*6,0,line.size()-1)]-line[o[1]]).normalized().dot(away)
  options=options.duplicate()
  options.sort_custom(func(a,b): return lead.call(a)>lead.call(b))
  options=options.slice(0,1)
 if options.is_empty():
  c.done=true
  return
 var pick=options[random.randi()%options.size()]
 c.course=pick[0]
 c.at=pick[1]
 c.way=pick[2]
 c.lane=get_parent().roads.courses[pick[0]][2]*.56

# Circles that stand in for the cars close to a point, for the player to bump into.
func bumpers(p:Vector3,reach:float) -> Array:
 var found=[]
 for c in cars:
  if flat(c.p,p)>reach+5.: continue
  var f=forward(c.yaw)
  var half:float=c.size.long*.5-c.size.wide*.5
  for t in ([-1.,-.34,.34,1.] if half>1.5 else [-1.,0.,1.]): found.append([c.p+f*half*t,c.size.wide*.5])
 return found
