extends RefCounted
# The crew who shoot from the sides: two gunners in the windows of the transport
# helicopter, or four soldiers on the benches of the Little Bird. They only shoot at
# enemies who already know the player is there, so they never spoil a quiet approach.
# They also cover a pilot who has climbed out.
const Armory=preload("res://armory.gd")
const Cast=preload("res://cast.gd")
# For each kind: seconds between rounds, the damage of one, how far it swings to either
# side and up, seconds of fire and then of settling, and how often a round hits close
# by and at the edge of its reach.
const GUN={"pace":.10,"force":.55,"arc":1.15,"low":-1.15,"high":.35,"burst":Vector2(.9,.75),"sure":Vector2(.62,.22),"loud":-17.,"pitch":1.55}
const RIFLE={"pace":.17,"force":.5,"arc":1.,"low":-.80,"high":.45,"burst":Vector2(.68,.95),"sure":Vector2(.66,.20),"loud":-19.,"pitch":1.25}
const REACH=42.
const LOOK=.35           # Seconds between searches.
const TWIST=.78          # Share of a turn a seated soldier makes from the waist.
var aims=[null,null]     # What each one is shooting at.
var look=0.
var wait=[0.,.05]
var burst=[0.,.4]        # Where each one is between two bursts.
var facing=[]            # How far each soldier has turned and lifted the aim.
var heard=0.

func reset():
 for i in aims.size(): aims[i]=null

func manned(g) -> bool: return Armory.frame(g.world_zones).has("gunners") and g.airframe.flown==Armory.flying(g.world_zones) and g.state=="" and not g.mayday.falling and g.craft.visible

func point(foe) -> Vector3:
 return foe.node.position+Vector3.UP*(.8 if foe is Dictionary else foe.aim)

static func alive(foe) -> bool: return foe!=null and foe.hp>0 and is_instance_valid(foe.node)

# Enemies who are awake, and ships or posts that nothing protects.
func targets(g) -> Array:
 var found=[]
 for site in g.hostiles.sites.values():
  if not site.alert: continue
  for u in site.units: if u.hp>0 and u.node.visible and not g.hostiles.guarded(site,u) and u.node.position.distance_to(g.craft.position)<REACH: found.append(u)
 for gun in g.guns: if gun.hp>0 and gun.node.position.distance_to(g.craft.position)<REACH*.8: found.append(gun)
 return found

# Yaw and pitch from a post to a point, measured from straight out of the side.
func bearing(post:Node3D,side:float,at:Vector3) -> Vector2:
 var d:Vector3=(post.get_parent() as Node3D).global_transform.affine_inverse()*at-post.position
 if post.has_meta("card"): d.y-=Cast.SHOULDERS
 var out=Vector3(side,0.,0.)
 return Vector2(out.signed_angle_to(d.slide(Vector3.UP),Vector3.UP),atan2(d.y,Vector2(d.x,d.z).length()))

func fits(turn:Vector2,arm=GUN) -> bool: return absf(turn.x)<arm.arc and turn.y>arm.low and turn.y<arm.high

func advance(g,dt:float):
 if not manned(g):
  reset()
  return
 var body=g.airframe.current()
 var seated:bool=Armory.manned(g.world_zones)
 var posts:Array[Node3D]=body.squad if seated else body.gunners
 var arm=RIFLE if seated else GUN
 if aims.size()!=posts.size() or facing.size()!=posts.size():
  aims.resize(posts.size())
  reset()
  wait.clear()
  burst.clear()
  facing.clear()
  for i in posts.size():
   wait.append(.05*i)
   burst.append(.4*i)
   facing.append(Vector2(0.,-.3))
 look-=dt
 if look<=0.:
  look=LOOK
  var near=targets(g)
  for i in posts.size():
   var side=signf(posts[i].position.x)
   var least=INF
   aims[i]=null
   for foe in near:
    var at=point(foe)
    if not fits(bearing(posts[i],side,at),arm): continue
    var far:float=at.distance_to(g.craft.position)
    # Two soldiers on a side share out what is about as close.
    if i>0 and is_same(aims[i-1],foe): far+=7.
    if far>=least or g.walker.covered_shot(g,posts[i].global_position,at): continue
    least=far
    aims[i]=foe
 for i in posts.size():
  var post:Node3D=posts[i]
  var side=signf(post.position.x)
  var want=Vector2(0.,-.30 if seated else -.12)
  if alive(aims[i]): want=bearing(post,side,point(aims[i]))
  else: aims[i]=null
  var clear=fits(want,arm)
  want.x=clampf(want.x,-arm.arc,arm.arc)
  want.y=clampf(want.y,arm.low,arm.high)
  var now:Vector2=facing[i]
  now.x=rotate_toward(now.x,want.x,dt*3.6)
  now.y=rotate_toward(now.y,want.y,dt*3.)
  facing[i]=now
  if seated:
   post.rotation.y=-side*PI*.5+now.x*(1.-TWIST)
   Cast.perform(post,"bench_ready",0.,1.,now.x*TWIST)
   Cast.step(post,0.,0.,now.y,1.)
  else:
   post.rotation.y=-side*PI*.5+now.x
   post.get_child(0).rotation.x=now.y
  wait[i]-=dt
  burst[i]=fmod(burst[i]+dt,arm.burst.x+arm.burst.y)
  if aims[i]==null or not clear or wait[i]>0. or burst[i]>arm.burst.x or absf(now.x-want.x)>.12: continue
  wait[i]=arm.pace
  fire(g,muzzle(post,now),aims[i],arm)

func muzzle(post:Node3D,aim:Vector2) -> Vector3:
 if not post.has_meta("card"): return post.get_child(0).global_transform*Vector3(0.,0.,-.78)
 return post.global_transform*Cast.tip(Cast.card(post),aim.y,"bench_ready").rotated(Vector3.UP,aim.x*TWIST)

func fire(g,tip:Vector3,foe,arm:Dictionary):
 var end=point(foe)+Vector3(randf_range(-.3,.3),randf_range(-.2,.3),randf_range(-.3,.3))
 var way=tip.direction_to(end)
 g.weapons.flash(tip,1.8,4.5,.04)
 g.weapons.puff(tip+way*.1,way*2.+g.speed,Color(6.,3.4,1.1,.8),.05,.09,.14)
 g.weapons.tracer(tip,end,.034,.65)
 if g.hostiles.clock>heard:
  heard=g.hostiles.clock+.09
  g.walker.say(g,"shot",arm.loud,arm.pitch)
  g.gunshot(tip,55.)
  g.gunshot(end,16.,tip)
 if randf()<lerpf(arm.sure.x,arm.sure.y,clampf(tip.distance_to(end)/REACH,0.,1.)): g.walker.strike(g,foe,end,arm.force,true)
