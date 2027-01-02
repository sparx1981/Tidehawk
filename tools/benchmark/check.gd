extends SceneTree
# The performance test: it flies through every region with the game running, weighs the options, gives
# sensible advice and leaves the save and the settings alone.
# godot --headless --path . -s tools/benchmark/check.gd
const Bench=preload("res://benchmark.gd")
var g
var b
func _initialize(): call_deferred("run")

func tap(at:Vector2):
 var e=InputEventScreenTouch.new()
 e.pressed=true
 e.position=at
 g._input(e)

func run():
 g=load("res://main.tscn").instantiate()
 var save="user://check-benchmark-%d.json"%OS.get_process_id()
 g.checkpoint_path=save
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 await process_frame
 g.hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
 g.hud.size=Vector2(1280.,720.)
 whole()
 # A game in progress goes on file before the world is taken over for the test.
 g.stage=2
 g.preferences.put(g,"shadows",3)
 g.preferences.put(g,"fps",1)
 var mine=g.preferences.values.duplicate()
 tap(g.settings_button_rect().get_center())
 g.preferences.select_tab(1)
 tap(g.preferences.test_rect(g).get_center())
 b=g.benchmark
 assert(b and b.running() and g.state=="" and g.checkpoint_path=="" and Engine.max_fps==0)
 var kept:Dictionary=g.world_zones.read_checkpoint(save)
 assert(kept.rescued==2)
 b.hurry=14.
 b.file=""
 var seen={}
 var away=0
 var life=0
 var boxed=Time.get_ticks_msec()
 while b.running() and Time.get_ticks_msec()-boxed<75000:
  # People need a few moments to walk into the town, also on a busy computer.
  b.hurry=4. if b.step<Bench.DONE and b.scene<Bench.SCENES.size() and Bench.SCENES[b.scene].name=="Town and traffic" else 14.
  await process_frame
  if b.step==Bench.FLY:
   var s=b.plot()
   seen[b.scene]=true
   var ground:float=maxf(0.,g.height(g.craft.position.x,g.craft.position.z))
   if g.craft.position.y<ground+.4: away+=1
   if s.name=="Town and traffic": life=maxi(life,g.townsfolk.people.size()+g.townsfolk.cars.size())
   if s.has("hour"): assert(g.sky.hour>20. and g.sky.kind==s.sky)
  assert(g.state=="" and g.hp>0. and g.stage==3)
 assert(b.step==Bench.DONE,"stuck at %d, %d"%[b.scene,b.trial])
 assert(seen.size()==Bench.SCENES.size() and b.rows.size()==seen.size() and away==0 and life>0,str([seen.size(),away,life]))
 for id in mine: assert(g.preferences.values[id]==mine[id],id)
 for row in b.rows:
  assert(row.fps>0. and row.low<=row.fps+.1 and row.longest>=row.middle and row.game>0.,str(row))
 # Every option that could go lower was weighed.
 for t in Bench.TRIALS: assert(b.costs.has(t[0])==(b.lower(t[0])!=mine[t[0]]),t[0])
 assert("Port Sovereign" in b.report and "held back by" in b.report and b.report.count("\n")>40)
 # The report names the parts of the game's code, and they add up to no more than all of it.
 assert("Game code by part" in b.report and "plants" in b.report)
 for row in b.rows: assert(row.parts.size()>8 and row.steps>0.,str(row))
 for i in b.buttons().size():
  for k in i: assert(not b.button(g,i).intersects(b.button(g,k)))
 # Advice is used only when asked for.
 b.plan={"shadows":1}
 var closed=[0]
 b.restart=func(_g): closed[0]+=1
 tap(b.button(g,0).get_center())
 assert(closed[0]==1 and g.preferences.values.shadows==1)
 b.plan={}
 tap(b.button(g,1).get_center())
 for id in mine: assert(closed[0]==2 and g.preferences.values[id]==mine[id],id)
 DirAccess.remove_absolute(save)
 print("PASS a flight through %d places with people, enemies and storms, and %d options weighed"%[b.rows.size(),b.costs.size()])
 g.queue_free()
 await process_frame
 quit()

func row(fps:float,game:float,drawing:float,chip:float,longest=20.,stalls=0) -> Dictionary:
 return {"name":"","fps":fps,"low":fps*.8,"longest":longest,"middle":1000./fps,"stalls":stalls,"game":game,"drawing":drawing,"chip":chip,"worst":0.,"calls":900,"triangles":800000,"memory":700}

# What it makes of made-up phones.
func whole():
 var p=g.preferences
 p.put(g,"quality",2)
 var phone=Bench.new()
 phone.before=p.values.duplicate()
 var fill=func(one):
  phone.rows=[]
  for s in Bench.SCENES:
   var r=one.duplicate()
   r.name=s.name
   phone.rows.append(r)
 # Fast everywhere: the next level up.
 fill.call(row(120.,2.,1.5,6.))
 # A phone that gets warm, and one measurement that is far off, do not change what an option saves.
 phone.order=[-1,0,1,2,-1,3,4,5,-1,6,7,8,-1]
 var real=[6.,.5,4.,3.,2.,2.5,1.,0.,1.5]
 phone.tries=[]
 for i in phone.order.size():
  var t:int=phone.order[i]
  var chip:float=20.*(1.+.012*i)-(real[t] if t>=0 else 0.)+(14. if i==4 else 0.)
  phone.tries.append([t,chip,7.,chip+1.])
 phone.settle_costs()
 for t in real.size(): assert(absf(phone.costs[Bench.TRIALS[t][0]]-real[t])<1.1 and phone.savings[Bench.TRIALS[t][0]][1]==0.,"%s %s"%[Bench.TRIALS[t][0],phone.costs])
 assert(absf(phone.base-21.5)<2.)
 phone.costs={"shadows":1.}
 phone.base=6.
 phone.judge(p)
 assert(phone.plan=={"quality":3} and "holds 60 FPS" in phone.notes[0],str(phone.notes))
 # One slow city, and a weak graphics chip: the two options that save most.
 fill.call(row(60.,3.,2.,12.))
 phone.rows[9]=row(40.,4.,3.,25.)
 phone.rows[9].name="Citadel Core"
 phone.costs={"shadows":5.,"grass":.1,"scale":6.,"bloom":1.}
 phone.base=25.
 phone.judge(p)
 assert(phone.slowest()==9 and phone.cause(phone.rows[9])=="Graphics chip")
 assert(phone.plan.keys()==["scale","shadows"] and phone.plan.scale==85 and phone.plan.shadows==2,str(phone.plan))
 assert("Citadel Core" in phone.notes[1] and "1 of 13" in phone.notes[0],str(phone.notes))
 # Slow because of the game's own code: options cannot help, and it says so.
 fill.call(row(40.,19.,4.,7.))
 phone.costs={"shadows":.1}
 phone.base=23.
 phone.judge(p)
 assert(phone.cause(phone.rows[0])=="Game code" and phone.plan.is_empty() and "send the report" in phone.notes[-1],str(phone.notes))
 # No clock in the graphics chip: whatever the processor does not explain is the chip.
 assert(phone.cause(row(30.,4.,3.,0.))=="Graphics chip" and phone.cause(row(30.,6.,24.,0.))=="Number of objects")
 # Freezes and a warm phone are mentioned.
 fill.call(row(60.,3.,2.,12.))
 phone.rows[2].stalls=2
 phone.rows[2].longest=180.
 phone.rows[12].fps=42.
 phone.costs={}
 phone.judge(p)
 assert(phone.notes.any(func(n): return "180 ms" in n and "Wetlands" in n) and phone.notes.any(func(n): return "30%" in n),str(phone.notes))
 print("PASS advice for a fast phone, a weak graphics chip, slow game code, freezes and heat")
