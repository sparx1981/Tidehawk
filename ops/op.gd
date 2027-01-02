extends RefCounted
# What every mission of the campaign shares: a place with its own axes, things that stand there, guards,
# and how it begins, ends and starts again. Each kind in this folder fills in the rest.
const Story=preload("res://story.gd")
const Camps=preload("res://camps.gd")
const Outposts=preload("res://outposts.gd")
const Landmarks=preload("res://landmarks.gd")
const Roadside=preload("res://roadside.gd")
const Sites=preload("res://sites.gd")
const Offshore=preload("res://offshore.gd")
const Cast=preload("res://cast.gd")
const TEAL=Color("35d6c4")
const AMBER=Color("ffcf5e")
const RED=Color("ff6a55")
const FRIEND=Color("7df0a0")

# Somebody who has to be fetched: soldiers, staff, a commander in cuffs.
class Guest:
 var node:MeshInstance3D
 var home:Vector3
 var act=""
 var aboard=false
 var steps=0.
 var stride=0.
 var clock=0.
 var stuck=0.
 # For those who walk behind the pilot, as in missions.gd.
 var slot=0
 var at=0
 var look=0.
 var free=false
 var aimed=-1              # Which point of the way they head for, and how close they have been.
 var near=INF
 var gate=Vector3.INF      # A doorway to go through first.

var o:Dictionary
var index=0
var key=0
var center:Vector3
var turn=0.
var frame:Transform3D
var radius=30.
var reach=170.             # The guards wake this far out.
var root:Node3D
var road={}                # The closest road: course, i, p, gap.
var solid:Array[Rect2]=[]
var taken:Array[Vector3]=[]
var lanes=[]
var posts=[]
var floods=[]
var flags=[]
var doors=[]
var loose=[]               # Parts that move or come and go. Nobody bumps into them.
var decks=[]               # Tops to fly over and land on: a Rect2 in the axes of this place, and the height.
var stage=NAN              # The height of the floor here, where that is not the ground.
var guests:Array[Guest]=[]
var trail:=PackedVector3Array()    # Where the pilot walked, for those who follow.
var step=0                 # How far along the mission is.
var clock=0.
var wait=0.                # Seconds before it may start again after it went wrong.
var retry=0.
var said={}
var gap=INF                # To the player, from above.

func setup(data:Dictionary,i:int,first:int):
 o=data
 index=i
 key=first+i

static func flat(p:Vector3) -> Vector2: return Vector2(p.x,p.z)

static func apart(a:Vector3,b:Vector3) -> float: return Vector2(a.x-b.x,a.z-b.z).length()

# ---- Building ----

func lay(g):
 var at:Array=o.at if o.has("at") else []
 if at.is_empty():
  var q:Vector2=g.roads.courses[o.road[0]][0][o.road[1]]
  at=[q.x,q.y]
 center=Vector3(at[0],g.height(at[0],at[1]),at[1])
 find_road(g)
 if o.has("turn"): turn=o.turn
 elif o.has("road"): turn=atan2(-road.way.y,road.way.x)   # x runs along the road.
 elif road.gap<400.: turn=atan2(road.p.x-center.x,road.p.y-center.z)
 frame=Transform3D(Basis(Vector3.UP,turn),Vector3(center.x,0.,center.z))
 root=Node3D.new()
 g.operations.add_child(root)
 furnish(g)
 for post in posts: settle(g,post)

# What stands here. Calls put(), guard() and the like.
func furnish(_g): pass

func find_road(g):
 var best=INF
 var middle=flat(center)
 for c in g.roads.courses.size():
  var line:PackedVector2Array=g.roads.courses[c][0]
  for i in range(0,line.size(),2):
   var d=middle.distance_squared_to(line[i])
   if d<best:
    best=d
    road={"course":c,"i":i,"p":line[i],"gap":sqrt(d),"half":g.roads.courses[c][2]}
 var line:PackedVector2Array=g.roads.courses[road.course][0]
 road.way=(line[mini(road.i+4,line.size()-1)]-line[maxi(road.i-4,0)]).normalized()
 for course in g.roads.courses:
  for i in range(0,course[0].size(),2):
   var p:Vector2=course[0][i]
   if middle.distance_squared_to(p)<8100.: lanes.append(Vector3(p.x,course[2]*1.3,p.y))

func spot(g,x:float,z:float,up=0.) -> Vector3:
 var p=frame*Vector3(x,0.,z)
 return Vector3(p.x,(g.height(p.x,p.z) if is_nan(stage) else stage)+up,p.z)

# A place at a given height, for floors above others.
func at_height(x:float,y:float,z:float) -> Vector3: return frame*Vector3(x,0.,z)+Vector3.UP*y

static func library(model:String):
 for other in [Camps,Outposts,Roadside,Sites,Offshore]: if model in other.KEYS: return other
 return Landmarks

# Stands a model on the highest ground under it, so that no floor is buried.
func put(g,model:String,x:float,z:float,yaw=0.,raised=0.,into=null) -> MeshInstance3D:
 var lib=library(model)
 var p=spot(g,x,z)
 if raised>0.:
  for s in [Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,-1)]:
   var q=s*raised
   p.y=maxf(p.y,spot(g,x+q.x,z+q.y).y-.06)
 var node:MeshInstance3D
 if lib.KEYS.has(model): node=lib.piece(into if into else root,model,p-Vector3.UP*.03,turn+yaw)
 else:
  node=g.hostiles.kit.piece(into if into else root,model,p)
  node.rotation.y=turn+yaw
 var box:AABB=Transform3D(Basis(Vector3.UP,turn+yaw),p)*node.mesh.get_aabb()
 solid.append(Rect2(box.position.x,box.position.z,box.size.x,box.size.z))
 if model=="floodlight": floods.append(node)
 if box.size.x>1.2 and is_nan(stage): g.contact.stamp(p,Vector2(minf(box.size.x,9.),minf(box.size.z,9.))*.42,.8,.45)
 return node

# A building with room around it.
func house(g,model:String,x:float,z:float,yaw=0.,half=3.) -> MeshInstance3D:
 var node=put(g,model,x,z,yaw,half)
 bare(g,[[x,z]],half+2.2)
 return node

# Fence panels of 4 m all around, with the gate in front. torn is a gap to crawl through.
func fence(g,half:Vector2,gate=0.,torn=-1):
 var n=0
 for side in [["front",0.],["back",PI],["left",-PI*.5],["right",PI*.5]]:
  var long=side[0] in ["front","back"]
  var span=half.x if long else half.y
  var at=-span+2.
  while at<span:
   if side[0]!="front" or absf(at-gate)>2.1:
    var p={"front":Vector2(at,half.y),"back":Vector2(at,-half.y),"left":Vector2(-half.x,at),"right":Vector2(half.x,at)}[side[0]]
    put(g,"fence_torn" if n==torn else ("fence_b" if n%3==1 else "fence"),p.x,p.y,side[1])
   n+=1
   at+=4.
 put(g,"gate",gate,half.y)

# Worn earth without grass. Trees keep away from it as well.
func bare(g,marks:Array,wide:float): g.meadow.reserve(marks.map(func(m): return flat(frame*Vector3(m[0],0.,m[1]))),wide)

func clearing(g,half:Vector2,step_to=5.,wide=3.6):
 var marks=[]
 var x=-half.x
 while x<=half.x+.1:
  var z=-half.y
  while z<=half.y+.1:
   marks.append([x,z])
   z+=step_to
  x+=step_to
 bare(g,marks,wide)

# The way from here to the road.
func track(g,from:Array,wide=1.9):
 if road.gap>90.: return
 var a=flat(frame*Vector3(from[0],0.,from[1]))
 var n=ceili(a.distance_to(road.p)/2.)
 var marks=[]
 for i in n: marks.append(a.lerp(road.p,float(i)/n))
 g.meadow.reserve(marks,wide)

func flag(g,x:float,z:float,own=false):
 put(g,"flagpole",x,z)
 var node=Camps.piece(root,"flag_own" if own else "flag_foe",spot(g,x,z,6.3),0.)
 flags.append({"node":node,"foot":spot(g,x,z),"own":own})

func hoist(own:bool):
 for f in flags:
  f.own=own
  f.node.mesh=Camps.mesh("flag_own" if own else "flag_foe")

# A flat top. Aircraft stay above it. With ground it counts as land, for fire and for people.
func deck(g,x:float,z:float,wide:float,deep:float,tall:float,ground=false):
 var area=Rect2(x-wide*.5,z-deep*.5,wide,deep)
 if ground: g.atmosphere.isles.append([frame.affine_inverse(),area,tall])
 decks.append([area,tall])

func top_at(p:Vector2) -> float:
 var q=frame.affine_inverse()*Vector3(p.x,0.,p.y)
 var high=-INF
 for d in decks: if d[1]>high and d[0].has_point(Vector2(q.x,q.z)): high=d[1]
 return high

# Something that moves, in the axes of its own parent.
func part(model:String,p:Vector3,yaw=0.,into=null) -> MeshInstance3D:
 var node=library(model).piece(into if into else root,model,p,yaw)
 loose.append(node)
 return node

# Lights a room. It costs nothing from afar.
func bulb(p:Vector3,energy=1.6,reach_to=9.,tone=Color("ffe3b4")) -> OmniLight3D:
 var light=OmniLight3D.new()
 light.light_color=tone
 light.light_energy=energy
 light.omni_range=reach_to
 light.shadow_enabled=false
 light.distance_fade_enabled=true
 light.distance_fade_begin=38.
 light.distance_fade_length=14.
 root.add_child(light)
 light.position=p
 return light

# A door is solid while it is shut. away is how far it moves, and spin how far it turns.
class Door:
 var node:MeshInstance3D
 var home:Transform3D
 var away:Vector3
 var spin:Vector3
 var ids=[]
 var share=0.              # 0 shut, 1 open.
 var open=false

func door(model:String,p:Vector3,yaw:float,away:Vector3,spin=Vector3.ZERO) -> Door:
 var d=Door.new()
 d.node=part(model,p,yaw)
 d.home=d.node.transform
 d.away=away
 d.spin=spin
 doors.append(d)
 return d

func set_door(g,d:Door,open:bool,at_once=false):
 d.open=open
 if at_once:
  d.share=1. if open else 0.
  swing(d)
 if open:
  for id in d.ids: if id>=0: g.impacts.solids.remove(id)
  d.ids.clear()
 elif d.ids.is_empty():
  for box in d.node.mesh.get_meta("blocks"): d.ids.append(g.impacts.solids.add(root.global_transform*d.home,box,false))

func swing(d:Door): d.node.transform=Transform3D(d.home.basis*Basis.from_euler(d.spin*d.share),d.home.origin+d.away*d.share)

func move_doors(dt:float,pace=.5):
 for d in doors:
  var want=1. if d.open else 0.
  if d.share==want: continue
  d.share=move_toward(d.share,want,dt*pace)
  swing(d)

func guard(kind:String,x:float,z:float,more={}): posts.append({"kind":kind,"x":x,"z":z}.merged(more))

func settle(g,post:Dictionary):
 var spec:Dictionary=g.hostiles.KINDS[post.kind]
 var p=spot(g,post.x,post.z)
 if spec.has("air"): p.y+=12.
 elif post.has("up"): p.y+=post.up
 elif post.has("deck"): p.y=post.deck
 elif not post.has("fixed") and not spec.has("sea"):
  var middle=flat(center)
  var found:Vector3=g.hostiles.clear_spot(g,middle,flat(p)-middle,spec.r,solid,lanes,taken,spec.has("foot"),0.)
  if found!=Vector3.INF: p=found
  else: g.operations.unplaced.append("%s/%s"%[o.id,post.kind])
  taken.append(Vector3(p.x,spec.r,p.z))
 post.pos=p
 if not spec.has("foot") and not spec.has("air") and not spec.has("sea") and not post.has("deck"):
  g.contact.stamp(p,Vector2.ONE*spec.r*.8,.5,.55)
  g.meadow.reserve([flat(p)],spec.r+.5)

# A stretch of road as a track for vehicles, in metres either way of a point.
func lane_of(g,course:int,i:int,back:float,ahead:float) -> PackedVector3Array:
 var line:PackedVector2Array=g.roads.courses[course][0]
 var tall=g.roads.courses[course][1]
 var a=i
 var b=i
 var sum=0.
 while a>0 and sum<back:
  sum+=line[a].distance_to(line[a-1])
  a-=1
 sum=0.
 while b<line.size()-1 and sum<ahead:
  sum+=line[b].distance_to(line[b+1])
  b+=1
 var out=PackedVector3Array()
 for k in range(a,b+1): out.append(Vector3(line[k].x,tall[k]+.03,line[k].y))
 return out

# Where a helicopter lands, at places with a pad.
func pad(_g) -> Vector3: return center

# Where somebody climbs up who comes alongside in a boat, or nothing.
func ladder(_g,_p:Vector3) -> Vector3: return Vector3.INF

func show(here:Vector3,far:float): root.visible=apart(here,center)<far

# Parts nobody bumps into.
func soft() -> Array: return flags.map(func(f): return f.node)+loose

# ---- State ----

func done(g) -> bool: return g.world_zones.jobs.has(o.id)

func site(g): return g.hostiles.sites.get(key)

func region_name() -> String: return Story.REGIONS[o.region].name if o.region>=0 else "The island"

func title() -> String: return Story.KINDS[o.kind].title

# Everything as it was before the pilot came.
func dress(g):
 if g.hostiles.sites.has(key): g.hostiles.retire(key)
 step=0
 clock=0.
 said.clear()
 for who in guests: who.node.queue_free()
 guests.clear()
 trail.clear()
 g.operations.dismiss(self)
 prepare(g)

func prepare(_g): pass

func wake(g):
 var s=g.hostiles.raids.gather(g,key,{"name":o.name,"level":o.level},center,radius)
 s.flares=1
 for post in posts: hire(g,post)
 arrive(g)

func arrive(_g): pass

func hire(g,post:Dictionary):
 var s=site(g)
 var u=g.hostiles.recruit(g,s,post.kind,"",post.pos)
 u.core=post.get("core",true)
 u.perch=post.has("up") or post.has("deck") and not post.has("roam")
 u.inside=post.has("inside")
 if post.has("track"):
  g.hostiles.follow(s,u,{"track":post.track,"course":o.get("road",[key])[0]+600,"lane":post.get("lane",1.5),"loop":post.get("loop",false)},post.get("at",.5))
  if post.has("pace"): u.pace=post.pace
 return u

func left(g) -> int:
 var s=site(g)
 return 0 if s==null else s.units.filter(func(u): return u.core and u.hp>0).size()

# The guards fall asleep behind the player. Work half done starts again.
func rest(g): dress(g)

func run(_g,_dt:float): pass

# Runs near the place, awake or not.
func idle(_g,_dt:float): pass

func lost(_g,_u): pass

func tasks(_g) -> Array: return []

func did(_g,_item:Dictionary): pass

# Somebody set fire to something, or a shell came down.
func scorch(_g,_point:Vector3,_radius:float,_heat:float): pass

func screened(_g,_u) -> bool: return false

func calm(_g) -> bool: return false

func orders(g) -> String: return "TARGETS LEFT  %d"%left(g)

func brief() -> String: return ""

func bars(_g) -> Array: return []

func dots(_g) -> Array: return []

func goal(_g) -> Vector3: return center+Vector3.UP*2.

# Where the map draws a search area: middle and reach, or nothing.
func area(_g) -> Array: return []

func tell(g,event:String,name=""): g.radio.tell(event,name)

func once(g,event:String,name=""):
 if said.has(event): return
 said[event]=true
 g.radio.tell(event,name)

# It went wrong. Everything resets, and it can be tried again after a while.
func fail(g,text:String,event="op_failed"):
 g.hostiles.say(text+"   /   YOU CAN TRY AGAIN",7.)
 g.radio.tell(event)
 wait=18.
 dress(g)

func finish(g,line:String,event="op_done"):
 if done(g) or retry>0.: return
 if not g.operations.complete(g,self,line,event):
  retry=4.
  return
 after(g)

func after(_g): pass

# ---- People to fetch ----

func guest(g,kind:String,which:int,p:Vector3,act="") -> Guest:
 var who=Guest.new()
 who.node=Cast.person(root,kind,which)
 who.home=p
 who.act=act
 who.clock=guests.size()*.37
 who.node.position=p
 who.node.rotation.y=turn+guests.size()*1.7
 guests.append(who)
 return who

# Runs to the helicopter or car once it stands still close by, and follows a pilot on foot.
func fetch(g,who:Guest,dt:float,call=34.) -> bool:
 if who.aboard: return true
 who.clock+=dt
 var p:Vector3=who.node.position
 var seat:Dictionary=g.missions.vehicle(g)
 var aim:Vector3=p
 var stop=0.
 if not seat.is_empty():
  if seat.still and apart(p,seat.p)<call and not seat.get("full",false):
   aim=seat.p
   stop=seat.reach
   if apart(p,aim)<stop+.1:
    who.aboard=true
    who.node.hide()
    g.walker.say(g,"step",-12.,.9)
    return true
 elif apart(p,g.walker.feet)<call:
  aim=g.walker.feet
  stop=2.2+guests.find(who)*.9
 var d=apart(p,aim)
 if d<=stop or aim==p:
  rest_pose(g,who,dt)
  return false
 if who.act!="": Cast.perform(who.node,"")
 var way=(aim-p).slide(Vector3.UP).normalized()
 var pace=clampf((d-stop)*1.6,1.4,5.4)
 var q=p+way*minf(d,pace*dt)
 q+=g.impacts.solids.push(q+Vector3.UP*.56,.26,0.,.8).slide(Vector3.UP)
 q.y=g.walker.floor_at(g,q.x,q.z,p.y)
 if q.y<-.6 and p.y>-.6:
  # Nobody jumps into deep water. From the end of a jetty they climb into a boat.
  if not seat.is_empty() and d<stop+4.2:
   who.aboard=true
   who.node.hide()
   g.walker.say(g,"step",-12.,.9)
   return true
  rest_pose(g,who,dt)
  return false
 who.stuck=who.stuck+dt if apart(p,q)<pace*dt*.25 else 0.
 if who.stuck>1.5:
  who.stuck=0.
  q+=way.rotated(Vector3.UP,1.2)*.9
  q.y=g.walker.floor_at(g,q.x,q.z,p.y+.6)
  if q.y<-.6: q=p
 who.node.position=q
 who.node.rotation.y=rotate_toward(who.node.rotation.y,atan2(-way.x,-way.z),dt*9.)
 gait(who,apart(p,q)/maxf(dt,.0001),dt)
 return false

func rest_pose(g,who:Guest,dt:float):
 if who.act!="":
  Cast.perform(who.node,who.act,fposmod(who.clock*.45,1.))
  var d:Vector3=g.player.position-who.node.position
  if who.act=="wave": who.node.rotation.y=rotate_toward(who.node.rotation.y,atan2(-d.x,-d.z),dt*3.)
  return
 gait(who,0.,dt)

func gait(who:Guest,pace:float,dt:float):
 who.stride=move_toward(who.stride,Cast.stride_at(pace),dt*5.)
 who.steps=fposmod(who.steps+pace*dt*TAU/Cast.carry(Cast.card(who.node),who.stride,pace),TAU)
 Cast.step(who.node,who.steps,who.stride,0.,.4)

# Walks behind the pilot, through every door, and gets in where the pilot gets in.
func escort(g,who:Guest,dt:float):
 if who.aboard: return
 if who.gate!=Vector3.INF:
  if walk(g,who,who.gate,dt,2.6): who.gate=Vector3.INF
  return
 g.missions.follow(g,self,who,dt)

# Called once a follower is in.
func seated(_g,who:Guest):
 who.aboard=true
 who.node.hide()

# Keeps the pilot's way as long as somebody may need it.
func trace(g):
 var w=g.walker
 if not w.active or not w.grounded or not trail.is_empty() and trail[-1].distance_to(w.feet)<.8: return
 if trail.size()>1500: return
 trail.append(w.feet)

func untie(who:Guest):
 who.free=true
 who.at=maxi(0,trail.size()-1)
 who.slot=guests.filter(func(other): return other.free).size()-1

# Runs along a few points and is gone at the last. True once that has happened.
func flee(g,who:Guest,path:Array,dt:float,pace=4.8) -> bool:
 if who.aboard: return true
 var p:Vector3=who.node.position
 while who.at<path.size() and apart(p,path[who.at])<.6: who.at+=1
 if who.at>=path.size():
  seated(g,who)
  return true
 walk(g,who,path[who.at],dt,pace)
 return false

# Straight to a point. True once there.
func walk(g,who:Guest,to:Vector3,dt:float,pace:float) -> bool:
 var p:Vector3=who.node.position
 var way:Vector3=(to-p).slide(Vector3.UP)
 if way.length()<.3: return true
 way=way.normalized()
 var q=p+way*pace*dt
 q.y=g.walker.floor_at(g,q.x,q.z,p.y)
 who.node.position=q
 who.node.rotation.y=rotate_toward(who.node.rotation.y,atan2(-way.x,-way.z),dt*9.)
 gait(who,pace,dt)
 return false

func aboard() -> int: return guests.filter(func(who): return who.aboard).size()

# ---- Help for the enemy ----

# Foot soldiers at a distance who walk in. side is an angle in the axes of this place.
func wave(g,kinds:Array,side:float,far:float,near:float) -> Array:
 var s=site(g)
 var came=[]
 for i in kinds.size():
  var from=Vector3.INF
  for attempt in 10:
   var a=side+(i-kinds.size()*.5)*.16+attempt*.21*(1. if attempt%2 else -1.)
   var p=spot(g,sin(a)*(far+attempt%4*3.),cos(a)*(far+attempt%4*3.))
   if p.y>.9 and g.roof_at(flat(p),.6).size.y<=0. and g.impacts.solids.push(p+Vector3.UP*.8,.5,0.,1.)==Vector3.ZERO:
    from=p
    break
  if from==Vector3.INF: continue
  var u=g.hostiles.recruit(g,s,kinds[i],"",from)
  var b=side+(i-kinds.size()*.5)*.34
  u.home=spot(g,sin(b)*near,cos(b)*near)
  u.goal=u.home
  u.phase=9.
  u.core=true
  came.append(u)
 return came

# Vehicles that come along the road and stop short of the middle.
func column(g,kinds:Array,back:bool,far=120.,short=14.) -> Array:
 var line=lane_of(g,road.course,road.i,far if back else -1.,-1. if back else far)
 if line.size()<8: return []
 if not back: line.reverse()
 var came=[]
 var s=site(g)
 for i in kinds.size():
  var u=g.hostiles.recruit(g,s,kinds[i],"",line[0])
  g.hostiles.follow(s,u,{"track":line,"course":900+index,"lane":0.,"loop":false},0.)
  u.way=1.
  u.along=minf(u.length*.5,(kinds.size()-1-i)*9.)
  u.length=maxf(10.,u.length-short-i*9.)
  u.pace=7.
  u.core=true
  g.hostiles.drive(s,u,0.)
  came.append(u)
 return came

# Keeps the fight going while the pilot is close.
func rouse(g):
 var s=site(g)
 if s==null: return
 if not s.alert: g.hostiles.sound_alarm(g,s)
 s.calm=0.
