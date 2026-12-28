extends Node3D

const HOME = Vector3(0,0,22)
const SITES = [Vector3(-21,0,-11),Vector3(19,0,-26),Vector3(28,0,10)]
const GOLD = Color("ffbc59")
const BLUE = Color("75f9ed")
const RED = Color("ff6549")
const WEAR = preload("res://wear.png")
const RELIEF = preload("res://relief.png")
var craft = Node3D.new()
var rotor = Node3D.new()
var tail = Node3D.new()
var cam = Camera3D.new()
var reflected = Camera3D.new()
var mirror = SubViewport.new()
var hud = Control.new()
var noise = FastNoiseLite.new()
var surfaces = {}
var guns = []
var survivors = []
var shots = []
var speed = Vector3.ZERO
var fuel = 100.
var hp = 100.
var rockets = 8
var stage = 0
var winch = 0.
var timer = 0.
var cooldown = 0.
var reload_time = 0.
var state = "TIDEHAWK"
var fingers = {}
var stick = Vector2.ZERO
var gun_sound = AudioStreamPlayer.new()
var blast = AudioStreamPlayer.new()
var engine = AudioStreamPlayer.new()
var hit = 0.
var pad = -1

func material(code,light=false):
 var key = str(code)+str(light)
 if surfaces.has(key): return surfaces[key]
 var m = StandardMaterial3D.new()
 m.albedo_color = Color(code)
 m.roughness = .85
 m.metallic = .32
 m.roughness_texture = WEAR
 m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
 m.ao_enabled = true
 m.ao_texture = WEAR
 m.normal_enabled = true
 m.normal_texture = RELIEF
 m.normal_scale = .22
 m.rim_enabled = true
 m.rim = .29
 if light:
  m.emission_enabled = true
  m.emission = Color(code)
  m.emission_energy_multiplier = 4.
 if code=="183544":
  m.metallic=.78
  m.roughness=.16
  m.normal_scale=.025
 if code=="678339":
  surfaces[key]=shader(preload("res://foliage.gdshader"))
  return surfaces[key]
 surfaces[key]=m
 return m

func part(parent,p,s,c,type=0,glow=false):
 var node=MeshInstance3D.new()
 var mesh
 if type==1:
  mesh=SphereMesh.new()
  mesh.radial_segments=16
  mesh.rings=8
 elif type==2:
  mesh=CylinderMesh.new()
  mesh.height=1.
  mesh.top_radius=.5
  mesh.bottom_radius=.5
  mesh.radial_segments=16
 else: mesh=BoxMesh.new()
 node.mesh=mesh
 node.material_override=material(c,glow)
 parent.add_child(node)
 node.position=p
 node.scale=s
 return node

func shader(resource):
 var m=ShaderMaterial.new()
 m.shader=resource
 m.set_shader_parameter("wear",WEAR)
 m.set_shader_parameter("relief",RELIEF)
 return m

func height(x,z):
 var h=-2.4
 for center in SITES+[HOME]:
  var d=Vector2(x-center.x,z-center.z).length()
  h=max(h,1.22-smoothstep(4.,16.,d)*3.6)
 var n=noise.get_noise_2d(x,z)
 return h+n*(.14 if h>1.19 else 1.2)+.12*noise.get_noise_2d(x*7,z*7)

func terrain():
 noise.frequency=.105
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var side=201
 for j in side:
  for i in side:
   var x=(i-100)*.8
   var z=(j-100)*.8
   var y=height(x,z)
   var shade=clampf(1.-(height(x+1,z)+height(x-1,z)+height(x,z+1)+height(x,z-1)-4*y)*.23,.42,1.)
   st.set_color(Color(shade,shade,shade))
   st.set_uv(Vector2(x,z))
   st.add_vertex(Vector3(x,y,z))
   if i and j:
    var k=j*side+i
    for idx in [k-side-1,k-side,k,k-side-1,k,k-1]: st.add_index(idx)
 st.generate_normals()
 st.generate_tangents()
 var land=MeshInstance3D.new()
 land.mesh=st.commit()
 land.material_override=shader(preload("res://land.gdshader"))
 add_child(land)
 for center in SITES+[HOME]:
  for i in 30:
   var p=center+Vector3.RIGHT.rotated(Vector3.UP,randf()*TAU)*randf_range(4.7,11.)
   p.y=height(p.x,p.z)
   var r=randf_range(.38,1.48)
   var rock=part(self,p,Vector3(r,r*.79,r*1.5),"625c50",1)
   rock.rotation=Vector3(randf(),randf()*6,randf())
   if i<6 and p.y>.24:
    part(self,p+Vector3.UP*1.45,Vector3(.19,3,.19),"78583c",2)
    for a in 8:
     var v=Vector3.RIGHT.rotated(Vector3.UP,a*PI/4.)
     var leaf=part(self,p+Vector3.UP*3+v*.82,Vector3(2.3,.13,.55),"678339",1)
     leaf.rotation=Vector3(0,a*PI/4.,randf_range(-.56,.16))
  var base=center+Vector3.UP*1.28
  part(self,base,Vector3(6,.25,6),"404644",2)
  for a in 24:
   var theta=a*TAU/24
   part(self,base+Vector3.UP*.14+Vector3.RIGHT.rotated(Vector3.UP,theta)*2.45,Vector3(.13,.03,.55),"ffc453").rotation.y=theta
  for i in [-1,1]:
   part(self,base+Vector3(i*.69,.15,0),Vector3(.32,.04,2.48),"eee4c9")
  part(self,base+Vector3(0,.15,0),Vector3(1.5,.04,.32),"eee4c9")
  if center!=HOME:
   var group=Node3D.new()
   add_child(group)
   group.position=base
   survivors.append(group)
   for i in [-1,1]:
    part(group,Vector3(i*.55,.68,0),Vector3(.38,1,.32),"ff782d")
    part(group,Vector3(i*.55,1.31,0),Vector3.ONE*.36,"ffcb62",1,true)
   for i in [-1,1]:
    var gun=Node3D.new()
    add_child(gun)
    gun.position=center+Vector3(4*i,1.45,-1)
    guns.append({"node":gun,"hp":6,"delay":randf()})
    part(gun,Vector3.ZERO,Vector3(2,.72,2),"312e29",2)
    part(gun,Vector3.UP*.64,Vector3(1.35,.88,1.65),"904532")
    part(gun,Vector3(0,.89,-1.12),Vector3(.21,.22,2),"302c29").rotation.x=.31
    part(gun,Vector3(0,1.2,0),Vector3.ONE*.25,"ff3515",1,true)
  for i in 3:
   var q=center+Vector3(-3+i*2,1.56,4)
   part(self,q,Vector3(1.8,1.45,3.4),["865038","576264","9e8768"][i])
   for j in 9:
    part(self,q+Vector3(0,.75,j*.36-1.44),Vector3(1.76,.055,.07),"564e42")

func aircraft():
 add_child(craft)
 craft.position=HOME+Vector3.UP*5
 craft.rotation.y=.55
 var olive="515b4e"
 var steel="222728"
 part(craft,Vector3.ZERO,Vector3(1.67,1.53,4.24),olive,1)
 part(craft,Vector3(0,.18,-1.14),Vector3(1.54,1.29,2.4),"183544",1)
 part(craft,Vector3(0,-.31,-1.26),Vector3(1.52,.68,2.27),olive,1)
 part(craft,Vector3(0,.4,-1.32),Vector3(.07,.92,2.13),steel,1)
 part(craft,Vector3(0,.12,3.08),Vector3(.36,.47,4.44),olive).rotation.x=-.09
 part(craft,Vector3(0,.65,5.04),Vector3(.16,1.69,.64),olive).rotation.x=.37
 part(craft,Vector3(0,.32,4.13),Vector3(2.24,.11,.47),olive)
 part(craft,Vector3(0,1.46,5.35),Vector3(.16,.16,.23),"ff2816",1,true)
 part(craft,Vector3(0,.84,0),Vector3(.19,.78,.19),steel,2)
 part(craft,Vector3(0,-.61,-2.14),Vector3(.15,.15,1.42),steel)
 for i in [-1,1]:
  part(craft,Vector3(i*.58,.56,.53),Vector3(.62,.61,2.33),olive,1)
  part(craft,Vector3(i*.58,.57,1.49),Vector3(.42,.45,.7),steel,2).rotation.x=PI/2
  part(craft,Vector3(i*1.25,-.1,.1),Vector3(2,.15,.84),olive)
  part(craft,Vector3(i*1.86,-.31,0),Vector3(.47,1.71,.47),steel,2).rotation.x=PI/2
  part(craft,Vector3(i*2.18,0,0),Vector3(.13,.12,.18),"ff3018" if i<0 else "31ffb6",1,true)
  part(craft,Vector3(i*.77,-.14,-.62),Vector3(.09,.66,1.01),"183544")
  part(craft,Vector3(i*.71,-.75,.01),Vector3(.13,.13,2.96),steel)
  for z in [-.8,.78]:
   part(craft,Vector3(i*.61,-.51,z),Vector3(.1,.62,.11),steel).rotation.z=-i*.42
 craft.add_child(rotor)
 rotor.position.y=1.23
 craft.add_child(tail)
 tail.position=Vector3(.21,.89,5.12)
 for j in 4:
  var a=j*PI/2
  var v=Vector3.RIGHT.rotated(Vector3.UP,a)
  part(rotor,v*2.27,Vector3(4.51,.045,.17),steel).rotation.y=a
  part(rotor,v*4.46,Vector3(.24,.05,.18),"ffba41").rotation.y=a
  part(tail,Vector3.ZERO,Vector3(.06,.09,1.48),steel).rotation.x=a

func lighting():
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("79afbf")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d5edff")
 env.ambient_light_energy=.43
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.glow_enabled=true
 env.glow_intensity=1.12
 env.glow_bloom=.012
 world.environment=env
 add_child(world)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-37,-46,0)
 sun.light_energy=1.68
 sun.light_color=Color("ffe1af")
 sun.shadow_enabled=true
 sun.shadow_blur=1.65
 sun.directional_shadow_max_distance=90
 add_child(sun)
 add_child(cam)
 cam.current=true
 cam.fov=36
 cam.far=140
 mirror.size=Vector2i(get_viewport().get_visible_rect().size/3.)
 add_child(mirror)
 mirror.add_child(reflected)
 reflected.fov=cam.fov
 reflected.cull_mask=1
 reflected.far=140
 var sea=MeshInstance3D.new()
 sea.mesh=PlaneMesh.new()
 sea.scale=Vector3(84,1,84)
 sea.layers=2
 sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 sea.material_override=shader(preload("res://tide.gdshader"))
 sea.material_override.set_shader_parameter("mirror",mirror.get_texture())
 add_child(sea)
 var fog=MeshInstance3D.new()
 fog.mesh=QuadMesh.new()
 fog.mesh.size=Vector2(2,2)
 fog.layers=2
 fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 fog.extra_cull_margin=200
 fog.material_override=shader(preload("res://mist.gdshader"))
 fog.material_override.render_priority=5
 cam.add_child(fog)
 fog.position.z=-1

func _ready():
 seed(92)
 lighting()
 terrain()
 aircraft()
 for s in [gun_sound,blast,engine]: add_child(s)
 gun_sound.stream=preload("res://gun.wav")
 blast.stream=preload("res://blast.wav")
 engine.stream=preload("res://rotor.wav")
 engine.volume_db=-17
 gun_sound.volume_db=-8
 engine.play()
 add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud.draw.connect(display)
 if OS.has_feature("editor") and "--capture" in OS.get_cmdline_user_args():
  state=""
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../view.png"))
  get_tree().quit()

func _notification(what):
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  fingers.clear()
  if state=="": state="PAUSED"

func _input(e):
 if e is InputEventJoypadMotion or e is InputEventJoypadButton: pad=e.device
 var tap=e is InputEventScreenTouch and e.pressed
 var confirm=(e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A,JOY_BUTTON_START]) or (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_ESCAPE])
 if state!="":
  if tap or confirm:
   if state in ["TIDEHAWK","PAUSED"]: state=""
   else: get_tree().reload_current_scene()
  return
 if (tap and e.position.y<90 and e.position.x>hud.size.x-98) or (confirm and not (e is InputEventJoypadButton and e.button_index==JOY_BUTTON_A)):
  state="PAUSED"
  fingers.clear()
 elif e is InputEventScreenTouch:
  if tap: fingers[e.index]=e.position
  else: fingers.erase(e.index)
 elif e is InputEventScreenDrag and fingers.has(e.index): fingers[e.index]=e.position

func down(button):
 return pad>=0 and Input.is_joy_button_pressed(pad,button)

func goal():
 return HOME if stage==3 else SITES[stage]

func fire(from,to,color,width):
 var line=part(self,(from+to)/2,Vector3(width,width,from.distance_to(to)),color,0,true)
 line.look_at(to,Vector3.FORWARD if abs((to-from).normalized().y)>.99 else Vector3.UP)
 get_tree().create_timer(.075).timeout.connect(line.queue_free)

func controls(dt):
 var cannon=down(JOY_BUTTON_A) or down(JOY_BUTTON_RIGHT_SHOULDER) or Input.is_key_pressed(KEY_SPACE)
 var missile=down(JOY_BUTTON_B) or down(JOY_BUTTON_LEFT_SHOULDER) or Input.is_key_pressed(KEY_R)
 stick=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 if pad>=0:
  var v=Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
  if v.length()>.17: stick=v.limit_length()
  cannon=cannon or Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)>.4
 for p in fingers.values():
  if p.x<hud.size.x*.48: stick=((p-Vector2(157,hud.size.y-143))/88.).limit_length()
  elif p.distance_to(hud.size-Vector2(272,106))<77: missile=true
  elif p.distance_to(hud.size-Vector2(113,157))<105: cannon=true
 var dir=Vector3(stick.x,0,stick.y)
 speed=speed.move_toward(dir*12.,dt*24.)
 craft.position+=speed*dt
 craft.position.x=clamp(craft.position.x,-41,41)
 craft.position.z=clamp(craft.position.z,-40,36)
 craft.position.y=5.+sin(timer*2.8)*.16
 var target=null
 var distance=18.
 for g in guns:
  if g.hp<=0: continue
  var d=craft.position.distance_to(g.node.position)
  if d<distance:
   target=g
   distance=d
 if target!=null and (cannon or missile):
  dir=target.node.position-craft.position
  var heavy=missile and rockets>0 and reload_time<=0
  if heavy or (cannon and cooldown<=0):
   if heavy:
    rockets-=1
    reload_time=.65
   cooldown=.13
   gun_sound.play()
   fire(craft.position,target.node.position+Vector3.UP*.7,"ff8a25" if heavy else "ffe6a2",.18 if heavy else .045)
   target.hp-=6 if heavy else 1
   if target.hp<=0:
    blast.play()
    var flash=part(self,target.node.position,Vector3.ONE*.35,"ff6014",1,true)
    var tw=create_tween()
    tw.tween_property(flash,"scale",Vector3.ONE*3,.14)
    tw.tween_property(flash,"scale",Vector3.ONE*.01,.32)
    tw.tween_callback(flash.queue_free)
    target.node.visible=false
    part(self,target.node.position,Vector3(2,.38,2),"211e19",2)
 if dir.length()>.08: craft.rotation.y=lerp_angle(craft.rotation.y,atan2(-dir.x,-dir.z),min(1.,dt*7))
 var local= speed.rotated(Vector3.UP,-craft.rotation.y)
 craft.rotation.x=local.z*.014
 craft.rotation.z=-local.x*.021

func combat(dt):
 for g in guns:
  if g.hp<=0: continue
  var diff=craft.position-g.node.position
  g.node.rotation.y=atan2(-diff.x,-diff.z)
  g.delay-=dt
  if diff.length()<20 and g.delay<=0:
   g.delay=randf_range(1.15,1.82)
   var b=part(self,g.node.position+Vector3.UP,Vector3.ONE*.32,"ff3111",1,true)
   shots.append([b,(craft.position+speed*.19-b.position).normalized()*13.,2.])
 for shot in shots.duplicate():
  shot[0].position+=shot[1]*dt
  shot[2]-=dt
  if shot[0].position.distance_to(craft.position)<1.45:
   hit=.32
   hp-=8
   shot[2]=0
  if shot[2]<=0:
   shot[0].queue_free()
   shots.erase(shot)

func near(p):
 return Vector2(craft.position.x-p.x,craft.position.z-p.z).length()<3.35

func clear_zone():
 if stage==3: return true
 return guns[2*stage].hp<=0 and guns[2*stage+1].hp<=0

func mission(dt):
 fuel-=dt*(.35+speed.length()*.032)
 if near(HOME):
  fuel=min(100.,fuel+dt*28.)
  hp=min(100.,hp+dt*22.)
  rockets=8
 if hp<=0 or fuel<=0:
  state="AIRCRAFT LOST"
  return
 if near(goal()) and clear_zone() and speed.length()<3:
  winch+=dt
  if winch>=1.65:
   if stage==3: state="CREW RECOVERED"
   else:
    survivors[stage].visible=false
    stage+=1
    winch=0.
 else: winch=0.

func _process(dt):
 dt=min(dt,.066)
 if state=="":
  timer+=dt
  cooldown-=dt
  hit=max(0.,hit-dt)
  reload_time-=dt
  controls(dt)
  combat(dt)
  mission(dt)
 engine.pitch_scale=.88+speed.length()*.023
 rotor.rotation.y+=dt*24
 tail.rotation.x+=dt*32
 var focus=craft.position+speed*.29-Vector3.UP*2.3
 var offset=Vector3(0,24,27)
 if state=="TIDEHAWK":
  offset=Vector3(9,6,-12)
  focus=craft.position
 cam.position=focus+offset
 cam.look_at(focus)
 reflected.position=cam.position*Vector3(1,-1,1)
 reflected.look_at(focus*Vector3(1,-1,1))
 hud.queue_redraw()

func label(p,t,size=20,color=Color.WHITE,center=false):
 var font=ThemeDB.fallback_font
 if center: p.x-=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
 hud.draw_string_outline(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color(0,0,0,.63))
 hud.draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func ring(p,r,c):
 hud.draw_arc(p,r,0,TAU,64,c,2.5,true)

func display():
 var w=hud.size.x
 var h=hud.size.y
 var dark=Color(.018,.055,.074,.77)
 var mid=Vector2(w,h)/2
 if state!="":
  hud.draw_rect(Rect2(0,0,w,h),Color(.01,.04,.065,.25))
  hud.draw_rect(Rect2(0,h-217,w,217),dark)
  hud.draw_rect(Rect2(58,h-189,65,5),GOLD)
  label(Vector2(58,h-147),"01    /    KESTREL SOUND                                      SEARCH   +   RESCUE",17,BLUE)
  label(Vector2(54,h-76),state,57)
  label(Vector2(58,h-34),"Clear the guns. Hover over each crew. Return to base.",21)
  var button=Rect2(w-337,h-140,278,78)
  hud.draw_rect(button,GOLD)
  hud.draw_string(ThemeDB.fallback_font,button.position+Vector2(0,49),"LAUNCH    /    A" if state=="TIDEHAWK" else ("RESUME    /    A" if state=="PAUSED" else "RETRY    /    A"),HORIZONTAL_ALIGNMENT_CENTER,278,24,Color("122127"))
  return
 if hit>0: hud.draw_rect(Rect2(0,0,w,h),Color(1,.07,.01,hit))
 hud.draw_rect(Rect2(32,24,314,86),dark)
 for i in 2:
  var amount=[hp,fuel][i]
  var c=RED if amount<25 else [BLUE,GOLD][i]
  label(Vector2(49,58+i*34),["HULL","FUEL"][i],17,c)
  hud.draw_rect(Rect2(117,46+i*34,158,9),Color("45585b"))
  hud.draw_rect(Rect2(117,46+i*34,1.58*amount,9),c)
  label(Vector2(286,58+i*34),str(ceili(amount)),16)
 var task="RETURN TO BASE" if stage==3 else ("HOVER OVER CREW" if clear_zone() else "CLEAR GUNS")
 label(Vector2(mid.x,50),"%s     /     %d m"%[task,roundi((craft.position-goal()).length())],24,GOLD,true)
 label(Vector2(mid.x,80),"CREWS    %d / 3"%stage,17,Color.WHITE,true)
 if winch>0: hud.draw_rect(Rect2(mid.x-90,95,180*winch/1.65,7),BLUE)
 var radar=Vector2(w-190,105)
 hud.draw_circle(radar,78,dark)
 ring(radar,78,BLUE)
 for p in SITES+[HOME]:
  var loc=radar+Vector2(p.x,p.z)*1.65
  hud.draw_circle(loc,5,GOLD if p==goal() else Color.GRAY)
  if p==goal(): ring(loc,10,GOLD)
 hud.draw_circle(radar+Vector2(craft.position.x,craft.position.z)*1.65,4,BLUE)
 label(Vector2(w-65,63),"II",30,Color.WHITE,true)
 var dest=cam.unproject_position(goal()+Vector3.UP*1.6)
 if cam.is_position_behind(goal()): dest=Vector2(mid.x+(goal().x-craft.position.x)*10,h+10)
 dest=dest.clamp(Vector2(55,154),Vector2(w-55,h-70))
 ring(dest,23+3*sin(timer*4),GOLD)
 label(dest+Vector2(0,6),"H" if stage==3 else "+",20,GOLD,true)
 for g in guns:
  if g.hp>0 and craft.position.distance_to(g.node.position)<18:
   var pos=cam.unproject_position(g.node.position+Vector3.UP*2)
   hud.draw_rect(Rect2(pos.x-21,pos.y,g.hp*7,5),RED)
 var base=Vector2(157,h-143)
 hud.draw_circle(base,91,Color(.02,.07,.08,.38))
 ring(base,91,Color(1,1,1,.64))
 hud.draw_circle(base+stick*62,34,Color(.85,1,1,.62))
 for i in 2:
  var p=hud.size-[Vector2(113,157),Vector2(272,106)][i]
  var r=[76,58][i]
  hud.draw_circle(p,r,dark)
  ring(p,r,[BLUE,GOLD][i])
  label(p+Vector2(0,0),["GUN","RKT  "+str(rockets)][i],21,Color.WHITE,true)
  label(p+Vector2(0,26),["A  /  RT","B  /  LB"][i],16,[BLUE,GOLD][i],true)
