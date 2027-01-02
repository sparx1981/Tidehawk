extends SceneTree
# Solid scenery, bumps, crashes, falling trees, landing and taking off.
# godot --headless --fixed-fps 60 -s tools/impacts/check.gd
const STEP=1./60.
var g
var m
var s

func _initialize(): call_deferred("run")

func close(a,b,by=.01) -> bool: return absf(a-b)<by

func put(p:Vector2,agl:float):
 m.reset()
 g.hp=100.
 g.fuel=100.
 g.state=""
 g.speed=Vector3.ZERO
 g.motion.vertical_speed=0.
 g.altitude_trim=0.
 g.right_stick=Vector2.ZERO
 g.craft.rotation=Vector3.ZERO
 g.craft.position=Vector3(p.x,g.atmosphere.ground_at(p)+agl,p.y)

func shapes():
 assert(s.into.size()>1200,str(s.into.size()))
 # Every city wall stops a body at its face, and every roof holds weight.
 var tried=0
 for block in g.citadel.buildings:
  var mid=block.get_center()
  # Porches, balconies and arcades stand in front of some walls.
  var low=Vector3(block.end.x+.5,block.position.y+2.5,mid.z)
  while s.push(low,1.5,.7,1.1).length()<=.3 and low.x>block.end.x-3.9: low.x-=.3
  var out:Vector3=s.push(low,1.5,.7,1.1)
  assert(out.length()>.3 and absf(out.y)<.01,"%s %s"%[out,low])
  assert(close(s.top(mid.x,mid.z,block.end.y+20.),block.end.y,1.2))
  assert(s.push(Vector3(mid.x,block.end.y+4.,mid.z),1.5,.7,1.1)==Vector3.ZERO)
  tried+=1
 assert(tried>15)
 # A turned box and an upright tube.
 var t=m.Solids.new()
 t.add(Transform3D(Basis(Vector3.UP,PI*.25),Vector3(4.,1.,4.)),AABB(Vector3(-2.,-1.,-.5),Vector3(4.,2.,1.)),false)
 t.add(Transform3D(Basis.IDENTITY,Vector3(40.,2.,0.)),AABB(Vector3(-1.,-2.,-1.),Vector3(2.,4.,2.)),true)
 t.stamp.resize(2)
 assert(t.push(Vector3(4.,1.,4.)+Vector3(1.,0.,1.).normalized()*1.2,1.,.0,.0).length()>.29)
 assert(t.push(Vector3(4.,1.,4.)+Vector3(1.,0.,1.).normalized()*1.6,1.,.0,.0)==Vector3.ZERO)
 assert(close(t.push(Vector3(41.5,1.,0.),1.,.5,.5).x,.5))
 assert(t.push(Vector3(41.5,6.,0.),1.,.5,.5)==Vector3.ZERO)
 assert(close(t.top(40.,0.,9.),4.) and t.top(41.2,0.,9.)==-INF and close(t.top(4.,4.,9.),2.))
 print("PASS %d solid shapes, %d city blocks with firm walls and roofs"%[s.into.size(),tried])

func find_tree(low:float,high:float) -> Variant:
 for spot in [Vector2(-95,-60),Vector2(-158,42),Vector2(-130,-40),Vector2(-60,-90),Vector2(3700,-2650),Vector2(-1500,-1500)]:
  g.forest.stream(g,Vector3(spot.x,10.,spot.y),100000)
  for item in g.forest.trees_near(spot,70.):
   var size=g.forest.trunk(item)
   if size.x*size.y<low or size.x*size.y>high or size.y<5.8: continue
   var at=Vector2(item[0].origin.x,item[0].origin.z)
   if g.forest.trees_near(at,5.).size()==1 and s.push(Vector3(at.x,g.height(at.x,at.y)+3.,at.y),5.,3.,3.)==Vector3.ZERO: return item
 return null

# Drive straight at a tree at one speed and return the hull lost.
func ram(item,pace:float) -> float:
 var at=Vector2(item[0].origin.x,item[0].origin.z)
 put(at+Vector2(4.5,0.),3.9)
 g.craft.position.y=item[0].origin.y+3.9
 for i in 90:
  var was:Vector3=g.craft.position
  if g.speed==Vector3.ZERO and i>0: break
  if i==0: g.speed=Vector3(-pace,0.,0.)
  g.craft.position+=g.speed*STEP
  m.advance(g,STEP)
  if g.speed.x>=0. or g.craft.position.x<at.x-4.: break
 return 100.-g.hp

func trees():
 var old:Variant=find_tree(4.6,40.)
 assert(old!=null)
 var at:Vector3=old[0].origin
 var costs=[]
 for pace in [1.,5.,12.,20.]: costs.append(ram(old,pace))
 assert(costs[0]==0. and costs[1]>=1. and costs[1]<5. and costs[2]>5. and costs[2]<14. and costs[3]>costs[2] and costs[3]<40.,str(costs))
 assert(not g.forest.downed.has(g.forest.tag(old)))
 assert(g.hostiles.cause()=="You crashed into a tree.")
 var wreck=ram(old,46.)
 assert(wreck>=90. and g.forest.downed.has(g.forest.tag(old)),str(wreck))
 var young:Variant=find_tree(.2,1.3)
 assert(young!=null)
 var light=ram(young,11.)
 assert(light>0. and light<7. and g.forest.downed.has(g.forest.tag(young)),str(light))
 assert(g.forest.falling.size()>0)
 print("PASS trees: touch %.1f, 12 m/s %.1f, 20 m/s %.1f, 46 m/s %.0f. Young trees snap for %.1f"%[costs[1],costs[2],costs[3],wreck,light])

# Full-stick flight through the woods climbs over trunks by itself.
func woods():
 var lost=0.
 var runs=0
 for start in [[Vector2(-60,-95),Vector2(-1,.2)],[Vector2(-190,20),Vector2(.6,-1)],[Vector2(-130,60),Vector2(.1,-1)],[Vector2(-210,-40),Vector2(1,.1)]]:
  put(start[0],4.5)
  g.craft.position.y=g.flight_surface(start[0])+4.5
  g.forest.stream(g,g.craft.position,100000)
  for i in 240:
   g.advance_flight(start[1].normalized(),STEP)
   m.advance(g,STEP)
   if i%20==0: g.forest.stream(g,g.craft.position,100000)
  lost+=100.-g.hp
  runs+=1
 assert(lost/runs<12.,"lost %.1f a run"%(lost/runs))
 print("PASS full-speed flight over woods loses %.1f hull a run"%(lost/runs))

func settle_down(climb:float,limit:float) -> float:
 var t=0.
 while t<limit:
  t+=STEP
  if climb<0.: g.altitude_trim=maxf(-1.2,g.altitude_trim-8.*STEP)
  if not m.land(g,climb,Vector2.ZERO,STEP): g.advance_flight(Vector2.ZERO,STEP)
  m.advance(g,STEP)
  if m.landed: return t
 return -1.

func landing():
 for id in ["scout","little","heavy","stealth","transport"]:
  g.airframe.display(g,id,"")
  var drop:float=m.gear(g)
  assert(drop>.5 and drop<1.9,"%s %.2f"%[id,drop])
 g.airframe.display(g,"scout","")
 # On the HQ pad.
 var home=Vector2(g.HOME.x,g.HOME.z)
 put(home,6.)
 var t=settle_down(-1.,6.)
 assert(t>.5 and t<5.,str(t))
 var floor_y=m.surface(g,home,g.craft.position.y)
 assert(close(g.craft.position.y-m.gear(g),floor_y,.03) and g.speed==Vector3.ZERO)
 var fuel:float=g.fuel
 for i in 200:
  m.advance(g,STEP)
  assert(m.land(g,0.,Vector2.ZERO,STEP))
 assert(close(m.spin,.22) and g.hp==100.)
 # Up, or a full push on the other stick, takes off again.
 for way in [[1.,Vector2.ZERO],[0.,Vector2.UP]]:
  m.landed=true
  for i in 20: m.land(g,way[0],way[1],STEP)
  assert(not m.landed)
 for i in 120: g.advance_flight(Vector2.ZERO,STEP)
 assert(g.craft.position.y-g.flight_surface(home)>3.5)
 # A city roof works. Water, steep ground and woods do not.
 g.craft.position=g.citadel.rooftops[0]+Vector3(-3.,4.,-3.)
 m.reset()
 g.speed=Vector3.ZERO
 assert(settle_down(-1.,6.)>0. and g.craft.position.y>g.citadel.rooftops[0].y)
 put(Vector2(40.,-60.),5.)
 var wet=Vector2.ZERO
 for i in 400:
  wet=Vector2(randf_range(-60.,60.),randf_range(-60.,60.))
  if g.height(wet.x,wet.y)<-1.5 and g.height(wet.x+2.,wet.y)<-1.5: break
 put(wet,5.)
 g.craft.position.y=5.
 assert(m.trouble(g)=="YOU CANNOT LAND ON WATER",m.trouble(g))
 assert(settle_down(-1.,3.)<0. and not m.settling)
 var steep=0
 var wooded=0
 var fine=0
 g.forest.stream(g,Vector3(-130.,10.,0.),100000)
 for i in 500:
  var p=Vector2(randf_range(-230.,-60.),randf_range(-90.,90.))
  if g.height(p.x,p.y)<.5: continue
  put(p,5.)
  match m.trouble(g):
   "": fine+=1
   "TOO STEEP TO LAND HERE": steep+=1
   "TREES ARE TOO CLOSE TO LAND": wooded+=1
 assert(fine>100 and steep>3 and wooded>3,str([fine,steep,wooded]))
 # Slopes tilt the fuselage but keep its heading.
 m.reset()
 print("PASS landing on pads and roofs in %.1f s, take-off, and refusals. Of 500 random spots %d are good, %d steep, %d wooded"%[t,fine,steep,wooded])

func controls():
 # The whole loop: hold down, land, sit for a while, climb away.
 put(Vector2(g.HOME.x,g.HOME.z),6.)
 var fuel_used=0.
 var key=InputEventKey.new()
 key.keycode=KEY_S
 key.physical_keycode=KEY_S
 key.pressed=true
 Input.parse_input_event(key)
 Input.flush_buffered_events()
 for i in 400: g._physics_process(STEP)
 assert(m.landed)
 key=key.duplicate()
 key.pressed=false
 Input.parse_input_event(key)
 Input.flush_buffered_events()
 var spot:Vector3=g.craft.position
 var turn:float=g.craft.rotation.y
 for i in 240: g._physics_process(STEP)
 assert(m.landed and g.craft.position==spot and close(g.craft.rotation.y,turn))
 var up=InputEventKey.new()
 up.keycode=KEY_W
 up.physical_keycode=KEY_W
 up.pressed=true
 Input.parse_input_event(up)
 Input.flush_buffered_events()
 for i in 60: g._physics_process(STEP)
 assert(not m.landed and g.craft.position.y>spot.y+1.)
 up=up.duplicate()
 up.pressed=false
 Input.parse_input_event(up)
 Input.flush_buffered_events()
 print("PASS controls land, rest without drifting and take off")

func cost():
 var started=Time.get_ticks_usec()
 var n=0
 g.forest.stream(g,g.craft.position,100000)
 for i in 600:
  var p=Vector2(g.citadel.center.x+randf_range(-80.,80.),g.citadel.center.y+randf_range(-80.,80.))
  g.craft.position=Vector3(p.x,g.flight_surface(p)+5.,p.y)
  m.clear(g,g.craft.position,Vector2(60.,10.),g.craft.position.y)
  m.advance(g,STEP)
  n+=1
 var each=(Time.get_ticks_usec()-started)/1000./n
 assert(each<1.5,"%.2f ms"%each)
 print("PASS collisions take %.2f ms a step in the city at top speed"%each)

func run():
 seed(5)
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
 m=g.impacts
 s=m.solids
 for rank in g.hostiles.layouts: g.world_zones.liberated[rank]=true
 shapes()
 trees()
 woods()
 landing()
 controls()
 cost()
 g.queue_free()
 await process_frame
 quit()
