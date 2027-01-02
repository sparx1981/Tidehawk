extends SceneTree

# The world map: zones, symbols, touch, panels, card text and fuel estimates.
var g
var a
var z

func _initialize(): call_deferred("run")

func touch(index:int,at:Vector2,down:bool,canceled=false):
 var e=InputEventScreenTouch.new()
 e.index=index
 e.position=at
 e.pressed=down
 e.canceled=canceled
 g._input(e)

func slide(index:int,at:Vector2):
 var e=InputEventScreenDrag.new()
 e.index=index
 e.position=at
 g._input(e)

func tap(at:Vector2):
 touch(0,at,true)
 touch(0,at,false)

func press(button:int):
 var e=InputEventJoypadButton.new()
 e.pressed=true
 e.button_index=button
 g._input(e)

func key(code:int):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 g._input(e)

func overview():
 a.glide(g,a.LAND,.01)
 a.settle()

func run():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 a=g.atlas
 z=g.world_zones
 g.pad=-1
 g.stage=3
 g.sortie_complete=true
 z.surveyed=z.SURVEY_COUNT
 z.survey_delivered=true
 z.collected_black_boxes[z.DUSTBOWL_RECORDER]=true
 for rank in z.POSITIONS.size(): z.discovered[rank]=true
 g.craft.position=g.HOME+Vector3.UP*5.
 cover()
 zones()
 cluster()
 fingers()
 panels()
 card()
 fuel()
 goals()
 guide()
 await paint()
 print("PASS world map checks")
 quit()

func cover():
 a.open(g)
 g.update_view(.016)
 assert(a.paper.visible and root.disable_3d)
 # Symbols redraw at once for a change and 20 times a second at rest.
 a.settle()
 a.rise=1.
 a.due(g,1.)
 assert(not a.due(g,.016))
 a.focus.x+=1.
 assert(a.due(g,.016) and not a.due(g,.016) and not a.due(g,.016) and a.due(g,.02))
 key(KEY_M)
 g.update_view(.016)
 assert(g.state=="" and not a.paper.visible and not root.disable_3d)
 print("PASS the 3D view stops behind the map and returns on closing")

func zones():
 for rank in z.POSITIONS.size(): assert(a.zone_of(a.site_point(rank))==rank)
 for rank in z.camps: assert(a.zone_of(a.flat(z.camps[rank]))==rank)
 # Follow dry land out from Cane Valley. None of it may belong to an island.
 var start=Vector2i(a.site_point(z.FIRST_SURVEY))
 var seen={start:true}
 var queue=[start]
 while not queue.is_empty():
  var p:Vector2i=queue.pop_back()
  for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   var q:Vector2i=p+step
   if seen.has(q) or absi(q.x+60)>50 or absi(q.y+20)>90 or g.height(q.x,q.y)<=0.: continue
   seen[q]=true
   queue.append(q)
   assert(a.zone_of(q)>z.STARTER_COUNT)
 assert(seen.size()>1000)
 # Land around each island pad belongs to an island.
 for rank in z.FIRST_SURVEY:
  for x in range(-12,13,2):
   for y in range(-12,13,2):
    var p:Vector2=a.site_point(rank)+Vector2(x,y)
    if g.height(p.x,p.y)>0.: assert(a.zone_of(p)<z.FIRST_SURVEY)
 print("PASS every site and camp lies in its own zone")

func cluster():
 a.open(g)
 overview()
 var view:Rect2=g.hud.get_rect()
 view=view.grow_individual(0.,-a.BAR,0.,-a.card_space())
 var shown=a.symbols(g).filter(func(item): return item.kind=="site").map(func(item): return item.rank)
 assert(shown==range(z.FIRST_HIGHLAND,z.POSITIONS.size()))
 for rank in shown: assert(view.has_point(a.marker(g,rank)))
 # The southern symbol and its two lines of text stay clear of the card.
 assert(view.encloses(Rect2(a.screen(g,a.SOUTH)-Vector2.ONE*29.,Vector2.ONE*58.)))
 tap(a.screen(g,a.SOUTH))
 a.settle()
 assert(a.zoom>=a.NEAR and a.selection<z.FIRST_HIGHLAND)
 shown=a.symbols(g).filter(func(item): return item.kind=="site")
 assert(shown.size()==z.POSITIONS.size())
 # Fingers can tell the southern sites apart as soon as they separate.
 for first in z.FIRST_HIGHLAND:
  for second in first:
   assert(a.site_point(first).distance_to(a.site_point(second))*a.zoom>a.TOUCH)
 for rank in z.FIRST_HIGHLAND:
  a.visit(g,rank)
  a.settle()
  a.selection=-1
  tap(a.marker(g,rank))
  assert(a.selection==rank)
 print("PASS the whole island fits, and one tap opens the southern sites")

func fingers():
 a.open(g)
 a.glide(g,Vector2(0.,-3000.),.2)
 a.settle()
 var chosen=a.selection
 var middle:Vector2=g.hud.size*.5
 var before:float=a.zoom
 var held:Vector2=a.world(g,middle)
 touch(0,middle-Vector2(80.,0.),true)
 touch(1,middle+Vector2(80.,0.),true)
 for i in 16:
  slide(0,middle-Vector2(80.+(i+1)*5.,0.))
  slide(1,middle+Vector2(80.+(i+1)*5.,0.))
 assert(absf(a.zoom/before-2.)<.03 and a.world(g,middle).distance_to(held)*a.zoom<4.)
 touch(0,middle-Vector2(160.,0.),false)
 # The finger still down keeps panning, and neither one selects on release.
 var focus:Vector2=a.focus
 slide(1,middle+Vector2(120.,0.))
 assert(absf((a.focus.x-focus.x)*a.zoom-40.)<.1)
 touch(1,middle+Vector2(120.,0.),false)
 assert(a.selection==chosen and a.touches.is_empty())
 touch(0,middle,true)
 touch(0,middle,false,true)
 assert(a.selection==chosen)
 for i in 12: a.step_zoom(g,1)
 a.settle()
 assert(is_equal_approx(a.zoom,a.MAX_ZOOM))
 for i in 24: a.step_zoom(g,-1)
 a.settle()
 assert(is_equal_approx(a.zoom,a.whole(g)))
 print("PASS pinch zoom, two-finger release, cancelled touch and zoom limits")

func panels():
 a.open(g)
 var ranks=[]
 var boxes=[]
 for row in a.places():
  if not row.has("rect"): continue
  assert(a.drawer().encloses(row.rect) and row.rect.size.y>=48.)
  for other in boxes: assert(not row.rect.intersects(other))
  boxes.append(row.rect)
  if row.has("rank"): ranks.append(row.rank)
 ranks.sort()
 assert(ranks==range(z.POSITIONS.size()) and g.hud.get_rect().encloses(a.drawer()) and g.hud.get_rect().encloses(a.symbols_panel(g)))
 for row in a.places():
  if not row.has("rank"): continue
  tap(a.places_button(g).get_center())
  assert(a.panel=="places")
  tap(row.rect.get_center())
  a.settle()
  assert(a.panel=="" and a.selection==row.rank and g.hud.get_rect().has_point(a.marker(g,row.rank)))
 # Panels close alone. The map stays until it is asked to close.
 tap(a.symbols_button(g).get_center())
 assert(a.panel=="symbols")
 key(KEY_ESCAPE)
 assert(a.panel=="" and g.state=="WORLD MAP")
 press(JOY_BUTTON_START)
 assert(a.panel=="symbols")
 press(JOY_BUTTON_B)
 assert(a.panel=="" and g.state=="WORLD MAP")
 # A tap beside an open panel only closes it.
 var chosen=a.selection
 tap(a.places_button(g).get_center())
 tap(Vector2(g.hud.size.x-300.,g.hud.size.y-200.))
 assert(a.panel=="" and a.selection==chosen)
 for i in a.SYMBOLS.size(): assert(74.+a.width(a.SYMBOLS[i][1],17)<a.symbols_panel(g).size.x)
 tap(a.close_button(g).get_center())
 assert(g.state=="")
 print("PASS place list, symbol key, Back and Escape")

func fits(info:Dictionary):
 var card=a.card_rect(g)
 var room=card.size.x-228.-44.
 for row in info.rows: assert(a.width(row[0],13)<=room,row[0])
 var span=26.+a.width(info.title,27,a.bold)+18.
 if a.selection>0: span+=a.width("RANK %d"%a.selection,15,a.bold)+30.
 if info.chip!="": span+=a.width(info.chip,15,a.bold)+20.
 assert(card.position.x+span<a.travel_rect(g).position.x,info.title)
 assert(card.encloses(a.travel_rect(g)) and card.encloses(a.pin_rect(g)) and g.hud.get_rect().encloses(card))
 assert(card.size.y<=a.card_space()-16.+.01 or info.rows.size()>4)

func card():
 a.open(g)
 for freed in [false,true]:
  for known in [false,true]:
   for rank in z.POSITIONS.size():
    z.liberated.clear()
    if freed: z.liberated[rank]=true
    z.discovered[rank]=known
    a.select(g,rank)
    var info=a.facts(g)
    fits(info)
    if rank<z.FIRST_SURVEY: continue
    var site=a.Strongholds.ZONES[rank]
    var text=" ".join(info.rows.map(func(row): return row[0]))
    assert(info.chip=={"freed":"FREED","held":"HELD   %d OF %d TARGETS LEFT"%[g.hostiles.total(rank),g.hostiles.total(rank)],"unseen":"NOT FOUND YET"}[a.status(g,rank)])
    assert(text.contains(a.comma(site.reward)+" CR")!=freed)
    # Scouting comes first: an unseen site names no enemy or boss.
    assert(text.contains("Expect")==(known and not freed) and text.contains("Boss")==(site.has("boss") and known and not freed))
    assert(text.contains("blueprint")==(site.has("boss") and not freed))
 z.liberated.clear()
 for rank in range(z.FIRST_SURVEY,z.POSITIONS.size()):
  assert(a.enemies(rank)!="" and (a.boss(g,rank)!="")==a.Strongholds.ZONES[rank].has("boss"))
  z.discovered[rank]=true
 # Other symbols describe themselves too.
 var kinds={}
 for id in z.CACHE_IDS: z.found_caches[id]=true
 g.trial.focus(g)
 a.settle()
 for item in a.symbols(g):
  if item.kind=="site": continue
  a.choose(g,item)
  a.settle()
  var info=a.facts(g)
  fits(info)
  kinds[item.kind]=info.title
 assert(kinds.get("run")=="Heron Run" and kinds.has("cache"))
 a.visit(g,z.CITADEL)
 a.glide(g,a.site_point(z.CITADEL),3.)
 a.settle()
 for item in a.symbols(g):
  if item.kind in ["roof","camp"]:
   a.choose(g,item)
   fits(a.facts(g))
   kinds[item.kind]=a.facts(g).title
 assert(kinds.get("roof")=="North Observatory" or a.Citadel.ROOF_NAMES.has(kinds.get("roof")))
 assert(str(kinds.get("camp")).begins_with("Camp at "))
 print("PASS card text fits and tells rewards, bosses and enemies only once scouted")

# Towns, villages, sights, garages and the whole story are on the map, and the lists lead to them.
func guide():
 var book=a.book
 var ops=g.operations
 var story=book.Story
 z.jobs.clear()
 a.open(g)
 a.panel=""
 a.layer=0
 assert(book.TOWNS.size()==g.full_world.network.towns.size() and book.folk.size()==book.Hamlets.LIST.size())
 var names={}
 for name in book.TOWNS+book.folk.filter(func(f): return book.VILLAGES.has(f[0])).map(func(f): return f[2]): names[name]=true
 assert(names.size()==book.TOWNS.size()+book.folk.filter(func(f): return book.VILLAGES.has(f[0])).size() and names.size()>28)
 for f in book.folk: assert(book.KINDS.has(f[0]) and f[2]!="" and g.height(f[1].x,f[1].y)>0.)
 # Every mission has a symbol before it is done and after. Only commanders in hiding do not.
 var at=func(op): return a.every_symbol(g).filter(func(item): return item.get("op")==op)
 a.zoom=1.
 for op in ops.ops:
  var found=at.call(op)
  assert(found.size()==(1 if ops.open(g,op) else 0)+(1 if op.o.has("to") else 0),op.o.id)
 for op in ops.ops: z.jobs[op.o.id]=true
 for op in ops.ops:
  var found=at.call(op)
  assert(found.size()==1 and found[0].kind==("op" if op.o.kind in story.OURS else "past"),op.o.id)
 assert(book.won(g)==story.OPS.size())
 # Cards of all of them, and of every place. The symbol key explains each kind.
 var key_of={"site":"held","south":"home","roof":"goal"}
 var seen={}
 for done in [true,false]:
  if not done: z.jobs.clear()
  for zoom in [.06,.35,1.,1.5]:
   a.zoom=zoom
   for item in a.every_symbol(g): seen[item.kind]=item
   for item in book.listed(g,zoom):
    a.selection=-1
    a.chase=-1
    a.cursor=item.p
    var info=a.facts(g)
    assert(info.title!="Open spot",item.name)
    fits(info)
    assert(a.width(item.name,16,a.bold)<220.)
 for kind in seen: assert(a.SYMBOLS.any(func(s): return s[0]==key_of.get(kind,kind)),kind)
 for kind in ["town","village","stall","sight","hide","past"]: assert(seen.has(kind),kind)
 # The pages: nothing overlaps, each row can be tapped and leads to its place.
 for i in book.PAGES.size():
  var tab:Rect2=book.page_rect(g,i)
  assert(tab.size.y>=48. and g.hud.get_rect().encloses(tab) and not tab.intersects(a.drawer()))
  a.panel="places"
  a.page=0
  tap(tab.get_center())
  assert(a.page==i and a.panel=="places")
  if i==0: continue
  var rows=book.rows(g,i)
  assert(rows.size()==(16 if i==5 else book.missions(i-1).size()+1))
  for k in rows.size():
   var box:Rect2=rows[k].rect
   assert(a.drawer().encloses(box) and box.size.y>=48.)
   for j in k: assert(not box.intersects(rows[j].rect))
   a.panel="places"
   a.cursor=Vector2.ZERO
   tap(box.get_center())
   a.settle()
   var p=book.target(g,rows[k])
   if p==null:
    assert(a.panel=="places" and rows[k].op.o.kind=="boss" and book.note(g,rows[k].op)[0]=="In hiding")
    continue
   assert(a.panel=="" and a.cursor.is_equal_approx(p) and g.hud.get_rect().has_point(a.screen(g,p)))
   assert(a.facts(g).title==(book.TOWNS[rows[k].town] if rows[k].has("town") else rows[k].op.o.name))
 a.panel="places"
 a.page=0
 press(JOY_BUTTON_RIGHT_SHOULDER)
 assert(a.page==1)
 press(JOY_BUTTON_LEFT_SHOULDER)
 press(JOY_BUTTON_LEFT_SHOULDER)
 assert(a.page==5)
 a.panel=""
 a.page=0
 # Beside the whole island: one button for each region. A square screen has no room for them.
 overview()
 assert(a.overview(g)==(g.hud.size.x>g.hud.size.y*1.5))
 g.hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
 g.hud.size=Vector2(1280.,720.)
 overview()
 assert(a.overview(g))
 for i in 4:
  overview()
  var box:Rect2=a.region_rect(i)
  for k in a.LAYERS.size(): assert(not box.intersects(a.layer_rect(k)))
  assert(box.size.y>=44. and box.end.y<g.hud.size.y-230. and box.end.x<a.screen(g,z.FOOTPRINT.position).x+30.)
  tap(box.get_center())
  a.settle()
  assert(not a.overview(g) and a.world(g,g.hud.size*.5).distance_to(a.REGIONS[i])<1200.)
 g.hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 assert(208.+a.width("43 / 43",18,a.bold)+8.+a.width("MISSIONS",14)<380.)
 z.jobs.clear()
 print("PASS %d towns, %d villages and stalls, and all %d missions on the map and in the lists"%[book.TOWNS.size(),book.folk.size(),story.OPS.size()])

func burned(from:Vector2,to:Vector2,pace:float) -> float:
 # Fly the line through the game's own fuel rule.
 var steps=400
 g.speed=Vector3(pace,0.,0.)
 g.fuel=100000.
 for i in steps:
  var p=from.lerp(to,(i+.5)/steps)
  g.craft.position=Vector3(p.x,900.,p.y)
  g.mission(from.distance_to(to)/pace/steps)
 var used=100000.-g.fuel
 g.fuel=100.
 g.speed=Vector3.ZERO
 return used

func fuel():
 g.state=""
 for trip in [[0,7],[0,11],[0,15],[9,13],[14,15],[4,6]]:
  var from:Vector2=a.site_point(trip[0])
  var to:Vector2=a.site_point(trip[1])
  var told:float=a.fuel_to(from,to)
  # Full speed and a third of it bracket how pilots fly a leg.
  var fast=burned(from,to,g.Motion.TOP_SPEED)
  var slow=burned(from,to,g.Motion.TOP_SPEED*.33)
  assert(told>=fast*.98 and told<=slow*1.12,"%s told %.1f fast %.1f slow %.1f"%[trip,told,fast,slow])
 g.craft.position=g.HOME+Vector3.UP*5.
 a.open(g)
 a.select(g,z.CITADEL)
 var need:float=a.fuel_to(a.flat(g.HOME),a.site_point(z.CITADEL))
 for level in [[100.,a.FREED],[need*1.5,g.GOLD],[need-2.,a.HELD]]:
  g.fuel=level[0]
  var line=a.facts(g).rows[0]
  assert(line[1]==level[1] and line[0].contains("Refuel first")==(level[1]==a.HELD),str(line))
  fits(a.facts(g))
 g.fuel=100.
 print("PASS fuel estimates match flight, with a warning when the tank is too low")

func goals():
 a.open(g)
 z.liberated.clear()
 assert(a.next_goal(g)==z.FIRST_SURVEY and a.freed(g)==z.STARTER_COUNT)
 z.liberated[z.FIRST_SURVEY]=true
 assert(a.next_goal(g)==z.FIRST_SURVEY+1 and a.freed(g)==z.STARTER_COUNT+1)
 a.select(g,0)
 tap(a.goal_button(g).get_center())
 a.settle()
 assert(a.selection==z.FIRST_SURVEY+1 and g.hud.get_rect().has_point(a.marker(g,a.selection)))
 # A contract under way outranks the weakest held site, as on the flight display.
 z.collected_black_boxes.clear()
 g.craft.position=g.recorder.position+Vector3.UP*6.
 assert(a.next_goal(g)==z.DUSTBOWL)
 z.collected_black_boxes[z.DUSTBOWL_RECORDER]=true
 g.craft.position=g.HOME+Vector3.UP*5.
 for rank in range(z.FIRST_SURVEY,z.POSITIONS.size()): z.liberated[rank]=true
 assert(a.next_goal(g)==0 and not a.has_goal(g) and a.freed(g)==z.POSITIONS.size()-1)
 z.survey_delivered=false
 assert(a.next_goal(g)==0 and a.has_goal(g))
 z.surveyed=2
 assert(a.next_goal(g)==z.FIRST_SURVEY+2)
 g.sortie_complete=false
 for stage in 3:
  g.stage=stage
  assert(a.next_goal(g)==stage+1 and a.has_goal(g))
 g.stage=3
 g.sortie_complete=true
 z.liberated.clear()
 print("PASS next goal follows the rescue, survey, held sites and handover")

# Draw every view once so a broken symbol or panel cannot ship.
func paint():
 g.state="WORLD MAP"
 var cost=0
 var count=0
 for pad in [-1,0]:
  for panel in ["","places","symbols"]:
   for scale in [.05,.2,.5,1.,2.,4.]:
    g.pad=pad
    a.panel=panel
    a.glide(g,a.site_point(z.CITADEL) if scale>2. else a.SOUTH,scale)
    a.settle()
    var start=Time.get_ticks_usec()
    a.refresh(g,.016)
    cost+=Time.get_ticks_usec()-start
    g.hud.queue_redraw()
    await process_frame
    count+=1
 g.pad=-1
 a.panel=""
 a.close(g)
 g.update_view(.016)
 print("PASS %d map views drawn"%count)
