extends SceneTree
# Animals, people, traffic, fishing boats and the sounds of the island.
# godot --headless --path . --fixed-fps 60 -s tools/life/check.gd
const Creatures=preload("res://creatures.gd")
const STEP=1./30.
var g
var wild
var town
func _initialize(): call_deferred("run")

func visit(p:Vector3,up=60.):
 g.craft.position=p+Vector3.UP*up
 g.cam.position=p+Vector3(0,up*.7,up*.7)
 g.speed=Vector3.ZERO

func pass_time(seconds:float,each=Callable()):
 for k in int(seconds/STEP):
  wild.advance(g,STEP,g.player.position)
  town.advance(g,STEP)
  if each.is_valid(): each.call()

func flat(a:Vector3,b:Vector3) -> float: return Vector2(a.x-b.x,a.z-b.z).length()

func run():
 seed(3)
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.preferences.path=""
 g.camera_settings_path=""
 root.add_child(g)
 await process_frame
 g.set_process(false)
 g.set_physics_process(false)
 g.stage=3
 g.sortie_complete=true
 g.state=""
 g.sky.reset(10.,"clear")
 wild=g.wildlife
 town=g.townsfolk
 models()
 animals()
 sea_life()
 jaguars()
 crocodiles()
 night()
 people()
 gunfire()
 traffic()
 stopping()
 fishing()
 sounds()
 await tidy()
 quit()

func models():
 var most=0
 for key in Creatures.KEYS:
  var mesh:Mesh=wild.meshes[key]
  var tris=mesh.surface_get_array_index_len(0)/3 if mesh.surface_get_array_index_len(0)>0 else mesh.surface_get_array_len(0)/3
  assert(tris>20 and tris<2200)
  most=maxi(most,tris)
 for key in town.meshes: assert(town.meshes[key].get_aabb().size.y>.5)
 print("PASS %d animal models and %d figures and boats, at most %d triangles each"%[Creatures.KEYS.size(),town.meshes.size(),most])

func animals():
 var kinds={}
 var beasts=0
 for at in [Vector2(-150,-60),Vector2(-1580,-1450),Vector2(1150,-3320),Vector2(2461,-742),Vector2(600,-1500)]:
  visit(Vector3(at.x,maxf(0.,g.height(at.x,at.y)),at.y))
  pass_time(9.)
  for f in wild.flocks: kinds[f.kind]=true
  for h in wild.herds:
   kinds[h.kind]=true
   for b in h.beasts:
    beasts+=1
    # Feet on dry ground, or up in a tree.
    assert(b.p.y>-.35 and b.p.y>g.height(b.p.x,b.p.z)-.5)
 assert(kinds.size()>=8 and beasts>25)
 # A blast scares every flock and herd nearby, and nobody is ever hit.
 visit(Vector3(-180.,g.height(-180.,-86.),-86.),70.)
 pass_time(6.)
 var herd=null
 for h in wild.herds: if h.pen==null and h.beasts.size()>2 and (herd==null or h.kind!="monkey"): herd=h
 assert(herd!=null)
 var count=0
 for h in wild.herds: count+=h.beasts.size()
 var point:Vector3=herd.beasts[0].p+Vector3(4,0,3)
 var before=0.
 for b in herd.beasts: before+=flat(b.p,point)
 g.weapons.burst(point,true,false,false)
 pass_time(3.)
 var after=0.
 for b in herd.beasts: after+=flat(b.p,point)
 var left=0
 for h in wild.herds: left+=h.beasts.size()
 assert(after>before+herd.beasts.size()*(2. if herd.kind=="monkey" else 9.) and left==count)
 # Birds on the ground take off when somebody comes close.
 var flock=null
 for place in [Vector2(2461,-742),Vector2(-120,-110),Vector2(-180,-86)]:
  visit(Vector3(place.x,2.,place.y))
  for k in 30:
   pass_time(2.)
   for f in wild.flocks: if not f.flying and f.birds.all(func(b): return b.resting): flock=f
   if flock: break
  if flock: break
 assert(flock!=null)
 wild.startle(flock.birds[0].p+Vector3(3,0,0),60.)
 pass_time(3.)
 assert(flock.flying and flock.birds.all(func(b): return not b.resting))
 var low=INF
 for b in flock.birds: low=minf(low,b.p.y-maxf(0.,g.height(b.p.x,b.p.z)))
 assert(low>1.)
 print("PASS %s on dry ground, and they all get away from a blast"%", ".join(kinds.keys()))

func sea_life():
 visit(Vector3(2490,0,-700))
 var jumps=0
 var deep=0.
 pass_time(25.)
 assert(not wild.pods.is_empty() and not wild.shoals.is_empty())
 for pod in wild.pods:
  for m in pod.members:
   assert(g.height(m.p.x,m.p.z)<-.4)
   deep=minf(deep,m.p.y)
   jumps+=1
 print("PASS %d dolphins and turtles and %d shoals, all in the water"%[jumps,wild.shoals.size()])

# A jaguar watches first and runs when somebody comes close.
func jaguars():
 var seen=0
 var herd=null
 for at in [Vector2(-1580,-1450),Vector2(-1250,-1560),Vector2(-1820,-1300),Vector2(-1450,-1950),Vector2(-1750,-1750),Vector2(-1100,-1300)]:
  visit(Vector3(at.x,maxf(0.,g.height(at.x,at.y)),at.y),150.)
  g.impacts.spin=0.
  pass_time(7.)
  for h in wild.herds: if h.kind=="jaguar": herd=h; seen+=1
  if herd and seen>=2: break
 assert(herd!=null and seen<18)
 var b=herd.beasts[0]
 pass_time(3.)
 g.impacts.spin=1.
 g.craft.position=b.p+Vector3(50.,30.,0.)
 var was:Vector3=b.p
 pass_time(4.)
 assert(flat(b.p,was)<1. and b.node.mesh==wild.meshes.jaguar)
 assert(absf(wrapf(wild.heading(g.craft.position-b.p)-b.yaw,-PI,PI))<.2)
 g.craft.position=b.p+Vector3(10.,12.,0.)
 pass_time(3.5)
 assert(flat(b.p,was)>12. and b.p.x<was.x+6.)
 g.impacts.spin=0.
 print("PASS a jaguar watches from afar and runs from close by")

# Crocodiles lie on the bank, slide into the water from danger, and come back later.
func crocodiles():
 var found=[]
 for at in [Vector2(-120,-130),Vector2(-180,-120),Vector2(-60,-130),Vector2(-100,-190)]:
  visit(Vector3(at.x,0.,at.y),120.)
  pass_time(6.)
  if wild.crocs.size()>found.size(): found=wild.crocs.duplicate()
  if wild.crocs.size()>=3: break
 assert(wild.crocs.size()>=2 and wild.crocs.size()<=wild.limit("crocodile"))
 for c in wild.crocs:
  assert(g.height(c.bed.x,c.bed.z)>.2 and g.height(c.pool.x,c.pool.z)<-.7)
  assert(c.p.y>g.height(c.p.x,c.p.z)-.4)
 var was=wild.crocs.size()
 for c in wild.crocs: wild.startle(c.p+Vector3(2,0,0),40.)
 pass_time(11.)
 for c in wild.crocs:
  assert(c.doing in ["dive","float"] and g.height(c.p.x,c.p.z)<-.4 and c.p.y<-.1)
 pass_time(16.)
 var top=-9.
 for c in wild.crocs: if c.doing=="float": top=maxf(top,c.p.y+.33*c.node.scale.x)
 assert(top>0. and top<.25)
 pass_time(95.)
 assert(wild.crocs.size()==was and wild.crocs.any(func(c): return c.doing in ["bask","climb"]))
 print("PASS %d crocodiles on the bank, all in the water after a shot, and back later"%was)

func night():
 visit(Vector3(-120,0,-110))
 g.sky.reset(12.,"clear")
 wild.clear()
 pass_time(3.)
 assert(wild.flocks.all(func(f): return f.kind!="bat"))
 g.sky.reset(22.,"clear")
 pass_time(6.)
 assert(wild.flocks.any(func(f): return f.kind=="bat") and wild.flocks.all(func(f): return not f.kind in ["parrot","kite"]))
 g.sky.reset(10.,"clear")
 print("PASS bats at night, parrots and kites by day")

func people():
 var spot=town.places.filter(func(x): return x.kind=="town")[0]
 town.clear()
 visit(spot.at,70.)
 pass_time(1.)
 assert(town.people.size()>=7)
 var far=[0.]
 var inside=[0]
 var start=town.people.map(func(x): return x.p)
 pass_time(25.,func():
  for x in town.people:
   if x.street<0 or x.doing!="walk": continue
   var course=g.roads.courses[x.street]
   var line:PackedVector2Array=course[0]
   var gap=INF
   for q in line: gap=minf(gap,q.distance_to(Vector2(x.p.x,x.p.z)))
   far[0]=maxf(far[0],gap)
   if gap<course[2]*.6: inside[0]+=1)
 assert(far[0]<16.)
 var walked=0
 for i in start.size(): if flat(start[i],town.people[i].p)>4.: walked+=1
 assert(walked>=4)
 # A calm helicopter close by gets a wave.
 var friend=null
 for x in town.people:
  if x.doing in ["walk","rest"]: friend=x
 friend.greeted=0.
 g.craft.position=friend.p+Vector3(9,18,0)
 pass_time(.6)
 assert(friend.doing=="wave" and friend.waving)
 # A rocket sends everyone indoors, and later they come back.
 g.weapons.burst(friend.p+Vector3(6,0,0),true,false,false)
 pass_time(14.)
 var hidden=town.people.filter(func(x): return x.doing=="inside").size()
 assert(hidden>=5 and not friend.waving)
 visit(spot.at,70.)
 var total=town.people.size()
 pass_time(45.)
 assert(town.people.size()==total and town.people.filter(func(x): return x.doing=="inside").size()<=1)
 # At night most stay in.
 g.sky.reset(23.,"clear")
 town.clear()
 pass_time(1.)
 assert(town.people.size()<=3)
 g.sky.reset(10.,"clear")
 # Farm hands are back on their land once it is free.
 visit(Vector3(-100,0,-20),50.)
 pass_time(3.)
 assert(town.people.all(func(x): return x.look!=town.FARMHAND))
 for rank in [4,5]: g.world_zones.liberated[rank]=true
 pass_time(3.)
 assert(town.people.filter(func(x): return x.look==town.FARMHAND).size()>=1)
 print("PASS villagers stroll by the road, wave, run indoors from a rocket (%d of %d) and come back"%[hidden,total])

# People, a fisher's boat and cars get away from gunfire, whoever fires it.
func gunfire():
 drivers()
 var spot=town.places.filter(func(x): return x.kind=="town")[0]
 town.clear()
 visit(spot.at,70.)
 pass_time(6.)
 var near=town.people.filter(func(x): return x.aboard==null)[0]
 var was=[]
 for x in town.people: was.append(x.doing)
 # The quiet pistol 30 metres off disturbs nobody. A rifle at the same spot does.
 var at:Vector3=near.p+Vector3(30,0,0)
 g.gunshot(at,g.walker.Firearms.ALL.pistol.hear[0]*1.25)
 for i in was.size(): assert(town.people[i].doing==was[i])
 g.gunshot(at,g.walker.Firearms.ALL.rifle.hear[0]*1.25)
 assert(near.doing=="run")
 var start:Vector3=near.p
 pass_time(3.)
 assert(flat(near.p,start)>8. or near.doing=="inside")
 # Somebody in the open runs on when the shooting follows.
 var loner=town.newcomer(0)
 loner.p=near.p
 loner.home=near.p
 town.flee(loner,loner.p+Vector3(4,0,0))
 loner.shelter=null
 loner.p=loner.goal
 var first:Vector3=loner.goal
 g.gunshot(loner.p+Vector3(9,0,0),40.)
 assert(loner.doing=="run" and (loner.shelter!=null or flat(loner.goal,first)>20.))
 # The same gun does not set everyone off again with each round, but it may from elsewhere.
 town.heard.clear()
 for i in 40: g.gunshot(at,40.)
 assert(town.heard.size()==1)
 # Fishers start the motor and stay in the water.
 var shore=town.places.filter(func(x): return x.kind=="shore")
 var sailed=0.
 for place in shore.slice(0,3):
  town.clear()
  visit(place.at)
  pass_time(3.)
  for b in town.boats:
   var from:Vector3=b.p
   town.heard.clear()
   g.gunshot(b.p+Vector3(9,0,0),60.)
   pass_time(7.)
   sailed=maxf(sailed,flat(b.p,from))
   assert(g.height(b.p.x,b.p.z)<-.6)
 assert(sailed>20.,str(sailed))
 town.clear()
 g.gunshot(Vector3.ZERO,1.)
 print("PASS gunfire: villagers run and a fishing boat gets %d m away"%roundi(sailed))

# Shot at from ahead, a driver stops dead and sits there, then gets away. Shot at from behind, they race off.
func drivers():
 var froze=0
 var turned=0
 var tried=0
 for n in 5:
  town.clear()
  visit(town.places[n].at)
  pass_time(12.)
  for c in town.cars.duplicate():
   if c.speed<5. or c.done or c.cross!=null or not c in town.cars: continue
   tried+=1
   var way:int=c.way
   var bang:Vector3=c.p+town.forward(c.yaw)*32.
   town.heard.clear()
   town.calls.clear()
   g.gunshot(bang,60.)
   assert(c.shock>3. and c.flee==0. and town.calls.any(func(x): return x[0]=="skid"))
   pass_time(1.6)
   var at:Vector3=c.p
   var still:float=c.speed
   pass_time(1.5)
   if still<.2 and flat(c.p,at)<.2: froze+=1
   pass_time(6.)
   assert(c.shock==0. and c.speed>1. or not c in town.cars or flat(c.p,at)>4.,"%s %s"%[c.speed,flat(c.p,at)])
   if c.way!=way and flat(c.p,bang)>36.: turned+=1
 assert(tried>=4 and froze==tried and turned*2>tried,"%d froze, %d turned of %d"%[froze,turned,tried])
 # Rounds that land on the bonnet, from a helicopter behind: the gun counts, not the hole in the road.
 var chased=0
 var best=0.
 var gained=0.
 var touch=0
 for n in 5:
  town.clear()
  visit(town.places[n].at)
  pass_time(12.)
  for c in town.cars.duplicate():
   if c.speed<5. or c.done or c.cross!=null or not c in town.cars: continue
   chased+=1
   var from:Vector3=c.p-town.forward(c.yaw)*40.+Vector3.UP*18.
   town.heard.clear()
   g.gunshot(c.p+town.forward(c.yaw)*3.,22.,from)
   assert(c.shock==0. and c.flee>7.)
   var start:Vector3=c.p
   var top=[0.,0.,0]
   pass_time(5.,func():
    top[0]=maxf(top[0],c.speed)
    top[1]=maxf(top[1],absf(c.swing))
    if g.roads.deck(Vector2(c.p.x,c.p.z))<=.05: top[2]+=1
    for o in town.cars: if o!=c and flat(o.p,c.p)<1.7: touch+=1)
   best=maxf(best,top[0])
   gained+=flat(c.p,start)
   assert(top[1]>.2 and top[2]<50,str(top))
 assert(chased>=4 and best>15. and gained/chased>34. and touch<40,"%d %.1f %.1f %d"%[chased,best,gained/chased,touch])
 print("PASS drivers: %d of %d stop dead when shot at from ahead, %d then turn round, and from behind they swerve off at up to %d km/h"%[froze,tried,turned,roundi(best*3.6)])

func traffic():
 var metres=0.
 var seen=0
 var waits=0
 var ticks=0
 var touch=0
 var off=0
 var kinds={}
 for n in [0,7,12]:
  town.clear()
  visit(town.places[n].at)
  for k in int(45./STEP):
   town.advance(g,STEP)
   for c in town.cars:
    kinds[c.kind]=true
    ticks+=1
    metres+=c.speed*STEP
    if c.halted>0.: waits+=1
    if g.roads.deck(Vector2(c.p.x,c.p.z))<=.05: off+=1
    for o in town.cars: if o!=c and flat(o.p,c.p)<1.7: touch+=1
    assert(absf(c.p.y-town.surface(g,c.p))<.8 and absf(c.lean)<.5 and absf(c.tilt)<.6)
  seen+=town.cars.size()
  assert(town.cars.size()>=3 and town.cars.size()<=town.TRAFFIC)
 assert(metres>3000. and waits<ticks*.2 and touch<ticks*.01 and off<ticks*.09 and kinds.size()>=3)
 print("PASS traffic in three towns: %.1f km driven, waiting %d%% of the time, on the road %d%%"%[metres/1000.,waits*100/ticks,100-off*100/ticks])

func stopping():
 town.clear()
 visit(town.places[0].at)
 pass_time(12.)
 var car=null
 for c in town.cars: if c.speed>5. and not c.done and (c.cross==null or flat(c.cross.p,c.p)>45.): car=c
 for k in 40:
  if car: break
  pass_time(1.)
  for c in town.cars: if c.speed>5. and not c.done and (c.cross==null or flat(c.cross.p,c.p)>45.): car=c
 assert(car!=null)
 # Somebody on foot stands in the road.
 var line:PackedVector2Array=g.roads.courses[car.course][0]
 var spot:Vector3=town.road_point(g,car,car.at+car.way*16./1.9)
 g.walker.active=true
 g.walker.feet=spot
 g.player=g.walker
 g.walker.position=spot+Vector3.UP*1.4
 town.calls.clear()
 var nearest=[INF]
 var horns=[0]
 pass_time(9.,func():
  nearest[0]=minf(nearest[0],flat(car.p,spot))
  horns[0]+=town.calls.filter(func(x): return x[0]=="horn").size()
  town.calls.clear())
 assert(car.speed<.3 and nearest[0]>2. and horns[0]>=1)
 # And a car is solid.
 g.walker.feet=car.p+Vector3(.1,0,0)
 var was:Vector3=g.walker.feet
 for k in 12: g.walker.clear(g)
 assert(flat(g.walker.feet,was)>.4 and line.size()>0)
 g.walker.active=false
 g.player=g.craft
 var at:Vector3=car.p
 pass_time(6.)
 assert(flat(car.p,at)>8. or not car in town.cars)
 print("PASS a car stops %.1f m from somebody in the road, sounds its horn and drives on later"%nearest[0])

func fishing():
 town.clear()
 visit(Vector3(2490,0,-700))
 pass_time(4.)
 assert(town.boats.size()>=1)
 for b in town.boats:
  assert(g.height(b.p.x,b.p.z)<-1.5 and absf(b.node.position.y)<1.2)
  assert(b.fisher.node.position.distance_to(b.node.position)<1.4)
 for x in town.people: if x.look==town.FISHER and x.aboard==null: assert(g.height(x.p.x,x.p.z)>-1.2)
 print("PASS %d fishing boats afloat, and someone fishing from the beach"%town.boats.size())

func sounds():
 var a=g.ambience
 var at=func(p:Vector2,hour:float,kind="clear"):
  g.sky.reset(hour,kind)
  return a.judge(g,Vector3(p.x,maxf(0.,g.height(p.x,p.y))+1.6,p.y))
 var beach=at.call(Vector2(2461,-742),12.)
 var woods=at.call(Vector2(-1700,-1700),6.5)
 var noon=at.call(Vector2(-1700,-1700),12.)
 var late=at.call(Vector2(-1700,-1700),22.)
 var river=at.call(Vector2(-120,-110),22.)
 var storm=at.call(Vector2(-1700,-1700),6.5,"storm")
 assert(beach.surf>.4 and woods.surf==0. and woods.chorus>noon.chorus*1.5 and late.chorus<.02)
 assert(late.crickets>.6 and noon.crickets<.02 and river.frogs>.7 and storm.chorus<.1)
 # Birds stop singing after a blast and start again later.
 g.sky.reset(7.,"clear")
 visit(Vector3(-1700,g.height(-1700,-1700),-1700),8.)
 g.cam.position=g.craft.position
 g.impacts.spin=0.
 a.hush=0.
 a.calm=1.
 for k in 300: a.advance(g,STEP)
 assert(a.levels.chorus>.5 and a.played.size()>0)
 a.startle(g.cam.position+Vector3(20,0,0),95.)
 for k in 90: a.advance(g,STEP)
 assert(a.levels.chorus<.05)
 for k in 900: a.advance(g,STEP)
 assert(a.levels.chorus>.3)
 for key in a.CRIES: a.play(g,key,g.cam.position)
 g.state="PAUSED"
 for k in 120: a.advance(g,STEP)
 assert(a.levels.values().all(func(x): return x<.01))
 g.state=""
 print("PASS surf at the beach, birds at dawn, insects and frogs at night, silence after a blast")

func tidy():
 var calm=[]
 for q in [0,3]:
  g.preferences.put(g,"quality",q)
  wild.clear()
  town.clear()
  visit(town.places[0].at)
  pass_time(8.)
  calm.append([town.people.size(),town.cars.size()])
 assert(calm[0][0]<calm[1][0])
 # Flying away leaves nothing behind.
 visit(Vector3(9000,40,9000))
 pass_time(2.)
 await process_frame
 assert(wild.herds.is_empty() and town.people.is_empty() and town.cars.is_empty() and town.boats.is_empty())
 print("PASS fewer people on lower quality levels %s, and nothing is left behind"%str(calm))
