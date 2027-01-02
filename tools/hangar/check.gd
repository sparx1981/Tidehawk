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

func pick(g,id:String):
 g.hangar.show_item(id)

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
 assert(h.opened and not h.confirming and z.modules.is_empty())
 press(g,JOY_BUTTON_B)
 assert(not h.opened and g.state=="TIDEHAWK")
 var legacy={"version":6,"rescued":1,"completed":false,"discovered":z.discovered,"waypoint":[-110,14]}
 store_at(path,legacy)
 g.restore_checkpoint()
 assert(z.credits(1)==2000 and z.waypoint==Vector2(-110,19))
 assert(h.blocked(g,"composite")=="NEEDS A BLUEPRINT")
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
  g.atlas.open(g)
  for j in i+1: press(g,JOY_BUTTON_LEFT_STICK)
  assert(g.atlas.cursor==q and h.selected_cache(g)==i)
  g.atlas.settle()
  g.atlas.select(g,0)
  tap(g,g.atlas.screen(g,q))
  assert(g.atlas.cursor==q)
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
 tap(g,h.tab_rect(2).get_center())
 tap(g,h.row(g,0).get_center())
 tap(g,h.buy_rect(g).get_center())
 assert(h.opened and h.item()=="cooling" and not h.confirming and h.blocked(g,"cooling")=="HQ ONLY")
 g.craft.position=g.HOME+Vector3.UP*5.
 # Looking at a part never spends anything.
 for i in 3: tap(g,h.row(g,0).get_center())
 assert(not h.confirming)
 tap(g,h.buy_rect(g).get_center())
 assert(h.confirming)
 press(g,JOY_BUTTON_B)
 assert(h.opened and not h.confirming and z.credits(1)==3050)
 g.checkpoint_path=path+"/invalid"
 for i in 2: press(g,JOY_BUTTON_A)
 assert(z.modules.is_empty() and z.loadout.extra.is_empty() and z.credits(1)==3050 and h.status.begins_with("Could not save"))
 g.checkpoint_path=path
 for i in 2: tap(g,h.buy_rect(g).get_center())
 assert(z.credits(1)==2450 and z.modules=={"cooling":1} and z.fitted("cooling"))
 press(g,JOY_BUTTON_DPAD_RIGHT)
 assert(h.item()=="composite")
 for i in 2: press(g,JOY_BUTTON_A)
 press(g,JOY_BUTTON_B)
 assert(not h.opened and g.state=="PAUSED")
 assert(z.credits(1)==1250 and z.blueprints()==2 and z.fitted("composite"))
 z.modules.clear()
 z.loadout=z.Armory.empty()
 z.collected_caches.clear()
 h.crates[0].show()
 g.restore_checkpoint()
 assert(z.credits(1)==1250 and z.blueprints()==2 and not h.crates[0].visible)
 assert(z.modules=={"cooling":1,"composite":1} and z.loadout.extra==["cooling"] and z.loadout.armor==["composite"])
 print("PASS HQ lock, two-step confirmation, cancel, write failure rollback, purchase and persistence")
 g.state=""
 g.trigger_buffer=.4
 g.townsfolk.heard.clear()
 g.controls(.016)
 assert(is_equal_approx(g.cooldown,.09))
 assert(g.townsfolk.heard.size()==2)   # The villagers hear the gun and where the round lands.
 var shell=Node3D.new()
 g.add_child(shell)
 shell.position=g.craft.position
 g.shots.append([shell,Vector3.ZERO,2.])
 g.combat(.016)
 assert(g.hp==94)
 print("PASS live cannon interval and reduced flak damage")
 loadouts(g,path)
 paint(g)
 fleet(g)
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
 assert(point.x==-110. and point.z==19. and g.atlas.marker(g,5)==g.atlas.screen(g,Vector2(-110,19)))
 assert(g.get_node("RedBarnFlats").get_child(0).position.is_equal_approx(point))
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
 catalogue(g)
 print("PASS malformed saves rejected before mutation and stale balances recomputed")
 g.queue_free()
 await process_frame
 quit()

# Fitting, swapping, levels and the numbers each part changes in flight.
func loadouts(g,path:String):
 var z=g.world_zones
 var h=g.hangar
 var kept=[z.modules.duplicate(),z.loadout.duplicate(true),z.run_best_ms,z.liberated.duplicate(),g.stage]
 var A=z.Armory
 g.weapons.advance(3.) # Rounds in the air keep the workshop shut.
 g.state="PAUSED"
 h.opened=true
 z.modules={"cooling":2,"splash":1,"racks":2,"ap":1,"emp":1}
 z.loadout=A.empty()
 g.checkpoint_path=""
 for id in ["cooling","splash"]:
  pick(g,id)
  tap(g,h.fit_rect(g).get_center())
 assert(z.loadout.extra==["cooling","splash"])
 # A third extra takes the place of the one fitted first, and says so.
 pick(g,"racks")
 press(g,JOY_BUTTON_A)
 assert(z.loadout.extra==["splash","racks"] and h.status=="Rocket racks fitted. Fast cooling came off to make room.")
 assert(z.power("cooling")==0 and z.power("racks")==2)
 g.rockets=12
 g.mission(.01)
 assert(g.rockets==12)
 press(g,JOY_BUTTON_A)
 assert(z.loadout.extra==["splash"] and g.rockets==8)
 # One kind of ammo at a time.
 pick(g,"ap")
 press(g,JOY_BUTTON_A)
 pick(g,"emp")
 press(g,JOY_BUTTON_A)
 assert(z.loadout.ammo==["emp"] and A.ammo(z)=="emp")
 # Tapping a slot opens what it holds, and an empty slot opens its shelf.
 tap(g,h.slot_rect(1).get_center())
 assert(h.item()=="splash")
 tap(g,h.slot_rect(3).get_center())
 assert(h.item()=="composite")
 tap(g,h.slot_rect(0).get_center())
 assert(h.item()=="emp")
 # Parts cannot be swapped away from base, or fitted before they are bought.
 g.craft.position+=Vector3(90.,0.,0.)
 press(g,JOY_BUTTON_A)
 assert(z.loadout.ammo==["emp"])
 g.craft.position=g.HOME+Vector3.UP*5.
 pick(g,"fire")
 tap(g,h.fit_rect(g).get_center())
 assert(z.loadout.ammo==["emp"])
 # A failed save leaves the old loadout on the aircraft.
 g.checkpoint_path=path+"/invalid"
 pick(g,"ap")
 press(g,JOY_BUTTON_A)
 assert(z.loadout.ammo==["emp"] and h.status.begins_with("Could not save"))
 g.checkpoint_path=""
 # High Ground comes from Heron Run. Later levels are bought.
 z.run_best_ms=0
 pick(g,"high_ground")
 assert(z.grade("high_ground")==0 and h.blocked(g,"high_ground")=="WIN HERON RUN")
 z.run_best_ms=9000
 for rank in [4,5,6,7]: z.liberated[rank]=true
 assert(z.grade("high_ground")==1)
 var before=z.credits(g.stage)
 press(g,JOY_BUTTON_X)
 press(g,JOY_BUTTON_A)
 assert(z.modules.high_ground==2 and z.credits(g.stage)==before-1200)
 # Level numbers reach the cannon, the rockets, the blast and the hull.
 z.modules={"cooling":3,"splash":3,"racks":3,"composite":3,"high_ground":2,"ap":2}
 z.loadout=A.empty()
 z.loadout.merge({"ammo":["ap"],"extra":["cooling","racks"],"armor":["composite"]},true)
 assert(is_equal_approx(A.value(z,"cooling",.13),.06) and A.rockets(z)==14 and is_equal_approx(A.plating(z),.6))
 assert(is_equal_approx(A.cannon(z,"tank",true),2.1) and is_equal_approx(A.cannon(z,"rifleman",true),1.))
 z.loadout.extra=["splash","high_ground"]
 assert(is_equal_approx(A.blast(z),5.6) and A.blast_damage(z)==6 and A.rockets(z)==8)
 assert(is_equal_approx(A.cannon(z,"tank",true),3.3) and is_equal_approx(A.cannon(z,"tank",false),2.1))
 # Commanders take half of every bonus.
 assert(is_equal_approx(A.cannon(z,"juggernaut",true),2.15) and is_equal_approx(A.cannon(z,"warden",false),1.))
 for kind in g.hostiles.KINDS: assert(g.hostiles.KINDS[kind].has("boss")==(kind in A.COMMANDERS),kind)
 # A full rack comes back after every retry.
 z.loadout.extra=["racks"]
 h.opened=false
 g.state="AIRCRAFT LOST"
 g.respawn()
 assert(g.rockets==14)
 print("PASS slots, swaps, displaced parts, levels, Heron Run reward and every level number")
 z.modules=kept[0]
 z.loadout=kept[1]
 z.run_best_ms=kept[2]
 z.liberated=kept[3]
 g.stage=kept[4]
 g.checkpoint_path=path
 g.craft.position=g.HOME+Vector3.UP*5.
 assert(g.save_checkpoint()==OK)

# Paint shows while it is looked at, and only stays once fitted.
func paint(g):
 var z=g.world_zones
 var h=g.hangar
 var A=z.Armory
 var kept=[z.modules.duplicate(),z.loadout.duplicate(true),z.run_best_ms,z.liberated.duplicate(),g.checkpoint_path]
 g.checkpoint_path=""
 z.modules={}
 z.loadout=A.empty()
 z.run_best_ms=0
 z.liberated.clear()
 g.state="PAUSED"
 h.opened=true
 var frame=g.airframe
 var skin=frame.current()
 var bare=skin.coat.get_shader_parameter("livery")
 assert(bare==skin.finish and bare!=1)
 pick(g,"jungle")
 g.update_view(.016)
 assert(frame.coat=="jungle" and A.paint(z)=="" and skin.coat.get_shader_parameter("livery")==1)
 h.opened=false
 g.update_view(.016)
 assert(frame.coat=="" and skin.coat.get_shader_parameter("livery")==bare)
 h.opened=true
 # Bought with credits, or given for a feat.
 var before=z.credits(g.stage)
 pick(g,"desert")
 for i in 2: tap(g,h.buy_rect(g).get_center())
 assert(z.fitted("desert") and z.credits(g.stage)==before-400)
 assert(A.stealth(z,5)==.85 and A.stealth(z,9)==1.)
 assert(z.grade("jungle")==0 and z.grade("shark")==0)
 for rank in [8,9]: z.liberated[rank]=true
 assert(z.grade("jungle")==0)
 z.liberated[10]=true
 before=z.credits(g.stage)
 assert(z.grade("jungle")==1)
 pick(g,"jungle")
 press(g,JOY_BUTTON_A)
 assert(z.loadout.paint==["jungle"] and z.credits(g.stage)==before and not z.modules.has("jungle"))
 for check in [[A.SHARK_MS,0],[A.SHARK_MS-1,1]]:
  z.run_best_ms=check[0]
  assert(z.grade("shark")==check[1])
 # Earned paint survives a save, and a save cannot claim a feat that did not happen.
 var file="user://paint-%d.json"%Time.get_ticks_usec()
 assert(z.write_checkpoint(file,3,true)==OK)
 var reader=g.WorldZones.new()
 assert(reader.read_checkpoint(file).completed and A.paint(reader)=="jungle")
 var data=JSON.parse_string(FileAccess.get_file_as_string(file))
 data.loadout.paint=["city"]
 store_at(file,data)
 assert(reader.read_checkpoint(file).is_empty() and A.paint(reader)=="jungle")
 DirAccess.remove_absolute(file)
 h.opened=false
 z.modules=kept[0]
 z.loadout=kept[1]
 z.run_best_ms=kept[2]
 z.liberated=kept[3]
 g.checkpoint_path=kept[4]
 print("PASS paint preview, purchase, feats, camouflage and saved colors")

# Three helicopters: preview, purchase, how each one flies, and the save.
func fleet(g):
 var z=g.world_zones
 var h=g.hangar
 var A=z.Armory
 var frame=g.airframe
 var kept=[z.modules.duplicate(),z.loadout.duplicate(true),z.liberated.duplicate(),z.collected_caches.duplicate(),g.checkpoint_path]
 g.checkpoint_path=""
 z.modules={}
 z.loadout=A.empty()
 z.liberated.clear()
 for rank in [5,6,7,9]: z.liberated[rank]=true
 z.collected_caches.clear()
 g.state="PAUSED"
 g.craft.position=g.HOME+Vector3.UP*5.
 g.speed=Vector3.ZERO
 h.opened=true
 h.tab=0
 h.settle(g)
 assert(h.item()=="scout" and z.fitted("scout") and A.flying(z)=="scout" and g.airframe.flown=="scout")
 press(g,JOY_BUTTON_A) # Already flying it.
 assert(z.loadout.craft.is_empty())
 # Looking at a helicopter shows it. Leaving the page puts the old one back.
 pick(g,"heavy")
 g.update_view(.016)
 assert(frame.flown=="heavy" and frame.current().root.visible and not frame.bodies.scout.root.visible)
 assert(g.rotor==frame.current().rotor and g.rotor!=frame.bodies.scout.rotor and A.flying(z)=="scout")
 h.turn_page(g,1)
 g.update_view(.016)
 assert(frame.flown=="scout" and frame.bodies.scout.root.visible and not frame.bodies.heavy.root.visible and g.rotor==frame.bodies.scout.rotor)
 # The stealth helicopter also takes a blueprint.
 pick(g,"stealth")
 assert(z.blueprints()==0 and h.blocked(g,"stealth")=="NEEDS A BLUEPRINT")
 var before=z.credits(g.stage)
 assert(before>=4000)
 pick(g,"heavy")
 for i in 2: tap(g,h.buy_rect(g).get_center())
 assert(z.loadout.craft==["heavy"] and z.credits(g.stage)==before-4000 and A.flying(z)=="heavy")
 tap(g,h.fit_rect(g).get_center()) # There is no way to fly nothing.
 assert(A.flying(z)=="heavy" and not z.fitted("scout"))
 # Each one has its own hull, load, guns and mounts.
 g.hp=100.
 g.defenses.plates=0
 g.harm(10.)
 assert(is_equal_approx(g.hp,94.) and A.rockets(z)==14 and is_equal_approx(A.cannon(z,"truck",false),1.35))
 h.opened=false
 g.update_view(.016)
 assert(g.weapons.pod==frame.current().pod and g.weapons.gun==frame.current().gun)
 var tops={}
 var climbs={}
 for id in A.FRAMES:
  z.loadout.craft=[id]
  g.craft.position=Vector3(0.,60.,0.)
  g.speed=Vector3.ZERO
  for i in 30: g.advance_flight(Vector2.RIGHT,1./60.)
  climbs[id]=g.speed.length()
  for i in 600: g.advance_flight(Vector2.RIGHT,1./60.)
  tops[id]=g.speed.length()
 assert(is_equal_approx(tops.scout,42.) and is_equal_approx(tops.heavy,33.) and is_equal_approx(tops.stealth,42.) and tops.transport>tops.heavy and tops.transport<tops.scout,str(tops))
 assert(climbs.heavy<climbs.transport and climbs.transport<climbs.scout and climbs.scout<climbs.stealth)
 g.speed=Vector3.ZERO
 g.craft.position=g.HOME+Vector3.UP*5.
 # The bays open to fire and close again.
 z.loadout.craft=["stealth"]
 g.update_view(.016)
 assert(frame.current().doors.size()==2 and frame.bay==0.)
 g.reload_time=.6
 for i in 20: g.update_view(.016)
 assert(frame.bay==1. and absf(frame.current().doors[0].rotation.z)>1.)
 g.reload_time=0.
 for i in 40: g.update_view(.016)
 assert(frame.bay==0.)
 # The choice is saved, and a save cannot claim an unbought helicopter.
 z.loadout.craft=["heavy"]
 var file="user://fleet-%d.json"%Time.get_ticks_usec()
 assert(z.write_checkpoint(file,3,true)==OK)
 var reader=g.WorldZones.new()
 assert(not reader.read_checkpoint(file).is_empty() and A.flying(reader)=="heavy" and reader.modules=={"heavy":1})
 var data=JSON.parse_string(FileAccess.get_file_as_string(file))
 data.loadout.craft=["stealth"]
 store_at(file,data)
 assert(reader.read_checkpoint(file).is_empty() and A.flying(reader)=="heavy")
 data.loadout.erase("craft") # Saves from before the fleet.
 store_at(file,data)
 assert(not reader.read_checkpoint(file).is_empty() and A.flying(reader)=="scout")
 DirAccess.remove_absolute(file)
 # Swapping back is free, and only happens at base.
 h.opened=true
 pick(g,"scout")
 g.craft.position+=Vector3(90.,0.,0.)
 press(g,JOY_BUTTON_A)
 assert(A.flying(z)=="heavy")
 g.craft.position=g.HOME+Vector3.UP*5.
 before=z.credits(g.stage)
 g.rockets=14
 press(g,JOY_BUTTON_A)
 assert(A.flying(z)=="scout" and z.credits(g.stage)==before and g.rockets==8)
 h.opened=false
 g.hp=100.
 z.modules=kept[0]
 z.loadout=kept[1]
 z.liberated=kept[2]
 z.collected_caches=kept[3]
 g.checkpoint_path=kept[4]
 g.update_view(.016)
 print("PASS five helicopters, previews, purchase, handling, weapon bays and saved choice")

# Prices stay inside what a full campaign pays, and every enemy has a weakness.
func catalogue(g):
 var A=g.world_zones.Armory
 var everything={}
 for id in A.ITEMS:
  var info=A.ITEMS[id]
  assert(info.cost.size()==info.value.size() and info.cost.size()==info.levels.size(),id)
  assert(A.SLOTS.has(info.slot),id)
  for i in info.cost.size()-1: assert(info.cost[i+1]>info.cost[i],id)
  everything[id]=A.top(id)
 print("Every level costs ",A.spent(everything)," CR and ",A.blueprints(everything)," blueprints")
 # Side jobs, base jobs, the dam and the posters pay for the rest, vehicles included.
 var garage={}
 for id in A.VEHICLES: garage[id]=1
 var Sidework=g.hostiles.raids.Sidework
 var extra:int=g.world_zones.recorders().size()*Sidework.RECORDER_PAY
 for job in Sidework.jobs(): extra+=Sidework.pay(job)
 for job in Sidework.BASES+Sidework.WORKS+Sidework.BOARDS: extra+=Sidework.pay(job.id)
 print("Vehicles cost ",A.spent(garage)," CR, and side work pays ",extra)
 assert(A.spent(everything)+A.spent(garage)<=75250+extra and A.blueprints(everything)<=6)
 for kind in g.hostiles.KINDS:
  var count=0
  for id in A.WEAK: count+=int(kind in A.WEAK[id])
  assert(count==1,kind)
 for tab in A.TABS:
  assert(A.in_slot(tab[0]).size()<=5) # Rows that fit above the fitted strip.
 print("PASS prices, blueprints and one weakness for every enemy")
