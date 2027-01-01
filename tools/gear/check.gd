extends SceneTree
# The pilot's arms and the four guns: models, hands on the guns, wrists that bend like wrists, rounds,
# reloads, changing guns, the telescope and what each gun does to a soldier and a tank.
# godot --headless --fixed-fps 60 -s tools/gear/check.gd
const Firearms=preload("res://firearms.gd")
const Holds=preload("res://holds.gd")
const STEP=1./60.
var g
var w
var h

func _initialize(): call_deferred("run")

func key(code:int):
 for down in [true,false]:
  var e=InputEventKey.new()
  e.keycode=code
  e.physical_keycode=code
  e.pressed=down
  g._input(e)

func tap(at:Vector2,index=3):
 for down in [true,false]:
  var e=InputEventScreenTouch.new()
  e.index=index
  e.position=at
  e.pressed=down
  g._input(e)

func step(n=1):
 for i in n:
  w.cooldown-=STEP
  w.aim=move_toward(w.aim,1. if w.aiming and w.reload<=0. and w.swap<=0. else 0.,STEP*6.)
  w.handling(g,STEP)
  w.shoot(g,STEP)
  w.view(g,STEP)

func take(name:String):
 w.firing=false
 w.aiming=false
 w.cooldown=0.
 w.reload=0.
 w.switch_to(g,name)
 for i in 90:
  step()
  if w.swap<=0. and h.low<=0.: break
 assert(w.gun==name and h.shown==name and h.guns[name].node.visible,name)
 w.loaded=w.full()
 w.spread=0.

func models():
 var count=0
 for name in Firearms.ORDER:
  h.draw(name)
  var parts:Dictionary=h.guns[name].parts
  for key in {"rifle":["body","bolt","trigger","mag","glass"],"pistol":["body","slide","trigger","mag"],"shotgun":["body","bolt","pump","trigger","shell"],"longshot":["body","bolt","trigger","mag","glass"]}[name]: assert(parts.has(key),name+" "+key)
  for m in parts.values():
   # Not in the water's mirror, no shadow of its own, and painted.
   assert(m.layers==h.GEAR and not (g.reflected.cull_mask&h.GEAR) and m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and m.material_override is ShaderMaterial)
   for s in m.mesh.get_surface_count(): count+=m.mesh.surface_get_array_index_len(s)/3
  for map in ["paint","relief","surface"]: assert(h.guns[name].parts.body.material_override.get_shader_parameter(map) is Texture2D)
  for what in Holds.ALL[name]:
   assert(Holds.ALL[name][what].size()==67,name+" "+what)
   for i in 16:
    var r=Holds.ALL[name][what]
    assert(absf(Quaternion(r[3+i*4],r[4+i*4],r[5+i*4],r[6+i*4]).length()-1.)<.002)
 for arm in [h.left,h.right]: assert(arm.bones.get_bone_count()==19)
 assert(count>40000 and count<80000,str(count))
 print("PASS models: two arms and four guns, %d triangles in the guns"%count)

# Bend at the wrist and twist of the forearm, in degrees.
func wrist(arm) -> Array:
 var b:Skeleton3D=arm.bones
 var hand:Transform3D=b.get_bone_global_pose(3)
 var fore:Vector3=b.get_bone_global_pose(1).origin.direction_to(hand.origin)
 return [rad_to_deg(fore.angle_to(hand.basis.x)),rad_to_deg(b.get_bone_pose_rotation(2).get_angle())]

func hands():
 var worst=[0.,0.]
 var leap=[0.,0.]
 w.velocity=Vector3.ZERO
 for name in Firearms.ORDER:
  take(name)
  # Hands on the gun, to the millimetre.
  for aim in [0.,1.]:
   w.aim=aim
   w.view(g,STEP)
   for spec in [[h.left,"fore"],[h.right,"grip"]]:
    var at:Vector3=spec[0].bones.get_bone_global_pose(3).origin
    assert(at.distance_to(h.pose*h.holds[name][spec[1]].at.origin)<.001,name)
    assert(absf(spec[0].bones.get_bone_global_pose(1).origin.distance_to(at)-spec[0].lower)<.002)
  w.aim=0.
  # A reload from empty, a shot, running: no wrist bends or wrings further than a real one, and nothing jumps.
  for act in ["reload","shot","run"]:
   w.running=act=="run"
   w.velocity=Vector3(0.,0.,-6.4) if w.running else Vector3.ZERO
   if act=="reload":
    w.loaded=0
    w.cooldown=0.
    w.start_reload(g)
    assert(w.reload>0. and w.dry)
   if act=="shot":
    w.cooldown=0.
    w.firing=true
   var old=[]
   for i in 420 if act=="reload" else 100:
    if act=="run": w.stride+=6.4*STEP*.55
    step()
    w.firing=false
    var now=[]
    for arm in [h.left,h.right]:
     var bend=wrist(arm)
     for k in 2: worst[k]=maxf(worst[k],bend[k])
     now.append(arm.bones.get_bone_global_pose(3).origin)
     now.append(arm.bones.get_bone_global_pose(1).origin)
    if old.size(): for k in 4: leap[k%2]=maxf(leap[k%2],now[k].distance_to(old[k]))
    old=now
   if act=="reload": assert(w.loaded==w.full() and w.reload==0.,"%s %d"%[name,w.loaded])
  w.running=false
  w.velocity=Vector3.ZERO
 assert(worst[0]<46. and worst[1]<46.,str(worst))
 assert(leap[0]<.085 and leap[1]<.12,"A hand moved %.3f m in one frame, an elbow %.3f"%leap)
 print("PASS hands stay on the guns. Wrists bend %.0f degrees and twist %.0f at most, largest step %.3f m"%[worst[0],worst[1],leap[0]])

func rounds():
 var told=[]
 for name in Firearms.ORDER:
  take(name)
  var spec:Dictionary=Firearms.ALL[name]
  w.firing=true
  var shots=0
  var clock=0.
  while w.loaded>0 and clock<12.:
   var before:int=w.loaded
   step()
   shots+=before-w.loaded
   clock+=STEP
  assert(shots==spec.rounds and absf(clock-spec.pace*(shots-1))<.1+.15*spec.pace*shots,"%s %d in %.2f"%[name,shots,clock])
  # An empty gun reloads by itself. The shotgun takes one shell at a time.
  var wait=0.
  while (w.reload>0. or w.loaded<w.full()) and wait<8.:
   w.firing=false
   step()
   wait+=STEP
  assert(w.loaded==w.full(),name)
  told.append("%s %.1f s and %.1f s"%[name,clock,wait])
 # Loading stops for a shot.
 take("shotgun")
 w.loaded=0
 w.start_reload(g)
 for i in 84: step()
 assert(w.loaded==2 and w.reload>0.,str(w.loaded))
 w.firing=true
 for i in 30: step()
 w.firing=false
 assert(w.reload==0. and w.loaded==1,str(w.loaded))
 print("PASS rounds and reloads, time to empty and to fill: ",", ".join(told))

func changing():
 take("rifle")
 w.loaded=11
 key(KEY_3)
 assert(w.swap>0. and w.coming=="shotgun")
 # No shot leaves while the guns change hands.
 w.firing=true
 w.cooldown=0.
 var left:int=w.loaded
 for i in 12: step()
 assert(w.loaded==left and w.gun=="rifle")
 w.firing=false
 for i in 60: step()
 assert(w.gun=="shotgun" and h.guns.shotgun.node.visible and not h.guns.rifle.node.visible)
 key(KEY_1)
 for i in 60: step()
 assert(w.gun=="rifle" and w.loaded==11)
 key(KEY_Q)
 for i in 60: step()
 assert(w.gun=="pistol")
 var e=InputEventJoypadButton.new()
 e.button_index=JOY_BUTTON_LEFT_SHOULDER
 e.pressed=true
 g._input(e)
 for i in 60: step()
 assert(w.gun=="shotgun")
 # Tapping the picture of the gun. It keeps clear of every other button.
 g.pad=-1
 var spot:Vector2=w.rack(g)
 for role in [g.TouchRole.GUN,g.TouchRole.ROCKET,g.TouchRole.DEFENSE]: assert(spot.distance_to(g.weapon_center(role))>98.)
 assert(not w.button(g).grow(4.).has_point(spot+Vector2(44.,0.)) and not w.button(g).grow(2.).has_point(spot+Vector2(40.,-18.)))
 tap(spot)
 assert(w.coming=="longshot" and w.swap>0.)
 for i in 60: step()
 tap(spot)
 for i in 60: step()
 assert(w.gun=="rifle" and w.loaded==11)
 # A reload that is cut short by a change starts again later.
 w.start_reload(g)
 for i in 20: step()
 key(KEY_2)
 for i in 60: step()
 key(KEY_1)
 for i in 60: step()
 assert(w.loaded==11 and w.reload==0.)
 print("PASS changing guns by key, pad and touch, each with its own rounds")

func telescope():
 take("longshot")
 w.aiming=true
 for i in 60: step()
 assert(w.scoped() and not h.visible and absf(w.zoom()-15.)<.1)
 var old:Vector2=Vector2(w.yaw,w.pitch)
 w.still=false
 for i in 30: step()
 assert(Vector2(w.yaw,w.pitch).distance_to(old)>.00001 and Vector2(w.yaw,w.pitch).distance_to(old)<.01)
 w.aiming=false
 for i in 60: step()
 assert(not w.scoped() and h.visible and absf(w.zoom()-66.)<.1)
 print("PASS telescope: 15 degrees of view, breathing, and back to the hip")

# Glass that bends and catches the sun, and the focus of the eye, by quality level.
func glass():
 var o=g.optics
 var p=g.preferences
 var read=func(id): return o.paint.get_shader_parameter(id)
 var aimed=func(name):
  take(name)
  w.aiming=true
  for i in 40: step()
  o.view(g,STEP)
 for level in 3:
  p.put(g,"focus",level)
  aimed.call("longshot")
  assert(w.scoped() and o.visible==(level>0),str(level))
  if level>0: assert(read.call("scope")==1. and read.call("taps")==[10,16][level-1])
  for name in ["rifle","pistol","shotgun"]:
   aimed.call(name)
   assert(o.visible==(level>1),name)
   if level>1: assert(read.call("focus")>.95 and read.call("scope")==0. and (read.call("glass")>.15)==(name=="rifle"),name)
 w.aiming=false
 for i in 40: step()
 o.view(g,STEP)
 assert(not o.visible)
 # Toward the sun the glass glares. Away from it, and at night, it does not.
 aimed.call("longshot")
 var lit=[]
 for look in [[18.5,0.],[18.5,PI],[23.,0.]]:
  g.sky.reset(look[0],"clear")
  g.sky.advance(g,.0001)
  var to:Vector3=g.sky.heading(18.5)
  w.feet=Vector3(w.feet.x,g.height(w.feet.x,w.feet.z)+60.,w.feet.z)
  w.place()
  w.yaw=atan2(-to.x,-to.z)+look[1]
  w.pitch=asin(to.y)-.06
  g.update_camera(.1)
  for i in 10: g.radiance.advance(g,.1)
  o.due=0.
  for i in 60: o.view(g,STEP)
  lit.append(read.call("sun").z)
 assert(lit[0]>.3 and lit[1]<.01 and lit[2]<.05,str(lit))
 # A shot throws the eye off the middle, and it comes back.
 h.push=Vector3(.05,.04,0.)
 o.view(g,STEP)
 o.view(g,STEP)
 assert(o.eye.length()>.0)
 h.push=Vector3.ZERO
 for i in 120: o.view(g,STEP)
 assert(o.eye.length()<.02,str(o.eye))
 g.sky.reset(10.,"clear")
 w.aiming=false
 p.put(g,"focus",2)
 print("PASS scope glass and focus follow the setting, and the sun glares at %.2f of full"%lit[0])

func enemy(kind:String,at:Vector3):
 var u=g.hostiles.recruit(g,g.hostiles.sites[5],kind,"",at)
 u.node.position.y=at.y
 return u

func clear(u):
 for ride in g.rides.rides.filter(func(x): return x.loose): g.rides.scrap(g,ride)
 if is_instance_valid(u.node): u.node.queue_free()
 g.hostiles.sites[5].units.erase(u)

# Rounds to stop one of each, straight ahead on open ground.
func power():
 var z=g.world_zones
 z.liberated.erase(5)
 g.hostiles.reset()
 w.feet=z.POSITIONS[5]+Vector3(0.,8.,0.)
 w.place()
 g.hostiles.advance(g,STEP)
 for u in g.hostiles.sites[5].units: u.node.queue_free()
 g.hostiles.sites[5].units.clear()
 var spot=Vector3.ZERO
 for i in 900:
  var q:Vector3=z.POSITIONS[5]+Vector3(randf_range(-60.,60.),8.,randf_range(-60.,60.))
  q.y=g.height(q.x,q.z)
  var far=q+Vector3(0.,0.,-14.)
  if q.y<.5 or absf(g.height(far.x,far.z)-q.y)>.6: continue
  spot=q
  if g.impacts.solids.cast(q+Vector3.UP,far+Vector3.UP)==1. and w.reach_ground(g,q+Vector3.UP*1.3,far+Vector3.UP*.5)==1. and w.room(g,q): break
 var table={}
 for name in Firearms.ORDER:
  take(name)
  table[name]=[]
  for kind in ["rifleman","technical"]:
   var u=enemy(kind,Vector3(spot.x,g.height(spot.x,spot.z-9.),spot.z-9.))
   w.feet=spot
   w.place()
   w.yaw=0.
   var n=0
   while u.hp>0 and n<300:
    var aim_at:Vector3=u.node.position+Vector3.UP*(.75 if u.spec.has("foot") else u.aim)
    w.pitch=atan2(aim_at.y-w.eye(w.position).y,9.)
    w.aim=1.
    w.spread=0.
    g.rotation=Vector3.ZERO
    var found=w.pick(g)
    assert(found!=null and found.foe==u,name+" "+kind)
    g.townsfolk.heard.clear()
    w.fire(g,w.gaze(),found)
    assert(not g.townsfolk.heard.is_empty())
    n+=1
   table[name].append(n)
   clear(u)
 assert(table.longshot[0]==1 and table.shotgun[0]<=table.rifle[0] and table.pistol[0]<=table.rifle[0]+1,str(table))
 assert(table.longshot[1]<table.rifle[1] and table.pistol[1]>table.rifle[1],str(table))
 # Only the long rifle reaches far, and the pistol is hardly heard.
 assert(Firearms.ALL.longshot.range>Firearms.ALL.rifle.range*3.)
 assert(Firearms.ALL.pistol.hear[0]<Firearms.ALL.rifle.hear[0]*.35 and Firearms.ALL.shotgun.hear[0]>Firearms.ALL.rifle.hear[0])
 print("PASS rounds for a rifleman and a gun truck: ",table)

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
 w=g.walker
 h=w.hands
 for rank in g.hostiles.layouts: g.world_zones.liberated[rank]=true
 w.feet=g.HOME+Vector3(6.,1.,6.)
 w.begin(g,0.)
 w.place()
 assert(w.active and w.gun=="rifle" and w.loaded==30)
 models()
 hands()
 rounds()
 changing()
 telescope()
 glass()
 power()
 g.queue_free()
 await process_frame
 quit()
