extends "res://ops/op.gd"
# A walled fuel and weapon store. Four stacks have to burn: with rockets, or with charges set by hand.
const STACKS=[[-9.,-8.],[9.,-8.],[-9.,2.],[8.5,1.5]]
const FUSE=9.
var sorts=["depot"]        # What has to go.
var planted=[]
var scars=[]

func furnish(g):
 radius=27.
 clearing(g,Vector2(20.,16.))
 track(g,[0.,17.])
 fence(g,Vector2(20.,16.),0.,14)
 put(g,"guardhouse",-13.5,10.5,PI*.5,2.4)
 put(g,"command",0.,-11.2,0.,2.6)
 put(g,"tent",13.6,-1.6,-PI*.5)
 for c in [[-4.,-3.,.2],[3.6,-4.6,1.4],[-14.,-3.,.1],[14.,8.,1.5]]: put(g,"crates",c[0],c[1],c[2])
 put(g,"barrels",5.,9.,.4)
 put(g,"bags",-2.6,6.6)
 put(g,"bags",3.,6.6,.2)
 put(g,"floodlight",18.4,14.2,-2.3)
 put(g,"floodlight",-18.4,-14.2,.85)
 flag(g,-5.4,13.)
 for p in STACKS:
  guard("depot",p[0],p[1],{"fixed":true})
  var scar=put(g,"spill",p[0],p[1],p[0])
  scar.hide()
  scars.append(scar)
 guard("flak",15.,-12.6,{"core":false})
 guard("sam" if o.level>=12 else "flak",-15.,-12.6,{"core":false})
 guard("tower",15.,13.,{"core":false})
 guard("bunker",-8.,20.5,{"core":false})
 for p in [["rifleman",-2.,1.],["rifleman",3.,3.],["gunner",0.,9.],["rocketeer",11.,5.],["skirmisher",-12.,5.],["comms",0.,-7.],["elite",5.,-2.]]: guard(p[0],p[1],p[2],{"core":false})

func prepare(g):
 planted.clear()
 for scar in scars: scar.visible=done(g)

func stacks(g) -> Array:
 var s=site(g)
 return [] if s==null else s.units.filter(func(u): return u.kind in sorts and u.hp>0)

func arrive(g): once(g,"depot_in",o.name)

func run(g,dt:float):
 burn_down(g,dt)
 if stacks(g).is_empty() and planted.is_empty(): finish(g,"THE DEPOT IS BURNING")

# The charges set by hand.
func burn_down(g,dt:float):
 for p in planted.duplicate():
  p.time-=dt
  if p.time>0.: continue
  p.node.queue_free()
  planted.erase(p)
  var s=site(g)
  if p.unit.hp>0 and s:
   p.unit.hp=0
   g.hostiles.fell(g,s,p.unit)

func tasks(g) -> Array:
 var list=[]
 for u in stacks(g):
  if planted.any(func(p): return p.unit==u): continue
  var side:Vector3=(g.player.position-u.node.position).slide(Vector3.UP).limit_length(1.)
  list.append({"what":"PLANT CHARGE","spot":u.node.position+side*(2.2 if u.spec.r<2.4 else u.spec.r)+Vector3.UP*.8,"thing":u,"time":1.8,"id":u})
 return list

func did(g,item:Dictionary):
 var node=Outposts.piece(root,"charge",item.spot-Vector3.UP*.7)
 planted.append({"unit":item.thing,"time":FUSE,"node":node})
 g.hostiles.say("CHARGE SET   /   GET CLEAR",3.)

func bars(_g) -> Array: return [] if planted.is_empty() else [["CHARGE  %d"%ceili(planted[0].time),planted[0].time/FUSE,RED]]
func dots(g) -> Array: return stacks(g).map(func(u): return [u.node.position+Vector3.UP*3.2,AMBER]) if gap<70. else []
func orders(g) -> String: return "FUEL STACKS LEFT  %d / 4"%stacks(g).size()
func after(_g): for scar in scars: scar.show()
func brief() -> String: return "Four fuel stacks behind a fence. Rockets will do it, or charges set by hand."
