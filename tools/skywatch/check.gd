extends SceneTree
# Rockets that lock on when you choose to fly high near a held site.
# godot --headless --fixed-fps 60 -s tools/skywatch/check.gd
const STEP=1./60.
var g
var h
var w
var z

func _initialize(): call_deferred("run")

func place(rank:int,out:float,trim:float,agl:float):
 var site=h.sites.get(rank)
 var center:Vector3=h.layouts[rank].center
 var far:float=h.layouts[rank].radius+out
 g.craft.position=center+Vector3(far,0.,0.)
 g.craft.position.y=g.flight_surface(Vector2(g.craft.position.x,g.craft.position.z))+agl
 g.altitude_trim=trim
 g.speed=Vector3.ZERO
 return site

func fresh(rank:int,out:float,trim:float,agl:float):
 h.reset()
 g.hp=100.
 g.defenses.reset(g)
 z.liberated.clear()
 z.destroyed.clear()
 # Neighbours would lock on too, so only the tested site is held.
 for other in h.layouts:
  if other!=rank: z.liberated[other]=true
 g.sky.reset(12.,"clear")
 w.taught=true
 place(rank,out,trim,agl)
 h.advance(g,STEP)
 return h.sites[rank]

# Runs until a rocket leaves or the time is up, and returns the seconds it took.
func wait_for(limit:float) -> float:
 var t=0.
 while t<limit:
  w.advance(g,h,STEP)
  t+=STEP
  if w.flying(h): return t
 return -1.

func height():
 fresh(5,30.,30.,40.)
 var t=wait_for(8.)
 assert(t>3.2 and t<4.2,"warning lasted %.2f s"%t)
 assert(h.incoming()==1 and w.lock==0.)
 # Low flying is always safe, and so is height the terrain follower added.
 for pair in [[0.,6.],[4.,17.],[30.,15.],[0.,70.],[8.9,40.]]:
  fresh(5,30.,pair[0],pair[1])
  assert(wait_for(8.)<0. and w.lock==0.,str(pair))
 # Far from the site, and above a freed one, nobody locks on.
 fresh(5,110.,30.,40.)
 assert(wait_for(8.)<0.)
 fresh(5,30.,30.,40.)
 z.liberated[5]=true
 w.look=0.
 assert(wait_for(8.)<0.)
 print("PASS a %.1f s warning up high, none when low, over terrain, far away or above freed sites"%t)

func breaks():
 fresh(5,30.,30.,40.)
 assert(wait_for(2.)<0. and w.lock>.5)
 var had:float=w.lock
 g.altitude_trim=3.
 for i in 60: w.advance(g,h,STEP)
 assert(w.lock<had-.4)
 # Smoke and the jammer hold the lock off. Night and the stealth helicopter slow it.
 fresh(5,30.,30.,40.)
 g.defenses.kind="jammer"
 g.defenses.left=20.
 assert(wait_for(8.)<0. and w.lock==0.)
 g.defenses.kind="smoke"
 g.defenses.cloud=g.craft.position
 assert(wait_for(8.)<0. and w.lock==0.)
 fresh(5,30.,30.,40.)
 var day:float=w.pace(g)
 g.sky.reset(.5)
 assert(w.pace(g)<day*.7 and w.pace(g)>=.5*.6)
 # Nobody fires during a Blueprint Run.
 fresh(5,30.,30.,40.)
 g.trial.index=1
 w.look=0.
 assert(wait_for(8.)<0.)
 g.trial.index=0
 # No team left means no rocket.
 var site=fresh(5,30.,30.,40.)
 for u in site.units: u.hp=0
 w.look=0.
 assert(wait_for(8.)<0.)
 print("PASS dropping low, smoke, jamming, night and empty sites all spoil the lock")

func chase(action:String) -> float:
 fresh(5,30.,30.,40.)
 assert(wait_for(8.)>0.)
 if action=="flares":
  for i in 20: h.fly(g,STEP)
  var bait={"p":g.craft.position+Vector3(0.,-3.,14.),"v":Vector3.ZERO,"age":0.}
  g.defenses.flares=[bait]
  g.defenses.decoy(g)
  g.defenses.flares=[]
 for i in 420:
  if action=="low":
   g.altitude_trim=maxf(0.,g.altitude_trim-8.*STEP)
   g.craft.position.y=maxf(g.flight_surface(Vector2(g.craft.position.x,g.craft.position.z))+5.,g.craft.position.y-13.*STEP)
  if action=="leave": g.craft.position.x+=minf(64.,32.*i*STEP)*STEP
  h.fly(g,STEP)
  if not w.flying(h): break
 assert(not w.flying(h))
 return 100.-g.hp

func rockets():
 var still=chase("none")
 assert(still>=20. and h.last_by=="skywatch",str(still))
 assert(h.cause()=="Shot down by a homing rocket. ")
 assert(chase("flares")==0.)
 print("PASS an ignored rocket costs %d hull, and flares lead it away. Diving: %d. Leaving: %d"%[still,chase("low"),chase("leave")])
 # One rocket at a time, with a rest between them.
 fresh(5,30.,30.,40.)
 var fired=0
 var was=false
 for i in 60*30:
  g.hp=100.
  g.state=""
  w.advance(g,h,STEP)
  h.fly(g,STEP)
  var now:bool=w.flying(h)
  if now and not was: fired+=1
  was=now
  assert(h.rounds.size()<=1)
 assert(fired>=2 and fired<=4,str(fired))
 print("PASS %d rockets in 30 s of staying high"%fired)

func everywhere():
 var covered=0
 for rank in h.layouts:
  fresh(rank,25.,40.,45.)
  if w.team(g,h)!=null: covered+=1
  else: print("no clear line at ",rank)
 assert(covered>=h.layouts.size()-1)
 print("PASS rocket teams watch %d of %d sites from the east"%[covered,h.layouts.size()])

func run():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 g.stage=3
 g.sortie_complete=true
 g.state=""
 h=g.hostiles
 w=h.skywatch
 z=g.world_zones
 height()
 breaks()
 rockets()
 everywhere()
 g.queue_free()
 await process_frame
 quit()
