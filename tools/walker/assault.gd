extends SceneTree
# A plain test fighter on foot, for balance. It walks in, shoots what it sees and backs off when hurt.
# godot --headless --fixed-fps 60 -s tools/walker/assault.gd -- RANKS... [seeds=N]
const STEP=1./60.
var g
var w

func _initialize(): call_deferred("run")

func run():
 var ranks=[]
 var seeds=2
 for a in OS.get_cmdline_user_args():
  if a.begins_with("seeds="): seeds=int(a.substr(6))
  else: ranks.append(int(a))
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 await process_frame
 g.set_process(false)
 g.set_physics_process(false)
 g.stage=3
 g.sortie_complete=true
 w=g.walker
 for rank in ranks: for s in seeds: assault(rank,s)
 quit()

func assault(rank:int,s:int):
 var z=g.world_zones
 z.destroyed.clear()
 for other in z.Strongholds.ZONES: z.liberated[other]=true
 z.liberated.erase(rank)
 g.hostiles.reset()
 seed(70+s)
 g.hostiles.random.seed=300+s
 g.sky.reset(12.,"fair")
 g.state=""
 var center:Vector3=z.POSITIONS[rank]
 var radius:float=z.Strongholds.ZONES[rank].radius
 for k in 40:
  var from=center+Vector3.RIGHT.rotated(Vector3.UP,TAU*(s/3.+k*.08))*(radius+8.)
  if g.height(from.x,from.z)<.4: continue
  w.feet=Vector3(from.x,g.height(from.x,from.z),from.z)
  break
 g.craft.position=Vector3(w.feet.x,0.,w.feet.z)+(w.feet-center).normalized()*30.
 g.forest.stream(g,w.feet,100000)
 w.begin(g,0.)
 var first:int=g.hostiles.remaining(rank,g)
 var hurt=0.
 var downs=0
 var kills=0
 var fled=0.
 var hits={}
 var t=0.
 var alive=0
 var least=100.
 while t<100. and z.contested(rank):
  t+=STEP
  g.timer+=STEP
  g.hostiles.advance(g,STEP)
  g.combat(STEP)
  w.cooldown-=STEP
  w.calm+=STEP
  w.spread=move_toward(w.spread,0.,STEP*2.6)
  w.kick*=.83
  if w.calm>w.HEAL_AFTER: w.health=minf(100.,w.health+w.HEAL*STEP)
  w.trunk_time-=STEP
  if w.trunk_time<=0.:
   w.trunk_time=.2
   w.trunks.clear()
   for item in g.forest.trees_near(Vector2(w.feet.x,w.feet.z),7.): w.trunks.append([item[0].origin,g.forest.trunk(item)])
  var best=null
  var near=1e9
  for u in w.foes(g):
   if u is Dictionary: continue
   var d:float=w.position.distance_to(u.node.position)*(1. if u.spec.has("foot") else 1.8)
   if d<near:
    near=d
    best=u
  var eye:Vector3=w.eye(w.position)
  var goal:Vector3=best.node.position if best else center
  var d=goal+Vector3.UP*.8-eye
  w.yaw=rotate_toward(w.yaw,atan2(-d.x,-d.z)+sin(t*2.3)*.02,STEP*3.2)
  w.pitch=lerpf(w.pitch,atan2(d.y,Vector2(d.x,d.z).length())+cos(t*3.1)*.015,.15)
  fled=3.5 if w.health<45. else fled-STEP
  var move=Vector2(sin(t*.9)*.7,-1. if near>15. else .0)
  if fled>0.: move=Vector2(sin(t*.9)*.4,1.)
  w.running=fled>0.
  w.firing=best!=null and near<40. and absf(angle_difference(w.yaw,atan2(-d.x,-d.z)))<.05 and int(t*3.)%3!=0 and w.pick(g)!=null
  w.stroll(g,move,STEP)
  var was=w.health
  var had:int=w.loaded
  w.shoot(g,STEP)
  kills+=maxi(0,had-w.loaded)
  g.speed=w.velocity
  g.weapons.update_particles(STEP)
  if w.health<least: least=w.health
  if w.health<=0.:
   downs+=1
   hits[g.hostiles.last_by]=hits.get(g.hostiles.last_by,0)+1
   w.health=100.
   var out=(w.feet-center).slide(Vector3.UP).normalized()
   w.feet=center+out*(radius+10.)
   w.feet.y=maxf(0.,g.height(w.feet.x,w.feet.z))
 print("rank %d run %d  targets %d of %d down in %.0f s   pilot down %d times   lowest health %.0f   %d rounds fired   %d troops and machines down   %.0f m from the middle "%[rank,s,first-g.hostiles.remaining(rank,g),first,t,downs,maxf(0.,least),kills,g.hostiles.sites[rank].units.filter(func(u): return u.hp<=0).size() if g.hostiles.sites.has(rank) else 0,w.flat(w.feet,center)],hits)
