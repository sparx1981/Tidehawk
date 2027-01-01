extends SceneTree

# The quiet bike, the jet ski with its mines, and the transport helicopter with its door gunners and vehicle bay.
# Run: godot --headless --fixed-fps 60 -s tools/carriers/check.gd
const STEP=1./60.
const FIELD=Vector3(234.,0.,-3147.)
const SEA=Vector3(-160.,0.,60.)
var g
var v
var w
var m
var z
var h
var s

func _initialize(): call_deferred("run")

func close(a,b,by=.01) -> bool: return absf(a-b)<by

func put(id:String,p:Vector3,heading:float):
 w.active=false
 g.state=""
 g.forest.stream(g,p,100000)
 if not v.Armory.VEHICLES[id].has("water"): p.y=w.floor_at(g,p.x,p.z,maxf(p.y,g.height(p.x,p.z)+.1))
 v.station(g,id,p,heading)
 v.enter(g)
 v.bump_wait=0.

func go(push:float,turn:float,seconds:float,hand=false):
 for i in roundi(seconds*60.):
  v.bump_wait=maxf(0.,v.bump_wait-STEP)
  if v.active: v.drive(g,push,turn,hand,STEP)

func speed() -> float: return v.velocity.slide(Vector3.UP).length()

func peace():
 for rank in h.layouts: z.liberated[rank]=true
 h.reset()

func fly(id:String):
 if id!="scout": z.modules[id]=1
 z.loadout.craft=[id] if id!="scout" else []
 g.airframe.display(g,id,"")

# The helicopter standing at p with its pilot aboard.
func land(p:Vector3,heading=0.):
 if w.active: w.board(g)
 v.remove(g)
 g.impacts.reset()
 g.state=""
 g.forest.stream(g,p,100000)
 g.craft.rotation=Vector3(0.,heading,0.)
 g.craft.position=Vector3(p.x,g.impacts.surface(g,Vector2(p.x,p.z),g.height(p.x,p.z)+4.)+g.impacts.gear(g)+1.,p.z)
 g.player=g.craft
 g.speed=Vector3.ZERO
 g.impacts.settling=true
 for i in 400:
  g.impacts.land(g,0.,Vector2.ZERO,STEP)
  if g.impacts.landed: break
 assert(g.impacts.landed)

# One enemy of this kind, standing at p, and nobody else.
func enemy(kind:String,p:Vector3):
 for rank in h.layouts:
  if not h.layouts[rank].posts.any(func(post): return post.kind==kind): continue
  peace()
  z.liberated.erase(rank)
  z.destroyed.clear()
  h.reset()
  var held:Vector3=g.player.position
  g.player.position=z.POSITIONS[rank]+Vector3.UP*8.
  h.advance(g,.001)
  g.player.position=held
  var found=null
  for u in h.sites[rank].units:
   if found==null and u.kind==kind: found=u
   else: u.hp=0; u.node.hide()
  found.node.position=Vector3(p.x,maxf(g.height(p.x,p.z),0.),p.z)
  return [h.sites[rank],found]
 return []

func models():
 for id in ["moth","tern"]:
  var spec=z.Armory.VEHICLES[id]
  var total=0
  var parts=["body","bars","wheel","wheel"] if id=="moth" else ["body","bars","mine","mine","mine"]
  for part in parts: total+=v.saddle.mesh(id,part).surface_get_array_index_len(0)/3
  assert(total<26000,"%s %d"%[id,total])
  for name in ["top","rough","power","grip","turn","land","hull","ram","travel"]: assert(spec[name]>0.,name)
  assert(spec.rating.size()==spec.bars.size() and not spec.has("gun"))
 # Somebody rides both, with their own seat and grips.
 for id in ["moth","tern"]:
  v.sea.crewed(id,v.SaddleKit.SHAPES[id])
  var act:Vector4=v.sea.crew.get_instance_shader_parameter("act")
  assert(act.x==v.Cast.card(v.sea.crew).acts["ride:trail" if id=="moth" else "ride:ski"][0] and act.z==1. and v.sea.crew.position==v.SaddleKit.SHAPES[id].seat)
 var bike=v.SaddleKit.SHAPES.moth
 assert(close(v.saddle.mesh("moth","wheel").get_aabb().size.y,bike.r*2.,.06))
 assert(close(bike.fore.y,bike.r,.03) and close(bike.aft.y,bike.r,.03))
 var hull:AABB=v.saddle.mesh("tern","body").get_aabb()
 assert(hull.position.y<-.15 and hull.position.y>-.4 and hull.size.x<1.3 and hull.size.z<3.3,str(hull))
 # The open cabin has both gunners and a bench for three.
 fly("transport")
 var body=g.airframe.current()
 assert(body.gunners.size()==2 and body.riders.size()==3 and body.gunners[0].position.x<0. and body.gunners[1].position.x>0.)
 var heavy=0
 for node in body.root.find_children("*","MeshInstance3D",true,false):
  if node.visible and node not in body.riders: for i in node.mesh.get_surface_count(): heavy+=(node.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size() if node.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] else node.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size())/3
 assert(heavy<60000,str(heavy))
 fly("scout")
 print("PASS models: bike, jet ski, riders, and a helicopter of %d triangles"%heavy)

func bike():
 peace()
 var A=z.Armory.VEHICLES
 put("moth",FIELD,0.)
 g.update_view(STEP)
 assert(v.sea.crew.visible)
 var best=0.
 for i in 240:
  go(1.,0.,STEP)
  best=maxf(best,speed())
 assert(best>A.badger.rough*.75 and best<=A.moth.top+.5,str(best))
 # It leans into a bend, and both wheels stay on the frame.
 for turn in [1.,-1.]:
  put("moth",FIELD,0.)
  go(1.,0.,1.5)
  go(1.,turn,.6)
  var tilt:float=v.chassis.basis.y.dot(v.facing().cross(Vector3.UP))
  assert(tilt*turn>.08,"%s %s"%[turn,tilt])
  assert(close(v.wheels[0].position.distance_to(v.wheels[1].position),v.shape.fore.distance_to(v.shape.aft),.08))
  assert(v.wheels[0].visible and v.wheels[1].visible and not v.wheels[2].visible and not v.wheels[3].visible)
 # Both tyres touch flat ground when it stands, and the empty bike rests on its stand.
 put("moth",FIELD,0.)
 go(0.,0.,1.)
 for i in 2: assert(close(v.wheels[i].global_position.y-v.shape.r,w.floor_at(g,v.wheels[i].global_position.x,v.wheels[i].global_position.z,v.base.y+.6),.10),str(i))
 w.act(g)
 g.update_view(STEP)
 assert(w.active and not v.active and absf(v.chassis.basis.y.x)+absf(v.chassis.basis.y.z)>.1 and not v.sea.crew.visible,"%s %s %s %s"%[w.active,v.active,v.chassis.basis.y,v.sea.crew.visible])
 w.act(g)
 assert(v.active and v.kind=="moth")
 # No gun, so its third button is a horn.
 g.ambience.played.clear()
 v.firing=true
 v.gunnery(g,STEP)
 v.gunnery(g,STEP)
 v.firing=false
 v.gunnery(g,STEP)
 assert(v.pedals.extra(v)=="HORN" and g.ambience.played.count("horn")==1)
 # The sound is its own loop, and a car gets the old one back.
 var hum=v.motor.stream
 put("badger",FIELD,0.)
 assert(v.motor.stream!=hum and v.wheels[3].visible and not v.sea.crew.visible and v.mount.basis.is_equal_approx(Basis.IDENTITY))
 v.leave()
 v.remove(g)
 print("PASS the bike: %d km/h over grass, leans both ways and rests on its stand"%roundi(best*3.6))

# Guards hear a truck from behind at 15 metres. The bike has to come close.
func silence():
 z.destroyed.clear()
 z.liberated.clear()
 h.reset()
 var missions=g.missions
 var y=missions.yards[1]
 missions.wake(g,y)
 while not missions.surveyed(y): missions.map_out(g,y)
 var site=h.sites[y.key]
 var u=site.units[0]
 for other in site.units: if other!=u: other.hp=0; other.down=0.
 var results={}
 for id in ["badger","moth"]:
  for gap in [15.,4.5]:
   var p:Vector3=missions.world(g,y,-2.,40.)
   put(id,p,y.turn)
   u.node.position=Vector3(v.base.x,v.base.y,v.base.z)+Vector3.FORWARD.rotated(Vector3.UP,y.turn)*gap
   u.node.rotation.y=y.turn # Looking away.
   u.beat.mind=0.
   v.velocity=v.facing()*6.
   for i in 20: missions.notices(g,site,u,1.,.1)
   results["%s %d"%[id,gap]]=u.beat.mind
 assert(results["badger 15"]>.5 and results["moth 15"]==0. and results["moth 4"]>.5,str(results))
 put("moth",FIELD,0.)
 v.velocity=v.facing()*10.
 var low:float=v.noticed()
 put("badger",FIELD,0.)
 v.velocity=v.facing()*10.
 assert(low<v.noticed()*.7)
 # One seat: freed people wait for something bigger.
 put("moth",FIELD,0.)
 assert(missions.vehicle(g).full)
 put("badger",FIELD,0.)
 assert(not missions.vehicle(g).full)
 v.leave()
 v.remove(g)
 w.active=false
 g.player=g.craft
 h.retire(y.key)
 print("PASS guards hear the bike only close by, and it has no room for passengers ",results)

func ski():
 peace()
 var A=z.Armory.VEHICLES
 assert(A.tern.top>A.petrel.top and A.tern.top>A.moth.top-5.)
 var spot=Vector3.INF
 for r in [0.,30.,60.,90.]:
  for i in 12:
   var q=SEA+Vector3.FORWARD.rotated(Vector3.UP,TAU*i/12.)*r
   if spot==Vector3.INF and s.depth(g,q)>2. and not s.barred(g,q): spot=q
 var times={}
 for id in ["petrel","tern"]:
  var best=0.
  for heading in [0.,PI*.5,PI,-PI*.5]:
   put(id,spot,heading)
   var top=0.
   for i in 300:
    go(1.,0.,STEP)
    top=maxf(top,speed())
   best=maxf(best,top)
  put(id,spot,0.)
  go(1.,0.,1.2)
  var yaw:float=v.yaw
  go(1.,1.,1.)
  times[id]=[best,absf(angle_difference(yaw,v.yaw))]
 assert(times.tern[0]>times.petrel[0]+1. and times.tern[1]>times.petrel[1]*1.15,str(times))
 # Three mines, one press each. A mooring loads new ones.
 put("tern",spot,0.)
 assert(v.mines.stock==3)
 for i in 3: assert(v.wheels[i].visible)
 for n in 4:
  v.mines.wait=0.
  v.firing=true
  for i in 5: v.gunnery(g,STEP)
  v.firing=false
  v.gunnery(g,STEP)
 assert(v.mines.stock==0 and v.mines.afloat.size()==3)
 v.sea.view(v,g,STEP)
 v.mines.view(v)
 assert(not v.wheels[0].visible and not v.wheels[2].visible)
 v.mines.reset()
 put("tern",s.dock(4),0.)
 v.mines.stock=0
 v.service(g,STEP)
 assert(v.mines.stock==3)
 # Left alone, a mine goes off by itself. It floats until then.
 put("tern",spot,0.)
 v.mines.drop(g,v)
 var mine=v.mines.afloat[0]
 var t=0.
 while mine in v.mines.afloat and t<30.:
  if t>1.: assert(absf(mine.node.position.y-v.mines.Swell.height(g,mine.node.position))<.3)
  v.mines.advance(g,STEP)
  t+=STEP
 assert(close(t,v.mines.LAST,.1),str(t))
 v.leave()
 v.remove(g)
 g.player=g.craft
 print("PASS the jet ski: %d km/h against %d for the patrol boat, tighter turns, and three mines"%[roundi(times.tern[0]*3.6),roundi(times.petrel[0]*3.6)])

# Ships of every size go down to mines dropped in front of them.
func mining():
 var sunk={}
 for raid in h.raids.raids:
  var kind=""
  for unit in raid.job.units: if h.KINDS[unit].has("sea"): kind=unit
  if kind=="" or sunk.has(kind): continue
  peace()
  z.jobs.erase(raid.job.id)
  raid.wait=0.
  h.raids.locate(raid)
  var near:Vector3=raid.point
  put("tern",Vector3(near.x+30.,0.,near.z),0.)
  h.raids.muster(g,raid)
  var ship=null
  for u in h.sites[raid.key].units: if u.kind==kind and ship==null: ship=u
  for u in h.sites[raid.key].units: if u!=ship and u.host!=ship: u.hp=0
  var used=0
  while ship.hp>0 and used<12:
   v.base=ship.node.position+ship.node.basis.x*(ship.spec.r+2.6)
   v.mines.stock=1
   v.mines.wait=0.
   v.velocity=Vector3.ZERO
   v.mines.drop(g,v)
   var mine=v.mines.afloat[0]
   mine.node.position=ship.node.position+ship.node.basis.x*(ship.spec.r*.66+.8)+ship.node.basis.z*(ship.spec.get("stern",2.7)*.3)
   var t=0.
   while not v.mines.afloat.is_empty() and t<3.:
    v.mines.advance(g,STEP)
    t+=STEP
   assert(v.mines.afloat.is_empty() and t>.9 and t<1.4,"%s %.2f"%[kind,t])
   used+=1
   for u in h.sites[raid.key].units: if u.host==ship: u.hp=0 # Deck guns shield the hull of a large ship.
  sunk[kind]=used
  h.retire(raid.key)
  v.leave()
  v.remove(g)
  g.player=g.craft
 assert(sunk.has("boat") and sunk.boat==1,str(sunk))
 peace()
 print("PASS mines arm after a second and sink ships beside them ",sunk)

func bay():
 peace()
 for id in ["moth","tern","badger","mule","transport"]: z.modules[id]=1
 # Only the transport brings vehicles, and only what fits.
 fly("scout")
 land(FIELD)
 assert(m.pad_id(g)==-1)
 fly("transport")
 land(FIELD)
 assert(m.pad_id(g)==m.BAY)
 m.open(g)
 assert(m.opened and m.list()==["craft","badger","moth"] and m.spot.size()==2)
 for id in ["badger","moth"]:
  m.pick(g,m.list().find(id))
  assert(v.placed and v.kind==id and m.blocked(g,id)=="" and w.craft_gap(g,v.base)>.6)
 z.modules.erase("moth")
 assert(m.blocked(g,"moth")=="BUY IT AT A PAD")
 m.choose(g)
 assert(m.opened)
 z.modules.moth=1
 m.choose(g)
 assert(not m.opened and v.active and v.kind=="moth" and g.player==v and g.impacts.landed)
 # Drive off and back. Near the helicopter it can be loaded again.
 go(1.,0.,2.5)
 go(0.,0.,2.,true)
 assert(w.flat(v.base,g.craft.position)>m.AROUND and m.pad_id(g)==-1)
 v.base=g.craft.position+Vector3(5.5,0.,0.)
 v.base.y=w.floor_at(g,v.base.x,v.base.z,v.base.y+2.)
 v.position=v.base
 v.velocity=Vector3.ZERO
 g.speed=Vector3.ZERO
 assert(m.pad_id(g)==m.BAY)
 m.open(g)
 m.pick(g,0)
 m.choose(g)
 assert(g.player==g.craft and not v.placed and not v.active and g.impacts.landed)
 # Closing the menu changes nothing. Something too large keeps the bay shut.
 m.open(g)
 m.pick(g,1)
 m.close(g)
 assert(g.player==g.craft and not v.placed)
 put("mule",g.craft.position+Vector3(7.,0.,0.),0.)
 g.speed=Vector3.ZERO
 assert(m.pad_id(g)==-1)
 v.leave()
 v.remove(g)
 w.active=false
 g.player=g.craft
 # On foot beside it works too, and enemies nearby do not stop a quiet approach.
 w.leave(g)
 assert(w.active and m.pad_id(g)==m.BAY)
 m.open(g)
 m.pick(g,m.list().find("moth"))
 m.choose(g)
 assert(v.active and v.kind=="moth" and not w.active)
 v.leave()
 v.remove(g)
 g.player=g.craft
 # In the air there is no bay, and less fuel burns than in the scout.
 var burnt={}
 for id in ["scout","transport"]:
  fly(id)
  g.impacts.reset()
  g.craft.position=FIELD+Vector3.UP*40.
  g.speed=Vector3.ZERO
  g.state=""
  assert(m.pad_id(g)==-1)
  g.fuel=90.
  for i in 120: g.mission(STEP)
  burnt[id]=90.-g.fuel
 assert(burnt.scout>0. and close(burnt.transport/burnt.scout,.7,.03),str(burnt))
 print("PASS the bay unloads and loads the bike and the scout away from pads, and the engine saves fuel")

# A bike left for another car stays where it is, whole, and can be ridden again.
func left_behind():
 fly("scout")
 put("moth",FIELD,.4)
 v.hull=61.
 v.leave()
 var ride=g.rides.leave(g)
 assert(ride and ride.kind=="moth" and not v.placed and ride.node.get_child_count()==4)
 var box:Dictionary=g.rides.outline(ride)
 assert(box.long<2.6 and box.wide<1.)
 w.feet=ride.node.position+Vector3(1.4,0.,0.)
 w.begin(g,0.)
 g.rides.take(g,{"what":"ride","thing":ride,"kind":"moth"})
 assert(v.active and v.kind=="moth" and close(v.hull,61.) and v.wheels[1].visible and g.rides.rides.find(ride)<0)
 v.leave()
 v.remove(g)
 w.active=false
 g.player=g.craft
 print("PASS a bike left in the world keeps its place and its damage")

func gunners():
 fly("transport")
 var guns=g.gunners
 var spot=FIELD
 var results={}
 for side in [1.,-1.]:
  for alert in [false,true]:
   land(spot)
   g.impacts.landed=false
   g.craft.position.y+=9.
   var found=enemy("rifleman",g.craft.position+Vector3(side*18.,0.,0.))
   var site=found[0]
   var u=found[1]
   for item in g.forest.trees_near(Vector2(spot.x+side*9.,spot.z),16.): g.forest.drop(g,item,Vector3.RIGHT)
   site.alert=alert
   guns.reset()
   guns.look=0.
   var t=0.
   while u.hp>0 and t<8.:
    guns.advance(g,STEP)
    t+=STEP
    if alert and t<.05: assert(guns.aims[0 if side<0. else 1]==u and guns.aims[1 if side<0. else 0]==null)
   if alert: assert(u.hp<=0 and t>.3 and t<5.,"side %s %s"%[side,t])
   else: assert(u.hp>0)
   results["%s %s"%[side,alert]]=snappedf(t,.1)
   peace()
 # A hill or a wall hides the target, and straight ahead belongs to the pilot.
 land(spot)
 g.impacts.landed=false
 g.craft.position.y+=9.
 var found=enemy("rifleman",g.craft.position+Vector3(0.,0.,-20.))
 found[0].alert=true
 guns.look=0.
 guns.advance(g,STEP)
 assert(guns.aims==[null,null])
 found[1].node.position=g.craft.position+Vector3(18.,-60.,0.)
 guns.look=0.
 guns.advance(g,STEP)
 assert(guns.aims==[null,null])
 peace()
 # They cover the pilot on foot. No other helicopter has them.
 land(spot)
 w.leave(g)
 found=enemy("rifleman",g.craft.position+g.craft.basis.x*14.)
 found[0].alert=true
 guns.look=0.
 var t=0.
 g.townsfolk.heard.clear()
 while found[1].hp>0 and t<8.:
  guns.advance(g,STEP)
  t+=STEP
 assert(found[1].hp<=0 or g.walker.covered_shot(g,g.airframe.current().gunners[1].global_position,guns.point(found[1])),str(t))
 peace()
 w.board(g)
 fly("scout")
 assert(not guns.manned(g))
 # Freed people show on the bench.
 fly("transport")
 var y=g.missions.yards[1]
 y.goal=true
 g.update_view(STEP)
 var seats=g.airframe.current().riders
 var shown:int=seats.filter(func(x): return x.visible).size()
 assert(shown==mini(seats.size(),g.missions.carried()))
 y.goal=false
 fly("scout")
 print("PASS door gunners: seconds to down a rifleman on each side, quiet and alerted ",results)

func run():
 seed(5)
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
 g.camera_mode=1
 v=g.rover
 w=g.walker
 m=g.garage
 z=g.world_zones
 h=g.hostiles
 s=v.sea
 z.surveyed=12
 for rank in z.POSITIONS.size(): z.discovered[rank]=true
 peace()
 models()
 bike()
 silence()
 ski()
 mining()
 bay()
 left_behind()
 gunners()
 g.queue_free()
 await process_frame
 quit()
