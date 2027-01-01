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
 var path="user://heron-%d.json"%Time.get_ticks_usec()
 g.checkpoint_path=path
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 var z=g.world_zones
 var t=g.trial
 var h=g.hangar
 var old={"version":7,"rescued":1,"completed":false,"discovered":z.discovered,
  "found_caches":[],"collected_caches":[],"installed":["cooling"]}
 store_at(path,old)
 g.restore_checkpoint()
 assert(z.credits(g.stage)==1400 and z.loadout.extra==["cooling"] and z.modules=={"cooling":1} and z.run_best_ms==0)
 assert(h.blocked(g,"high_ground")=="WIN HERON RUN")
 g.atlas.open(g)
 var focus_key=InputEventKey.new()
 focus_key.pressed=true
 focus_key.keycode=KEY_T
 g._input(focus_key)
 assert(t.selected(g))
 g.atlas.settle()
 for i in t.COUNT: assert(g.hud.get_rect().has_point(g.atlas.screen(g,Vector2(t.centers[i].x,t.centers[i].z))))
 # The list row and the symbol on the map lead to the same place.
 g.atlas.select(g,0)
 g.atlas.panel="places"
 for row in g.atlas.places():
  if row.get("extra","")=="run": tap(g,row.rect.get_center())
 assert(t.selected(g) and g.atlas.panel=="")
 g.atlas.settle()
 g.atlas.select(g,0)
 tap(g,g.atlas.screen(g,t.start()))
 assert(t.selected(g))
 press(g,JOY_BUTTON_X)
 assert(z.waypoint==t.start())
 g.state=""
 print("PASS v7 perk migration, locked reward and map focus by key, list, touch and waypoint")
 var gate=t.centers[0]
 var normal=t.normals[0]
 assert(t.crossing(gate+normal,gate-normal)<0.)
 assert(t.crossing(gate-normal+Vector3.UP*8.,gate+normal+Vector3.UP*8.)<0.)
 assert(is_equal_approx(t.crossing(gate-normal,gate+normal*3.),.25))
 g.craft.position=gate+normal
 t.advance(g,gate-normal,.1)
 assert(t.index==1 and absf(t.elapsed-.05)<.001)
 g.state="PAUSED"
 g._physics_process(5.)
 assert(absf(t.elapsed-.05)<.001)
 g.state=""
 g.craft.position=t.centers[2]
 t.advance(g,t.centers[2]+Vector3.RIGHT,.1)
 assert(t.index==1)
 g.craft.position=g.HOME
 t.advance(g,gate,2.9)
 assert(t.outside>2. and t.index==1)
 t.advance(g,gate,.2)
 assert(t.index==0 and t.notice.begins_with("LEFT"))
 g.craft.position=gate+normal
 t.advance(g,gate-normal,.1)
 t.advance(g,gate,t.LIMIT)
 assert(t.index==0 and t.notice.begins_with("TIME UP") and not z.run_best_ms)
 print("PASS gate direction, swept collision, missed gate, pause, grace and timeout")
 # Drive the same 60 Hz movement and altitude-following code used during play.
 g.craft.position=gate-normal*14.
 g.speed=Vector3.ZERO
 var reached=0
 for frame in 1200:
  var prev=g.craft.position
  var delta=t.centers[t.index]-prev
  var axis=Vector2(-1.,clampf(delta.z*.35,-1.,1.)).normalized()*.63
  g.advance_flight(axis,1./60.)
  t.advance(g,prev,1./60.)
  if t.index>reached:
   reached=t.index
   print("Through ",reached," at ",g.craft.position)
  if z.run_best_ms>0: break
 print("Time ms ",z.run_best_ms," reached ",reached," last ",g.craft.position," ",t.notice)
 assert(z.run_best_ms>0 and z.run_best_ms<18000 and reached==7 and t.index==0)
 assert(z.loadout.extra==["cooling"] and z.grade("high_ground")==1 and h.blocked(g,"high_ground")=="HQ ONLY")
 assert(z.waypoint==t.start())
 var best=z.run_best_ms
 t.elapsed=17.
 t.finish(g)
 assert(z.run_best_ms==best and z.credits(g.stage)==1400)
 t.elapsed=5.
 t.finish(g)
 assert(z.run_best_ms==5000)
 print("PASS playable flight path, personal best, no repeat credits and preserved waypoint")
 g.craft.position=g.HOME+Vector3.UP*5.
 g.speed=Vector3.ZERO
 g.state="PAUSED"
 press(g,JOY_BUTTON_RIGHT_SHOULDER) # Open on Aircraft, then pass Ammo.
 for i in 2: press(g,JOY_BUTTON_RIGHT_SHOULDER)
 press(g,JOY_BUTTON_DPAD_DOWN)
 assert(h.item()=="high_ground")
 press(g,JOY_BUTTON_A)
 assert(z.loadout.extra==["cooling","high_ground"])
 tap(g,h.row(g,0).get_center())
 tap(g,h.fit_rect(g).get_center())
 assert(z.loadout.extra==["high_ground"] and z.credits(g.stage)==1400)
 press(g,JOY_BUTTON_B)
 z.loadout.extra=[]
 g.restore_checkpoint()
 assert(z.loadout.extra==["high_ground"] and z.modules=={"cooling":1} and z.run_best_ms==5000)
 var invalid=JSON.parse_string(FileAccess.get_file_as_string(path))
 invalid.run_best_ms=0
 store_at(path,invalid)
 assert(z.read_checkpoint(path).is_empty() and z.run_best_ms==5000)
 print("PASS HQ swaps, touch and gamepad, persistence and invalid unlock rejection")
 var target=g.guns[2]
 for check in [[7.999,false,1],[8.,false,2],[8.001,false,2],[9.,true,6]]:
  g.craft.position=target.node.position+Vector3(0,check[0],7.)
  var pending=target.pending
  g.weapons.launch(g.craft,target.node.position,target,check[1],g.cannon_power(target))
  print("Height delta %.9f, damage %d, pending %d"%[g.craft.position.y-target.node.position.y,g.weapons.missiles.back().damage,target.pending])
  assert(g.weapons.missiles.back().damage==check[2] and target.pending==pending+check[2])
 g.weapons.advance(2.)
 assert(g.weapons.missiles.is_empty() and target.pending==0)
 g.weapons.update_particles(3.)
 for player in g.weapons.sound_bank.values(): player.stop()
 g.engine.stop()
 await process_frame
 await process_frame
 print("PASS high and low cannon damage, rocket damage and pending hit accounting")
 DirAccess.remove_absolute(path)
 g.queue_free()
 await process_frame
 quit()
