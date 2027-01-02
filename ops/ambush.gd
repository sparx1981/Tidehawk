extends "res://ops/op.gd"
# Three charges on the road, then wait out of sight. The convoy comes through half a minute later.
const SPOTS=[-9.,0.,9.]
const DUE=26.
const REACH=5.2
var mines=[]
var due=0.
var trucks=[]
var line:PackedVector3Array
var gone=0

func furnish(g):
 radius=40.
 reach=130.
 line=lane_of(g,road.course,road.i,210.,210.)
 var e=road.half
 put(g,"ruin",-14.,-(e+9.),.4,2.)
 put(g,"woodpile",7.,-(e+6.),.9)
 put(g,"bags",1.,-(e+8.),PI)
 bare(g,[[1.,-(e+8.)],[-14.,-(e+9.)]],3.4)

func prepare(_g):
 for m in mines: m.node.queue_free()
 mines.clear()
 trucks.clear()
 gone=0
 due=DUE

func on_road(g,x:float) -> Vector3:
 var p=spot(g,x,0.)
 var best=Vector3.ZERO
 var short=INF
 for q in line: if apart(p,q)<short:
  short=apart(p,q)
  best=q
 return best

func arrive(g): once(g,"ambush_in",o.name)

func run(g,dt:float):
 if step==0:
  if mines.size()==SPOTS.size():
   step=1
   tell(g,"ambush_set")
   g.hostiles.say("CHARGES SET   /   HIDE AND WAIT FOR THE CONVOY",6.)
  return
 if step==1:
  due-=dt
  if due>0.: return
  step=2
  send(g)
  return
 var s=site(g)
 for u in trucks.duplicate():
  if u.hp<=0 or not u in s.units:
   trucks.erase(u)
   continue
  if u.along>=u.length-1.5:
   trucks.erase(u)
   s.units.erase(u)
   u.node.queue_free()
   gone+=1
 # From the air or a car the charges go off under the first truck that reaches them.
 if not g.walker.active and trucks.size()>0 and mines.any(func(m): return trucks.any(func(u): return apart(u.node.position,m.p)<2.6)): blow(g)
 if gone>0: fail(g,"PART OF THE CONVOY GOT THROUGH","ambush_lost")
 elif trucks.is_empty() and left(g)==0: finish(g,"THE CONVOY IS STOPPED")

func send(g):
 tell(g,"ambush_now")
 var s=site(g)
 var kinds=["technical","truck","truck"] if o.level<7 else ["technical","truck","tanker","technical"]
 for i in kinds.size():
  var u=g.hostiles.recruit(g,s,kinds[i],"",line[0])
  g.hostiles.follow(s,u,{"track":line,"course":900+index,"lane":0.,"loop":false},0.)
  u.way=1.
  u.pace=7.2
  u.along=(kinds.size()-1-i)*8.6
  u.core=true
  g.hostiles.drive(s,u,0.)
  trucks.append(u)

func blow(g):
 for m in mines:
  m.node.queue_free()
  g.weapons.burst(m.p+Vector3.UP*.6,true,false,true)
  g.blaze.detonate(g,m.p+Vector3.UP*.4,REACH,16)
  g.roads.history.scorch(m.p)
 mines.clear()
 rouse(g)

func tasks(g) -> Array:
 if site(g)==null: return []
 if step==0:
  var list=[]
  for x in SPOTS:
   var p=on_road(g,x)
   if not mines.any(func(m): return m.x==x): list.append({"what":"PLACE CHARGE","spot":p+Vector3.UP*.5,"time":1.5,"id":x,"thing":x})
  return list
 if not mines.is_empty() and g.walker.active and gap<90.: return [{"what":"DETONATE","spot":g.walker.feet+Vector3.UP*.8,"time":0.,"id":"blow","open":true}]
 return []

func did(g,item:Dictionary):
 if item.what=="DETONATE":
  blow(g)
  return
 var p=on_road(g,item.thing)
 mines.append({"x":item.thing,"p":p,"node":Outposts.piece(root,"charge",p+Vector3.UP*.06,item.thing)})

func rest(g):
 if step==2 and not trucks.is_empty(): fail(g,"THE CONVOY GOT THROUGH","ambush_lost")
 else: super(g)

func dots(g) -> Array:
 if site(g)==null: return []
 if step==0: return tasks(g).map(func(t): return [t.spot+Vector3.UP*.7,TEAL])
 return trucks.map(func(u): return [u.node.position+Vector3.UP*2.8,RED if mines.is_empty() else (AMBER if apart(u.node.position,on_road(g,0.))>11. else Color.WHITE)])

func bars(g) -> Array: return [["CONVOY IN  %d s"%ceili(due),due/DUE,AMBER]] if site(g) and step==1 else []
func goal(g) -> Vector3: return on_road(g,0.)+Vector3.UP*1.5 if line.size()>0 else super(g)
func orders(_g) -> String: return ["PLACE CHARGES ON FOOT   %d / 3"%mines.size(),"HIDE BESIDE THE ROAD","STOP EVERY TRUCK   %d LEFT"%trucks.size()][step]
func brief() -> String: return "A convoy passes here. Put three charges on the road, hide, and set them off."
