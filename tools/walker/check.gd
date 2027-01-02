extends SceneTree
# The pilot on foot: getting out, walking, falling, swimming, shooting, cover, pickups and being shot.
# godot --headless --fixed-fps 60 -s tools/walker/check.gd
const STEP=1./60.
var g
var w
var s

func _initialize(): call_deferred("run")

func close(a,b,by=.01) -> bool: return absf(a-b)<by

func park(p:Vector3):
 w.board(g)
 g.impacts.reset()
 g.state=""
 g.hp=100.
 g.fuel=100.
 g.speed=Vector3.ZERO
 g.altitude_trim=0.
 g.craft.rotation=Vector3.ZERO
 g.craft.position=p+Vector3.UP*4.
 g.forest.stream(g,g.craft.position,100000)
 g.impacts.settling=true
 for i in 300: g.impacts.land(g,0.,Vector2.ZERO,STEP)
 assert(g.impacts.landed)

func stand(p:Vector3,heading=0.):
 w.velocity=Vector3.ZERO
 w.feet=p
 w.feet.y=w.floor_at(g,p.x,p.z,p.y)
 w.yaw=heading
 w.pitch=0.
 w.grounded=true
 w.swimming=false
 w.health=100.
 w.trunks.clear()
 w.trunk_time=99.
 w.place()

func go(move:Vector2,seconds:float):
 for i in roundi(seconds*60.): w.stroll(g,move,STEP)

func key(code:int,down:bool):
 var e=InputEventKey.new()
 e.keycode=code
 e.physical_keycode=code
 e.pressed=down
 Input.parse_input_event(e)
 Input.flush_buffered_events()

func touch(index:int,at:Vector2,down:bool):
 var e=InputEventScreenTouch.new()
 e.index=index
 e.position=at
 e.pressed=down
 g._input(e)

func in_and_out():
 park(g.HOME)
 assert(w.action(g)=="GET OUT" and g.player==g.craft)
 key(KEY_E,true)
 key(KEY_E,false)
 assert(w.active and g.player==w and g.girth()<.6)
 assert(w.room(g,w.feet) and w.craft_gap(g,w.feet)>0. and w.craft_gap(g,w.feet)<w.USE)
 assert(w.action(g)=="GET IN" and g.travel_blocker(4)=="Get back in your helicopter to travel.")
 # The parked helicopter burns nothing and its engine winds down.
 var fuel:float=g.fuel
 for i in 420: g._physics_process(STEP)
 assert(g.fuel==fuel and g.impacts.spin==0. and g.state=="")
 w.act(g)
 assert(not w.active and g.player==g.craft and g.impacts.landed)
 # Flying off needs the pilot back in the seat.
 assert(w.action(g)=="GET OUT")
 g.impacts.take_off(g)
 assert(w.action(g)=="")
 # Every pad and city roof has room to climb out.
 var tried=0
 for p in [g.HOME]+range(4,16).map(func(k): return g.world_zones.pad_point(k))+g.citadel.rooftops:
  g.craft.position=p+Vector3.UP*4.
  g.craft.position.y=maxf(g.craft.position.y,g.atmosphere.ground_at(Vector2(p.x,p.z))+4.)
  if g.impacts.trouble(g)!="": continue
  park(Vector3(p.x,g.craft.position.y-4.,p.z))
  w.leave(g)
  assert(w.active,str(p))
  tried+=1
 assert(tried>=12,str(tried))
 print("PASS getting in and out, tried at %d pads and roofs"%tried)

func moving():
 park(g.HOME)
 w.leave(g)
 var strip=g.world_zones.POSITIONS[7]
 park(strip)
 w.leave(g)
 # Level road: 3.2 m/s walking and 6.4 running.
 stand(strip+Vector3(4.,1.,6.))
 w.running=false
 go(Vector2(0.,-1.),1.)
 assert(close(Vector2(w.velocity.x,w.velocity.z).length(),w.WALK,.25),str(w.velocity))
 w.running=true
 go(Vector2(0.,-1.),.6)
 assert(Vector2(w.velocity.x,w.velocity.z).length()>5.6,str(w.velocity))
 w.running=false
 # A jump clears about a metre and lands unhurt.
 go(Vector2.ZERO,.5)
 var floor_y:float=w.feet.y
 var top=floor_y
 w.leap=true
 for i in 80:
  w.stroll(g,Vector2.ZERO,STEP)
  top=maxf(top,w.feet.y)
 assert(top-floor_y>.8 and top-floor_y<1.2 and w.grounded and w.health==100.,str(top-floor_y))
 # Walls stop the pilot, from every side and at a run.
 var block:AABB=g.citadel.buildings[3]
 var mid=block.get_center()
 for way in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
  var half=absf(way.x)*block.size.x*.5+absf(way.z)*block.size.z*.5
  var from=mid+way*(half+1.6)
  stand(Vector3(from.x,g.height(from.x,from.z)+.5,from.z),atan2(way.x,way.z))
  w.running=true
  go(Vector2(0.,-1.),2.)
  var gone=(w.feet-mid).dot(way)
  assert(gone>half-3.9 and gone<half+1.,"%s %.2f of %.2f"%[way,gone,half])
 w.running=false
 # Stepping off a city roof hurts. A low ledge does not.
 var roof:Vector3=g.citadel.rooftops[0]
 stand(roof+Vector3(0.,.2,0.))
 assert(close(w.feet.y,roof.y,.12))
 w.feet.y+=1.6
 w.grounded=false
 go(Vector2.ZERO,1.)
 assert(w.grounded and w.health==100.)
 stand(roof+Vector3(0.,.2,0.),PI)
 w.feet.y+=9.
 w.grounded=false
 go(Vector2.ZERO,2.)
 assert(w.grounded and w.health<75. and w.health>20.,str(w.health))
 # Deep water floats the pilot. Nobody sinks or gets stuck.
 var wet=Vector3.ZERO
 for i in 900:
  wet=Vector3(randf_range(-60.,60.),0.,randf_range(-60.,60.))
  if g.height(wet.x,wet.z)<-1.6: break
 w.health=100.
 w.feet=wet
 w.grounded=false
 go(Vector2(0.,-1.),2.)
 assert(w.swimming and w.feet.y>-1. and w.feet.y<-.7 and Vector2(w.velocity.x,w.velocity.z).length()<=w.SWIM+.1,"%s %.2f %s bed %.2f"%[w.swimming,w.feet.y,w.velocity,g.height(w.feet.x,w.feet.z)])
 # Breaststroke at ease, front crawl at a run, and paddling when the thumb lets go.
 w.active=true
 var slow:float=w.stroke
 go(Vector2(0.,-1.),2.)
 slow=w.stroke-slow
 assert(w.crawl<.05 and w.tread<.05 and w.afloat>.95 and slow>1. and slow<1.7,"breast %.2f"%slow)
 w.running=true
 var fast:float=w.stroke
 go(Vector2(0.,-1.),2.)
 fast=w.stroke-fast
 var rate=Vector2(w.velocity.x,w.velocity.z).length()
 if w.swimming: assert(w.crawl>.95 and rate>w.SWIM and rate<=w.CRAWL+.1 and fast>slow and g.droplets.amount>.1,"crawl %.2f %.2f %.2f"%[w.crawl,rate,fast])
 w.running=false
 for i in 60:
  w.stroll(g,Vector2.ZERO,STEP)
  w.hands.view(w,g,STEP)
 if w.swimming: assert(w.tread>.95 and w.hands.swim>.95)
 # No stroke tears an arm: the wrists stay within reach of the shoulders, and the hands stay square.
 for rows in [w.Strokes.BREAST,w.Strokes.CRAWL,w.Strokes.TREAD]:
  var last=w.Strokes.hand(w.Strokes.moment(rows,0.),1.)
  for i in range(1,241):
   var m=w.Strokes.moment(rows,i/240.)
   var hold:Transform3D=w.Strokes.hand(m,1.)
   assert(hold.origin.distance_to(w.hands.SHOULDER)<.64 and absf(hold.basis.determinant()-1.)<.001)
   assert(hold.origin.distance_to(last.origin)<.02 and hold.basis.x.angle_to(last.basis.x)<.12 and hold.basis.z.angle_to(last.basis.z)<.12,"%s jumps at %d"%[rows[1],i])
   last=hold
 w.active=false
 print("PASS walking, running, jumping %.1f m, walls, falls and swimming"%(top-floor_y))

# Wander at random and make sure the pilot never ends up inside a wall or under the ground.
func wander():
 var far=0.
 for spot in [g.HOME,g.world_zones.POSITIONS[5],g.world_zones.POSITIONS[11],g.world_zones.POSITIONS[14],g.world_zones.POSITIONS[15]]:
  g.forest.stream(g,spot,100000)
  for run in 6:
   stand(spot+Vector3(randf_range(-14.,14.),30.,randf_range(-14.,14.)))
   if w.feet.y<-.7 or not w.room(g,w.feet): continue
   w.trunk_time=0.
   var start:Vector3=w.feet
   var heading=randf()*TAU
   for i in 300:
    if i%50==0: heading=randf()*TAU
    w.yaw=heading
    w.running=true
    if i%90==0: w.leap=true
    if i%12==0:
     w.trunks.clear()
     for item in g.forest.trees_near(Vector2(w.feet.x,w.feet.z),7.): w.trunks.append([item[0].origin,g.forest.trunk(item)])
    w.stroll(g,Vector2(0.,-1.),STEP)
    assert(w.feet.y>=maxf(g.height(w.feet.x,w.feet.z)-.06,-1.1),"under the ground at %s"%w.feet)
    assert(s.push(w.feet+Vector3.UP*.6,.05,0.,.8).length()<.12,"in a wall at %s"%w.feet)
   far+=w.flat(w.feet,start)
 w.running=false
 assert(far>200.)
 print("PASS 30 random runs cover %d m without entering walls or ground"%far)

func target(kind:String,at:Vector3):
 var site=g.hostiles.sites[5]
 var u=g.hostiles.recruit(g,site,kind,"",at)
 return u

func shooting():
 var z=g.world_zones
 z.liberated.erase(5)
 g.hostiles.reset()
 park(z.POSITIONS[5]+Vector3(60.,0.,0.) if false else g.HOME)
 w.leave(g)
 stand(z.POSITIONS[5]+Vector3(0.,8.,0.))
 g.hostiles.advance(g,STEP)
 assert(g.hostiles.sites.has(5))
 for u in g.hostiles.sites[5].units: u.node.queue_free()
 g.hostiles.sites[5].units.clear()
 var flat_spot:Vector3=w.feet
 for i in 400:
  var q:Vector3=z.POSITIONS[5]+Vector3(randf_range(-25.,25.),8.,randf_range(-25.,25.))
  q.y=g.height(q.x,q.z)
  var far=q+Vector3(0.,0.,-9.)
  if q.y<.5 or absf(g.height(far.x,far.z)-q.y)>.5: continue
  flat_spot=q
  if s.cast(q+Vector3.UP,far+Vector3.UP)==1. and w.reach_ground(g,q+Vector3.UP*1.3,far+Vector3.UP*.5)==1. and w.room(g,q) and w.room(g,far,2.): break
 var results=[]
 for spec in [["rifleman",1.],["gunner",1.],["technical",.5],["tank",.16]]:
  var u=target(spec[0],flat_spot+Vector3(0.,0.,-9.))
  u.node.position.y=flat_spot.y
  stand(flat_spot+Vector3.UP)
  w.loaded=30
  w.reload=0.
  var aim_at:Vector3=u.node.position+Vector3.UP*(.75 if u.spec.has("foot") else u.aim)
  w.pitch=atan2(aim_at.y-w.eye(w.position).y,9.)
  var rounds=0
  var need=ceili(u.hp/spec[1])
  while u.hp>0 and rounds<400:
   w.pitch=atan2(aim_at.y-w.eye(w.position).y,9.)
   w.yaw=0.
   w.kick=0.
   var found=w.pick(g)
   assert(found!=null and found.foe==u,spec[0])
   w.strike(g,found.foe,found.point)
   rounds+=1
  results.append(rounds)
  assert(absi(rounds-need)<=3,"%s took %d rounds"%[spec[0],rounds])
  for ride in g.rides.rides.filter(func(x): return x.loose): g.rides.scrap(g,ride)   # What the crew left.
  u.node.queue_free()
  g.hostiles.sites[5].units.erase(u)
 # Nothing is hit through a wall or with the sights elsewhere.
 var block:AABB=g.citadel.buildings[3]
 var mid=block.get_center()
 var hidden=target("rifleman",Vector3(mid.x-block.size.x*.5-3.,0.,mid.z))
 hidden.node.position.y=g.height(hidden.node.position.x,hidden.node.position.z)
 stand(Vector3(mid.x+block.size.x*.5+3.,g.height(mid.x+block.size.x*.5+3.,mid.z)+.4,mid.z),PI*.5)
 w.pitch=atan2(hidden.node.position.y+.75-w.eye(w.position).y,block.size.x+6.)
 assert(w.pick(g)==null and not g.hostiles.in_view(g,hidden))
 hidden.node.queue_free()
 g.hostiles.sites[5].units.erase(hidden)
 # Trigger, magazine and reload.
 stand(flat_spot+Vector3.UP)
 w.loaded=30
 w.reload=0.
 w.cooldown=0.
 w.firing=true
 var shots=0
 var clock=0.
 while w.reload<=0. and clock<9.:
  var before:int=w.loaded
  w.cooldown-=STEP
  w.shoot(g,STEP)
  shots+=before-w.loaded
  clock+=STEP
 assert(shots==30 and clock>2.8 and clock<3.9,"%d in %.1f s"%[shots,clock])
 # A full magazine is in after the time that the gun's own reload takes, and the trigger still held fires on.
 for i in ceili(w.spec().reload*1.15/STEP)+6: w.shoot(g,STEP)
 assert(w.reload<=0. and w.loaded>=25,str(w.loaded))
 w.firing=false
 print("PASS rifle: %s rounds for a rifleman, machine gunner, gun truck and tank. 30 rounds last %.1f s"%[results,clock])

func danger():
 var z=g.world_zones
 for rank in g.hostiles.layouts: z.liberated[rank]=true
 z.liberated.erase(5)
 g.hostiles.reset()
 var center:Vector3=z.POSITIONS[5]
 stand(center+Vector3(4.,8.,4.))
 g.sky.reset(12.,"fair")
 # Troops spot a running pilot and shoot. Cover stops their rounds.
 var least=100.
 var seconds=0.
 for i in 60*40:
  g.timer+=STEP
  g.hostiles.advance(g,STEP)
  w.velocity=Vector3.ZERO
  w.calm+=STEP
  least=minf(least,w.health)
  seconds+=STEP
  if w.health<=0.: break
 assert(g.hostiles.sites[5].alert and least<60.,"health %.0f"%least)
 # Health returns after a quiet spell.
 for rank in g.hostiles.layouts: z.liberated[rank]=true
 g.hostiles.reset()
 w.health=30.
 w.calm=0.
 var quiet=0.
 while w.health<99. and quiet<20.:
  w.advance(g,STEP)
  quiet+=STEP
 assert(quiet>9. and quiet<12.,str(quiet))
 # Losing all health ends the sortie, and the retry starts in the helicopter.
 g.state=""
 g.harm(300.)
 w.advance(g,STEP)
 assert(g.state=="PILOT DOWN" and g.hp==100.)
 g.respawn()
 assert(g.state=="" and not w.active and g.player==g.craft and g.world_zones.service_pad_at(g.craft.position,3)>=0)
 print("PASS an exposed pilot falls below 60 health, is down after %.0f s in the open, and heals in %.0f s"%[seconds,quiet])

func finding():
 var z=g.world_zones
 # Supply caches and flight recorders can be picked up on foot.
 park(g.HOME)
 w.leave(g)
 z.collected_caches.clear()
 var q:Vector2=z.CACHE_POINTS[0]
 stand(Vector3(q.x+1.,g.height(q.x,q.y)+2.,q.y))
 for i in 60: g.mission(STEP)
 assert(z.collected_caches.has(z.CACHE_IDS[0]))
 var f=null
 for find in g.salvage.finds: if find.rank>0 and not g.salvage.taken(g,find): f=find
 assert(f!=null)
 stand(f.point+Vector3(1.,1.,0.))
 for i in 60: g.mission(STEP)
 assert(g.salvage.taken(g,f))
 # Far from the helicopter it can be called over, to flat ground outside arm's reach.
 var spot:Vector3=z.POSITIONS[4]+Vector3(9.,4.,9.)
 g.forest.stream(g,spot,100000)
 stand(spot)
 assert(w.action(g)=="CALL HELICOPTER")
 w.act(g)
 var gap:float=w.flat(w.feet,g.craft.position)
 assert(gap>6. and gap<30. and g.impacts.landed and close(g.craft.position.y-g.impacts.gear(g),g.impacts.surface(g,Vector2(g.craft.position.x,g.craft.position.z),g.craft.position.y),.05))
 w.feet=g.craft.position+Vector3(1.9,0.,0.)
 w.feet.y=w.floor_at(g,w.feet.x,w.feet.z,w.feet.y)
 assert(w.action(g)=="GET IN")
 print("PASS pickups on foot, and the helicopter comes when called, %d m away"%gap)

func touches():
 park(g.HOME)
 g.pad=-1
 touch(3,w.button(g).get_center(),true)
 touch(3,w.button(g).get_center(),false)
 assert(w.active)
 # Left stick walks. A pushed stick runs. Dragging the right side turns.
 touch(0,g.stick_center(0),true)
 var drag=InputEventScreenDrag.new()
 drag.index=0
 drag.position=g.stick_center(0)+Vector2(0.,-g.THROW)
 g._input(drag)
 assert(w.read(g,STEP).is_equal_approx(Vector2(0.,-1.)) and w.running)
 var yaw:float=w.yaw
 touch(1,Vector2(g.hud.size.x*.6,g.hud.size.y*.4),true)
 var look=InputEventScreenDrag.new()
 look.index=1
 look.position=Vector2(g.hud.size.x*.6+100.,g.hud.size.y*.4)
 look.relative=Vector2(100.,-20.)
 g._input(look)
 assert(w.yaw<yaw-.3 and w.pitch>0.)
 # Fire and turn with one thumb.
 touch(2,g.weapon_center(g.TouchRole.GUN),true)
 w.read(g,STEP)
 assert(w.firing and not w.running)
 yaw=w.yaw
 look.index=2
 look.relative=Vector2(-50.,0.)
 g._input(look)
 assert(w.yaw>yaw+.1)
 for i in 3: touch(i,Vector2.ZERO,false)
 w.read(g,STEP)
 assert(not w.firing and g.fingers.is_empty())
 touch(4,g.weapon_center(g.TouchRole.DEFENSE),true)
 w.read(g,STEP)
 assert(w.aiming)
 touch(4,Vector2.ZERO,false)
 touch(4,g.weapon_center(g.TouchRole.DEFENSE),true)
 touch(4,Vector2.ZERO,false)
 touch(5,g.weapon_center(g.TouchRole.ROCKET),true)
 assert(w.leap and not g.sights)
 touch(5,Vector2.ZERO,false)
 # Pausing and the map still work.
 touch(6,Vector2(g.hud.size.x-20.,20.),true)
 assert(g.state=="PAUSED")
 g.state=""
 touch(6,Vector2(g.hud.size.x-190.,105.),true)
 assert(g.state=="WORLD MAP")
 g.state=""
 g.fingers.clear()
 print("PASS touch: walk, run, look, fire, aim, jump, pause and map")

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
 s=g.impacts.solids
 for rank in g.hostiles.layouts: g.world_zones.liberated[rank]=true
 in_and_out()
 moving()
 wander()
 shooting()
 danger()
 finding()
 touches()
 g.queue_free()
 await process_frame
 quit()
