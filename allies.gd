extends Node3D
# Our soldiers who hold a place. They stand their ground, shoot at enemies close by, and never die.
const Cast=preload("res://cast.gd")
const REACH=34.
const REST=[1.5,3.2]
const LUCK=.34             # How often a burst does one point of harm.

class Friend:
 var node:MeshInstance3D
 var of=null              # The mission they belong to.
 var home:Vector3
 var clock=0.
 var burst=0
 var raised=0.
 var lift=0.
 var facing=0.

var friends:Array[Friend]=[]

func post(g,of,p:Vector3,kind="soldier") -> Friend:
 var f=Friend.new()
 f.node=Cast.person(self,kind,friends.size()%2)
 f.of=of
 f.home=p
 f.clock=randf_range(.5,2.)
 f.facing=atan2(p.x-of.center.x,p.z-of.center.z)+PI
 f.node.position=p
 f.node.rotation.y=f.facing
 friends.append(f)
 return f

func dismiss(of):
 for f in friends.duplicate():
  if f.of!=of: continue
  f.node.queue_free()
  friends.erase(f)

func clear():
 for f in friends: f.node.queue_free()
 friends.clear()

func advance(g,dt:float):
 for f in friends:
  if f.node.position.distance_squared_to(g.player.position)>32400.:
   f.node.visible=false
   continue
  f.node.visible=true
  f.clock-=dt
  var foe=null
  if Cast.card(f.node).tips.has("ready"): foe=target(g,f)
  var want=f.facing
  if foe:
   var d:Vector3=foe.node.position-f.node.position
   want=atan2(-d.x,-d.z)
   f.lift=lerpf(f.lift,clampf(atan2(d.y+foe.aim-1.3,Vector2(d.x,d.z).length()),-.5,1.1),minf(1.,dt*5.))
  f.node.rotation.y=rotate_toward(f.node.rotation.y,want,dt*4.)
  f.raised=move_toward(f.raised,1. if foe else 0.,dt*3.)
  Cast.step(f.node,0.,0.,f.lift*f.raised,f.raised)
  if foe==null or f.raised<.9 or f.clock>0.: continue
  if f.burst<=0: f.burst=3
  f.burst-=1
  f.clock=.11 if f.burst>0 else randf_range(REST[0],REST[1])
  fire(g,f,foe)

func target(g,f:Friend):
 var best=null
 var short=REACH
 for site in g.hostiles.sites.values():
  if site.center.distance_squared_to(f.node.position)>40000.: continue
  for u in site.units:
   if u.hp<=0 or u.bound or not u.node.visible: continue
   var d=u.node.position.distance_to(f.node.position)
   if d<short:
    short=d
    best=u
 return best

func fire(g,f:Friend,foe):
 var from:Vector3=f.node.transform*Cast.tip(Cast.card(f.node),f.lift)
 var to:Vector3=foe.node.position+Vector3.UP*foe.aim+Vector3(randf_range(-.5,.5),randf_range(-.3,.3),randf_range(-.5,.5))
 g.weapons.tracer(from,to,.05,.8)
 g.weapons.puff(from,from.direction_to(to)*4.,Color(5.,2.6,.7,.8),.06,.20,.2)
 if f.burst==2: g.weapons.sound("cannon",-26.)
 if f.burst>0 or randf()>LUCK or foe.hp<=foe.least: return
 var site=g.hostiles.owner_of(foe)
 if site==null or g.hostiles.guarded(site,foe): return
 foe.hp-=1
 g.weapons.puff(to,Vector3.UP,Color(.8,.7,.5,.6),.3,.1,.5)
 if foe.hp==0: g.hostiles.fell(g,site,foe,true)
