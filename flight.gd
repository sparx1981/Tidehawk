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
const Scenery=preload("res://scenery.gd")
var sea_material
var atmosphere=preload("res://atmosphere.gd").new()
var elevation=Image.create(281,281,false,Image.FORMAT_R8)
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
 var h=-6.
 var coast=noise.get_noise_2d(x*1.34+12,z*1.34)*4.7
 for center in SITES+[HOME]:
  var d=Vector2(x-center.x,z-center.z).length()
  var radius=d+coast*smoothstep(4.5,10.,d)
  h=max(h,1.22-2.6*smoothstep(5.,14.,radius)-4.6*smoothstep(11.,24.,radius))
 var n=noise.get_noise_2d(x,z)
 return h+n*(.14 if h>1.19 else 1.2)+.12*noise.get_noise_2d(x*7,z*7)

func terrain():
 noise.frequency=.105
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var side=281
 var values=PackedFloat32Array()
 values.resize(side*side)
 for j in side:
  for i in side:
   values[j*side+i]=height((i-140)*.57,(j-140)*.57)
 for j in side:
  for i in side:
   var x=(i-140)*.57
   var z=(j-140)*.57
   var y=values[j*side+i]
   elevation.set_pixel(i,j,Color((y+8.)*.1,0,0))
   var shade=1.
   if i>1 and j>1 and i<side-2 and j<side-2:
    var index=j*side+i
    var neighbors=values[index+2]+values[index-2]+values[index+2*side]+values[index-2*side]
    shade=clampf(1.-(neighbors-4*y)*.21,.42,1.)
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
 Scenery.maps(land.material_override,"sand","coast_sand_02")
 Scenery.maps(land.material_override,"grass","aerial_grass_rock")
 add_child(land)
 var stone=Scenery.pbr("coast_land_rocks_01")
 stone.uv1_triplanar=true
 stone.uv1_world_triplanar=true
 stone.uv1_scale=Vector3.ONE*.43
 stone.albedo_color=Color("bec7cc")
 var shapes=[]
 for i in 8: shapes.append(Scenery.boulder(81+i))
 var concrete=shader(preload("res://pad.gdshader"))
 Scenery.maps(concrete,"slab","hangar_concrete_floor")
 var leaves=shader(preload("res://foliage.gdshader"))
 var crowns=[Scenery.crown(),Scenery.crown(),Scenery.crown()]
 for center in SITES+[HOME]:
  for i in 12:
   var axis=Vector3.RIGHT.rotated(Vector3.UP,randf()*TAU)
   var anchor=center+axis*randf_range(6.,10.5)
   if anchor.z-center.z>3 and abs(anchor.x-center.x)<4: continue
   for j in 5:
    var p=anchor+Vector3(randf_range(-1.,1.),0,randf_range(-1.,1.))
    p.y=height(p.x,p.z)-.08
    var r=randf_range(1.,2.9) if j==0 else randf_range(.21,1.27)
    var rock=MeshInstance3D.new()
    rock.mesh=shapes.pick_random()
    rock.material_override=stone
    add_child(rock)
    rock.position=p
    rock.scale=Vector3(r,r*.94,r*1.43)
    rock.rotation=Vector3(randf()*.32,randf()*6,randf()*.28)
  for i in 10:
   var axis=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/10.+randf()*.33)
   var p=center+axis*randf_range(5.1,7.8)
   if p.z-center.z>3 and abs(p.x-center.x)<4: continue
   p.y=height(p.x,p.z)-.18
   if p.y<.12: continue
   var trunk=randf_range(2.4,4.55)
   var tilt=randf_range(.12,.37)
   var up=Vector3.UP.rotated(axis,tilt)
   var wood=part(self,p+up*trunk*.5,Vector3(.22,trunk,.22),"604838",2)
   wood.mesh.top_radius=.28
   wood.basis=Basis(axis,tilt).scaled_local(wood.scale)
   var crown=MeshInstance3D.new()
   crown.mesh=crowns.pick_random()
   crown.material_override=leaves
   add_child(crown)
   crown.position=p+up*trunk
   crown.rotation.y=randf()*TAU
   crown.scale=Vector3.ONE*randf_range(.72,1.12)
  var base=center+Vector3.UP*1.19
  var pad_mesh=part(self,base,Vector3(6,.54,6),"404644",2)
  pad_mesh.mesh.radial_segments=64
  pad_mesh.material_override=concrete
  for j in 8:
   var beacon=base+Vector3.UP*.3+Vector3.RIGHT.rotated(Vector3.UP,j*PI/4.)*2.68
   part(self,beacon,Vector3(.105,.064,.105),"ffe1a2",2,true)
  base.y=1.37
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
 var paint=Scenery.pbr("green_metal_rust")
 paint.rim_enabled=true
 paint.rim=.31
 paint.metallic=.2
 paint.normal_scale=.6
 paint.uv1_triplanar=true
 paint.uv1_scale=Vector3.ONE*.73
 surfaces[olive+str(false)]=paint
 var steel="222728"
 var glass=shader(preload("res://glass.gdshader"))
 surfaces["183544"+str(false)]=glass
 Scenery.loft(craft,[
  [-2.51,.02,.02,-.32],[-2.43,.32,.17,-.3],[-2.12,.59,.32,-.27],
  [-1.48,.76,.47,-.22],[-.68,.83,.57,-.15],[-.4,.84,.69,-.06],
  [.57,.8,.73,-.028],[1.29,.61,.58,.015],[1.94,.34,.35,.07],
  [2.46,.248,.23,.12],[4.83,.108,.134,.36],[5.22,.04,.068,.4]
 ],paint)
 Scenery.loft(craft,[
  [-2.32,.27,.091,-.095],[-2.09,.555,.272,.016],
  [-1.35,.738,.51,.18],[-.83,.756,.535,.22],[-.48,.71,.409,.24],[-.26,.33,.27,.23]
 ],glass)
 # Cockpit frames, avionics and sensor turret.
 part(craft,Vector3(0,.437,-1.774),Vector3(.054,.078,1.18),steel).rotation.x=-.57
 part(craft,Vector3(0,.737,-.99),Vector3(.088,.062,.68),steel).rotation.x=-.09
 part(craft,Vector3(0,-.53,-2.18),Vector3(.48,.42,.48),steel,1)
 part(craft,Vector3(0,-.51,-2.398),Vector3(.21,.19,.076),"183544",1)
 part(craft,Vector3(0,1.09,0),Vector3(.43,.14,.43),"84827a",2)
 for z in [3.55,3.75]:
  part(craft,Vector3(0,.25,z),Vector3(.38,.39,.079),"e6c67b",2).rotation.x=PI/2
 part(craft,Vector3(0,.65,5.04),Vector3(.16,1.69,.64),olive).rotation.x=.37
 part(craft,Vector3(0,.32,4.13),Vector3(2.24,.11,.47),olive)
 part(craft,Vector3(0,1.46,5.35),Vector3(.16,.16,.23),"ff2816",1,true)
 part(craft,Vector3(0,.84,0),Vector3(.19,.78,.19),steel,2)
 part(craft,Vector3(0,-.61,-2.14),Vector3(.15,.15,1.42),steel)
 for i in [-1,1]:
  part(craft,Vector3(i*.687,.32,-1.38),Vector3(.052,.67,.064),steel).rotation.z=i*.44
  part(craft,Vector3(i*.77,.08,-.01),Vector3(.135,.695,.92),olive)
  part(craft,Vector3(i*.839,.19,-.013),Vector3(.021,.42,.706),"183544")
  part(craft,Vector3(i*.862,-.083,.255),Vector3(.038,.04,.18),"b6b4a4")
  for j in 6:
   part(craft,Vector3(i*.6,.844,.36+j*.093),Vector3(.255,.03,.045),steel)
   var angle=j*TAU/6.
   part(craft,Vector3(i*1.86+cos(angle)*.137,-.31+sin(angle)*.137,-.866),Vector3(.087,.058,.087),"101413",2).rotation.x=PI/2
  part(craft,Vector3(i*.61,.57,1.85),Vector3(.354,.052,.354),"101413",2).rotation.x=PI/2
  part(craft,Vector3(i*.58,.56,.53),Vector3(.62,.61,2.33),olive,1)
  part(craft,Vector3(i*.58,.57,1.49),Vector3(.42,.45,.7),steel,2).rotation.x=PI/2
  part(craft,Vector3(i*1.25,-.1,.1),Vector3(2,.15,.84),olive)
  part(craft,Vector3(i*1.86,-.31,0),Vector3(.47,1.71,.47),steel,2).rotation.x=PI/2
  part(craft,Vector3(i*2.18,0,0),Vector3(.13,.12,.18),"ff3018" if i<0 else "31ffb6",1,true)
  part(craft,Vector3(i*.58,.58,-.515),Vector3(.43,.23,.43),steel,2).rotation.x=PI/2
  part(craft,Vector3(i*.71,-.69,-1.57),Vector3(.122,.117,.339),steel).rotation.x=.39
  part(craft,Vector3(i*1.24,.006,.13),Vector3(.108,.031,.81),"e7c575")
  part(craft,Vector3(i*.71,-.75,.01),Vector3(.13,.13,2.96),steel)
  for z in [-.8,.78]:
   part(craft,Vector3(i*.61,-.51,z),Vector3(.1,.62,.11),steel).rotation.z=-i*.42
 craft.add_child(rotor)
 rotor.position.y=1.23
 var blur=MeshInstance3D.new()
 blur.mesh=PlaneMesh.new()
 blur.mesh.size=Vector2.ONE
 blur.scale=Vector3.ONE*9.1
 blur.material_override=shader(preload("res://blades.gdshader"))
 blur.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 rotor.add_child(blur)
 craft.add_child(tail)
 tail.position=Vector3(.21,.89,5.12)
 for j in 4:
  var a=j*PI/2
  var v=Vector3.RIGHT.rotated(Vector3.UP,a)
  part(rotor,v*.29,Vector3(.54,.105,.132),"797974").rotation.y=a
  part(rotor,v*2.27,Vector3(4.51,.032,.125),steel).rotation.y=a
  part(rotor,v*4.46,Vector3(.24,.05,.18),"ffba41").rotation.y=a
  part(tail,Vector3.ZERO,Vector3(.06,.09,1.48),steel).rotation.x=a

func lighting():
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 var daylight=ProceduralSkyMaterial.new()
 daylight.sky_top_color=Color("508cc0")
 daylight.sky_horizon_color=Color("efd8b6")
 daylight.ground_horizon_color=Color("a1b3b5")
 daylight.ground_bottom_color=Color("304756")
 daylight.sun_angle_max=6.
 env.sky.sky_material=daylight
 env.sky.radiance_size=Sky.RADIANCE_SIZE_128
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.background_color=Color("79afbf")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d5edff")
 env.ambient_light_energy=.35
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.glow_enabled=true
 env.glow_intensity=1.12
 env.glow_bloom=.012
 world.environment=env
 add_child(world)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-32,-53,0)
 sun.light_energy=2.12
 sun.light_color=Color("ffe1af")
 sun.shadow_enabled=true
 sun.shadow_blur=1.94
 sun.shadow_bias=.035
 sun.shadow_normal_bias=.95
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 sun.directional_shadow_blend_splits=true
 sun.directional_shadow_split_1=.17
 sun.directional_shadow_split_2=.39
 sun.directional_shadow_split_3=.7
 sun.directional_shadow_max_distance=62
 add_child(sun)
 # Cool skylight from the seaward side to lift the shaded canopy and tail.
 var fill=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-29,137,0)
 fill.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
 fill.light_energy=.36
 fill.light_color=Color("c4e4ff")
 fill.light_specular=.42
 add_child(fill)
 add_child(cam)
 cam.current=true
 cam.fov=32
 cam.far=140
 mirror.size=Vector2i(get_viewport().get_visible_rect().size/2.5)
 add_child(mirror)
 mirror.add_child(reflected)
 reflected.fov=cam.fov
 reflected.cull_mask=1
 reflected.far=140
 var sea=MeshInstance3D.new()
 sea.mesh=PlaneMesh.new()
 sea.mesh.size=Vector2(168,168)
 sea.mesh.subdivide_width=191
 sea.mesh.subdivide_depth=191
 sea.extra_cull_margin=.35
 sea.layers=2
 sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 sea.material_override=shader(preload("res://tide.gdshader"))
 sea_material=sea.material_override
 sea_material.set_shader_parameter("mirror",mirror.get_texture())
 add_child(sea)
 var fog=MeshInstance3D.new()
 fog.mesh=QuadMesh.new()
 fog.mesh.size=Vector2(2,2)
 fog.layers=2
 fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 fog.extra_cull_margin=200
 fog.material_override=shader(preload("res://mist.gdshader"))
 fog.material_override.render_priority=5
 fog.material_override.set_shader_parameter("to_sun",sun.global_basis.z)
 cam.add_child(fog)
 fog.position.z=-1

func _ready():
 seed(92)
 lighting()
 terrain()
 aircraft()
 add_child(atmosphere)
 atmosphere.setup(sea_material,elevation,craft.position)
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
  await snapshot("dust")
  craft.position=Vector3(0,5,0)
  await snapshot("sea")
  craft.position.x=-6.
  craft.rotation.y=-PI*.5
  for i in 7:
   craft.position.x+=1.8
   atmosphere.update_effects(.181,craft,Vector3.RIGHT*10.)
  speed=Vector3.RIGHT*10.
  await snapshot("wake")
  speed=Vector3.ZERO
  craft.position=SITES[0]+Vector3(1,5,5)
  guns[0].node.visible=false
  guns[0].hp=0
  atmosphere.ignite(guns[0].node.position)
  atmosphere.plumes.back().age=2.6
  await snapshot("smoke")
  get_tree().quit()

func snapshot(label_name):
 for i in 3: await RenderingServer.frame_post_draw
 var output=ProjectSettings.globalize_path("res://../"+label_name+".png")
 get_viewport().get_texture().get_image().save_png(output)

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
    atmosphere.ignite(target.node.position)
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
  offset=Vector3(7,7.6,-10)
  focus=craft.position
 cam.position=focus+offset
 cam.look_at(focus)
 reflected.position=cam.position*Vector3(1,-1,1)
 reflected.look_at(focus*Vector3(1,-1,1))
 atmosphere.update_effects(dt if state!="PAUSED" else 0.,craft,speed)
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
