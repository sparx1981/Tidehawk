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
 started=Time.get_ticks_usec()

func candidate(g):
 stand=Stand.new()
 g.full_world.add_child(stand)
 stand.setup(g.full_world,CENTER)
 pose(g,0.)
 for n in stand.get_children():
  if n is MultiMeshInstance3D: groves.append(n)
 started=Time.get_ticks_usec()

func pose(g,t):
 var angle=TAU*t
 g.craft.position=Vector3(CENTER.x+38.*sin(angle),137.+8.*(1.-cos(angle)),CENTER.y+49.*cos(angle))
 g.craft.reset_physics_interpolation()
 g.update_view(0.)
 if stand: stand.refresh(g.cam.position)

# Triangle budget for resident foliage, before frustum culling and shadow passes.
func grove_triangles():
 var total=0
 for node in groves:
  if not node.visible: continue
  var m=node.multimesh
  var n=m.instance_count if m.visible_instance_count<0 else m.visible_instance_count
  total+=n*(2 if m.mesh is QuadMesh else m.mesh.surface_get_array_index_len(0)/3)
 return total

func tick(g):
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

func input(g,e,tap):
 var button=e is InputEventJoypadButton and e.pressed
 var key=e is InputEventKey and e.pressed and not e.echo
 if (tap and e.position.x>g.hud.size.x-185 and e.position.y<90) or (key and e.keycode==KEY_ESCAPE) or (button and e.button_index==JOY_BUTTON_B):
  g.get_tree().reload_current_scene.call_deferred()
 elif phase==2 and (tap or (button and e.button_index==JOY_BUTTON_A) or (key and e.keycode==KEY_SPACE)):
  preview=(preview+2)%3-1
  g.hud.queue_redraw()

func draw(g):
 var size=g.hud.size
 var ink=Color("0b2229")
 if preview>=0:
  g.hud.draw_texture_rect(photos[preview],Rect2(Vector2.ZERO,size),false)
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
    g.label(Vector2(72,y),["A   Original","B   TreeGen"][j],28,g.GOLD)
    for i in 5:
     g.label(Vector2(xs[i],y),"%.2f"%rows[j][i] if i<2 else str(rows[j][i]),25)
   g.label(Vector2(72,492),"Target   60 FPS    /    16.67 ms per frame      •      18 seconds per pass",23)
   g.label(Vector2(72,537),"Calls and primitives are frame averages. Flora triangles count loaded batches before culling.",19,g.BLUE)
   g.label(Vector2(72,625),"Screenshot the results. Tap or press A to compare both views and return.",24,g.GOLD)
 else:
  # Keep the comparison photo free of overlay labels at the identical start pose.
  if photos.size()==phase: return
  g.hud.draw_rect(Rect2(0,0,size.x,80),ink)
  g.label(Vector2(45,51),["A    ORIGINAL","B    TREEGEN"][phase]+"     /     "+("Warming up" if last==0 else "%d s remaining"%ceili(DURATION-(last-started)*.000001)),24)
 g.label(Vector2(size.x-155,51),"EXIT   /   B",22,g.GOLD)
