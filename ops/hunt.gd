extends "res://ops/op.gd"
# Three teams hide under the trees. From the air nobody can see them, so the pilot lands and goes in on foot.
# A receiver beeps faster close to a team.
const SPOTS=[[-44.,30.],[38.,42.],[6.,-54.]]
const KINDS=[["rifleman","skirmisher","comms"],["skirmisher","gunner","rifleman"],["elite","rifleman","spotter"]]
const WIDE=104.
const NEAR=24.
var teams=[]
var beep=0.
var left_last=0

func furnish(g):
 radius=70.
 reach=190.
 # A clearing to land in, and one around each fire.
 bare(g,[[0.,0.],[4.,3.],[-4.,3.],[0.,-5.]],7.5)
 for i in SPOTS.size():
  var x:float=SPOTS[i][0]
  var z:float=SPOTS[i][1]
  bare(g,[[x,z]],4.4)
  put(g,"awning",x-2.6,z-2.,.4+i*1.3,1.4)
  put(g,"hearth",x+.4,z+.6)
  put(g,"bedroll",x+2.2,z-.6,.7+i)
  put(g,"bedroll",x-.9,z+2.6,2.1+i)
  put(g,["crates","gunrack","table"][i],x+2.6,z+2.,1.1*i)
  for k in 3: guard(KINDS[i][k],x+[1.8,-1.8,.2][k],z+[1.2,.9,-1.9][k],{"team":i})

func prepare(_g):
 teams=[]
 for i in SPOTS.size(): teams.append({"units":[],"wait":10.+i*5.,"away":false})
 left_last=3

func hire(g,post:Dictionary):
 var u=super(g,post)
 teams[post.team].units.append(u)
 return u

func arrive(g): once(g,"hunt_in",o.name)

func alive(team:Dictionary) -> Array: return team.units.filter(func(u): return u.hp>0)

# One team at a time leaves its fire to look around, then walks back.
func run(g,dt:float):
 var count=0
 for i in teams.size():
  var team=teams[i]
  var up=alive(team)
  if up.is_empty(): continue
  count+=1
  team.wait-=dt
  if team.wait<=0.:
   team.wait=randf_range(16.,26.)
   team.away=not team.away
   var shift=Vector2.from_angle(randf()*TAU)*randf_range(9.,15.) if team.away else Vector2.ZERO
   for k in up.size():
    up[k].home=spot(g,SPOTS[i][0]+shift.x+[1.8,-1.8,.2][k%3],SPOTS[i][1]+shift.y+[1.2,.9,-1.9][k%3])
    if not site(g).alert: up[k].goal=up[k].home
  # Around the trees, not through them.
  for u in up: if apart(u.node.position,g.player.position)<60.: u.node.position+=g.impacts.solids.push(u.node.position+Vector3.UP*.6,.28,0.,.8).slide(Vector3.UP)
 if count<left_last and count>0: tell(g,"hunt_one" if count==1 else "hunt_two")
 left_last=count
 if count==0:
  finish(g,"THE FOREST IS QUIET AGAIN")
  return
 # A beep with each pulse of the receiver.
 if not g.walker.active or gap>WIDE: return
 beep-=dt
 if beep<=0.:
  beep=lerpf(1.7,.22,signal_now(g))
  g.walker.say(g,"click",-20.+8.*signal_now(g),1.5+.5*signal_now(g))

func closest(g) -> float:
 var best=INF
 for team in teams: for u in alive(team): best=minf(best,apart(u.node.position,g.player.position))
 return best

func signal_now(g) -> float: return clampf(1.-(closest(g)-10.)/75.,0.,1.)

func bars(g) -> Array: return [["SIGNAL",signal_now(g),TEAL]] if g.walker.active and gap<WIDE and site(g) else []

func screened(g,u) -> bool: return g.flying() or not site(g).alert and apart(u.node.position,g.player.position)>NEAR

# They keep still while an aircraft looks for them.
func calm(g) -> bool: return g.flying()

func dots(g) -> Array:
 var list=[]
 if g.flying() or site(g)==null: return list
 for team in teams:
  for u in alive(team): if apart(u.node.position,g.player.position)<NEAR: list.append([u.node.position+Vector3.UP*2.2,RED])
 return list

func orders(g) -> String:
 if g.flying(): return "LAND, THEN SEARCH ON FOOT"
 var count=teams.filter(func(team): return not alive(team).is_empty()).size()
 return "TEAMS LEFT  %d"%count

func brief() -> String: return "Three enemy teams hide under these trees. Land and find them on foot."
func area(_g) -> Array: return [center,WIDE]
