extends SceneTree
# Fuel use, warnings, the crash when the tank runs dry and the reason on the screen.
# godot --headless --fixed-fps 60 -s tools/mayday/check.gd
const STEP=1./60.
var g
var m

func _initialize(): call_deferred("run")

func put(p:Vector2,up:float):
 g.respawn() if g.sortie_complete else m.reset(g)
 g.state=""
 g.hp=100.
 g.fuel=100.
 g.speed=Vector3.ZERO
 g.altitude_trim=0.
 g.craft.rotation=Vector3.ZERO
 g.craft.position=Vector3(p.x,maxf(0.,g.flight_surface(p))+up,p.y)
 g.active_service=-1

func range_of_a_tank():
 # Everywhere on the map, at the start and later, a tank lasts minutes.
 for done in [false,true]:
  g.sortie_complete=done
  for spot in [Vector2(g.HOME.x+40.,g.HOME.z+60.),Vector2(2000.,2000.)]:
   put(spot,20.)
   g.speed=Vector3.RIGHT*g.Motion.TOP_SPEED
   var spent=0.
   while g.fuel>50.:
    g.mission(.5)
    spent+=.5
   assert(spent>180. and spent<300.,"half a tank lasts %.0f s"%spent)
   g.speed=Vector3.ZERO
 print("PASS a tank lasts over six minutes flat out, on every part of the map")

func warnings():
 put(Vector2(2000.,2000.),20.)
 m.watch(g,STEP)
 assert(m.left==0.)
 var said=[]
 while g.fuel>.5:
  g.speed=Vector3.RIGHT*30.
  var before=m.told[0]
  g.mission(.25)
  if m.told[0]>before:
   assert(m.left>5. and m.subject==0)
   said.append(ceili(g.fuel))
   var words:String="   ".join(m.message(g))
   var id=g.world_zones.nearest_pad(g.craft.position,g.stage)
   assert(words.contains("FUEL") and words.contains(g.world_zones.pad_name(id).to_upper().trim_prefix("THE ")),words)
 assert(said==[30,15,6],str(said))
 assert(g.state=="" and not m.falling and m.message(g)[0].contains("SECONDS"))
 # The final warning stays up, long enough to act on it.
 assert(m.FUEL[2]/m.burn(g.Motion.TOP_SPEED)>25.)
 g.fuel=100.
 m.watch(g,STEP)
 assert(m.told[0]==0)
 g.hp=38.
 m.watch(g,STEP)
 assert(m.subject==1 and m.message(g)[0]=="HULL AT 38%")
 # The longest name fits between the radar and the other panels.
 for id in range(g.WorldZones.POSITIONS.size()):
  var name:String=g.world_zones.pad_name(id).to_upper().trim_prefix("THE ")
  assert(ThemeDB.fallback_font.get_string_size("REFUEL AT %s   12.3 KM SOUTH-WEST"%name,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<620.,name)
 print("PASS fuel warns at 30, 15 and 6 percent, hull at 40 and 20, and names the closest pad")

func lost(why:String) -> float:
 var time=0.
 while g.state=="" and time<12.:
  assert(m.falling)
  g._physics_process(STEP)
  time+=STEP
 assert(g.state=="AIRCRAFT LOST","%s never ended"%why)
 return time

func dry():
 # Over land, over the sea and over a roof.
 var sea:Vector2=g.WorldZones.FOOTPRINT.position+Vector2.ONE*60.
 assert(g.atmosphere.ground_at(sea)<.05)
 var block=g.citadel.buildings[0].get_center()
 var town:Vector2=g.full_world.network.towns[0].center
 assert(g.atmosphere.ground_at(town)>1.)
 for where in [[town,"land"],[sea,"sea"],[Vector2(block.x,block.z),"roof"]]:
  put(where[0],12.)
  g.full_world.refresh(g.craft.position,25)
  g.speed=Vector3.RIGHT*(20. if where[1]!="roof" else 0.)
  g.fuel=.01
  g.mission(.5)
  assert(m.falling and g.state=="" and g.hp>0.,str(where[1]))
  var high:float=g.craft.position.y
  var bangs=[0]
  var count=func(_p,_r): bangs[0]+=1
  g.weapons.bang.connect(count)
  var time=lost(where[1])
  g.weapons.bang.disconnect(count)
  assert(time>m.AFTER+1. and time<m.AFTER+5.,"%s took %.1f s"%[where[1],time])
  assert(bangs[0]>0 and not g.craft.visible and g.hp==0. and g.craft.position.y<high)
  assert((m.wreck!=null)==(where[1]!="sea"),str(where[1]))
  assert(g.hostiles.cause()=="You ran out of fuel. Hover over a pad or camp to refuel.",g.hostiles.cause())
  g.respawn()
  assert(g.state=="" and g.craft.visible and g.fuel==100. and g.hp==100. and not m.falling and m.wreck==null)
 print("PASS an empty tank stops the engine, then the helicopter falls and explodes")

func reasons():
 # Every way to lose an aircraft has a reason in words.
 for by in g.hostiles.TITLES.keys()+["","fire","fall","crash","fuel","something new"]:
  g.hostiles.last_by=by
  g.hostiles.crashed="a tree"
  for afoot in [false,true]:
   g.hostiles.grounded=afoot
   var why:String=g.hostiles.cause()
   assert(why.length()>12 and why.ends_with(".") and not why.contains("%"),str(by))
   assert(ThemeDB.fallback_font.get_string_size(why,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x<860.,why)
 g.hostiles.grounded=false
 put(Vector2(2000.,2000.),15.)
 g.hostiles.last_by="flak"
 g.hp=0.
 g.mission(STEP)
 assert(m.falling and m.message(g)[0]=="AIRCRAFT HIT")
 g.harm(50.)
 lost("shot down")
 assert(g.hostiles.cause()=="Shot down by anti-air fire.",g.hostiles.cause())
 print("PASS every loss says what caused it")

# Ten seconds of warning past the edge, then missiles that flares, turns and the way back all beat.
func edges():
 var f=g.hostiles.frontier
 var h=g.hostiles
 var bounds:Rect2=g.WorldZones.FOOTPRINT
 var mine=func(): return h.rounds.filter(func(shot): return shot.by=="frontier")
 var spend=func(time:float):
  for i in int(time/STEP): h.advance(g,STEP)
 var edge=Vector2(bounds.end.x,-3000.)
 # Inside nothing happens, however close.
 put(edge-Vector2(4.,0.),15.)
 g.speed=Vector3.ZERO
 f.reset()
 h.rounds.clear()
 spend.call(1.)
 assert(not f.out and f.left==f.GRACE)
 # The sea goes on, and a countdown starts.
 g.speed=Vector3.RIGHT*30.
 for i in 30: g.advance_flight(Vector2.RIGHT,STEP)
 assert(g.craft.position.x>bounds.end.x+5.)
 spend.call(9.)
 assert(f.out and f.left>.8 and f.left<1.2 and mine.call().is_empty() and g.hp==100.)
 # Turning back in time costs nothing, and the time returns slowly.
 g.craft.position.x=edge.x-4.
 spend.call(1.)
 assert(not f.out and f.left<4. and g.hp==100.)
 spend.call(8.)
 assert(f.left==f.GRACE)
 # Staying out brings missiles until the aircraft is lost.
 put(edge+Vector2(120.,0.),15.)
 g.speed=Vector3.ZERO
 spend.call(f.GRACE+f.FIRST+.1)
 assert(mine.call().size()==1 and g.hp==100.)
 var shot=mine.call()[0]
 assert(shot.p.x>g.craft.position.x+50.) # From the open sea.
 # A flare leads one away.
 shot.lure={"p":g.craft.position+Vector3(0.,-9.,26.)}
 spend.call(5.)
 assert(g.hp==100.)
 var most=0
 var time=0.
 while not m.falling and time<40.:
  h.advance(g,STEP)
  g.mission(STEP)
  time+=STEP
  most=maxi(most,mine.call().size())
 assert(m.falling and time>6. and time<30. and most<=f.MOST,"%s %s"%[time,most])
 assert(h.cause()=="Shot down by a missile at the edge of the map.",h.cause())
 lost("edge")
 g.respawn()
 assert(mine.call().is_empty() and f.left==f.GRACE and not f.out)
 # Whoever gets back inside is safe from those still in the air.
 put(edge+Vector2(30.,0.),15.)
 spend.call(f.GRACE+f.FIRST+.5)
 assert(mine.call().size()==1)
 g.craft.position+=Vector3(-70.,0.,30.)
 spend.call(9.)
 assert(mine.call().is_empty() and g.hp==100.,"%s %s %s"%[mine.call().size(),g.hp,f.out])
 # The same for a boat, and the sea ends far out.
 assert(f.past(Vector3(bounds.end.x+30.,0.,-3000.))==30. and f.inward(Vector3(bounds.end.x+30.,0.,-3000.))==Vector3.LEFT)
 put(Vector2(f.sea().end.x-.5,-3000.),15.)
 g.speed=Vector3.RIGHT*30.
 g.advance_flight(Vector2.RIGHT,.1)
 assert(g.craft.position.x<=f.sea().end.x)
 put(Vector2(0.,0.),15.)
 f.reset()
 print("PASS past the edge a countdown runs, then missiles come that flares and the way back beat")

func run():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 await process_frame
 g.set_process(false)
 g.set_physics_process(false)
 m=g.mayday
 g.stage=3
 range_of_a_tank()
 warnings()
 dry()
 reasons()
 edges()
 quit()
