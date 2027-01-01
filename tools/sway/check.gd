extends SceneTree

# Mistfall Gorge, the dam and its job, the posters and the cathedral: what is solid, what falls,
# what it pays, what it does to the guards, the map, the radio, sounds and saves.
# Run: godot --headless --fixed-fps 60 -s tools/sway/check.gd
const STEP=1./60.
const Gorge=preload("res://gorge.gd")
const Monuments=preload("res://monuments.gd")
var g
var h
var s
var z
var fixture="user://sway-check.json"

func _initialize(): call_deferred("run")

func run():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 h=g.hostiles
 s=g.sway
 z=g.world_zones
 gorge()
 walking()
 falls()
 places()
 cathedral()
 falling()
 cannon()
 banner()
 nerve()
 dam()
 map()
 saves()
 g.queue_free()
 await process_frame
 quit()

func fresh():
 g.walker.active=false
 g.checkpoint_path=""
 h.reset()
 s.reset()
 for ledger in [z.destroyed,z.liberated,z.jobs,z.spotted]: ledger.clear()
 z.loadout=z.Armory.empty()
 z.waypoint=null
 g.stage=3
 g.sortie_complete=true
 g.state=""
 g.hp=100.
 g.fuel=60.
 g.speed=Vector3.ZERO
 g.trial.reset()
 g.sky.reset(11.,"clear")
 h.random.seed=5
 s.told.clear()
 g.radio.clear()
 g.player=g.craft
 g.craft.position=Vector3(900.,300.,900.)
 s.advance(g,STEP)

func tick(seconds:float):
 for i in roundi(seconds/STEP):
  h.advance(g,STEP)
  g.demolition.advance(g,STEP)

func flat(a:Vector3,b:Vector3) -> float: return Vector2(a.x-b.x,a.z-b.z).length()

func rocket(p:Vector3): g.blaze.detonate(g,p,g.hostiles.Armory.blast(z),g.hostiles.Armory.blast_damage(z))

# Falls and streams stop nothing. What was built there is solid, and the pool is open sea.
func gorge():
 fresh()
 var solids=g.impacts.solids
 for owner in solids.owner:
  if owner==null: continue
  assert(owner.get_parent()!=g.full_world.gorge and not owner in s.sheets and owner.get_parent()!=s.stands)
 # Across the lake at helicopter height nothing is in the way.
 var a=Gorge.spot(Vector2(150.,0.),14.)
 assert(solids.cast(a,Gorge.spot(Vector2(Gorge.DAM-45.,0.),14.))==1.)
 # The dam stops a helicopter that flies at it.
 assert(solids.cast(Gorge.spot(Vector2(Gorge.DAM-60.,-20.),18.),Gorge.spot(Vector2(Gorge.DAM+20.,-20.),18.))<1.)
 for d in [60.,120.,180.,240.,290.]:
  var q=Gorge.world(Vector2(d,0.))
  assert(g.height(q.x,q.y)<-1.5 and not g.forest.trees_near(q,6.).size()>0)
 print("PASS falls let everything through, the dam does not, and the lake is open water")

# The crest and the terraces carry the helicopter and a pilot on foot.
func walking():
 fresh()
 var crest=Gorge.world(Vector2(Gorge.DAM+.8,-18.))
 assert(absf(g.roof_at(crest,.5).end.y-Gorge.CREST)<.6,str(g.roof_at(crest,.5)))
 assert(absf(g.walker.floor_at(g,crest.x,crest.y,Gorge.CREST+.3)-Gorge.CREST)<.6)
 var yard=Gorge.world(Vector2(Gorge.DAM-46.5,-39.5))
 assert(absf(g.roof_at(yard,.5).end.y-2.2)<.5,str(g.roof_at(yard,.5)))
 # Away from the dam it is plain water.
 var open=Gorge.world(Vector2(200.,0.))
 assert(g.roof_at(open,.5).size.y<=0.)
 # A fishing boat waits at the power house and another at the low end, with open water between them.
 var ends=[]
 for quay in [Vector2(Gorge.DAM-48.,49.),Vector2(-40.,-5.)]:
  var at=Gorge.world(quay)
  g.walker.feet=Vector3(at.x,2.2 if quay.x>0. else maxf(0.,g.height(at.x,at.y)),at.y)
  var pick=g.rides.offer(g,g.walker.USE)
  assert(not pick.is_empty() and pick.kind.begins_with("skiff"),str(quay,pick))
  ends.append(Gorge.local(Vector2(pick.p.x,pick.p.z)))
 for i in 41:
  var q=Gorge.world(ends[0].lerp(ends[1],i/40.))
  assert(not g.rover.sea.barred(g,Vector3(q.x,0.,q.y)),str(i))
 print("PASS the crest and both terraces can be stood on, and a boat waits at each end of the lake")

# The roar is loud at the foot, softer across the lake, and gone in the next valley.
func falls():
 fresh()
 var air=g.ambience
 var foot:Vector3=g.full_world.gorge.plunges[0][0]
 var near:float=air.roar(g,foot+Vector3(4.,3.,0.))
 var mid:float=air.roar(g,Gorge.spot(Vector2(60.,0.),30.))
 var far:float=air.roar(g,Gorge.spot(Vector2(-700.,0.),30.))
 assert(near>.7 and mid<near and mid>.02 and far==0.)
 assert(air.BEDS.falls.stream.loop_mode!=AudioStreamWAV.LOOP_DISABLED or air.BEDS.has("falls"))
 print("PASS the falls roar at %.2f close by, %.2f from the mouth of the gorge and not at all further on"%[near,mid])

# Posters stand on dry, clear ground beside a road, facing it.
func places():
 fresh()
 assert(h.unplaced.is_empty())
 var count={}
 for b in s.boards:
  var here=s.region(b.job.rank)
  count[here]=count.get(here,0)+1
  if b.job.poster==4: continue
  var p:Vector3=b.node.position
  assert(p.y>.9 and absf(g.height(p.x,p.z)-p.y)<.05)
  var near=INF
  var lane=0.
  for c in g.roads.courses:
   for q in c[0]:
    if q.distance_to(Vector2(p.x,p.z))<near:
     near=q.distance_to(Vector2(p.x,p.z))
     lane=c[2]
  assert(near>lane+2. and near<lane+16.,"%s %f"%[b.job.id,near])
  # No trunk in front of the sheet.
  var face:Vector3=b.node.global_basis.z
  for reach in [3.,8.,14.]: assert(g.forest.trees_near(Vector2(p.x+face.x*reach,p.z+face.z*reach),3.).is_empty(),b.job.id)
  # And no hill either.
  for reach in [6.,12.,20.,28.]: assert(g.height(p.x+face.x*reach,p.z+face.z*reach)<p.y+2.6,b.job.id)
  for o in s.boards: assert(o==b or o.point.distance_to(b.point)>25.)
  for rank in h.layouts: for post in h.layouts[rank].posts: assert(not post.has("pos") or flat(post.pos,p)>3.)
 assert(count=={2:3,3:3,4:3,5:3},str(count))
 print("PASS 12 posters, three in each region of the mainland, clear of trees, roads and guards")

func cathedral():
 fresh()
 var c:MeshInstance3D=g.citadel.cathedral
 var p:Vector3=c.position
 # It stands on the ground all round, clear of the streets and houses.
 for x in [-17.,0.,17.]:
  for d in [-34.,-10.,10.,24.]:
   var y:float=g.height(p.x+x,p.z+d)
   assert(y<p.y+.15 and y>p.y-12.,"%f %f %f"%[x,d,y-p.y])
 for course in g.roads.courses: for q in course[0]: assert(not Rect2(p.x-17.2,p.z-34.2,34.4,59.).has_point(q))
 var own=c.transform*c.mesh.get_aabb()
 for node in g.citadel.find_children("*","MeshInstance3D",true,false):
  if node==c or not node.has_meta("piece") or not node.mesh.has_meta("blocks"): continue
  for box in node.mesh.get_meta("blocks"):
   var other:AABB=node.transform*box
   if other.size.y>2.: assert(not other.abs().intersects(own.grow(-.3)),node.get_meta("piece"))
 assert(g.impacts.solids.cast(p+Vector3(0.,6.,60.),p+Vector3(0.,6.,-20.))<1.)
 assert(g.roof_at(Vector2(p.x,p.z),.5).end.y>p.y+8.)
 print("PASS the cathedral stands clear in the city and is solid")

func board(id:String): return s.boards.filter(func(b): return b.job.id==id)[0]

func falling():
 fresh()
 var b=board("board/gorge-road")
 g.craft.position=b.point+b.node.global_basis.z*40.+Vector3.UP*8.
 tick(.1)
 assert(z.spotted.has(b.job.id) and "POSTER" in h.notice and "100 CR" in h.notice)
 var money:int=z.credits(3)
 var solids=g.impacts.solids
 var front:Vector3=b.point+b.node.global_basis.z*6.
 var back:Vector3=b.point-b.node.global_basis.z*6.
 assert(solids.cast(front,back)<1.)
 rocket(b.point)
 assert(z.jobs.has(b.job.id) and not z.spotted.has(b.job.id) and z.credits(3)==money+100)
 assert("POSTER DOWN" in g.hangar.banner,g.hangar.banner)
 assert(solids.cast(front,back)==1.,"%s %s"%[solids.cast(front,back),solids.owner[solids.struck]])
 tick(2.6)
 assert(not b.node.visible and b.wreck.visible)
 # Once is enough.
 rocket(b.point)
 tick(.5)
 assert(z.credits(3)==money+100)
 print("PASS one rocket brings a poster down for 100 CR, and the stumps stay")

func cannon():
 fresh()
 var b=board("board/harbor-road")
 var out:Vector3=b.node.global_basis.z
 var from:Vector3=b.point+out*30.
 g.craft.position=from+Vector3.UP*4.
 tick(.1)
 var shots=0
 while b.up and shots<200:
  shots+=1
  var met=g.demolition.stop(g,from,b.point+Vector3(randf_range(-1.,1.),randf_range(-1.,1.),0.),true)
  # Later rounds may go through holes that are already there.
  if met.get("site")==null:
   assert(shots>3,"%d %s %s"%[shots,met,b.point])
   continue
  assert(met.site.node==b.node)
  g.demolition.nick(g,met,-out)
  tick(STEP)
 assert(not b.up and shots>8 and shots<120,str(shots))
 print("PASS %d cannon rounds do it as well"%shots)

func banner():
 fresh()
 var b=board("board/cathedral")
 g.craft.position=b.point+Vector3(0.,6.,50.)
 tick(.1)
 var c=g.citadel.cathedral
 var middle=Vector2(c.position.x,c.position.z)
 var roof:float=g.roof_at(middle,.5).end.y
 rocket(b.point+Vector3.BACK*.3)
 assert(z.jobs.has(b.job.id))
 tick(2.5)
 assert(not b.node.visible and c.visible and g.roof_at(middle,.5).end.y==roof)
 # The wall behind it took the rest, and stands.
 assert(not g.demolition.sites.has(c) or g.demolition.sites[c].clock<0.)
 print("PASS the banner comes down and the cathedral stays")

# Each poster that falls makes guards of its own region less sharp, and nobody else's.
func nerve():
 fresh()
 var site={"rank":5,"level":5}
 var raid={"rank":210,"level":6}
 var other={"rank":13,"level":13}
 assert(s.eyes(g,site)==1. and s.shaking(g,site)==1.)
 var sharp=1.
 for id in ["board/cane-road","board/river-road","board/strip-road"]:
  z.jobs[id]=true
  assert(s.eyes(g,site)<sharp and s.shaking(g,site)>1.)
  sharp=s.eyes(g,site)
 assert(is_equal_approx(sharp,.8) and is_equal_approx(s.shaking(g,site),1.6) and is_equal_approx(s.eyes(g,raid),.8))
 assert(s.eyes(g,other)==1. and s.tally(g,5)==[3,3] and s.tally(g,13)==[0,3])
 print("PASS three posters down: guards there see 20% less and spread their shots 60% wider")

func dam():
 fresh()
 var w=s.works[0]
 assert(not h.sites.has(w.key) and w.stands.all(func(x): return x.visible))
 g.craft.position=w.point+Vector3(0.,40.,0.)+Vector3(-Gorge.ALONG.x,0.,-Gorge.ALONG.y)*120.
 tick(.2)
 assert(h.sites.has(w.key) and s.told.has(w.job.id) and w.stands.all(func(x): return not x.visible))
 var site=h.sites[w.key]
 var cores=site.units.filter(func(u): return u.core)
 assert(cores.size()==3 and site.units.size()==13)
 # Everybody stands on something, and the boat is on the lake.
 tick(1.)
 for u in site.units:
  var p:Vector3=u.node.position
  if u.kind=="boat":
   assert(g.height(p.x,p.z)<-1.5 and absf(p.y)<1.)
   continue
  var top:float=maxf(g.height(p.x,p.z),g.roof_at(Vector2(p.x,p.z),.2).end.y)
  assert(absf(top-p.y)<.45,"%s %s %f"%[u.kind,p,top])
 assert(s.orders(g,w.key)=="TRANSFORMERS LEFT  3 / 3")
 # One down, then away: the charred one stays charred.
 var money:int=z.credits(3)
 rocket(cores[0].node.position+Vector3.UP)
 tick(.1)
 if s.left(g,w)==3: rocket(cores[0].node.position+Vector3.UP)
 tick(.3)
 assert(s.left(g,w)==2 and z.credits(3)==money,"%d %d %d"%[s.left(g,w),z.credits(3),money])
 g.craft.position=w.point+Vector3(900.,200.,0.)
 tick(.2)
 assert(not h.sites.has(w.key) and w.stands.all(func(x): return x.visible) and w.stands.filter(func(x): return x.scale.y<1.).size()==1)
 g.craft.position=w.point+Vector3(0.,60.,0.)
 tick(.2)
 site=h.sites[w.key]
 cores=site.units.filter(func(u): return u.core)
 assert(cores.size()==2 and not g.missions.dark(g,12))
 for u in cores:
  for k in 3: if u.hp>0: rocket(u.node.position+Vector3.UP)
  tick(.1)
 assert(z.jobs.has(w.job.id) and z.credits(3)==money+500 and g.missions.dark(g,12) and not g.missions.dark(g,11))
 assert("POWER CUT" in g.hangar.banner and s.orders(g,w.key)=="POWER CUT")
 # It stays done.
 g.craft.position=w.point+Vector3(900.,200.,0.)
 tick(.2)
 g.craft.position=w.point+Vector3(0.,60.,0.)
 tick(.3)
 assert(not h.sites.has(w.key) and w.stands.all(func(x): return x.scale.y<1.))
 print("PASS three transformers under guard: 500 CR, and Ironclad Pass goes dark")

func map():
 fresh()
 var a=g.atlas
 a.open(g)
 a.zoom=1.
 a.layer=0
 var shown=a.every_symbol(g).filter(func(i): return i.kind in ["works","board"])
 assert(shown.size()==1 and shown[0].kind=="works")
 z.spotted["board/basin-road"]=true
 shown=a.every_symbol(g).filter(func(i): return i.kind=="board")
 assert(shown.size()==1)
 a.layer=1
 assert(a.kept(g,shown[0]))
 a.layer=4
 assert(not a.kept(g,shown[0]))
 a.layer=0
 a.selection=-1
 a.cursor=shown[0].p
 var card=a.facts(g)
 assert(card.title=="Basin road poster" and card.rows.any(func(row): return "100 CR" in row[0]))
 a.cursor=s.listed(g)[0].p
 card=a.facts(g)
 assert(card.title=="Mistfall dam" and card.rows.any(func(row): return "500 CR" in row[0]))
 for key in ["works","board"]: assert(a.SYMBOLS.any(func(k): return k[0]==key))
 a.close(g)
 print("PASS the dam is on the map from the start, a poster once it was seen")

func saves():
 fresh()
 z.jobs["works/mistfall-dam"]=true
 z.jobs["board/pass-road"]=true
 z.spotted["board/summit-road"]=true
 g.checkpoint_path=fixture
 assert(g.save_checkpoint()==OK)
 var copy=preload("res://world_zones.gd").new()
 assert(copy.read_checkpoint(fixture).completed and copy.jobs.has("works/mistfall-dam") and copy.jobs.has("board/pass-road") and copy.spotted.has("board/summit-road"))
 # A finished sortie also pays for its six guns.
 assert(copy.credits(3)==1500*3+250*6+500+100)
 # What the save says is down is down. Another save without it puts the poster back up.
 tick(.1)
 var b=board("board/pass-road")
 assert(not b.node.visible and b.wreck.visible)
 var out:Vector3=b.node.global_basis.z*6.
 assert(g.impacts.solids.cast(b.point+out,b.point-out)==1.)
 z.jobs.clear()
 tick(.1)
 assert(b.node.visible and not b.wreck.visible and g.impacts.solids.cast(b.point+out,b.point-out)<1.)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture))
 g.checkpoint_path=""
 print("PASS saves keep the dam and the posters")
