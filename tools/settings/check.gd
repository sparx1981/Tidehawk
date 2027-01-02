extends SceneTree
# Settings, save slots, vibration, the floating stick and the Android back button.
# godot --headless --fixed-fps 60 -s tools/settings/check.gd
const STEP=1./60.
var g
var p
var folder:String

func _initialize(): call_deferred("run")

func close(a,b,by=.01) -> bool: return absf(a-b)<by

func tap(at:Vector2,index=0,down=true):
 var e=InputEventScreenTouch.new()
 e.index=index
 e.position=at
 e.pressed=down
 g._input(e)

func drag(at:Vector2,index=0):
 var e=InputEventScreenDrag.new()
 e.index=index
 e.position=at
 g._input(e)

func press(button:int):
 var e=InputEventJoypadButton.new()
 e.pressed=true
 e.button_index=button
 g._input(e)

func key(code:int):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 g._input(e)

func fresh():
 p.values=p.defaults()
 p.apply(g)
 g.set_camera(0)
 g.state=""
 g.hp=100.
 g.fuel=100.
 g.hit=0.

# Every row of every tab fits, and every choice works by touch and by D-pad.
func menu():
 var ids={}
 for size in [Vector2(1280.,720.),Vector2(1600.,720.),Vector2(1280.,960.)]:
  g.hud.size=size
  for i in p.TABS.size():
   p.select_tab(i)
   var last=-1.
   for j in p.OPTIONS[i].size():
    var option=p.OPTIONS[i][j]
    ids[option.id]=true
    var box:Rect2=p.line(g,j)
    assert(box.position.y>last and box.end.y<size.y-40. and box.size.y>=48.,"%s %s"%[option.id,box])
    assert(not box.intersects(p.panel(g)))
    last=box.end.y
    assert(g.atlas.width(option.name,19)<p.field(g,j).position.x-box.position.x-22.,option.name)
    if option.has("choices"):
     for k in option.choices.size():
      assert(p.choice(g,j,k).size.x>=78.,option.id)
      assert(g.atlas.width(option.choices[k],11,g.atlas.bold)<p.choice(g,j,k).size.x-8.,option.choices[k])
     assert(not option.has("notes") or option.notes.size()==option.choices.size(),option.id)
    else: assert(p.track(g,j).size.x>150. and not p.arrow(g,j,-1).intersects(p.track(g,j)) and not p.arrow(g,j,1).intersects(p.track(g,j)))
    assert(option.has("notes") or option.has("help"),option.id)
   assert(not p.test_rect(g).intersects(p.reset_rect(g)) and not p.tune_rect(g).intersects(p.test_rect(g)) and p.panel(g).encloses(p.tune_rect(g)))
 g.hud.size=Vector2(1280.,720.)
 assert(ids.size()==p.values.size()+2)
 g.state="TIDEHAWK"
 tap(g.settings_button_rect().get_center())
 assert(p.opened)
 for i in p.TABS.size():
  tap(p.section(g,i).get_center())
  assert(p.tab==i)
  for j in p.OPTIONS[i].size():
   var option=p.OPTIONS[i][j]
   var was:int=p.reading(g,option.id)
   if option.has("choices"):
    for k in option.choices.size():
     var before=p.values.duplicate()
     tap(p.choice(g,j,k).get_center())
     if option.id=="quality" and k==4: assert(p.values==before)
     else: assert(p.reading(g,option.id)==k,option.id)
     assert(p.row==j)
   else:
    tap(p.arrow(g,j,-1).get_center())
    assert(p.reading(g,option.id)==maxi(option.low,was-option.step),option.id)
    # A finger drags the slider past both ends.
    tap(p.track(g,j).get_center(),3)
    drag(Vector2(0.,400.),3)
    assert(p.reading(g,option.id)==option.low)
    drag(Vector2(1279.,100.),3)
    assert(p.reading(g,option.id)==option.high)
    tap(Vector2(1279.,100.),3,false)
    assert(p.grab==-1)
    tap(p.arrow(g,j,1).get_center())
    assert(p.reading(g,option.id)==option.high)
  # One press only asks. The second one resets.
  var changed=p.values.duplicate()
  tap(p.reset_rect(g).get_center())
  assert(p.sure and p.values==changed)
  tap(p.reset_rect(g).get_center())
  for option in p.OPTIONS[i]: assert(p.reading(g,option.id)==option.base,option.id)
 assert(p.values==p.defaults() and g.camera_mode==0)
 # The same by controller.
 p.select_tab(0)
 press(JOY_BUTTON_RIGHT_SHOULDER)
 press(JOY_BUTTON_DPAD_DOWN)
 press(JOY_BUTTON_DPAD_LEFT)
 # The render scale and the frame rate belong to the phone, so they do not make a custom mix.
 assert(p.tab==1 and p.row==1 and p.of("scale")==95 and p.quality()==2)
 p.put(g,"bloom",0)
 assert(p.quality()==4)
 press(JOY_BUTTON_DPAD_UP)
 press(JOY_BUTTON_DPAD_LEFT)
 assert(p.quality()==2)
 press(JOY_BUTTON_A)
 assert(p.quality()==3)
 press(JOY_BUTTON_A)
 assert(p.quality()==0)
 press(JOY_BUTTON_X)
 press(JOY_BUTTON_DPAD_DOWN)
 assert(not p.sure and p.quality()==0)
 press(JOY_BUTTON_X)
 press(JOY_BUTTON_X)
 assert(p.quality()==2)
 press(JOY_BUTTON_LEFT_SHOULDER)
 press(JOY_BUTTON_LEFT_SHOULDER)
 assert(p.tab==5)
 press(JOY_BUTTON_B)
 assert(not p.opened and g.state=="TIDEHAWK")
 print("PASS %d options in 6 tabs by touch, slider and controller at three screen shapes"%ids.size())

func files():
 var path=folder+"pilot.cfg"
 p.path=path
 p.put(g,"difficulty",2)
 p.put(g,"scale",80)
 p.put(g,"stick",1)
 var kept=p.values.duplicate()
 p.values=p.defaults()
 p.restore(g)
 assert(p.values==kept and close(g.get_viewport().scaling_3d_scale,.8))
 # Settings from before this version carry over.
 var old=ConfigFile.new()
 old.set_value("GRAPHICS","Render scale",70)
 old.set_value("GRAPHICS","Sun shadows",0)
 old.set_value("GRAPHICS","Bloom",0)
 old.set_value("AUDIO","Master volume",60)
 old.set_value("AUDIO","Rotor volume",30)
 old.set_value("AUDIO","Effects volume",50)
 old.set_value("CONTROLS","Turn speed",120)
 old.set_value("CONTROLS","Climb speed",10)
 old.set_value("CONTROLS","Vertical axis",1)
 old.set_value("CONTROLS","Stick dead zone",20)
 assert(old.save(path)==OK)
 p.restore(g)
 var want={"scale":70,"shadows":0,"bloom":0,"master":60,"engines":30,"sounds":50,"turn":120,"look":120,"climb":10,"vertical":1,"look_vertical":1,"dead":20}
 for id in p.values: assert(p.of(id)==want.get(id,p.find(id).base),id)
 # Damaged entries fall back to something a row can show.
 var odd=ConfigFile.new()
 odd.set_value("options","scale",83)
 odd.set_value("options","fps",99)
 odd.set_value("options","turn","fast")
 odd.set_value("options","gone",4)
 assert(odd.save(path)==OK)
 p.restore(g)
 assert(p.of("scale")==85 and p.of("fps")==3 and p.of("turn")==100 and not p.values.has("gone"))
 # The scale used to be a share of a canvas of 720 lines. The 3D picture keeps its size on every screen.
 for old_one in [[100,1440.,50],[80,1440.,40],[60,1440.,40],[100,1080.,65],[100,720.,100],[100,480.,100]]:
  assert(p.carried(old_one[0],old_one[1])==old_one[2],str(old_one))
 assert(ProjectSettings.get_setting("display/window/stretch/mode")=="canvas_items")
 # An automatic choice from such a file is measured again. The player's own choice stays.
 for own in [false,true]:
  var before=ConfigFile.new()
  for id in p.PRESETS[1]: before.set_value("options",id,p.PRESETS[1][id])
  before.set_value("options","scale",80 if own else 75)
  before.set_value("phone","level",1)
  before.set_value("phone","scale",75)
  assert(before.save(path)==OK)
  p.restore(g)
  assert(p.fresh!=own and p.advised.is_empty() and p.quality()==1 and p.of("scale")==p.carried(80 if own else 75,p.lines(g)))
  p.save()
  p.restore(g)
  assert(not p.fresh and p.of("scale")==p.carried(80 if own else 75,p.lines(g)))
 DirAccess.remove_absolute(path)
 p.path=folder+"nowhere/pilot.cfg"
 p.put(g,"bloom",0)
 assert(p.save_failed)
 p.path=""
 p.save_failed=false
 fresh()
 print("PASS saved settings, older files, damaged entries and a failed save")

func graphics():
 var view:Viewport=g.get_viewport()
 var turf=func():
  var n=0
  for cell in g.meadow.cells.values(): n+=cell.turf.multimesh.visible_instance_count
  return n
 g.meadow.stream(g,g.world_zones.pad_point(4),100000)
 var full:int=turf.call()
 var counts=[]
 for i in 4:
  p.put(g,"quality",i)
  assert(p.quality()==i)
  counts.append(turf.call())
  assert(Engine.max_fps==[30,60,60,60][i])
  assert(p.of("scale")==p.crisp(i,p.lines(g)))
 assert(counts[0]<counts[1]*.6 and counts[1]<counts[2]*.8 and counts[2]==full and counts[3]>full,str(counts))
 assert(view.msaa_3d==Viewport.MSAA_4X and view.screen_space_aa==Viewport.SCREEN_SPACE_AA_DISABLED and g.sun.directional_shadow_max_distance>219. and g.occlusion.visible)
 p.put(g,"quality",0)
 assert(view.msaa_3d==Viewport.MSAA_DISABLED and not g.environment.glow_enabled and g.sun.shadow_enabled)
 assert(g.mirror.render_target_update_mode==SubViewport.UPDATE_DISABLED and g.sea_material.get_shader_parameter("mirrored")==0.)
 g.update_view(STEP)
 assert(not g.heat_haze.visible)
 # Less smoke at once, and never more than the limit.
 for i in 900: g.weapons.puff(Vector3.ZERO,Vector3.ZERO,Color.WHITE,1.,1.,1.)
 assert(g.weapons.particles.size()==240)
 g.weapons.particles.clear()
 p.put(g,"shadows",0)
 assert(p.quality()==4 and not g.sun.shadow_enabled)
 p.put(g,"quality",2)
 assert(g.weapons.most==g.weapons.LIMIT and g.sea_material.get_shader_parameter("mirrored")==1. and p.values==p.defaults())
 p.put(g,"water",1)
 g.update_view(STEP)
 var half:Vector2i=g.mirror.size
 p.put(g,"water",2)
 g.update_view(STEP)
 assert(absi(g.mirror.size.x-half.x*2)<=2)
 fresh()
 print("PASS four quality levels, %s grass clumps, shadows, edges, smoke and reflections"%str(counts))

func sound():
 p.put(g,"master",0)
 assert(AudioServer.is_bus_mute(0))
 p.put(g,"master",50)
 assert(not AudioServer.is_bus_mute(0) and close(AudioServer.get_bus_volume_db(0),-6.02,.05))
 p.put(g,"engines",50)
 p.put(g,"sounds",20)
 p.put(g,"weather",10)
 p.put(g,"nature",40)
 p.put(g,"alarms",70)
 assert(close(g.engine_db,-23.02,.05) and close(g.weapons.effects_db,-13.98,.05) and close(g.weather_db,-20.,.05) and close(g.nature_db,-7.96,.05) and close(g.alarm_db,-3.1,.05))
 fresh()
 assert(g.engine_db==-17. and g.weapons.effects_db==0. and g.weather_db==0. and g.nature_db==0. and g.alarm_db==0.)
 print("PASS six volume sliders")

# Simulated sight, after Machado, Oliveira and Fernandes, 2009.
const SIGHT=[
 [Vector3(.152286,1.052583,-.204868),Vector3(.114503,.786281,.099216),Vector3(-.003882,-.048116,1.051998)],
 [Vector3(.367322,.860646,-.227968),Vector3(.280085,.672501,.047413),Vector3(-.011820,.042940,.968881)],
 [Vector3(1.255528,-.076749,-.178779),Vector3(-.078411,.930809,.147602),Vector3(.004733,.691367,.303900)]]

func seen(tone:Color,kind:int) -> Vector3:
 var c=tone.srgb_to_linear()
 var v=Vector3(c.r,c.g,c.b)
 if kind>=0: v=Vector3(SIGHT[kind][0].dot(v),SIGHT[kind][1].dot(v),SIGHT[kind][2].dot(v)).clamp(Vector3.ZERO,Vector3.ONE)
 var x=pow((.4124*v.x+.3576*v.y+.1805*v.z)/.9505,1./3.)
 var y=pow(.2126*v.x+.7152*v.y+.0722*v.z,1./3.)
 var z=pow((.0193*v.x+.1192*v.y+.9505*v.z)/1.089,1./3.)
 return Vector3(116.*y-16.,500.*(x-y),200.*(y-z))

func apart(kind:int) -> float:
 var tones=[g.atlas.HELD,g.atlas.FREED,g.GOLD,g.PIN,g.atlas.HOME]
 var least=INF
 for i in 5: for j in i: least=minf(least,seen(tones[i],kind).distance_to(seen(tones[j],kind)))
 return least

func colors():
 var before=[apart(0),apart(1),apart(2)]
 p.put(g,"colors",1)
 assert(minf(apart(0),apart(1))>30. and minf(before[0],before[1])<20.,"%s %s"%[apart(0),apart(1)])
 p.put(g,"colors",2)
 assert(apart(2)>32. and before[2]<20.,str(apart(2)))
 for i in 4:
  p.put(g,"colors",i)
  assert(apart(-1)>32.,"%d %s"%[i,apart(-1)])
  # Every marker stands out from the dark panels behind it.
  for tone in [g.RED,g.GOLD,g.BLUE,g.PIN,g.atlas.HELD,g.atlas.FREED]: assert(seen(tone,-1).x-seen(Color("0b2229"),-1).x>34.,"%d %s"%[i,tone])
 fresh()
 assert(g.RED==Color("ff6549") and g.atlas.FREED==Color("5fe0bd"))
 print("PASS marker colors stay apart for three kinds of color vision")

func difficulty():
 var lost=[]
 var used=[]
 for i in 3:
  p.put(g,"difficulty",i)
  g.hp=100.
  g.defenses.reset(g)
  g.harm(10.)
  lost.append(100.-g.hp)
  g.place_at(0)
  g.craft.position=Vector3(0.,9.,90.)
  g.speed=Vector3(12.,0.,0.)
  g.fuel=90.
  g.mission(1.)
  used.append(90.-g.fuel)
 assert(close(lost[0],lost[1]*.5) and close(lost[2],lost[1]*1.5),str(lost))
 assert(close(used[0],used[1]*.6) and close(used[1],used[2]),str(used))
 # Aim: the same rifleman, many rounds at a still target.
 var wide=[]
 for i in 3:
  p.put(g,"difficulty",i)
  var h=g.hostiles
  h.random.seed=5
  h.rounds.clear()
  g.speed=Vector3.ZERO
  var site=h.sites.values()[0]
  var u=site.units[0]
  for unit in site.units: if unit.arm()=="rifle": u=unit
  var from:Vector3=g.player.position+Vector3(0.,0.,16.)
  for n in 200: h.shoot(g,site,u,h.ARMS.rifle,from,.5)
  var sum=0.
  for shot in h.rounds: sum+=shot.v.normalized().angle_to(Vector3.FORWARD)
  wide.append(sum/h.rounds.size())
  h.rounds.clear()
 assert(wide[0]>wide[1]*1.4 and wide[2]<wide[1]*.85,str(wide))
 fresh()
 print("PASS difficulty: hull lost %s, fuel used %s"%[str(lost),str(used)])

# A gun target 9 m away, at an angle to the nose.
func aiming():
 g.place_at(2)
 var target=null
 for gun in g.guns: if gun.hp>0: target=gun
 # Alone, so that nothing else is in line with the nose.
 var others=g.guns
 g.guns=[target]
 g.hostiles.sites.clear()
 var start:float=target.hp
 var run=func(angle:float,seconds:float) -> Array:
  var q:Vector3=target.node.position
  g.craft.position=Vector3(q.x,q.y+5.,q.z+9.)
  g.craft.rotation=Vector3(0.,angle,0.)
  g.speed=Vector3.ZERO
  g.impacts.reset()
  g.cooldown=0.
  g.trigger_buffer=0.
  target.hp=900.
  target.pending=0.
  g.cannon_held=false
  var rounds:int=g.weapons.missiles.size()
  for i in roundi(seconds*60.):
   g.cooldown-=STEP
   g.controls(STEP)
   g.craft.position=Vector3(q.x,q.y+5.,q.z+9.)
   g.speed=Vector3.ZERO
  return [g.locked,g.craft.rotation.y,g.weapons.missiles.size()-rounds]
 var left=run.call(.9,.3)
 assert(left[0] and close(left[1],.9) and left[2]==0)
 # Auto-fire turns the helicopter and shoots without a finger on the gun.
 p.put(g,"autofire",1)
 left=run.call(.9,.6)
 assert(left[0] and absf(left[1])<.3 and left[2]>0,str(left))
 # Without aim assist only the nose chooses, and nothing turns by itself.
 p.put(g,"aim",0)
 left=run.call(.9,.6)
 assert(not left[0] and close(left[1],.9) and left[2]==0,str(left))
 left=run.call(.12,.6)
 assert(left[0] and close(left[1],.12) and left[2]>0,str(left))
 for shot in g.weapons.missiles: shot.body.queue_free()
 g.weapons.missiles.clear()
 g.guns=others
 target.hp=start
 target.pending=0.
 fresh()
 print("PASS aim assist and auto-fire")

func cameras():
 # The view row and the VIEW button change the same thing.
 p.put(g,"camera",1)
 assert(g.camera_mode==1)
 g.cycle_camera()
 assert(p.reading(g,"camera")==2)
 g.set_camera(1)
 g.place_at(4)
 var turned=[]
 for i in 3:
  p.put(g,"follow",i)
  g.craft.rotation.y=0.
  g.camera_heading=0.
  g.craft.rotation.y=1.
  for k in 10: g.update_camera(STEP)
  turned.append(g.camera_heading)
 assert(turned[0]<turned[1]-.1 and turned[1]<turned[2]-.1,str(turned))
 # Reduced motion keeps the camera at one distance at any speed.
 p.put(g,"follow",1)
 var far=[]
 for calm in 2:
  p.put(g,"calm",calm)
  for pace in [0.,60.]:
   g.speed=Vector3(0.,0.,-pace)
   for k in 90: g.update_camera(STEP)
   far.append(g.cam.position.distance_to(g.craft.position))
 assert(far[1]>far[0]+4. and close(far[2],far[3],.2),str(far))
 g.walker.stride=.5
 g.walker.velocity=Vector3(0.,0.,-4.)
 g.walker.grounded=true
 g.walker.still=false
 var bob:float=g.walker.eye(Vector3.ZERO).y
 g.walker.active=true
 g.walker.view(g,STEP)
 g.walker.active=false
 assert(g.walker.still and bob>g.walker.eye(Vector3.ZERO).y+.01)
 g.speed=Vector3.ZERO
 fresh()
 # ALWAYS DAY stops the clock before sunset and starts it after dawn.
 p.put(g,"day",1)
 g.sky.hour=23.
 g.sky.advance(g,STEP)
 assert(g.sky.hour==g.sky.EVENING and g.sky.day>.9)
 g.sky.hour=2.
 for i in 40: g.sky.advance(g,1.)
 assert(g.sky.hour>=g.sky.MORNING and g.sky.hour<10.)
 fresh()
 g.sky.hour=16.9
 for i in 30: g.sky.advance(g,1.)
 assert(g.sky.hour>17.)
 g.sky.hour=10.
 print("PASS camera view, follow speed, reduced motion and time of day")

func touching():
 g.place_at(4)
 g.sync_controllers([])
 # Fixed: the corner works and the rest of the left side does not.
 var spot=Vector2(330.,380.)
 tap(spot,1)
 assert(g.fingers.is_empty())
 # Floating: the stick is centred under the thumb, on all three ways of moving.
 p.put(g,"stick",1)
 tap(spot,1)
 assert(g.fingers.size()==1 and g.stick_center(0)==spot)
 drag(spot+Vector2(g.THROW,0.),1)
 g.controls(STEP)
 assert(g.stick.x>.99 and absf(g.stick.y)<.01)
 tap(spot,2)
 assert(g.fingers.size()==1)
 tap(spot,1,false)
 assert(g.fingers.is_empty() and g.stick_center(0)==Vector2(164.,560.))
 # Close to an edge the whole stick stays on the screen.
 tap(Vector2(5.,715.),1)
 assert(g.stick_center(0)==Vector2(129.,591.))
 tap(Vector2(5.,715.),1,false)
 # The gauges, radar and right-hand buttons are not part of it.
 for other in [Vector2(100.,60.),Vector2(700.,500.),g.stick_center(1),g.weapon_center(2)]: assert(not g.floats(other))
 tap(g.stick_center(1),1)
 assert(g.fingers[1].role==g.TouchRole.LOOK)
 tap(g.stick_center(1),1,false)
 g.walker.active=true
 tap(spot,1)
 assert(g.fingers.size()==1 and g.fingers[1].role==g.TouchRole.MOVE and g.stick_center(0)==spot)
 tap(spot,1,false)
 g.walker.active=false
 # A vehicle has arrows in place of the stick, wherever that setting stands.
 g.rover.active=true
 g.rover.station(g,"badger",g.world_zones.pad_point(4)+Vector3(12.,0.,0.),0.)
 tap(spot,1)
 assert(g.fingers[1].role==g.TouchRole.LOOK)
 tap(spot,1,false)
 tap(Vector2(60.,650.),1)
 assert(g.fingers[1].role==g.TouchRole.LEFT)
 tap(Vector2(60.,650.),1,false)
 g.rover.active=false
 g.rover.remove(g)
 g.player=g.craft
 # Both layers fade on their own, and only during play.
 p.put(g,"hud",60)
 p.put(g,"touch",40)
 g.update_view(STEP)
 assert(close(g.hud.modulate.a,.6) and close(g.touch.modulate.a,.4) and g.touch.visible)
 g.state="PAUSED"
 g.update_view(STEP)
 assert(g.hud.modulate.a==1. and not g.touch.visible)
 g.state=""
 g.pad=3
 g.update_view(STEP)
 assert(not g.touch.visible)
 g.pad=-1
 # The map still opens with the radar off.
 p.put(g,"radar",0)
 tap(Vector2(g.hud.size.x-190.,105.),1)
 assert(g.state=="WORLD MAP")
 g.state=""
 fresh()
 print("PASS fixed and floating sticks, fading and the map without a radar")

func vibration():
 var z=g.haptics
 z.ready_at=0
 z.last=[]
 g.harm(8.)
 assert(z.last[2]=="phone" and z.last[0]>.5)
 # The phone rests between pulses, and never ticks for single rounds.
 z.last=[]
 g.harm(8.)
 assert(z.last.is_empty())
 z.ready_at=0
 z.pulse(g,.14,.04)
 assert(z.last.is_empty())
 g.pad=5
 z.pulse(g,.14,.04)
 assert(z.last[2]=="pad" and close(z.last[0],.14))
 p.put(g,"buzz",1)
 z.pulse(g,.8,.1)
 assert(close(z.last[0],.4))
 p.put(g,"buzz",0)
 z.last=[]
 z.pulse(g,1.,.1)
 assert(z.last.is_empty())
 g.pad=-1
 fresh()
 g.hit=0.
 print("PASS vibration for phone and controller, light and off")

# Made-up phones: lines of the screen, and milliseconds at HIGH and 100% that stay and that grow with the picture.
func phones():
 var Tuner=load("res://tuner.gd")
 var last=9
 for phone in [[1440.,1.,8.,2],[1440.,2.,24.,2],[1080.,3.,14.,1],[1080.,5.,40.,0],[1080.,20.,90.,0]]:
  var t=Tuner.new()
  t.tall=phone[0]
  var asked=[]
  var time=func(level,scale):
   asked.append([level,scale])
   return (phone[1]+phone[2]*pow(scale*.01,2.))*[.3,.55,1.][level]
  var found:Dictionary=await t.pick(time)
  assert(found.level==phone[3] and found.level<=last and asked.size()<=6,str(phone,found))
  last=found.level
  # It holds the speed wherever anything can, with a picture that is neither coarse nor finer than the eye.
  if phone[2]<50.: assert(time.call(found.level,found.scale)<=t.AIM+.01,str(phone,found))
  var lines:float=found.scale*.01*phone[0]
  assert(found.scale>=40 and found.scale%5==0 and lines>=minf(t.SHARP[found.level],phone[0])-1. and lines<1120.,str(phone,found))
 assert(p.crisp(0,1440.)==45 and p.crisp(1,1440.)==55 and p.crisp(3,1440.)==85 and p.crisp(2,1440.)==75 and p.crisp(2,1080.)==100 and p.crisp(3,720.)==100)
 # What was found is kept, and a reset goes back to it.
 var path=folder+"phone.cfg"
 p.path=path
 p.restore(g)
 assert(p.fresh and p.advised.is_empty())
 p.accept(g,1,65,true)
 assert(p.quality()==1 and p.of("scale")==65 and p.of("fps")==1)
 p.put(g,"quality",3)
 p.put(g,"scale",90)
 p.restore(g)
 assert(not p.fresh and p.quality()==3 and p.of("scale")==90 and p.advised.level==1)
 p.tab=1
 p.reset_tab(g)
 assert(p.quality()==1 and p.of("scale")==65)
 p.path=""
 p.values=p.defaults()
 p.advised={}
 p.fresh=false
 p.apply(g)
 print("PASS settings for five made-up phones, kept and found again after a reset")

# Privacy, credits and licenses. The store needs the same privacy text inside the game and online.
func privacy():
 var about=p.about
 g.state="PAUSED"
 p.opened=true
 p.select_tab(p.TABS.size()-1)
 tap(p.test_rect(g).get_center())
 assert(about.opened and about.page==0)
 about.laid(g)
 assert(about.longest==0.)
 var online=FileAccess.get_file_as_string("res://PRIVACY.md")
 for text in about.PRIVACY: assert(text in online,text)
 # Nothing in the game can reach the network, as the text says.
 for path in DirAccess.get_files_at("res://"):
  if not path.ends_with(".gd"): continue
  var code=FileAccess.get_file_as_string("res://"+path)
  for word in ["HTTPRequest","HTTPClient","WebSocket","StreamPeerTCP","shell_open"]: assert(not word in code,path)
 tap(about.tab(g,1).get_center())
 assert(about.page==1 and "Poly Haven" in str(about.words()) and "MakeHuman" in str(about.words()))
 tap(about.tab(g,2).get_center())
 var all=str(about.words())
 for word in ["Kevin Ngo","Permission is hereby granted","FreeType","Jolt"]: assert(word in all,word)
 about.laid(g)
 assert(about.longest>1000.)
 var middle:Vector2=about.view(g).get_center()
 tap(middle)
 var e=InputEventScreenDrag.new()
 e.position=middle
 e.relative=Vector2(0.,-300.)
 g._input(e)
 tap(middle,0,false)
 assert(about.scroll==300.)
 about.move(1e9)
 assert(about.scroll==about.longest)
 press(JOY_BUTTON_LEFT_SHOULDER)
 assert(about.page==1 and about.scroll==0.)
 press(JOY_BUTTON_B)
 assert(not about.opened and p.opened)
 p.close(g)
 fresh()
 print("PASS privacy, credits and licenses open from the settings, and the privacy text is the one online")

func put_game(rescued:int,done:bool,freed:Array):
 g.stage=rescued
 g.sortie_complete=done
 g.world_zones.liberated.clear()
 g.world_zones.destroyed.clear()
 for rank in freed:
  g.world_zones.liberated[rank]=true
  for id in g.world_zones.Strongholds.targets(rank): g.world_zones.destroyed[id]=true
 for site in rescued: for id in g.world_zones.EMPLACEMENTS[site]: g.world_zones.destroyed[id]=true

func slots():
 var s=g.saves
 var z=g.world_zones
 var calls=[0]
 s.folder=folder
 s.restart=func(_g): calls[0]+=1
 g.checkpoint_path=folder+"now.json"
 g.state="TIDEHAWK"
 tap(g.saves_button_rect().get_center())
 assert(s.opened and s.cards.size()==4 and s.cards.all(func(c): return c.is_empty()))
 # A new player has nothing to save, load or clear.
 s.pick(1)
 s.press(g,0)
 assert(s.status!="" and not FileAccess.file_exists(s.file(1)))
 s.pick(0)
 s.press(g,1)
 assert(s.status!="" and calls[0]==0)
 key(KEY_ESCAPE)
 assert(not s.opened)
 # Save two different games to two slots, from the pause screen.
 put_game(2,false,[])
 assert(g.save_checkpoint()==OK)
 g.state="PAUSED"
 tap(g.saves_button_rect().get_center())
 tap(s.card_rect(g,1).get_center())
 tap(s.action_rect(g,0).get_center())
 assert(s.kept(1) and s.cards[1].freed==2 and not s.cards[1].started and s.status.contains("slot 1"))
 put_game(3,true,[4,5])
 assert(g.save_checkpoint()==OK)
 s.refresh(g)
 s.pick(3)
 press(JOY_BUTTON_A)
 assert(s.cards[3].freed==5 and s.cards[3].credits==z.credits(3) and s.cards[3].credits>0)
 # Overwriting, loading, deleting and starting again all ask first.
 s.pick(1)
 var held=FileAccess.get_file_as_string(s.file(1))
 tap(s.action_rect(g,0).get_center())
 assert(s.asking=="save" and FileAccess.get_file_as_string(s.file(1))==held)
 # The safe answer is already selected.
 press(JOY_BUTTON_A)
 assert(s.asking=="" and FileAccess.get_file_as_string(s.file(1))==held)
 tap(s.action_rect(g,1).get_center())
 assert(s.asking=="load" and calls[0]==0)
 press(JOY_BUTTON_B)
 assert(s.asking=="" and s.opened)
 # Not during a fight.
 g.shots.append([Node3D.new(),Vector3.ZERO,1.])
 s.pick(2)
 s.press(g,0)
 assert(s.status.contains("fight") and not FileAccess.file_exists(s.file(2)))
 g.shots[0][0].free()
 g.shots.clear()
 # Loading puts the slot in place of the current game and rebuilds the world.
 s.pick(1)
 s.press(g,1)
 s.press(g,0)
 assert(calls[0]==1 and s.resume and g.checkpoint_path=="" and not s.opened)
 assert(FileAccess.get_file_as_string(folder+"now.json")==FileAccess.get_file_as_string(s.file(1)))
 # Nothing the old world still does can touch the loaded file.
 g.save_checkpoint()
 assert(FileAccess.get_file_as_string(folder+"now.json")==held)
 var other=load("res://main.tscn").instantiate()
 other.checkpoint_path=folder+"now.json"
 other.camera_settings_path=""
 other.preferences.path=""
 root.add_child(other)
 await process_frame
 assert(other.state=="" and other.stage==2 and not other.sortie_complete and not s.resume)
 assert(other.begun() and other.guns.filter(func(gun): return gun.hp>0).size()<other.guns.size())
 other.queue_free()
 await process_frame
 # A new game clears the current file and leaves the slots.
 g.checkpoint_path=folder+"now.json"
 s.open(g)
 s.press(g,1)
 assert(s.asking=="new" and FileAccess.file_exists(folder+"now.json"))
 s.press(g,0)
 assert(calls[0]==2 and not FileAccess.file_exists(folder+"now.json") and FileAccess.file_exists(s.file(1)) and FileAccess.file_exists(s.file(3)))
 s.resume=false
 # A damaged slot is named as such. It cannot be loaded but can be deleted.
 g.checkpoint_path=folder+"now.json"
 var file=FileAccess.open(s.file(2),FileAccess.WRITE)
 file.store_string("{\"version\":99}")
 file.close()
 s.open(g)
 assert(s.cards[2].has("broken") and not s.kept(2))
 s.pick(2)
 s.press(g,1)
 assert(s.status!="" and calls[0]==2)
 s.press(g,2)
 s.press(g,0)
 assert(not FileAccess.file_exists(s.file(2)) and s.cards[2].is_empty())
 # A folder that cannot be written leaves the message, not a lost game.
 s.folder=folder+"nowhere/"
 s.refresh(g)
 s.pick(1)
 s.press(g,0)
 assert(s.status.begins_with("Could not save"))
 s.folder=folder
 s.close(g)
 for size in [Vector2(1280.,720.),Vector2(1600.,720.)]:
  g.hud.size=size
  s.open(g)
  for i in 4:
   s.pick(i)
   assert(s.card_rect(g,i).end.y<size.y-40. and not s.card_rect(g,i).intersects(s.panel(g)))
   for k in s.actions(g).size(): assert(s.panel(g).encloses(s.action_rect(g,k)) and s.action_rect(g,k).size.y>=50.)
  s.close(g)
 g.hud.size=Vector2(1280.,720.)
 assert(s.date(0).contains("19") and s.date(1798761600).contains("202"))
 print("PASS three slots: saving, asking, loading, new games, damaged files and failed writes")

func menus():
 g.checkpoint_path=""
 put_game(3,true,[])
 g.state=""
 # The Android back button: pause, main menu, and one step back from any screen.
 g.go_back()
 assert(g.state=="PAUSED")
 var boxes=[g.hangar_button_rect(),g.saves_button_rect(),g.settings_button_rect(),g.menu_button_rect()]
 for i in 4:
  assert(boxes[i].end.x<g.hud.size.x-20. and boxes[i].size.y>=56.)
  for j in i: assert(not boxes[i].intersects(boxes[j]))
 g.craft.position=Vector3(5.,9.,40.)
 tap(g.menu_button_rect().get_center())
 assert(g.state=="TIDEHAWK")
 tap(g.settings_button_rect().get_center())
 g.go_back()
 assert(g.state=="TIDEHAWK" and not p.opened)
 tap(g.saves_button_rect().get_center())
 g.go_back()
 assert(g.state=="TIDEHAWK" and not g.saves.opened)
 # CONTINUE goes on from the same place.
 tap(g.title_button(0).get_center())
 assert(g.state=="" and g.craft.position==Vector3(5.,9.,40.))
 tap(Vector2(g.hud.size.x-190.,105.))
 assert(g.state=="WORLD MAP")
 g.go_back()
 assert(g.state=="")
 assert(not quit_on_go_back)
 # The performance test starts from the GRAPHICS tab, and only at the title.
 g.state="PAUSED"
 p.opened=true
 p.select_tab(1)
 assert(not p.testable(g))
 tap(p.test_rect(g).get_center())
 assert(g.benchmark==null)
 tap(p.tune_rect(g).get_center())
 var calls=[0]
 g.saves.restart=func(_g): calls[0]+=1
 assert(not g.Tuner.wanted)
 g.state="TIDEHAWK"
 tap(p.tune_rect(g).get_center())
 assert(g.Tuner.wanted and calls[0]==1 and not p.opened)
 g.Tuner.wanted=false
 p.opened=true
 tap(p.test_rect(g).get_center())
 assert(g.benchmark!=null and not p.opened)
 print("PASS pause and title buttons, the back button and the performance test")

func run():
 seed(5)
 folder="user://check-settings-%d-"%OS.get_process_id()
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 p=g.preferences
 p.path=""
 root.add_child(g)
 await process_frame
 g.set_process(false)
 g.set_physics_process(false)
 g.hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
 g.hud.size=Vector2(1280.,720.)
 menu()
 files()
 graphics()
 privacy()
 sound()
 colors()
 g.stage=3
 g.sortie_complete=true
 g.place_at(4)
 g.hostiles.raise(g,4)
 difficulty()
 aiming()
 cameras()
 touching()
 vibration()
 await phones()
 await slots()
 menus()
 for name in DirAccess.get_files_at("user://"): if name.begins_with(folder.get_file()): DirAccess.remove_absolute("user://"+name)
 g.queue_free()
 await process_frame
 quit()
