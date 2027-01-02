extends SceneTree

# The campaign: where the 34 missions stand, and every kind of mission and every commander played to the end.
# Run: godot --headless --fixed-fps 60 -s tools/operations/check.gd [-- part]
const STEP=1./60.
const Story=preload("res://story.gd")
var g
var h
var m
var w
var z
var ops
var fixture="user://operations-check.json"

func _initialize(): call_deferred("run")

func run():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 h=g.hostiles
 m=g.missions
 w=g.walker
 z=g.world_zones
 ops=g.operations
 var parts=["places","hunt","fire","depot","post","officer","crops","village","ambush","boat","hideout","dam","embassy","airport","varga","renk","krow","architect","moreno","campaign","calls","map","saves"]
 var wanted=OS.get_cmdline_user_args()
 for part in parts: if wanted.is_empty() or part in wanted: call(part)
 g.queue_free()
 await process_frame
 quit()

func fresh(jobs=[]):
 w.active=false
 g.checkpoint_path=""
 h.reset()
 for ledger in [z.destroyed,z.liberated,z.jobs,z.spotted,z.collected_black_boxes,z.modules]: ledger.clear()
 for id in jobs: z.jobs[id]=true
 z.loadout=z.Armory.empty()
 z.waypoint=null
 z.tracked=""
 g.stage=3
 g.sortie_complete=true
 g.state=""
 g.hp=100.
 g.fuel=60.
 g.speed=Vector3.ZERO
 g.impacts.landed=false
 g.mayday.falling=false
 g.trial.reset()
 g.sky.reset(11.,"clear")
 g.salvage.restore(g)
 g.blaze.reset()
 m.reset(g)
 m.quiet=1e9
 m.taught=true
 w.taught=true
 h.random.seed=5
 seed(5)
 ops.reset()
 ops.quiet=1e9
 g.radio.clear()
 g.player=g.craft
 g.craft.position=Vector3(900.,300.,900.)
 tick(.05)

# The pilot is spared, so that a mission can be played to its end.
func tick(seconds:float):
 for i in maxi(1,roundi(seconds/STEP)):
  h.advance(g,STEP)
  g.blaze.advance(g,STEP)
  g.radio.advance(STEP)
  g.hp=100.
  g.fuel=60.
  w.health=100.
  if w.active: w.place()

func till(what:Callable,seconds:float) -> bool:
 for i in roundi(seconds*4.):
  if what.call(): return true
  tick(.25)
 return what.call()

# In the air over a point of the mission's own axes.
func fly(op,x=0.,at_z=0.,high=40.):
 w.active=false
 g.impacts.landed=false
 g.player=g.craft
 g.speed=Vector3(3.,0.,0.)
 var p=op.spot(g,x,at_z)
 g.craft.position=Vector3(p.x,maxf(p.y,0.)+high,p.z)
 tick(.1)

func settle_down(p:Vector3):
 w.active=false
 g.player=g.craft
 g.craft.position=Vector3(p.x,g.height(p.x,p.z)+1.3,p.z)
 g.speed=Vector3.ZERO
 g.impacts.landed=true
 tick(.1)

func stand(p:Vector3):
 if not w.active:
  g.craft.position=Vector3(p.x+40.,g.height(p.x+40.,p.z)+1.3,p.z)
  g.speed=Vector3.ZERO
  g.impacts.landed=true
  w.feet=p
  w.begin(g,0.)
 w.feet=Vector3(p.x,w.floor_at(g,p.x,p.z,p.y+.3),p.z)
 w.grounded=true
 w.velocity=Vector3.ZERO
 w.place()

func awake(op) -> bool: return h.sites.has(op.key)

func strike(op,u): h.struck(g,u,9999,u.node.position,false)

func clear_out(op,keep=func(_u): return false):
 for u in h.sites[op.key].units.duplicate(): if u.hp>0 and not keep.call(u): strike(op,u)

# Presses the button and stays until it is done.
func job(op,what:String):
 if not w.active: stand(op.spot(g,0.,0.))
 var list=op.tasks(g).filter(func(t): return t.what==what)
 assert(not list.is_empty(),"%s does not offer %s"%[op.o.id,what])
 var t=list[0]
 # From whichever side there is room.
 for i in 16:
  var q:Vector3=t.spot+Vector3.RIGHT.rotated(Vector3.UP,i*.8)*(1.1+.06*i)
  stand(Vector3(q.x,t.spot.y-.9,q.z))
  if w.room(g,w.feet+Vector3.UP*.1,.3) and ops.action(g)==what: break
 tick(.02)
 assert(ops.action(g)==what,"%s: %s is out of reach"%[op.o.id,what])
 assert(w.action(g)==what)
 w.act(g)
 if t.time>0.:
  assert(ops.hold.what==what)
  tick(t.time+.1)
 assert(ops.hold.is_empty())

func won(op,more=0):
 assert(z.jobs.has(op.o.id),"%s is not done"%op.o.id)
 assert(z.credits(0)>=Story.pay(op.o.id)+more)
 assert(g.hangar.banner.begins_with("COMMANDER CAUGHT" if op.o.kind=="boss" else "MISSION DONE"))

# What the display shows while it runs must not fail.
func display(op):
 assert(op.orders(g)!="" and op.brief()!="" and op.title()!="")
 assert(op.goal(g).is_finite())
 for bar in op.bars(g): assert(bar.size()==3)
 for dot in op.dots(g): assert(dot.size()==2)
 op.area(g)

func of(kind:String) -> Array: return ops.ops.filter(func(op): return op.o.kind==kind)

func points_for(region:int) -> Array:
 var list=[]
 for o in Story.OPS:
  if o.region!=region or o.kind=="boss": continue
  if Story.points(region,Dictionary(list.reduce(func(a,id): a[id]=true; return a,{})))>=Story.NEED: break
  list.append(o.id)
 return list

# ---- Places ----

func places():
 assert(ops.unplaced.is_empty(),str(ops.unplaced))
 assert(ops.ops.size()==34 and Story.ids().size()==35)
 var seen={}
 for op in ops.ops:
  assert(not seen.has(op.o.id))
  seen[op.o.id]=true
  assert(op.root.get_child_count()>0 or op.o.kind in ["boat","boss"],op.o.id)
  # Far enough from the strongholds and from each other that two never run into one another.
  for rank in h.layouts: assert(op.apart(op.center,h.layouts[rank].center)>150.,"%s beside rank %d"%[op.o.id,rank])
  for other in ops.ops: if other!=op: assert(op.apart(op.center,other.center)>200.,"%s beside %s"%[op.o.id,other.o.id])
  for y in m.yards: assert(op.apart(op.center,y.center)>140.,"%s beside a yard"%op.o.id)
  for post in op.posts: if h.KINDS[post.kind].has("foot"): assert(post.pos.y>.5 and (op.o.kind=="dam" or g.height(post.pos.x,post.pos.z)>.5))
 for kind in Story.KINDS: assert(not of(kind).is_empty(),kind)
 for r in Story.REGIONS.size():
  var sum=0
  for o in Story.OPS: if o.region==r: sum+=Story.worth(o)
  assert(sum>=Story.NEED+3)
 print("PASS 34 missions of 14 kinds stand clear of each other, and each region has more than enough")

# ---- Each kind ----

func hunt():
 for op in of("hunt"):
  fresh()
  fly(op,0.,0.,35.)
  assert(awake(op) and op.left(g)==9)
  tick(4.)
  # From the air nobody can be picked out, and nobody shoots.
  assert(not h.sites[op.key].alert and h.sites[op.key].units.all(func(u): return op.screened(g,u)) and h.marks(g).is_empty())
  assert(op.orders(g)=="LAND, THEN SEARCH ON FOOT")
  stand(op.spot(g,0.,0.))
  tick(.2)
  var weak=op.signal_now(g)
  display(op)
  for i in 3:
   stand(op.spot(g,op.SPOTS[i][0]+9.,op.SPOTS[i][1]))
   tick(.3)
   if i==0: assert(op.signal_now(g)>weak+.2)
   assert(op.dots(g).size()>0)
   for u in op.alive(op.teams[i]): strike(op,u)
   tick(.2)
  won(op)
 print("PASS a forest hunt hides from the air and is won on foot")

func fire():
 for op in of("fire"):
  fresh()
  fly(op,0.,0.,45.)
  assert(awake(op) and op.guests.size()==3)
  tick(8.)
  assert(g.blaze.fires.size()>=6)
  # Flames stand all the way round them, on dry land, and none among them.
  assert(op.wall.is_visible_in_tree() and op.power>.9)
  var around={}
  for i in op.TONGUES:
   var q:Vector3=op.card(i)[0].origin-op.center
   var far=Vector2(q.x,q.z).length()
   assert(far>op.wide()*.9 and far<op.FIRST*1.5,"%.1f of %.1f"%[far,op.wide()])
   if op.card(i)[1].g>.9: around[int(Vector2(q.x,q.z).angle()/TAU*12.+12.)%12]=true
  assert(around.size()==12,str(around.keys()))
  var before=op.wide()
  display(op)
  settle_down(op.spot(g,2.,3.))
  assert(till(op.all_in,20.),"aboard %d"%op.aboard())
  assert(op.wide()<before)
  tick(.5)
  assert(not z.jobs.has(op.o.id))
  fly(op,160.,0.,40.)
  won(op)
  tick(6.)
  assert(not op.wall.visible,"It burns on after the mission")
  # Nobody comes: they get away by themselves, and it starts again.
  fresh()
  fly(op,0.,0.,45.)
  tick(op.LASTS+15.)
  assert(not z.jobs.has(op.o.id) and op.wait>0. and not awake(op))
  tick(19.)
  assert(awake(op) and op.clock<5. and op.guests.size()==3)
 print("PASS three soldiers are flown out of a wildfire, or it starts again")

func depot():
 for op in of("depot"):
  fresh()
  fly(op,0.,0.,30.)
  assert(op.stacks(g).size()==4)
  display(op)
  var far=op.stacks(g).slice(0,2)
  for u in far: strike(op,u)
  tick(.2)
  assert(op.stacks(g).size()==2 and not z.jobs.has(op.o.id))
  clear_out(op,func(u): return u.kind=="depot")
  for i in 2: job(op,"PLANT CHARGE")
  assert(op.planted.size()==2)
  display(op)
  stand(op.spot(g,0.,40.))
  tick(op.FUSE+.3)
  won(op)
  assert(op.scars.all(func(s): return s.visible))
 print("PASS a depot burns from rockets or from charges set by hand")

func post():
 for op in of("post"):
  fresh()
  # Before it is ours, its pad does nothing.
  var id=g.WorldZones.POST+op.index
  assert(not z.pad_unlocked(id,g.stage) and g.travel_blocker(id)!="")
  fly(op,0.,0.,30.)
  display(op)
  clear_out(op)
  tick(.2)
  assert(op.step==1 and not z.jobs.has(op.o.id),"%s step %d left %d %s"%[op.o.id,op.step,op.left(g),h.sites[op.key].units.filter(func(u): return u.core and u.hp>0).map(func(u): return u.kind)])
  job(op,"RAISE FLAG")
  won(op)
  assert(op.flags[0].own and z.pad_unlocked(id,g.stage))
  assert(ops.allies.friends.filter(func(f): return f.of==op).size()==4)
  # Patrols and convoys leave the road alone.
  fly(op,300.,300.,60.)
  assert(z.service_pad_at(op.pad(g)+Vector3.UP*1.2,g.stage)==id)
  assert(ops.listed(g).has(op))
  g.craft.position=g.HQ+Vector3.UP*1.2 if "HQ" in g else Vector3(0.,2.,0.)
  # Still ours on another day.
  h.reset()
  ops.reset()
  ops.quiet=1e9
  fly(op,0.,0.,30.)
  assert(not awake(op) and op.flags[0].own and ops.allies.friends.filter(func(f): return f.of==op).size()==4)
 print("PASS nine checkpoints change hands and stay ours: a flag, guards, and a pad")

func officer():
 for op in of("officer"):
  fresh()
  fly(op,0.,0.,30.)
  display(op)
  clear_out(op,func(u): return u==op.chief)
  g.craft.position=op.chief.node.position+Vector3(0.,18.,0.)
  tick(.2)
  assert(op.caught)
  job(op,"QUESTION")
  won(op)
  for other in of("hideout"): if other.o.region==op.o.region: assert(other.sure(g) and other.area(g).is_empty())
 # Left alone with the alarm on, the officer drives off. Stopping the car ends that.
 var rode=0
 for op in of("officer"):
  if op.road.gap>160.: continue
  fresh()
  fly(op,0.,0.,40.)
  h.sound_alarm(g,h.sites[op.key])
  for i in 40:
   g.craft.position.y=op.center.y+55.
   h.sites[op.key].calm=0.
   tick(.5)
   if op.car!=null: break
  assert(op.car!=null,op.o.id)
  rode+=1
  display(op)
  var from=op.car.node.position
  tick(2.)
  assert(op.apart(op.car.node.position,from)>6.)
  assert(op.tasks(g).is_empty())
  strike(op,op.car)
  tick(.3)
  assert(op.caught and not z.jobs.has(op.o.id))
  clear_out(op,func(u): return u==op.chief)
  tick(1.)
  job(op,"QUESTION")
  won(op)
  # Or they reach the end of the road.
  if rode>1: continue
  fresh()
  fly(op,0.,0.,40.)
  op.drive_off(g)
  op.car.along=op.car.length-1.
  g.craft.position=op.car.node.position+Vector3(150.,60.,0.)
  tick(.2)
  assert(op.wait>0. and not z.jobs.has(op.o.id))
 assert(rode>=2)
 # Blown up with everything else: no answers.
 var op=of("officer")[0]
 fresh()
 fly(op,0.,0.,30.)
 op.chief.hp=0
 tick(.1)
 assert(op.wait>0. and not z.jobs.has(op.o.id))
 print("PASS an officer gives up, runs for a car or dies, and only talking to them counts")

func crops():
 for op in of("crops"):
  fresh()
  fly(op,0.,0.,35.)
  display(op)
  var green=op.patches[0].node.mesh
  g.meadow.char_ground(op.patches[0].p,1.)
  clear_out(op)
  # Fire runs through one field, and stops at the path to the next.
  for plot in op.PLOTS.slice(0,2):
   stand(op.spot(g,plot[0]+5.,plot[1]))
   job(op,"SET FIRE")
  assert(op.burnt()>0.)
  fly(op,0.,30.,45.)
  assert(till(func(): return op.burnt()>.3,60.),"%.2f"%op.burnt())
  tick(1.)
  assert(h.sites[op.key].units.filter(func(u): return u.hp>0).size()>=3)
  # A rocket lights the far side.
  for plot in op.PLOTS: op.scorch(g,op.spot(g,plot[0],plot[1]),4.,1.)
  for shed in op.sheds: op.scorch(g,shed.p,4.,1.)
  assert(till(func(): return z.jobs.has(op.o.id),90.),"%.2f"%op.burnt())
  won(op)
  assert(op.patches[0].node.mesh!=green)
 print("PASS fire runs through the fields and the sheds, and brings soldiers")

func village():
 for op in of("village"):
  fresh()
  fly(op,0.,0.,40.)
  assert(ops.allies.friends.filter(func(f): return f.of==op).size()==4 and op.guests.size()==4)
  for i in 3:
   assert(till(func(): return op.wave_no==i+1,12.),"wave %d"%i)
   var foes=op.raiders(g)
   assert(foes.size()>=3,str(foes.size()))
   display(op)
   # They walk in.
   var far=0.
   for u in foes: far+=op.apart(u.node.position,op.center)
   tick(5.)
   var near=0.
   for u in foes: near+=op.apart(u.node.position,op.center)
   assert(near<far-10. or op.raiders(g).size()<foes.size(),"%s wave %d: %.0f to %.0f"%[op.o.id,i,far,near])
   for u in op.raiders(g): strike(op,u)
  assert(till(func(): return z.jobs.has(op.o.id),4.))
  won(op)
  # Nobody helps: the village falls, and it can be tried again.
  fresh()
  fly(op,0.,0.,200.)
  g.craft.position=op.center+Vector3(0.,200.,0.)
  for f in ops.allies.friends: f.clock=1e9
  assert(till(func(): return op.wait>0.,240.),"health %.0f wave %d"%[op.health,op.wave_no])
  assert(not z.jobs.has(op.o.id))
 print("PASS three waves walk and drive on a village, which stands or falls")

func ambush():
 for op in of("ambush"):
  for win in [true,false]:
   fresh()
   fly(op,0.,0.,30.)
   assert(op.line.size()>40)
   display(op)
   for i in 3: job(op,"PLACE CHARGE")
   stand(op.spot(g,1.,-(op.road.half+10.)))
   tick(.1)
   assert(op.step==1)
   display(op)
   tick(op.DUE+.2)
   assert(op.step==2 and op.trucks.size()>=3)
   display(op)
   if win:
    assert(till(func(): return op.trucks.any(func(u): return op.apart(u.node.position,op.on_road(g,0.))<4.),60.))
    var before=op.trucks.size()
    w.act(g)
    tick(.2)
    assert(op.trucks.size()<before,"the charges stopped nothing")
    for u in op.trucks.duplicate(): strike(op,u)
    clear_out(op)
    tick(.2)
    won(op)
   else:
    assert(till(func(): return op.wait>0.,90.))
    assert(not z.jobs.has(op.o.id) and op.mines.is_empty())
 print("PASS charges on the road stop a convoy, or it gets through")

func boat():
 for op in of("boat"):
  fresh()
  fly(op,0.,0.,40.)
  assert(awake(op) and op.ship!=null)
  g.craft.position=op.center+Vector3(0.,40.,0.)
  for i in 200:
   if op.apart(op.ship.node.position,g.craft.position)>op.SEEN+10.: break
   g.craft.position+=(g.craft.position-op.ship.node.position).slide(Vector3.UP).normalized()*4.
  assert(op.screened(g,op.ship) and op.area(g).size()==2)
  display(op)
  g.craft.position=op.ship.node.position+Vector3(30.,30.,0.)
  tick(.3)
  assert(op.found and not op.screened(g,op.ship))
  display(op)
  var from=op.ship.node.position
  for i in 30:
   g.craft.position=op.ship.node.position+Vector3(40.,40.,0.)
   tick(.2)
  assert(op.ship.pace>8. and op.ship.node.position.y<2.)
  strike(op,op.ship)
  tick(.2)
  won(op)
  fresh()
  fly(op,0.,0.,40.)
  g.craft.position=op.ship.node.position+Vector3(30.,30.,0.)
  tick(.3)
  for i in 130:
   if op.wait>0.: break
   g.craft.position=op.ship.node.position+Vector3(230.,40.,0.)
   tick(.25)
  assert(op.wait>0. and not z.jobs.has(op.o.id))
 print("PASS a runner is found at sea, chased, and sunk or lost")

func hideout():
 for op in of("hideout"):
  fresh()
  assert(op.area(g).size()==2 and op.apart(op.center,op.middle)<op.WIDE-6.)
  fly(op,90.,0.,70.)
  var far=op.signal_now()
  display(op)
  stand(op.spot(g,0.,22.))
  tick(.2)
  assert(op.seen and op.signal_now()>=far)
  clear_out(op)
  tick(.2)
  assert(op.step==1 and op.stash.visible)
  job(op,"TAKE STASH")
  won(op)
  assert(not op.stash.visible)
 print("PASS a hidden camp is found by its signal and gives up its stash")

func dam():
 for op in of("dam"):
  var id=g.WorldZones.POST+op.index
  fresh()
  fly(op,0.,0.,40.)
  # Everybody stands on the dam, not in it, and the road past them is free for a car.
  for u in h.sites[op.key].units:
   if u.spec.has("sea"): continue
   var p:Vector3=u.node.position
   assert(absf(g.impacts.solids.top(p.x,p.z,p.y+.6)-p.y)<.12,"%s at %s over %s"%[u.kind,op.frame.affine_inverse()*p,g.impacts.solids.top(p.x,p.z,p.y+.6)])
  assert(not z.pad_unlocked(id,g.stage) and not op.armed and op.bombs.size()==3)
  display(op)
  # Nobody stops the clocks: a gate goes, and the soldiers dig in again.
  h.sound_alarm(g,h.sites[op.key])
  tick(.3)
  assert(op.armed and op.orders(g).begins_with("STOP THE CLOCKS"))
  display(op)
  op.due=.5
  tick(1.)
  assert(op.wait>0. and not z.jobs.has(op.o.id))
  tick(19.)
  assert(awake(op) and not op.armed and op.safe()==0)
  # Everybody stays at their place once it starts.
  clear_out(op)
  tick(.2)
  assert(op.step==0 and op.armed)
  for i in 3: job(op,"STOP THE CLOCK")
  tick(.2)
  assert(op.step==2 and op.safe()==3 and op.orders(g)=="RAISE OUR FLAG ON FOOT")
  display(op)
  job(op,"RAISE FLAG")
  won(op)
  assert(op.flags[0].own and z.pad_unlocked(id,g.stage) and ops.allies.friends.filter(func(f): return f.of==op).size()==4)
  # The painted H is a pad from now on: land there, and travel there.
  var pad:Vector3=z.pad_point(id)
  assert(z.service_pad_at(pad+Vector3.UP*1.2,g.stage)==id)
  assert(absf(g.impacts.surface(g,op.flat(pad),pad.y+3.)-op.LEVEL)<.1)
  g.place_at(id)
  assert(g.craft.position.y>op.LEVEL+1.)
  g.garage.pad=id
  var place:Array=g.garage.parking(g)
  assert(place.size()==2 and absf(place[0].y-op.LEVEL)<.15,str(place))
  # Both roads lead up to it, and from one side to the other.
  for s in [-1.,1.]: assert(absf(g.roads.deck(op.flat(op.spot(g,s*(op.Gorge.WING+4.),.8)))-op.LEVEL)<.2)
  stand(op.spot(g,-76.,.8))
 print("PASS the dam is taken on foot, three clocks are stopped in time, and it stays ours")

func embassy():
 for op in of("embassy"):
  fresh()
  fly(op,0.,0.,40.)
  for i in op.plan().size():
   assert(till(func(): return op.wave_no==i+1,12.))
   display(op)
   tick(2.)
   for u in op.raiders(g): strike(op,u)
  tick(.3)
  assert(op.leaving and op.guests.size()==4 and op.guests.all(func(who): return who.node.visible))
  display(op)
  settle_down(op.spot(g,3.,8.))
  assert(till(func(): return op.aboard()==4,25.),"aboard %d"%op.aboard())
  display(op)
  fly(op,0.,210.,50.)
  won(op)
 print("PASS the embassy is held and its staff flown out")

func airport():
 for op in of("airport"):
  var id=g.WorldZones.POST+op.index
  fresh()
  fly(op,0.,0.,40.)
  display(op)
  for zone in op.ZONES:
   assert(op.in_zone(g,zone)>=4)
   for u in h.sites[op.key].units.duplicate(): if u.get_meta("zone","")==zone: strike(op,u)
   tick(.1)
   assert(op.told_zones.has(zone))
   if op.told_zones.size()==1: display(op)
  tick(.2)
  won(op,Story.CLEAN_PAY)
  assert(z.jobs.has(op.o.id+Story.CLEAN) and z.pad_unlocked(id,g.stage) and op.flags[0].own)
  # Too slow: the planes roll, and the first one is gone.
  fresh()
  fly(op,0.,0.,40.)
  h.sound_alarm(g,h.sites[op.key])
  var p=op.planes[0]
  for i in 400:
   h.sites[op.key].calm=0.
   g.craft.position=op.center+Vector3(0.,70.,0.)
   tick(.25)
   if p.state==3 and p.at<-20.: assert(p.unit.node.position.y>op.center.y+.5)
   if p.state==4: break
  assert(p.state==4 and op.escaped==1,"state %d"%p.state)
  # The second is stopped on the ground.
  for i in 200:
   if op.planes[1].state>=1: break
   h.sites[op.key].calm=0.
   tick(.25)
  assert(op.planes[1].state>=1)
  display(op)
  strike(op,op.planes[1].unit)
  clear_out(op)
  tick(.3)
  won(op)
  assert(not z.jobs.has(op.o.id+Story.CLEAN))
 print("PASS the airfield is cleared in three parts, and planes that leave cost the bonus")

# ---- Commanders ----

func meet(id:String):
 var o=Story.find(id)
 var jobs=[]
 if o.region>=0: jobs=points_for(o.region)
 else: jobs=Story.REGIONS.map(func(r): return r.boss)
 fresh(jobs.slice(0,-1))
 var op=ops.find(id)
 fly(op,0.,0.,60.)
 assert(not awake(op) and not ops.open(g,op),"%s is out too early"%id)
 fresh(jobs)
 fly(op,0.,0.,60.)
 assert(awake(op) and ops.open(g,op))
 display(op)
 return op

func arrest(op):
 assert(op.step==9,"%s has not given up"%op.o.id)
 display(op)
 for i in 60:
  tick(.1)
 clear_out(op,func(u): return u==op.chief)
 job(op,"ARREST")
 won(op)
 assert(Story.prints(z.jobs)>0 and z.blueprints()>0)

func varga():
 var op=meet("op/varga")
 assert(op.machine.spec.boss=="THE HARVESTER")
 var from=op.machine.node.position
 tick(4.)
 assert(op.apart(op.machine.node.position,from)>5.)
 # The crew leaves a burning machine alive, and that counts.
 strike(op,op.machine)
 tick(.4)
 arrest(op)
 print("PASS the Harvester drives round her farm until she is beaten")

func renk():
 var op=meet("op/renk")
 assert(op.machine!=null and h.guarded(h.sites[op.key],op.machine))
 assert(op.orders(g)=="DESTROY THE SHIP'S GUNS")
 for u in h.sites[op.key].units.duplicate(): if u.host==op.machine: strike(op,u)
 tick(.2)
 assert(not h.guarded(h.sites[op.key],op.machine) and op.orders(g)=="SINK THE FERRYMAN'S SHIP")
 strike(op,op.machine)
 tick(.4)
 assert(op.step==9 and op.raft!=null and op.figure!=null)
 display(op)
 # Hovering low over the raft picks him up. Passing high does not.
 clear_out(op)
 g.speed=Vector3.ZERO
 g.craft.position=op.raft.position+Vector3(0.,30.,0.)
 tick(4.)
 assert(op.holding==0.)
 for i in 40:
  g.craft.position=op.raft.position+Vector3(2.,5.,0.)
  tick(.1)
 won(op)
 print("PASS the Ferryman loses his guns, his ship and his freedom")

func krow():
 var op=meet("op/krow")
 assert(op.machine.spec.has("air"))
 var full=op.machine.full
 h.struck(g,op.machine,ceili(full*.5),op.machine.node.position,false)
 tick(.2)
 assert(op.waves==1 and h.sites[op.key].units.filter(func(u): return u.kind=="scout").size()==2)
 strike(op,op.machine)
 tick(.5)
 arrest(op)
 print("PASS the Falconer calls two more and is shot down")

func architect():
 var op=meet("op/architect")
 assert(op.chief==null)
 for u in op.need.duplicate(): strike(op,u)
 tick(.3)
 assert(op.waves==1 and op.chief!=null)
 display(op)
 # Cannot be killed, only worn down.
 strike(op,op.chief)
 tick(.3)
 assert(op.chief.bound and op.chief.hp==1)
 arrest(op)
 print("PASS the Architect comes out once the guards are down")

func moreno():
 var op=meet("op/moreno")
 for u in op.need.duplicate(): strike(op,u)
 tick(.3)
 assert(op.waves==1 and op.machine.spec.boss=="THE GENERAL'S GUNSHIP")
 display(op)
 strike(op,op.machine)
 tick(.4)
 assert(op.waves==2 and op.chief!=null)
 display(op)
 strike(op,op.chief)
 tick(.3)
 arrest(op)
 assert(ops.sparks>0. and ops.summary(g).begins_with("General Moreno is under arrest"))
 tick(3.)
 print("PASS the General loses his walls, his gunship and his palace")

# ---- The story ----

func campaign():
 fresh()
 var heard=[]
 # Any region first. Points count, an officer for two.
 for r in [2,0,3,1]:
  var boss=ops.find(Story.REGIONS[r].boss)
  assert(not ops.open(g,boss))
  var sum=0
  for op in ops.ops:
   if op.o.region!=r or op==boss: continue
   g.radio.clear()
   ops.complete(g,op,"","op_done")
   sum+=Story.worth(op.o)
   assert(Story.points(r,z.jobs)==sum)
   assert(ops.open(g,boss)==(sum>=Story.NEED))
   for line in g.radio.queue: heard.append(line.channel)
  g.radio.clear()
  ops.complete(g,boss,"","boss_done")
  for line in g.radio.queue: heard.append(line.channel)
  assert(ops.progress(g,r).contains("is free of"))
 for who in ["varga","renk","krow","architect","moreno"]: assert(who in heard,who)
 var last=ops.find(Story.LAST)
 assert(ops.open(g,last) and Story.beaten(z.jobs)==4)
 assert(z.blueprints()==4)
 ops.complete(g,last,"","boss_done")
 assert(z.blueprints()==7)
 var sum=Story.CLEAN_PAY if z.jobs.has("op/dustwing"+Story.CLEAN) else 0
 for o in Story.OPS: sum+=Story.pay(o.id)
 assert(z.credits(0)==sum,"%d %d"%[z.credits(0),sum])
 print("PASS regions in any order, four commanders, then the General: %d CR and 7 blueprints"%sum)

func calls():
 fresh()
 ops.quiet=.5
 g.craft.position=Vector3(900.,120.,-700.)
 tick(1.)
 assert(z.spotted.has(Story.LAST))
 g.radio.clear()
 ops.quiet=.2
 tick(.5)
 assert(g.radio.now.channel=="hq")
 # Headquarters is quiet while a mission is tracked.
 g.radio.clear()
 ops.track(g,"op/mill-hamlet")
 ops.quiet=.2
 tick(1.)
 assert(g.radio.now.is_empty() and ops.current(g).o.id=="op/mill-hamlet")
 # What the pilot flies into comes before what is tracked.
 fly(ops.find("op/duskleaf-fields"),0.,0.,60.)
 tick(.1)
 assert(ops.current(g).o.id=="op/duskleaf-fields")
 # Nothing of this while the first story still runs.
 fresh()
 g.sortie_complete=false
 ops.quiet=.1
 fly(ops.find("op/duskleaf-fields"),0.,0.,60.)
 tick(1.)
 assert(not awake(ops.find("op/duskleaf-fields")) and ops.current(g)==null and ops.listed(g).is_empty() and z.spotted.is_empty())
 g.sortie_complete=true
 print("PASS headquarters explains the campaign and offers the closest mission")

func map():
 fresh()
 var a=g.atlas
 a.open(g)
 a.layer=0
 a.zoom=1.
 var signs=a.every_symbol(g).filter(func(i): return i.kind=="op")
 assert(signs.size()==29,str(signs.size()))
 for sign in signs:
  a.cursor=sign.p
  a.selection=-1
  var card=a.facts(g)
  assert(card.has("op") and card.rows.size()>=2 and card.rows.any(func(row): return "CR" in row[0]),sign.op.o.id)
 a.close(g)
 var signed=0
 for op in of("hideout"): assert(not ops.mark(g,op).is_equal_approx(op.flat(op.center)))
 print("PASS every open mission has a sign and a card on the map")

func saves():
 fresh(points_for(0)+["op/varga","op/dustwing","op/dustwing"+Story.CLEAN])
 ops.track(g,"op/mill-hamlet" if not z.jobs.has("op/mill-hamlet") else "op/green-silence")
 var held=z.jobs.duplicate()
 var goal=ops.tracked
 # Who has finished the first story has broken its guns.
 for pair in z.EMPLACEMENTS: for id in pair: z.destroyed[id]=true
 g.checkpoint_path=fixture
 assert(g.save_checkpoint()==OK)
 var money=z.credits(0)
 z.jobs.clear()
 z.tracked=""
 g.restore_checkpoint()
 ops.reset()
 tick(.05)
 assert(z.jobs==held,"%s / %s"%[z.jobs.keys(),held.keys()])
 assert(ops.tracked==goal and z.credits(0)==money and z.blueprints()==1,"%s %s %d %d %d"%[ops.tracked,goal,z.credits(0),money,z.blueprints()])
 # A commander without the work before, or a bonus without its mission, is not a save of this game.
 for bad in [["op/varga"],["op/dustwing/clean"],["op/moreno"],["op/nobody"]]:
  var data=JSON.parse_string(FileAccess.get_file_as_string(fixture))
  data.jobs=bad
  var file=FileAccess.open(fixture,FileAccess.WRITE)
  file.store_string(JSON.stringify(data))
  file.close()
  assert(z.read_checkpoint(fixture).is_empty(),str(bad))
 DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture))
 # When the phone cannot save, the mission waits and tries again.
 fresh()
 var op=of("hideout")[0]
 fly(op,0.,20.,30.)
 clear_out(op)
 tick(.2)
 g.checkpoint_path="user://no-such-folder/x.json"
 job(op,"TAKE STASH")
 assert(not z.jobs.has(op.o.id) and op.retry>0. and op.stash.visible)
 g.checkpoint_path=""
 tick(4.2)
 job(op,"TAKE STASH")
 assert(z.jobs.has(op.o.id))
 print("PASS the campaign survives a save, and bad saves are refused")
