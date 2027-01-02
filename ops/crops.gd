extends "res://ops/op.gd"
# Fields of duskleaf and two drying sheds. Anything that burns sets them off, and fire runs from row to row.
# The smoke brings more soldiers.
const PLOTS=[[-14.,-7.],[1.,-8.],[-14.,7.],[1.,8.]]
const STEP=3.3
const SPREAD=[1.6,3.4]
var patches=[]             # node, p, state: 0 grows, 1 burns, 2 burnt
var sheds=[]
var beat=0.
var called=false

func furnish(g):
 radius=32.
 clearing(g,Vector2(20.,14.),5.,3.4)
 track(g,[16.,0.])
 for plot in PLOTS:
  for i in 9:
   var x:float=plot[0]+(i%3-1)*STEP
   var z:float=plot[1]+(i/3-1)*STEP
   var node=Camps.piece(root,"crop",spot(g,x,z),turn+PI*(i%2),260.)
   patches.append({"node":node,"p":node.position,"state":0,"time":0.,"hop":0.,"size":1.})
 for z in [-9.,7.5]:
  var node=put(g,"dryshed",15.5,z,PI*.5,2.)
  sheds.append({"node":node,"p":node.position,"state":0,"time":0.,"hop":0.,"size":2.4})
 put(g,"tent",17.,0.,-PI*.5)
 put(g,"crates",10.6,-1.4,.3)
 put(g,"barrels",11.6,2.6,1.)
 put(g,"table",13.6,-2.4,.2)
 flag(g,9.6,1.2)
 for p in [["rifleman",-6.5,0.],["rifleman",8.6,3.6],["gunner",9.,-3.],["skirmisher",-6.5,-13.],["rocketeer",-20.,1.],["comms",13.,1.4]]: guard(p[0],p[1],p[2],{"core":false})
 guard("technical",21.,4.,{"core":false,"fixed":true,"track":lane_of(g,road.course,road.i,60.,60.)} if road.gap<60. else {"core":false})

func all() -> Array: return patches+sheds
func soft() -> Array: return super()+patches.map(func(t): return t.node)

func prepare(g):
 called=false
 for thing in all():
  thing.state=2 if done(g) else 0
  thing.time=0.
  show_state(thing)

func show_state(thing:Dictionary):
 var shed:bool=thing in sheds
 thing.node.mesh=Camps.mesh(("dryshed_burnt" if thing.state==2 else "dryshed") if shed else ("stubble" if thing.state==2 else "crop"))

func arrive(g): once(g,"crops_in",o.name)

func burnt() -> float: return all().filter(func(t): return t.state>0).size()/float(all().size())

func light(g,thing:Dictionary):
 if thing.state!=0: return
 thing.state=1
 thing.time=7. if thing.size<2. else 11.
 thing.hop=randf_range(SPREAD[0],SPREAD[1])
 g.blaze.kindle(g,thing.p,1.5*minf(1.5,thing.size),thing.time+1.,g.blaze.LASTING)
 g.meadow.char_ground(thing.p,2.4)
 var s=site(g)
 if s and not s.alert: g.hostiles.sound_alarm(g,s)

func scorch(g,point:Vector3,wide:float,_heat:float):
 if site(g)==null: return
 for thing in all(): if apart(thing.p,point)<wide*.8+thing.size*1.3: light(g,thing)

func run(g,dt:float):
 beat-=dt
 if beat<=0.:
  beat=.4
  for fire in g.blaze.fires: if fire.age>.3 and apart(fire.p,center)<32.: for thing in all(): if thing.state==0 and apart(thing.p,fire.p)<1.2+fire.size*.5: light(g,thing)
 for thing in all():
  if thing.state!=1: continue
  thing.time-=dt
  thing.hop-=dt
  # Burning leaves, without a light of their own.
  if randf()<dt*5.: g.weapons.puff(thing.p+Vector3(randf_range(-1.3,1.3),randf_range(.4,1.6),randf_range(-1.3,1.3))*minf(1.5,thing.size),Vector3(.6,2.6,-.3),Color(randf_range(4.,7.),randf_range(.9,1.9),.14,.9),.5,.55,-.1,0.,.4)
  if randf()<dt*1.1: g.weapons.puff(thing.p+Vector3.UP*2.,Vector3(1.6,3.8,-.9),Color(.24,.19,.24,.44),3.4,1.,2.6)
  if thing.hop<=0.:
   thing.hop=randf_range(SPREAD[0],SPREAD[1])
   var near=all().filter(func(t): return t.state==0 and apart(t.p,thing.p)<(5.2 if t.size<2. else 9.))
   if not near.is_empty(): light(g,near.pick_random())
  if thing.time<=0.:
   thing.state=2
   show_state(thing)
 if burnt()>.3 and not called:
  called=true
  tell(g,"crops_help")
  g.hostiles.say("THE SMOKE BRINGS MORE SOLDIERS",4.)
  var s=site(g)
  if road.gap<120.: column(g,["technical","technical"] if o.level>=6 else ["technical"],randf()<.5,130.,8.)
  g.hostiles.squad(g,s,3)
 if all().all(func(t): return t.state==2): finish(g,"THE HARVEST IS ASH")

func tasks(g) -> Array:
 if site(g)==null or not g.walker.active: return []
 var best=null
 for thing in all(): if thing.state==0 and (best==null or apart(thing.p,g.walker.feet)<apart(best.p,g.walker.feet)): best=thing
 return [] if best==null else [{"what":"SET FIRE","spot":best.p+Vector3.UP*.8,"thing":best,"time":1.3,"id":best.p,"reach":2.6 if best.size<2. else 4.2,"open":true}]

func did(g,item:Dictionary): light(g,item.thing)

func bars(g) -> Array: return [["BURNT",burnt(),Color("ff8a3c")]] if site(g) and burnt()>0. else []

func dots(g) -> Array:
 if site(g)==null or gap>80.: return []
 var list=sheds.filter(func(t): return t.state==0).map(func(t): return [t.p+Vector3.UP*4.6,AMBER])
 for plot in PLOTS.size():
  var rows=patches.slice(plot*9,plot*9+9)
  if rows.any(func(t): return t.state==0) and not rows.any(func(t): return t.state==1): list.append([spot(g,PLOTS[plot][0],PLOTS[plot][1],2.4),AMBER])
 return list

func orders(_g) -> String: return "SET FIRE TO THE FIELDS   %d %%"%roundi(burnt()*100.)
func brief() -> String: return "Their harvest pays for the war. Burn it: rockets, fire rounds, or a match on foot."
