extends "res://ops/op.gd"
# A fast boat without lights, somewhere in this water. Find her, and she runs.
const WIDE=260.
const SEEN=95.
const SLOW=3.2
const FAST=10.5
const LOSE=330.
var ship=null
var found=false
var away=0.
var track_of:PackedVector3Array
var ahead=0.

func lay(g):
 turn=0.
 super(g)
 center.y=0.

func furnish(g):
 radius=WIDE*.5
 reach=WIDE+190.
 var points=[]
 for i in 8:
  var a=TAU*i/8.+.3
  var r=WIDE*[.82,.45,.74,.58,.85,.40,.70,.5][i]
  points.append([center.x+cos(a)*r,center.z+sin(a)*r])
 track_of=g.hostiles.raids.water(g,points)
 for p in track_of: if g.height(p.x,p.z)>-1.2: g.operations.unplaced.append(o.id+"/shallow")

func prepare(_g):
 ship=null
 found=false
 away=0.

func arrive(g):
 once(g,"boat_in",o.name)
 var at=randf()
 for i in 3:
  var u=g.hostiles.recruit(g,site(g),"runner" if i==0 else "boat","",track_of[0])
  g.hostiles.follow(site(g),u,{"track":track_of,"course":900+index,"lane":0. if i==0 else (5.5 if i==1 else -5.5),"loop":true},fposmod(at-i*.012,1.))
  u.way=1.
  u.side=u.lane
  u.pace=SLOW
  u.core=i==0
  if i==0: ship=u

func run(g,dt:float):
 var s=site(g)
 if ship.hp<=0:
  finish(g,"HER CARGO IS AT THE BOTTOM")
  return
 s.center=ship.node.position
 s.radius=46.
 var d=apart(ship.node.position,g.player.position)
 if not found:
  if d<SEEN or s.alert:
   found=true
   tell(g,"boat_found")
   g.hostiles.say("THERE SHE IS   /   STOP HER",4.)
  return
 rouse(g)
 for u in s.units: if u.hp>0 and u.track.size()>1: u.pace=move_toward(u.pace,FAST if u==ship else FAST*.97,dt*2.)
 away=away+dt if d>LOSE*.6 else maxf(0.,away-dt*2.)
 if away>24.: fail(g,"SHE SLIPPED AWAY IN THE WAVES","boat_gone")

func goal(_g) -> Vector3: return ship.node.position+Vector3.UP*2.5 if found and ship else center+Vector3.UP*6.
func screened(_g,_u) -> bool: return not found
func area(_g) -> Array: return [] if found else [center,WIDE]
func dots(_g) -> Array: return [[ship.node.position+Vector3.UP*3.4,RED]] if found and ship and ship.hp>0 else []
func bars(g) -> Array: return [["SHE GETS AWAY",away/24.,AMBER]] if site(g) and away>2. else []
func orders(_g) -> String: return "SINK THE RUNNER" if found else "SEARCH THE WATER FOR HER WAKE"
func brief() -> String: return "A runner crosses this water without lights. Fly or sail, find her and sink her."
