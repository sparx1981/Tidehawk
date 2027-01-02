extends "res://ops/op.gd"
# An officer who knows a lot. Wear them down or beat their guards and they give up.
# Wait too long after the alarm and they drive off. Talk to them alive, and they mark the map.
const RUN=16.              # Seconds after the alarm until they reach the car.
const PACE=8.5
var chief=null
var car=null
var caught=false
var late=0.
var spot_of:Vector3
var beat=0.

func furnish(g):
 radius=24.
 clearing(g,Vector2(11.,9.))
 track(g,[0.,10.])
 var wet:bool=o.region==1 or o.region==3
 house(g,"joglo" if wet else "casita",0.,-5.6,0.,3.4)
 put(g,"awning",-8.4,0.,PI*.5,1.6)
 put(g,"table",-8.4,0.,PI*.5)
 put(g,"crates",7.4,-3.,.2)
 put(g,"bags",-3.4,6.4)
 put(g,"bags",3.6,6.4)
 put(g,"gunrack",5.2,-1.4,-.4)
 put(g,"water_tank" if not wet else "shrine",8.6,-7.4)
 put(g,"floodlight",-10.4,7.6,2.4)
 flag(g,7.2,5.)
 guard("officer",.6,1.8)
 for p in [["rifleman",-2.6,4.4],["rifleman",2.8,4.6],["skirmisher",-6.4,2.6],["elite",5.6,1.4],["gunner",-4.6,8.6]]: guard(p[0],p[1],p[2],{"core":false})
 if o.level>=8: guard("rocketeer",8.,8.6,{"core":false})

func prepare(_g):
 chief=null
 car=null
 caught=false
 late=0.

func hire(g,post:Dictionary):
 var u=super(g,post)
 if post.kind=="officer":
  chief=u
  u.least=1
  u.frail=true
  Cast.dress(u.figure,"officer",o.region)
 return u

func arrive(g): once(g,"officer_in",o.name)

func guards(g) -> int:
 var s=site(g)
 return 0 if s==null else s.units.filter(func(u): return u.hp>0 and u.spec.has("foot") and u!=chief).size()

func run(g,dt:float):
 var s=site(g)
 if caught:
  if chief.figure: Cast.perform(chief.figure,"surrender",minf(1.,clock))
  clock+=dt*.9
  return
 if car!=null:
  chase(g,dt)
  return
 if chief.hp<=0:
  fail(g,"THE OFFICER IS DEAD AND TELLS US NOTHING","officer_dead")
  return
 if chief.hp<=chief.least or (guards(g)==0 and apart(chief.node.position,g.player.position)<26.):
  give_up(g,chief.node.position)
  return
 if not s.alert: return
 late+=dt
 if late>RUN*.45: once(g,"officer_runs")
 if late<RUN or road.gap>160.: return
 drive_off(g)

func give_up(g,p:Vector3):
 caught=true
 clock=0.
 chief.bound=true
 chief.hp=maxi(1,chief.hp)
 chief.node.position=p
 chief.node.show()
 var d:Vector3=g.player.position-p
 chief.node.rotation=Vector3(0.,atan2(-d.x,-d.z),0.)
 tell(g,"officer_caught")
 g.hostiles.say("THE OFFICER GIVES UP   /   GO AND TALK TO THEM",6.)

func drive_off(g):
 var s=site(g)
 var ahead=randf()<.5
 var line=lane_of(g,road.course,road.i,4. if ahead else 430.,430. if ahead else 4.)
 if line.size()<30: line=lane_of(g,road.course,road.i,430. if ahead else 4.,4. if ahead else 430.)
 if line[0].distance_squared_to(center)>line[-1].distance_squared_to(center): line.reverse()
 car=g.hostiles.recruit(g,s,"pickup","",line[0])
 car.core=true
 g.hostiles.follow(s,car,{"track":line,"course":900+index,"lane":1.6,"loop":false},0.)
 car.way=1.
 car.along=0.
 car.pace=PACE
 g.hostiles.drive(s,car,0.)
 chief.bound=true
 chief.node.hide()
 once(g,"officer_car")
 g.hostiles.say("THE OFFICER IS DRIVING OFF   /   STOP THE CAR",6.)

# The car keeps the alarm up, and the perimeter goes with it.
func chase(g,_dt:float):
 var s=site(g)
 if car.hp<=0 or not car in s.units:
  var p:Vector3=spot_of
  p.y=g.walker.floor_at(g,p.x,p.z,p.y+1.)
  car=null
  give_up(g,p)
  return
 spot_of=car.node.position+car.node.basis.x*3.2
 s.calm=0.
 if car.along>car.length-3.:
  if apart(car.node.position,g.player.position)>120.: fail(g,"THE OFFICER GOT AWAY","officer_gone")
  else: car.along=car.length-3.

func rest(g):
 if car!=null and car.hp>0 and apart(car.node.position,g.player.position)<240.: return
 super(g)

func tasks(_g) -> Array: return [{"what":"QUESTION","spot":chief.node.position+Vector3.UP*.9,"time":3.2,"id":"ask","reach":2.6}] if caught else []

func did(g,_item:Dictionary): finish(g,"","officer_done")

# What the officer knows: the hideout of the region, and something worth finding.
func after(g):
 var words=[]
 for other in Story.OPS:
  if other.kind=="hideout" and other.region==o.region and not g.world_zones.jobs.has(other.id):
   words.append("THE HIDEOUT IN %s"%region_name().trim_prefix("The ").to_upper())
 var find:String=g.salvage.tip(g,center)
 if find!="": words.append("A "+find)
 if not words.is_empty(): g.hostiles.say("THE OFFICER TALKED ABOUT "+" AND ".join(words),9.)

func goal(_g) -> Vector3:
 if car!=null: return car.node.position+Vector3.UP*2.
 return chief.node.position+Vector3.UP*2.2 if caught else super(_g)

func dots(_g) -> Array:
 if car!=null: return [[car.node.position+Vector3.UP*2.4,AMBER]]
 return [[chief.node.position+Vector3.UP*2.3,TEAL if caught else AMBER]] if chief!=null and site(_g) and gap<60. else []

func bars(g) -> Array:
 var s=site(g)
 return [["OFFICER GETS AWAY",late/RUN,AMBER]] if s and s.alert and not caught and car==null and late>RUN*.3 and road.gap<160. else []

func orders(g) -> String:
 if caught: return "TALK TO THE OFFICER ON FOOT"
 return "STOP THE CAR, DO NOT BLOW IT UP" if car!=null else "TAKE THE OFFICER ALIVE   /   GUARDS  %d"%guards(g)
func brief() -> String: return "Take the officer alive, without explosions. They know where things are hidden."
