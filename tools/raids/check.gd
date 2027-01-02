extends SceneTree

# Convoys, boat patrols, smuggler drops, flight recorders, their pay and the map.
# Run: godot --headless --fixed-fps 60 -s tools/raids/check.gd
const STEP=1./60.
var g
var h
var r
var z
var s
var fixture="user://raids-check.json"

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
 r=h.raids
 z=g.world_zones
 s=g.salvage
 routes()
 travel()
 ambush()
 boats()
 drops()
 recorders()
 map()
 saves()
 g.queue_free()
 await process_frame
 quit()

func fresh():
 h.reset()
 r.restart()
 for ledger in [z.destroyed,z.liberated,z.jobs,z.spotted,z.collected_black_boxes,z.modules]: ledger.clear()
 z.loadout=z.Armory.empty()
 g.stage=3
 g.sortie_complete=true
 g.state=""
 g.hp=100.
 g.fuel=60.
 g.rockets=2
 g.speed=Vector3.ZERO
 g.trial.reset()
 s.heard.clear()
 s.restore(g)
 h.random.seed=11
 g.craft.position=Vector3(2600.,400.,400.)

func hover(p:Vector3,high=5.): g.craft.position=Vector3(p.x,maxf(0.,g.height(p.x,p.z))+high,p.z)

# Every route stays on its road or in deep water, clear of each garrison.
func routes():
 assert(h.unplaced.is_empty())
 assert(r.raids.size()==10 and r.drops.size()==5 and s.finds.size()==19)
 var ids={}
 for raid in r.raids:
  ids[raid.job.id]=true
  assert(raid.length>250. and raid.marks.size()==raid.track.size())
  assert(z.Strongholds.ZONES.has(raid.job.home))
  for i in raid.track.size():
   var p:Vector3=raid.track[i]
   if i>0: assert(p.distance_to(raid.track[i-1])<7.)
   if raid.loop: assert(g.height(p.x,p.z)<-1.6 and g.roads.deck(Vector2(p.x,p.z))<=0.)
   else: assert(p.y>g.height(p.x,p.z)-.05 and p.y<g.height(p.x,p.z)+30.)
   for rank in h.layouts: assert(h.flat(p,h.layouts[rank].center)>h.layouts[rank].radius+8.)
   assert(h.flat(p,g.HOME)>40.) # Nobody raids the workshop.
 for drop in r.drops:
  ids[drop.job.id]=true
  assert(drop.posts.size()==drop.job.units.size())
  if not drop.job.has("sea"): assert(drop.point.y>.9)
 assert(ids.size()==15 and z.Sidework.jobs().size()==15)
 var wrecks={}
 for f in s.finds:
  if f.rank<0: continue
  wrecks[f.rank]=true
  var pad:Vector3=z.POSITIONS[f.rank]
  assert(f.point.y>.8 and h.flat(f.point,pad)>4. and h.flat(f.point,pad)<160.)
  for other in z.POSITIONS.size(): if other!=f.rank: assert(h.flat(f.point,z.POSITIONS[other])>h.flat(f.point,pad))
 assert(wrecks.size()==14 and not wrecks.has(z.DUSTBOWL))
 for rank in z.Sidework.RECORDERS:
  var log:String=z.Sidework.RECORDERS[rank].log
  assert(ThemeDB.fallback_font.get_string_size("LAST LOG:  "+log,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<900.)
 print("PASS convoy roads, patrol waters, guarded crates and crash sites")

func travel():
 fresh()
 var raid=r.raids[0]
 var from:Vector3=raid.point
 for i in 600: h.advance(g,STEP)
 # Nothing is built far away, and every convoy still moves.
 assert(h.sites.is_empty() and absf(raid.at-raid.length*.22-60.)<1.)
 assert(raid.point.distance_to(from)>30.)
 # A road ends. A patrol goes round.
 raid.at=raid.length-3.
 raid.way=1.
 for i in 120: h.advance(g,STEP)
 assert(raid.way==-1. and raid.at<raid.length)
 var loop=r.raids[6]
 loop.at=loop.length-2.
 for i in 60: h.advance(g,STEP)
 assert(loop.way==1. and loop.at<12.)
 # Before the first rescue is over, nothing travels.
 g.sortie_complete=false
 var held:float=raid.at
 h.advance(g,STEP)
 assert(raid.at==held and not r.on_map(g,raid) and h.marks(g).is_empty())
 g.sortie_complete=true
 print("PASS convoys travel, turn round and circle while far away")

func meet(index:int):
 fresh()
 var raid=r.raids[index]
 hover(raid.point+Vector3(60.,0.,60.),70.)
 h.advance(g,STEP)
 return raid

func ambush():
 var raid=meet(0)
 var site=h.sites[raid.key]
 assert(site.units.size()==5 and r.cargo_left(g,raid)==3 and site.level==6 and site.title=="Farm supply run")
 # Vehicles keep their order and distance on the move.
 for i in 420: h.advance(g,STEP)
 var line=site.units.filter(func(u): return not u.track.is_empty())
 for i in range(1,line.size()):
  var gap:float=line[i].node.position.distance_to(line[i-1].node.position)
  assert(gap>5. and gap<10.)
 assert(h.flat(site.center,raid.point)<20. and h.flat(line[0].node.position,raid.point)<.5)
 # The alarm makes them fight and hurry.
 var before:float=raid.at
 hover(raid.point,7.)
 h.advance(g,STEP)
 assert(site.alert and h.engaged() and r.orders(g,raid.key)=="SUPPLY TRUCKS LEFT  3")
 for i in 60:
  g.hp=100.
  h.advance(g,STEP)
 assert(absf(raid.at-before)>6.5)
 # Gun trucks alone are not the job. Every supply vehicle is.
 var credits:int=z.credits(3)
 var load=site.units.filter(func(u): return u.core)
 h.struck(g,site.units[0],999,site.units[0].node.position,false)
 assert(z.jobs.is_empty())
 for u in load: if u.hp>0: h.struck(g,u,999,u.node.position,false)
 assert(z.jobs.has("convoy/farm-run") and z.credits(3)==credits+300)
 assert(h.crates.size()==3 and not r.on_map(g,raid))
 # The papers mark the closest find. Headquarters may have called about a base on the way, and posters stand there.
 for id in z.Sidework.bases()+z.Sidework.targets(): z.spotted.erase(id)
 assert(z.spotted.size()==1)
 var tip=s.finds.filter(func(f): return z.spotted.has(f.id))[0]
 for f in s.finds: assert(h.flat(f.point,load[0].node.position)>=h.flat(tip.point,load[0].node.position)-40.)
 # Fuel and rockets come from the road.
 for u in site.units: u.hp=0
 h.rounds.clear()
 var drop:Vector3=h.crates[0].node.position
 g.fuel=40.
 g.rockets=2
 hover(drop,5.)
 h.advance(g,STEP)
 assert(g.fuel>74. and g.rockets>=6)
 # A replacement sets out later, pays nothing more, and stops for good once the
 # site that sends it is free.
 g.craft.position=Vector3(2600.,400.,400.)
 h.advance(g,STEP)
 assert(h.sites.is_empty() and raid.wait>290.)
 raid.wait=.01
 for i in 3: h.advance(g,STEP)
 assert(r.on_map(g,raid))
 hover(raid.point+Vector3(60.,0.,60.),70.)
 h.advance(g,STEP)
 credits=z.credits(3)
 for u in h.sites[raid.key].units.duplicate(): if u.core: h.struck(g,u,999,u.node.position,false)
 assert(z.credits(3)==credits and z.jobs.size()==1 and s.finds.filter(func(f): return z.spotted.has(f.id)).size()==2)
 raid.wait=0.
 h.reset()
 assert(r.on_map(g,raid))
 z.liberated[raid.job.home]=true
 assert(not r.on_map(g,raid))
 # One that was never stopped keeps running until it is.
 z.jobs.clear()
 assert(r.on_map(g,raid))
 # Leaving part way lets the convoy regroup.
 z.liberated.clear()
 raid=meet(1)
 site=h.sites[raid.key]
 h.struck(g,site.units[1],999,site.units[1].node.position,false)
 assert(r.cargo_left(g,raid)==2)
 g.craft.position.x+=400.
 h.advance(g,STEP)
 assert(not h.sites.has(raid.key))
 g.craft.position.x-=400.
 h.advance(g,STEP)
 assert(r.cargo_left(g,raid)==3 and z.jobs.is_empty())
 # Every other road convoy can be met and stopped, its escort included.
 for i in range(2,6):
  raid=meet(i)
  site=h.sites[raid.key]
  assert(site.units.size()==raid.job.units.size() and r.cargo_left(g,raid)>=3)
  for u in site.units.duplicate(): h.struck(g,u,999,u.node.position,false)
  assert(z.jobs.has(raid.job.id))
 print("PASS convoy order, combat, one payment, supplies, map clues and replacements")

func boats():
 for i in range(6,10):
  var raid=meet(i)
  var site=h.sites[raid.key]
  assert(site.units.size()==raid.job.units.size() and site.units.all(func(u): return u.core and u.spec.has("sea")))
  for step in 240: h.advance(g,STEP)
  for u in site.units: assert(absf(u.node.position.y)<.3 and g.height(u.node.position.x,u.node.position.z)<-1.)
  assert(r.orders(g,raid.key)=="BOATS LEFT  %d"%raid.job.units.size())
  var credits:int=z.credits(3)
  for u in site.units.duplicate(): h.struck(g,u,999,u.node.position,false)
  assert(z.jobs.has(raid.job.id) and z.credits(3)==credits+300 and h.crates.size()==1)
  assert(h.crates[0].node.position.y>0.)
 print("PASS boat patrols circle in open water, sink for pay and leave a crate")

func drops():
 for i in r.drops.size():
  fresh()
  var drop=r.drops[i]
  var f=s.finds.filter(func(x): return x.drop==i)[0]
  hover(drop.point,40.)
  h.advance(g,STEP)
  var site=h.sites[drop.key]
  assert(site.units.size()==drop.job.units.size() and site.units.all(func(u): return not u.core))
  s.advance(g,STEP)
  assert(z.spotted.has(f.id) and s.open(g)==[f] and f.prize.visible)
  # Too high, too fast, then a steady hover. The guards do not have to fall.
  for step in 200: s.advance(g,STEP)
  assert(s.hold==0. and not s.taken(g,f))
  hover(drop.point,5.)
  g.speed=Vector3(9.,0.,0.)
  for step in 200: s.advance(g,STEP)
  assert(s.target==f and not s.taken(g,f))
  g.speed=Vector3.ZERO
  for step in 60: s.advance(g,STEP)
  assert(s.hold>.9 and not s.taken(g,f))
  hover(drop.point+Vector3(9.,0.,0.),5.)
  s.advance(g,STEP)
  assert(s.hold==0.)
  hover(drop.point,5.)
  var credits:int=z.credits(3)
  z.waypoint=Vector2(drop.point.x,drop.point.z)
  for step in 105: s.advance(g,STEP)
  assert(s.taken(g,f) and z.credits(3)==credits+350 and z.waypoint==null)
  assert(g.fuel==100. and g.rockets==z.Armory.rockets(z) and not f.prize.visible)
  assert(s.open(g).is_empty() and z.spotted.is_empty())
  # Nobody guards an empty spot.
  h.reset()
  h.advance(g,STEP)
  assert(not h.sites.has(drop.key))
 print("PASS smuggler crates: guards, steady hover, one payment and full supplies")

func recorders():
 fresh()
 var credits:int=z.credits(3)
 for f in s.finds:
  if f.rank<0: continue
  h.notice_until=0.
  hover(f.point+Vector3(f.sight+6.,0.,0.),9.)
  s.advance(g,STEP)
  assert(not z.spotted.has(f.id) and s.heard.has(f.id),f.id)
  hover(f.point,5.)
  s.advance(g,STEP)
  assert(z.spotted.has(f.id))
  for step in 105: s.advance(g,STEP)
  assert(s.taken(g,f) and not f.prize.visible and f.node.visible)
  assert(h.notice.contains(z.Sidework.RECORDERS[f.rank].log))
  credits+=400
  assert(z.credits(3)==credits)
  # A second pass pays nothing.
  for step in 105: s.advance(g,STEP)
  assert(z.credits(3)==credits)
 assert(z.logs()==14 and z.grade("rescue")==0)
 # Dustbowl's keeps its own steps and completes the set.
 h.reset()
 hover(g.recorder.position,4.)
 assert(g.tracking_recovery())
 for step in 300: if not z.collected_black_boxes.has(z.DUSTBOWL_RECORDER): g.update_recovery(STEP)
 assert(z.logs()==15 and z.credits(3)==credits+400 and z.grade("rescue")==1)
 assert(h.notice.contains("RESCUE ORANGE"))
 z.fit("rescue")
 g.airframe.display(g,"scout","rescue")
 print("PASS flight recorders: signal, marking, last logs, pay and the paint for all 15")

func map():
 fresh()
 g.pad=-1
 var a=g.atlas
 a.open(g)
 a.glide(g,a.LAND,.01)
 a.settle()
 # The whole island shows the mainland convoys. The southern symbol stands for the rest.
 var shown=a.symbols(g).filter(func(i): return i.kind=="convoy")
 assert(shown.size()==r.raids.filter(func(x): return not a.near_south(a.flat(x.point))).size() and shown.size()>=7)
 var item=shown.filter(func(i): return i.rank==5)[0]
 a.tap(g,a.screen(g,item.p))
 a.settle()
 assert(a.chase==5 and a.selection==-1)
 var card=a.facts(g)
 assert(card.title=="Northern armored column" and card.chip=="ENEMY CONVOY" and card.rows[1][0].contains("300 CR"))
 for raid in r.raids.size():
  a.chase=raid
  for paid in 2:
   if paid: z.jobs[r.raids[raid].job.id]=true
   for row in a.facts(g).rows: assert(a.width(row[0],14)<=a.card_rect(g).size.x-272.)
 z.jobs.clear()
 a.chase=5
 # A waypoint set on a convoy moves with it.
 a.pin(g)
 assert(r.followed==5 and z.waypoint.is_equal_approx(a.flat(r.raids[5].point)))
 a.close(g)
 for i in 300: h.advance(g,STEP)
 assert(z.waypoint.is_equal_approx(a.flat(r.raids[5].point)) and z.waypoint.distance_to(item.p)>20.)
 a.open(g)
 a.chase=5
 a.refresh(g,STEP)
 assert(a.cursor.is_equal_approx(z.waypoint))
 a.pin(g)
 assert(z.waypoint==null and r.followed==-1)
 a.pin(g)
 z.jobs[r.raids[5].job.id]=true
 z.liberated[13]=true
 h.advance(g,STEP)
 assert(z.waypoint==null and r.followed==-1)
 a.refresh(g,STEP)
 assert(a.chase==-1)
 # Filters keep one kind, plus the next goal, and fit both screen shapes.
 fresh()
 for f in s.finds: z.spotted[f.id]=true
 for id in z.CACHE_IDS: z.found_caches[id]=true
 a.open(g)
 a.glide(g,a.SOUTH,1.9)
 a.settle()
 var kinds=func(): 
  var set={}
  for i in a.symbols(g): if i.kind!="site" or i.rank!=a.next_goal(g): set[i.kind if i.kind!="site" else a.status(g,i.rank)]=true
  return set.keys()
 assert(["home","freed","convoy","recorder","cache"].all(func(k): return k in kinds.call()))
 var boxes=[]
 for i in a.LAYERS.size():
  boxes.append(a.layer_rect(i))
  assert(not boxes[i].intersects(a.side_button(g,0)) and boxes[i].size.y>=44.)
  if i>0: assert(not boxes[i].intersects(boxes[i-1]))
  var touch=InputEventScreenTouch.new()
  touch.position=boxes[i].get_center()
  touch.pressed=true
  g._input(touch)
  assert(a.layer==i and a.touches.is_empty())
  for kind in kinds.call():
   assert(i==0 or kind in [[],["held","unseen","run","works","op","hide"],["held","convoy","drop","works","op"],["home","freed","camp","dock"],["cache","recorder","drop"]][i])
 var pull=InputEventJoypadMotion.new()
 pull.axis=JOY_AXIS_TRIGGER_RIGHT
 for value in [.3,.8,1.,.2,.9]:
  pull.axis_value=value
  g._input(pull)
 assert(a.layer==1) # Two pulls from the last filter.
 a.layer=0
 a.squeezed=false
 # Every marked item can be reached in turn.
 var seen={}
 for i in 22:
  g.hangar.cycle(g)
  seen[a.cursor]=true
  var find=s.chosen(g)
  if find!=null: assert(a.facts(g).chip==("SMUGGLER CRATE" if find.drop>=0 else "FLIGHT RECORDER"))
 assert(seen.size()==22)
 # A found recorder's words stay on the card of its site.
 z.collected_black_boxes["beacon-cay/flight-recorder"]=true
 a.select(g,1)
 assert(a.facts(g).rows.any(func(row): return row[0].begins_with("Last log")))
 for i in a.SYMBOLS.size(): assert(a.symbols_panel(g).size.y<=720.-a.BAR-12.)
 a.close(g)
 print("PASS map convoys, moving waypoints, filters, finds and last logs")

func saves():
 fresh()
 var write=func(data):
  var file=FileAccess.open(fixture,FileAccess.WRITE)
  file.store_string(JSON.stringify(data))
  file.close()
 var read=func(): return JSON.parse_string(FileAccess.get_file_as_string(fixture))
 for pair in z.EMPLACEMENTS: for id in pair: z.destroyed[id]=true
 for id in z.Sidework.jobs(): z.jobs[id]=true
 for id in z.recorders(): z.collected_black_boxes[id]=true
 z.spotted["cane-valley/flight-recorder"]=true
 var money:int=z.credits(3)
 assert(money==1500*3+250*6+15*400+10*300+5*350)
 z.fit("rescue")
 assert(z.write_checkpoint(fixture,3,true)==OK)
 var copy=g.WorldZones.new()
 assert(copy.read_checkpoint(fixture).completed and copy.credits(3)==money)
 assert(copy.jobs.size()==15 and copy.logs()==15 and copy.spotted.size()==1 and copy.grade("rescue")==1 and copy.fitted("rescue"))
 var good=read.call()
 # A save cannot name a job twice, invent one, or spend money nobody earned.
 for change in [["jobs",["convoy/farm-run","convoy/farm-run"]],["jobs",["convoy/moon"]],["jobs",7],["spotted",["nowhere"]],["completed",false]]:
  var bad=good.duplicate(true)
  bad[change[0]]=change[1]
  write.call(bad)
  assert(copy.read_checkpoint(fixture).is_empty())
 var claim=good.duplicate(true)
 claim.collected_black_boxes=[]
 write.call(claim)
 assert(copy.read_checkpoint(fixture).is_empty()) # The paint needs all 15, or a sale.
 # Older saves have no side jobs and keep everything else.
 var old=good.duplicate(true)
 old.version=10
 for key in ["jobs","spotted"]: old.erase(key)
 old.collected_black_boxes=[z.DUSTBOWL_RECORDER]
 old.loadout.paint=[]
 write.call(old)
 assert(copy.read_checkpoint(fixture).completed and copy.jobs.is_empty() and copy.credits(3)==6400)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture))
 print("PASS side job saves, older saves and refused claims")
