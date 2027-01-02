extends RefCounted

# Finds the graphics settings for this phone. It runs once, behind the loading picture at the first
# start, and again when the player asks for it. Nothing changes by itself after that.
# The phone draws one busy view at two sizes. The two times tell how large a picture fits in a frame.
const Benchmark=preload("res://benchmark.gd")
const Settings=preload("res://flight_settings.gd")
const VIEW=1               # Farmland, the busiest of the places in the performance test.
const AIM=11.              # Milliseconds for the graphics chip. A frame has 16.7. The rest is for battles and a warm phone.
const SMALL=40             # The smallest picture, in percent of the screen.
const SHARP=[620.,720.,860.] # Lines. With fewer than this a level looks worse than the next level down.
const WARM=.5              # Seconds that do not count: the chip speeds up, and sees everything for the first time.
const LOOK=.7
static var wanted=false    # The player asked for it. The game starts again and looks.
var tall=720.
var views=[]

# The smallest scale that gives this many lines on the screen of this phone.
func least(level:int) -> int: return clampi(ceili(SHARP[level]/maxf(tall,1.)*20.)*5,SMALL,100)

# time takes a level of quality and a render scale, and gives milliseconds.
func pick(time:Callable) -> Dictionary:
 var top=Settings.crisp(2,tall)
 for level in [2,1,0]:
  var full:float=await time.call(level,top)
  if full<=AIM: return {"level":level,"scale":top,"ms":full}
  var low=least(level)
  if low>=top: continue
  var small:float=await time.call(level,low)
  if small>AIM: continue
  # One part of the time grows with the picture and the other does not.
  var grows=maxf(.0001,(full-small)/(top*top-low*low))
  var scale=clampi(floori(sqrt(low*low+(AIM-small)/grows)/5.)*5,low,top)
  return {"level":level,"scale":scale,"ms":small+grows*(scale*scale-low*low)}
 return {"level":0,"scale":least(0),"ms":INF}

func run(g):
 wanted=false
 var tree:SceneTree=g.get_tree()
 var p=g.preferences
 var screen=Vector2(g.get_window().size)
 tall=minf(screen.x,screen.y)
 var kept=[g.state,g.camera_mode,g.craft.transform,g.camera_heading,g.sky.hour,g.sky.kind]
 var test=Benchmark.new()
 g.state=""
 test.enter(g,VIEW)
 var vsync=DisplayServer.window_get_vsync_mode()
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 views=[g.get_viewport().get_viewport_rid(),g.mirror.get_viewport_rid()]
 for v in views: RenderingServer.viewport_set_measure_render_time(v,true)
 var found=await pick(func(level,scale):
  p.values.merge(p.PRESETS[level],true)
  p.values.scale=scale
  p.apply(g)
  Engine.max_fps=0
  g.forest.stream(g,g.cam.position,1000)
  g.meadow.stream(g,g.craft.position,1000)
  return await time(tree))
 for v in views: RenderingServer.viewport_set_measure_render_time(v,false)
 DisplayServer.window_set_vsync_mode(vsync)
 p.accept(g,found.level,found.scale,found.ms<=AIM+.01)
 # Everything back to where it was.
 g.state=kept[0]
 g.camera_mode=kept[1]
 g.craft.transform=kept[2]
 g.camera_heading=kept[3]
 g.speed=Vector3.ZERO
 g.sky.reset(kept[4],kept[5])
 g.craft.reset_physics_interpolation()
 g.full_world.refresh(g.craft.position,100)
 g.update_view(0.)
 g.forest.stream(g,g.cam.position,1000)
 g.meadow.stream(g,g.craft.position,1000)
 return found

# The middle of many frames, for the chip. Phones that cannot time their chip give the whole frame.
func time(tree:SceneTree) -> float:
 var start=Time.get_ticks_usec()
 while Time.get_ticks_usec()-start<WARM*1000000.: await tree.process_frame
 var list=[]
 start=Time.get_ticks_usec()
 var last=start
 while list.size()<7 or Time.get_ticks_usec()-start<LOOK*1000000.:
  await tree.process_frame
  var now=Time.get_ticks_usec()
  var chip=0.
  for v in views: chip+=RenderingServer.viewport_get_measured_render_time_gpu(v)
  list.append(chip if chip>.05 else (now-last)*.001)
  last=now
 list.sort()
 return list[list.size()/2]
