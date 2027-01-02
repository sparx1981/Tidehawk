extends "res://ops/depot.gd"
# The army's gold mine. People are locked up there to dig. Let them out, then wreck the plant.
const CAGES=[[-19.5,2.,PI*.5],[-19.5,9.4,PI*.5]]
const STALLS=[Vector3(-1.05,.12,-.35),Vector3(.1,.12,-.6),Vector3(.75,.12,.3)]
var cages=[]

func furnish(g):
 radius=33.
 sorts=["crusher","conveyor"]
 clearing(g,Vector2(21.,17.),5.,3.6)
 track(g,[0.,20.])
 put(g,"headframe",-5.,-9.,0.,2.4)
 put(g,"mine_mouth",11.,-15.,0.,3.)
 for z in 5: put(g,"mine_rail",11.,-12.6+z*4.)
 put(g,"minecart",11.,-4.6)
 put(g,"minecart",11.,-2.6)
 put(g,"minecart",11.,3.)
 put(g,"ore_heap",17.,-7.,.4)
 put(g,"ore_heap",16.4,1.4,1.9)
 put(g,"ore_heap",2.6,-15.4,2.7)
 put(g,"guardhouse",-15.6,16.6,PI,2.4)
 put(g,"tent",17.6,13.,-PI*.5)
 put(g,"crates",13.,15.6,.2)
 put(g,"barrels",-7.,14.,.5)
 put(g,"gunrack",-10.6,15.,PI)
 put(g,"bags",-3.4,19.4)
 put(g,"bags",3.6,19.4,.1)
 put(g,"floodlight",-13.6,-3.,.6)
 put(g,"floodlight",20.,8.,-1.9)
 flag(g,-5.4,17.)
 # The plant: two belts feed the crusher.
 for p in [["crusher",1.5,2.5,0.],["conveyor",1.5,10.6,0.],["conveyor",-6.6,2.5,-PI*.5]]: guard(p[0],p[1],p[2],{"fixed":true,"face":p[3]})
 for c in CAGES:
  var node=put(g,"cage",c[0],c[1],c[2],1.7)
  var hinge:Transform3D=node.transform*Transform3D(Basis.IDENTITY,Vector3(-.55,0.,1.4))
  cages.append({"at":node.transform,"door":door("cage_door",hinge.origin,turn+c[2],Vector3.ZERO,Vector3(0.,-1.9,0.)),"open":false,"who":[]})
 guard("tower",-19.,-12.,{"core":false})
 guard("flak",18.6,-14.6 if o.level<10 else -13.,{"core":false})
 for p in [["rifleman",-14.6,5.6],["gunner",-14.,11.],["rifleman",5.6,14.],["skirmisher",7.,-7.],["rocketeer",15.,6.],["incendiary",-1.,-3.],["elite",7.6,8.],["comms",-12.,18.]]: guard(p[0],p[1],p[2],{"core":false})

func hire(g,post:Dictionary):
 var u=super(g,post)
 if post.has("face"): u.node.rotation.y=turn+post.face
 return u

func prepare(g):
 super(g)
 for i in cages.size():
  var c=cages[i]
  c.open=done(g)
  c.who=[]
  set_door(g,c.door,done(g),true)
  if done(g): continue
  for k in 3:
   var who=guest(g,["farmhand","man","woman"][(i+k)%3],i+k,c.at*STALLS[k])
   who.node.rotation.y=c.at.basis.get_euler().y+PI+k*.6-.5
   c.who.append(who)

func arrive(g): once(g,"mine_in",o.name)

func idle(g,dt:float):
 if gap>150.: return
 move_doors(dt,1.6)
 for c in cages:
  for k in c.who.size():
   var who=c.who[k]
   if who.aboard: continue
   who.clock+=dt
   if not c.open or who.clock<who.stuck:
    gait(who,0.,dt)
    continue
   # Out, past the guardhouse, and off down the track.
   flee(g,who,[c.at*Vector3(.05,0.,.6),c.at*Vector3(.05,0.,2.6),spot(g,-9.,7.+k),spot(g,-9.5,24.),spot(g,-4.+k*2.,42.)],dt,4.6+k*.4)

func freed() -> int: return cages.filter(func(c): return c.open).size()

func run(g,dt:float):
 burn_down(g,dt)
 if stacks(g).is_empty() and planted.is_empty() and freed()==cages.size(): finish(g,"THE MINE IS CLOSED","mine_done")

func tasks(g) -> Array:
 var list=super(g)
 for c in cages: if not c.open: list.append({"what":"OPEN CAGE","spot":c.at*Vector3(.2,1.1,1.55),"time":1.4,"id":c.at.origin,"cage":c,"open":true})
 return list

func did(g,item:Dictionary):
 if not item.has("cage"):
  super(g,item)
  return
 var c=item.cage
 c.open=true
 set_door(g,c.door,true)
 for k in c.who.size():
  c.who[k].at=0
  c.who[k].stuck=c.who[k].clock+.4+k*.8
 g.walker.say(g,"step",-10.,.6)
 rouse(g)
 tell(g,"mine_free" if freed()==cages.size() else "mine_one")
 g.hostiles.say("THE WORKERS ARE OUT   /   NOW WRECK THE PLANT" if freed()==cages.size() else "ONE CAGE OPEN   /   ONE MORE",5.)

func after(_g): pass

func dots(g) -> Array:
 if site(g)==null or gap>110.: return []
 var list=cages.filter(func(c): return not c.open).map(func(c): return [c.at*Vector3(0.,3.,0.),FRIEND])
 for u in stacks(g): list.append([u.node.position+Vector3.UP*(8.2 if u.kind=="crusher" else 4.6),AMBER])
 return list

func orders(g) -> String: return ("OPEN THE CAGES ON FOOT  %d / %d   /   "%[freed(),cages.size()] if freed()<cages.size() else "")+"PLANT LEFT  %d / 3"%stacks(g).size()
func brief() -> String: return "Workers are locked up here. Open two cages, then destroy the crusher and belts."
