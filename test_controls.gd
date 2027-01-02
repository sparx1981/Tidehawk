extends SceneTree

func _initialize():
 call_deferred("run")

func touch(g,n,p,held=true):
 var e=InputEventScreenTouch.new()
 e.pressed=held
 e.position=p
 e.index=n
 g._input(e)

func press(g,button):
 var e=InputEventJoypadButton.new()
 e.pressed=true
 e.button_index=button
 g._input(e)

# Nothing about the helicopter jumps: speed, pull, turning or aim.
# The ceiling is 150 m above whatever lies below: open water, the highest peak and the roofs of the city.
func height(g):
 g.fingers.clear()
 for spot in [Vector3(-700.,5.,500.),Vector3(g.cloudspire_station.x,0.,g.cloudspire_station.z),Vector3(g.citadel.center.x,0.,g.citadel.center.y)]:
  g.speed=Vector3.ZERO
  g.altitude_trim=0.
  g.craft.position=Vector3(spot.x,maxf(0.,g.height(spot.x,spot.z))+30.,spot.z)
  var steps=0
  var up=InputEventScreenTouch.new()
  up.index=4
  up.position=g.stick_center(1)+Vector2(0.,-g.THROW)
  up.pressed=true
  g._input(up)
  while g.altitude_trim<g.CEILING-g.HOVER-.01 and steps<1800:
   g.controls(1./60.)
   steps+=1
  # The climb takes less than half of what it would at the pace near the ground.
  assert(steps<60*13,str(steps))
  up.pressed=false
  g._input(up)
  for i in 240: g.controls(1./60.)
  var over:float=g.craft.position.y-maxf(0.,g.flight_surface(Vector2(g.craft.position.x,g.craft.position.z)))
  assert(absf(over-150.)<.5,"%s %.2f"%[spot,over])
 g.altitude_trim=0.
 g.craft.position=Vector3(0.,5.,0.)
 g.speed=Vector3.ZERO
 print("PASS 150 m above water, the summit and the city, and no higher")

func handling(g):
 var M=g.Motion
 const DT=1./60.
 g.fingers.clear()
 var facts={}
 for share in [60,100,150]:
  g.preferences.put(g,"pace",share)
  var m=M.new()
  var v=Vector3.ZERO
  var pace=share*.01
  var pull=Vector3.ZERO
  var times=[]
  var course=[[Vector2.RIGHT,7.],[Vector2.ZERO,5.],[Vector2.RIGHT,3.],[Vector2.LEFT,7.]]
  for leg in course:
   var clock=0.
   var way=0.
   var done=-1.
   var aim=leg[0].x*M.TOP_SPEED*pace
   for i in int(leg[1]/DT):
    var was=v
    v=m.horizontal(v,leg[0],DT,M.TOP_SPEED*pace,pace)
    clock+=DT
    way+=v.x*DT
    assert(v.distance_to(was)<=M.REVERSE*pace*DT*1.01)
    # The pull builds up over several frames instead of arriving at once.
    assert(m.push.distance_to(pull)<(M.REVERSE+M.BRAKE)*pace*.2)
    pull=m.push
    # It never swings past the speed asked for.
    if leg[0]==Vector2.ZERO: assert(v.x>-.15)
    else: assert(v.length()<=M.TOP_SPEED*pace+.05 or was.length()>=v.length())
    if done<0. and absf(v.x-aim)<.5: done=clock
   times.append([done,way])
  assert(is_equal_approx(v.x,-M.TOP_SPEED*pace))
  facts[share]=times
 assert(facts[100][0][0]>2.5 and facts[100][0][0]<5. and facts[100][1][1]<70.,str(facts))
 # A hover stays precise: from walking pace it stops within a few metres.
 var m=M.new()
 var v=Vector3(5.,0.,0.)
 var drift=0.
 for i in 300:
  v=m.horizontal(v,Vector2.ZERO,DT)
  drift+=v.x*DT
 assert(v==Vector3.ZERO and drift>.6 and drift<2.4,str(drift))
 # A third of the stick turns gently, the dead zone not at all.
 var dead=.16
 assert(M.soft(.15,dead)==0. and M.soft(1.,dead)==1. and M.soft(-1.,dead)==-1.)
 assert(M.soft(.17,dead)<.001 and M.soft(.44,dead)<.2 and M.soft(.44,dead)>.1)
 var turned=0.
 var most=0.
 for i in 60: turned+=m.turn(M.TURN,DT)
 for i in 60:
  var step=m.turn(0.,DT)
  most+=step
 assert(turned>1.4 and turned<1.7 and most<.2 and m.turning==0.)
 # Flying sideways does not turn the nose, and turning does not change the height.
 g.preferences.put(g,"pace",100)
 g.pad=-1
 g.altitude_trim=0.
 g.craft.rotation=Vector3.ZERO
 g.capture_touch(3,g.stick_center(1)+Vector2(g.THROW,-10.))
 for i in 60: g.controls(DT)
 assert(g.craft.rotation.y<-1.3 and g.altitude_trim==0.)
 g.fingers.clear()
 # The gun is not part of the stick next to it.
 for role in [g.TouchRole.GUN,g.TouchRole.ROCKET]:
  g.capture_touch(4,g.weapon_center(role)+Vector2(50.,0.))
  assert(g.fingers[4].role==role)
  g.fingers.clear()
 g.motion.turning=0.
 print("PASS calm flight: full speed in %.1f s, stops in %.0f m, %.1f m from a slow hover, smooth turns and a speed setting"%[facts[100][0][0],facts[100][1][1],drift])

func run():
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 var menu=g.preferences
 menu.path="user://test-controls-%d.cfg"%Time.get_ticks_usec()
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 # Settings have their own suite in tools/settings. This covers the way in and out during play.
 g.state="PAUSED"
 touch(g,0,g.settings_button_rect().get_center())
 assert(menu.opened and g.state=="PAUSED")
 press(g,JOY_BUTTON_RIGHT_SHOULDER)
 press(g,JOY_BUTTON_DPAD_DOWN)
 press(g,JOY_BUTTON_DPAD_LEFT)
 assert(menu.tab==1 and is_equal_approx(g.get_viewport().scaling_3d_scale,.95) and not menu.save_failed)
 var saved=menu.values.duplicate()
 menu.values=menu.defaults()
 menu.restore(g)
 assert(menu.values==saved)
 DirAccess.remove_absolute(menu.path)
 menu.path=""
 menu.values=menu.defaults()
 menu.apply(g)
 press(g,JOY_BUTTON_B)
 assert(not menu.opened and g.state=="PAUSED")
 print("PASS settings from the pause screen by touch and controller, and saved preferences")
 g.state=""
 g.craft.position=Vector3(0,5,0)
 g.craft.rotation=Vector3.ZERO
 var left=g.stick_center(0)+Vector2(g.THROW,0)
 var right=g.stick_center(1)+Vector2(0,-g.THROW)
 touch(g,2,left)
 touch(g,4,right)
 for i in 60: g.controls(1./60.)
 assert(g.speed.x>12. and g.speed.x<17. and is_zero_approx(g.craft.rotation.y))
 assert(is_equal_approx(g.altitude_trim,8.) and g.craft.position.y>9.)
 touch(g,4,right,false)
 for i in 12: g.controls(1./60.)
 assert(g.speed.x>15. and is_equal_approx(g.altitude_trim,8.))
 touch(g,2,left,false)
 touch(g,5,g.stick_center(1)+Vector2(0,g.THROW))
 var high=g.craft.position.y
 for i in 60: g.controls(1./60.)
 assert(absf(g.altitude_trim)<.001 and g.craft.position.y<high)
 touch(g,5,right,false)
 for i in 120: g.controls(1./60.)
 assert(absf(g.craft.position.y-5.)<.15)
 touch(g,5,g.stick_center(1))
 var drag=InputEventScreenDrag.new()
 drag.index=5
 drag.position=g.weapon_center(g.TouchRole.GUN)
 g._input(drag)
 g.controls(1./60.)
 assert(not g.cannon_held and g.craft.rotation.y>0.)
 print("PASS simultaneous tactical strafe, climb, hold, descend and yaw without firing")
 height(g)
 g.sync_controllers([7])
 assert(g.pad==7 and g.fingers.is_empty() and g.right_stick==Vector2.ZERO)
 touch(g,0,left)
 assert(g.fingers.is_empty())
 g.sync_controllers([7,9])
 g.sync_controllers([9])
 assert(g.pad==9)
 g.sync_controllers([])
 touch(g,0,left)
 assert(g.pad<0 and g.fingers.size()==1)
 print("PASS simulated controller connect, switchover, touch suppression and disconnect")
 handling(g)
 quit()
