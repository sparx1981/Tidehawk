extends RefCounted
# The two crew in the doorways of the transport helicopter. They only shoot at enemies
# who already know the player is there, so they never spoil a quiet approach. They also
# cover a pilot who has climbed out.
const Armory=preload("res://armory.gd")
const REACH=42.
const PACE=.10
const FORCE=.55
const ARC=1.15           # How far each gun swings to either side, in radians.
const LOW=-1.15
const HIGH=.35
const LOOK=.35           # Seconds between searches.
const BURST=Vector2(.9,.75) # Seconds of fire, then seconds to settle.
const SURE=Vector2(.62,.22) # How often a round hits close by, and at the edge of its reach.
var aims=[null,null]     # What each side is shooting at.
var look=0.
var wait=[0.,.05]
var burst=[0.,.4]        # Where each gunner is between two bursts.
var heard=0.

func reset(): aims=[null,null]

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

# Yaw and pitch from a doorway to a point, measured from straight out of the door.
func bearing(post:Node3D,side:float,at:Vector3) -> Vector2:
 var d:Vector3=(post.get_parent() as Node3D).global_transform.affine_inverse()*at-post.position
 var out=Vector3(side,0.,0.)
 return Vector2(out.signed_angle_to(d.slide(Vector3.UP),Vector3.UP),atan2(d.y,Vector2(d.x,d.z).length()))

func fits(turn:Vector2) -> bool: return absf(turn.x)<ARC and turn.y>LOW and turn.y<HIGH

func advance(g,dt:float):
 if not manned(g):
  reset()
  return
 var body=g.airframe.current()
 look-=dt
 if look<=0.:
  look=LOOK
  var near=targets(g)
  for i in 2:
   var side=[-1.,1.][i]
   var least=INF
   aims[i]=null
   for foe in near:
    var at=point(foe)
    if not fits(bearing(body.gunners[i],side,at)): continue
    var far:float=at.distance_to(g.craft.position)
    if far>=least or g.walker.covered_shot(g,body.gunners[i].global_position,at): continue
    least=far
    aims[i]=foe
 for i in 2:
  var side=[-1.,1.][i]
  var post:Node3D=body.gunners[i]
  var want=Vector2(0.,-.12)
  if alive(aims[i]): want=bearing(post,side,point(aims[i]))
  else: aims[i]=null
  var clear=fits(want)
  want.x=clampf(want.x,-ARC,ARC)
  want.y=clampf(want.y,LOW,HIGH)
  post.rotation.y=rotate_toward(post.rotation.y,-side*PI*.5+want.x,dt*3.6)
  var gun:Node3D=post.get_child(0)
  gun.rotation.x=rotate_toward(gun.rotation.x,want.y,dt*3.)
  wait[i]-=dt
  burst[i]=fmod(burst[i]+dt,BURST.x+BURST.y)
  if aims[i]==null or not clear or wait[i]>0. or burst[i]>BURST.x or absf(angle_difference(post.rotation.y,-side*PI*.5+want.x))>.12: continue
  wait[i]=PACE
  fire(g,gun,aims[i])

func fire(g,gun:Node3D,foe):
 var tip:Vector3=gun.global_transform*Vector3(0.,0.,-.78)
 var end=point(foe)+Vector3(randf_range(-.3,.3),randf_range(-.2,.3),randf_range(-.3,.3))
 var way=tip.direction_to(end)
 g.weapons.flash(tip,1.8,4.5,.04)
 g.weapons.puff(tip+way*.1,way*2.+g.speed,Color(6.,3.4,1.1,.8),.05,.09,.14)
 g.weapons.tracer(tip,end,.034,.65)
 if g.hostiles.clock>heard:
  heard=g.hostiles.clock+.09
  g.walker.say(g,"shot",-17.,1.55)
  g.gunshot(tip,55.)
  g.gunshot(end,16.)
 if randf()<lerpf(SURE.x,SURE.y,clampf(tip.distance_to(end)/REACH,0.,1.)): g.walker.strike(g,foe,end,FORCE,true)
