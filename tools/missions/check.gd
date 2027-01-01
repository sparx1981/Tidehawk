extends SceneTree

# The nine walled bases: where they stand, what guards notice, the three kinds of job, pay, saves and the radio.
# Run: godot --headless --fixed-fps 60 -s tools/missions/check.gd
const STEP=1./60.
var g
var h
var m
var w
var z
var fixture="user://missions-check.json"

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
 places()
 rounds()
 eyes()
 ears()
 sabotage()
 plans()
 rescue()
 alarm()
 leaving()
 breach()
 calls()
 map()
 saves()
 g.queue_free()
 await process_frame
 quit()

func fresh():
 w.active=false
 g.checkpoint_path=""
 h.reset()
 for ledger in [z.destroyed,z.liberated,z.jobs,z.spotted,z.collected_black_boxes,z.modules]: ledger.clear()
 z.loadout=z.Armory.empty()
 z.waypoint=null
 g.stage=3
 g.sortie_complete=true
 g.state=""
 g.hp=100.
 g.fuel=60.
 g.speed=Vector3.ZERO
 g.trial.reset()
 g.sky.reset(11.,"clear")
 g.salvage.restore(g)
 m.reset(g)
 m.random.seed=5
 h.random.seed=5
 m.quiet=1e9
 m.taught=true
 g.player=g.craft
 g.craft.position=Vector3(900.,300.,900.)

func tick(seconds:float): for i in roundi(seconds/STEP): h.advance(g,STEP)

# On foot at a spot of the yard, looking at another.
func stand(y,x:float,at_z:float,look=Vector2.ZERO):
 var p=m.world(g,y,x,at_z)
 if not w.active:
  w.feet=p
  w.begin(g,0.)
  w.taught=true
 move(Vector3(p.x,w.floor_at(g,p.x,p.z,p.y+.3),p.z))
 var to=m.world(g,y,look.x,look.y)-w.feet
 w.yaw=atan2(-to.x,-to.z)
 w.velocity=Vector3.ZERO
 w.health=100.
 g.craft.position=y.frame*Vector3(-2.,0.,70.)
 g.craft.position.y=g.height(g.craft.position.x,g.craft.position.z)+2.

func move(p:Vector3):
 w.feet=p
 w.grounded=true
 w.place()

func ready_yard(i:int,guards=true):
 fresh()
 var y=m.yards[i]
 m.wake(g,y)
 while not m.surveyed(y): m.map_out(g,y)
 if not guards: for u in h.sites[y.key].units: u.hp=0; u.node.hide(); u.down=0.
 stand(y,-2.,24.)
 return y

# Walks on the guards' own map, at the pace given.
func go(y,x:float,at_z:float,pace=3.) -> bool:
 var path=m.route(y,w.feet,m.world(g,y,x,at_z))
 for p in path:
  while m.apart(w.feet,p)>.05:
   var q=w.feet.move_toward(Vector3(p.x,w.feet.y,p.z),pace*STEP)
   q.y=w.floor_at(g,q.x,q.z,w.feet.y+.1)
   move(q)
   h.advance(g,STEP)
 return not path.is_empty() and m.apart(w.feet,m.world(g,y,x,at_z))<1.6

func walk_out(y,to:Vector3,pace=3.):
 while m.apart(w.feet,to)>.1:
  var q=w.feet.move_toward(Vector3(to.x,w.feet.y,to.z),pace*STEP)
  q.y=w.floor_at(g,q.x,q.z,w.feet.y+.3)
  move(q)
  h.advance(g,STEP)

# Presses the button and stays until it is done.
func job(what:String) -> bool:
 if m.action(g)!=what: return false
 assert(w.action(g)==what)
 w.act(g)
 assert(m.hold.what==what)
 tick(m.SECONDS[what]+.1)
 return m.hold.is_empty()

func places():
 fresh()
 var ids=z.Sidework.bases()
 assert(ids.size()==9 and z.Sidework.jobs().size()==15 and m.yards.size()==9)
 var kinds={}
 for i in 9:
  var y=m.yards[i]
  kinds[y.job.work]=kinds.get(y.job.work,0)+1
  assert(m.KEY+i==y.key and h.Site!=null and z.Sidework.pay(ids[i])==600 and z.Sidework.pay(ids[i]+"/hidden")==300)
  var low=INF
  var high=-INF
  for x in range(-12,13,3):
   for n in range(-10,11,2):
    var p=m.world(g,y,x,n)
    low=minf(low,p.y)
    high=maxf(high,p.y)
    assert(g.roads.deck(Vector2(p.x,p.z))<=0.)
  assert(high-low<2.6 and low>1.,"%s %.1f to %.1f"%[y.job.name,low,high])
  assert(y.road.size()>6 and y.lane<80.,"%s road %d at %.0f"%[y.job.name,y.road.size(),y.lane])
  # No tree or rock stands in the yard.
  for item in g.forest.decode(Vector2i((Vector2(y.center.x,y.center.z)/40.).floor())):
   var q=y.frame.affine_inverse()*item[0].origin
   assert(absf(q.x)>12.5 or absf(q.z)>10.5,"tree in %s"%y.job.name)
  # Far from the big garrisons, so the two never mix.
  for rank in h.layouts: assert(h.flat(y.center,h.layouts[rank].center)>h.layouts[rank].radius+30.)
  m.wake(g,y)
  while not m.surveyed(y): m.map_out(g,y)
  assert(h.sites[y.key].units.size()==clampi(4+(y.job.level-3)/2,5,8))
  var gate=m.world(g,y,-2.,14.)
  for stops in y.plan.rounds:
   for s in stops:
    var path=m.route(y,gate,m.world(g,y,s[0],s[1]))
    assert(m.apart(path[-1],m.world(g,y,s[0],s[1]))<1.6)
  # Every task has a free spot within reach, with nothing in between.
  for item in m.tasks(y):
   var path=m.route(y,gate,item.spot)
   stand(y,0.,0.)
   move(Vector3(path[-1].x,w.floor_at(g,path[-1].x,path[-1].z,item.spot.y),path[-1].z))
   for u in h.sites[y.key].units: u.hp=0
   var found=m.chance(g)
   assert(not found.is_empty() and found.what==item.what,"%s %s"%[y.job.name,item.what])
  h.retire(y.key)
 assert(kinds=={"power":3,"plans":3,"prisoners":3})
 print("PASS nine bases on level, open ground beside a road, and every task can be reached on foot")

func rounds():
 var y=ready_yard(1)
 stand(y,-2.,70.)
 var site=h.sites[y.key]
 var far={}
 var was={}
 for u in site.units: far[u]=0.; was[u]=u.node.position
 for i in 2400:
  h.advance(g,STEP)
  for u in site.units:
   far[u]+=m.apart(u.node.position,was[u])
   assert(m.apart(u.node.position,was[u])<.2) # Far guards move every seventh step.
   was[u]=u.node.position
   var at=m.cell(y,u.node.position)
   assert(u.node.position.y>.5 and not(y.grid.is_point_solid(at) and m.free_cell(y,at)==m.NOWHERE))
 assert(not site.alert and site.units.all(func(u): return far[u]>6.),"alert %s walked %s"%[site.alert,far.values()])
 print("PASS guards walk their rounds for forty seconds and stay calm")

func eyes():
 # Everyone else is sent home, so one pair of eyes remains.
 var y=ready_yard(1)
 var site=h.sites[y.key]
 var u=site.units[0]
 for other in site.units: if other!=u: other.hp=0; other.down=0.
 u.beat.stops=PackedVector3Array()
 var put=func(u,facing_player:bool,gap:float):
  u.node.position=m.world(g,y,-2.,15.)
  u.beat.mind=0.
  u.beat.path=PackedVector3Array()
  stand(y,-2.,15.+gap)
  var to:Vector3=w.feet-u.node.position
  u.node.rotation.y=atan2(-to.x,-to.z)+(0. if facing_player else PI)
  u.beat.gaze=u.node.rotation.y
  u.beat.wait=99.
 put.call(u,true,7.)
 var t=0.
 while not site.alert and t<8.: h.advance(g,STEP); t+=STEP
 assert(site.alert and t>.3 and t<4.,"seen after %.1f s"%t)
 var near=t
 h.retire(y.key)
 y=ready_yard(1)
 site=h.sites[y.key]
 u=site.units[0]
 for other in site.units: if other!=u: other.hp=0; other.down=0.
 u.beat.stops=PackedVector3Array()
 # Further away takes longer. Standing still behind a back is never noticed.
 put.call(u,false,7.)
 tick(3.)
 assert(not site.alert and u.beat.mind<.05,"%s %.2f"%[site.alert,u.beat.mind])
 # First a stare, then a walk over.
 put.call(u,true,11.)
 tick(1.)
 assert(u.beat.mind==0.) # Too far to make out someone who stands still.
 t=0.
 while u.beat.mind<.35 and t<12.:
  w.velocity=Vector3(w.WALK,0.,0.)
  h.advance(g,STEP)
  t+=STEP
 assert(t<12. and not site.alert,"mind %.2f"%u.beat.mind)
 # Out of sight again: the guard calms down.
 stand(y,-2.,90.)
 tick(12.)
 assert(u.beat.mind<.05 and not site.alert)
 # From behind, one press puts a guard to sleep. Nobody hears it.
 put.call(u,false,1.3)
 assert(w.action(g)=="KNOCK OUT")
 w.act(g)
 assert(u.hp==0 and not site.alert and u.down>20.)
 # In front it does not work.
 u.hp=2
 put.call(u,true,1.3)
 assert(w.action(g)!="KNOCK OUT")
 print("PASS a guard needs %.1f s to be sure at 7 m, notices nothing behind, and can be knocked out from there"%near)

func ears():
 var y=ready_yard(2)
 var site=h.sites[y.key]
 stand(y,-2.,40.)
 # Running right outside the fence draws attention, walking does not.
 var u=site.units[1]
 var spot=(y.frame.affine_inverse()*u.node.position)
 u.beat.stops=PackedVector3Array()
 u.beat.wait=99.
 stand(y,spot.x+1.,-16.) if spot.z<0. else stand(y,spot.x+1.,spot.z+5.)
 w.velocity=Vector3.ZERO
 u.node.rotation.y=atan2(-(u.node.position-w.feet).x,-(u.node.position-w.feet).z)
 u.beat.gaze=u.node.rotation.y
 m.notices(g,site,u,1.,.2)
 assert(u.beat.mind==0.)
 w.velocity=Vector3(5.5,0.,0.)
 for i in 30: m.notices(g,site,u,1.,.1)
 assert((u.beat.mind>.5 and u.beat.mind<.7) or m.apart(u.node.position,w.feet)>7.5)
 # Two shots nearby settle it. A blast does so at once.
 for other in site.units: other.beat.mind=0.
 m.hear(g,w.feet,34.,.55)
 assert(not site.alert)
 m.hear(g,w.feet,34.,.55)
 assert(site.alert)
 h.retire(y.key)
 y=ready_yard(2)
 m.hear(g,y.center,40.,1.)
 assert(h.sites[y.key].alert)
 # A body on the ground worries whoever looks at it.
 h.retire(y.key)
 y=ready_yard(2)
 site=h.sites[y.key]
 stand(y,-2.,90.)
 var a=site.units[1]
 var b=site.units[2]
 for other in site.units: if other!=a and other!=b: other.hp=0; other.down=0.
 b.node.position=m.world(g,y,-1.,-7.)
 a.node.position=m.world(g,y,-1.,-2.)
 a.node.rotation.y=y.turn
 a.beat.stops=PackedVector3Array()
 m.knock_out(g,y,b)
 for i in 20: m.notices(g,site,a,1.,.1)
 assert(a.beat.mind>.9)
 print("PASS running, shots, blasts and a body on the ground all raise suspicion")

func sabotage():
 var y=ready_yard(0,false)
 tick(.2)
 assert(y.told and z.spotted.has(y.job.id) and m.orders(g,y.key)=="PLANT CHARGES  0 / 2")
 var before=z.credits(0)
 for i in 2:
  var spot=y.gens[i].spot
  var q=y.frame.affine_inverse()*spot
  assert(go(y,q.x,q.z+1.3))
  assert(job("PLANT CHARGE"),"charge %d, offered %s"%[i,m.action(g)])
 assert(y.goal and y.fuse>20. and m.orders(g,y.key).begins_with("GET CLEAR"))
 assert(y.gens.all(func(gen): return gen.charge!=null))
 assert(go(y,-2.,18.,5.))
 walk_out(y,y.frame*Vector3(-2.,0.,58.),5.)
 assert(not z.jobs.has(y.job.id) or y.blown)
 tick(25.)
 assert(y.blown and not y.powered and z.jobs.has(y.job.id) and z.jobs.has(y.job.id+"/hidden"))
 assert(z.credits(0)-before==900 and w.health==100.)
 # The site it fed gets no more help, and the base stays broken and empty.
 assert(m.dark(g,8) and not m.dark(g,11))
 assert(not z.spotted.has(y.job.id))
 h.reset()
 m.reset(g)
 tick(1.)
 assert(not h.sites.has(y.key) and not y.powered and y.gens[0].node.material_override==g.demolition.ashes())
 # Standing next to the charges is a bad idea.
 y=ready_yard(3,false)
 y.fuse=.05
 y.goal=true
 var s=y.frame.affine_inverse()*y.gens[0].spot
 stand(y,s.x,s.z+1.4)
 tick(.3)
 assert(w.health<20. or g.state!="" or not w.active,"health %.0f"%w.health)
 print("PASS two charges, twenty-two seconds and no more power, for 900 credits unseen")

func plans():
 var y=ready_yard(2,false)
 var before=z.credits(0)
 var q=y.frame.affine_inverse()*y.paper_spot
 assert(go(y,q.x,q.z+1.6))
 assert(m.orders(g,y.key)=="TAKE THE PLANS" and job("TAKE PLANS"))
 assert(not y.paper.visible and y.goal and m.orders(g,y.key)=="LEAVE THE BASE")
 # Stepping away from a job drops it.
 q=y.frame.affine_inverse()*y.switch
 assert(go(y,q.x+.9,q.z+.3) and m.action(g)=="CUT POWER")
 w.act(g)
 tick(.4)
 stand(y,-2.,0.)
 tick(.1)
 assert(m.hold.is_empty() and y.powered)
 assert(go(y,q.x+.9,q.z+.3) and job("CUT POWER"))
 assert(not y.powered and y.floods.all(func(f): return f.mesh==m.Outposts.mesh("floodlight_off")))
 # Somebody saw it this time.
 y.seen=true
 assert(go(y,-2.,18.))
 assert(not z.jobs.has(y.job.id))
 walk_out(y,y.frame*Vector3(-2.,0.,48.))
 tick(.2)
 assert(z.jobs.has(y.job.id) and not z.jobs.has(y.job.id+"/hidden") and z.credits(0)-before==600)
 assert(z.spotted.keys().any(func(id): return id in z.recorders() or id.begins_with("drop/")))
 print("PASS plans stolen and marked on the map, 600 credits when seen")

func rescue():
 var y=ready_yard(1,false)
 var q=y.frame.affine_inverse()*y.door_spot
 assert(go(y,q.x,q.z+1.3))
 var hinge=y.door.transform
 assert(job("OPEN CAGE"))
 assert(y.door.transform!=hinge and y.captives.all(func(c): return c.free))
 # Nothing blocks the way out any more.
 var sill=y.cage*Vector3(.1,.12,1.4)
 assert(w.room(g,sill,.3))
 tick(1.)
 assert(go(y,-2.,18.))
 tick(6.)
 for c in y.captives: assert(m.apart(c.node.position,w.feet)<5.,"prisoner %d is %.1f m behind"%[c.slot,m.apart(c.node.position,w.feet)])
 # Waiting until both are in: the job is not done while one is left behind.
 walk_out(y,y.frame*Vector3(-2.,0.,40.),6.)
 tick(5.)
 assert(y.captives.all(func(c): return m.apart(c.node.position,w.feet)<5.))
 # They climb into whatever the pilot drives, once it holds still.
 w.active=false
 g.player=g.craft
 g.impacts.landed=true
 g.craft.position=w.feet+Vector3(6.,1.3,0.)
 g.speed=Vector3(6.,0.,0.)
 tick(4.)
 assert(y.captives.all(func(c): return not c.aboard))
 g.speed=Vector3.ZERO
 tick(4.)
 assert(y.captives.all(func(c): return c.aboard and not c.node.visible) and m.orders(g,y.key)=="LEAVE THE BASE")
 g.craft.position=y.frame*Vector3(0.,0.,90.)+Vector3.UP*40.
 tick(.3)
 assert(z.jobs.has(y.job.id))
 g.impacts.landed=false
 # A truck will do as well.
 y=ready_yard(4,false)
 y.goal=true
 m.swing(g,y,true)
 y.trail=PackedVector3Array([y.cage*Vector3(.05,.12,.7),y.cage*Vector3(.1,0.,2.3)])
 for c in y.captives: c.free=true
 stand(y,5.,-3.)
 assert(go(y,-2.,18.))
 tick(3.)
 w.active=false
 g.rover.station(g,"badger",w.feet+Vector3(3.,0.,0.),0.)
 g.rover.enter(g)
 tick(5.)
 assert(g.rover.active and y.captives.all(func(c): return c.aboard),"%s %s"%[g.rover.active,y.captives.map(func(c): return m.apart(c.node.position,g.rover.base))])
 g.rover.leave()
 g.rover.remove(g)
 g.player=g.craft
 print("PASS two prisoners follow the pilot out of the cage and climb into the helicopter or a truck")

func alarm():
 var y=ready_yard(6)
 var site=h.sites[y.key]
 var first=site.units.size()
 stand(y,-2.,34.)
 h.sound_alarm(g,site)
 h.advance(g,STEP)
 assert(y.seen and y.siren.playing and not m.hidden(y.key))
 assert(y.fuse<0. and not y.goal) # The job goes on.
 var t=0.
 while site.units.size()==first and t<40.:
  w.health=100.
  h.advance(g,STEP)
  t+=STEP
 assert(site.units.size()==first+3 and site.waves==1)
 # They come from the road and run to the gate.
 var new=site.units.slice(first)
 var from=new.map(func(u): return m.apart(u.node.position,y.center))
 assert(from.all(func(d): return d>25.))
 for i in 480: w.health=100.; h.advance(g,STEP)
 for i in 3: if new[i].hp>0: assert(m.apart(new[i].node.position,y.center)<from[i]-6.)
 # Without power nobody answers.
 h.retire(y.key)
 y=ready_yard(6)
 site=h.sites[y.key]
 m.power(y,false)
 stand(y,-2.,34.)
 h.sound_alarm(g,site)
 for i in 2400: w.health=100.; h.advance(g,STEP)
 assert(site.units.size()==first and (y.siren==null or not y.siren.playing))
 # A site that lost its generators calls in vain too.
 fresh()
 z.jobs["job/reed-yard"]=true
 assert(m.dark(g,8) and not m.dark(g,9))
 print("PASS the alarm brings three more along the road, unless the power is out")

func leaving():
 var y=ready_yard(2,false)
 var q=y.frame.affine_inverse()*y.switch
 assert(go(y,q.x+.9,q.z+.3) and job("CUT POWER"))
 stand(y,-2.,230.)
 tick(.2)
 assert(not h.sites.has(y.key) and y.powered and y.paper.visible)
 # Losing the aircraft starts the job over.
 y=ready_yard(0,false)
 y.goal=true
 y.fuse=9.
 m.reset(g)
 assert(not y.goal and y.fuse<0. and not h.sites.has(y.key))
 print("PASS flying off or losing the aircraft puts the base back as it was")

# A rocket opens the fence. Everybody hears it.
func breach():
 var y=ready_yard(7)
 var site=h.sites[y.key]
 stand(y,20.,2.)
 var panel=null
 for node in y.root.get_children():
  if node.get_meta("piece","").begins_with("fence") and m.apart(node.position,m.world(g,y,12.,0.))<.3: panel=node
 var out=m.world(g,y,12.9,0.)+Vector3.UP
 var inside=m.world(g,y,11.,0.)+Vector3.UP
 assert(g.impacts.solids.cast(out,inside)<1.)
 g.blaze.detonate(g,m.world(g,y,12.2,0.)+Vector3.UP,g.hostiles.Armory.blast(z),g.hostiles.Armory.blast_damage(z))
 assert(g.demolition.sites[panel].clock>=0. and g.impacts.solids.cast(out+Vector3.UP*.3,inside+Vector3.UP*.3)==1.)
 g.weapons.bang.emit(out,60.)
 assert(site.alert)
 tick(1.)
 h.reset()
 g.blaze.reset()
 print("PASS a rocket brings a fence panel down and wakes the whole base")

func calls():
 fresh()
 m.quiet=.5
 g.craft.position=m.yards[4].center+Vector3(400.,80.,0.)
 tick(1.2)
 assert(m.offered==4 and z.spotted.has("job/creeper-yard") and g.radio.now.channel=="hq")
 assert(m.listed(g).size()==1)
 # Close to another one, that comes first.
 g.craft.position=m.yards[5].center+Vector3(190.,80.,0.)
 tick(.2)
 assert(m.offered==5 and m.listed(g).size()==2)
 # Short enough to read at a glance. Urgent words cut in.
 var r=g.radio
 r.clear()
 r.say("pilot","one")
 r.advance(.1)
 r.say("pilot","two")
 r.say("hq","three",true)
 assert(r.now.is_empty())
 r.advance(.1)
 assert(r.now.text=="three")
 r.say("hq","three")
 assert(r.queue.size()==1)
 r.advance(r.span("three")+.01)
 r.advance(r.GAP+.01)
 assert(r.now.text=="two")
 for file in ["res://missions.gd","res://radio.gd"]:
  for line in FileAccess.get_file_as_string(file).split("\n"):
   if not "radio.say(\"" in line: continue
   for part in line.split("\"").slice(3): if " " in part.strip_edges() and part.ends_with("."): assert(part.split(" ",false).size()<=12,part)
 # Nobody calls while the first story is still running.
 fresh()
 m.quiet=.1
 g.sortie_complete=false
 tick(1.)
 assert(m.offered<0 and z.spotted.is_empty() and m.listed(g).is_empty())
 print("PASS headquarters calls with one job at a time, in short lines")

func map():
 fresh()
 z.spotted["job/quarry-yard"]=true
 var a=g.atlas
 a.open(g)
 a.layer=0
 a.zoom=1.
 var jobs=a.every_symbol(g).filter(func(i): return i.kind=="job")
 assert(jobs.size()==1 and jobs[0].job==m.yards[5])
 a.layer=1
 assert(a.kept(g,jobs[0]))
 a.layer=4
 assert(not a.kept(g,jobs[0]))
 a.layer=0
 a.cursor=jobs[0].p
 a.selection=-1
 var card=a.facts(g)
 assert(card.title=="Quarry yard" and card.rows.any(func(row): return "600 CR" in row[0]) and a.SYMBOLS.any(func(s): return s[0]=="job"))
 a.close(g)
 z.jobs["job/quarry-yard"]=true
 assert(m.listed(g).is_empty())
 print("PASS each open job has a teal sign and a card on the map")

func saves():
 fresh()
 z.jobs["job/reed-yard"]=true
 z.jobs["job/reed-yard/hidden"]=true
 z.jobs["job/kapok-yard"]=true
 z.spotted["job/quarry-yard"]=true
 g.checkpoint_path=fixture
 assert(g.save_checkpoint()==OK)
 var money=z.credits(0)
 for ledger in [z.jobs,z.spotted]: ledger.clear()
 assert(money-z.credits(0)==1500)
 g.restore_checkpoint()
 m.reset(g)
 var full=z.credits(0)
 var held=z.jobs.duplicate()
 z.jobs.clear()
 assert(full-z.credits(0)==1500)
 z.jobs=held
 assert(z.jobs.size()==3 and z.spotted.has("job/quarry-yard"))
 assert(not m.yards[0].powered and m.yards[5].powered and m.yards[1].captives.all(func(c): return not c.node.visible))
 # A bonus without its job is not a save of this game.
 var data=JSON.parse_string(FileAccess.get_file_as_string(fixture))
 data.jobs=["job/reed-yard/hidden"]
 var file=FileAccess.open(fixture,FileAccess.WRITE)
 file.store_string(JSON.stringify(data))
 file.close()
 assert(z.read_checkpoint(fixture).is_empty())
 DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture))
 g.checkpoint_path=""
 # When the phone cannot save, the job waits and tries again.
 var y=ready_yard(2,false)
 g.checkpoint_path="user://no-such-folder/x.json"
 y.goal=true
 stand(y,-2.,50.)
 tick(.3)
 assert(not z.jobs.has(y.job.id) and y.retry>0.)
 g.checkpoint_path=""
 tick(5.)
 assert(z.jobs.has(y.job.id))
 print("PASS jobs, bonuses and broken bases survive a save")
