extends SceneTree
# A plain test driver, for balance. It circles the closest target with its gun on and leaves at low hull.
# godot --headless --fixed-fps 60 -s tools/garage/raid.gd -- RANKS... [id=badger] [seeds=N]
const STEP=1./60.
var g
var v

func _initialize(): call_deferred("run")

func run():
 var ranks=[]
 var ids=["badger","drover","mule"]
 var seeds=1
 for a in OS.get_cmdline_user_args():
  if a.begins_with("seeds="): seeds=int(a.substr(6))
  elif a.begins_with("id="): ids=[a.substr(3)]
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
 g.camera_mode=1
 v=g.rover
 for rank in ranks: for id in ids: for s in seeds: raid(rank,id,s)
 quit()

func raid(rank:int,id:String,s:int):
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
 var from=center
 for k in 60:
  from=center+Vector3.RIGHT.rotated(Vector3.UP,TAU*(s/3.+k*.07))*(radius+10.)
  from.y=g.height(from.x,from.z)
  if from.y>.6 and g.garage.fits(g,from,0.)>=0.: break
 g.craft.position=from+(from-center).slide(Vector3.UP).normalized()*40.
 v.station(g,id,from,atan2(from.x-center.x,from.z-center.z))
 v.enter(g)
 var first:int=g.hostiles.remaining(rank,g)
 var t=0.
 var stuck=0.
 var back=0.
 var engaged=0.
 var start=-1.
 var side=1. if s%2==0 else -1.
 while t<75. and z.contested(rank) and v.active and v.hull>0.:
  t+=STEP
  g.timer+=STEP
  g.hostiles.advance(g,STEP)
  g.combat(STEP)
  g.blaze.advance(g,STEP)
  var near=null
  var least=INF
  for u in g.walker.foes(g,v.position,200.):
   if u is Dictionary or g.hostiles.owner_of(u)!=g.hostiles.sites.get(rank): continue
   var d:float=v.position.distance_to(u.node.position)
   if d<least:
    least=d
    near=u
  if near==null: break
  var to:Vector3=near.node.position+Vector3.UP*.6-v.position-Vector3.UP*1.5
  v.look_yaw=atan2(-to.x,-to.z)
  v.look_pitch=atan2(to.y,Vector2(to.x,to.z).length())
  g.update_camera(STEP)
  v.trunk_time-=STEP
  if v.trunk_time<=0.:
   v.trunk_time=.2
   g.forest.stream(g,v.base,40)
   g.walker.trunks.clear()
   for item in g.forest.trees_near(Vector2(v.base.x,v.base.z),8.): g.walker.trunks.append([item[0].origin,g.forest.trunk(item)])
  # Head for a point beside the target, so the path bends round it.
  var flat:Vector3=to.slide(Vector3.UP)
  var goal:Vector3=flat+flat.normalized().cross(Vector3.UP)*side*18.
  var want=angle_difference(v.yaw,atan2(-goal.x,-goal.z))
  stuck=stuck+STEP if v.velocity.length()<1.2 else 0.
  if stuck>.7:
   back=1.1
   stuck=0.
  back-=STEP
  v.cooldown-=STEP
  v.bump_wait=maxf(0.,v.bump_wait-STEP)
  v.velocity+=g.speed-v.pushed
  v.firing=least<v.spec.reach and v.heat<.9
  v.drive(g,-1. if back>0. else .75,clampf(-want*1.6,-1.,1.)*(-1. if back>0. else 1.),false,STEP)
  if not v.active: break
  v.gunnery(g,STEP)
  g.speed=v.velocity
  v.pushed=v.velocity
  if least<v.spec.reach:
   engaged+=STEP
   if start<0.: start=t
  if v.hull<=0.: break
 var left:int=g.hostiles.remaining(rank,g)
 print("rank %2d %-6s %s after %4.1f s in range, hull %3d, targets %d -> %d%s"%[rank,id,"LOST " if v.hull<=0. else ("SANK " if not v.active else "alive"),engaged,maxi(0,roundi(v.hull)),first,left,"  CLEARED" if not z.contested(rank) else ""])
 g.walker.active=false
 g.walker.rifle.hide()
 v.remove(g)
