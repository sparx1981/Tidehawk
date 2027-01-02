extends SceneTree

# The campaign: where the 43 missions stand, and every kind of mission and every commander played to the end.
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
 var parts=["places","hunt","fire","depot","post","officer","crops","village","ambush","boat","hideout","dam","embassy","airport","silo","temple","mine","hotel","rig","prison","ship","truck","smuggler","varga","renk","krow","architect","moreno","campaign","calls","map","saves"]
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

# Walks along a few points of the mission's own axes the way a player does: over steps, through doors, not through walls.
func hike(op,path:Array) -> bool:
 for q in path:
  var p:Vector3=op.frame*Vector3(q[0],0.,q[1])
  var left=ceili(op.apart(w.feet,p)/w.WALK*2.2/STEP)+40
  while left>0 and op.apart(w.feet,p)>.4:
   left-=1
   var d:Vector3=p-w.feet
   w.yaw=atan2(-d.x,-d.z)
   w.stroll(g,Vector2(0.,-1.),STEP)
   tick(STEP)
   # Aboard a ship the point moves along.
   p=op.frame*Vector3(q[0],0.,q[1])
  if op.apart(w.feet,p)>.4:
   stopped_at=op.frame.affine_inverse()*w.feet
   return false
 return true

var stopped_at:Vector3

# Everybody on foot stands on something: not in the air, and not in the floor.
func footing(op):
 for u in h.sites[op.key].units:
  if not u.spec.has("foot"): continue
  var p:Vector3=u.node.position
  var under:float=maxf(g.atmosphere.ground_at(op.flat(p)),g.impacts.solids.top(p.x,p.z,p.y+.6))
  assert(absf(under-p.y)<.16,"%s: %s at %s over %.2f"%[op.o.id,u.kind,op.frame.affine_inverse()*p,under])
  assert(g.impacts.solids.push(p+Vector3.UP*.95,.22,0.,.7)==Vector3.ZERO,"%s: %s stands in something at %s"%[op.o.id,u.kind,op.frame.affine_inverse()*p])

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
 assert(ops.ops.size()==43 and Story.ids().size()==44)
 var seen={}
 for op in ops.ops:
  assert(not seen.has(op.o.id))
  seen[op.o.id]=true
  assert(op.root.get_child_count()>0 or op.o.kind in ["boat","boss"],op.o.id)
  # Far enough from the strongholds and from each other that two never run into one another.
  for rank in h.layouts: assert(op.apart(op.center,h.layouts[rank].center)>150.,"%s beside rank %d"%[op.o.id,rank])
  for other in ops.ops: if other!=op: assert(op.apart(op.center,other.center)>200.,"%s beside %s"%[op.o.id,other.o.id])
  for y in m.yards: assert(op.apart(op.center,y.center)>140.,"%s beside a yard"%op.o.id)
  for post in op.posts: if h.KINDS[post.kind].has("foot") and is_nan(op.stage) and not post.has("deck"): assert(post.pos.y>.5 and (op.o.kind=="dam" or g.height(post.pos.x,post.pos.z)>.5))
 for kind in Story.KINDS: assert(not of(kind).is_empty(),kind)
 for r in Story.REGIONS.size():
  var sum=0
  for o in Story.OPS: if o.region==r: sum+=Story.worth(o)
  assert(sum>=Story.NEED+3)
 print("PASS 43 missions of 22 kinds stand clear of each other, and each region has more than enough")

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

func silo():
 for op in of("silo"):
  fresh()
  fly(op,0.,0.,40.)
  footing(op)
  display(op)
  assert(op.outside(g).size()==5 and op.tasks(g).is_empty())
  # The door is shut, and the soldiers behind it cannot be seen from the air.
  stand(op.spot(g,op.DEN[0],op.DEN[1]+9.))
  assert(not hike(op,[[op.DEN[0],op.DEN[1]+2.6]]))
  assert(h.sites[op.key].units.filter(func(u): return u.inside).size()==4)
  for u in op.outside(g): strike(op,u)
  tick(.3)
  assert(op.step==1 and op.entry.open and op.orders(g).begins_with("GO INSIDE"))
  display(op)
  # Too slow: the lid slides open, the missile goes, and it can be tried again.
  op.due=.5
  tick(1.2)
  assert(op.step==3)
  tick(4.)
  assert(op.missile.visible and op.missile.position.y>op.center.y and op.lids[0].position.distance_to(op.lids[1].position)>7.)
  display(op)
  tick(6.)
  assert(op.wait>0. and not z.jobs.has(op.o.id) and not op.missile.visible)
  tick(19.)
  assert(awake(op) and op.step==0 and op.outside(g).size()==5 and not op.entry.open)
  for u in op.outside(g): strike(op,u)
  tick(3.)
  # In on foot, past the wall in the middle, to both consoles.
  stand(op.spot(g,op.DEN[0],op.DEN[1]+9.))
  assert(hike(op,[[op.DEN[0],op.DEN[1]+2.6],[op.DEN[0]-4.7,op.DEN[1]+2.4],[op.DEN[0]-4.7,op.DEN[1]-1.4],[op.DEN[0]-1.7,op.DEN[1]-1.9],[op.DEN[0]+1.7,op.DEN[1]-1.9]]),"stuck at %s"%stopped_at)
  for i in 2: job(op,"SHUT IT DOWN")
  won(op)
  assert(op.entry.open and not op.missile.visible)
 print("PASS the silo opens once its air and power are gone, and the launch is stopped inside or comes too late")

func temple():
 for op in of("temple"):
  fresh()
  fly(op,0.,0.,40.)
  footing(op)
  display(op)
  assert(op.diggers(g)==3 and op.order.size()==4)
  var at=op.dug
  tick(3.)
  assert(op.dug>at+2.)
  # Shut, until the stones are pressed in the right order.
  stand(op.spot(g,0.,6.))
  assert(not hike(op,[[0.,-6.]]))
  job(op,"READ THE TABLET")
  assert(op.known and op.orders(g).contains(op.words()))
  display(op)
  job(op,"PRESS THE "+op.order[2].to_upper())
  assert(op.pressed==0 and op.stones.all(func(s): return not s.on))
  for i in 4: job(op,"PRESS THE "+op.order[i].to_upper())
  assert(op.step==1 and op.gate.open)
  display(op)
  tick(5.)
  stand(op.spot(g,0.,6.))
  assert(hike(op,[[0.,0.],[0.,-8.],[0.,-13.]]),"stuck at %s"%stopped_at)
  job(op,"TAKE THE TREASURE")
  assert(op.step==2 and not op.idol.visible and op.left(g)>3)
  display(op)
  fly(op,0.,0.,50.)
  tick(.3)
  assert(not z.jobs.has(op.o.id))
  fly(op,op.CLEAR+12.,0.,50.)
  tick(.3)
  won(op)
  # Up the stair on the outside there is a view over the trees.
  stand(op.spot(g,18.,-12.))
  assert(hike(op,[[6.6,-12.],[4.4,-10.]]) and w.feet.y>op.gate.home.origin.y+7.5,"stuck at %s"%stopped_at)
  # The diggers win when nobody hinders them.
  fresh()
  fly(op,0.,0.,40.)
  op.dug=op.DIG-.5
  tick(1.)
  assert(op.wait>0. and not z.jobs.has(op.o.id))
 print("PASS the temple opens to four stones in the right order, and the golden sun is carried out")

func mine():
 for op in of("mine"):
  fresh()
  fly(op,0.,0.,40.)
  footing(op)
  display(op)
  assert(op.stacks(g).size()==3 and op.guests.size()==6)
  for i in 2: job(op,"OPEN CAGE")
  assert(op.freed()==2)
  assert(till(func(): return op.aboard()==6,40.),"%d of 6 got away"%op.aboard())
  display(op)
  for u in op.stacks(g): strike(op,u)
  tick(.4)
  won(op)
  # Charges on foot do it too.
  fresh()
  fly(op,0.,0.,40.)
  clear_out(op,func(u): return u.kind in op.sorts)
  for i in 3: job(op,"PLANT CHARGE")
  fly(op,0.,0.,60.)
  tick(10.)
  assert(op.stacks(g).is_empty() and not z.jobs.has(op.o.id))
  for i in 2: job(op,"OPEN CAGE")
  tick(.3)
  won(op)
 print("PASS the workers of the mine run free, and its plant goes by rocket or by charge")

func hotel():
 for op in of("hotel"):
  fresh()
  fly(op,0.,0.,40.)
  footing(op)
  display(op)
  assert(op.guests.size()==5)
  var n=h.sites[op.key].units.size()
  # In from the beach, through the hall, and into every room.
  stand(op.spot(g,0.,-5.))
  assert(hike(op,[[0.,-14.],[3.6,-18.6]]),"stuck at %s"%stopped_at)
  job(op,"UNTIE")
  assert(op.freed()==1)
  stand(op.spot(g,0.,-14.))
  w.feet.y=op.floor_of
  assert(hike(op,[[3.6,-17.1],[6.4,-17.1],[8.4,-15.]]),"stuck at %s"%stopped_at)
  for i in 4: job(op,"UNTIE")
  assert(op.freed()==5)
  display(op)
  tick(1.)
  assert(op.called and h.sites[op.key].units.size()>=n+4)
  clear_out(op)
  # They follow out the door and over the sand, and get in.
  w.feet=Vector3(w.feet.x,op.floor_of,w.feet.z)
  stand(op.at_height(8.,op.floor_of,-15.))
  assert(hike(op,[[6.4,-17.1],[3.6,-17.1],[0.,-14.],[0.,-5.],[9.,5.],[8.,18.]]),"stuck at %s"%stopped_at)
  tick(6.)
  settle_down(op.spot(g,8.,20.))
  assert(till(func(): return op.aboard()==5,45.),"%d of 5 aboard, left at %s"%[op.aboard(),op.guests.filter(func(who): return not who.aboard).map(func(who): return op.frame.affine_inverse()*who.node.position)])
  display(op)
  fly(op,0.,op.CLEAR+20.,40.)
  tick(.3)
  won(op)
 print("PASS five guests are untied in the hotel, follow the pilot out, and fly away")

func rig():
 for op in of("rig"):
  var id=g.WorldZones.POST+op.index
  fresh()
  fly(op,0.,0.,60.)
  footing(op)
  display(op)
  assert([0,1,2].map(func(n): return op.on_floor(g,n))==[5,6,2] and not z.pad_unlocked(id,g.stage))
  clear_out(op)
  # From the water up to the landing deck, all on foot.
  stand(op.at_height(6.6,0.,24.))
  w.feet.y=-.8
  w.swimming=true
  assert(hike(op,[[6.6,16.6]]) and w.feet.y>op.Offshore.STAGE-.1,"stuck at %s"%stopped_at)
  assert(hike(op,UP_RIG),"stuck at %s"%stopped_at)
  assert(absf(w.feet.y-op.Offshore.TOP)<.3,str(op.frame.affine_inverse()*w.feet))
  tick(.3)
  assert(op.step==2)
  display(op)
  job(op,"RAISE FLAG")
  won(op)
  assert(op.flags[0].own and z.pad_unlocked(id,g.stage) and ops.allies.friends.filter(func(f): return f.of==op).size()==4)
  var pad:Vector3=z.pad_point(id)
  assert(z.service_pad_at(pad+Vector3.UP*1.2,g.stage)==id and absf(g.impacts.surface(g,op.flat(pad),pad.y+3.)-op.Offshore.TOP)<.1)
  g.place_at(id)
  assert(g.craft.position.y>op.Offshore.TOP+1. and g.impacts.trouble(g)=="")
  # A boat that stops at the landing stage lets the pilot step onto it.
  w.active=false
  g.rover.station(g,"petrel",op.at_height(0.,0.,21.),op.turn+PI*.5)
  w.step_out(g)
  assert(w.active and absf(w.feet.y-op.Offshore.STAGE)<.2,"stepped out at %s"%(op.frame.affine_inverse()*w.feet))
  g.rover.remove(g)
 print("PASS the oil platform is cleared over three floors, can be climbed from the sea, and is a pad from then on")

# From the landing stage by three stairs to the landing deck.
const UP_RIG=[[5.,16.9],[-7.2,16.9],[-7.2,14.9],[1.1,14.9],[1.1,13.1],[-6.6,13.1],[-6.6,9.],[0.,9.],[0.,-11.6],[5.05,-12.],[5.05,-13.9],[14.,-13.9],[14.,-12.2],[1.,-12.2],[1.,-3.2],[13.,-3.2],[13.,-6.]]

func prison():
 for op in of("prison"):
  fresh()
  g.sky.reset(23.,"clear")
  fly(op,0.,0.,60.)
  footing(op)
  display(op)
  assert(op.guests.size()==4 and op.cells.size()==4)
  # Standing in a light too long is enough for the alarm, and then two boats put out.
  w.active=false
  stand(op.at_height(0.,op.YARD,0.))
  tick(.1)
  op.lamps[0].at=w.feet
  assert(op.lit(g))
  op.seen=op.CAUGHT
  tick(.2)
  assert(h.sites[op.key].alert and op.hunted and h.sites[op.key].units.filter(func(u): return u.kind=="boat").size()==2)
  # The other way: up the stair in the west, and the power off first.
  fresh()
  g.sky.reset(23.,"clear")
  fly(op,0.,0.,60.)
  clear_out(op)
  stand(op.at_height(-41.,0.,5.8))
  w.feet.y=-.8
  w.swimming=true
  assert(hike(op,[[-35.5,5.8],[-34.,5.2],[-24.,4.8],[-19.,4.8],[-12.,3.]]),"stuck at %s"%stopped_at)
  job(op,"CUT THE POWER")
  assert(op.dark and not op.lit(g))
  tick(.3)
  display(op)
  for i in 4: job(op,"OPEN THE CELL")
  assert(op.freed()==4)
  display(op)
  tick(2.)
  stand(op.at_height(0.,op.YARD,-7.))
  tick(5.)
  # Out through the gate and down to the jetty, where a boat waits.
  assert(hike(op,[[0.,10.],[0.,18.],[0.,26.],[0.,33.]]),"stuck at %s"%stopped_at)
  assert(w.feet.y<1.3)
  tick(6.)
  g.rover.station(g,"petrel",op.at_height(4.4,0.,31.),op.turn)
  w.climb_in(g)
  assert(till(func(): return op.aboard()==4,30.),"%d of 4 aboard, left at %s"%[op.aboard(),op.guests.filter(func(who): return not who.aboard).map(func(who): return op.frame.affine_inverse()*who.node.position)])
  display(op)
  g.rover.base=op.at_height(0.,0.,op.CLEAR+30.)
  g.rover.position=g.rover.base
  tick(.3)
  won(op)
  g.rover.remove(g)
  g.player=g.craft
 print("PASS four people leave the prison: lights and alarm, the smugglers' stair, the power, the cells and a boat")

func ship():
 for op in of("ship"):
  fresh()
  fly(op,0.,0.,60.)
  display(op)
  footing(op)
  var from:Vector3=op.center
  tick(6.)
  assert(op.apart(op.center,from)>18.)
  footing(op)
  # Down on her bow while she sails: the helicopter stays where it stands, and so does the pilot.
  var mark=Vector3(0.,op.DECK+1.4,-14.)
  g.craft.position=op.hull.transform*mark
  g.speed=Vector3.ZERO
  assert(g.impacts.trouble(g)=="",g.impacts.trouble(g))
  g.impacts.touch_down(g)
  tick(5.)
  assert((op.hull.transform.affine_inverse()*g.craft.position).distance_to(mark)<.1)
  w.feet=op.hull.transform*Vector3(3.4,op.DECK,-10.)
  w.begin(g,0.)
  tick(3.)
  assert(absf((op.hull.transform.affine_inverse()*w.feet).z+10.)<.1)
  clear_out(op,func(u): return u.kind=="officer")
  assert(hike(op,UP_SHIP),"stuck at %s"%stopped_at)
  assert((op.hull.transform.affine_inverse()*w.feet).y>op.BRIDGE-.1)
  hold_wheel(op)
  assert(op.step==1)
  display(op)
  tick(12.)
  assert(op.stopped and op.speed==0. and not z.jobs.has(op.o.id))
  clear_out(op)
  tick(.3)
  won(op)
  # Alongside in a boat there is a ladder, for swimmers as well.
  fresh()
  fly(op,0.,0.,60.)
  w.active=false
  g.rover.station(g,"petrel",op.hull.transform*Vector3(8.4,0.,8.),op.turn)
  w.step_out(g)
  assert(w.active and absf((op.hull.transform.affine_inverse()*w.feet).y-op.DECK)<.1)
  g.rover.remove(g)
  w.feet=op.hull.transform*Vector3(-7.,-.8,8.)
  w.swimming=true
  w.grounded=false
  tick(.02)
  assert(ops.action(g)=="CLIMB THE LADDER")
  w.act(g)
  assert(absf((op.hull.transform.affine_inverse()*w.feet).y-op.DECK)<.1 and not w.swimming)
 print("PASS the freighter sails with all who stand on her, can be boarded from air and sea, and stops at her wheel")

# From the landing circle aft, up the stair on the right, round the stern side and up to the bridge.
const UP_SHIP=[[3.6,-6.],[3.7,11.4],[4.35,12.],[4.35,17.5],[4.35,21.8],[-4.35,21.8],[-4.35,15.6],[-4.3,14.05],[-2.,14.05],[0.,14.3]]

func hold_wheel(op):
 tick(.02)
 assert(ops.action(g)=="TAKE THE WHEEL",str(op.hull.transform.affine_inverse()*w.feet))
 w.act(g)
 tick(1.4)

# ---- Steal and escape ----

# Gets in and drives home along the marked way like a careful player, with everybody after them.
# With mines, one is dropped whenever somebody comes close. Returns what was seen on the way.
func escape(op,mines:bool,limit=240.) -> Dictionary:
 var v=g.rover
 var seen={"most":0,"close":INF,"air":false,"block":0,"slow":INF}
 assert(op.step==0 and op.prize!=null and op.find(g).mine==false)
 display(op)
 var prize:Node3D=op.prize.node
 stand(prize.position+prize.global_basis.x*(2. if not op.afloat else -2.))
 var pick:Dictionary=g.rides.offer(g,w.USE+(1.5 if op.afloat else 0.))
 assert(not pick.is_empty() and pick.thing==op.prize,"nobody can get in")
 g.rides.take(g,pick)
 assert(v.active and v.kind==op.o.ride and g.player==v)
 var t=0.
 while t<limit and not z.jobs.has(op.o.id):
  t+=STEP
  if v.wrecked or v.hull<=0.: break
  var q:Vector3=op.den.affine_inverse()*v.base
  var top:float=v.spec.top
  var pace=top
  var aim:Vector3
  if not op.afloat and op.mine<30.:
   aim=op.frame*Vector3(0.,0.,17.) if (op.frame.affine_inverse()*v.base).z<14.5 else op.on_line(op.mine+14.)
  elif op.mine<op.marks[-1]-(150. if op.afloat else 3.) and (op.afloat or op.apart(v.base,op.den.origin)>26.): aim=op.on_line(op.mine+9.+v.velocity.length()*.7)
  elif op.afloat and not op.hatch.open and not op.watchers().is_empty():
   # Around in circles until they have given up.
   aim=op.den*Vector3(cos(t*.14)*160.,0.,260.+sin(t*.14)*160.)
  elif op.afloat:
   aim=op.den*Vector3(0.,0.,62. if q.z>70. else q.z-12.)
   pace=14. if q.z>70. else (7. if q.z>16. else 3.5)
   if not op.hatch.open and q.z<30.: pace=0.
  else:
   aim=op.den*Vector3(0.,0.,q.z-6. if absf(q.x)<1.2 else maxf(4.,q.z*.55))
   pace=6. if op.hatch.open else 0.
  if op.hatch.open and absf(q.x)<1.8 and q.z<.9: pace=-1. if op.afloat else 0.
  var d=aim-v.base
  var off=angle_difference(v.yaw,atan2(-d.x,-d.z))
  pace=minf(pace,lerpf(top,6.,smoothstep(.15,.7,absf(off))))
  v.bump_wait=maxf(0.,v.bump_wait-STEP)
  g.atmosphere.elapsed+=STEP
  v.drive(g,clampf((pace-v.velocity.length())*.6,-1.,1.),clampf(-off*2.2,-1.,1.),pace<=0. and v.velocity.length()<1.,STEP)
  g.speed=v.velocity
  v.mines.advance(g,STEP)
  g.resolve_impacts(STEP)
  tick(STEP)
  if z.jobs.has(op.o.id) or op.step==0: continue
  var near:Array=op.chasing()
  seen.most=maxi(seen.most,near.size())
  seen.air=seen.air or op.copter!=null
  if op.blocked and op.mine<op.marks[-1]*.45: seen.block=maxi(seen.block,h.sites[op.key].units.size())
  for u in near:
   var far:float=op.apart(u.node.position,v.base)
   if t>20.: seen.close=minf(seen.close,far)
   if mines and far<20. and (u.node.position-v.base).dot(v.facing())<-6. and v.mines.stock>0 and v.mines.afloat.is_empty() and v.velocity.length()>8.: v.mines.drop(g,v)
  if op.hatch.open and op.step==1 and op.apart(v.base,op.den.origin)>14.: assert(op.watchers().is_empty(),"the door opens while they look")
 seen.time=t
 return seen

func heist(id:String,mines:bool):
 fresh()
 var op=ops.find(id)
 fly(op,0.,0.,60.)
 assert(awake(op))
 var at:Vector3=op.prize.node.position
 var seen=escape(op,mines)
 var v=g.rover
 assert(z.jobs.has(id),"lost after %.0f s at %.0f m, hull %.0f"%[seen.time,op.mine,v.hull])
 won(op)
 # The hunt built up: followers, then a roadblock, then a helicopter.
 assert(seen.most>=2 and seen.close<32. and seen.block>=4 and seen.air,str(seen))
 assert(seen.time>110.)
 assert(v.active and v.kind==op.o.ride and v.hull>20.,str(v.hull))
 assert(op.chasing().is_empty() and op.apart(v.base,at)>1500.)
 # A moment later the door lets its owner out again.
 tick(7.)
 assert(op.hatch.open and op.hatch.share==1.)
 g.rover.remove(g)
 # When the game is started again it stands in there, and the door opens for whoever comes.
 fresh([id])
 var own=g.rides.rides.filter(func(r): return r.kind==op.o.ride)
 assert(own.size()==1 and own[0].node.position.distance_to(op.den.origin)<.6 and own[0].home!=null)
 assert(not op.hatch.open)
 stand(op.den*Vector3(0.,0.,9.) if not op.afloat else op.den*Vector3(0.,.9,-9.))
 tick(2.)
 assert(op.hatch.open)
 fly(op,0.,0.,60.)
 tick(1.)
 assert(not awake(op))

func truck():
 heist("op/iron-mule",true)
 # Without the truck there is no prize. It waits at the base again after a while.
 fresh()
 var op=ops.find("op/iron-mule")
 fly(op,0.,0.,60.)
 stand(op.prize.node.position+op.prize.node.global_basis.x*2.)
 g.rides.take(g,g.rides.offer(g,w.USE))
 tick(.2)
 assert(op.step==1)
 g.rover.hull=0.
 g.rover.blow_up(g)
 tick(.1)
 assert(op.step==0 and op.wait>0. and not z.jobs.has(op.o.id) and g.hostiles.notice.begins_with("THE TRUCK IS LOST"),g.hostiles.notice)
 var again=op.find(g)
 assert(not again.is_empty() and op.apart(again.p,op.home)<12.)
 # Leaving it by the road for long gives it back to them.
 fresh()
 fly(op,0.,0.,60.)
 stand(op.prize.node.position+op.prize.node.global_basis.x*2.)
 g.rides.take(g,g.rides.offer(g,w.USE))
 tick(.2)
 g.rides.leave(g)
 fly(op,0.,90.,60.)
 tick(20.)
 assert(op.step==1)
 tick(8.)
 assert(op.step==0 and g.hostiles.notice.begins_with("THEY TOOK THE TRUCK BACK"),g.hostiles.notice)
 print("PASS the armored truck is stolen, breaks through a roadblock, loses its hunters and hides in a garage")

func smuggler():
 heist("op/red-slipper",false)
 print("PASS the smugglers' boat outruns boats and a helicopter and hides in a boathouse")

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
  assert(ops.progress(g,r).contains("no longer rules the"))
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
 assert(signs.size()==38,str(signs.size()))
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
