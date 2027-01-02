extends RefCounted

# The graphics test. Flies one loop over the forest with each quality level, then
# recommends the best level that stays smooth on this phone.
const CENTER=Vector2(-2260.,-3080.)   # Where the rainforest meets the savanna.
const LEVELS=["LOW","MEDIUM","HIGH","ULTRA"]
const DURATION=9.
const WARM=1.6
var phase=0
var rows=[]
var samples=[]
var calls=0.
var primitives=0.
var started=0
var last=0
var best=-1
var interrupted=false
var before={}

func begin(g):
 g.state="GROVE TEST"
 g.set_physics_process(false)
 g.camera_mode=g.CameraMode.CHASE
 g.craft.rotation=Vector3.ZERO
 before=g.preferences.values.duplicate()
 g.sky.reset(10.,"clear")
 g.full_world.refresh(Vector3(CENTER.x,140,CENTER.y),100)
 level(g,0)

func level(g,i:int):
 phase=i
 g.preferences.values.merge(g.preferences.PRESETS[i],true)
 g.preferences.apply(g)
 # Let the phone run free, up to the speed of its screen.
 Engine.max_fps=0
 pose(g,0.)
 g.forest.stream(g,g.cam.position,1000)
 g.meadow.stream(g,g.craft.position,1000)
 started=Time.get_ticks_usec()
 last=0
 samples.clear()
 calls=0.
 primitives=0.

func pose(g,t:float):
 var turn=TAU*t
 var at=CENTER+Vector2(sin(turn),cos(turn))*190.
 var ground:float=maxf(g.height(at.x,at.y),0.)
 g.craft.position=Vector3(at.x,ground+27.,at.y)
 g.craft.rotation.y=turn+PI*.5
 g.camera_heading=g.craft.rotation.y
 g.craft.reset_physics_interpolation()
 g.update_view(0.)

func tick(g):
 if interrupted or phase>=LEVELS.size(): return
 var now=Time.get_ticks_usec()
 var elapsed=(now-started)*.000001
 g.hud.queue_redraw()
 if last==0:
  if elapsed<WARM: return
  started=now
  last=now
  return
 samples.append((now-last)*.001)
 last=now
 calls+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 primitives+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
 if elapsed<DURATION:
  pose(g,elapsed/DURATION)
  return
 finish(g,elapsed)

func finish(g,elapsed:float):
 samples.sort()
 var count=samples.size()
 rows.append([count/elapsed,samples[ceili(.95*count)-1],roundi(calls/count),roundi(primitives/count)])
 if phase+1<LEVELS.size():
  level(g,phase+1)
  return
 phase+=1
 g.preferences.values=before.duplicate()
 g.preferences.apply(g)
 best=choose(goal())

func goal() -> float:
 var screen=DisplayServer.screen_get_refresh_rate()
 return minf(60.,screen if screen>0. else 60.)

# The highest level that holds the goal. Slower frames now and then also count.
func choose(target:float) -> int:
 for i in range(rows.size()-1,-1,-1):
  if rows[i][0]>=target*.95 and rows[i][1]<=1300./target: return i
 return 0

func advice() -> String:
 if best==0 and rows[0][0]<goal()*.95: return "LOW is the best choice. This phone may drop below %d FPS over thick forest."%roundi(goal())
 return "%s is the best level that holds %d FPS on this phone."%[LEVELS[best],roundi(goal())]

func use_button(g) -> Rect2: return Rect2(g.hud.size.x*.5-330.,566.,310.,74.)
func leave_button(g) -> Rect2: return Rect2(g.hud.size.x*.5+20.,566.,310.,74.)

func input(g,e,tap):
 var button=e is InputEventJoypadButton and e.pressed
 var key=e is InputEventKey and e.pressed and not e.echo
 var done=phase>=LEVELS.size() and not interrupted
 if done and ((tap and use_button(g).has_point(e.position)) or (button and e.button_index==JOY_BUTTON_A) or (key and e.keycode in [KEY_ENTER,KEY_SPACE])):
  g.preferences.put(g,"quality",best)
  leave(g)
 elif (tap and (e.position.x>g.hud.size.x-185. and e.position.y<90. or done and leave_button(g).has_point(e.position))) or (key and e.keycode==KEY_ESCAPE) or (button and e.button_index==JOY_BUTTON_B):
  g.preferences.values=before.duplicate()
  leave(g)

func leave(g): g.get_tree().reload_current_scene.call_deferred()

func draw(g):
 var size=g.hud.size
 var ink=Color("0b2229")
 if phase<LEVELS.size() and not interrupted:
  g.hud.draw_rect(Rect2(0,0,size.x,80),ink)
  var left=ceili(DURATION-(last-started)*.000001) if last else ceili(DURATION)
  g.label(Vector2(45,51),"GRAPHICS TEST     %s     %d of 4     %s"%[LEVELS[phase],phase+1,"Getting ready" if last==0 else "%d s"%left],24)
  g.label(Vector2(size.x-155,51),"EXIT   /   B",22,g.GOLD)
  return
 g.hud.draw_rect(Rect2(Vector2.ZERO,size),ink)
 g.label(Vector2(size.x-155,51),"EXIT   /   B",22,g.GOLD)
 g.label(Vector2(72,92),"GRAPHICS TEST",32,g.BLUE)
 g.label(Vector2(72,132),OS.get_model_name()+"   /   "+RenderingServer.get_video_adapter_name()+"   /   "+g.release_label(0),19)
 if interrupted:
  g.label(Vector2(72,230),"The test was interrupted. Exit and start it again.",27)
  return
 var xs=[330.,520.,760.,960.]
 for i in 4: g.label(Vector2(xs[i],196),["FPS","Slow frames","Draw calls","Triangles"][i],21,g.BLUE)
 for j in LEVELS.size():
  var y=216.+j*66.
  if j==best: g.hud.draw_rect(Rect2(56,y,size.x-112.,58.),Color("17404b"))
  g.label(Vector2(76,y+38.),LEVELS[j],27,g.GOLD if j==best else Color.WHITE)
  var words=["%.0f"%rows[j][0],"%.1f ms"%rows[j][1],str(rows[j][2]),"%d thousand"%(rows[j][3]/1000)]
  for i in 4: g.label(Vector2(xs[i],y+38.),words[i],25)
 g.label(Vector2(size.x*.5,530),advice(),24,g.GOLD,true)
 g.hud.draw_rect(use_button(g),g.GOLD)
 g.label(use_button(g).get_center()+Vector2(0,9),"USE %s   /   A"%LEVELS[best],25,ink,true)
 g.hud.draw_rect(leave_button(g),Color("17404b"))
 g.label(leave_button(g).get_center()+Vector2(0,9),"KEEP MINE   /   B",25,Color.WHITE,true)
