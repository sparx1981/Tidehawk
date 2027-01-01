extends SceneTree

# Difficulty probe. A scripted pilot clears garrisons through the touch controls.
# Pass site ranks, "seeds=N", "fit=ap:2,cooling:1" for hangar parts and their
# levels, and "casual" for slow, wide circles. Damage is totalled, not fatal, so each line
# gives the hull a sortie costs. Run headless.
var g
var turn=1.
var pace=1.
var parts={}

func _initialize():
 call_deferred("run")

func run():
 var picked=[]
 var seeds=3
 for a in OS.get_cmdline_user_args():
  if a.is_valid_int(): picked.append(int(a))
  elif a.begins_with("seeds="): seeds=int(a.trim_prefix("seeds="))
  elif a=="casual": pace=.42
  elif a.begins_with("fit="):
   for part in a.trim_prefix("fit=").split(","): parts[part.get_slice(":",0)]=int(part.get_slice(":",1))
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 g.pad=-1
 for rank in g.WorldZones.Strongholds.ZONES:
  if not picked.is_empty() and rank not in picked: continue
  for s in seeds: attempt(rank,s)
 g.queue_free()
 await process_frame
 quit()

func attempt(rank:int,s:int):
 var z=g.world_zones
 g.stage=3
 g.sortie_complete=true
 g.state=""
 for gun in g.guns: gun.hp=0
 z.liberated.clear()
 z.destroyed.clear()
 z.modules=parts.duplicate()
 z.loadout=z.Armory.empty()
 for id in parts: z.fit(id)
 seed(40+s)
 for other in z.Strongholds.ZONES:
  if other!=rank: z.liberated[other]=true
 g.hostiles.reset()
 g.hostiles.random.seed=900+s
 var center:Vector3=z.POSITIONS[rank]
 var bearing=TAU*s/3.+.4
 var radius:float=z.Strongholds.ZONES[rank].radius
 var from=Vector2(center.x,center.z)+Vector2.from_angle(bearing)*(radius+26.)
 g.craft.position=Vector3(from.x,g.flight_surface(from)+4.,from.y)
 g.speed=Vector3.ZERO
 g.altitude_trim=0.
 g.hp=100.
 g.fuel=100.
 g.rockets=z.Armory.rockets(z)
 g.defenses.reset(g)
 var damage=0.
 var hits={}
 var fuel=0.
 var rockets=0
 var ticks=0
 var first_loss=-1.
 while z.contested(rank) and ticks<60*300:
  fly(center,radius)
  var old_fuel:float=g.fuel
  var old_rockets:int=g.rockets
  g.hp=100.
  if g.fuel<10.: g.fuel=60.
  g._physics_process(1./60.)
  if g.hp<100.: hits[g.hostiles.last_by]=hits.get(g.hostiles.last_by,0.)+100.-g.hp
  damage+=maxf(0.,100.-g.hp)
  if damage>=100. and first_loss<0.: first_loss=ticks/60.
  fuel+=maxf(0.,old_fuel-g.fuel)
  rockets+=maxi(0,old_rockets-g.rockets)
  if g.rockets==0 and ticks%1500==0: g.rockets=z.Armory.rockets(z)
  g.state=""
  ticks+=1
 g.fingers.clear()
 print("rank %d run %d  %s in %.0f s   hull cost %.0f   fuel %.0f   rockets %d   first loss at %.0f s  "%[rank,s,
  "cleared" if not z.contested(rank) else "NOT CLEARED, %d left,"%g.hostiles.remaining(rank,g),ticks/60.,damage,fuel,rockets,first_loss],hits)

# Circle the closest target, shoot what is locked, and keep moving.
func fly(center:Vector3,radius:float):
 var best=null
 var near=1e9
 for u in g.hostiles.marks(g):
  if not u.core and near<1e8: continue
  var d=g.craft.position.distance_to(u.node.position)
  if d<near:
   near=d
   best=u
 var goal:Vector3=best.node.position if best else center
 var to=Vector2(goal.x-g.craft.position.x,goal.z-g.craft.position.z)
 var wish=to.normalized()
 if near<16.: wish=to.normalized().rotated(PI*.5*turn)*.9+to.normalized()*(.5 if near>12. else -.4)
 if g.defenses.kind=="smoke" and g.defenses.left>0.: # Fight from inside the cloud.
  var back:Vector3=g.defenses.cloud-g.craft.position
  wish=Vector2(back.x,back.z)*.25
 if randf()<.004: turn=-turn
 # Any defense goes out once guns are in range, and flares for a missile too.
 if g.defenses.ready(g) and (near<14. or (g.hostiles.incoming()>0 and g.defenses.fitted(g)=="flares")): g.defenses.use(g)
 g.fingers.clear()
 g.fingers[0]={"role":g.TouchRole.MOVE,"point":g.stick_center(g.TouchRole.MOVE)+wish.limit_length()*(88.*pace if near<20. else 88.)}
 if g.locked:
  g.fingers[1]={"role":g.TouchRole.GUN,"point":Vector2.ZERO}
  if best and best.hp>=6 and g.reload_time<=0. and int(g.timer*4.)%2==0:
   g.fingers[2]={"role":g.TouchRole.ROCKET,"point":Vector2.ZERO}
