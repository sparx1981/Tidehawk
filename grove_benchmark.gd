extends RefCounted

const Stand=preload("res://flora/stand.gd")
const CENTER=Vector2(-3250,-2750)
const DURATION=18.
var stand
var rows=[]
var photos=[]
var phase=0
var started=0
var last=0
var samples=[]
var calls=0.
var primitives=0.
var triangles=0.
var preview=-1
var groves=[]
var interrupted=false
var hover=true
var ground_view=false

func begin(g):
 g.state="GROVE TEST"
 g.set_physics_process(false)
 g.camera_mode=g.CameraMode.CHASE
 g.camera_heading=0.
 g.craft.rotation=Vector3.ZERO
 g.full_world.refresh(Vector3(CENTER.x,140,CENTER.y),25)
 pose(g,0.)
 for tile in g.full_world.tiles.values():
  for n in tile.get_children():
   if n is MultiMeshInstance3D: groves.append(n)
 groves.append_array(g.meadow.get_children())
 candidate(g,true)

func candidate(g,legacy=false):
 if stand:
  for n in stand.get_children(): groves.erase(n)
  stand.free()
 stand=Stand.new()
 g.full_world.add_child(stand)
 stand.setup(g.full_world,CENTER,legacy)
 pose(g,0.)
 for n in stand.get_children():
  if n is MultiMeshInstance3D: groves.append(n)
 started=Time.get_ticks_usec()

func pose(g,t):
 var angle=TAU*t
 g.craft.position=Vector3(CENTER.x+38.*sin(angle),137.+8.*(1.-cos(angle)),CENTER.y+49.*cos(angle))
 g.craft.reset_physics_interpolation()
 g.update_view(0.)
 if stand:
  stand.refresh(g.cam.position)
  g.vegetation(g.craft.position+g.rotor.position,1.,g.craft.position,49 if t==0. else 1)

# Triangle budget for resident foliage, before frustum culling and shadow passes.
func grove_triangles():
 var total=0
 for node in groves:
  if not node.is_visible_in_tree(): continue
  var m=node.multimesh
  var n=m.instance_count if m.visible_instance_count<0 else m.visible_instance_count
  total+=n*(2 if m.mesh is QuadMesh else m.mesh.surface_get_array_index_len(0)/3)
 return total

func tick(g):
 if inspecting and g.pad>=0:
  var axis=Vector2(Input.get_joy_axis(g.pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(g.pad,JOY_AXIS_RIGHT_Y))
  var zoom=Input.get_joy_axis(g.pad,JOY_AXIS_LEFT_Y)
  if absf(zoom)>.18:
   set_radius(g,radius+zoom*28.*g.get_process_delta_time())
  if axis.length()>.18:
   angle-=axis.x*g.get_process_delta_time()*2.
   tilt=clampf(tilt+axis.y*g.get_process_delta_time(),-.24,1.38)
   orbit(g)
 if interrupted or phase>=2: return
 var now=Time.get_ticks_usec()
 var elapsed=(now-started)*.000001
 g.hud.queue_redraw()
 if photos.size()==phase:
  if elapsed<3.: return
  photos.append(ImageTexture.create_from_image(g.get_viewport().get_texture().get_image()))
  started=Time.get_ticks_usec()
  return
 if last==0:
  if elapsed<2.: return
  started=now
  last=now
  return
 samples.append((now-last)*.001)
 last=now
 calls+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 primitives+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
 triangles+=grove_triangles()
 if elapsed<DURATION:
  pose(g,elapsed/DURATION)
  return
 finish(elapsed)
 if phase==1: candidate(g)

func finish(elapsed):
 samples.sort()
 var count=samples.size()
 rows.append([count/elapsed,samples[ceili(.95*count)-1],roundi(calls/count),roundi(primitives/count),roundi(triangles/count)])
 phase+=1
 calls=0.
 primitives=0.
 triangles=0.
 last=0
 samples.clear()

# What the second pass, which shows the current plants, says about the quality level.
func advice(g) -> String:
 var screen=DisplayServer.screen_get_refresh_rate()
 var goal:float=minf(Engine.max_fps,screen if screen>0. else 60.)
 if rows[1][0]>=goal*.93: return "Steady at %d FPS with your graphics settings."%roundi(goal)
 var level:int=g.preferences.quality()
 if level==0: return "Below %d FPS at the lowest quality."%roundi(goal)
 if level==4: return "Below %d FPS. Try a lower quality or no water reflections in the settings."%roundi(goal)
 return "Below %d FPS. Try quality %s in the settings."%[roundi(goal),["LOW","MEDIUM","HIGH"][level-1]]

const SPECIES=["Moreton Bay fig","Coconut palm","Norfolk Island pine","Rainbow eucalyptus","Flat-top acacia","Kapok"]
var inspecting=false
var selected=0
var angle=0.
var tilt=.49
var subject=Vector3.ZERO
var radius=12.
var drag_id=-1
var zoom_id=-1
const NEAR=8.
const FAR=85.

func set_radius(g,value):
 radius=clampf(value,NEAR,FAR)
 if stand.pinned!=Vector3.INF:
  stand.pinned=Vector3.INF
  stand.last=Vector3.INF
 orbit(g)

func slide(g,y):
 set_radius(g,lerpf(FAR,NEAR,clampf((y-175.)/300.,0.,1.)))

func select_tree(g,direction):
 zoom_id=-1
 drag_id=-1
 selected=posmod(selected+direction,SPECIES.size())
 var best=INF
 for item in stand.active:
  if item[2]!=selected: continue
  var trunk=item[0].origin
  var distance=Vector2(trunk.x,trunk.z).distance_squared_to(CENTER)
  if distance>=best: continue
  best=distance
  stand.pinned=trunk
  var height=Stand.SPANS[selected]*item[0].basis.y.length()*[.54,.93,.95,.95,.51,.80][selected]
  subject=trunk+Vector3.UP*height*.6
  radius=maxf(9.,height*1.18)
 if ground_view:
  subject.y=g.atmosphere.ground_at(Vector2(subject.x,subject.z))+.4
  radius=9.
 angle=0.
 tilt=.33 if ground_view else .49
 stand.last=Vector3.INF
 orbit(g)

func orbit(g):
 var offset=Vector3(0.,sin(tilt),cos(tilt)).rotated(Vector3.UP,angle)*radius
 g.cam.position=subject+offset
 g.cam.position.y=maxf(g.cam.position.y,g.full_world.height_at(Vector2(g.cam.position.x,g.cam.position.z))+1.6)
 g.cam.look_at(subject)
 stand.refresh(g.cam.position)
 inspect_air(g)
 g.hud.queue_redraw()

func inspect_button(g):
 return Rect2(g.hud.size.x-306,574,234,66)

func compare_button(g):
 return Rect2(g.hud.size.x*.5-135.,574,270,66)

# Simulate a low rotor just off the crown so airflow can be inspected
# without the helicopter blocking the camera.
func inspect_air(g):
 var hub=subject+Vector3(3.5,7.,1.)
 g.vegetation(hub,1. if hover else 0.,subject,49)

func compare(g):
 stand.swap_variant()
 if inspecting: inspect_air(g)
 g.hud.queue_redraw()

const GROUND_BUTTON=Rect2(40,182,240,60)
const WASH_BUTTON=Rect2(40,108,240,60)
func inspection_input(g,e,tap,button,key):
 if (button and e.button_index==JOY_BUTTON_X) or (key and e.keycode==KEY_I) or (tap and inspect_button(g).has_point(e.position)):
  inspecting=not inspecting
  g.craft.visible=not inspecting
  drag_id=-1
  zoom_id=-1
  if inspecting: select_tree(g,0)
  else:
   stand.pinned=Vector3.INF
   if not stand.improved: compare(g)
   pose(g,0.)
  g.hud.queue_redraw()
  return true
 if not inspecting: return false
 if (button and e.button_index==JOY_BUTTON_Y) or (key and e.keycode==KEY_C) or (tap and compare_button(g).has_point(e.position)):
  compare(g)
 elif (button and e.button_index==JOY_BUTTON_LEFT_SHOULDER) or (key and e.keycode==KEY_G) or (tap and GROUND_BUTTON.has_point(e.position)):
  ground_view=not ground_view
  select_tree(g,0)
 elif ((button and e.button_index==JOY_BUTTON_A) or (key and e.keycode==KEY_W) or (tap and WASH_BUTTON.has_point(e.position))):
  hover=not hover
  inspect_air(g)
  g.hud.queue_redraw()
 elif (button and e.button_index==JOY_BUTTON_DPAD_LEFT) or (key and e.keycode==KEY_LEFT) or (tap and e.position.x<216 and e.position.y>554):
  select_tree(g,-1)
 elif (button and e.button_index==JOY_BUTTON_DPAD_RIGHT) or (key and e.keycode==KEY_RIGHT) or (tap and e.position.x>=216 and e.position.x<428 and e.position.y>554):
  select_tree(g,1)
 elif e is InputEventScreenTouch:
  if tap and e.position.x>=g.hud.size.x-148 and e.position.y>110 and e.position.y<548:
   zoom_id=e.index
   slide(g,e.position.y)
  elif tap: drag_id=e.index
  elif zoom_id==e.index: zoom_id=-1
  elif drag_id==e.index: drag_id=-1
 elif e is InputEventScreenDrag and e.index==zoom_id:
  slide(g,e.position.y)
 elif e is InputEventScreenDrag and e.index==drag_id:
  angle-=e.relative.x*.008
  tilt=clampf(tilt+e.relative.y*.005,-.24,1.38)
  orbit(g)
 return true

func input(g,e,tap):
 var button=e is InputEventJoypadButton and e.pressed
 var key=e is InputEventKey and e.pressed and not e.echo
 if (tap and e.position.x>g.hud.size.x-185 and e.position.y<90) or (key and e.keycode==KEY_ESCAPE) or (button and e.button_index==JOY_BUTTON_B):
  g.get_tree().reload_current_scene.call_deferred()
 elif phase==2 and preview<0 and inspection_input(g,e,tap,button,key): return
 elif phase==2 and (tap or (button and e.button_index==JOY_BUTTON_A) or (key and e.keycode==KEY_SPACE)):
  preview=(preview+2)%3-1
  g.hud.queue_redraw()

func draw(g):
 var size=g.hud.size
 var ink=Color("0b2229")
 if inspecting:
  g.hud.draw_rect(Rect2(0,0,size.x,82),ink)
  g.label(Vector2(50,51),"%s    •    %d / 6    %s     •     Drag to orbit   /   Left stick to zoom"%["B   FRONDS" if stand.improved else "A   BUILD 41",selected+1,SPECIES[selected]],24,g.BLUE)
  g.hud.draw_rect(WASH_BUTTON,ink)
  g.label(WASH_BUTTON.get_center()+Vector2(0,8),"WASH ON   /   A" if hover else "WIND ONLY   /   A",22,g.GOLD,true)
  g.hud.draw_rect(GROUND_BUTTON,ink)
  g.label(GROUND_BUTTON.get_center()+Vector2(0,8),"CANOPY   /   LB" if ground_view else "GRASS   /   LB",22,g.BLUE,true)
  var x=size.x-92.
  g.hud.draw_rect(Rect2(x-52,111,104,430),ink)
  g.label(Vector2(x,147),"FAR",18,g.BLUE,true)
  g.hud.draw_line(Vector2(x,175),Vector2(x,475),g.BLUE,3.)
  g.hud.draw_circle(Vector2(x,175.+300.*(FAR-radius)/(FAR-NEAR)),13,g.GOLD)
  g.label(Vector2(x,520),"%d m"%roundi(radius),20,Color.WHITE,true)
  g.hud.draw_rect(Rect2(40,574,380,66),ink)
  g.label(Vector2(62,616),"<  PREVIOUS       NEXT  >",24,g.GOLD)
  g.hud.draw_rect(compare_button(g),ink)
  g.label(compare_button(g).get_center()+Vector2(0,8),"SHOW A    /    Y" if stand.improved else "SHOW B    /    Y",22,g.BLUE,true)
  g.hud.draw_rect(inspect_button(g),ink)
  g.label(inspect_button(g).get_center()+Vector2(0,8),"RESULTS    /    X",23,g.GOLD,true)
 elif preview>=0:
  g.hud.draw_texture_rect(photos[preview],Rect2(Vector2.ZERO,size),false)
  g.label(Vector2(48,51),["A    BUILD 41","B    FRONDS"][preview],24,g.GOLD)
 elif phase==2 or interrupted:
  g.hud.draw_rect(Rect2(Vector2.ZERO,size),ink)
  g.label(Vector2(72,100),"GROVE SURVEY    /    "+g.release_label(0),28,g.BLUE)
  if interrupted:
   g.label(Vector2(72,210),"Test interrupted. Exit and restart for a clean run.",27)
  else:
   g.label(Vector2(72,156),OS.get_name()+"   "+OS.get_model_name()+"   /   "+RenderingServer.get_video_adapter_name(),21)
   var xs=[360,500,680,828,1020]
   for i in 5:
    g.label(Vector2(xs[i],255),["FPS","P95 ms","Calls","Primitives","Flora tris"][i],22,g.BLUE)
   for j in 2:
    var y=323+j*75
    g.label(Vector2(72,y),["A   Build 41","B   Fronds"][j],28,g.GOLD)
    for i in 5:
     g.label(Vector2(xs[i],y),"%.2f"%rows[j][i] if i<2 else str(rows[j][i]),25)
   g.label(Vector2(72,492),"Target   60 FPS    /    16.67 ms per frame      •      18 seconds per pass",23)
   g.label(Vector2(72,537),"Calls and primitives are frame averages. Flora triangles count loaded batches before culling.",19,g.BLUE)
   g.label(Vector2(72,577),advice(g),21,g.GOLD)
   g.label(Vector2(72,616),"Screenshot results. Tap or press A to compare the views.",23,g.GOLD)
   g.hud.draw_rect(inspect_button(g),Color("17404b"))
   g.label(inspect_button(g).get_center()+Vector2(0,8),"INSPECT    /    X",23,g.GOLD,true)
 else:
  # Keep the comparison photo free of overlay labels at the identical start pose.
  if photos.size()==phase: return
  g.hud.draw_rect(Rect2(0,0,size.x,80),ink)
  g.label(Vector2(45,51),["A    BUILD 41","B    FRONDS"][phase]+"     /     "+("Warming up" if last==0 else "%d s remaining"%ceili(DURATION-(last-started)*.000001)),24)
 g.label(Vector2(size.x-155,51),"EXIT   /   B",22,g.GOLD)
