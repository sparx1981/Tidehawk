extends SceneTree
# Land vehicles: catalog, pads, buying, swapping, driving, bumps, jumps, water, gun, damage and controls.
# godot --headless --fixed-fps 60 -s tools/garage/check.gd
const STEP=1./60.
const IDS=["badger","drover","mule"]
var g
var v
var w
var m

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

func drag(at:Vector2,by:Vector2,index=0):
 var e=InputEventScreenDrag.new()
 e.index=index
 e.position=at
 e.relative=by
 g._input(e)

# The helicopter standing on a pad, its pilot aboard.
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

func put(id:String,p:Vector3,heading:float):
 w.active=false
 g.state=""
 p.y=w.floor_at(g,p.x,p.z,maxf(p.y,g.height(p.x,p.z)+.1))
 g.forest.stream(g,p,100000)
 v.station(g,id,p,heading)
 v.enter(g)
 v.bump_wait=0.

func go(push:float,turn:float,seconds:float,hand=false):
 for i in roundi(seconds*60.):
  v.bump_wait=maxf(0.,v.bump_wait-STEP)
  if v.active: v.drive(g,push,turn,hand,STEP)

func models():
 var A=g.world_zones.Armory
 assert(A.VEHICLES.keys()==IDS+["petrel","moth","tern"] and "badger" in A.gifts(0,{}))
 for id in IDS:
  var s=v.RoverKit.SHAPES[id]
  var total=0
  for part in ["body","cradle","barrel","wheel"]:
   var mesh=v.kit.mesh(id,part)
   total+=mesh.surface_get_array_index_len(0)/3*(4 if part=="wheel" else 1)
   assert(mesh.get_surface_count()==(2 if part=="body" else 1))   # The second one is glass.
  var box=v.kit.mesh(id,"body").get_aabb()
  assert(total<26000 and box.size.z<s.long+1.2 and box.size.x<s.wide+.6 and box.position.y>.05,id)
  assert(close(v.kit.mesh(id,"wheel").get_aabb().size.y,s.r*2.,.05),id)
  # Tyres stay inside the arches and clear of the ground.
  assert(s.axle+s.r<s.long*.5+.1 and s.r>.35,id)
  for key_name in ["top","rough","power","grip","turn","climb","wade","travel","land","hull","ram","gun","pace","warm","reach"]: assert(A.VEHICLES[id][key_name]>0.,id)
  assert(A.VEHICLES[id].rating.size()==A.DRIVES.size())
 var all={}
 for id in IDS: all[id]=1
 # Side jobs pay for every vehicle, so the campaign's money still covers the hangar.
 assert(A.spent(all)==3500 and A.blueprints(all)==0)
 assert(A.read_modules({"mule":1.},[])=={"mule":1} and A.read_modules({"mule":2.},[])==null and A.read_modules({"tank":1.},[])==null)
 print("PASS three vehicle models, ratings and prices")

func pads():
 var z=g.world_zones
 var slow=0
 for id in z.POSITIONS.size():
  park(id)
  assert(m.pad_id(g)==id,str(id))
  var began=Time.get_ticks_usec()
  m.open(g)
  slow=maxi(slow,Time.get_ticks_usec()-began)
  assert(m.opened and g.state=="VEHICLES" and m.spot.size()==2,str(id))
  m.pick(g,2)
  assert(v.placed and v.kind=="drover" and w.craft_gap(g,v.base)>.6,str(id))
  assert(g.impacts.solids.push(v.base+Vector3.UP*.75,.8,.1,1.)==Vector3.ZERO,str(id))
  m.close(g)
  assert(g.state=="" and not v.placed and g.player==g.craft)
  # Each parked vehicle can drive away.
  put("badger",m.spot[0],m.spot[1])
  var from=v.base
  var run=0.
  for turn in [0.,.5,-.5]:
   for way in [1.,-1.]:
    put("badger",m.spot[0],m.spot[1])
    go(way,turn,1.6)
    run=maxf(run,from.distance_to(v.base))
   if run>7.: break
  assert(run>(7. if id>=z.FIRST_SURVEY else 3.),"%d only %s from %s"%[id,run,m.spot])
  assert(v.active and v.hull>50.,str(id))
 # Away from a pad, in the air or in a fight there is no swap.
 park(4)
 g.craft.position+=Vector3(40.,0.,0.)
 assert(m.pad_id(g)<0)
 park(4)
 g.impacts.landed=false
 assert(m.pad_id(g)<0)
 g.impacts.landed=true
 z.liberated.erase(4)
 g.hostiles.reset()
 assert(m.pad_id(g)!=4)
 z.liberated[4]=true
 g.hostiles.reset()
 print("PASS parking, previews and a way out at all %d pads, menu opens within %.1f ms"%[z.POSITIONS.size(),slow*.001])

func buying():
 var z=g.world_zones
 var path="user://check-garage-%d.json"%OS.get_process_id()
 park(0)
 z.modules.erase("mule")
 # Two presses buy, and a failed save gives the credits back.
 key(KEY_G,true)
 key(KEY_G,false)
 assert(m.opened)
 var before:int=z.credits(g.stage)
 assert(before>=1500)
 tap(m.row(3).get_center())
 assert(m.list()[m.selected]=="mule" and m.blocked(g,"mule")=="")
 tap(m.use_rect(g).get_center())
 assert(m.confirming and m.opened)
 tap(m.back_rect(g).get_center())
 assert(not m.confirming and m.opened)
 g.checkpoint_path=path+"/invalid"
 m.choose(g)
 m.choose(g)
 assert(m.opened and z.grade("mule")==0 and z.credits(g.stage)==before and m.status!="")
 g.checkpoint_path=path
 m.choose(g)
 m.choose(g)
 assert(not m.opened and g.state=="" and z.grade("mule")==1 and z.credits(g.stage)==before-1500)
 assert(v.active and v.kind=="mule" and g.player==v and not g.flying())
 # The choice is in the save.
 z.modules.clear()
 assert(not z.read_checkpoint(path).is_empty() and z.grade("mule")==1 and z.grade("badger")==1 and z.grade("drover")==0)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 g.checkpoint_path=""
 # Too dear: the button says how much is missing.
 var kept=z.modules.duplicate()
 for id in z.Armory.ITEMS:
  if z.credits(g.stage)<2000: break
  z.modules[id]=z.Armory.top(id)
 var lacking:int=2000-z.credits(g.stage)
 assert(lacking>0 and m.blocked(g,"drover")=="NEED %s CR"%g.atlas.comma(lacking),str(lacking))
 z.modules=kept
 # Back to the helicopter, from the same menu.
 tap(m.button(g).get_center())
 assert(m.opened and m.list()[m.selected]=="mule" and m.current(g,"mule"))
 m.pick(g,0)
 m.choose(g)
 assert(g.player==g.craft and g.impacts.landed and v.placed and not v.active and g.state=="")
 # Leaving the menu puts the parked vehicle back where it was.
 v.base+=Vector3(0.,0.,1.)
 var stood=v.base
 m.open(g)
 m.pick(g,1)
 assert(v.kind=="badger")
 m.close(g)
 assert(v.kind=="mule" and v.base.distance_to(stood)<.3)
 # Driven to another pad, the helicopter can be brought there.
 m.open(g)
 m.pick(g,1)
 m.choose(g)
 var far=z.pad_point(5)
 put("badger",far+Vector3(5.,0.,3.),0.)
 assert(m.pad_id(g)==5)
 m.open(g)
 m.pick(g,0)
 assert(not v.active or m.opened)
 m.choose(g)
 assert(g.player==g.craft and g.impacts.landed and w.flat(g.craft.position,far)<1.)
 assert(w.action(g)=="GET OUT")
 print("PASS buying, failed saves, swapping both ways and calling the helicopter")

func driving():
 var field=Vector3(234.,0.,-3147.)
 var A=g.world_zones.Armory
 for id in IDS:
  var s=A.VEHICLES[id]
  # An open level field, its trees cleared so only the engine is measured.
  put(id,field,0.)
  for item in g.forest.trees_near(Vector2(field.x,field.z-90.),130.): g.forest.drop(g,item,Vector3.RIGHT)
  go(1.,0.,5.)
  var top=v.velocity.length()
  assert(top>s.rough*.9 and top<s.rough*1.08,"%s %s"%[id,top])
  var at=v.base
  go(-1.,0.,1.9)
  assert(v.velocity.dot(v.facing())<4. and at.distance_to(v.base)<36.,id)
  go(-1.,0.,3.)
  assert(v.velocity.dot(v.facing())<-4. and v.velocity.length()<s.top*.4,id)
  go(0.,0.,6.,true)
  assert(v.velocity.length()<.2 and v.can_leave(),id)
  # Right is right, and the slow wagon needs more room.
  put(id,field,0.)
  go(.6,0.,1.2)
  go(.6,1.,.6)
  assert(angle_difference(0.,v.yaw)<-.25,"%s %s"%[id,v.yaw])
  # The body leans out of the bend.
  assert((v.chassis.global_basis.y-v.basis.y).dot(v.basis.x)<-.004,id)
  assert(close(v.up.length(),1.) and v.basis.determinant()>.99)
 # Full lock on the slow wagon against the scout, at the same speed.
 var turned=[]
 for id in ["badger","drover"]:
  put(id,field,0.)
  go(1.,0.,1.)
  for i in 40:
   v.velocity=v.velocity.normalized()*12.
   go(.3,1.,STEP)
  turned.append(absf(angle_difference(0.,v.yaw)))
 assert(turned[0]>turned[1]*1.15,str(turned))
 # Roads are faster than fields.
 assert(A.VEHICLES.badger.top>A.VEHICLES.badger.rough and A.VEHICLES.mule.top>A.VEHICLES.badger.top)
 print("PASS speed, braking, reverse and steering")

# Full gas and random steering all over the mainland: never under ground, in walls or upside down.
func wander():
 var r=RandomNumberGenerator.new()
 r.seed=9
 var far=0.
 var jumps=0
 for run in 15:
  var p=Vector3.ZERO
  for k in 300:
   p=Vector3(r.randf_range(-800.,800.),0.,r.randf_range(-3300.,-250.))
   if g.height(p.x,p.z)>1. and m.fits(g,Vector3(p.x,g.height(p.x,p.z),p.z),0.)>=0.: break
  put(IDS[run%3],p,r.randf()*TAU)
  var turn=0.
  var up=true
  for i in 420:
   if i%40==0:
    turn=r.randf_range(-1.,1.)*r.randf()
    g.forest.stream(g,v.base,100000)
   var was=v.base
   v.drive(g,1. if v.hull>5. else 0.,turn,false,STEP)
   if not v.active: break
   far+=was.distance_to(v.base)
   jumps+=int(up and not v.grounded)
   up=v.grounded
   var ground:float=w.floor_at(g,v.base.x,v.base.z,v.base.y)
   assert(v.base.is_finite() and v.base.y>ground-.75,"%s under ground by %s"%[v.base,ground-v.base.y])
   assert(v.up.y>.5 and was.distance_to(v.base)<1.2,str(v.base))
   assert(g.impacts.solids.push(v.base+Vector3.UP*.75,.3,0.,.5)==Vector3.ZERO,"in a wall at %s"%v.base)
 assert(far>1500.,str(far))
 print("PASS %d m of random driving with %d hops"%[far,jumps])

func bumps():
 # A wall stops the front bumper and costs hull. The wagon shrugs off most of it.
 var cost=[]
 var wall=null
 var s=g.impacts.solids
 for id in ["badger","drover"]:
  var found=false
  for k in s.into.size():
   var i=(k*101)%s.into.size()
   if s.rise[i]-s.base[i]<2.5 or s.half[i].x<2.5 or s.round_shape[i]==1: continue
   var c:Vector3=s.middle[i]
   for turn in 8:
    var way=Vector3.FORWARD.rotated(Vector3.UP,TAU*turn/8.)
    var from=c-way*(s.spread[i]+14.)
    from.y=g.height(from.x,from.z)
    if from.y<.6 or absf(from.y-s.base[i])>1.2 or m.fits(g,from,0.)<0.: continue
    g.forest.stream(g,from,100000)
    put(id,from,atan2(-way.x,-way.z))
    for item in g.forest.trees_near(Vector2(from.x,from.z),30.): g.forest.drop(g,item,way)
    g.hostiles.crashed=""
    v.velocity=way*15.
    go(1.,0.,1.4)
    if g.hostiles.crashed!="a wall" or v.hull>=100.: continue
    assert(s.push(v.base+Vector3.UP*.75,.3,0.,.5)==Vector3.ZERO)
    cost.append(100.-v.hull)
    found=true
    break
   if found: break
  assert(found,id)
 assert(cost[0]>3. and cost[0]>cost[1],str(cost))
 # Saplings go down, big trunks do not.
 var broke=0
 var stood=0
 for rank in range(4,16):
  var p:Vector3=g.world_zones.pad_point(rank)
  g.forest.stream(g,p,100000)
  for item in g.forest.trees_near(Vector2(p.x,p.z),75.):
   var size:Vector2=g.forest.trunk(item)
   var tough=size.x*size.y
   var at:Vector3=item[0].origin
   if (tough>1.6 or broke>=3) and (tough<6. or stood>=2): continue
   var from=at+Vector3.BACK*7.
   if m.fits(g,Vector3(from.x,g.height(from.x,from.z),from.z),0.)<0.: continue
   put("badger",from,0.)
   g.hostiles.crashed=""
   v.velocity=Vector3.FORWARD*10.
   go(1.,0.,.7)
   if g.hostiles.crashed!="a tree" and v.base.z>at.z+.2: continue
   var left:Array=g.forest.trees_near(Vector2(at.x,at.z),.3)
   if tough<=1.6: broke+=int(left.is_empty())
   else:
    stood+=int(not left.is_empty())
    assert(Vector2(v.base.x-at.x,v.base.z-at.z).length()>size.x*.5)
 assert(broke>=2 and stood>=1,"%d broke, %d stood"%[broke,stood])
 # The parked helicopter cannot be driven through.
 park(0)
 var nose:Vector3=g.craft.position+Vector3(5.5,0.,0.)
 v.station(g,"badger",Vector3(nose.x,w.floor_at(g,nose.x,nose.z,nose.y),nose.z),PI*.5)
 v.enter(g)
 go(.5,0.,2.)
 assert(w.craft_gap(g,v.base)>.3)
 print("PASS walls, trees and the parked helicopter stop a vehicle, scout loses %d and wagon %d"%cost)

func leaps():
 # Long springs: the truck lands a drop that hurts the scout.
 var field=Vector3(234.,0.,-3147.)
 var lost=[]
 for id in ["badger","mule"]:
  put(id,field,0.)
  v.base.y+=5.2
  v.grounded=false
  v.velocity=Vector3.FORWARD*12.
  go(0.,0.,2.)
  assert(v.grounded and close(v.base.y,w.floor_at(g,v.base.x,v.base.z,v.base.y),.25))
  lost.append(100.-v.hull)
 assert(lost[0]>2. and lost[1]==0.,str(lost))
 # Deep water refuses a slow vehicle and swallows one that leaps in.
 var shore=null
 for k in 4000:
  var p=Vector3(-120.+(k%60)*4.,0.,-60.+k/60*4.)
  var h:float=g.height(p.x,p.z)
  if h<.5 or h>1.6 or m.fits(g,Vector3(p.x,h,p.z),0.)<0.: continue
  for turn in 8:
   var way=Vector3.FORWARD.rotated(Vector3.UP,TAU*turn/8.)
   var q=p+way*16.
   if g.height(q.x,q.z)<-2.2 and g.height(p.x+way.x*8.,p.z+way.z*8.)<.6 and g.impacts.solids.cast(p+Vector3.UP,q+Vector3.UP)>=1. and g.roads.deck(Vector2(q.x,q.z))<.05:
    shore=[p,way,q]
    break
  if shore: break
 assert(shore!=null)
 put("badger",shore[0],atan2(-shore[1].x,-shore[1].z))
 g.hostiles.notice=""
 v.told=0.
 go(.35,0.,6.)
 assert(v.active and v.base.y>-1.2 and g.hostiles.notice.begins_with("TOO DEEP"),"%s %s"%[v.base,g.hostiles.notice])
 put("badger",shore[0],atan2(-shore[1].x,-shore[1].z))
 v.base=Vector3(shore[2].x,4.,shore[2].z)
 v.grounded=false
 go(0.,0.,1.6)
 assert(not v.placed and w.active and g.player==w and w.feet.y>-1.2 and g.state=="")
 print("PASS jumps, wading, deep water and swimming clear")

# One enemy of this kind, moved to a point with nothing in the way.
func enemy(kind:String,p:Vector3,ground_troops=false):
 var z=g.world_zones
 for rank in g.hostiles.layouts:
  if not ground_troops and not g.hostiles.layouts[rank].posts.any(func(post): return post.kind==kind): continue
  for other in g.hostiles.layouts: z.liberated[other]=true
  z.liberated.erase(rank)
  z.destroyed.clear()
  g.hostiles.reset()
  var held:Vector3=g.player.position
  g.player.position=z.POSITIONS[rank]+Vector3.UP*8.
  g.hostiles.advance(g,.001)
  g.player.position=held
  for u in g.hostiles.sites[rank].units:
   if (u.spec.has("foot") and not u.perch) if ground_troops else u.kind==kind:
    u.node.position=Vector3(p.x,g.height(p.x,p.z),p.z)
    return u
 return null

func peace():
 for rank in g.hostiles.layouts: g.world_zones.liberated[rank]=true
 g.hostiles.reset()

func fighting():
 var spot=Vector3(234.,0.,-3147.)
 var rounds={}
 for id in IDS:
  for kind in ["rifleman","technical","tank"]:
   put(id,spot,0.)
   var u=enemy(kind,spot+Vector3.FORWARD*16.)
   assert(u!=null,kind)
   for item in g.forest.trees_near(Vector2(spot.x,spot.z-10.),22.): g.forest.drop(g,item,Vector3.RIGHT)
   var n=0
   v.firing=true
   v.look_yaw=0.
   v.look_pitch=-.04
   g.camera_mode=1
   for step in 9000:
    if u.hp<=0: break
    v.heat=0.
    v.cooldown=minf(v.cooldown,0.)
    g.update_camera(STEP)
    v.gunnery(g,STEP)
    n+=int(v.cooldown>0.)
   assert(u.hp<=0 and v.felled,"%s %s %s"%[id,kind,n])
   rounds[id+kind]=n
   peace()
 for id in IDS: assert(rounds[id+"rifleman"]<=2 and rounds[id+"technical"]>rounds[id+"rifleman"]*3 and rounds[id+"tank"]>rounds[id+"technical"]*2,str(rounds))
 assert(rounds.muletank<rounds.badgertank)
 # The gun overheats, cools and fires again. It never fires behind a hill or wall.
 put("badger",spot,0.)
 v.firing=true
 g.townsfolk.heard.clear()
 var held=0.
 while not v.jammed and held<20.:
  v.cooldown-=STEP
  g.update_camera(STEP)
  v.gunnery(g,STEP)
  held+=STEP
 assert(held>2.5 and held<12. and not g.townsfolk.heard.is_empty(),str(held))
 var cool=0.
 while v.jammed and cool<20.:
  v.gunnery(g,STEP)
  cool+=STEP
 assert(cool>1.5 and cool<6.,str(cool))
 print("PASS guns: scout fires %.1f s before it overheats, rounds needed %s"%[held,rounds])

func danger():
 var z=g.world_zones
 var spot=Vector3(234.,0.,-3147.)
 # All enemy fire goes to the hull, less for the wagon. The helicopter is untouched.
 var left=[]
 for id in IDS:
  put(id,spot,0.)
  g.hp=100.
  g.harm(20.)
  assert(g.hp==100.)
  left.append(v.hull)
 assert(left[1]>left[0] and left[1]>left[2] and left[0]<90.,str(left))
 # Blasts push it and hurt it.
 put("badger",spot,0.)
 v.advance(g,STEP)
 g.blaze.shove(g,v.position+Vector3(2.,0.,0.),5.,6,"blast")
 var hull:float=v.hull
 v.advance(g,STEP)
 assert(hull<100. and v.velocity.x<-.3,str(v.velocity))
 # Launchers that track aircraft leave it alone, and moving slowly hides it.
 v.velocity=Vector3.ZERO
 v.firing=false
 var quiet:float=v.noticed()
 v.firing=true
 assert(quiet<.6 and v.noticed()==1. and g.hostiles.skywatch.team(g,g.hostiles)==null)
 # Run over a rifleman. Ram a barricade with the wagon.
 put("badger",spot,0.)
 var u=enemy("",spot+Vector3.FORWARD*9.,true)
 v.velocity=Vector3.FORWARD*14.
 go(1.,0.,1.)
 assert(u.hp<=0,"still standing")
 var crushed={}
 for id in ["badger","drover"]:
  put(id,spot,0.)
  var truck=enemy("technical",spot+Vector3.FORWARD*9.)
  v.velocity=Vector3.FORWARD*17.
  var full:float=truck.hp
  go(1.,0.,1.)
  crushed[id]=full-maxf(0.,truck.hp)
  assert(v.hull<100.)
 assert(crushed.drover>crushed.badger,str(crushed))
 peace()
 # A lost vehicle throws its driver clear, alive and on foot.
 put("mule",spot,0.)
 v.hull=1.
 g.harm(30.)
 v.advance(g,STEP)
 assert(v.wrecked and not v.active and w.active and g.player==w and w.health>40. and g.state=="")
 assert(v.gap(w.feet)>1. and w.action(g)!="GET IN")
 # Killed on foot after that, the pilot continues at the nearest pad and the wreck is gone.
 w.health=0.
 w.advance(g,STEP)
 assert(g.state=="PILOT DOWN")
 g.respawn()
 assert(g.state=="" and g.player==g.craft and not v.placed and g.hp==100.)
 assert(w.flat(g.craft.position,z.pad_point(z.nearest_pad(spot,g.stage)))<1.)
 print("PASS damage, blasts, running over troops, ramming %s, losing a vehicle"%crushed)

func errands():
 var z=g.world_zones
 # Getting out needs a near stop. The vehicle waits, and can be taken again.
 var spot=Vector3(234.,0.,-3147.)
 put("badger",spot,0.)
 v.velocity=Vector3.FORWARD*8.
 assert(w.action(g)=="")
 v.velocity=Vector3.ZERO
 assert(w.action(g)=="GET OUT")
 w.act(g)
 assert(w.active and v.placed and not v.active and v.gap(w.feet)>=w.WIDE-.01 and w.action(g)=="GET IN")
 # It is solid to walk into.
 w.feet=v.base
 w.clear(g)
 assert(v.gap(w.feet)>=w.WIDE-.02)
 w.act(g)
 assert(v.active and g.player==v and v.kind=="badger")
 assert(g.travel_blocker(4)=="Get back in your helicopter to travel.")
 # Pads repair it.
 var pad=z.pad_point(4)
 put("badger",pad+Vector3(4.5,0.,2.),0.)
 v.hull=50.
 for i in 120: g.mission(STEP)
 assert(v.hull>85. and g.active_service==4)
 # A supply cache loads while the vehicle rolls past slowly, without a hover.
 var i=-1
 for k in g.hangar.crates.size():
  var q:Vector3=g.hangar.crates[k].position
  if g.height(q.x,q.z)>.5 and m.fits(g,Vector3(q.x+3.,g.height(q.x+3.,q.z),q.z),0.)>=0. and not z.collected_caches.has(z.CACHE_IDS[k] if "CACHE_IDS" in z else k): i=k
 if i>=0:
  var had=z.collected_caches.size()
  var q:Vector3=g.hangar.crates[i].position
  put("badger",q+Vector3(3.,0.,0.),0.)
  for k in 240: g.hangar.advance(g,STEP)
  assert(z.collected_caches.size()==had+1,"cache %d"%i)
 # Ordinary survey beacons count by road. Lifts, rescues and flights still need the helicopter.
 var kept=z.surveyed
 z.surveyed=0
 var rank:int=g.survey_rank()
 assert(rank not in g.AIR_SURVEYS)
 var beacon:Vector3=z.POSITIONS[rank]
 put("badger",beacon,0.)
 v.velocity=Vector3.ZERO
 g.speed=Vector3.ZERO
 for k in 130: g.mission(STEP)
 assert(z.surveyed==1)
 for air in g.AIR_SURVEYS:
  z.surveyed=air-z.FIRST_SURVEY
  put("badger",z.POSITIONS[air],0.)
  for k in 130: g.mission(STEP)
  assert(z.surveyed==air-z.FIRST_SURVEY,str(air))
 z.surveyed=kept
 print("PASS getting out and in, repairs, supply caches and survey beacons")

func controls():
 for ride in g.rides.rides.filter(func(x): return x.loose): g.rides.scrap(g,ride)   # Left over from the ramming above.
 var spot=Vector3(234.,0.,-3147.)
 put("mule",spot,0.)
 g.camera_mode=1
 # Keyboard: W drives, Space brakes, E gets out.
 key(KEY_W,true)
 for i in 90: g._physics_process(STEP)
 key(KEY_W,false)
 var fast:float=v.velocity.length()
 assert(fast>9. and g.speed.is_equal_approx(v.velocity))
 key(KEY_SPACE,true)
 for i in 90: g._physics_process(STEP)
 key(KEY_SPACE,false)
 assert(v.velocity.length()<1.5,str(v.velocity))
 # Touch: GAS drives, the two arrows steer, and a drag anywhere else looks.
 var b=v.pedals
 var at=func(role): return b.center(g,role)
 tap(at.call(g.TouchRole.GAS),1)
 for i in 60: g._physics_process(STEP)
 assert(v.velocity.dot(v.facing())>6. and absf(v.wheel_turn)<.01)
 var yaw:float=v.yaw
 tap(at.call(g.TouchRole.RIGHT),2)
 for i in 30: g._physics_process(STEP)
 assert(angle_difference(yaw,v.yaw)<-.1 and v.velocity.dot(v.facing())>5.)
 # The thumb slides across to the other arrow without letting go.
 drag(at.call(g.TouchRole.LEFT),Vector2(-170.,0.),2)
 assert(g.fingers[2].role==g.TouchRole.LEFT)
 yaw=v.yaw
 for i in 85: g._physics_process(STEP)
 assert(angle_difference(yaw,v.yaw)>.1,"%s %s %s"%[yaw,v.yaw,v.velocity])
 tap(at.call(g.TouchRole.LEFT),2,false)
 for i in 40: g._physics_process(STEP)
 assert(absf(v.wheel_turn)<.01)
 var seen:float=v.look_yaw
 var open=Vector2(g.hud.size.x*.62,300.)
 tap(open,2)
 drag(open+Vector2(60.,0.),Vector2(60.,0.),2)
 assert(angle_difference(seen,v.look_yaw)<-.1)
 tap(open,2,false)
 # This truck has a gun, so the third button fires it.
 assert(b.extra(v)=="FIRE")
 tap(at.call(g.TouchRole.GUN),3)
 g._physics_process(STEP)
 assert(v.firing)
 tap(at.call(g.TouchRole.GUN),3,false)
 # BRAKE stops it, waits a moment and then backs up.
 drag(at.call(g.TouchRole.BRAKE),Vector2(-150.,0.),1)
 assert(g.fingers[1].role==g.TouchRole.BRAKE)
 var stood=0
 var still=0
 for i in 170:
  g._physics_process(STEP)
  if absf(v.velocity.dot(v.facing()))<.3:
   stood=maxi(stood,i)
   still+=1
 assert(stood>10 and still>=10 and v.velocity.dot(v.facing())<-1.5 and b.reversing(g),"%d %d %s"%[stood,still,v.velocity])
 tap(at.call(g.TouchRole.BRAKE),1,false)
 for i in 90: g._physics_process(STEP)
 # GAS and BRAKE together are the handbrake.
 tap(at.call(g.TouchRole.GAS),1)
 for i in 60: g._physics_process(STEP)
 tap(at.call(g.TouchRole.BRAKE),2)
 g._physics_process(STEP)
 assert(v.braking and v.gas>.9)
 tap(at.call(g.TouchRole.GAS),1,false)
 for i in 40: g._physics_process(STEP)
 tap(at.call(g.TouchRole.BRAKE),2,false)
 # Nothing overlaps: the buttons, the tags above them and the view button.
 for role in b.roles(g):
  var p:Vector2=at.call(role)
  var r:float=b.radius(g,role)
  assert(Rect2(Vector2.ZERO,g.hud.size).encloses(Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.)),str(role))
  for other in b.roles(g): if other!=role: assert(p.distance_to(at.call(other))>r+b.radius(g,other)+4.,"%d %d"%[role,other])
  assert(b.aside(g,p+Vector2(5.,9.)).distance_to(p)>r+30. and b.aside(g,Vector2(640.,300.))==Vector2(640.,300.))
  for area in [w.button(g),m.button(g),g.camera_button_rect()]: assert(p.distance_to(p.clamp(area.position,area.end))>r,"%d %s"%[role,area])
 # The view button cycles three cameras. Each stays above ground and out of walls.
 for i in 3:
  for k in 30: g.update_camera(.05)
  var eye:Vector3=g.cam.position
  assert(eye.y>g.height(eye.x,eye.z)+.3 and eye.distance_to(v.position)<30. and g.cam.transform.is_finite(),str(g.camera_mode))
  tap(g.camera_button_rect().get_center(),4)
  tap(g.camera_button_rect().get_center(),4,false)
 assert(g.camera_mode==1 and g.fingers.is_empty())
 # Left alone, the camera swings back behind a moving vehicle.
 v.look_yaw=v.yaw+1.2
 v.idle=5.
 key(KEY_W,true)
 for i in 150: g._physics_process(STEP)
 key(KEY_W,false)
 assert(absf(angle_difference(v.look_yaw,v.yaw))<.3)
 # Pause, map and the action button still work from the seat.
 v.velocity=Vector3.ZERO
 tap(g.radar_point() if g.has_method("radar_point") else Vector2(g.hud.size.x-190.,105.),5)
 assert(g.state=="WORLD MAP")
 g.state=""
 g.fingers.clear()
 tap(Vector2(g.hud.size.x-50.,40.),5)
 assert(g.state=="PAUSED")
 g.state=""
 g.fingers.clear()
 tap(w.button(g).get_center(),5)
 assert(w.active and not v.active)
 tap(w.button(g).get_center(),5)
 assert(v.active)
 print("PASS keyboard, touch, three cameras, map, pause and the action button")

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
 g.world_zones.surveyed=12
 for rank in g.world_zones.POSITIONS.size(): g.world_zones.discovered[rank]=true
 for rank in g.hostiles.layouts: g.world_zones.liberated[rank]=true
 g.hostiles.reset()
 models()
 pads()
 buying()
 driving()
 wander()
 bumps()
 leaps()
 fighting()
 danger()
 errands()
 controls()
 g.queue_free()
 await process_frame
 quit()
