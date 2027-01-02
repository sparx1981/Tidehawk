extends Node3D
# The player's vehicle: driving, its gun, bumps, the camera and the display.
# It comes from a service pad, or it is one of the vehicles that rides.gd keeps in the world.
# boat.gd takes over the handling when the vehicle is the patrol boat.
# This node sits at the middle of the body, above the ground between the wheels.
const Cast=preload("res://cast.gd")
const Armory=preload("res://armory.gd")
const RoverKit=preload("res://rover_kit.gd")
const Boat=preload("res://boat.gd")
const SaddleKit=preload("res://saddle_kit.gd")
const Mines=preload("res://mines.gd")
const Pedals=preload("res://pedals.gd")
const Rides=preload("res://rides.gd")
const MIDDLE=.85
const STEP_UP=.5
const GRAVITY=15.
const LEAVE=2.5          # Slow below this to get out.
const REVERSE=.34
const IDLE_LOOK=1.5      # Seconds before the camera swings back behind.
const REPAIR=22.
const FINGER_LOOK=.0042
const MOUSE_LOOK=.0026
var kit=RoverKit.new()
var sea=Boat.new()
var saddle=SaddleKit.new()
var mines=Mines.new()
var pedals=Pedals.new()    # The touch buttons.
var engines={}           # The two loops a motor can play.
var active=false         # The player is driving.
var placed=false         # It stands somewhere in the world.
var wrecked=false
var kind=""
var spec:Dictionary
var shape:Dictionary
var base:=Vector3.ZERO   # Ground point below the middle.
var yaw=0.
var velocity:=Vector3.ZERO
var pushed:=Vector3.ZERO
var spin=0.              # Turn rate, in radians a second.
var wheel_turn=0.        # Steering, -1 to 1.
var grounded=true
var paved=false
var up:=Vector3.UP
var hull=100.
var heat=0.
var jammed=false
var cooldown=0.
var firing=false
var braking=false
var look_yaw=0.
var look_pitch=-.10
var idle=9.
var cam_heading=0.
var sprung=0.
var lean:=Vector2.ZERO
var bump_wait=0.
var told=0.
var mark=0.
var felled=false
var target=null
var gas=0.
var gear=0
var revs=0.
var dust=0.
var trunk_time=0.
var track=0.
var lift=0.              # How high a turret's barrel points.
var steps=0.             # Metres driven, for wheels and tracks that the shader turns.
var honked=false
var taught={}
var chassis:=Node3D.new()
var bodywork:=MeshInstance3D.new()
var mount:=Node3D.new()
var cradle:=MeshInstance3D.new()
var barrel:=MeshInstance3D.new()
var mate:=MeshInstance3D.new()    # Who stands at the mounted gun.
var helm:MeshInstance3D           # The pilot behind the steering wheel, where there is a cabin.
var wheels:Array[Node3D]=[]
var rolls:Array[MeshInstance3D]=[]
var lamp:=SpotLight3D.new()
var ruts=preload("res://ruts.gd").new()   # Wheel tracks.
var motor:=AudioStreamPlayer.new()
var skid:=AudioStreamPlayer.new()
var knocks:=AudioStreamPlayer.new() # Tyres on setts, stones and broken asphalt.
var rattle=0.              # How rough the road under the wheels is.
var thump=0.               # Time until the next hole may be heard.

func build(g):
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_ON
 add_child(chassis)
 chassis.add_child(bodywork)
 chassis.add_child(mount)
 mount.add_child(cradle)
 mount.add_child(barrel)
 mount.add_child(mate)
 for i in 4:
  var hub=Node3D.new()
  var roll=MeshInstance3D.new()
  hub.add_child(roll)
  add_child(hub)
  wheels.append(hub)
  rolls.append(roll)
 for node in [bodywork,cradle,barrel]+rolls:
  node.material_override=g.hostiles.kit.paint
  g.hostiles.kit.settle(node,6,.22,.3)
 # One wide, soft light for both lamps. It fades to its edge, so no circle shows on the road.
 lamp.spot_range=58.
 lamp.spot_angle=40.
 lamp.spot_angle_attenuation=3.2
 lamp.spot_attenuation=.75
 lamp.light_color=Color("ffefd2")
 lamp.visible=false
 chassis.add_child(lamp)
 add_child(ruts)
 engines={false:engine_loop(),true:hum()}
 motor.stream=engines[false]
 motor.volume_db=-80.
 skid.stream=g.impacts.noise(.5,420.,.9)
 var rough:AudioStreamWAV=preload("res://sounds/rattle.wav").duplicate()
 rough.loop_mode=AudioStreamWAV.LOOP_FORWARD
 rough.loop_end=roundi(rough.get_length()*rough.mix_rate)
 knocks.stream=rough
 knocks.volume_db=-80.
 add_child(knocks)
 add_child(motor)
 add_child(skid)
 sea.build(g,self)
 hide()

# One second of a rough four-stroke engine. It loops, and its pitch follows the revs.
func engine_loop() -> AudioStreamWAV:
 var rate=22050
 var bytes=PackedByteArray()
 bytes.resize(rate*2)
 var random=RandomNumberGenerator.new()
 random.seed=77
 var grit=[]
 for i in 64: grit.append(random.randf_range(-1.,1.))
 for i in rate:
  var t=float(i)/rate
  var v=0.
  for h in [[30.,.50],[60.,.80],[90.,.34],[120.,.42],[180.,.20],[240.,.14]]: v+=sin(TAU*h[0]*t+h[0]*.3)*h[1]
  var beat=.72+.28*sin(TAU*15.*t)
  v=v*beat+grit[int(t*60.*64.)%64]*.16*beat
  bytes.encode_s16(i*2,int(clampf(tanh(v*.9),-1.,1.)*15000.))
 var wave=AudioStreamWAV.new()
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate=rate
 wave.data=bytes
 wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
 wave.loop_end=rate
 return wave

# An electric motor: a few clean tones, with the whine of the gears on top.
func hum() -> AudioStreamWAV:
 var rate=22050
 var bytes=PackedByteArray()
 bytes.resize(rate*2)
 for i in rate:
  var t=float(i)/rate
  var v=0.
  for h in [[110.,.34],[220.,.30],[331.,.12],[660.,.16],[990.,.07],[1320.,.05]]: v+=sin(TAU*h[0]*t+h[0])*h[1]
  bytes.encode_s16(i*2,int(v*(.90+.10*sin(TAU*9.*t))*11000.))
 var wave=AudioStreamWAV.new()
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate=rate
 wave.data=bytes
 wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
 wave.loop_end=rate
 return wave

# ---- Choosing, entering and leaving ----

func water() -> bool: return spec.has("water")

# One of the vehicles found in the world, not from a pad.
func found() -> bool: return Rides.found(kind)

func armed() -> bool: return spec.has("gun")

# The pilot sits astride and steers with bars.
func ridden() -> bool: return shape.has("fork")

func quiet() -> bool: return spec.has("heard")

func dress(id:String):
 if kind==id: return
 kind=id
 bodywork.scale=Vector3.ONE
 barrel.scale=Vector3.ONE
 if found():
  dress_found()
  return
 spec=Armory.VEHICLES[id]
 motor.stream=engines[quiet()]
 mount.basis=Basis.IDENTITY
 if SaddleKit.SHAPES.has(id):
  dress_ridden(id)
  return
 if water():
  shape=Boat.BoatKit.SHAPE
  bodywork.mesh=sea.kit.mesh("body")
  cradle.mesh=sea.kit.mesh("cradle")
  barrel.mesh=sea.kit.mesh("barrel")
  barrel.position=Vector3(0.,shape.tip.y,-.16)
  sea.crewed(id,shape)
  man(Vector3(0.,-.96,.34))
  for i in 4:
   wheels[i].visible=i<2
   rolls[i].transform=Transform3D.IDENTITY
   rolls[i].mesh=sea.kit.mesh("motor")
  lamp.position=Vector3(0.,2.3,-2.9)
  lamp.rotation.x=-.20
  return
 for hub in wheels:
  hub.transform=Transform3D.IDENTITY
  hub.show()
 shape=RoverKit.SHAPES[id]
 bodywork.mesh=kit.mesh(id,"body")
 cradle.mesh=kit.mesh(id,"cradle")
 barrel.mesh=kit.mesh(id,"barrel")
 if id in CREWED: man(Vector3(0.,CREWED[id]-.86,.34))
 else: mate.hide()
 mount.position=shape.mount-Vector3.UP*MIDDLE
 barrel.position=Vector3(0.,shape.tip.y,-.16)
 for roll in rolls: roll.mesh=kit.mesh(id,"wheel")
 lamp.position=Vector3(0.,shape.belt+1.1,-shape.long*.5-.25) # High, so that it does not skim the road.
 lamp.rotation.x=-.24

# One of the crew behind the mounted gun.
const CREWED={"badger":0.,"mule":.50}
func man(feet:Vector3):
 Cast.dress(mate,"mate")
 Cast.perform(mate,"gunner")
 mate.position=feet
 mate.show()

# The bike and the jet ski. Their bars turn, and the wheels or the mines hang on the body.
func dress_ridden(id:String):
 shape=SaddleKit.SHAPES[id]
 bodywork.mesh=saddle.mesh(id,"body")
 cradle.mesh=saddle.mesh(id,"bars")
 barrel.mesh=null
 mount.position=shape.mount
 sea.crewed(id,shape)
 mate.hide()
 for i in 4:
  wheels[i].visible=i<(2 if not water() else shape.racks.size())
  rolls[i].transform=Transform3D.IDENTITY
  rolls[i].mesh=saddle.mesh(id,"wheel" if not water() else "mine")
 lamp.position=Vector3(0.,1.5,shape.mount.z-.5)
 lamp.rotation.x=-.22
 mines.load(self)

# A found vehicle is one mesh, wheels and all. Some carry a gun or a turret on top.
func dress_found():
 spec=Rides.spec_of(kind)
 shape=Rides.shape_of(kind)
 motor.stream=engines[false]
 mate.hide()
 mount.basis=Basis.IDENTITY
 var made:Array=Rides.parts(get_parent(),kind)
 bodywork.mesh=made[0]
 bodywork.scale=Vector3.ONE*shape.scale
 cradle.mesh=null
 barrel.mesh=made[2]
 barrel.scale=Vector3.ONE*shape.scale
 barrel.position=Vector3.ZERO
 mount.position=shape.get("mount",Vector3.ZERO)
 for hub in wheels: hub.hide()
 lamp.position=Vector3(0.,shape.belt+1.1,-shape.long*.5-.25)
 lamp.rotation.x=-.24
 if water() and shape.has("helm"):
  sea.crewed(kind,shape)

# Paint and wear for every part.
func coat(g):
 var made:Array=Rides.parts(g,kind) if found() else []
 for node in [bodywork,cradle,barrel]+rolls:
  node.material_override=g.hostiles.kit.paint
  g.hostiles.kit.settle(node,6,.22,.3)
 # This material also knows broken lamps, dents and loose bumpers.
 if made.is_empty(): g.hostiles.kit.cover(bodywork,g.hostiles.kit.steel)
 if helm: helm.queue_free()
 helm=null if ridden() or shape.has("helm") else g.hostiles.kit.seat(bodywork,Rides.MODELS.get(kind,kind),"pilot")
 if helm: helm.hide()
 if made.is_empty(): return
 bodywork.material_override=made[1]
 barrel.material_override=made[3]

# The same rust and scratches as before someone got in.
func wear_as(worn:Array):
 if not found(): return
 for i in mini(worn.size(),2): [bodywork,barrel][i].set_instance_shader_parameter("history",worn[i])

# A copy of the vehicle as it stands now, to leave behind.
func statue() -> Node3D:
 var root=MeshInstance3D.new()
 root.transform=Transform3D(global_basis.orthonormalized(),base)
 var into=root.transform.affine_inverse()
 var first=true
 for node in [bodywork,cradle,barrel]+rolls:
  if node.mesh==null or not node.is_visible_in_tree(): continue
  var copy=root if first and found() else MeshInstance3D.new()
  copy.mesh=node.mesh
  copy.material_override=node.material_override
  copy.visibility_range_end=430.
  if copy==root: root.transform=root.transform*Transform3D(Basis.from_scale(bodywork.scale),Vector3.ZERO)
  else:
   root.add_child(copy)
   copy.transform=root.transform.affine_inverse()*node.global_transform if found() else into*node.global_transform
  for key in ["history","motion","harm","crush","marks"]:
   var value=node.get_instance_shader_parameter(key)
   if value!=null: copy.set_instance_shader_parameter(key,value)
  first=false
 return root

# Put the chosen vehicle down, whole and empty.
func station(g,id:String,at:Vector3,heading:float):
 dress(id)
 placed=true
 wrecked=false
 coat(g)
 mount.show()
 lift=0.
 hull=100.
 dents=Rides.Dents.State.new()
 alight=false
 fumes=0.
 show_dents()
 heat=0.
 jammed=false
 mines.load(self)
 base=at
 yaw=heading
 velocity=Vector3.ZERO
 spin=0.
 wheel_turn=0.
 grounded=true
 lean=Vector2.ZERO
 sprung=0.
 up=Vector3.UP
 mount.basis=Basis.IDENTITY
 barrel.rotation.x=0.
 if water():
  sea.level=sea.Swell.height(g,at)
  sea.planing=0.
  sea.sinking=0.
  base.y=sea.level
  sea.settle(self,g,1./60.)
 else: for i in 3: rest(g,1./60.)
 prop()
 show()
 reset_physics_interpolation()

func remove(g):
 placed=false
 g.meadow.press(Vector3.ZERO,Vector3.FORWARD,Vector3.ONE,0.)
 wrecked=false
 active=false
 motor.stop()
 knocks.stop()
 hide()

func enter(g):
 active=true
 g.player=self
 g.speed=Vector3.ZERO
 velocity=Vector3.ZERO
 pushed=Vector3.ZERO
 g.locked=false
 g.held_target=null
 g.hostiles.grounded=true
 look_yaw=yaw
 cam_heading=yaw
 look_pitch=-.10
 idle=9.
 target=null
 honked=false
 g.walker.release(g)
 motor.play()
 rattle=0.
 if not water(): knocks.play()
 if not taught.has(spec.name):
  taught[spec.name]=true
  var trigger="MOUSE AIMS AND FIRES" if armed() else ("MOUSE DROPS A MINE" if spec.has("mines") else "MOUSE LOOKS")
  g.hostiles.say("RT GAS   /   LT BRAKE   /   RIGHT STICK LOOKS" if g.pad>=0 else ("HOLD GAS AND STEER WITH THE ARROWS   /   DRAG ANYWHERE ELSE TO LOOK" if OS.has_feature("mobile") else "WASD %s   /   SPACE BRAKES   /   %s"%["STEERS" if water() else "DRIVES",trigger]),5.)

func leave():
 active=false
 firing=false
 gas=0.
 braking=true
 velocity=Vector3.ZERO
 motor.stop()
 knocks.stop()
 prop()

# An empty bike leans on its stand.
func prop():
 if not ridden() or water(): return
 wheel_turn=-.8
 lean.y=.16
 chassis.rotation=Vector3(0.,0.,lean.y)
 in_line()

func can_leave() -> bool: return grounded and velocity.length()<LEAVE

# ---- Shape and place ----

func facing() -> Vector3: return Vector3.FORWARD.rotated(Vector3.UP,yaw)

# Distance from a point to the vehicle's side, seen from above.
func gap(p:Vector3) -> float:
 if not placed or absf(p.y-base.y)>2.4: return INF
 var d=(p-base).slide(Vector3.UP)
 var f=facing()
 var side=f.cross(Vector3.UP)
 var out=Vector2(maxf(0.,absf(d.dot(side))-shape.wide*.5),maxf(0.,absf(d.dot(f))-shape.long*.5))
 return out.length()

# The way out of the vehicle's outline for something of this size, or zero.
func push(p:Vector3,wide:float) -> Vector3:
 if gap(p)>=wide: return Vector3.ZERO
 var d=(p-base).slide(Vector3.UP)
 var f=facing()
 var side=f.cross(Vector3.UP)
 var x=d.dot(side)
 var z=d.dot(f)
 var over=Vector2(shape.wide*.5+wide-absf(x),shape.long*.5+wide-absf(z))
 if over.x<over.y: return side*signf(x if x!=0. else 1.)*over.x
 return f*signf(z)*over.y

func floor_at(g,p:Vector3,from:float) -> float: return g.walker.floor_at(g,p.x,p.z,from)

# Centers of the circles that stand in for the body.
func ribs() -> Array:
 var f=facing()
 var far:float=shape.long*.5-shape.wide*.5
 return [base+f*far,base,base-f*far]

# ---- Driving ----

func read(g,dt:float) -> Vector2:
 var turn=Input.get_axis("ui_left","ui_right")+float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A))
 var push_on=Input.get_axis("ui_down","ui_up")+float(Input.is_key_pressed(KEY_W))-float(Input.is_key_pressed(KEY_S))
 braking=Input.is_key_pressed(KEY_SPACE)
 firing=Input.is_key_pressed(KEY_CTRL) or (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
 if g.pad>=0:
  var v:Vector2=g.filtered_axis(Vector2(Input.get_joy_axis(g.pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(g.pad,JOY_AXIS_LEFT_Y)))
  if v!=Vector2.ZERO: turn=signf(v.x)*pow(absf(v.x),1.4)
  var pull=Input.get_joy_axis(g.pad,JOY_AXIS_TRIGGER_RIGHT)-Input.get_joy_axis(g.pad,JOY_AXIS_TRIGGER_LEFT)
  if absf(pull)>.06: push_on=pull
  elif absf(v.y)>.45: push_on=-v.y
  braking=braking or g.down(JOY_BUTTON_B)
  firing=firing or g.down(JOY_BUTTON_RIGHT_SHOULDER) or g.down(JOY_BUTTON_A)
  var aim:Vector2=g.filtered_axis(Vector2(Input.get_joy_axis(g.pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(g.pad,JOY_AXIS_RIGHT_Y)))
  if aim!=Vector2.ZERO: look(aim*aim.length()*Vector2(2.9,1.7)*dt,g)
 g.stick=Vector2(clampf(turn,-1.,1.),clampf(-push_on,-1.,1.))
 if g.fingers.values().any(func(finger): return finger.role==g.TouchRole.GUN): firing=true
 var pressed=pedals.read(g,self,dt)
 if pressed!=null:
  turn=pressed.x
  push_on=pressed.y
  g.stick=Vector2(turn,-push_on)
 return Vector2(clampf(turn,-1.,1.),clampf(push_on,-1.,1.))

func look(by:Vector2,g):
 var drag:float=g.preferences.share("look")
 look_yaw=wrapf(look_yaw-by.x*drag,-PI,PI)
 look_pitch=clampf(look_pitch-by.y*drag*(-1. if g.preferences.on("look_vertical") else 1.),-.9,.55)
 idle=0.

func advance(g,dt:float):
 g.impacts.rest(dt)
 velocity+=g.speed-pushed      # Blasts push it.
 g.walker.pain_time=maxf(0.,g.walker.pain_time-dt)
 mark=maxf(0.,mark-dt)
 told=maxf(0.,told-dt)
 bump_wait=maxf(0.,bump_wait-dt)
 cooldown-=dt
 idle=0. if firing else idle+dt
 trunk_time-=dt
 if trunk_time<=0.:
  trunk_time=.15
  g.walker.trunks.clear()
  for item in g.forest.trees_near(Vector2(base.x,base.z),8.): g.walker.trunks.append([item[0].origin,g.forest.trunk(item)])
 var wish=read(g,dt)
 drive(g,wish.y,wish.x,braking,dt)
 if not active: return        # It sank.
 if idle>IDLE_LOOK and velocity.length()>2.5:
  var behind=yaw if velocity.dot(facing())>-1. else yaw+PI
  look_yaw=lerp_angle(look_yaw,behind,1.-exp(-dt*3.2*[.6,1.,1.8][g.preferences.of("follow")]))
  look_pitch=lerpf(look_pitch,-.10,1.-exp(-dt*2.))
 gunnery(g,dt)
 smolder(g,dt)
 g.speed=velocity
 pushed=velocity
 if hull<=0.: blow_up(g)

# One step of driving. gas and turn run from -1 to 1.
func drive(g,push_on:float,turn:float,hand:bool,dt:float):
 gas=push_on
 if water():
  paved=false
  sea.drive(self,g,push_on,turn,hand,dt)
  return
 var f=facing()
 var side=f.cross(Vector3.UP)
 var along=velocity.dot(f)
 var slide=velocity.dot(side)
 var ground:float=g.height(base.x,base.z)
 ruts.feel(g,base)
 var deck:float=g.roads.deck(Vector2(base.x,base.z))
 paved=deck>.05 and absf(base.y-deck)<.3
 var wet=clampf(-ground/spec.wade,0.,1.) if not paved else 0.
 var loose:float=(1. if paved or spec.has("pivot") else .80)*lerpf(1.,.82,g.weather.intensity)
 var top:float=(spec.top if paved else spec.rough)*lerpf(1.,.34,wet)
 if grounded:
  var old=along
  if hand: along=move_toward(along,0.,dt*17.)
  elif push_on*along<-.4: along=move_toward(along,0.,dt*24.*absf(push_on))
  elif push_on!=0.:
   var want=top*(push_on if push_on>0. else push_on*REVERSE)
   var pull:float=spec.power*clampf(1.15-absf(along)/maxf(top*(1. if push_on>0. else REVERSE),.1),.16,1.)
   along=move_toward(along,want,dt*(pull if absf(along)<absf(want) else 7.))
  else: along=move_toward(along,0.,dt*(2.4+absf(along)*.10))
  # Hills pull, but a stopped vehicle holds its place.
  var grade=f.y if up.y>.999 else -(up.x*f.x+up.z*f.z)/up.y
  if absf(along)>.3 or absf(grade)>.5 or push_on!=0.: along-=grade*dt*9.8*.72
  # Tyres turn sideways speed back into forward speed until they slip.
  var grip:float=spec.grip*loose*(.26 if hand else 1.)
  var held=move_toward(slide,0.,dt*grip)
  if absf(along)>1.: along=signf(along)*sqrt(along*along+(slide*slide-held*held)*(.72 if not hand else .2))
  slide=held
  wheel_turn=move_toward(wheel_turn,turn,dt*(5.5 if absf(turn)<absf(wheel_turn) else 3.6))
  var fast=clampf(absf(along)/spec.top,0.,1.)
  var lock=lerpf(spec.turn,spec.turn*.20,pow(fast,.55))
  var want_spin=along/(shape.axle*2.)*tan(lock*wheel_turn)
  var limit=(spec.grip*loose*1.06)/maxf(absf(along),2.)*(1.7 if hand else 1.)
  if spec.has("pivot"):
   # Tracks run against each other, so it turns while standing still.
   want_spin=wheel_turn*spec.pivot*lerpf(1.,.62,fast)*(1. if along>-.6 else -1.)
   limit=spec.pivot
  spin=lerpf(spin,clampf(want_spin,-limit,limit),1.-exp(-dt*9.))
  lean=lean.lerp(Vector2(clampf((old-along)/dt*-.0042,-.075,.075),clampf(spin*along*.0060,-.12,.12)*spec.sway),1.-exp(-dt*7.))
  if absf(slide)>4. and not skid.playing and paved: say(g,skid,-24.,.8)
 else:
  spin*=exp(-dt*.6)
  lean=lean.lerp(Vector2.ZERO,1.-exp(-dt*3.))
 yaw=wrapf(yaw-spin*dt,-PI,PI)
 velocity=f*along+side*slide+Vector3.UP*velocity.y
 travel(g,dt)
 contact(g,dt)
 rest(g,dt)
 wear(g,along,slide,wet,dt)

# Move over the ground, stopping at banks too steep and water too deep.
func travel(g,dt:float):
 var run=velocity.slide(Vector3.UP)
 if run.length_squared()<1e-6: return
 var step=run*dt
 var reach:float=shape.long*.5
 var halted=true
 for way in [step,Vector3(step.x,0.,0.),Vector3(0.,0.,step.z)]:
  if way.length_squared()<1e-9: continue
  var q=base+way
  var ahead=q+way.normalized()*reach
  if grounded:
   var slope=-(up.x*(ahead.x-base.x)+up.z*(ahead.z-base.z))/up.y
   var y=floor_at(g,ahead,base.y+maxf(0.,slope))
   if y-base.y>reach*spec.climb+.30: continue
   if y<-spec.wade and y<base.y:
    deep(g)
    continue
  # A low hop off a bank stops at the edge. Only a real leap ends in deep water.
  elif base.y<1.6 and floor_at(g,ahead,base.y)<-spec.wade:
   deep(g)
   continue
  base.x=q.x
  base.z=q.z
  halted=way!=step
  if halted: velocity=Vector3(way.x/dt,velocity.y,way.z/dt)*.96
  break
 if halted and base.distance_squared_to(base+step)>0. and run.length()>.5: velocity=velocity.lerp(Vector3(0.,velocity.y,0.),.25)
 var bounds:Rect2=g.hostiles.frontier.sea()
 base.x=clampf(base.x,bounds.position.x,bounds.end.x)
 base.z=clampf(base.z,bounds.position.y,bounds.end.y)

func deep(g):
 if told>0.: return
 told=4.
 g.hostiles.say("TOO DEEP FOR THE %s"%spec.name.to_upper(),1.8)

# Follow the ground with four wheels, or two in line, and fly when it falls away.
# Rough roads shake the body, and a wheel that drops into a hole can be heard and felt.
func feel(g,hs:Array,dt:float):
 thump-=dt
 var fast=velocity.slide(Vector3.UP).length()
 var goal:float=g.roads.rattle(Vector2(base.x,base.z)) if paved and grounded and not water() else 0.
 rattle=lerpf(rattle,goal,1.-exp(-dt*9.))
 if not grounded or fast<2.5: return
 var run:float=base.dot(facing())
 var shake=rattle*clampf(fast/12.,0.,1.)*(1. if not ridden() else .6)
 sprung+=sin(run*3.1)*sin(run*1.27+1.)*.012*shake
 lean+=Vector2(sin(run*2.3+.6),sin(run*2.9))*.0042*shake
 if not paved or thump>0.: return
 var deep=0.
 for i in 4: deep=maxf(deep,(hs[0]+hs[1]+hs[2]+hs[3])*.25-hs[i])
 var flat=absf(hs[0]+hs[3]-hs[1]-hs[2])*.25 # One wheel low, not a slope.
 if flat<.016 or deep<.03: return
 thump=.34
 var hard=clampf(fast/18.,0.,1.)*clampf(flat/.04,.4,1.)
 say(g,g.impacts.thud,lerpf(-32.,-17.,hard),.72)
 if active: g.haptics.pulse(g,.22+.3*hard,.05)

func rest(g,dt:float):
 var f=facing()
 var side=f.cross(Vector3.UP)
 var hs=[]
 for i in 4:
  var d=side*(0. if ridden() else shape.wide*.5-shape.tyre*.5)*(-1. if i%2==0 else 1.)+f*shape.axle*(1. if i<2 else -1.)
  hs.append(floor_at(g,base+d,base.y-(up.x*d.x+up.z*d.z)/up.y))
 var middle=floor_at(g,base,base.y)
 var want=maxf((hs[0]+hs[1]+hs[2]+hs[3])*.25,middle-.10)
 var fore=(hs[0]+hs[1]-hs[2]-hs[3])*.5/(shape.axle*2.)
 var cant=(hs[1]+hs[3]-hs[0]-hs[2])*.5/(shape.wide-shape.tyre)
 # Two wheels in line hardly feel a side slope.
 if ridden(): cant=(floor_at(g,base+side*.3,base.y)-floor_at(g,base-side*.3,base.y))/.6*.25
 var normal=(Vector3.UP-f*clampf(fore,-1.5,1.5)-side*clampf(cant,-1.2,1.2)).normalized()
 var was=base.y
 if grounded:
  var climb=(want-base.y)/dt
  # Gravity alone cannot keep the wheels down over this crest.
  if want<base.y+velocity.y*dt-GRAVITY*dt*dt*.5-spec.travel*.16 and velocity.slide(Vector3.UP).length()>7.:
   grounded=false
  else:
   base.y=lerpf(base.y,want,1.-exp(-dt*26.))
   velocity.y=lerpf(velocity.y,clampf(climb,-14.,14.),1.-exp(-dt*14.))
   up=up.lerp(normal,1.-exp(-dt*11.)).normalized()
 if not grounded:
  velocity.y-=GRAVITY*dt
  base.y+=velocity.y*dt
  # The nose drops a little while it flies.
  up=up.lerp((Vector3.UP+f*.10).normalized(),1.-exp(-dt*.9)).normalized()
  if base.y<=want:
   var slope=velocity.slide(Vector3.UP).dot(Vector3(-normal.x,0.,-normal.z)/normal.y)
   var hard=-velocity.dot(normal)   # Speed straight into the surface.
   base.y=want
   grounded=true
   velocity.y=slope
   if want<-spec.wade-.25 and active:
    sink(g)
    return
   if hard>3.5:
    sprung=minf(spec.travel,hard*.045)
    say(g,g.impacts.thud,lerpf(-24.,-9.,clampf(hard/18.,0.,1.)),.8)
    for i in 10:
     var way=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/10.)
     g.weapons.puff(base+way*1.1+Vector3.UP*.15,way*2.2+velocity*.3+Vector3.UP*.6,Color(.62,.55,.42,.34),.8,.35,1.1)
   if hard>spec.land and active: hurt(g,minf(45.,(hard-spec.land)*5.),"the ground",hard)
 feel(g,hs,dt)
 # The body lags behind the wheels on its springs.
 sprung=clampf(lerpf(sprung+(base.y-was)*.55,0.,1.-exp(-dt*9.)),-spec.travel,spec.travel)
 position=base+Vector3.UP*MIDDLE
 basis=Basis(f.cross(up).normalized(),up,-f.slide(up).normalized()) if f.cross(up).length()>.1 else Basis(Vector3.UP,yaw)
 basis=basis.orthonormalized()
 # The wheels of a found vehicle are part of its body, so that may not dip far.
 var soft=1. if not found() else .35
 chassis.position=Vector3.DOWN*(MIDDLE+sprung*.8*soft*soft)
 chassis.rotation=Vector3(lean.x,0.,lean.y)*soft
 bodywork.position=Vector3.ZERO
 mount.position=shape.get("mount",Vector3.ZERO)
 if found():
  steps=fposmod(steps+(velocity.dot(f)*dt*(0. if braking and grounded and not spec.has("pivot") else 1.)+(absf(spin)*.5*dt if spec.has("pivot") else 0.))/shape.scale,900.)
  bodywork.set_instance_shader_parameter("motion",Vector4(steps,-wheel_turn*spec.turn*.9,shape.track,0.))
  return
 if ridden():
  for i in 2: rolls[i].rotate_x(-velocity.dot(f)*dt/shape.r*(0. if braking and grounded else 1.))
  in_line()
  return
 for i in 4:
  var x:float=(shape.wide*.5-shape.tyre*.5)*(-1. if i%2==0 else 1.)
  var z:float=-shape.axle if i<2 else shape.axle
  var flat_y=base.y+(basis*Vector3(x,0.,z)).y
  var drop=clampf(hs[i]-flat_y,-spec.travel,spec.travel*.6) if grounded else -spec.travel
  wheels[i].position.x=x
  wheels[i].position.z=z
  wheels[i].position.y=lerpf(wheels[i].position.y,shape.r-MIDDLE+drop,1.-exp(-dt*22.))
  if i<2: wheels[i].rotation.y=-wheel_turn*spec.turn*.9
  rolls[i].rotate_x(-velocity.dot(f)*dt/shape.r*(0. if braking and grounded else 1.))

# The bike's wheels follow its frame, and the front one turns with the bars.
func in_line():
 steer()
 var turned=chassis.transform*Transform3D(mount.basis,shape.mount)
 wheels[0].transform=turned*Transform3D(Basis.IDENTITY,shape.fore-shape.mount)
 wheels[1].transform=chassis.transform*Transform3D(Basis.IDENTITY,shape.aft)

func steer(): mount.basis=Basis(shape.rake.normalized(),-wheel_turn*lerpf(.50,.14,clampf(velocity.length()/18.,0.,1.)))

# Where the glass of the headlights that still burn is.
func lenses() -> Array:
 if shape.is_empty() or water(): return []
 var out:Transform3D=chassis.global_transform
 var nose:float=-shape.long*.5-.03
 if ridden(): return [out*Vector3(0.,shape.belt*.95,nose)] if dents.lit(0) and dents.lit(1) else []
 return [0,1].filter(func(i): return dents.lit(i)).map(func(i): return out*Vector3(shape.wide*(.72*i-.36),shape.belt*.78,nose))

# ---- Damage that shows ----

var dents=Rides.Dents.State.new()
var alight=false         # It burns, and will not stop unless a pad repairs it.
var fumes=0.

func show_dents(): Rides.Dents.show(dents,shape,hull,[bodywork])

func pose() -> Transform3D: return Transform3D(global_basis.orthonormalized(),base)

func dent(g,at:Vector3,into:float):
 g.dents.knock(g,dents,pose(),shape,at,into)
 show_dents()

# A shot-up engine smokes. Close to the end it burns, and then there is little time to get out.
func smolder(g,dt:float):
 if not alight and hull<16.:
  alight=true
  g.hostiles.say("YOUR BOAT IS ON FIRE   /   GET OFF" if water() else "YOUR VEHICLE IS ON FIRE   /   GET OUT",3.5)
 if alight and hull>24.: alight=false
 if alight: hull-=dt*2.4
 if hull>=58.: return
 fumes-=dt
 if fumes<=0.: fumes=g.dents.fume(g,pose()*Vector3(0.,shape.get("belt",.8)+.1,shape.long*(-.34 if not water() else .4)),hull,alight)

# ---- Bumps ----

func contact(g,dt:float):
 var r:float=shape.wide*.5
 var f=facing()
 g.rides.barge(g,self)
 for rib in ribs():
  var p:Vector3=rib
  var out:Vector3=g.impacts.solids.push(Vector3(p.x,base.y-(up.x*(p.x-base.x)+up.z*(p.z-base.z))/up.y+STEP_UP+.06,p.z),r,0.,.9)
  if out!=Vector3.ZERO: shove(g,out.slide(Vector3.UP),p,"a wall")
 for item in g.forest.trees_near(Vector2(base.x,base.z),shape.long*.5+1.6):
  var size:Vector2=g.forest.trunk(item)
  if absf(item[0].origin.y-base.y)>3.: continue
  for rib in ribs():
   var d:Vector3=(rib-item[0].origin).slide(Vector3.UP)
   var near=d.length()
   var reach=size.x*.8+r
   if near>=reach: continue
   var way=d/near if near>.01 else -f
   var into=-velocity.dot(way)
   var tough=size.x*size.y
   if into>lerpf(2.5,24.,smoothstep(.5,6.,tough))/spec.ram:
    g.forest.drop(g,item,-way)
    say(g,g.impacts.crack,-8.)
    velocity*=clampf(1.-tough*.07/spec.ram,.45,.96)
    hurt(g,minf(8.,tough*.9)/spec.ram,"a tree",into)
   else: shove(g,way*(reach-near),rib,"a tree")
   break
 for rib in ribs():
  var near:float=g.walker.craft_gap(g,rib)
  if near<r:
   var along:Vector3=-g.craft.global_basis.z.slide(Vector3.UP).normalized()
   var d:Vector3=(rib-g.craft.position).slide(Vector3.UP)
   shove(g,(d-along*clampf(d.dot(along),-2.6,1.9)).normalized()*(r-near),rib,"your helicopter")
 meet(g,r,f)
 for gun in g.guns: if gun.hp>0: post(g,gun.node.position,1.1,r,"a gun post")
 traffic(g,r)
 for crate in g.hangar.crates: if crate.visible: post(g,crate.position,.55,r,"a crate")

# Other people's cars. A hard knock sends one off the road, and its driver running.
func traffic(g,r:float):
 for c in g.townsfolk.cars.duplicate():
  var d:Vector3=c.p-base
  if d.length_squared()>120. or absf(d.y)>2.5: continue
  var f:Vector3=Vector3.FORWARD.rotated(Vector3.UP,c.yaw)
  var half:float=(c.size.long-c.size.wide)*.5
  for rib in ribs():
   var away:Vector3=(rib-c.p).slide(Vector3.UP)
   away-=f*clampf(away.dot(f),-half,half)
   var near=away.length()
   var reach:float=c.size.wide*.5+r
   if near>=reach: continue
   var way=away/near if near>.01 else -f
   var into=-(velocity-f*c.speed).dot(way)
   if into>4.5 and bump_wait<=0.:
    var ride=g.rides.forsake(g,c)
    g.rides.dent(g,ride,self,-way,into)
    var part:float=spec.ram/(spec.ram+(2.6 if c.kind=="freight" else 1.))
    g.rides.release(g,ride)
    ride.glide=(ride.glide-way*into*part*1.2).limit_length(14.)
    velocity+=way*into*(1.-part*.7)
    g.rides.harm(g,ride,into*.10*spec.ram)
    hurt(g,.5+into*into*.03*(1.-part),"a car",into)
    break
   shove(g,way*(reach-near),rib,"a car")

func post(g,at:Vector3,wide:float,r:float,what:String):
 if absf(at.y-base.y)>2.5 or Vector2(at.x-base.x,at.z-base.z).length_squared()>64.: return
 for rib in ribs():
  var d:Vector3=(rib-at).slide(Vector3.UP)
  var near=d.length()
  if near<wide+r: shove(g,(d/near if near>.01 else Vector3.RIGHT)*(wide+r-near),rib,what)

# Troops go under the bumper. Posts and machines take the ram and give some back.
func meet(g,r:float,f:Vector3):
 var side=f.cross(Vector3.UP)
 var ready=bump_wait<=0. # Two cars across a road are met at the same moment.
 var heavy:bool=spec.ram>=3. and not water()
 var fast=velocity.slide(Vector3.UP).length()
 for site in g.hostiles.sites.values():
  for u in site.units.duplicate():
   if u.spec.has("air") or not is_instance_valid(u.node): continue
   var d:Vector3=u.node.position-base
   # Ships are long, so they are met along their whole middle line.
   var half:float=u.spec.get("stern",2.7)-u.spec.r*.66 if u.spec.has("sea") else 0.
   var wide:float=u.spec.r*(.8 if half==0. else .66)
   if Rides.SPECS.has(u.kind):   # Trucks and tanks by their true outline.
    var s=Rides.shape_of(u.kind)
    wide=s.wide*.5
    half=(s.long-s.wide)*.5
   if absf(d.y)>2.4 or d.length_squared()>(80. if half==0. else (half+7.)*(half+7.)): continue
   if u.spec.has("foot"):
    if u.hp<=0 or fast<3.: continue
    if absf(d.dot(side))>shape.wide*.5+.28 or absf(d.dot(f))>shape.long*.5+.35: continue
    g.hostiles.struck(g,u,ceili(fast*.55*spec.ram),u.node.position+Vector3.UP*.7,false)
    say(g,g.impacts.thud,-16.,1.3)
    hit_mark(u)
    velocity*=.94
    continue
   if u.hp<=0 and u.kind in ["mast","tower"]: continue
   for rib in ribs():
    var away:Vector3=(rib-u.node.position).slide(Vector3.UP)
    if half>0.:
     var line:Vector3=-u.node.basis.z.slide(Vector3.UP).normalized()
     away-=line*clampf(away.dot(line),-half,half)
    var near=away.length()
    var reach:float=wide+r
    if near>=reach: continue
    var way=away/near if near>.01 else -f
    var into=-velocity.dot(way)
    # Something heavy does not slide off a car that stands in its way.
    if heavy and way.dot(f)<-.2: into=maxf(into,fast*.8)
    if u.hp>0 and into>5. and (bump_wait<=0. or ready and heavy):
     g.hostiles.struck(g,u,ceili((into-3.)*.42*spec.ram),u.node.position+Vector3.UP*u.aim,false)
     hit_mark(u)
     if u.hp<=0:
      velocity*=.78
      hurt(g,2./spec.ram,"a wreck",into)
      break
    if heavy and u.hp<=0 and fast>1.5 and u.spec.get("move",0.)>0. and not u.spec.has("sea") and Rides.SPECS.get(u.kind,{}).get("ram",1.)<3.:
     # A wreck is thrown aside, and turns as it goes.
     var aside=side*(1. if d.dot(side)>=0. else -1.)
     u.node.position+=(aside*1.4-way*.5).normalized()*(reach-near)
     u.node.rotation.y+=aside.dot(side)*clampf(fast,0.,14.)*.004
     velocity*=.993
     break
    shove(g,way*(reach-near),rib,"an enemy vehicle" if u.spec.get("move",0.)>0. else "a barricade")
    break

func hit_mark(u):
 mark=.18
 felled=u.hp<=0

# Push out of something solid. Glancing blows also turn the nose along it.
func shove(g,out:Vector3,at:Vector3,what:String):
 var far=out.length()
 if far<.0001: return
 var way=out/far
 base+=out
 var into=-velocity.dot(way)
 if into>0.: velocity+=way*into*(1.18 if into>3. else 1.)
 var arm=(at-base).slide(Vector3.UP)
 var twist=arm.cross(way).y
 yaw=wrapf(yaw+clampf(twist*far*.35,-.05,.05),-PI,PI)
 if into>3.5 and bump_wait<=0.: dent(g,at-way*shape.wide*.5+Vector3.UP*.5,into)
 if into>7.: hurt(g,(into-5.)*(into-5.)*.075+1.,what,into)
 elif into>2.5 and bump_wait<=0.:
  bump_wait=.3
  say(g,g.impacts.thud,-20.,1.15)

func hurt(g,damage:float,what:String,into:float):
 if bump_wait>0.: return
 bump_wait=.4
 g.hostiles.last_by="crash"
 g.hostiles.crashed=what
 wound(g,damage,true)
 g.haptics.pulse(g,clampf(.3+into*.04,.3,1.),.2)
 say(g,g.impacts.thud,lerpf(-15.,-4.,clampf(into/24.,0.,1.)),1.)
 for i in 6: g.weapons.puff(base+facing()*shape.long*.5+Vector3.UP*.7,Vector3(randf_range(-3.,3.),randf_range(.5,3.),randf_range(-3.,3.)),Color(5.,2.6,.8,.9),.22,.06,0.,7.)

# Pads repair a stopped vehicle. Returns the pad, or -1.
func service(g,dt:float) -> int:
 if not active or velocity.length()>=3.: return -1
 var id:int=sea.at_dock(g,base) if water() else g.world_zones.nearest_pad(position,g.stage)
 if id<0 or not water() and g.walker.flat(g.world_zones.pad_point(id),position)>12.: return -1
 hull=minf(100.,hull+REPAIR*dt)
 # New lamps, glass and bumpers once the hull is whole.
 if hull>=100. and not dents.whole():
  dents=Rides.Dents.State.new()
  show_dents()
 mines.load(self)
 return id

# All damage to the vehicle, before its armor.
func wound(g,damage:float,crashed=false):
 hull-=damage*spec.hull
 # Thick glass and plates show bullets much later.
 if not crashed: g.dents.pepper(g,dents,pose(),shape,damage*spec.get("thin",1.))
 show_dents()
 g.hit=maxf(g.hit,.10 if damage<6. else .22)

# ---- Losing it ----

func blow_up(g):
 hull=0.
 wrecked=true
 var at=position
 if spec.has("blast"): g.blaze.detonate(g,at,spec.blast,7,null,"blast")
 leave()
 for node in [bodywork,cradle,barrel]+rolls: node.material_override=g.hostiles.kit.charred
 mate.hide()
 mount.hide()
 lamp.visible=false
 g.weapons.burst(at,true,false,true)
 if water(): g.atmosphere.waves.splash(base,.85)
 else: g.atmosphere.ignite(base)
 g.walker.bail(g)
 g.hostiles.say("THE BOAT IS GOING DOWN   /   SWIM CLEAR" if water() else "VEHICLE LOST   /   GET TO COVER",3.5)

func sink(g):
 g.atmosphere.waves.splash(base,.8)
 var spot=Vector3(base.x,0.,base.z)
 var heading=yaw
 remove(g)
 g.walker.feet=spot-Vector3.UP*.86
 g.walker.begin(g,heading)
 g.hostiles.say("THE VEHICLE SANK   /   SWIM TO SHORE",4.)

# ---- Gun ----

func sight(g) -> Vector3: return -g.cam.global_basis.z

func muzzle() -> Vector3:
 if shape.has("pins"): return barrel.global_transform*(shape.pins+(shape.bore-shape.pins).rotated(Vector3.RIGHT,lift)+Vector3(twin*.24 if kind!="tank" else 0.,0.,0.))
 return barrel.global_transform*shape.get("bore",Vector3(0.,.02,shape.tip.z+.10))

var twin=1.              # Which of two barrels fires next.

func horn(g):
 if firing and not honked:
  if spec.has("mines"): mines.drop(g,self)
  else: g.ambience.play(g,"horn",position,.62 if water() and not ridden() else (1.42 if ridden() else 1.))
 honked=firing

func gunnery(g,dt:float):
 if not armed():
  target=null
  horn(g)
  return
 heat=maxf(0.,heat-dt*.15)
 if jammed and heat<.45: jammed=false
 var pin:Vector3=mount.global_position+mount.global_basis.y*shape.tip.y
 target=pick(g,pin)
 if target and g.preferences.on("autofire"): firing=true
 var goal:Vector3
 if target: goal=target.point
 else:
  # Shoot at whatever the middle of the screen shows.
  var from:Vector3=g.cam.global_position
  var way=sight(g)
  var skip:float=from.distance_to(position)+1.
  var start=from+way*skip
  var end=start+way*spec.reach
  var share:float=minf(g.impacts.solids.cast(start,end),g.walker.reach_ground(g,start,end))
  goal=start+way*spec.reach*share
 var local=chassis.global_basis.orthonormalized().inverse()*(goal-pin)
 var want_yaw=atan2(-local.x,-local.z)
 var want_rise=clampf(atan2(local.y,Vector2(local.x,local.z).length()),-.30,1.10)
 mount.rotation.y=rotate_toward(mount.rotation.y,want_yaw,dt*spec.swing)
 if shape.has("pins"):
  # Only the barrel of a turret lifts.
  lift=lerpf(lift,clampf(want_rise,-.12,.50),1.-exp(-dt*6.))
  barrel.set_instance_shader_parameter("motion",Vector4(0.,0.,.7,lift))
 else: barrel.rotation.x=lerp_angle(barrel.rotation.x,want_rise,1.-exp(-dt*14.))
 var ready=absf(angle_difference(mount.rotation.y,want_yaw))<.12
 if spec.has("shell"):
  heat=clampf(cooldown/spec.pace,0.,1.)
  if firing and cooldown<=0. and ready: shell(g,goal)
  return
 if not firing or jammed or cooldown>0. or not ready: return
 cooldown=spec.pace
 heat+=spec.warm
 if heat>=1.:
  heat=1.
  jammed=true
  say(g,g.walker.sounds.click,-12.,.7)
 var tip=muzzle()
 var way=tip.direction_to(goal)
 if not target: way=(way+Vector3(randf_range(-1.,1.),randf_range(-1.,1.),randf_range(-1.,1.))*.010).normalized()
 g.walker.say(g,"shot",-10.,spec.tone)
 g.gunshot(tip,60.)
 g.haptics.pulse(g,.16,.04)
 g.weapons.flash(tip,2.6,6.,.05)
 g.weapons.puff(tip+way*.15,way*2.+velocity,Color(6.,3.4,1.1,.85),.06,.11,.16)
 var end=goal
 var met={}
 if not target:
  met=g.demolition.stop(g,tip,tip+way*spec.reach*g.walker.reach_ground(g,tip,tip+way*spec.reach),false)
  end=met.p
 g.weapons.tracer(tip,end,.034,.7)
 g.gunshot(end,16.,tip)
 if target:
  mark=.16
  g.walker.strike(g,target.foe,target.point,spec.gun,true)
  felled=g.walker.felled
 elif tip.distance_to(end)<spec.reach*.98:
  g.demolition.nick(g,met,way,1.5)
  if end.y<=.06 and g.height(end.x,end.z)<.02: g.atmosphere.waves.splash(Vector3(end.x,0.,end.z),.15)
  else: for i in 3: g.weapons.puff(end-way*.1,Vector3(randf_range(-1.,1.),randf_range(.5,2.),randf_range(-1.,1.)),Color(.55,.5,.42,.5),.45,.08,.6,3.)

# One round from a tank. It bursts where it lands.
func shell(g,goal:Vector3):
 cooldown=spec.pace
 twin=-twin
 var tip=muzzle()
 var way=tip.direction_to(goal)
 var end=goal
 var met={"tree":null}
 if target==null:
  met=g.demolition.stop(g,tip,tip+way*spec.reach*g.walker.reach_ground(g,tip,tip+way*spec.reach),true)
  end=met.p
 g.weapons.muzzle(tip,way,true,false)
 g.weapons.sound("cannon",-5.)
 g.walker.say(g,"shot",-3.,.34)
 g.gunshot(tip,85.)
 g.haptics.pulse(g,.8,.16)
 for i in 6: g.weapons.puff(tip.lerp(end,.06+.13*i),way*120.,Color(6.,3.6,1.5,.7),.07,.05,0.,0.,2.4,i*.010)
 for i in 6: g.weapons.puff(base+Vector3.UP*.2+g.weapons.scatter(.3,1.6),g.weapons.scatter(.8,2.2),Color(.62,.55,.44,.34),1.,.4,1.4)
 velocity-=way.slide(Vector3.UP)*1.1
 lean.x+=.05
 if target:
  mark=.25
  var foe=target.foe
  if foe is Dictionary:
   foe.hp=maxi(0,foe.hp-int(spec.gun*.7))
   g.weapons.burst(end,true,false,true)
   if foe.hp==0: g.emplacement_down(foe)
   felled=foe.hp<=0
   g.blaze.detonate(g,end,spec.shell,int(spec.gun*.5),null,"blast")
  else:
   g.hostiles.struck(g,foe,int(spec.gun),end,true)
   felled=foe.hp<=0
  return
 if tip.distance_to(end)>spec.reach*.98: return
 var wet=end.y<=.06 and g.height(end.x,end.z)<.02
 if wet: g.atmosphere.waves.splash(Vector3(end.x,0.,end.z),.84)
 g.weapons.burst(end-way*.2,true,wet,false)
 if met.tree!=null and not g.forest.downed.has(g.forest.tag(met.tree)): g.blaze.fell(g,met.tree,way.slide(Vector3.UP),true)
 g.blaze.detonate(g,end-way*.2,spec.shell,int(spec.gun),null,"blast")
 if not wet: g.roads.history.scorch(end)

# The foe nearest the middle of the view that the gun can really reach.
func pick(g,pin:Vector3):
 var from:Vector3=g.cam.global_position
 var way=sight(g)
 var wide=.20 if g.preferences.on("aim") and (g.pad>=0 or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED) else (.07 if g.preferences.on("aim") else .03)
 var best=null
 var least=INF
 for u in g.walker.foes(g,position,spec.reach):
  var spot=g.walker.body(u)
  var mid:Vector3=(spot[0]+spot[1])*.5
  var off=way.angle_to(mid-from)
  var slack=wide+spot[2]/maxf(4.,from.distance_to(mid))
  if off>slack: continue
  var score=off*(1. if target==null or not is_same(target.foe,u) else .6)+position.distance_to(mid)*.0012
  if score>=least or g.walker.covered_shot(g,pin,mid): continue
  least=score
  best={"foe":u,"point":mid}
 return best

# ---- Dust, tracks and sound ----

func say(g,voice:AudioStreamPlayer,volume:float,tone=1.):
 voice.volume_db=volume+g.weapons.effects_db
 voice.pitch_scale=tone*randf_range(.94,1.06)
 voice.play()

# Every wheel leaves a track. On a road only a skid does.
func trace(g,slide:float,wet:float):
 if not grounded or wet>0. or (paved and absf(slide)<4.): return ruts.lift()
 var f=facing()
 var side=f.cross(Vector3.UP)
 var ground:float=.12 if paved else ruts.soft
 var heavy:bool=spec.has("pivot")
 var i=0
 for z in ([-1.] if heavy else [-1.,1.]):
  for x in ([-1.,1.] if not ridden() else [0.]):
   var p=base+f*shape.axle*z+side*x*(shape.wide*.5-shape.tyre*.5)
   p.y=floor_at(g,p,base.y)+.03
   ruts.lay(i,p,up,shape.tyre,ground)
   i+=1

func wear(g,along:float,slide:float,wet:float,dt:float):
 if not active: return
 var fast=Vector2(along,slide).length()
 var f=facing()
 var side=f.cross(Vector3.UP)
 dust-=dt
 if dust<=0. and grounded and fast>4.:
  dust=lerpf(.11,.045,clampf(fast/26.,0.,1.))
  for x in ([-1.,1.] if not ridden() else [0.]):
   var p=base-f*(shape.axle+.35)+side*x*shape.wide*.38
   if wet>.05: g.weapons.puff(Vector3(p.x,.1,p.z),-velocity*.12+side*x*1.6+Vector3.UP*randf_range(1.4,2.8),Color(.84,.92,.94,.45),.5,.12,.5,6.)
   elif not paved and ruts.muddy(): g.weapons.puff(p+Vector3.UP*.16,velocity*.10+side*x*randf_range(.4,1.6)+Vector3.UP*randf_range(1.8,3.6),Color(.12,.085,.05,.62),.5,.10,.34,8.)
   elif not paved and g.weather.intensity<.35: g.weapons.puff(p+Vector3.UP*.18,velocity*.16+Vector3(randf_range(-.5,.5),randf_range(.5,1.2),randf_range(-.5,.5)),Color(.66,.57,.42,.26),1.1,.28,1.5,-.1)
   elif absf(slide)>4.: g.weapons.puff(p+Vector3.UP*.15,velocity*.1+Vector3.UP*.6,Color(.78,.78,.76,.22),.8,.24,1.1,-.1)
 trace(g,slide,wet)
 # Four gears: the revs climb, drop and climb again.
 var share=clampf(absf(along)/spec.top,0.,1.1)
 var next=clampi(floori(share*4.3),0,3)
 gear=next
 var want=lerpf(.45,1.,clampf(share*4.3-gear,0.,1.)) if absf(along)>.6 else .18
 if absf(gas)>.1 and absf(along)<3.: want=maxf(want,.5)
 if not grounded: want=1.1
 revs=lerpf(revs,want,1.-exp(-dt*6.))

func view(g,dt:float):
 sea.view(self,g,dt)
 mines.view(self)
 if placed and not water():
  var pose=get_global_transform_interpolated() if g.is_physics_processing() else global_transform
  track=lerpf(track,minf(9.,velocity.length()*.7),.06)
  g.meadow.press(pose.origin,-pose.basis.z.slide(Vector3.UP).normalized(),Vector3(shape.wide*.5+.05,shape.long*.5+.1,.3+track),1.)
 if helm: helm.visible=active and not wrecked and g.camera_mode!=g.CameraMode.NOSE
 var dark:float=g.sky.lamps
 lamp.visible=active and dark>.15 and not wrecked
 # With one lamp broken the road is dimmer, with both it is dark.
 var left=1. if water() else lenses().size()*(1. if ridden() else .5)
 lamp.visible=lamp.visible and left>0.
 lamp.light_energy=46.*dark*lerpf(.25,1.,left)
 if not active:
  return
 motor.pitch_scale=clampf((.62+revs*1.05)*spec.tone,.3,3.)
 motor.volume_db=(g.engine_db-3.+4.*revs+2.*absf(gas)-(13. if quiet() else 0.)) if g.state=="" else -80.
 var fast=clampf(velocity.length()/13.,0.,1.)
 knocks.volume_db=linear_to_db(rattle*fast*.42*(1. if grounded else .1)+.0001) if g.state=="" else -80.
 knocks.pitch_scale=lerpf(.66,1.34,clampf(velocity.length()/22.,0.,1.))
 if g.player==self: g.walker.capture(g.state=="" and g.pad<0)

# Camera aim and offset for the three views.
func lens(g,pose:Transform3D,dt:float) -> Array:
 var way=Vector3.FORWARD.rotated(Vector3.RIGHT,look_pitch).rotated(Vector3.UP,look_yaw)
 if g.camera_mode==g.CameraMode.NOSE:
  var eye=pose*(shape.get("eye",Vector3(0.,shape.belt+.52,shape.front-.52))-Vector3.UP*MIDDLE)
  way=Vector3.FORWARD.rotated(Vector3.RIGHT,look_pitch+.05).rotated(Vector3.UP,look_yaw)
  return [eye+way*20.,-way*20.]
 var high:bool=g.camera_mode==g.CameraMode.TACTICAL
 if high: way=Vector3.FORWARD.rotated(Vector3.RIGHT,clampf(look_pitch-.78,-1.35,-.2)).rotated(Vector3.UP,look_yaw)
 var fast=clampf(velocity.length()/34.,0.,1.) if not g.preferences.calm() else .4
 var pivot=pose.origin+Vector3.UP*((1.55 if not high else .6)+maxf(0.,shape.get("tall",1.6)-1.7)*.8)
 if water():
  # Waves rock the boat, not the camera.
  sea.smooth=pose.origin.y if absf(sea.smooth-pose.origin.y)>1.5 else lerpf(sea.smooth,pose.origin.y,1.-exp(-dt*2.2))
  pivot.y+=sea.smooth-pose.origin.y
 var far=(6.9+1.9*fast)*maxf(.72,shape.long/3.9) if not high else 17.+7.*fast
 var eye=pivot-way*far
 # Stay out of walls and above the ground.
 var clear:float=g.impacts.solids.cast(pivot,eye)
 if clear<1.: eye=pivot-way*maxf(1.6,far*clear-.35)
 eye.y=maxf(eye.y,maxf(maxf(0.,g.height(eye.x,eye.z)),g.roads.deck(Vector2(eye.x,eye.z)))+(.75 if water() else .45))
 return [eye+way*20.,-way*20.]

func zoom(g) -> float:
 var fast=clampf(velocity.length()/34.,0.,1.) if not g.preferences.calm() and g.preferences.on("wide") else .2
 return lerpf(48.,54.,fast) if g.camera_mode==g.CameraMode.TACTICAL else lerpf(58.,68.,fast)

# How far off troops can pick the vehicle out, against a helicopter.
# One of their own machines passes for one of theirs, until it fires.
func noticed() -> float: return 1. if firing and armed() else lerpf(.55,.95,clampf(velocity.length()/20.,0.,1.))*spec.get("cover",1.)

# ---- Input ----

# Returns true when the event is used up.
func handle(g,e,tap:bool) -> bool:
 if e is InputEventMouseMotion:
  if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: look(e.relative*MOUSE_LOOK,g)
  return true
 if e is InputEventKey and e.pressed and e.keycode==KEY_F: return true
 if e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A,JOY_BUTTON_X]: return true
 if not (e is InputEventScreenTouch or e is InputEventScreenDrag): return false
 if g.pad>=0 or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: return true
 if e is InputEventScreenDrag:
  if not g.fingers.has(e.index): return true
  var finger=g.fingers[e.index]
  finger.point=e.position
  pedals.slide(g,finger)
  if finger.role in [g.TouchRole.LOOK,g.TouchRole.GUN]: look(e.relative*FINGER_LOOK,g)
  return true
 if not tap:
  g.fingers.erase(e.index)
  return true
 if (e.position.y<90. and e.position.x>g.hud.size.x-98.) or e.position.distance_to(Vector2(g.hud.size.x-190.,105.))<78. or g.camera_button_rect().has_point(e.position): return false
 var role=pedals.under(g,e.position)
 if role<0: role=g.TouchRole.LOOK
 if pedals.down(g,role): return true
 g.fingers[e.index]={"role":role,"point":e.position}
 return true

# ---- Display ----

func draw(g):
 var w:float=g.hud.size.x
 var h:float=g.hud.size.y
 var middle=Vector2(w,h)*.5
 var ink=Color(0.,.045,.055,.72)
 var dark=Color(.018,.055,.074,.77)
 var spot=middle
 if target and not g.cam.is_position_behind(target.point): spot=g.cam.unproject_position(target.point)
 var tint:Color=g.RED if target else Color(1.,1.,1.,.85)
 for i in 4 if armed() else 0:
  var way=Vector2.RIGHT.rotated(i*PI*.5)
  g.hud.draw_line(spot+way*9.,spot+way*19.,ink,4.,true)
  g.hud.draw_line(spot+way*9.,spot+way*19.,tint,2.,true)
 if mark>0.:
  for i in 4:
   var way=Vector2.RIGHT.rotated(PI*.25+i*PI*.5)
   g.hud.draw_line(spot+way*9.,spot+way*18.,g.RED if felled else Color.WHITE,3.,true)
 if spec.has("shell") and cooldown>0.: g.hud.draw_arc(spot,27.,-PI*.5,-PI*.5+TAU*(1.-clampf(cooldown/spec.pace,0.,1.)),36,Color(g.GOLD,.8),3.,true)
 if jammed: g.label(middle+Vector2(0.,58.),"GUN COOLING",15,g.GOLD,true)
 g.hud.draw_rect(Rect2(32.,153.,211.,36.),dark)
 g.label(Vector2(47.,178.),"%d km/h    %s"%[roundi(velocity.slide(Vector3.UP).length()*3.6),"AFLOAT" if water() else ("ROAD" if paved else "OFF-ROAD")],17,g.BLUE)
 var away:float=g.walker.flat(base,g.craft.position)
 if water(): sea.draw(self,g)
 if away>12.:
  var p:Vector2=g.guide_position(g.craft.position+Vector3.UP*2.2,Rect2(55.,154.,w-110.,h-224.))
  g.walker.emblem(g,p,1.)
  g.label(p+Vector2(0.,31.),g.distance_text(away),14,g.BLUE,true)
 var go:String=g.walker.action(g)
 var swap:bool=g.garage.pad_id(g)>=0
 if g.pad>=0:
  if go!="": g.label(Vector2(middle.x,h-46.),"Y   "+go+("      D-PAD UP   VEHICLES" if swap else ""),19,g.BLUE,true)

func draw_touch(g):
 var dark=Color(.018,.055,.074,.77)
 var go:String=g.walker.action(g)
 var swap:bool=g.garage.pad_id(g)>=0
 if go!="": g.walker.tag(g,g.walker.button(g),"E",go)
 if swap: g.walker.tag(g,g.garage.button(g),"G","VEHICLES")
 pedals.draw(g,self)
 var view_button:Rect2=g.camera_button_rect()
 g.hud.draw_rect(view_button,dark)
 g.hud.draw_rect(view_button,Color(.46,.98,.93,.6),false,1.5)
 g.label(view_button.get_center()+Vector2(0.,-7.),"VIEW  /  R3",14.,g.BLUE,true)
 g.label(view_button.get_center()+Vector2(0.,17.),["HIGH","CHASE","DRIVER"][g.camera_mode],19.,Color.WHITE,true)
