extends RefCounted

# The performance test. Flies through every region with the whole game running, measures each
# one, finds out at the slowest spot what every graphics option costs, and gives advice.
const Zones=preload("res://world_zones.gd")
const INK=Color("0b2229")
const TILE=Color("17404b")
const WARM=1.25
const HOLD=.95            # Seconds of measuring for one option, after it has settled.
const PACE=36.            # Flying speed in metres per second.
# turn: a circle of this radius. road: follow the nearest road. rise: height over the ground.
const SCENES=[
 {"name":"Tidehawk Atoll","at":Vector2(0.,0.),"turn":70.,"rise":15.},
 {"name":"Farmland","at":Vector2(-138.,-4.),"turn":62.,"rise":20.},
 {"name":"Wetlands","at":Vector2(-140.,-122.),"turn":66.,"rise":17.},
 {"name":"Rainforest","at":Vector2(-2260.,-3080.),"turn":190.,"rise":27.},
 {"name":"On the forest floor","at":Vector2(-3200.,-2500.),"road":true,"rise":1.9,"pace":11.,"eye":true},
 {"name":"Mistfall Gorge","at":Vector2(-1580.,-1450.),"turn":170.,"rise":46.},
 {"name":"Cloudspire Peak","at":Vector2(2150.,-4010.),"turn":170.,"rise":40.},
 {"name":"Town and traffic","town":0,"road":true,"rise":9.,"pace":16.},
 {"name":"Port Sovereign","at":Vector2(3700.,-2420.),"turn":170.,"rise":30.},
 {"name":"Citadel Core","at":Vector2(4320.,-3070.),"turn":62.,"rise":30.},
 {"name":"City, storm at night","at":Vector2(4320.,-3070.),"turn":165.,"rise":30.,"hour":22.5,"sky":"storm"},
 {"name":"Battle","at":Vector2(460.,-2830.),"turn":85.,"rise":24.,"fight":true,"time":6.5},
 {"name":"Rainforest, phone warm","at":Vector2(-2260.,-3080.),"turn":190.,"rise":27.,"again":3,"time":3.5}]
const TIME=5.
# What can be lowered, one step at a time, and how long it takes to settle.
const TRIALS=[["scale","Render scale",.3],["shadows","Shadows",.4],["plants","Trees and plants",1.1],["grass","Grass",1.],["water","Water reflections",.4],
 ["relief","Surface depth",.3],["corners","Soft corner shade",.3],["beams","Sunbeams",.3],["bloom","Bloom",.3],["halos","Lamp glow",.3],["smooth","Smooth edges",.4]]
const BASES=3             # After this many options the spot is measured as it is again. A warm phone drifts.
enum {FLY,TRY,DONE}
var step=FLY
var scene=0
var trial=-1              # -1 measures the spot as it is, before, between and after the options.
var order=[]              # What is measured at the slowest spot, one after the other.
var tries=[]              # What came out: [option or -1, chip, code] in milliseconds.
var clock=0.              # Seconds into this scene, counted by the game's own steps.
var started=0             # When measuring began. 0 while the scene settles.
var since=0
var last=0
var rows=[]
var frames=[]             # Of the scene that is running: [milliseconds, game, drawing, graphics chip, seconds].
var calls=0.
var triangles=0.
var costs={}              # Milliseconds that one step down saves at the slowest spot, for the half that is late.
var savings={}            # The same for both halves: [graphics chip, game code and drawing].
var base=0.
var bases=[0.,0.]         # The spot as it is, for both halves.
var parts={}              # Microseconds for each part of the game's code, in the scene that is running.
var steps=0               # Steps of the game in this scene. More than one per frame means it runs behind.
var point=0
var plan={}               # Options to change, with their new values.
var notes=[]              # What was found, in plain words.
var interrupted=false
var copied=false
var before={}
var spent=0               # Microseconds that the game's own code took this frame.
var mark=0
var path=[]
var ends=0.
var rocket=0.
var vsync=DisplayServer.VSYNC_ENABLED
var report=""
var file="user://performance.txt"
var hurry=1.              # The tests fly faster.

func begin(g):
 before=g.preferences.values.duplicate()
 # The world is rebuilt afterwards, so nothing of this may reach the save.
 g.checkpoint_path=""
 g.stage=3
 g.sortie_complete=true
 g.world_zones.liberated.clear()
 g.state=""
 g.camera_mode=g.CameraMode.CHASE
 g.impacts.landed=false
 Engine.max_fps=0
 vsync=DisplayServer.window_get_vsync_mode()
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 RenderingServer.viewport_set_measure_render_time(g.get_viewport().get_viewport_rid(),true)
 enter(g,0)

func running() -> bool: return step!=DONE and not interrupted

func plot() -> Dictionary: return SCENES[scene]

func seconds() -> float: return plot().get("time",TIME)/hurry

# ---- The flight ----

func enter(g,n:int):
 scene=n
 var s=plot()
 clock=0.
 started=0
 since=Time.get_ticks_usec()
 last=0
 frames.clear()
 calls=0.
 triangles=0.
 rocket=0.
 var at:Vector2=s.at if s.has("at") else Vector2(g.townsfolk.places[s.town].at.x,g.townsfolk.places[s.town].at.z)
 parts.clear()
 steps=0
 path=along(g,at) if s.has("road") else []
 g.sky.reset(s.get("hour",10.),s.get("sky","clear"))
 g.camera_mode=g.CameraMode.NOSE if s.has("eye") else g.CameraMode.CHASE
 pose(g,0.)
 g.craft.reset_physics_interpolation()
 g.full_world.refresh(g.craft.position,100)
 g.update_view(0.)
 g.forest.stream(g,g.cam.position,1000)
 g.meadow.stream(g,g.craft.position,1000)

# The stretch of road that comes closest to a point: [place, metres from the start].
func along(g,at:Vector2) -> Array:
 var best=INF
 var found=[0,0]
 var courses:Array=g.roads.courses
 for k in courses.size():
  var line:PackedVector2Array=courses[k][0]
  if line.size()<60: continue
  for i in range(0,line.size(),4):
   var gap=line[i].distance_squared_to(at)
   if gap<best:
    best=gap
    found=[k,i]
 var line:PackedVector2Array=courses[found[0]][0]
 var on=1 if found[1]<line.size()/2 else -1
 var list=[]
 var far=0.
 var i:int=found[1]
 while i>=0 and i<line.size() and far<130.:
  if not list.is_empty(): far+=line[i].distance_to(list[-1][0])
  list.append([line[i],far])
  i+=on
 return list

func place_at(t:float) -> Vector2:
 var s=plot()
 var gone=t*float(s.get("pace",PACE))
 if path.is_empty():
  var turn:float=gone/s.turn
  return s.at+Vector2(sin(turn),cos(turn))*s.turn
 gone=minf(gone,path[-1][1]-.1)
 for i in range(1,path.size()):
  if path[i][1]>=gone:
   return path[i-1][0].lerp(path[i][0],(gone-path[i-1][1])/maxf(.01,path[i][1]-path[i-1][1]))
 return path[-1][0]

func pose(g,t:float):
 var s=plot()
 var p=place_at(t)
 var ahead=place_at(t+.35)
 if ahead.distance_to(p)<.01: ahead=p+(p-place_at(t-.35))
 var ground=0.
 # High ground ahead lifts the flight early and gently.
 for k in 5 if not s.has("eye") else 1:
  var q=place_at(t+k*.3)
  ground=maxf(ground,maxf(g.height(q.x,q.y),g.roads.deck(q)))
 var y:float=ground+s.rise
 if t>0.: y=lerpf(g.craft.position.y,y,.05 if not s.has("eye") else .25)
 var way=(ahead-p).normalized()
 g.craft.position=Vector3(p.x,y,p.y)
 g.craft.rotation=Vector3(0.,atan2(-way.x,-way.y),0.)
 g.camera_heading=g.craft.rotation.y
 g.speed=Vector3(way.x,0.,way.y)*(float(s.get("pace",PACE)) if step==FLY else 0.)

# In place of the pilot's hands, once for every step of the game.
func fly(g,dt:float):
 g.hp=100.
 g.fuel=100.
 g.hit=0.
 if started!=0: steps+=1
 if step!=FLY: return
 if started!=0: clock+=dt
 pose(g,minf(clock,seconds()))
 if not plot().has("fight"): return
 rocket-=dt
 if rocket>0.: return
 # A rocket twice a second, at the guns first and the yard after that.
 rocket=.45
 var goal:Vector3=Vector3(SCENES[scene].at.x,0.,SCENES[scene].at.y)+Vector3(randf_range(-28.,28.),0.,randf_range(-28.,28.))
 goal.y=g.height(goal.x,goal.z)
 var target=null
 for site in g.hostiles.sites.values():
  for u in site.units: if target==null and u.hp>0 and u.node.position.distance_to(g.craft.position)<130.: target=u
 if target: goal=target.node.position+Vector3.UP*target.aim
 g.weapons.launch(g.craft,goal,target,true)

# ---- Measuring ----

# The game's own code between two marks belongs to this frame.
func open():
 mark=Time.get_ticks_usec()
 point=mark

# One part of the code is done. What it took since the last one counts for it.
func lap(part:String):
 var now=Time.get_ticks_usec()
 if started!=0: parts[part]=parts.get(part,0)+now-point
 point=now

func shut(): spent+=Time.get_ticks_usec()-mark

func tick(g):
 if not running(): return
 var now=Time.get_ticks_usec()
 var waited=(now-since)*.000001
 g.hud.queue_redraw()
 if started==0:
  spent=0
  if waited*hurry<(WARM if step==FLY else float(TRIALS[trial][2]) if trial>=0 else .5): return
  started=now
  last=now
  return
 var view=g.get_viewport().get_viewport_rid()
 var ms=(now-last)*.001
 last=now
 var chip=RenderingServer.viewport_get_measured_render_time_gpu(view)
 var drawing=RenderingServer.viewport_get_measured_render_time_cpu(view)+RenderingServer.get_frame_setup_time_cpu()
 frames.append([ms,spent*.001,drawing,chip,clock])
 spent=0
 calls+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 triangles+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
 if (now-started)*.000001<(seconds() if step==FLY else HOLD/hurry): return
 if step==FLY: land(g)
 else: weigh(g)

func median(list:Array,key:int) -> float:
 var values=list.map(func(f): return f[key])
 values.sort()
 return values[values.size()/2]

# One scene is done.
func land(g):
 rows.append(sum(plot().name))
 if scene+1<SCENES.size():
  enter(g,scene+1)
  return
 # Back to the slowest moment of the slowest scene, to see what costs so much there.
 var slow=slowest()
 scene=slow
 step=TRY
 arrange()
 trial=order[0]
 enter(g,slow)
 clock=rows[slow].worst
 pose(g,clock)
 g.craft.position.y=maxf(g.height(g.craft.position.x,g.craft.position.z),0.)+plot().rise
 g.craft.reset_physics_interpolation()
 g.update_view(0.)
 g.forest.stream(g,g.cam.position,1000)
 g.meadow.stream(g,g.craft.position,1000)

func sum(name:String) -> Dictionary:
 var all=frames.map(func(f): return f[0])
 var total:float=all.reduce(func(a,b): return a+b,0.)
 var sorted=all.duplicate()
 sorted.sort()
 var worst=sorted.slice(-maxi(1,ceili(sorted.size()*.01)))
 var middle:float=sorted[sorted.size()/2]
 var count=frames.size()
 # The half second with the most work in it.
 var spot=0.
 var most=-1.
 for i in range(0,count,4):
  var until=i
  var work=0.
  while until<count and frames[until][4]<frames[i][4]+.5:
   work+=minf(frames[until][0],middle*2.5)
   until+=1
  work/=maxi(1,until-i)
  if work>most and frames[i][4]<=frames[-1][4]-.25:
   most=work
   spot=frames[i][4]+.25
 return {"name":name,"fps":1000.*count/total,"low":1000./(worst.reduce(func(a,b): return a+b,0.)/worst.size()),"longest":sorted[-1],"middle":middle,
  "stalls":all.filter(func(v): return v>50. and v>middle*2.5).size(),
  "game":median(frames,1),"drawing":median(frames,2),"chip":median(frames,3),"worst":spot,"steps":float(steps)/count,"parts":shares(count),
  "calls":roundi(calls/count),"triangles":roundi(triangles/count),"memory":roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.)}

# The parts of the code that take longest, in milliseconds for each frame.
func shares(count:int) -> Array:
 var list=parts.keys().map(func(k): return [k,parts[k]*.001/count])
 list.sort_custom(func(a,b): return a[1]>b[1])
 return list

func slowest() -> int:
 var found=0
 for i in rows.size(): if rows[i].middle>rows[found].middle and not SCENES[i].has("again"): found=i
 return found

# How long the slower half of the phone takes for a frame, also when the screen holds the speed down.
func work(row) -> float:
 var busy=maxf(row.chip,row.game+row.drawing)
 return row.middle if row.chip<=.05 else clampf(busy,row.middle*.3,row.middle)

func cause(row) -> String:
 var code:float=row.game+row.drawing
 if row.chip>.05 and row.chip>=code or row.chip<=.05 and row.middle>code*1.35+2.: return "Graphics chip"
 return "Game code" if row.game>=row.drawing else "Number of objects"

# The options one by one, with the spot as it is before, between and after them.
func arrange():
 order=[-1]
 for i in TRIALS.size():
  if lower(TRIALS[i][0])==before[TRIALS[i][0]]: continue
  order.append(i)
  if order.size()%(BASES+1)==0: order.append(-1)
 if order[-1]>=0: order.append(-1)
 tries=[]

# One measurement at the slowest spot is done. Then the next goes down a step.
func weigh(g):
 tries.append([trial,median(frames,3),median(frames,1)+median(frames,2),median(frames,0)])
 if tries.size()>=order.size():
  g.preferences.values=before.duplicate()
  g.preferences.apply(g)
  settle_costs()
  finish(g)
  return
 trial=order[tries.size()]
 g.preferences.values=before.duplicate()
 var id:String=TRIALS[trial][0] if trial>=0 else ""
 if id!="": g.preferences.values[id]=lower(id)
 g.preferences.apply(g)
 Engine.max_fps=0
 g.forest.stream(g,g.cam.position,1000)
 g.meadow.stream(g,g.craft.position,1000)
 started=0
 since=Time.get_ticks_usec()
 frames.clear()
 calls=0.
 triangles=0.

# One odd measurement of the spot as it is must not spoil the options around it.
func steady(key:int):
 var at=range(tries.size()).filter(func(i): return tries[i][0]<0)
 if at.size()<3: return
 var was=at.map(func(i): return tries[i][key])
 for k in range(1,at.size()-1):
  var three=was.slice(k-1,k+2)
  three.sort()
  tries[at[k]][key]=three[1]
 # The first and the last have one neighbour. They may differ as much as the next two do, or by 6%.
 for end in [[0,1,2],[-1,-2,-3]]:
  var near:float=tries[at[end[1]]][key]
  var room=maxf(absf(near-tries[at[end[2]]][key]),near*.06)
  tries[at[end[0]]][key]=clampf(was[end[0]],near-room,near+room)

# Every option is held against the two nearest measurements of the spot as it is.
func settle_costs():
 costs={}
 savings={}
 for key in [1,2,3]: steady(key)
 for half in 2:
  var list=tries.filter(func(t): return t[0]<0).map(func(t): return t[half+1])
  list.sort()
  bases[half]=list[list.size()/2]
 # Phones that do not time their chip only give the whole frame.
 var whole:bool=bases[0]<=.05
 var late=0 if bases[0]>=bases[1] or whole else 1
 base=bases[late] if not whole else median(tries.filter(func(t): return t[0]<0),3)
 for i in tries.size():
  if tries[i][0]<0: continue
  var from=i-1
  var to=i+1
  while tries[from][0]>=0: from-=1
  while tries[to][0]>=0: to+=1
  var both=[]
  for k in [1,2,3]: both.append(maxf(0.,lerpf(tries[from][k],tries[to][k],float(i-from)/(to-from))-tries[i][k]))
  var id:String=TRIALS[tries[i][0]][0]
  savings[id]=both.slice(0,2)
  costs[id]=both[2] if whole else both[late]

# One step down for an option. The same value means it cannot go lower.
func lower(id:String) -> int:
 if id=="scale": return maxi(40,before.scale-15)
 return maxi(0,before[id]-1)

func goal() -> float:
 var screen=DisplayServer.screen_get_refresh_rate()
 return minf([30.,60.,90.,120.][before.fps],screen if screen>0. else 60.)

func finish(g):
 step=DONE
 g.hud.queue_redraw()
 DisplayServer.window_set_vsync_mode(vsync)
 judge(g.preferences)
 report=write(g)
 var out=FileAccess.open(file,FileAccess.WRITE) if file!="" else null
 if out: out.store_string(report)

# ---- What it means ----

func judge(preferences):
 plan={}
 notes=[]
 var target=1000./goal()
 var slow=rows[slowest()]
 var bad=rows.filter(func(r): return r.fps<goal()*.93)
 if bad.is_empty(): notes.append("Every region holds %d FPS."%roundi(goal()))
 elif bad.size()==rows.size(): notes.append("Every region is below %d FPS."%roundi(goal()))
 else: notes.append("%d of %d places fall below %d FPS."%[bad.size(),rows.size(),roundi(goal())])
 notes.append("Slowest: %s, %d FPS. Held back by: %s."%[slow.name,roundi(slow.fps),cause(slow).to_lower()])
 var jumpy=rows.filter(func(r): return r.stalls>0)
 if not jumpy.is_empty():
  jumpy.sort_custom(func(a,b): return a.longest>b.longest)
  notes.append("Short freezes in %s. The longest is %d ms, in %s."%["1 place" if jumpy.size()==1 else "%d places"%jumpy.size(),roundi(jumpy[0].longest),jumpy[0].name])
 for i in rows.size():
  if not SCENES[i].has("again"): continue
  var first=rows[SCENES[i].again]
  var loss=1.-rows[i].fps/first.fps
  if loss>.12: notes.append("The phone lost %d%% of its speed as it got warm."%roundi(loss*100.))
 # The options that save most come first, until the slowest place is fast enough.
 var ranked=costs.keys().filter(func(id): return costs[id]>maxf(.25,base*.02))
 ranked.sort_custom(func(a,b): return costs[a]>costs[b])
 if not ranked.is_empty():
  var words=ranked.slice(0,3).map(func(id): return "%s %.1f ms"%[title(id).to_lower(),costs[id]])
  notes.append("One step down there saves: %s."%", ".join(words))
 var need=maxf(work(slow),base)-target*.94
 for id in ranked:
  if need<=0. or plan.size()>=5: break
  plan[id]=lower(id)
  need-=costs[id]
 var level:int=level_of(preferences)
 if plan.is_empty() and bad.is_empty() and level<3 and rows.all(func(r): return work(r)<target*.58):
  plan["quality"]=level+1
  notes.append("There is room to spare. Try %s."%["LOW","MEDIUM","HIGH","ULTRA"][level+1])
 elif plan.is_empty() and not bad.is_empty(): notes.append("The graphics options make little difference here. Please send the report.")
 elif need>0.: notes.append("These changes help, but this phone may still drop below %d FPS."%roundi(goal()))

func level_of(preferences) -> int:
 for i in preferences.PRESETS.size(): if preferences.PRESETS[i].keys().all(func(id): return before[id]==preferences.PRESETS[i][id]): return i
 return 9

func title(id:String) -> String:
 if id=="quality": return "Quality"
 for t in TRIALS: if t[0]==id: return t[1]
 return id

func setting(preferences,id:String,value:int) -> String:
 if id=="quality": return ["LOW","MEDIUM","HIGH","ULTRA"][value]
 var option=preferences.find(id)
 return option.choices[value] if option.has("choices") else "%d%%"%value

func write(g) -> String:
 var p=g.preferences
 var text="TIDEHAWK PERFORMANCE TEST\n%s\n%s, %s, %s %s\n"%[g.release_label(0),OS.get_model_name(),RenderingServer.get_video_adapter_name(),OS.get_name(),OS.get_version()]
 var screen=DisplayServer.window_get_size()
 text+="Screen %dx%d at %d Hz, goal %d FPS\n"%[screen.x,screen.y,roundi(DisplayServer.screen_get_refresh_rate()),roundi(goal())]
 text+="The 3D world is drawn at %dx%d and the display on top at the size of the screen\n"%[roundi(screen.x*before.scale*.01),roundi(screen.y*before.scale*.01)]
 var chosen=[]
 for id in ["scale","fps","shadows","plants","grass","water","corners","beams","bloom","halos","haze","flare","focus","smooth","effects"]: chosen.append("%s %s"%[id,setting(p,id,before[id])])
 text+="Settings: "+", ".join(chosen)+"\n\n"
 text+="%-24s %6s %6s %8s %6s %6s %6s %7s %7s %6s  %s\n"%["place","fps","1% low","longest","game","draw","chip","calls","ktris","MB","held back by"]
 for r in rows: text+="%-24s %6.1f %6.1f %8.1f %6.1f %6.1f %6.1f %7d %7d %6d  %s%s\n"%[r.name,r.fps,r.low,r.longest,r.game,r.drawing,r.chip,r.calls,r.triangles/1000,r.memory,cause(r),", %d freezes"%r.stalls if r.stalls>0 else ""]
 text+="\nGame code by part, in ms for each frame (and steps of the game for each frame):\n"
 for r in rows: text+="  %-24s %4.1f  %s\n"%[r.name,r.steps,", ".join(r.parts.slice(0,5).map(func(p): return "%s %.1f"%[p[0],p[1]]))]
 text+="\nOne step down at the slowest spot (%s). As it is: chip %.1f ms, code and drawing %.1f ms.\n"%[rows[slowest()].name,bases[0],bases[1]]
 for id in costs: text+="  %-20s chip %5.1f   code %5.1f\n"%[title(id),savings[id][0],savings[id][1]]
 text+="\n"+"\n".join(notes)+"\n"
 if not plan.is_empty(): text+="Advice: "+", ".join(plan.keys().map(func(id): return title(id)+" to "+setting(p,id,plan[id])))+"\n"
 return text

# ---- Buttons ----

func button(g,i:int) -> Rect2:
 var wide=(g.hud.size.x-48.-24.)/3.
 return Rect2(24.+i*(wide+12.),g.hud.size.y-82.,wide,58.)

func buttons() -> Array: return [["use","USE THIS ADVICE","A"],["copy","COPIED" if copied else "COPY REPORT","X"],["leave","CLOSE","B"]] if not plan.is_empty() else [["copy","COPIED" if copied else "COPY REPORT","X"],["leave","CLOSE","B"]]

func input(g,e,tap):
 var joy=e.button_index if e is InputEventJoypadButton and e.pressed else -1
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
 var does=""
 if step==DONE and not interrupted:
  var list=buttons()
  for i in list.size(): if tap and button(g,i).has_point(e.position): does=list[i][0]
  if (joy==JOY_BUTTON_A or key in [KEY_ENTER,KEY_SPACE]) and not plan.is_empty(): does="use"
  if joy==JOY_BUTTON_X or key==KEY_C: does="copy"
 if (tap and e.position.x>g.hud.size.x-185. and e.position.y<80.) or key==KEY_ESCAPE or joy==JOY_BUTTON_B: does="leave"
 match does:
  "use":
   g.preferences.values=before.duplicate()
   for id in plan: g.preferences.put(g,id,plan[id])
   g.preferences.save()
   leave(g)
  "copy":
   DisplayServer.clipboard_set(report)
   copied=true
   g.hud.queue_redraw()
  "leave":
   g.preferences.values=before.duplicate()
   leave(g)

func leave(g):
 DisplayServer.window_set_vsync_mode(vsync)
 restart.call(g)

var restart=func(g): g.get_tree().reload_current_scene.call_deferred()

# ---- Display ----

func tone(fps:float) -> Color: return Color("6fdc8c") if fps>=goal()*.93 else (Color("ffcf5c") if fps>=goal()*.6 else Color("ff7a5c"))

func draw(g):
 var h=g.hud
 var a=g.atlas
 var size:Vector2=h.size
 if running():
  h.draw_rect(Rect2(0,0,size.x,80),INK)
  var part=scene+1 if step==FLY else SCENES.size()
  var words="%d of %d     %s"%[part,SCENES.size(),plot().name] if step==FLY else "Slowest place: %s     Trying %s"%[plot().name,TRIALS[trial][1].to_lower()+" one step lower" if trial>=0 else "it as it is"]
  a.write(g,Vector2(30.,34.),"PERFORMANCE TEST",17,g.BLUE,false,a.bold)
  a.write(g,Vector2(30.,64.),words,22,Color.WHITE)
  var done=(rows.size()+(0. if step==FLY else 3.*tries.size()/maxi(1,order.size())))/(SCENES.size()+3.)
  h.draw_rect(Rect2(0,80,size.x,5),Color("17323b"))
  h.draw_rect(Rect2(0,80,size.x*clampf(done,0.,1.),5),g.GOLD)
  if step==FLY and frames.size()>12:
   var recent=frames.slice(-12)
   var fps=12000./maxf(.1,recent.reduce(func(s,f): return s+f[0],0.))
   a.write(g,Vector2(size.x-400.,54.),"%d FPS"%roundi(fps),30,tone(fps),false,a.bold)
  a.button(g,Rect2(size.x-175.,14.,155.,52.),"EXIT","B",TILE,Color.WHITE)
  return
 h.draw_rect(Rect2(Vector2.ZERO,size),INK)
 a.write(g,Vector2(26.,46.),"PERFORMANCE TEST",28,Color.WHITE,false,a.bold)
 a.write(g,Vector2(390.,44.),"%s   /   %s   /   goal %d FPS"%[OS.get_model_name(),RenderingServer.get_video_adapter_name(),roundi(goal())],15,Color("a9bbc0"))
 if interrupted:
  a.write(g,Vector2(26.,200.),"The test was interrupted. Close it and start again.",25)
  a.button(g,Rect2(size.x-175.,14.,155.,52.),"CLOSE","B",TILE,Color.WHITE)
  return
 var side=408.
 var wide=size.x-48.-side-16.
 var xs=[.36,.50,.645,.79]
 for i in 4: a.write(g,Vector2(24.+wide*xs[i],92.),["FPS","1% low","Longest","Held back by"][i],15,g.BLUE,false,a.bold)
 var pitch=minf(42.,(size.y-104.-104.)/rows.size())
 for j in rows.size():
  var r=rows[j]
  var y=104.+j*pitch
  var slow=j==slowest()
  h.draw_rect(Rect2(24.,y,wide,pitch-4.),TILE if slow else Color("112d36"))
  h.draw_rect(Rect2(24.,y,5.,pitch-4.),tone(r.fps))
  var base_line=y+pitch*.5+4.
  a.write(g,Vector2(42.,base_line),r.name,17,Color.WHITE,false,a.bold if slow else null)
  a.write(g,Vector2(24.+wide*xs[0],base_line),"%d"%roundi(r.fps),18,tone(r.fps),false,a.bold)
  a.write(g,Vector2(24.+wide*xs[1],base_line),"%d"%roundi(r.low),17,tone(r.low*1.25))
  a.write(g,Vector2(24.+wide*xs[2],base_line),"%d ms"%roundi(r.longest),17,Color("ff7a5c") if r.stalls>0 else Color("d6e1e4"))
  a.write(g,Vector2(24.+wide*xs[3],base_line),cause(r),15,Color("d6e1e4"))
 var box=Rect2(size.x-24.-side,74.,side,size.y-74.-96.)
 a.plate(g,box,Color("123641"),Color(g.BLUE,.35))
 var y=box.position.y+14.
 for note in notes: y+=g.preferences.paragraph(g,note,Vector2(box.position.x+18.,y),side-36.,16)+9.
 if not plan.is_empty():
  y+=20.
  a.write(g,Vector2(box.position.x+18.,y),"ADVICE",17,g.GOLD,false,a.bold)
  y+=8.
  for id in plan: y+=g.preferences.paragraph(g,"%s:  %s"%[title(id),setting(g.preferences,id,plan[id])],Vector2(box.position.x+18.,y),side-36.,17,Color.WHITE)+4.
 var list=buttons()
 for i in list.size(): a.button(g,button(g,i),list[i][1],list[i][2],g.GOLD if list[i][0]=="use" else TILE,INK if list[i][0]=="use" else Color.WHITE)
