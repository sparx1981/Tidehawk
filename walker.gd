extends Node3D
# The pilot on foot, seen through their eyes. This node sits at the middle of the body.
const Kit=preload("res://hostile_kit.gd")
const Impacts=preload("res://impacts.gd")
const Swell=preload("res://swell.gd")
const Firearms=preload("res://firearms.gd")
const Hands=preload("res://hands.gd")
const Strokes=preload("res://strokes.gd")
const RACK=preload("res://gear/rack.png")
const TALL=1.5            # The same build as the enemy troops.
const MIDDLE=.75
const EYE=1.38
const WIDE=.30
const STEP_UP=.55
const WALK=3.2
const RUN=6.4
const SWIM=2.1
const CRAWL=3.1             # Front crawl, for who runs.
const BREATHS=[.66,.84]    # Strokes a second: breaststroke, and both arms of the crawl.
const LEAP=5.4
const FALL=15.
const STEEP=1.25          # Steepest ground to climb, as rise over run.
const WOUND=2.1           # Enemy rounds are rated against a hull.
const HEAL_AFTER=5.
const HEAL=13.
const USE=1.7             # Arm's length from a vehicle.
const CALL_FROM=25.       # Call the helicopter over from farther than this.
const HARD=["tank","siege","juggernaut","bunker","frigate","warden","gunship","sam","ciws","deckgun","mast"]
const FINGER_LOOK=.0042
const MOUSE_LOOK=.0026
var active=false
var feet:=Vector3.ZERO
var yaw=0.
var pitch=0.
var velocity:=Vector3.ZERO
var grounded=true
var swimming=false
var afloat=0.              # Eased: 1 in the water, with the eyes close to it.
var crawl=0.               # Eased: 0 breaststroke, 1 front crawl.
var tread=1.               # Eased: 1 when only keeping afloat.
var stroke=0.              # Counts strokes.
var health=100.
var calm=0.
var gun="rifle"
var loaded=30
var stowed={}             # Rounds left in the guns on the pilot's back.
var coming=""             # The gun to raise next.
var swap=0.
var reload=0.
var work=0.               # 1 while the gun is tipped for reloading.
var dry=false             # Reloading from empty: the action needs working too.
var racking=0.
var cooldown=0.
var spread=0.
var kick=0.               # Recoil still to settle.
var aim=0.                # 0 from the hip, 1 down the sights.
var aiming=false
var running=false
var stride=0.
var dip=0.                # Smooths steps and landings for the eye.
var bites={}              # Part damage on armored targets, by unit.
var mark=0.               # Hit marker timer.
var felled=false
var pain=Vector3.ZERO     # Which way the last hit came from.
var pain_time=0.
var firing=false
var leap=false
var trunks:Array=[]
var trunk_time=0.
var taught=false
var hands:Hands
var sounds={}
var random=RandomNumberGenerator.new()

func build(g):
 hands=Hands.new()
 g.cam.add_child(hands)
 hands.build()
 for spec in [["shot",.20,150.,.96],["step",.11,70.,.5],["click",.07,900.,.7],["splash",.30,60.,.9]]:
  add_sound(spec[0],g.impacts.noise(spec[1],spec[2],spec[3]))
 for key in ["rifle","pistol","shotgun","longshot","mag_out","mag_in","action","bolt_open","bolt_close","pump","shell","draw","dry"]: add_sound(key,load("res://sounds/guns/%s.wav"%key))

func add_sound(key:String,stream:AudioStream):
 var player=AudioStreamPlayer.new()
 player.stream=stream
 player.max_polyphony=4
 add_child(player)
 sounds[key]=player

func spec() -> Dictionary: return Firearms.ALL[gun]

func full() -> int: return spec().rounds

func say(g,key:String,volume:float,pitch_to=1.):
 sounds[key].volume_db=volume+g.weapons.effects_db
 sounds[key].pitch_scale=pitch_to*random.randf_range(.94,1.06)
 sounds[key].play()

# ---- Getting in and out ----

# What the action button would do now, or nothing.
func action(g) -> String:
 if g.state!="": return ""
 if g.rover.active: return "GET OUT" if g.rover.can_leave() else ""
 if not active: return "GET OUT" if g.impacts.landed else ""
 var job:String=g.missions.action(g)
 if job!="": return job
 if not g.missions.hold.is_empty() or not g.operations.hold.is_empty(): return ""
 job=g.operations.action(g)
 if job!="": return job
 if craft_gap(g,feet)<USE or near_rover(g) or not g.rides.offer(g,USE).is_empty(): return "GET IN"
 if flat(feet,g.craft.position)>CALL_FROM and not g.hostiles.engaged(): return "CALL HELICOPTER"
 return ""

# Close enough to drive off in the parked vehicle, and closer than the helicopter.
func near_rover(g) -> bool:
 if not g.rover.placed or g.rover.wrecked: return false
 var gap:float=g.rover.gap(feet)
 return gap<USE+(2.2 if g.rover.water() else 0.) and gap<craft_gap(g,feet)

func act(g):
 match action(g):
  "GET OUT":
   if g.rover.active: step_out(g)
   else: leave(g)
  "GET IN":
   climb_in(g)
  "CALL HELICOPTER": summon(g)
  "": pass
  _:
   if g.missions.action(g)!="": g.missions.act(g)
   else: g.operations.act(g)

# Into whatever is closest: the helicopter, the vehicle left here, or one that belongs to somebody else.
func climb_in(g):
 var pick:Dictionary=g.rides.offer(g,USE)
 var near:float=INF if pick.is_empty() else pick.gap
 if near_rover(g) and g.rover.gap(feet)-(2.2 if g.rover.water() else 0.)<=near: drive_off(g)
 elif craft_gap(g,feet)<=minf(near,USE) or pick.is_empty(): board(g)
 else: g.rides.take(g,pick)

# How far off troops can pick the pilot out, against a helicopter.
func noticed() -> float:
 if not active: return 1.
 return 1. if firing else lerpf(.45,.85,clampf(Vector2(velocity.x,velocity.z).length()/RUN,0.,1.))

static func flat(a:Vector3,b:Vector3) -> float: return Vector2(a.x-b.x,a.z-b.z).length()

# Distance from a point to the side of the parked helicopter.
func craft_gap(g,p:Vector3) -> float:
 var along:Vector3=-g.craft.global_basis.z.slide(Vector3.UP).normalized()
 var d:Vector3=p-g.craft.position
 if absf(d.y)>3.: return INF
 d.y=0.
 return (d-along*clampf(d.dot(along),-2.6,1.9)).length()-.85

# From the driver's seat to the ground beside the vehicle.
func step_out(g):
 var v=g.rover
 # Jetties and landing stages stand higher above the water than a step.
 var high=1.55 if v.water() else 1.2
 if v.water():
  var up:Vector3=g.operations.ladder(g,v.base)
  if up!=Vector3.INF:
   v.leave()
   feet=up
   begin(g,v.look_yaw)
   return
 for turn in [-PI*.5,PI*.5,PI,0.]:
  for reach in [.7,1.1,1.8]+([2.6,3.6] if v.water() else []):
   var way:Vector3=Vector3.FORWARD.rotated(Vector3.UP,v.yaw-turn)
   var half:float=v.shape.wide*.5 if absf(sin(turn))>.5 else v.shape.long*.5
   var q:Vector3=v.base+way*(half+reach)
   var y=floor_at(g,q.x,q.z,v.base.y+(1. if v.water() else .2))
   if absf(y-v.base.y)>high or y<-.6 or not room(g,Vector3(q.x,y,q.z)): continue
   v.leave()
   feet=Vector3(q.x,y,q.z)
   begin(g,v.look_yaw)
   return
 if v.water(): overboard(g)
 else: g.hostiles.say("NO ROOM TO GET OUT HERE",2.)

# Over the side of a boat, into the water.
func overboard(g):
 var v=g.rover
 var spot:Vector3=v.base+Vector3.FORWARD.rotated(Vector3.UP,v.yaw+PI*.5)*(v.shape.wide*.5+.6)
 var heading:float=v.look_yaw
 v.leave()
 feet=Vector3(spot.x,-.86,spot.z)
 begin(g,heading)
 g.atmosphere.waves.splash(feet,.3)

func drive_off(g):
 active=false
 hands.hide()
 g.rover.enter(g)

# Thrown clear of a burning vehicle.
func bail(g):
 var v=g.rover
 var best=Vector3.INF
 for i in 12:
  for reach in [3.2,4.4]:
   var q:Vector3=v.base+Vector3.FORWARD.rotated(Vector3.UP,v.yaw+PI*.5+TAU*i/12.)*reach
   q.y=floor_at(g,q.x,q.z,v.base.y+.6)
   if best==Vector3.INF and absf(q.y-v.base.y)<2. and room(g,q): best=q
 if best==Vector3.INF: best=v.base+Vector3.FORWARD.rotated(Vector3.UP,v.yaw+PI*.5)*3.-Vector3.UP*.86 if v.water() else v.base+Vector3.UP*.1
 feet=best
 begin(g,v.yaw)
 health=60.
 dip=.6

func leave(g):
 var heading:float=g.craft.rotation.y
 for turn in [PI*.5,-PI*.5,PI*.62,-PI*.62,PI*.38,-PI*.38,0.,PI]:
  for reach in [1.7,2.2,3.6]:
   var q:Vector3=g.craft.position+Vector3.FORWARD.rotated(Vector3.UP,heading+turn)*reach
   var y=floor_at(g,q.x,q.z,g.impacts.deck+.1)
   if absf(y-g.impacts.deck)>1.1 or y<-.4 or not room(g,Vector3(q.x,y,q.z)): continue
   feet=Vector3(q.x,y,q.z)
   begin(g,heading)
   return
 g.hostiles.say("NO ROOM TO GET OUT HERE",2.)

func begin(g,heading:float):
 active=true
 yaw=heading
 pitch=-.04
 velocity=Vector3.ZERO
 grounded=true
 swimming=false
 afloat=0.
 crawl=0.
 tread=1.
 health=100.
 calm=0.
 for name in Firearms.ORDER: stowed[name]=Firearms.ALL[name].rounds
 loaded=full()
 swap=0.
 reload=0.
 work=0.
 dry=false
 racking=0.
 hands.low=1.              # Raise the gun on getting out.
 aiming=false
 aim=0.
 dip=.35
 bites.clear()
 place()
 reset_physics_interpolation()
 g.player=self
 g.hostiles.grounded=true
 g.speed=Vector3.ZERO
 g.locked=false
 g.held_target=null
 release(g)
 if not taught:
  taught=true
  g.hostiles.say("LEFT STICK WALKS   /   RIGHT STICK LOOKS   /   LB CHANGES GUNS" if g.pad>=0 else ("DRAG THE RIGHT SIDE TO LOOK   /   TAP THE GUN TO CHANGE IT" if OS.has_feature("mobile") else "WASD WALKS   /   MOUSE LOOKS AND FIRES   /   1 TO 4 CHANGE GUNS"),5.)

func release(g):
 g.fingers.clear()
 g.trigger_buffer=0.
 g.rocket_buffer=0.
 g.stick=Vector2.ZERO
 g.right_stick=Vector2.ZERO
 firing=false
 leap=false

func board(g):
 if g.player==g.craft: return
 if g.rover.active: g.rover.leave()
 active=false
 g.hostiles.grounded=false
 g.player=g.craft
 g.speed=Vector3.ZERO
 g.camera_heading=g.craft.rotation.y
 g.altitude_trim=0.
 hands.hide()
 release(g)
 capture(false)

# Bring the helicopter to the closest flat spot, out of sight if possible.
func summon(g):
 var was:Vector3=g.craft.position
 var turned:Vector3=g.craft.rotation
 var height:float=g.impacts.gear(g)
 for reach in [8.,11.,15.,20.,26.]:
  for i in 12:
   var q=feet+Vector3.BACK.rotated(Vector3.UP,yaw+TAU*(i+1)/12.)*reach
   g.craft.position=Vector3(q.x,maxf(feet.y+6.,g.height(q.x,q.z)+6.),q.z)
   if g.impacts.trouble(g)!="" or not room(g,Vector3(q.x,feet.y,q.z),2.6): continue
   var y:float=g.impacts.surface(g,Vector2(q.x,q.z),g.craft.position.y)
   if absf(y-feet.y)>9.: continue
   g.craft.position.y=y+height
   g.craft.rotation=Vector3(0.,turned.y,0.)
   g.impacts.deck=y
   g.impacts.tilt=g.impacts.slope(g,g.craft.position)
   g.craft.basis=g.impacts.tilt*Basis(Vector3.UP,turned.y)
   g.craft.reset_physics_interpolation()
   g.hostiles.say("YOUR HELICOPTER IS %d M AWAY"%roundi(flat(feet,g.craft.position)),3.)
   return
 g.craft.position=was
 if floor_at(g,feet.x,feet.z,feet.y+.5)<-.7: hoist(g)
 else: g.hostiles.say("NO FLAT GROUND NEAR YOU FOR THE HELICOPTER",3.)

# Out at sea the helicopter hovers overhead and winches the swimmer up.
func hoist(g):
 g.craft.rotation=Vector3(0.,yaw,0.)
 g.craft.position=Vector3(feet.x,g.flight_surface(Vector2(feet.x,feet.z))+4.,feet.z)
 g.craft.reset_physics_interpolation()
 g.impacts.take_off(g)
 g.impacts.spin=1.
 g.impacts.tilt=Basis.IDENTITY
 board(g)
 g.atmosphere.waves.splash(feet,.3)
 g.hostiles.say("WINCHED UP FROM THE WATER",3.)

# ---- Moving ----

# The surface to stand on: ground, road, or the top of something low enough to step onto.
func floor_at(g,x:float,z:float,from:float) -> float:
 var y:float=g.height(x,z)
 var road:float=g.roads.surface(Vector2(x,z),from+STEP_UP,y)
 if road>.05: y=maxf(y,road) # Zero means no road.
 return maxf(y,g.impacts.solids.top(x,z,from+STEP_UP))

func room(g,p:Vector3,wide=WIDE) -> bool:
 if g.impacts.solids.push(p+Vector3.UP*(STEP_UP+.01),wide,0.,TALL-STEP_UP)!=Vector3.ZERO: return false
 for item in g.forest.trees_near(Vector2(p.x,p.z),wide+1.4):
  if flat(item[0].origin,p)<g.forest.trunk(item).x*.8+wide: return false
 return true

func place(): position=feet+Vector3.UP*MIDDLE

func facing() -> Vector3: return Vector3.FORWARD.rotated(Vector3.UP,yaw)

func gaze() -> Vector3: return Vector3.FORWARD.rotated(Vector3.RIGHT,pitch+kick*.03).rotated(Vector3.UP,yaw)

var still=false            # Reduced motion.

func eye(middle:Vector3) -> Vector3:
 var bob=(0. if still else 1.)*sin(stride*PI)*.022*clampf(Vector2(velocity.x,velocity.z).length()/WALK,0.,1.2) if grounded else 0.
 return middle+Vector3.UP*(EYE-MIDDLE-dip+bob-afloat*.25+ride())

# What the stroke does to the head: up and down, and from side to side.
func ride() -> float: return 0. if still or afloat<=0. else Strokes.lift(crawl,fposmod(stroke,1.))*afloat*(1.-tread)

func roll() -> float: return 0. if still or afloat<=0. else Strokes.roll(crawl,fposmod(stroke,1.))*afloat*(1.-tread)

func look(by:Vector2,g):
 # Slow down over a target, so fingers and sticks can settle on it.
 var drag:float=g.preferences.share("look")*(.55 if on_target and g.pad>=0 and g.preferences.on("aim") else 1.)*lerpf(1.,.6*minf(1.,spec().zoom/44.),aim)
 yaw=wrapf(yaw-by.x*drag,-PI,PI)
 pitch=clampf(pitch-by.y*drag*(-1. if g.preferences.on("look_vertical") else 1.),-1.35,1.35)

var on_target=false

func read(g,dt:float) -> Vector2:
 var move=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 move+=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
 var fast=Input.is_key_pressed(KEY_SHIFT)
 var sights=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
 firing=Input.is_key_pressed(KEY_CTRL) or (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
 var turn=Vector2.ZERO
 if g.pad>=0:
  var v=Vector2(Input.get_joy_axis(g.pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(g.pad,JOY_AXIS_LEFT_Y))
  if v.length_squared()>0.: move=g.filtered_axis(v)
  turn=g.filtered_axis(Vector2(Input.get_joy_axis(g.pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(g.pad,JOY_AXIS_RIGHT_Y)))
  firing=firing or Input.get_joy_axis(g.pad,JOY_AXIS_TRIGGER_RIGHT)>.4 or g.down(JOY_BUTTON_RIGHT_SHOULDER)
  sights=sights or Input.get_joy_axis(g.pad,JOY_AXIS_TRIGGER_LEFT)>.4
  fast=fast or g.down(JOY_BUTTON_LEFT_STICK)
 for finger in g.fingers.values():
  if finger.role==g.TouchRole.MOVE: move=g.filtered_axis((finger.point-g.stick_center(g.TouchRole.MOVE))/g.THROW)
  elif finger.role==g.TouchRole.GUN: firing=true
 if turn!=Vector2.ZERO: look(turn*turn.length()*Vector2(2.9,1.9)*dt,g)
 move=move.limit_length()
 g.stick=move
 # A stick pushed right up runs.
 running=(fast or (move.length()>.93 and (g.pad>=0 or not g.fingers.is_empty()))) and move.y<-.55 and not firing and aim<.2 and reload<=0.
 aiming=sights or g.sights
 return move

func advance(g,dt:float):
 g.impacts.rest(dt)
 cooldown-=dt
 mark=maxf(0.,mark-dt)
 pain_time=maxf(0.,pain_time-dt)
 spread=move_toward(spread,0.,dt*spec().settle)
 kick=lerpf(kick,0.,1.-exp(-dt*11.))
 dip=lerpf(dip,0.,1.-exp(-dt*9.))
 aim=move_toward(aim,1. if aiming and not running and reload<=0. and swap<=0. and not swimming else 0.,dt*(6. if spec().zoom>30. else 4.))
 handling(g,dt)
 calm+=dt
 if calm>HEAL_AFTER: health=minf(100.,health+HEAL*dt)
 trunk_time-=dt
 if trunk_time<=0.:
  trunk_time=.2
  trunks.clear()
  for item in g.forest.trees_near(Vector2(feet.x,feet.z),7.): trunks.append([item[0].origin,g.forest.trunk(item)])
 var move=read(g,dt)
 stroll(g,move,dt)
 shoot(g,dt)
 g.speed=velocity
 if health<=0.:
  g.state="PILOT DOWN"
  g.hostiles.grounded=true
  g.hangar.reset_hover()
  capture(false)

func stroll(g,move:Vector2,dt:float):
 var ground=floor_at(g,feet.x,feet.z,feet.y)
 swimming=ground<-.72 and feet.y<-.2
 var pace=(CRAWL if running else SWIM) if swimming else lerpf(RUN if running else WALK,WALK*.55,aim)
 if not swimming and ground<0.: pace*=lerpf(1.,.55,clampf(-ground/.7,0.,1.))
 var want=Vector3(move.x,0.,move.y).rotated(Vector3.UP,yaw)*pace
 var grip=(34. if grounded else 7.) if not swimming else 8.
 var run=Vector3(velocity.x,0.,velocity.z).move_toward(want,dt*grip)
 var was=feet
 var step=run*dt
 # Try the full step, then slide along each axis.
 for way in [step,Vector3(step.x,0.,0.),Vector3(0.,0.,step.z)]:
  if way.length_squared()<1e-9: continue
  var q=feet+way
  var y=floor_at(g,q.x,q.z,feet.y)
  var climb=y-feet.y
  var limit=STEP_UP+(.55 if swimming else 0.)
  if climb>limit: continue
  # Only bare slopes are too steep. Steps and ledges pass the test above.
  if grounded and not swimming and g.height(q.x,q.z)>=y-.01 and climb>way.length()*STEEP+.02: continue
  feet.x=q.x
  feet.z=q.z
  break
 var bounds:Rect2=g.hostiles.frontier.sea()
 feet.x=clampf(feet.x,bounds.position.x,bounds.end.x)
 feet.z=clampf(feet.z,bounds.position.y,bounds.end.y)
 clear(g)
 velocity.x=(feet.x-was.x)/dt
 velocity.z=(feet.z-was.z)/dt
 ground=floor_at(g,feet.x,feet.z,feet.y)
 if swimming:
  velocity.y=0.
  feet.y=lerpf(feet.y,Swell.height(g,feet)-.86+sin(g.timer*1.9)*.04,1.-exp(-dt*6.))
  feet.y=maxf(feet.y,ground)
  grounded=false
  leap=false
 elif grounded and leap:
  velocity.y=LEAP
  grounded=false
 elif grounded:
  if ground<feet.y-.34:
   grounded=false
   velocity.y=0.
  else:
   dip+=clampf(ground-feet.y,-.3,.6) if absf(ground-feet.y)>.12 else 0.
   feet.y=ground
 if not grounded and not swimming:
  velocity.y-=FALL*dt
  feet.y+=velocity.y*dt
  if velocity.y>0.: feet.y=maxf(feet.y,ground)
  if velocity.y<=0. and feet.y<=maxf(ground,-.9):
   var hard=-velocity.y
   grounded=true
   if ground<-.72:
    feet.y=maxf(feet.y,-1.)
    say(g,"splash",-13.)
    g.atmosphere.waves.splash(feet,.3)
    g.droplets.splash(.9)
   else:
    feet.y=ground
    dip=minf(.5,hard*.035)
    if hard>4.: say(g,"step",-18.,.8)
    if hard>11.:
     g.hostiles.last_by="fall"
     wound(g,(hard-11.)*11.)
   velocity.y=0.
 leap=false
 place()
 var flatly=Vector2(velocity.x,velocity.z).length()
 var old=floori(stride)
 if grounded: stride+=flatly*dt/(1.05 if flatly<WALK*1.2 else 1.5)
 if swimming or afloat>0.: swim(g,flatly,dt)
 if floori(stride)!=old and flatly>.8:
  if ground<-.05: say(g,"splash",-27.,1.3)
  else: say(g,"step",-25. if flatly<WALK*1.2 else -21.)

# Keeps the strokes going, and splashes where the hands meet the water.
func swim(g,pace:float,dt:float):
 afloat=move_toward(afloat,1. if swimming else 0.,dt*2.6)
 if not swimming: return
 tread=move_toward(tread,1. if pace<.5 else 0.,dt*2.2)
 crawl=move_toward(crawl,1. if running and pace>SWIM*.7 else 0.,dt*1.7)
 var was=stroke
 stroke+=dt*lerpf(BREATHS[0],BREATHS[1],crawl)*clampf(pace/lerpf(SWIM,CRAWL,crawl),.45,1.1)*(1.-.6*tread)
 if tread>.6: return
 if crawl>.5:
  for k in 2: if floori(stroke+k*.5)!=floori(was+k*.5): dabble(g,1. if k==0 else -1.,.10,.55,.22)
 elif floori(stroke+.36)!=floori(was+.36):
  for side in [-1.,1.]: dabble(g,side,.07,.34,.07)

# One hand goes in: rings, a few drops, a sound, and some of it in the eyes.
func dabble(g,side:float,rings:float,jump:float,eyes:float):
 var ahead=facing()
 var p=feet+ahead*.55+ahead.cross(Vector3.UP)*side*(.14 if crawl>.5 else .30)
 p.y=Swell.height(g,feet)
 g.atmosphere.waves.splash(p,rings)
 if active:
  for i in int(70.*jump):
   var jet:Vector3=g.weapons.scatter(3.4*jump,1.9*jump)+ahead*.7+velocity*.8
   g.weapons.puff(p+jet*.02,jet,g.weapons.WATER,.24+jet.y*.16,random.randf_range(.004,.015),.006,9.,.022)
  for i in int(9.*jump): g.weapons.puff(p+ahead.cross(Vector3.UP)*random.randf_range(-.07,.07),g.weapons.scatter(.7,.8)+velocity*.8,Color(.80,.90,.94,.10),.36,.05,.20,3.)
  g.droplets.splash(eyes)
 say(g,"splash",(-22. if crawl>.5 else -27.),random.randf_range(1.1,1.5))

# Walls, trunks, vehicles and the parked helicopter all hold their ground.
func clear(g):
 for pass_over in 2:
  var out:Vector3=g.impacts.solids.push(feet+Vector3.UP*(STEP_UP+.01),WIDE,0.,TALL-STEP_UP)
  feet+=out.slide(Vector3.UP)
 for t in trunks: away(t[0],t[1].x*.8+WIDE)
 if craft_gap(g,feet)<WIDE:
  var along:Vector3=-g.craft.global_basis.z.slide(Vector3.UP).normalized()
  var d:Vector3=(feet-g.craft.position).slide(Vector3.UP)
  away(g.craft.position+along*clampf(d.dot(along),-2.6,1.9),.85+WIDE)
 for site in g.hostiles.sites.values():
  for u in site.units:
   if u.spec.has("foot") or u.spec.has("air") or (u.hp<=0 and u.kind in ["mast","tower"]): continue
   var gap=feet-u.node.position
   if gap.y<2.6 and gap.y>-2.: away(u.node.position,u.spec.r*.8+WIDE)
 feet+=g.rover.push(feet,WIDE)
 for bumper in g.townsfolk.bumpers(feet,1.): if absf(bumper[0].y-feet.y)<2.2: away(bumper[0],bumper[1]+WIDE)
 for crate in g.hangar.crates: if crate.visible and absf(crate.position.y-feet.y)<1.: away(crate.position,.62+WIDE)
 for gun in g.guns: if gun.hp>0: away(gun.node.position,1.1+WIDE)

func away(from:Vector3,reach:float):
 var d=(feet-from).slide(Vector3.UP)
 var near=d.length()
 if near<reach: feet+=(d/near if near>.01 else Vector3.RIGHT)*(reach-near)

# ---- Fighting ----

func wound(g,damage:float):
 health-=damage
 calm=0.
 g.hit=maxf(g.hit,clampf(damage*.014,.10,.34))

func sting(g,from:Vector3,large:bool):
 pain=from.normalized()
 pain_time=1.1
 if not active: return
 if large: g.weapons.burst(feet+from.normalized()*1.2,true,false,false)
 else: say(g,"step",-9.,1.7)

# True when cover stands between an enemy and the pilot.
func covered(g,from:Vector3,to:Vector3) -> bool:
 if g.impacts.solids.cast(from,to)<1.: return true
 var a=Vector2(from.x,from.z)
 var b=Vector2(to.x,to.z)
 for t in trunks:
  var p=Vector2(t[0].x,t[0].z)
  if b.distance_to(p)<t[1].x*.7: continue
  if Geometry2D.get_closest_point_to_segment(p,a,b).distance_to(p)<t[1].x*.62: return true
 return false

# Changing guns, and everything the hands do between shots.
func handling(g,dt:float):
 racking=maxf(0.,racking-dt)
 sway(dt)
 var tipped:bool=reload>(0. if gun=="shotgun" else spec().reload*.14)
 work=move_toward(work,1. if tipped else 0.,dt*(4.6 if tipped else 5.5))
 if swap<=0.: return
 var before=swap
 swap=maxf(0.,swap-dt)
 if before>Hands.SWAP*.5 and swap<=Hands.SWAP*.5:
  stowed[gun]=loaded
  gun=coming
  loaded=stowed[gun]
  spread=0.
  cooldown=0.
  work=0.
  hands.since=9.
  hands.thrown=true
  hands.push_speed=Vector3.ZERO
  say(g,"draw",-17.)

func switch_to(g,name:String):
 if name==gun or swimming or swap>0.: return
 coming=name
 reload=0.
 racking=0.
 aim=minf(aim,.5)
 swap=Hands.SWAP
 g.sights=false

func next_gun(g,by=1):
 var i:int=Firearms.ORDER.find(gun)
 switch_to(g,Firearms.ORDER[posmod(i+by,Firearms.ORDER.size())])

# A telescope shows every breath.
func sway(dt:float):
 if not scoped() or still: return
 var t=hands.breath
 yaw+=cos(t*.83)*.00085*.83*dt
 pitch+=(cos(t*1.31)*.0011*1.31+cos(t*3.1)*.00018*3.1)*dt

func scoped() -> bool: return gun=="longshot" and aim>.86 and active

# The camera's field of view on foot.
func zoom() -> float: return lerpf(66.,spec().zoom,smoothstep(0.,1.,aim))

# Sounds of a reload, each at its own moment.
func beat(g,t:float,was:float):
 for cue in {"rifle":[[.17,"mag_out"],[.71,"mag_in"],[.84,"action"]],"pistol":[[.17,"mag_out"],[.71,"mag_in"],[.84,"action"]],
   "shotgun":[[.50,"shell"]],"longshot":[[.12 if dry else .17,"mag_out"],[.50 if dry else .71,"mag_in"],[.73 if dry else 2.,"bolt_open"],[.84 if dry else 2.,"bolt_close"]]}[gun]:
  if was<cue[0] and t>=cue[0] and not (cue[1]=="action" and not dry): say(g,cue[1],-15.)

func shoot(g,dt:float):
 if swap>0.:
  on_target=false
  return
 var s:Dictionary=spec()
 if reload>0.:
  var was:float=1.-reload/s.reload
  reload-=dt
  beat(g,1.-maxf(0.,reload)/s.reload,was)
  on_target=false
  if gun=="shotgun" and firing and loaded>0: reload=0.       # Stop loading and shoot.
  elif reload<=0.:
   if gun!="shotgun": loaded=s.rounds
   else:
    loaded+=1
    if loaded<s.rounds: reload=s.reload
  if reload<=0.:
   reload=0.
   if gun=="shotgun" and dry:
    racking=.42
    cooldown=.42
    say(g,"pump",-15.)
   dry=false
  return
 var target=pick(g)
 on_target=target!=null
 if on_target and g.preferences.on("autofire"): firing=true
 # Work the action after a shot.
 if cooldown>0. and gun in ["shotgun","longshot"]:
  var c:float=s.pace-cooldown
  for cue in ([[.20,"pump"]] if gun=="shotgun" else [[.24,"bolt_open"],[.66,"bolt_close"]]): if c>=cue[0] and c-dt<cue[0] and racking<=0.: say(g,cue[1],-15.)
 if loaded<=0:
  if cooldown<=0.: start_reload(g)
  return
 if not firing or cooldown>0. or swimming or running: return
 cooldown=s.pace
 loaded-=1
 var way=gaze()
 var loose:float=(s.loose+spread*.030+Vector2(velocity.x,velocity.z).length()*.0022)*lerpf(1.,s.steady,aim)
 if target: way=eye(position).direction_to(target.point)
 way=(way+Vector3(random.randf_range(-1.,1.),random.randf_range(-1.,1.),random.randf_range(-1.,1.))*loose*(.35 if target else 1.)).normalized()
 spread=minf(1.,spread+s.bloom)
 kick=minf(1.4,kick+s.kick)
 pitch=clampf(pitch+s.climb*lerpf(1.,.6 if gun!="longshot" else .28,aim),-1.35,1.35)
 yaw+=random.randf_range(-.004,.004)*s.kick*1.6*lerpf(1.,.4,aim)
 fire(g,way,target)
 hands.shot(self)

# The closest foe to the sight line. Hands and sticks get a little help.
func pick(g):
 var RANGE:float=spec().range
 var sharp:float=tan(deg_to_rad(zoom())*.5)/tan(deg_to_rad(33.))     # Less help through a telescope.
 var from=eye(position)
 var way=gaze()
 var best=null
 var least=INF
 for u in foes(g,position,RANGE):
  var spot=body(u)
  var nearest=Geometry3D.get_closest_points_between_segments(from,from+way*RANGE,spot[0],spot[1])
  var gap=nearest[0].distance_to(nearest[1])
  var far=from.distance_to(nearest[0])
  var slack=spot[2]+far*(.016 if g.preferences.on("aim") and (g.pad>=0 or OS.has_feature("mobile")) else .004)*sharp
  if gap>slack or gap/far>=least: continue
  if covered_shot(g,from,nearest[1]): continue
  least=gap/maxf(far,.1)
  best={"foe":u,"point":nearest[1]}
 return best

func covered_shot(g,from:Vector3,to:Vector3) -> bool:
 return g.impacts.solids.cast(from,to)<.985 or reach_ground(g,from,to)<.97

# Anything that can take a round: garrison troops, machines and the starter guns.
func foes(g,at:Vector3=position,reach=70.) -> Array:
 var found=[]
 for site in g.hostiles.sites.values():
  for u in site.units:
   if u.hp>0 and u.node.position.distance_squared_to(at)<reach*reach: found.append(u)
 for gun in g.guns: if gun.hp>0 and gun.node.position.distance_squared_to(at)<reach*reach: found.append(gun)
 return found

func body(u) -> Array:
 if u is Dictionary: return [u.node.position+Vector3.UP*.3,u.node.position+Vector3.UP*1.1,.8]
 if u.spec.has("foot"): return [u.node.position+Vector3.UP*.15,u.node.position+Vector3.UP*1.35,.24]
 if u.kind in ["mast","tower"]: return [u.node.position+Vector3.UP*.3,u.node.position+Vector3.UP*u.spec.top*1.1,.7]
 var mid:Vector3=u.node.position+Vector3.UP*u.aim
 return [mid,mid+Vector3.UP*.2,u.spec.r*.62]

# Fraction of a line that stays above the terrain.
func reach_ground(g,from:Vector3,to:Vector3) -> float:
 var steps=ceili(from.distance_to(to)/1.5)
 for i in range(1,steps+1):
  var p=from.lerp(to,float(i)/steps)
  if maxf(0.,g.height(p.x,p.z))>p.y: return float(i)/steps
 return 1.

func fire(g,way:Vector3,target):
 var s:Dictionary=spec()
 var from=eye(position)
 var tip:Vector3=hands.muzzle(gun)
 say(g,s.sound,{"rifle":-11.,"pistol":-15.,"shotgun":-8.,"longshot":-7.}[gun])
 g.missions.hear(g,position,s.hear[0],s.hear[1])
 g.gunshot(position,s.hear[0]*1.25)
 g.haptics.pulse(g,s.buzz[0],s.buzz[1])
 if s.glow>.5: g.weapons.flash(tip+way*.7+Vector3.UP*.25,1.5*s.glow,5.5*s.glow,.05,Color("ffb457"),~Hands.GEAR)
 g.weapons.puff(tip+way*.12,way*1.6+velocity+Vector3.UP*.3,Color(.62,.61,.58,.10+.10*minf(1.,s.glow)),.6,.04,.40,-.2)
 if s.pellets>1: scatter(g,from,way,tip)
 else:
  var end=from+way*s.range
  var met={}
  if target: end=target.point
  else:
   end=from+way*s.range*reach_ground(g,from,end)
   met=g.demolition.stop(g,from,end,false)
   end=met.p
  # A short streak leaves the barrel, so most of its path is already behind it.
  if s.glow>.5: g.weapons.tracer(tip,end,.024,.65)
  if target: strike(g,target.foe,target.point,s.power if soft(target.foe) else s.steel)
  else:
   g.demolition.nick(g,met,way,.5*maxf(1.,s.steel*.6))
   land(g,from,end,way,s.range,3)

func soft(foe) -> bool: return not foe is Dictionary and foe.spec.has("foot")

# Dust or a splash where a round comes down.
func land(g,from:Vector3,end:Vector3,way:Vector3,reach:float,dust:int):
 if from.distance_to(end)>reach*.99: return
 g.gunshot(end,13.,position)
 if end.y<=.06 and g.height(end.x,end.z)<.02: g.atmosphere.waves.splash(Vector3(end.x,0.,end.z),.12)
 else: for i in dust: g.weapons.puff(end-way*.1,Vector3(random.randf_range(-1.,1.),random.randf_range(.5,2.),random.randf_range(-1.,1.)),Color(.55,.5,.42,.5),.4,.06,.5,3.)

# A cone of pellets. Everyone in it takes those that reach them.
func scatter(g,from:Vector3,way:Vector3,tip:Vector3):
 var s:Dictionary=spec()
 var near=[]
 for u in foes(g,position,s.range):
  var spot=body(u)
  var mid:Vector3=(spot[0]+spot[1])*.5
  if from.direction_to(mid).dot(way)>.93 and not covered_shot(g,from,mid): near.append([u,spot,0,mid])
 var right=way.cross(Vector3.UP).normalized()
 var up=right.cross(way)
 for i in s.pellets:
  var turn=TAU*(i+random.randf())/s.pellets
  var out=(.008+.038*sqrt(random.randf()))*lerpf(1.,.8,aim)
  var d=(way+(right*cos(turn)+up*sin(turn))*out).normalized()
  var hit=null
  for n in near:
   var pair=Geometry3D.get_closest_points_between_segments(from,from+d*s.range,n[1][0],n[1][1])
   if pair[0].distance_to(pair[1])<n[1][2]+.05: hit=n
  if hit!=null:
   hit[2]+=1
   continue
  var end=from+d*s.range*reach_ground(g,from,from+d*s.range)
  var met:Dictionary=g.demolition.stop(g,from,end,false)
  if i%2==0: g.weapons.tracer(tip,met.p,.014,.40)
  if i<3: g.demolition.nick(g,met,d,.6)
  land(g,from,met.p,d,s.range,1)
 for n in near: if n[2]>0:
  var far:float=from.distance_to(n[3])
  strike(g,n[0],n[3],n[2]*(s.power if soft(n[0]) else s.steel)*clampf(1.25-far/s.range,.25,1.))

# scale is the strength of one round. A vehicle's gun bites far deeper into machines.
func strike(g,foe,point:Vector3,scale=1.,mounted=false):
 mark=.16
 if foe is Dictionary:
  bites[foe.id]=bites.get(foe.id,0.)+(.25 if not mounted else .32)*scale
  if bites[foe.id]<1.: return
  bites[foe.id]=0.
  foe.hp-=1
  if foe.hp<=0: g.emplacement_down(foe)
  felled=foe.hp<=0
  return
 var power:float=scale*(1. if foe.spec.has("foot") else ((.16 if foe.kind in HARD else .5) if not mounted else (.22 if foe.kind in HARD else .44)))
 bites[foe]=bites.get(foe,0.)+power
 felled=false
 if bites[foe]<1.:
  g.hostiles.sound_alarm(g,g.hostiles.owner_of(foe))
  if random.randf()<.5: g.weapons.puff(point,Vector3(random.randf_range(-2.,2.),2.,random.randf_range(-2.,2.)),Color(6.,3.,.9,.9),.14,.05,0.,7.)
  return
 var whole=floori(bites[foe])
 bites[foe]-=whole
 g.hostiles.struck(g,foe,whole,point,false)
 felled=foe.hp<=0
 if felled: bites.erase(foe)

func start_reload(g):
 if reload>0. or swap>0. or loaded==full() or cooldown>.2: return
 reload=spec().reload
 dry=loaded<=0
 say(g,"click",-24.)

# ---- Input ----

func capture(on:bool):
 if OS.has_feature("mobile") or DisplayServer.get_name()=="headless": return
 var mode=Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
 if Input.mouse_mode!=mode: Input.mouse_mode=mode

# The button that changes guns.
func rack(g) -> Vector2: return Vector2(g.hud.size.x-340.,g.hud.size.y-341.)

func button(g) -> Rect2: return Rect2(g.hud.size.x-274.,318.,168.,62.)

# Returns true when the event is used up.
func handle(g,e,tap:bool) -> bool:
 var go=action(g)
 if go!="" and ((e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_E) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_Y) or (tap and g.pad<0 and button(g).has_point(e.position))):
  act(g)
  return true
 if g.garage.summoned(g,e,tap): return true
 if g.rover.active: return g.rover.handle(g,e,tap)
 if not active: return false
 if e is InputEventMouseMotion:
  if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: look(e.relative*MOUSE_LOOK,g)
  return true
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_SPACE: leap=true
  elif e.keycode==KEY_R: start_reload(g)
  elif e.keycode==KEY_Q: next_gun(g)
  elif e.keycode>=KEY_1 and e.keycode<=KEY_4: switch_to(g,Firearms.ORDER[e.keycode-KEY_1])
  return e.keycode in [KEY_SPACE,KEY_R,KEY_V,KEY_F,KEY_Q,KEY_1,KEY_2,KEY_3,KEY_4]
 if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  next_gun(g,1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
  return true
 if e is InputEventJoypadButton and e.pressed:
  if e.button_index==JOY_BUTTON_A: leap=true
  elif e.button_index==JOY_BUTTON_X: start_reload(g)
  elif e.button_index==JOY_BUTTON_LEFT_SHOULDER: next_gun(g)
  return e.button_index in [JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_RIGHT_STICK,JOY_BUTTON_LEFT_SHOULDER]
 if not (e is InputEventScreenTouch or e is InputEventScreenDrag): return false
 if g.pad>=0 or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: return true
 if e is InputEventScreenDrag:
  if not g.fingers.has(e.index): return true
  var finger=g.fingers[e.index]
  finger.point=e.position
  # Firing and aiming can share a thumb.
  if finger.role in [g.TouchRole.LOOK,g.TouchRole.GUN]: look(e.relative*FINGER_LOOK,g)
  return true
 if not tap:
  g.fingers.erase(e.index)
  return true
 if (e.position.y<90. and e.position.x>g.hud.size.x-98.) or e.position.distance_to(Vector2(g.hud.size.x-190.,105.))<78.: return false
 if e.position.distance_to(rack(g))<50.:
  next_gun(g)
  return true
 var role=-1
 if e.position.distance_to(g.weapon_center(g.TouchRole.GUN))<66.: role=g.TouchRole.GUN
 elif e.position.distance_to(g.weapon_center(g.TouchRole.ROCKET))<60.: role=g.TouchRole.ROCKET
 elif e.position.distance_to(g.weapon_center(g.TouchRole.DEFENSE))<56.: role=g.TouchRole.DEFENSE
 elif g.floats(e.position) or (not g.preferences.on("stick") and e.position.distance_to(g.stick_center(g.TouchRole.MOVE))<125.): role=g.TouchRole.MOVE
 elif e.position.x>g.hud.size.x*.42: role=g.TouchRole.LOOK
 if role<0: return true
 for finger in g.fingers.values(): if finger.role==role: return true
 g.fingers[e.index]=g.grip(role,e.position)
 if role==g.TouchRole.ROCKET: leap=true
 if role==g.TouchRole.DEFENSE: g.sights=not g.sights
 return true

# ---- View ----

func view(g,dt:float):
 var shown:bool=active and not g.hangar.opened and g.state!="TIDEHAWK"
 hands.visible=shown and g.state!="PILOT DOWN" and not scoped()
 if not g.rover.active: capture(active and g.state=="" and g.pad<0)
 hands.fall(dt)
 if not shown: return
 still=g.preferences.calm()
 hands.view(self,g,dt)

# ---- HUD ----

# Red edges, and a wedge that points at whoever fired.
func draw_pain(g):
 var size:Vector2=g.hud.size
 var left:float=health if active else g.rover.hull+12.
 var deep=clampf(maxf(g.hit*2.1*g.preferences.share("flash"),(1.-left/45.)*.55),0.,.75)
 if deep>.01:
  var edge=Color(.85,.05,.01,deep)
  var none=Color(.85,.05,.01,0.)
  var inner=Rect2(size*.17,size*.66)
  var outer=[Vector2.ZERO,Vector2(size.x,0.),size,Vector2(0.,size.y)]
  var near=[inner.position,Vector2(inner.end.x,inner.position.y),inner.end,Vector2(inner.position.x,inner.end.y)]
  for i in 4:
   var j=(i+1)%4
   g.hud.draw_polygon(PackedVector2Array([outer[i],outer[j],near[j],near[i]]),PackedColorArray([edge,edge,none,none]))
 if pain_time<=0.: return
 var turn:float=atan2(-pain.x,-pain.z)-(yaw if active else g.rover.look_yaw)
 var out=Vector2.UP.rotated(-turn)
 var side=out.orthogonal()
 var from=size*.5+out*104.
 var tint=Color(1.,.22,.10,minf(1.,pain_time*1.6))
 g.hud.draw_colored_polygon(PackedVector2Array([from+out*20.,from+side*17.,from+out*5.,from-side*17.]),tint)


func draw(g):
 var w:float=g.hud.size.x
 var h:float=g.hud.size.y
 var middle=Vector2(w,h)*.5
 var ink=Color(0.,.045,.055,.72)
 if reload<=0. and swap<=0. and not running and not swimming and aim<.8:
  var open=7.+spread*13.+Vector2(velocity.x,velocity.z).length()*1.3
  var tint:Color=g.RED if on_target else Color(1.,1.,1.,.85)
  for i in 4:
   var way=Vector2.RIGHT.rotated(i*PI*.5)
   g.hud.draw_line(middle+way*open,middle+way*(open+9.),ink,4.,true)
   g.hud.draw_line(middle+way*open,middle+way*(open+9.),tint,2.,true)
 if mark>0.:
  for i in 4:
   var way=Vector2.RIGHT.rotated(PI*.25+i*PI*.5)
   g.hud.draw_line(middle+way*9.,middle+way*18.,g.RED if felled else Color.WHITE,3.,true)
 if reload>0.: g.label(middle+Vector2(0.,46.),"LOADING" if gun=="shotgun" else "RELOADING",15,g.GOLD,true)
 if not g.touch.visible: gun_plate(g,Vector2(w-150.,h-62.))
 g.rides.draw(g)
 # The way back to the vehicle and the helicopter.
 if g.rover.placed and not g.rover.wrecked and flat(feet,g.rover.base)>5. and flat(feet,g.rover.base)<400.:
  var q:Vector2=g.guide_position(g.rover.base+Vector3.UP*2.4,Rect2(55.,154.,w-110.,h-224.))
  q=beside(g,q)
  wheels_mark(g,q,1.)
  g.label(q+Vector2(0.,31.),g.distance_text(flat(feet,g.rover.base)),14,g.GOLD,true)
 var gap=flat(feet,g.craft.position)
 if gap>5.:
  var p:Vector2=g.guide_position(g.craft.position+Vector3.UP*2.2,Rect2(55.,154.,w-110.,h-224.))
  p=beside(g,p)
  emblem(g,p,1.)
  g.label(p+Vector2(0.,31.),g.distance_text(gap),14,g.BLUE,true)
 var go=action(g)
 if g.pad>=0:
  if go!="" or g.garage.pad_id(g)>=0: g.label(Vector2(middle.x,h-46.),("Y   "+go if go!="" else "")+("      D-PAD UP   VEHICLES" if g.garage.pad_id(g)>=0 else ""),19,g.BLUE,true)

# The four guns from the side, and the rounds in the one that is up.
# A marker that would cover the gun and its rounds moves up above them.
func beside(g,p:Vector2) -> Vector2:
 if not g.touch.visible and p.x>g.hud.size.x-292. and p.y>g.hud.size.y-166.: p.y=g.hud.size.y-166.
 return p

func gun_plate(g,at:Vector2):
 var i:int=Firearms.ORDER.find(coming if swap>0. else gun)
 g.hud.draw_rect(Rect2(at-Vector2(118.,44.),Vector2(236.,88.)),Color(.018,.055,.074,.62))
 g.hud.draw_texture_rect_region(RACK,Rect2(at+Vector2(-108.,-38.),Vector2(138.,51.75)),Rect2(0.,i*96.,256.,96.),Color(1.,1.,1.,.92))
 g.label(at+Vector2(70.,2.),str(loaded),30,g.RED if loaded*4<full() else Color.WHITE,true)
 g.label(at+Vector2(70.,24.),"OF %d"%full(),13,Color(1.,1.,1.,.7),true)
 g.label(at+Vector2(-39.,33.),spec().title if swap<=0. else Firearms.ALL[coming].title,14,g.BLUE,true)

# Through the telescope, under everything else on screen: black around a round picture, fine hairs and marks for the drop of a shot.
func scope(g):
 var size:Vector2=g.hud.size
 var mid=size*.5
 var r=size.y*.455
 var ring=PackedVector2Array()
 var far=size.length()
 for i in 65:
  var d=Vector2.RIGHT.rotated(TAU*i/64.)
  ring.append(d)
 for i in 64:
  g.hud.draw_colored_polygon(PackedVector2Array([mid+ring[i]*(r+2.),mid+ring[i+1]*(r+2.),mid+ring[i+1]*far,mid+ring[i]*far]),Color(0.,0.,0.,1.))
 for spec in [[r*.80,0.,r*.93,.30],[r*.93,.30,r+2.5,1.]]:
  var a=Color(0.,0.,0.,spec[1])
  var b=Color(0.,0.,0.,spec[3])
  for i in 64: g.hud.draw_polygon(PackedVector2Array([mid+ring[i]*spec[0],mid+ring[i+1]*spec[0],mid+ring[i+1]*spec[2],mid+ring[i]*spec[2]]),PackedColorArray([a,a,b,b]))
 var hair=Color(0.,0.,0.,.88)
 for i in 4:
  var d=Vector2.RIGHT.rotated(i*PI*.5)
  g.hud.draw_line(mid+d*7.,mid+d*r,hair,1.3,true)
  g.hud.draw_line(mid+d*r*.52,mid+d*r,hair,5.,true)
  for k in range(1,5): if i!=3: g.hud.draw_circle(mid+d*r*.10*k,2.4,hair)
 g.hud.draw_circle(mid,2.1,g.RED if on_target else Color(.85,.06,.03,1.))

func draw_touch(g):
 var go=action(g)
 if go!="": tag(g,button(g),"E",go)
 if g.garage.pad_id(g)>=0: tag(g,g.garage.button(g),"G","VEHICLES")
 var base:Vector2=g.stick_center(0)
 g.hud.draw_circle(base,g.THROW+3.,Color(.02,.07,.08,.40))
 g.ring(base,g.THROW+3.,Color(g.BLUE,.72))
 g.hud.draw_circle(base+g.stick*(g.THROW-34.),34.,Color(g.BLUE,.72))
 g.label(base+Vector2(0.,g.THROW+27.),"SWIM" if swimming else "WALK  /  RUN",17,Color.WHITE,true)
 for spec in [[g.TouchRole.GUN,"FIRE",g.BLUE,54.],[g.TouchRole.ROCKET,"JUMP",g.GOLD,48.],[g.TouchRole.DEFENSE,"AIM",Color("5fe0bd"),44.]]:
  # Both hands are busy in the water.
  if swimming and spec[1]!="JUMP": continue
  var p:Vector2=g.weapon_center(spec[0])
  g.hud.draw_circle(p,spec[3],Color(.018,.055,.074,.46) if not (spec[1]=="AIM" and g.sights) else Color(.08,.34,.30,.85))
  g.ring(p,spec[3],spec[2])
  g.label(p+Vector2(0.,7.),spec[1],19 if spec[3]>50. else 17,Color.WHITE,true)
 if not swimming: draw_rack(g)

# The gun button shows the gun in the pilot's hands.
func draw_rack(g):
 var p=rack(g)
 var i:int=Firearms.ORDER.find(coming if swap>0. else gun)
 g.hud.draw_circle(p,44.,Color(.018,.055,.074,.46))
 g.ring(p,44.,Color("c9d6d8"))
 g.hud.draw_texture_rect_region(RACK,Rect2(p+Vector2(-37.,-24.),Vector2(74.,27.75)),Rect2(0.,i*96.,256.,96.))
 g.label(p+Vector2(0.,25.),str(loaded),16,g.RED if loaded*4<full() else Color.WHITE,true)

func tag(g,area:Rect2,key:String,words:String):
 g.hud.draw_rect(area,Color(.06,.28,.27,.88))
 g.hud.draw_rect(area,Color(.46,.98,.93,.85),false,2.)
 g.label(area.get_center()+Vector2(0.,-9.),key+("  /  Y" if key=="E" else "  /  D-PAD UP"),14,g.BLUE,true)
 g.label(area.get_center()+Vector2(0.,17.),words,19 if words.length()<10 else 16,Color.WHITE,true)

# A small 4x4 seen from above.
func wheels_mark(g,p:Vector2,s:float):
 if g.rover.water():
  g.rover.sea.emblem(g,p,s)
  return
 g.hud.draw_circle(p,13.*s,Color("081e27"))
 g.hud.draw_arc(p,12.*s,0.,TAU,24,g.GOLD,1.6*s,true)
 g.hud.draw_rect(Rect2(p-Vector2(3.4,6.5)*s,Vector2(6.8,13.)*s),g.GOLD)
 for x in [-5.6,3.6]: for y in [-5.6,2.2]: g.hud.draw_rect(Rect2(p+Vector2(x,y)*s,Vector2(2.,3.6)*s),g.GOLD)

# A small helicopter seen from above.
func emblem(g,p:Vector2,s:float):
 g.hud.draw_circle(p,13.*s,Color("081e27"))
 g.hud.draw_arc(p,12.*s,0.,TAU,24,g.BLUE,1.6*s,true)
 g.hud.draw_line(p+Vector2(0.,-5.)*s,p+Vector2(0.,8.)*s,g.BLUE,3.2*s,true)
 g.hud.draw_line(p+Vector2(-8.,-5.)*s,p+Vector2(8.,3.)*s,g.BLUE,1.6*s,true)
 g.hud.draw_line(p+Vector2(8.,-5.)*s,p+Vector2(-8.,3.)*s,g.BLUE,1.6*s,true)
 g.hud.draw_line(p+Vector2(-3.,8.)*s,p+Vector2(3.,8.)*s,g.BLUE,1.6*s,true)
