extends SceneTree
# The patrol boat: model, moorings, buying, sailing, shores, getting out, fights, loss and display.
# godot --headless --fixed-fps 60 -s tools/boats/check.gd
const STEP=1./60.
const ID="petrel"
const SEA=Vector3(0.,0.,160.)
var g
var v
var w
var m
var s

func _initialize(): call_deferred("run")

func close(a,b,by=.01) -> bool: return absf(a-b)<by

func key(code:int,down:bool):
 var e=InputEventKey.new()
 e.keycode=code
 e.physical_keycode=code
 e.pressed=down
 Input.parse_input_event(e)
 Input.flush_buffered_events()

func tap(at:Vector2,index=0,down=true):
 var e=InputEventScreenTouch.new()
 e.index=index
 e.position=at
 e.pressed=down
 g._input(e)

func park(id:int):
 w.board(g)
 v.remove(g)
 g.impacts.reset()
 g.state=""
 g.hp=100.
 g.fuel=100.
 g.place_at(id)
 g.forest.stream(g,g.craft.position,100000)
 g.impacts.settling=true
 for i in 400:
  g.impacts.land(g,0.,Vector2.ZERO,STEP)
  if g.impacts.landed: break
 assert(g.impacts.landed,str(id))

func put(p:Vector3,heading:float):
 w.active=false
 g.state=""
 g.forest.stream(g,p,100000)
 v.station(g,ID,Vector3(p.x,0.,p.z),heading)
 v.enter(g)
 v.bump_wait=0.
 v.told=0.

func go(push:float,turn:float,seconds:float,hand=false):
 for i in roundi(seconds*60.):
  g.atmosphere.elapsed+=STEP
  v.bump_wait=maxf(0.,v.bump_wait-STEP)
  v.told=maxf(0.,v.told-STEP)
  if v.active: v.drive(g,push,turn,hand,STEP)

func speed() -> float: return v.velocity.slide(Vector3.UP).length()

func peace():
 for rank in g.hostiles.layouts: g.world_zones.liberated[rank]=true
 g.hostiles.reset()

func model():
 var A=g.world_zones.Armory
 var spec=A.VEHICLES[ID]
 var total=0
 for part in ["body","cradle","barrel","motor","motor","driver"]: total+=s.kit.mesh(part).surface_get_array_index_len(0)/3
 assert(total>6000 and total<24000,str(total))   # Full detail. Level of detail trims it with distance.
 var box:AABB=s.kit.mesh("body").get_aabb()
 # The keel is under water, and the deck above it.
 assert(box.position.y<-.3 and box.position.y>-.6 and box.size.x<2.7 and box.size.z<6.,str(box))
 for name in ["rough","power","grip","turn","land","hull","ram","gun","pace","warm","reach","swing"]: assert(spec[name]>0.,name)
 assert(spec.rating.size()==spec.bars.size() and A.price(ID,1)==1800)
 var all={}
 for id in A.VEHICLES: all[id]=1
 # Convoys, drops and recorders pay for every vehicle, so the campaign's money still covers the hangar.
 var Sidework=g.hostiles.raids.Sidework
 var pay:int=g.world_zones.recorders().size()*Sidework.RECORDER_PAY
 for job in Sidework.jobs(): pay+=Sidework.pay(job)
 assert(A.spent(all)==8000 and A.spent(all)<=pay,str(pay))
 # The smooth tubes face outward.
 var data=s.kit.mesh("body").surface_get_arrays(0)
 var wrong=0
 var index:PackedInt32Array=data[Mesh.ARRAY_INDEX]
 for i in range(0,index.size(),3):
  var a:Vector3=data[Mesh.ARRAY_VERTEX][index[i]]
  var b:Vector3=data[Mesh.ARRAY_VERTEX][index[i+1]]
  var c:Vector3=data[Mesh.ARRAY_VERTEX][index[i+2]]
  var n:Vector3=data[Mesh.ARRAY_NORMAL][index[i]]+data[Mesh.ARRAY_NORMAL][index[i+1]]+data[Mesh.ARRAY_NORMAL][index[i+2]]
  wrong+=int((c-a).cross(b-a).dot(n)<-1e-7)
 assert(wrong==0,str(wrong))
 print("PASS model with %d triangles, ratings and price"%total)

func moorings():
 var z=g.world_zones
 assert(s.DOCKS.size()==12)
 var longest=0.
 for id in s.DOCKS:
  var p:Vector3=s.dock(id)
  longest=maxf(longest,w.flat(p,z.pad_point(id)))
  assert(w.flat(p,z.pad_point(id))<122. and s.depth(g,p)>.7,str(id))
  put(p,s.DOCKS[id][2])
  go(0.,0.,2.)
  assert(w.flat(v.base,p)<.4 and v.hull==100. and absf(v.base.y)<.4,"%d %s"%[id,v.base])
  # A clear run out from every one of them.
  go(1.,0.,5.)
  assert(w.flat(v.base,p)>45. and v.hull==100.,"%d %s"%[id,w.flat(v.base,p)])
  assert(s.nearest(g,p)==id and s.at_dock(g,p)==id)
 assert(s.at_dock(g,SEA)==-1)
 # A held site keeps its mooring shut.
 z.liberated.erase(6)
 assert(s.nearest(g,s.dock(6))==7)
 z.liberated[6]=true
 print("PASS 12 moorings, at most %d m from their pads, each with a clear run out"%roundi(longest))

func buying():
 var z=g.world_zones
 var path="user://check-boat-%d.json"%OS.get_process_id()
 z.modules.erase(ID)
 # No water, no boat.
 for id in [11,12,13,15]:
  park(id)
  m.open(g)
  m.pick(g,m.list().find(ID))
  assert(m.berth.is_empty() and m.blocked(g,ID)=="NO WATER NEAR HERE" and not v.placed and not m.showing,str(id))
  m.choose(g)
  assert(m.opened and z.grade(ID)==0)
  m.lens(g,STEP)
  m.close(g)
 park(1)
 m.open(g)
 m.pick(g,m.list().find(ID))
 assert(v.placed and v.kind==ID and m.showing and w.flat(v.base,s.dock(1))<.1)
 var before:int=z.credits(g.stage)
 g.checkpoint_path=path
 tap(m.use_rect(g).get_center())
 assert(m.confirming)
 tap(m.use_rect(g).get_center())
 assert(not m.opened and z.grade(ID)==1 and z.credits(g.stage)==before-1800 and v.active and g.player==v and not g.flying())
 z.modules.clear()
 assert(not z.read_checkpoint(path).is_empty() and z.grade(ID)==1)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 g.checkpoint_path=""
 # Away from a mooring there is no menu. At one, every vehicle can be chosen.
 go(1.,0.,4.)
 go(0.,0.,3.,true)
 assert(m.pad_id(g)==-1 and w.action(g)=="GET OUT")
 put(s.dock(4)+Vector3(3.,0.,-5.),0.)
 v.hull=70.
 assert(m.pad_id(g)==4)
 m.open(g)
 assert(m.opened and m.current(g,ID))
 m.pick(g,1)
 assert(v.kind=="badger" and not v.water() and v.wheels[3].visible)
 m.close(g)
 assert(v.kind==ID and v.active and v.hull==70. and not v.wheels[3].visible)
 m.open(g)
 m.pick(g,0)
 m.choose(g)
 assert(g.player==g.craft and g.impacts.landed and w.flat(g.craft.position,z.pad_point(4))<1. and v.placed and not v.active)
 # The moored boat is still there, hull and all, for the next swap.
 m.open(g)
 m.pick(g,m.list().find(ID))
 m.choose(g)
 assert(v.active and v.kind==ID and v.hull==70.)
 m.open(g)
 m.pick(g,1)
 m.choose(g)
 assert(v.active and v.kind=="badger" and g.height(v.base.x,v.base.z)>0.)
 print("PASS buying, saving, and swapping between boat, scout and helicopter")

func sailing():
 var spec=g.world_zones.Armory.VEHICLES[ID]
 put(SEA,PI)
 go(1.,0.,8.)
 var top=speed()
 assert(close(top,spec.rough,1.2),str(top))
 assert(v.lean.x>.01 and s.planing>.9)
 var at=v.base
 go(0.,0.,3.,true)
 var stop=at.distance_to(v.base)
 assert(speed()<1. and stop<34.,"%s %s"%[speed(),stop])
 go(-1.,0.,4.)
 assert(v.velocity.dot(v.facing())<-3. and speed()<8.)
 # Right is right, and the hull banks into the turn.
 put(SEA,PI)
 go(1.,0.,4.)
 var heading=v.yaw
 go(1.,1.,.8)
 assert(angle_difference(heading,v.yaw)<-.2)
 assert(v.chassis.global_basis.y.dot(v.basis.x)>.10,str(v.chassis.global_basis.y))
 # It stays on the surface in calm water and in a storm.
 var low=9.
 var high=-9.
 for storm in [0.,1.]:
  g.weather.intensity=storm
  put(SEA,PI)
  for i in 20:
   go(1.,.15,.3)
   low=minf(low,v.base.y)
   high=maxf(high,v.base.y)
   assert(v.up.y>.93 and v.basis.determinant()>.99)
 g.weather.intensity=0.
 assert(low>-.5 and high<.9,"%s %s"%[low,high])
 # Marsh channels lie calmer than the sea.
 var rough=0.
 var still=0.
 for i in 60:
  g.atmosphere.elapsed+=.2
  rough=maxf(rough,absf(s.Swell.height(g,SEA)))
  still=maxf(still,absf(s.Swell.height(g,Vector3(-150.,0.,-105.))))
 assert(rough>still*1.5,"%s %s"%[rough,still])
 print("PASS %d km/h, stops in %d m, steers, reverses, banks and rides the waves"%[roundi(top*3.6),roundi(stop)])

# Full gas through a storm. The boat leaps, lands and keeps going.
func storm():
 put(SEA,0.)
 g.sky.reset(12.,"storm")
 g.sky.advance(g,.001)
 g.weather.steady=1.
 v.hull=100.
 var high=-9.
 var low=9.
 var leaps=0
 var least=1.
 var was=true
 for i in 1200:
  g.atmosphere.elapsed+=STEP
  go(1.,.35,STEP)
  high=maxf(high,v.base.y)
  low=minf(low,v.base.y)
  least=minf(least,v.up.y)
  if was and not v.grounded: leaps+=1
  was=v.grounded
 assert(high>.45 and high<3.5 and low<-.3 and low>-2.2 and least>.7,"%s %s %s"%[high,low,least])
 assert(v.active and v.hull>70.,str(v.hull))
 print("PASS a storm at full speed: %d leaps between %.1f and %.1f m, %d hull left"%[leaps,low,high,roundi(v.hull)])
 v.hull=100.
 g.sky.reset(12.,"fair")
 g.sky.advance(g,.001)
 g.weather.steady=0.

# Full gas and random steering: never on land, and never through a wall.
func wander():
 var random=RandomNumberGenerator.new()
 random.seed=9
 var far=0.
 var worst=-99.
 var inside=0
 var spent=0
 var steps=0
 for id in [0,4,8,10,14]:
  put(s.dock(id),s.DOCKS[id][2])
  var turn=0.
  var gas=1.
  var stuck=0
  for i in 1500:
   if i%50==0:
    turn=random.randf_range(-1.,1.)
    gas=1.
    # Back off from a shore, as a person would.
    if stuck>25:
     gas=-1.
     stuck=0
   stuck+=int(speed()<1.)
   if i%60==0: g.forest.stream(g,v.base,100000)
   var was=v.base
   var began=Time.get_ticks_usec()
   go(gas,turn,STEP)
   spent+=Time.get_ticks_usec()-began
   steps+=1
   far+=was.distance_to(v.base)
   worst=maxf(worst,g.height(v.base.x,v.base.z))
   if i%10==0: inside+=int(g.impacts.solids.push(v.base+Vector3.UP*.6,.5,0.,.6)!=Vector3.ZERO)
   if v.hull<30.: v.hull=100.
   assert(v.active and v.base.is_finite())
 assert(worst<-.25 and inside==0 and far>1200.,"%s %s %s"%[worst,inside,far])
 print("PASS %d m of random sailing, never aground, %.2f ms a step"%[roundi(far),spent*.001/steps])

# From open water toward the closest shore.
func beach(id:int) -> Array:
 var p:Vector3=s.dock(id)
 for ring in range(4,90,2):
  for i in 24:
   var way=Vector3.FORWARD.rotated(Vector3.UP,TAU*i/24.)
   var q=p+way*ring
   if g.height(q.x,q.z)>-.1 and g.forest.trees_near(Vector2(q.x,q.z),4.).is_empty() and g.impacts.solids.push(q+Vector3.UP*.6,2.4,.4,1.)==Vector3.ZERO: return [q,way]
 return []

func shores():
 # Creep in, step out onto land, and back in again.
 var ground=0
 for id in [1,2,4,5,9]:
  var b=beach(id)
  var from:Vector3=b[0]-b[1]*9.
  put(from,atan2(-b[1].x,-b[1].z))
  go(.35,0.,6.)
  assert(v.active and v.hull>97.,"%d %s"%[id,v.hull])
  go(0.,0.,1.5,true)
  assert(w.action(g)=="GET OUT")
  w.act(g)
  assert(w.active and not v.active)
  ground+=int(w.feet.y>-.6)
  for i in 30: w.advance(g,STEP)
  assert(w.near_rover(g) and w.action(g)=="GET IN","%d %s"%[id,v.gap(w.feet)])
  w.act(g)
  assert(v.active)
 assert(ground>=3,str(ground))
 # Hitting a shore at full speed costs hull, and the boat stays afloat.
 put(s.dock(1),0.)
 v.hull=100.
 var b=beach(1)
 put(b[0]-b[1]*26.,atan2(-b[1].x,-b[1].z))
 v.velocity=v.facing()*24.
 for i in 120: go(1.,0.,STEP)
 var cost=100.-v.hull
 assert(cost>2. and cost<40. and g.height(v.base.x,v.base.z)<-.25,str(cost))
 assert(g.hostiles.notice.begins_with("TOO SHALLOW"),g.hostiles.notice)
 print("PASS gentle landings at 5 shores, %d onto dry land, and a full-speed hit costs %d hull"%[ground,roundi(cost)])

func overboard():
 # Far from land the crew swims, and can climb back in.
 put(SEA,PI)
 go(0.,0.,1.)
 w.act(g)
 assert(w.active and w.feet.y<-.5 and g.player==w)
 for i in 90:
  w.advance(g,STEP)
  s.idle(v,g,STEP)
 assert(w.swimming and w.health==100. and w.action(g)=="GET IN")
 assert(absf(v.base.y)<.5)
 w.act(g)
 assert(v.active and g.player==v)
 # With the boat gone, the helicopter winches the swimmer out of the sea.
 w.act(g)
 v.remove(g)
 g.craft.position=Vector3(0.,4.,0.)
 for i in 10: w.advance(g,STEP)
 assert(w.action(g)=="CALL HELICOPTER")
 w.act(g)
 assert(g.player==g.craft and not g.impacts.landed and not w.active and w.flat(g.craft.position,SEA)<12.)
 assert(g.craft.position.y>3.5 and g.craft.position.y<9.)
 print("PASS swimming beside the boat, climbing in, and a winch back to the helicopter")

func fighting():
 # A patrol in Kestrel Sound: two boats, sunk from the water.
 peace()
 var h=g.hostiles
 var z=g.world_zones
 var raid=null
 for other in h.raids.raids: if other.job.units==["boat","boat"] and raid==null: raid=other
 z.jobs.erase(raid.job.id)
 raid.wait=0.
 h.raids.locate(raid)
 var near:Vector3=raid.point
 var spot=Vector3.INF
 for i in 24:
  var q=near+Vector3.FORWARD.rotated(Vector3.UP,TAU*i/24.)*26.
  if s.depth(g,q)>1.2 and not s.barred(g,q) and spot==Vector3.INF: spot=q
 put(spot,0.)
 var before:int=z.credits(g.stage)
 var took=0.
 var fast=0.
 while h.raids.cargo_left(g,raid)>0 or raid.wait<=0.:
  var foe=null
  for u in w.foes(g,v.position,90.): if not u is Dictionary and u.kind=="boat" and (foe==null or u.node.position.distance_to(v.position)<foe.node.position.distance_to(v.position)): foe=u
  if foe:
   var d:Vector3=foe.node.position-v.position
   v.look_yaw=atan2(-d.x,-d.z)
   v.look_pitch=-.05
   v.yaw=lerp_angle(v.yaw,v.look_yaw+.5,.03)
  v.firing=true
  v.cooldown-=STEP
  go(.5,0.,STEP)
  g.update_camera(STEP)
  v.gunnery(g,STEP)
  h.advance(g,STEP)
  g.weapons.update_particles(STEP)
  took+=STEP
  assert(took<60.,"%s left, hull %s"%[h.raids.cargo_left(g,raid),v.hull])
 v.firing=false
 assert(z.jobs.has(raid.job.id) and z.credits(g.stage)>before)
 var hull=v.hull
 assert(hull>10. and v.active,str(hull))
 # Ships are solid along their whole length.
 raid.wait=0.
 h.raids.locate(raid)
 h.raids.muster(g,raid)
 var ship=null
 for u in h.sites[raid.key].units: if u.kind=="boat": ship=u
 for place in [-2.,0.,2.]:
  var beam:Vector3=ship.node.basis.x
  put(ship.node.position+ship.node.basis.z*place+beam*1.4,v.yaw)
  for u in h.sites[raid.key].units: if u!=ship: u.node.position+=Vector3(0.,0.,400.)
  for i in 20: v.meet(g,v.shape.wide*.5,v.facing())
  var d:Vector3=v.base-ship.node.position
  assert(absf(d.dot(beam))>1.9 or absf(d.dot(ship.node.basis.z))>4.,"%s %s"%[place,d])
 h.retire(raid.key)
 # The enemy's guns do reach the boat, and its armor takes a share.
 put(SEA,PI)
 g.harm(10.)
 assert(close(v.hull,100.-10.*v.spec.hull,.01) and g.hp==100.)
 print("PASS twin guns sink a two-boat patrol in %d s with %d hull left"%[roundi(took),roundi(hull)])

func losing():
 peace()
 put(SEA,PI)
 go(1.,0.,2.)
 g.harm(400.)
 g._physics_process(STEP)
 assert(v.wrecked and w.active and g.player==w and w.health>50. and g.state=="",g.state)
 assert(w.action(g)!="GET IN")
 for i in 60*6:
  g._physics_process(STEP)
  if i==90: assert(v.placed and v.base.y<-.3)
 assert(not v.placed and w.active and w.swimming,"%s %s"%[v.placed,w.feet])
 # A new one waits at the next mooring.
 park(0)
 m.open(g)
 m.pick(g,m.list().find(ID))
 m.choose(g)
 assert(v.active and v.hull==100. and not v.wrecked)
 # Moorings repair.
 v.hull=40.
 v.velocity=Vector3.ZERO
 for i in 60: g.mission(STEP)
 assert(v.hull>55. and g.active_service==0)
 put(SEA,PI)
 v.hull=40.
 for i in 60: g.mission(STEP)
 assert(v.hull==40. and g.active_service==-1)
 # Crates that float at sea can be lifted aboard.
 var found=null
 for f in g.salvage.finds: if f.drop>=0 and s.depth(g,f.point)>.5: found=f
 assert(found!=null)
 peace()
 put(found.point+Vector3(2.6,0.,0.),0.)
 assert(not g.salvage.taken(g,found))
 for i in 240:
  v.velocity=Vector3.ZERO
  g.mission(STEP)
  if g.salvage.taken(g,found): break
 assert(g.salvage.taken(g,found))
 print("PASS sinking, replacement, repairs at moorings and crates at sea")

func display():
 peace()
 put(s.dock(1)+Vector3(0.,0.,-60.),0.)
 g.fingers.clear()
 key(KEY_W,true)
 for i in 200: g._physics_process(STEP)
 assert(speed()>10.)
 # Three views, always above the water and clear of the gunner.
 for mode in 3:
  g.camera_mode=mode
  for i in 20:
   g._physics_process(STEP)
   g.update_view(STEP)
   assert(g.cam.position.y>.7,"%d %s"%[mode,g.cam.position])
  assert(s.crew.visible==(mode!=g.CameraMode.NOSE))
 key(KEY_W,false)
 # The trail starts at the stern and fades once the boat stops.
 assert(s.trail[0].w>.5 and s.trail[0].z==0. and s.trail[1].z>0. and s.trail[6].z>s.trail[5].z)
 var tail=Vector2(s.trail[0].x-v.base.x,s.trail[0].y-v.base.z).length()
 assert(tail<6.,str(tail))
 go(0.,0.,4.,true)
 for i in 600: s.foam(v,g,true,STEP)
 assert(s.trail[0].w<.01 and s.trail[4].w<.01)
 # Ripples follow the boat, not the parked helicopter.
 for i in 4: g.update_view(.05)
 assert(Vector2(g.atmosphere.waves.anchor).distance_to(Vector2(v.base.x,v.base.z)/g.atmosphere.waves.CELL)<30.)
 # Buoys mark open moorings and bob with the sea.
 assert(s.buoys.size()==12 and s.buoys[1].visible and absf(s.buoys[1].position.y)<.4)
 g.world_zones.liberated.erase(5)
 g.update_view(STEP)
 assert(not s.buoys[5].visible)
 g.world_zones.liberated[5]=true
 # The map shows moorings once there is room for them, and explains each one.
 tap(Vector2(g.hud.size.x-190.,105.),5)
 assert(g.state=="WORLD MAP")
 var a=g.atlas
 a.zoom=.2
 assert(a.symbols(g).filter(func(item): return item.kind=="dock").is_empty())
 a.zoom=4.
 assert(a.symbols(g).filter(func(item): return item.kind=="dock").size()==12)
 a.selection=-1
 a.chase=-1
 a.cursor=a.flat(s.dock(6))
 assert(a.facts(g).chip=="BOAT MOORING")
 g.world_zones.liberated.erase(6)
 assert(a.facts(g).chip!="BOAT MOORING" and a.symbols(g).filter(func(item): return item.kind=="dock").size()==11)
 g.world_zones.liberated[6]=true
 g.state=""
 g.fingers.clear()
 tap(v.pedals.center(g,g.TouchRole.GAS),1)
 for i in 90: g._physics_process(STEP)
 assert(speed()>6.,str(speed()))
 var course:float=v.yaw
 tap(v.pedals.center(g,g.TouchRole.LEFT),2)
 for i in 50: g._physics_process(STEP)
 assert(angle_difference(course,v.yaw)>.1)
 assert(v.pedals.extra(v)=="FIRE")
 g.fingers.clear()
 print("PASS cameras, wake, ripples, buoys, map and touch")

func run():
 seed(11)
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 await process_frame
 g.set_process(false)
 g.set_physics_process(false)
 g.stage=3
 g.sortie_complete=true
 g.state=""
 w=g.walker
 v=g.rover
 m=g.garage
 s=v.sea
 g.world_zones.surveyed=12
 for rank in g.world_zones.POSITIONS.size(): g.world_zones.discovered[rank]=true
 peace()
 model()
 moorings()
 buying()
 sailing()
 storm()
 wander()
 shores()
 overboard()
 fighting()
 losing()
 display()
 g.queue_free()
 await process_frame
 quit()
