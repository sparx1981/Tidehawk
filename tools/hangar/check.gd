extends SceneTree

func _initialize():
 call_deferred("run")

func press(g,button):
 var e=InputEventJoypadButton.new()
 e.pressed=true
 e.button_index=button
 g._input(e)

func tap(g,pos):
 var e=InputEventScreenTouch.new()
 e.pressed=true
 e.position=pos
 g._input(e)
 e.pressed=false
 g._input(e)

func store_at(path,data):
 var f=FileAccess.open(path,FileAccess.WRITE)
 f.store_string(JSON.stringify(data))
 f.close()

func run():
 var g=load("res://main.tscn").instantiate()
 var path="user://hangar-%d.json"%Time.get_ticks_usec()
 g.checkpoint_path=path
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 var z=g.world_zones
 var h=g.hangar
 assert(h.crates.size()==3 and h.at_base(g))
 press(g,JOY_BUTTON_RIGHT_SHOULDER)
 press(g,JOY_BUTTON_A)
 assert(h.opened and not h.confirming and z.installed.is_empty())
 press(g,JOY_BUTTON_B)
 assert(not h.opened and g.state=="TIDEHAWK")
 var legacy={"version":6,"rescued":1,"completed":false,"discovered":z.discovered,"waypoint":[-110,14]}
 store_at(path,legacy)
 g.restore_checkpoint()
 assert(z.credits(1)==2000 and z.waypoint==Vector2(-110,19))
 assert(h.blocked(g,"composite")=="NEED BLUEPRINT")
 print("PASS v6 backfill, old beacon waypoint, missing credits and blueprint checks")
 g.state=""
 for i in h.crates.size():
  var p=h.crates[i].position
  var q=z.CACHE_POINTS[i]
  print("Cache ",i," surface ",p," clearance ",g.flight_surface(q)-p.y)
  assert(p.y>0. and g.flight_surface(q)-p.y<4.)
  g.craft.position=p+Vector3.UP*15.
  g.mission(2.)
  assert(z.found_caches.has(z.CACHE_IDS[i]) and h.hold==0.)
  g.craft.position=p+Vector3.UP*5.
  g.mission(.9)
  assert(h.hold>.8)
  g.speed=Vector3.RIGHT*4.
  g.mission(.1)
  g.speed=Vector3.ZERO
  assert(h.hold==0.)
  g.state="WORLD MAP"
  g.regional_chart=true
  g.reset_chart_view()
  for j in i+1: press(g,JOY_BUTTON_LEFT_STICK)
  assert(g.chart_cursor==q and h.selected_cache(g)==i)
  g.select_chart_rank(0)
  tap(g,g.chart_screen(q))
  assert(g.chart_cursor==q)
  press(g,JOY_BUTTON_X)
  assert(z.waypoint==q)
  if i==1: z.waypoint=Vector2.ONE
  g.state=""
  if i==0:
   g.checkpoint_path=path+"/invalid"
   g.mission(2.)
   assert(z.waypoint==q and z.blueprints()==0 and h.crates[i].visible)
   g.checkpoint_path=path
  g.mission(1.)
  assert(h.crates[i].visible)
  g.mission(.7)
  g.mission(2.)
  assert(z.credits(1)==2000+350*(i+1) and z.blueprints()==i+1 and not h.crates[i].visible)
  assert(z.waypoint==Vector2.ONE if i==1 else z.waypoint==null)
 print("PASS three cache locations, proximity, hover resets, failed save, chart input and one-time rewards")
 g.state="PAUSED"
 tap(g,h.button().get_center())
 tap(g,h.row(g,0).get_center())
 assert(h.opened and not h.confirming and h.blocked(g,"cooling")=="HQ ONLY")
 g.craft.position=g.HOME+Vector3.UP*5.
 tap(g,h.row(g,0).get_center())
 assert(h.confirming)
 press(g,JOY_BUTTON_B)
 assert(h.opened and not h.confirming and z.credits(1)==3050)
 g.checkpoint_path=path+"/invalid"
 for i in 2: press(g,JOY_BUTTON_A)
 assert(z.installed.is_empty() and z.credits(1)==3050)
 g.checkpoint_path=path
 for i in 3: tap(g,h.row(g,0).get_center())
 assert(z.credits(1)==2450)
 press(g,JOY_BUTTON_DPAD_DOWN)
 for i in 2: press(g,JOY_BUTTON_A)
 press(g,JOY_BUTTON_B)
 assert(not h.opened and g.state=="PAUSED")
 assert(z.credits(1)==1250 and z.blueprints()==2)
 z.installed.clear()
 z.collected_caches.clear()
 h.crates[0].show()
 g.restore_checkpoint()
 assert(z.credits(1)==1250 and z.blueprints()==2 and not h.crates[0].visible)
 print("PASS HQ lock, two-step confirmation, cancel, write failure rollback, purchase and persistence")
 g.state=""
 g.trigger_buffer=.4
 g.controls(.016)
 assert(is_equal_approx(g.cooldown,.09))
 var shell=Node3D.new()
 g.add_child(shell)
 shell.position=g.craft.position
 g.shots.append([shell,Vector3.ZERO,2.])
 g.combat(.016)
 assert(g.hp==94)
 print("PASS live cannon interval and reduced flak damage")
 var data=JSON.parse_string(FileAccess.get_file_as_string(path))
 data.credits=999999
 data.blueprints=999
 store_at(path,data)
 assert(not z.read_checkpoint(path).is_empty() and z.credits(1)==1250 and z.blueprints()==2)
 data.collected_caches.append(z.CACHE_IDS[0])
 store_at(path,data)
 assert(z.read_checkpoint(path).is_empty() and z.credits(1)==1250)
 data.collected_caches=[]
 store_at(path,data)
 assert(z.read_checkpoint(path).is_empty())
 g.stage=3
 g.sortie_complete=true
 z.surveyed=1
 g.speed=Vector3.ZERO
 g.craft.position=Vector3(-110,6,14)
 g.update_survey(2.)
 assert(z.surveyed==1)
 var point=g.goal()
 assert(point.x==-110. and point.z==19. and g.map_marker(5)==g.chart_screen(Vector2(-110,19)))
 assert(g.get_node("RedBarnFlats").get_child(0).position.is_equal_approx(point+Vector3.UP*.08))
 g.craft.position=point+Vector3.UP*5.
 g.update_survey(2.)
 assert(z.surveyed==2)
 print("PASS relocated survey marker, visible model, mission target and hover radius")
 var complete=g.WorldZones.new()
 for pair in complete.EMPLACEMENTS:
  for id in pair: complete.destroyed[id]=true
 complete.destroyed["unknown"]=true
 complete.mistfall_rescued=true
 complete.ironclad_supplied=true
 complete.cloudspire_links=complete.CLOUDSPIRE_ONLINE
 complete.port_legs=complete.PORT_LEG_COUNT
 complete.citadel_stops=complete.CITADEL_COMPLETE
 complete.survey_delivered=true
 complete.collected_black_boxes[complete.DUSTBOWL_RECORDER]=true
 assert(complete.credits(3)==10000)
 print("PASS liberation, AA, black box and six contract totals")
 DirAccess.remove_absolute(path)
 print("PASS malformed saves rejected before mutation and stale balances recomputed")
 g.queue_free()
 await process_frame
 quit()
