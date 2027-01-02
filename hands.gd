extends Node3D
# The pilot's own arms and the gun in them, seen through the pilot's eyes. This node hangs on the
# camera, so -Z is the way they look. The arms follow the hands: give a hand a place on the gun
# and the wrist, elbow and shoulder work themselves out.
const Holds=preload("res://holds.gd")
const Firearms=preload("res://firearms.gd")
const Kit=preload("res://hostile_kit.gd")
const Strokes=preload("res://strokes.gd")
const SHOULDER=Vector3(.190,-.230,.020)
const ELBOW=Vector3(.50,-.85,.15)      # Which way an elbow points.
# How far a wrist bends, in radians: to the little finger, the thumb, the back of the hand and the palm.
const WRIST_LITTLE=.70
const WRIST_THUMB=.33
const WRIST_BACK=.80
const WRIST_PALM=.72
const GEAR=1<<12                       # Render layer. The flash of the gun lights everything but the gun itself, which has its own.
const TWIST=.70                        # Between the elbow and the wrist. More would wring the sleeve thin.
const SWAP=.52                         # Putting one gun away and raising the next.
const BELT=Vector3(-.13,-.36,.13)      # Where fresh magazines and shells come from, next to the gun.
const CASES=10

# Where a hand is and how every finger joint is turned.
class Hold:
 var at:Transform3D
 var fingers:Array=[]
 static func read(row:Array) -> Hold:
  var h=Hold.new()
  h.at=Transform3D(Basis(Quaternion(row[3],row[4],row[5],row[6]).normalized()),Vector3(row[0],row[1],row[2]))
  for i in 15: h.fingers.append(Quaternion(row[7+i*4],row[8+i*4],row[9+i*4],row[10+i*4]).normalized())
  return h
 func mixed(to:Hold,t:float) -> Hold:
  var h=Hold.new()
  h.at=at.interpolate_with(to.at,t)
  for i in 15: h.fingers.append(fingers[i].slerp(to.fingers[i],t))
  return h
 func moved(by:Transform3D) -> Hold:
  var h=Hold.new()
  h.at=by*at
  h.fingers=fingers
  return h

class Arm:
 var bones:Skeleton3D
 var side:float             # 1 right, -1 left.
 var upper:float
 var lower:float
 var rest:Array=[]          # Turns of the upper arm and forearm in the model.
 var frame:Array=[]         # The same, seen from the bend of the elbow.
 var hand_rest:Basis
 func setup(skeleton:Skeleton3D,which:float):
  bones=skeleton
  side=which
  var p=[]
  for i in 4: p.append(bones.get_bone_global_rest(i))
  upper=p[0].origin.distance_to(p[1].origin)
  lower=p[1].origin.distance_to(p[3].origin)
  var a:Vector3=p[0].origin.direction_to(p[1].origin)
  var b:Vector3=p[1].origin.direction_to(p[3].origin)
  var n=a.cross(b).normalized()
  rest=[p[0].basis,p[1].basis]
  frame=[across(a,n).inverse()*rest[0],across(b,n).inverse()*rest[1]]
  hand_rest=rest[1].inverse()*p[3].basis
 static func across(along:Vector3,n:Vector3) -> Basis: return Basis(along,n.cross(along),n)
 # The wrist leads. The forearm comes out of the hand as straight as the elbow's own wish allows,
 # and never bends or twists further than a real arm does. The shoulder is out of sight, so it gives way.
 func reach(h:Hold,shoulder:Vector3,out:Vector3):
  var hand:Basis=h.at.basis.orthonormalized()
  var wrist:Vector3=h.at.origin
  # Where the elbow would like to be.
  var gap=wrist-shoulder
  var far=clampf(gap.length(),absf(upper-lower)+.05,(upper+lower)*.975)
  var way=gap.normalized()
  var along=(upper*upper-lower*lower+far*far)/(2.*far)
  var pole=(out-way*out.dot(way)).normalized()
  var wish=shoulder+way*along+pole*sqrt(maxf(0.,upper*upper-along*along))
  # The same direction seen from the hand, kept within the wrist's reach.
  var f:Vector3=hand.inverse()*wish.direction_to(wrist)
  var flat=Vector2(f.y,-f.z*side)               # Positive bends to the little finger, and to the back of the hand.
  var bend=acos(clampf(f.x,-1.,1.))
  flat=flat.normalized()*bend if flat.length()>.0001 else Vector2.ZERO
  var most=Vector2(WRIST_LITTLE if flat.x>0. else WRIST_THUMB,WRIST_BACK if flat.y>0. else WRIST_PALM)
  var over=(flat/most).length()
  if over>.55: flat*=(.55+.45*tanh((over-.55)/.45))/over      # Stiffens towards the limit.
  bend=flat.length()
  var turn=flat/maxf(bend,.0001)*sin(bend)
  var b:Vector3=hand*Vector3(cos(bend),turn.x,-turn.y*side)
  var elbow=wrist-b*lower
  var a=shoulder.direction_to(elbow)
  # A forearm that has no twist in it, and the twist that the elbow asks for.
  var calm:Basis=Basis(Quaternion(hand.x,b))*hand*hand_rest.inverse()
  var n=a.cross(b)
  n=n.normalized() if n.length()>.05 else calm*frame[1].inverse()*Vector3.BACK
  var low:Basis=across(b,n)*frame[1]
  var extra=Quaternion(calm.orthonormalized()*low.orthonormalized().inverse())
  var roll=wrapf(2.*atan2(Vector3(extra.x,extra.y,extra.z).dot(b),extra.w),-PI,PI)
  var kept=clampf(roll,-TWIST,TWIST)*(1.-smoothstep(2.3,PI,absf(roll)))      # No jump where a half turn changes sign.
  low=Basis(b,roll-kept)*low
  var twist:Basis=Basis(b,kept)*low
  # The upper arm turns with the forearm for the same reason.
  var high:Basis=across(a,n)*frame[0]
  high=Basis(a,(roll-kept)*.9)*high
  bones.set_bone_pose_position(0,elbow-a*upper)
  bones.set_bone_pose_rotation(0,high.get_rotation_quaternion())
  bones.set_bone_pose_rotation(1,(high.inverse()*low).get_rotation_quaternion())
  bones.set_bone_pose_rotation(2,(low.inverse()*twist).get_rotation_quaternion())
  bones.set_bone_pose_rotation(3,(twist.inverse()*hand).get_rotation_quaternion())
  for i in 15: bones.set_bone_pose_rotation(4+i,h.fingers[i])

var left=Arm.new()
var right=Arm.new()
var rest_l:Hold
var rest_r:Hold
var flat:Array=[]           # Open hands for swimming: left, right.
var holds={}
var guns={}                 # Name: {node, parts}.
var skins:Array=[]
var glass:ShaderMaterial
var clock=[]                # Hour and minute hand of the watch, and where they turn.
var wrist_rest:Transform3D
var shown=""
var pose=Transform3D.IDENTITY   # The gun against the eye.
var hip=0.
var push=Vector3.ZERO           # Recoil: up, back and roll, on springs.
var push_speed=Vector3.ZERO
var lag=Vector2.ZERO
var was=Vector2.ZERO
var lens=1.
var since=9.                    # Since the last shot.
var breath=0.
var low=1.                      # 1 when the gun is out of sight.
var runs=0.
var cases=[]
var next_case=0
var thrown=true
var moving=0.
var flare=MeshInstance3D.new()
var burn=0.                     # Seconds of muzzle flame left.
var swim=0.                     # How far the arms have taken up the stroke.
var cloth:ShaderMaterial
var wet=0.                      # Rain soaks in slowly and dries slowly.

func _init():
 for name in Holds.ALL:
  holds[name]={}
  for what in Holds.ALL[name]: holds[name][what]=Hold.read(Holds.ALL[name][what])
 rest_l=Hold.read(Holds.REST_L)
 rest_r=Hold.read(Holds.REST_R)

func skin(name:String) -> ShaderMaterial:
 var m=ShaderMaterial.new()
 m.shader=preload("res://gear.gdshader")
 for spec in [["paint","color"],["relief","normal"],["surface","surface"]]: m.set_shader_parameter(spec[0],load("res://gear/%s_%s.webp"%[name,spec[1]]))
 m.set_shader_parameter("touch",preload("res://gear/touch.png"))
 return m

func dress(mesh:MeshInstance3D,material:Material):
 mesh.material_override=material
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mesh.layers=GEAR           # Keep it out of the water's mirror.
 mesh.extra_cull_margin=4.

func build():
 var model:Node3D=load("res://gear/arms.glb").instantiate()
 add_child(model)
 cloth=skin("arms")
 for m in model.find_children("*","MeshInstance3D",true,false): dress(m,cloth)
 left.setup(model.get_node("arm_l/Skeleton3D"),-1.)
 right.setup(model.get_node("arm_r/Skeleton3D"),1.)
 clock=[model.get_node("arm_l/hour"),model.get_node("arm_l/minute"),model.get_node("arm_l/hour").position]
 wrist_rest=left.bones.get_bone_global_rest(2)
 for arm in [left,right]:
  # An open hand, a little relaxed.
  var open=Hold.new()
  var calm=rest_l if arm==left else rest_r
  for i in 15: open.fingers.append(arm.bones.get_bone_rest(4+i).basis.get_rotation_quaternion().slerp(calm.fingers[i],.25))
  flat.append(open)
 glass=ShaderMaterial.new()
 glass.shader=preload("res://lens.gdshader")
 var sheet=QuadMesh.new()
 sheet.size=Vector2.ONE
 flare.mesh=sheet
 var fire=ShaderMaterial.new()
 fire.shader=preload("res://muzzle.gdshader")
 dress(flare,fire)
 flare.hide()
 add_child(flare)
 for i in CASES:
  var c=MeshInstance3D.new()
  c.top_level=true
  c.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  c.hide()
  add_child(c)
  cases.append({"node":c,"v":Vector3.ZERO,"spin":Vector3.ZERO,"age":9.,"floor":0.})
 hide()

# A gun is loaded the first time the pilot draws it, which spares a phone's memory.
func draw(name:String):
 if guns.has(name): return
 var node:Node3D=load("res://gear/%s.glb"%name).instantiate()
 add_child(node)
 node.hide()
 var parts={}
 var metal=skin(name)
 for m in node.find_children("*","MeshInstance3D",true,false):
  dress(m,metal if m.name!="glass" else glass)
  parts[str(m.name)]=m
 if name=="longshot":
  var dull:ShaderMaterial=glass.duplicate()
  dull.set_shader_parameter("mark_on",0.)
  parts.glass.material_override=dull
 if parts.has("shell"): parts.shell.hide()
 guns[name]={"node":node,"parts":parts}

var brass={}
func casing(name:String) -> Mesh:
 if not brass.has(name):
  var f=Kit.Forge.new()
  var size:Array={"rifle":[.0046,.034],"pistol":[.0050,.022],"shotgun":[.0106,.062],"longshot":[.0060,.044]}[name]
  if name=="shotgun":
   f.tint("8d1b14").tube(Vector3(0.,.008,0.),size[0]*.93,size[0]*.90,size[1]-.016,Vector3.ZERO,10)
   f.tint("b88d3e").tube(Vector3(0.,-size[1]*.5+.006,0.),size[0],size[0]*.95,.014,Vector3.ZERO,10)
  else: f.tint("c39a4a").tube(Vector3.ZERO,size[0],size[0]*.86,size[1],Vector3.ZERO,8)
  brass[name]=f.commit()
 return brass[name]

# A point beside the gun, as the eye sees it, in the world. The gun has its own field of view.
func world(p:Vector3) -> Vector3:
 var q=pose*p
 return get_parent().global_transform*Vector3(q.x*lens,q.y*lens,q.z)

func muzzle(name:String) -> Vector3: return world(Firearms.ALL[name].muzzle)

func shot(w):
 var spec=w.spec()
 since=0.
 thrown=false
 burn=.034
 var glow:float=spec.glow
 flare.scale=Vector3.ONE*(.10+.19*glow)*w.random.randf_range(.85,1.2)
 flare.material_override.set_shader_parameter("shape",Vector4(w.random.randf_range(0.,TAU),.35+.65*minf(1.,glow),{"rifle":5.,"pistol":3.,"shotgun":6.,"longshot":4.}[w.gun],w.random.randf()*9.))
 var calm=.45 if w.still else 1.
 push_speed+=Vector3(spec.push.y*w.random.randf_range(.85,1.15),spec.push.z,w.random.randf_range(-.5,.5)*spec.push.y)*calm*lerpf(1.,.62,w.aim)

func eject(w,g):
 thrown=true
 var c=cases[next_case]
 next_case=(next_case+1)%CASES
 c.node.mesh=casing(w.gun)
 c.node.material_override=g.hostiles.kit.paint
 var b:Basis=get_parent().global_basis
 c.node.global_transform=Transform3D(b*Basis(Vector3.RIGHT,PI*.5),world(Firearms.ALL[w.gun].port))
 c.v=b*Vector3(w.random.randf_range(1.3,2.0),w.random.randf_range(.9,1.6),w.random.randf_range(.1,.7))+w.velocity
 c.spin=Vector3(w.random.randf_range(-16.,16.),w.random.randf_range(-9.,9.),w.random.randf_range(-20.,20.))
 c.age=0.
 c.floor=w.feet.y+.008
 c.node.show()

func fall(dt:float):
 for c in cases:
  if c.age>2.2: continue
  c.age+=dt
  if c.age>2.2:
   c.node.hide()
   continue
  c.v.y-=9.8*dt
  c.node.global_position+=c.v*dt
  c.node.rotation+=c.spin*dt
  if c.node.global_position.y<c.floor and c.v.y<0.:
   c.node.global_position.y=c.floor
   c.v*=Vector3(.45,-.28,.45)
   c.spin*=.4

static func bump(t:float,a:float,b:float,c:float,d:float) -> float: return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func view(w,g,dt:float):
 var name:String=w.gun
 var spec:Dictionary=Firearms.ALL[name]
 if shown!=name:
  if shown!="": guns[shown].node.hide()
  shown=name
  draw(name)
  guns[name].node.show()
 since+=dt
 breath+=dt
 var still=0. if w.still else 1.
 var aim=smoothstep(0.,1.,w.aim)
 # The gun trails behind the eye when the pilot turns.
 var turn=Vector2(wrapf(w.yaw-was.x,-PI,PI),w.pitch-was.y)/maxf(dt,.001)
 was=Vector2(w.yaw,w.pitch)
 lag=lag.lerp(turn.limit_length(5.)*still,1.-exp(-dt*8.))
 # Recoil on springs.
 push_speed+=(-push*Vector3(340.,420.,300.)-push_speed*Vector3(25.,30.,24.))*dt
 push+=push_speed*dt
 var pace=Vector2(w.velocity.x,w.velocity.z).length()
 moving=lerpf(moving,clampf(pace/w.WALK,0.,1.5) if w.grounded else 0.,1.-exp(-dt*8.))
 wet=move_toward(wet,clampf(g.weather.intensity*1.3,0.,1.) if not w.swimming else 1.,dt*(.5 if w.swimming else .10))
 runs=move_toward(runs,1. if w.running and pace>w.WALK else 0.,dt*4.5)
 # How far away the gun is: swapped, swimming or just drawn.
 var gone=1. if w.swimming else 0.
 if w.swap>0.: gone=maxf(gone,1.-absf(w.swap-SWAP*.5)/(SWAP*.5))
 low=move_toward(low,gone,dt*(5.5 if w.swap>0. or gone>0. else 3.4))
 var down=smoothstep(0.,1.,low)
 var held=1.-w.reload/spec.reload if w.reload>0. else 0.
 var busy=smoothstep(0.,1.,w.work)     # Tipped to reload.
 # Where the gun is.
 var side=sin(w.stride*PI)
 var beat=absf(cos(w.stride*PI))
 var walk=still*moving*lerpf(1.,.12,aim)
 var at:Vector3=spec.hip[0]
 var tilt:Vector3=spec.hip[1]
 at=at.lerp(Vector3(0.,-spec.sight.y,-spec.relief-spec.sight.z),aim)
 tilt=tilt*(1.-aim)
 var run=smoothstep(0.,1.,runs)*(1.-aim)
 at+=(Vector3(-.045,-.018,.020) if name!="pistol" else Vector3(-.030,-.010,.060))*run
 tilt+=(Vector3(-.16,.66,.20) if name!="pistol" else Vector3(.42,.34,.10))*run
 at+=Vector3(side*lerpf(.0055,.020,run),-beat*lerpf(.0065,.018,run)+.004,0.)*walk
 tilt+=Vector3(beat*.010+run*beat*.05,side*lerpf(.006,.05,run),side*lerpf(-.010,-.06,run))*walk
 at+=Vector3(sin(breath*1.1)*.0006,sin(breath*1.7)*.0011,0.)*still*lerpf(1.,.30,aim)
 at+=Vector3(lag.x*.0075,-lag.y*.0065,0.)*lerpf(1.,.10,aim)
 tilt+=Vector3(-lag.y*.018,lag.x*.024,lag.x*.030)*lerpf(1.,.10,aim)
 # Tip the gun to reach the magazine.
 at+={"rifle":Vector3(-.035,.082,-.050),"pistol":Vector3(-.045,.060,.030),"shotgun":Vector3(-.040,.040,.010),"longshot":Vector3(-.045,.092,-.060)}[name]*busy
 tilt+={"rifle":Vector3(.26,-.10,-.46),"pistol":Vector3(.34,.02,-.42),"shotgun":Vector3(.22,.10,-.66),"longshot":Vector3(.20,-.06,-.44)}[name]*busy
 # Working the action moves the whole gun a little.
 var turned=action(w,name,held)
 at+=Vector3(-.030,.030,-.020)*turned if name=="longshot" else Vector3(0.,-.006,.014)*turned
 tilt+=Vector3(-.03,-.06,.44)*turned if name=="longshot" else Vector3(.035,0.,-.05)*turned
 at+=Vector3(.02,-.34,.06)*down
 tilt+=Vector3(-.75,.20,.30)*down
 at+=Vector3(0.,push.x*.014,push.y*.55)
 tilt+=Vector3(push.x*.55*lerpf(1.,.55,aim),push.z*.10,push.z*.55)
 pose=Transform3D(Basis.from_euler(tilt),at)
 var gun:Dictionary=guns[name]
 gun.node.transform=pose
 flare.visible=burn>0.
 flare.position=pose*(spec.muzzle+Vector3(0.,0.,-.012))
 burn-=dt
 var l:Hold=holds[name].fore
 var r:Hold=holds[name].grip
 var parts:Dictionary=gun.parts
 # What moves on the gun, and the hands that move it.
 var squeeze=1.-clampf(since/.10,0.,1.)
 parts.trigger.position.z=.0032*squeeze
 match name:
  "rifle","pistol":
   var slide=parts.bolt if name=="rifle" else parts.slide
   var back=.046 if name=="rifle" else .036
   var open=1.-clampf(since/.055,0.,1.)
   if w.loaded<=0 and (w.reload<=0. or held<.84): open=1.
   slide.position.z=back*open
   if not thrown: eject(w,g)
   l=fetch(name,parts.mag,held,w.reload>0.,l)
  "longshot":
   var c=clampf(since/(spec.pace*.94),0.,1.)
   if w.reload>0.: c=clampf((held-.65)/.33,0.,1.) if w.dry else 1.
   var lift=bump(c,.16,.24,.66,.74)
   var pull=bump(c,.26,.40,.48,.62)
   var b=Transform3D(Basis(Vector3.BACK,lift*1.02),Vector3(0.,.002,0.))*Transform3D(Basis.IDENTITY,Vector3(0.,-.002,pull*.082))
   parts.bolt.transform=b
   if not thrown and c>.36: eject(w,g)
   var hand=bump(c,.0,.16,.74,.94)
   if hand>0.: r=r.mixed(holds.longshot.bolt.moved(b),hand)
   l=fetch(name,parts.mag,held if not w.dry else clampf(held/.70,0.,1.),w.reload>0.,l)
  "shotgun":
   var c=clampf(since/(spec.pace*.90),0.,1.)
   var rack=bump(c,.22,.42,.50,.72)
   if w.racking>0.: rack=maxf(rack,bump(1.-w.racking/.42,.10,.42,.50,.90))
   parts.pump.position.z=rack*.076
   parts.bolt.position.z=rack*.070
   if not thrown and c>.38: eject(w,g)
   l=l.moved(Transform3D(Basis.IDENTITY,Vector3(0.,0.,rack*.076)))
   l=feed(parts.shell,held,w.reload>0.,busy,l)
 # The trigger finger.
 if squeeze>0. and r==holds[name].grip:
  r=r.mixed(r,0.)
  r.fingers[1]=r.fingers[1]*Quaternion(Vector3.UP,.16*squeeze)
 var sink=Vector3(0.,-.03*down-.012*beat*walk,0.)
 swim=move_toward(swim,1. if w.swimming and w.swap<=0. else 0.,dt*2.4)
 cloth.set_shader_parameter("afloat",1. if swim>.25 else 0.)
 if swim>0.: paddle(w,l.moved(pose),r.moved(pose),sink)
 else:
  left.reach(l.moved(pose),SHOULDER*Vector3(-1.,1.,1.)+sink,ELBOW*Vector3(-1.,1.,1.))
  right.reach(r.moved(pose),SHOULDER+sink,ELBOW)
 watch(g)
 lens=lerpf(tan(deg_to_rad(g.cam.fov)*.5)/tan(deg_to_rad(lerpf(54.,spec.lens,aim))*.5),1.,smoothstep(0.,.25,swim))
 RenderingServer.global_shader_parameter_set("pilot_view",Vector4(lens,wet,clampf(g.sky.day,0.,1.),clampf(1.-since/.055,0.,1.)*minf(1.,spec.glow)))

# Both arms swim. They lie in the water whichever way the head turns, up to a point.
func paddle(w,l:Hold,r:Hold,sink:Vector3):
 var level=Transform3D(Basis(Vector3.BACK,-w.roll())*Basis(Vector3.RIGHT,-clampf(w.pitch,-.42,.55)),Vector3(0.,-w.ride(),0.))
 var take=smoothstep(0.,1.,swim)
 for side in [-1.,1.]:
  # The arms of the crawl take turns.
  var fast:Array=Strokes.moment(Strokes.CRAWL,w.stroke+(.5 if side<0. else 0.))
  var slow:Array=Strokes.moment(Strokes.BREAST,w.stroke)
  var calm:Array=Strokes.moment(Strokes.TREAD,breath*.42)
  var m:Array=Strokes.blend(Strokes.blend(slow,fast,smoothstep(0.,1.,w.crawl)),calm,smoothstep(0.,1.,w.tread))
  var open:Hold=flat[1 if side>0. else 0]
  var easy=rest_r if side>0. else rest_l
  var h=Hold.new()
  h.at=Strokes.hand(m,side)
  for i in 15: h.fingers.append(open.fingers[i].slerp(easy.fingers[i],clampf(m[3]*2.,0.,1.)))
  h=(r if side>0. else l).mixed(h.moved(level),take)
  var high:float=smoothstep(.55,.66,fposmod(w.stroke+(.5 if side<0. else 0.),1.))*w.crawl*(1.-w.tread)     # The elbow leads over the water.
  var out=ELBOW.lerp(Vector3(.9,.55,.35),high)
  (right if side>0. else left).reach(h,level*((SHOULDER+Vector3(0.,-.03,.03))*Vector3(side,1.,1.))+sink,level.basis*(out*Vector3(side,1.,1.)))

# How far the bolt or the pump has the gun tipped, 0 to 1.
func action(w,name:String,held:float) -> float:
 var pace:float=Firearms.ALL[name].pace
 if name=="longshot":
  if w.reload>0.: return bump(clampf((held-.63)/.37,0.,1.),.0,.18,.76,1.) if w.dry else 0.
  return bump(clampf(since/(pace*.94),0.,1.),.04,.22,.72,.98)*(1.-w.aim*.4)
 if name=="shotgun":
  if w.racking>0.: return bump(1.-w.racking/.42,.05,.35,.50,.95)
  return bump(clampf(since/(pace*.90),0.,1.),.16,.40,.52,.80)
 return 0.

# The left hand changes the magazine: out, down to the belt, and back with a full one.
func fetch(name:String,mag:Node3D,t:float,on:bool,fore:Hold) -> Hold:
 if not on:
  mag.position=Vector3.ZERO
  mag.rotation=Vector3.ZERO
  mag.show()
  return fore
 var out=Vector3(0.,-.16,.0) if name!="pistol" else Vector3(0.,-.15,.035)
 var gap=bump(t,.17,.43,.47,.72)              # 0 in the gun, 1 at the belt.
 var free=smoothstep(0.,.55,gap)
 var away=smoothstep(.30,1.,gap)
 var m=Transform3D(Basis.from_euler(Vector3(.5,.3,.5)*away),out*free+BELT*away)
 # Seat it with a push.
 m.origin.y+=.006*bump(t,.70,.73,.73,.78)
 mag.transform=m
 var hand:Hold=holds[name].mag.moved(m)
 var go=smoothstep(.02,.16,t)*(1.-smoothstep(.78,.95,t))
 var mid=fore.mixed(hand,go)
 # On the way the hand swings wide of the gun and opens.
 var wide=sin(PI*go) if go<1. else 0.
 mid.at.origin+=Vector3(-.035,-.030,.0)*wide
 if wide>0.: for i in 15: mid.fingers[i]=mid.fingers[i].slerp(rest_l.fingers[i],wide*.7)
 return mid

# One shell at a time from the belt, pushed up into the tube.
func feed(shell:Node3D,t:float,on:bool,busy:float,fore:Hold) -> Hold:
 shell.visible=on and t<.72
 if not on and busy<=0.: return fore
 var port=Transform3D(Basis.from_euler(Vector3(.22,0.,0.)),Vector3(0.,-.064,-.030))
 var belt=Transform3D(Basis.from_euler(Vector3(.9,.5,.3)),Vector3(0.,-.064,0.)+BELT*.72)
 var near=smoothstep(.0,.42,t)*(1.-smoothstep(.72,1.,t))
 var m=belt.interpolate_with(port,near)
 m.origin+=Vector3(0.,.022,-.055)*bump(t,.44,.66,.72,.86)
 shell.transform=m
 return fore.mixed(holds.shotgun.shell.moved(m),busy)

func watch(g):
 var turned:Transform3D=left.bones.get_bone_global_pose(2)*wrist_rest.affine_inverse()
 var hour:float=g.sky.hour
 for i in 2:
  var angle=TAU*(fmod(hour,12.)/12. if i==0 else fmod(hour,1.))
  clock[i].transform=turned*Transform3D(Basis(Vector3.BACK,angle),clock[2])
