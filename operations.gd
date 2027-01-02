extends Node3D
# The campaign on the map: builds every place of story.gd, wakes it when the pilot comes near, and keeps count.
# One mission can be tracked. Its marker then takes the place of the survey goal.
const Story=preload("res://story.gd")
const KEY=500              # Site keys from here up belong to missions.
const SIGHT=640.           # Beyond this a place is not drawn.
const ARM=2.2
const KINDS={"hunt":preload("res://ops/hunt.gd"),"fire":preload("res://ops/fire.gd"),"depot":preload("res://ops/depot.gd"),"post":preload("res://ops/post.gd"),
 "officer":preload("res://ops/officer.gd"),"crops":preload("res://ops/crops.gd"),"village":preload("res://ops/village.gd"),"ambush":preload("res://ops/ambush.gd"),
 "boat":preload("res://ops/boat.gd"),"embassy":preload("res://ops/embassy.gd"),"airport":preload("res://ops/airport.gd"),"hideout":preload("res://ops/hideout.gd"),
 "silo":preload("res://ops/silo.gd"),"temple":preload("res://ops/temple.gd"),"mine":preload("res://ops/mine.gd"),"hotel":preload("res://ops/hotel.gd"),
 "rig":preload("res://ops/rig.gd"),"prison":preload("res://ops/prison.gd"),"ship":preload("res://ops/ship.gd"),
 "heist":preload("res://ops/heist.gd"),"dam":preload("res://ops/dam.gd"),"boss":preload("res://ops/boss.gd")}
const TEAL=Color("35d6c4")
const GOLD=Color("ffd166")
const INK=Color(.018,.055,.074,.84)
const FIRST_CALL=34.
const CALLS=170.
var ops=[]
var allies=preload("res://allies.gd").new()
var tracked=""
var hold={}
var quiet=FIRST_CALL
var dressed=false
var unplaced=[]
var near=[]                # Those close by with decks to land on.
var last=null              # The mission the pilot is in.
var sparks=0.              # Fireworks after the last one.

func build(g):
 add_child(allies)
 for i in Story.OPS.size():
  var op=KINDS[Story.OPS[i].kind].new()
  op.setup(Story.OPS[i].duplicate(),i,KEY)
  op.lay(g)
  ops.append(op)
  # A car for whoever holds the road.
  if op.o.kind=="post": park(g,op)
  if op.o.kind in Story.OURS: g.world_zones.posts[i]={"id":op.o.id,"name":op.o.name,"p":op.pad(g)}

func park(g,op):
 for x in [13.,-14.,17.,-18.]:
  for s in [op.side,-op.side]:
   var q=op.flat(op.frame*Vector3(x,0.,s*(op.edge+3.4)))
   if g.hostiles.crown(g,Vector3(q.x,g.height(q.x,q.y),q.y))>.7 or g.roof_at(q,1.6).size.y>0.: continue
   var way:Vector3=op.frame.basis.x*(-s)
   g.roads.parking.leave(g,g.roads,["pickup","farmtruck","bluetruck"][op.index%3],q,op.flat(way))
   return
 unplaced.append(op.o.id+"/car")

func find(id:String):
 for op in ops: if op.o.id==id: return op
 return null

func at(key:int): return ops[key-KEY] if key>=KEY and key-KEY<ops.size() else null

func done(g,op) -> bool: return g.world_zones.jobs.has(op.o.id)

func open(g,op) -> bool: return g.sortie_complete and not done(g,op) and Story.open(op.o,g.world_zones.jobs)

func reset():
 dressed=false
 hold={}
 last=null
 sparks=0.
 quiet=FIRST_CALL
 for op in ops: op.wait=0.

func dismiss(op): allies.dismiss(op)

func advance(g,dt:float):
 if not dressed:
  dressed=true
  allies.clear()
  tracked=g.world_zones.tracked
  for op in ops: op.dress(g)
  g.hostiles.raids.block(g)
 if sparks>0.: fireworks(g,dt)
 var here:Vector3=g.player.position
 last=null
 near.clear()
 for op in ops:
  op.gap=op.apart(here,op.center)
  op.show(here,SIGHT)
  if op.gap<op.radius+90. and not op.decks.is_empty(): near.append(op)
  op.wait=maxf(0.,op.wait-dt)
  op.retry=maxf(0.,op.retry-dt)
  if not g.sortie_complete: continue
  op.idle(g,dt)
  var awake:bool=g.hostiles.sites.has(op.key)
  if awake:
   if op.gap>op.reach+90.: op.rest(g)
   elif not done(g,op):
    op.run(g,dt)
    if last==null or op.gap<last.gap: last=op
  elif op.gap<op.reach and op.wait<=0. and open(g,op) and not g.mayday.falling: op.wake(g)
 allies.advance(g,dt)
 work(g,dt)
 if g.sortie_complete: call_in(g,dt)

# The mission on the display: the one being tracked, or the one the pilot is in the middle of.
func current(g):
 if not g.sortie_complete or g.trial.index>0: return null
 if last!=null and not done(g,last) and (last.gap<last.radius+70. or tracked==""): return last
 var op=find(tracked) if tracked!="" else null
 return op if op!=null and open(g,op) else null

func track(g,id:String):
 tracked=id
 g.world_zones.tracked=id
 g.save_checkpoint()

# ---- Headquarters ----

func call_in(g,dt:float):
 if g.trial.index>0 or g.hostiles.engaged() or g.mayday.falling or tracked!="" or last!=null or not g.radio.now.is_empty(): return
 quiet-=dt
 if quiet>0.: return
 quiet=CALLS
 var spotted:Dictionary=g.world_zones.spotted
 if not spotted.has(Story.LAST):
  spotted[Story.LAST]=true
  g.save_checkpoint()
  g.radio.tell("story")
  g.hostiles.say("NEW MISSIONS ARE ON THE WORLD MAP   /   PICK ONE AND PRESS TRACK",9.)
  quiet=45.
  return
 var best=null
 for op in ops:
  if not open(g,op): continue
  var far:float=op.gap*(.5 if op.o.kind=="boss" else 1.)
  if best==null or far<best.gap*(.5 if best.o.kind=="boss" else 1.): best=op
 if best==null:
  quiet=1e9
  return
 if g.radio.tell("call_"+best.o.kind,best.o.name): g.hostiles.say("%s   /   %s   /   TRACK IT ON THE MAP"%[best.title().to_upper(),best.o.name.to_upper()],6.)

# ---- Finishing ----

# Saves the result. False means it could not be written, and the mission tries again.
func complete(g,op,line:String,event:String) -> bool:
 var z=g.world_zones
 var id:String=op.o.id
 var before=Story.points(op.o.region,z.jobs)
 z.jobs[id]=true
 var clean:bool=op.o.kind=="airport" and op.clean()
 if clean: z.jobs[id+Story.CLEAN]=true
 var was=tracked
 if tracked==id:
  tracked=""
  z.tracked=""
 if g.save_checkpoint()!=OK:
  z.jobs.erase(id)
  z.jobs.erase(id+Story.CLEAN)
  tracked=was
  z.tracked=was
  g.hangar.banner="SAVE FAILED    /    TRYING AGAIN"
  g.hangar.until=g.timer+4.
  return false
 var pay:int=Story.pay(id)+(Story.CLEAN_PAY if clean else 0)
 g.hangar.banner="%s    /    +%d CR"%["COMMANDER CAUGHT" if op.o.kind=="boss" else "MISSION DONE",pay]+("    /    +%d BLUEPRINT%s"%[3 if id==Story.LAST else 1,"S" if id==Story.LAST else ""] if op.o.kind=="boss" else "")
 g.hangar.until=g.timer+7.
 if line!="": g.hostiles.say(line,6.)
 g.radio.tell(event)
 g.music.celebrate()
 quiet=40.
 tell_story(g,op.o,before)
 if id==Story.LAST: the_end(g)
 return true

# The commander of the region has something to say about it.
func tell_story(g,o:Dictionary,before:int):
 if o.region<0: return
 var jobs:Dictionary=g.world_zones.jobs
 var boss:String=Story.REGIONS[o.region].boss
 var who:Dictionary=Story.LEADERS[boss]
 if o.kind=="boss":
  var left=Story.REGIONS.size()-Story.beaten(jobs)
  g.radio.tell("region_free",Story.REGIONS[o.region].name)
  if left==0:
   g.radio.tell("moreno_open")
   g.hostiles.say("ALL FOUR COMMANDERS ARE CAUGHT   /   GENERAL MORENO IS NEXT",9.)
  else: g.radio.tell("moreno_%d"%(4-left))
  return
 if jobs.has(boss): return
 var now=Story.points(o.region,jobs)
 if before==0: g.radio.tell(who.voice+"_hello")
 if before<Story.NEED and now>=Story.NEED:
  g.radio.tell(who.voice+"_open")
  g.hostiles.say("%s HAS COME OUT OF HIDING   /   SEE THE MAP"%who.name.to_upper(),9.)

func the_end(g):
 sparks=26.
 g.radio.tell("the_end")
 # The picture comes up once the pilot has seen it happen.
 get_tree().create_timer(7.).timeout.connect(func():
  if g.state=="" and g.world_zones.jobs.has(Story.LAST): g.state="ISLAND FREE")

func fireworks(g,dt:float):
 var before=sparks
 sparks-=dt
 if fmod(sparks,.55)<=fmod(before,.55): return
 var p:Vector3=g.player.position+Vector3(randf_range(-38.,38.),randf_range(24.,40.),-30.+randf_range(-30.,30.))
 var tint=[Color(6.,1.6,.6),Color(1.,4.4,5.4),Color(5.4,4.2,.9),Color(4.6,1.,4.2),Color(1.4,5.4,1.8)][randi()%5]
 for i in 34:
  var way=Vector3(randf_range(-1.,1.),randf_range(-1.,1.),randf_range(-1.,1.)).normalized()
  g.weapons.puff(p,way*randf_range(7.,13.),tint,randf_range(1.1,1.8),.22,-.05,5.)
 g.weapons.flash(p,8.,40.,.3,Color(tint,1.))
 g.ambience.play(g,"flare",p)

# ---- Work on foot ----

func chance(g) -> Dictionary:
 if not g.walker.active or not g.sortie_complete: return {}
 var feet:Vector3=g.walker.feet
 var best={}
 var short=INF
 for op in ops:
  if op.gap>op.radius+130. or not g.hostiles.sites.has(op.key) or done(g,op): continue
  for item in op.tasks(g):
   var d:float=op.apart(feet,item.spot)
   if d>item.get("reach",ARM) or d>=short or absf(feet.y+.8-item.spot.y)>2.2: continue
   var eye:Vector3=feet+Vector3.UP*1.2
   if not item.has("open") and g.impacts.solids.cast(eye,item.spot)<1.-.8/maxf(.81,eye.distance_to(item.spot)): continue
   short=d
   best=item
   best.op=op
 return best

func action(g) -> String:
 if not hold.is_empty(): return ""
 var pick=chance(g)
 return "" if pick.is_empty() else pick.what

func act(g):
 var pick=chance(g)
 if pick.is_empty(): return
 if pick.time<=0.:
  pick.op.did(g,pick)
  return
 pick.spent=0.
 pick.from=pick.op.frame.affine_inverse()*g.walker.feet   # Aboard a ship the floor moves along.
 hold=pick
 g.walker.say(g,"click",-16.)

func work(g,dt:float):
 if hold.is_empty(): return
 var still:bool=g.walker.active and not g.walker.firing and hold.op.apart(g.walker.feet,hold.op.frame*hold.from)<.9
 if not still or not hold.op.tasks(g).any(func(item): return is_same(item.id,hold.id)):
  hold={}
  return
 hold.spent+=dt
 if fmod(hold.spent,.42)<dt: g.walker.say(g,"click",-22.,.8)
 if hold.spent<hold.time: return
 var item=hold
 hold={}
 g.haptics.pulse(g,.4,.08)
 item.op.did(g,item)

# ---- What the rest of the game asks ----

func lost(g,site,u): if at(site.rank): at(site.rank).lost(g,u)

func scorch(g,point:Vector3,radius:float,heat=1.):
 for op in ops: if op.gap<300. and op.apart(op.center,point)<op.radius+radius: op.scorch(g,point,radius,heat)

func screened(g,site,u) -> bool:
 var op=at(site.rank)
 return op!=null and op.screened(g,u)

func calm(g,rank:int) -> bool:
 var op=at(rank)
 return op!=null and op.calm(g)

# Nothing is left to fight over there.
func over(g,rank:int) -> bool: return at(rank)!=null and done(g,at(rank))

func orders(g,rank:int) -> String: return "DANGER %d"%at(rank).o.level+("   /   ALARM" if g.hostiles.sites[rank].alert else "   /   NOT SEEN YET")

# The highest deck of a mission under a point, for aircraft.
func top_at(p:Vector2) -> float: return near.reduce(func(high,op): return maxf(high,op.top_at(p)),-INF)

# A way up for a pilot who stands up in a boat.
func ladder(g,p:Vector3) -> Vector3:
 for op in near:
  var q:Vector3=op.ladder(g,p)
  if q!=Vector3.INF: return q
 return Vector3.INF

# What people walk through, or what is taken down later.
func soft() -> Array:
 var list=[allies]
 for op in ops: list+=op.soft()
 return list

# Warm light under the floodlights after dark.
func glows(g) -> Array:
 var spots=[]
 for op in ops: if op.gap<op.radius+110.: for node in op.floods: spots.append(node.transform*Vector3(0.,5.2,4.6))
 return spots

# ---- Map ----

func listed(g) -> Array: return ops.filter(func(op): return g.sortie_complete and (open(g,op) or done(g,op) and op.o.kind in Story.OURS))

func chosen(g,cursor:Vector2):
 for op in listed(g): if cursor.is_equal_approx(mark(g,op)): return op
 return null

# Where the symbol stands: in the middle of the search, until the place is known.
func mark(g,op) -> Vector2:
 var wide:Array=op.area(g)
 return op.flat(wide[0] if not wide.is_empty() else op.center)

func facts(g,op,rows:Array) -> Dictionary:
 var o:Dictionary=op.o
 var boss:bool=o.kind=="boss"
 if done(g,op):
  rows.append(["Yours. Hover over the pad to repair, refuel and rearm.",Color.WHITE])
  rows.append([travel_line(g,op),Color("a9bdc4")])
  return {"title":o.name,"chip":"YOUR "+{"airport":"AIRFIELD","dam":"DAM","rig":"OIL PLATFORM"}.get(o.kind,"CHECKPOINT"),"tone":Color("5fe0bd"),"rows":rows,"op":op}
 rows.append([op.brief(),Color.WHITE])
 rows.append(["Pays %s CR%s."%[g.atlas.comma(Story.pay(o.id)),(" and %d blueprint%s"%[3 if o.id==Story.LAST else 1,"s" if o.id==Story.LAST else ""]) if boss else (" and a clue to a find" if o.kind in ["officer","hideout"] else "")],g.GOLD])
 if not boss: rows.append([progress(g,o.region),Color("a9bdc4")])
 return {"title":op.who.name+", "+op.who.title if boss else o.name,"chip":("COMMANDER" if boss else op.title().to_upper())+"   /   DANGER %d"%o.level,"tone":Color(op.who.tone) if boss else GOLD,"rows":rows,"op":op,"face":op.who.person if boss else -1}

func travel_line(g,op) -> String:
 var why:String=g.travel_blocker(g.WorldZones.POST+op.index)
 return "Travel is available." if why=="" else why

func progress(g,region:int) -> String:
 var r:Dictionary=Story.REGIONS[region]
 var jobs:Dictionary=g.world_zones.jobs
 var who:Dictionary=Story.LEADERS[r.boss]
 if jobs.has(r.boss): return "%s no longer rules %s."%[who.name,r.name.replace("The ","the ")]
 var left=Story.NEED-Story.points(region,jobs)
 if left<=0: return "%s has come out of hiding in %s."%[who.name,r.name]
 return "%s: %d more to draw %s out. A caught officer counts for two."%[r.name,left,who.name]

# ---- Flight display ----

func flight_hud(g,radar:Vector2):
 if not g.sortie_complete or g.trial.index>0: return
 var now=current(g)
 for op in ops:
  if op==now or not open(g,op) or op.gap>420.: continue
  symbol(g,radar+((mark(g,op)-op.flat(g.player.position))*1.65).limit_length(66.),op.o.kind,.55)
 if last==null: return
 for dot in last.dots(g): diamond(g,dot[0],dot[1])
 var middle:Vector2=g.hud.size*.5
 var y=110.
 for bar in last.bars(g):
  var box=Rect2(middle.x-140.,y,280.,34.)
  g.hud.draw_rect(box,INK)
  g.label(Vector2(middle.x,y+20.),bar[0],14,Color.WHITE,true)
  g.hud.draw_rect(Rect2(box.position+Vector2(0.,27.),Vector2(280.*clampf(bar[1],0.,1.),7.)),bar[2])
  y+=40.
 if hold.is_empty(): return
 var box=Rect2(middle+Vector2(-130.,74.),Vector2(260.,40.))
 g.hud.draw_rect(box,INK)
 g.label(box.get_center()+Vector2(0.,1.),hold.what,16,TEAL.lightened(.3),true)
 g.hud.draw_rect(Rect2(box.position+Vector2(0.,34.),Vector2(box.size.x*hold.spent/hold.time,6.)),TEAL)

func diamond(g,at_point:Vector3,tint:Color):
 var p:Vector2=g.guide_position(at_point,Rect2(60.,168.,g.hud.size.x-120.,g.hud.size.y-250.))
 g.hud.draw_colored_polygon(g.atlas.polygon(p,9.5,4,0.),INK)
 g.hud.draw_colored_polygon(g.atlas.polygon(p,6.5,4,0.),tint)

# A shield-shaped sign with what there is to do on it.
func symbol(g,p:Vector2,kind:String,s=1.,tone=GOLD):
 var outline=PackedVector2Array()
 for q in [Vector2(-13.,-13.),Vector2(13.,-13.),Vector2(13.,3.),Vector2(0.,16.),Vector2(-13.,3.)]: outline.append(p+q*s)
 var rim=PackedVector2Array()
 for q in [Vector2(-16.,-16.),Vector2(16.,-16.),Vector2(16.,4.5),Vector2(0.,20.),Vector2(-16.,4.5)]: rim.append(p+q*s)
 g.hud.draw_colored_polygon(rim,Color("081e27"))
 g.hud.draw_colored_polygon(outline,tone)
 var ink=Color("14232a")
 var w=2.6*s
 var line=func(a:Vector2,b:Vector2): g.hud.draw_line(p+a*s,p+b*s,ink,w,true)
 match kind:
  "hunt":
   g.hud.draw_arc(p+Vector2(-1.5,-2.5)*s,5.5*s,0.,TAU,18,ink,w,true)
   line.call(Vector2(2.6,1.6),Vector2(7.,6.))
  "fire","crops":
   g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(0.,-10.)*s,p+Vector2(6.,-1.)*s,p+Vector2(4.,6.)*s,p+Vector2(-4.,6.)*s,p+Vector2(-6.,-1.)*s]),ink)
   g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(0.,-3.)*s,p+Vector2(2.6,2.)*s,p+Vector2(0.,5.)*s,p+Vector2(-2.6,2.)*s]),tone)
   if kind=="crops": for x in [-9.,9.]: line.call(Vector2(x,-8.),Vector2(x,1.))
  "depot":
   for c in [Vector2(-5.,0.),Vector2(5.,0.),Vector2(0.,-8.)]: g.hud.draw_rect(Rect2(p+(c+Vector2(-4.,-3.))*s,Vector2(8.,7.)*s),ink)
  "post":
   line.call(Vector2(-4.,-9.),Vector2(-4.,9.))
   g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-4.,-10.)*s,p+Vector2(8.,-6.)*s,p+Vector2(-4.,-2.)*s]),ink)
  "officer","boss":
   g.hud.draw_colored_polygon(g.atlas.star(p+Vector2(0.,-2.)*s,(9. if kind=="boss" else 7.5)*s),ink)
   if kind=="boss": line.call(Vector2(-7.,8.),Vector2(7.,8.))
  "village","embassy":
   g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(0.,-11.)*s,p+Vector2(9.,-3.)*s,p+Vector2(-9.,-3.)*s]),ink)
   g.hud.draw_rect(Rect2(p+Vector2(-6.,-3.)*s,Vector2(12.,9.)*s),ink)
   if kind=="embassy": for x in [-3.,0.,3.]: g.hud.draw_line(p+Vector2(x,-1.)*s,p+Vector2(x,5.)*s,tone,1.4*s,true)
  "ambush":
   g.hud.draw_circle(p+Vector2(0.,1.)*s,5.6*s,ink)
   for a in [-2.4,-1.57,-.74]: line.call(Vector2.from_angle(a)*7.+Vector2(0.,1.),Vector2.from_angle(a)*11.+Vector2(0.,1.))
  "boat":
   g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-9.,1.)*s,p+Vector2(10.,1.)*s,p+Vector2(5.,7.)*s,p+Vector2(-6.,7.)*s]),ink)
   line.call(Vector2(-1.,0.),Vector2(-1.,-10.))
   g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(1.,-10.)*s,p+Vector2(8.,-2.)*s,p+Vector2(1.,-2.)*s]),ink)
  "dam":
   g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-9.,-8.)*s,p+Vector2(9.,-8.)*s,p+Vector2(6.,3.)*s,p+Vector2(-6.,3.)*s]),ink)
   for x in [-4.,0.,4.]: g.hud.draw_line(p+Vector2(x,-5.)*s,p+Vector2(x*.85,2.)*s,tone,1.5*s,true)
   line.call(Vector2(-5.,7.),Vector2(5.,7.))
  "silo":
   g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(0.,-12.)*s,p+Vector2(3.4,-6.)*s,p+Vector2(3.4,3.)*s,p+Vector2(-3.4,3.)*s,p+Vector2(-3.4,-6.)*s]),ink)
   line.call(Vector2(-3.,1.),Vector2(-6.5,6.))
   line.call(Vector2(3.,1.),Vector2(6.5,6.))
   line.call(Vector2(0.,5.),Vector2(0.,10.))
  "temple":
   for k in 3: g.hud.draw_rect(Rect2(p+Vector2(-10.+k*3.2,2.-k*4.4)*s,Vector2(20.-k*6.4,3.6)*s),ink)
   g.hud.draw_rect(Rect2(p+Vector2(-1.8,-11.6)*s,Vector2(3.6,2.4)*s),ink)
  "mine":
   line.call(Vector2(-7.,7.),Vector2(6.,-7.))
   g.hud.draw_arc(p+Vector2(-1.5,1.)*s,11.*s,-PI*.52,-PI*.02,12,ink,w*1.2,true)
  "hotel":
   line.call(Vector2(0.,-9.),Vector2(1.5,8.))
   g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-10.,-2.)*s,p+Vector2(-6.,-9.)*s,p+Vector2(0.,-11.)*s,p+Vector2(6.,-9.)*s,p+Vector2(10.,-2.)*s]),ink)
   line.call(Vector2(-5.,9.),Vector2(6.,9.))
  "heist":
   g.hud.draw_rect(Rect2(p+Vector2(-9.,-5.)*s,Vector2(12.,9.)*s),ink)
   g.hud.draw_rect(Rect2(p+Vector2(4.,-2.)*s,Vector2(5.,6.)*s),ink)
   for x in [-5.,5.]: g.hud.draw_circle(p+Vector2(x,5.)*s,2.6*s,ink)
  "rig":
   line.call(Vector2(-9.,-1.),Vector2(9.,-1.))
   line.call(Vector2(-6.,-1.),Vector2(-7.5,8.))
   line.call(Vector2(6.,-1.),Vector2(7.5,8.))
   line.call(Vector2(-4.,-1.),Vector2(-1.,-11.))
   line.call(Vector2(2.,-1.),Vector2(-1.,-11.))
   line.call(Vector2(-3.,-5.),Vector2(1.,-5.))
  "prison":
   for x in [-7.,-2.4,2.4,7.]: line.call(Vector2(x,-9.),Vector2(x,6.))
   line.call(Vector2(-10.,-9.),Vector2(10.,-9.))
   line.call(Vector2(-10.,6.),Vector2(10.,6.))
  "ship":
   g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-11.,1.)*s,p+Vector2(11.,1.)*s,p+Vector2(8.,8.)*s,p+Vector2(-8.,8.)*s]),ink)
   g.hud.draw_rect(Rect2(p+Vector2(4.,-7.)*s,Vector2(4.6,7.)*s),ink)
   for x in [-8.,-3.]: g.hud.draw_rect(Rect2(p+Vector2(x,-4.)*s,Vector2(4.2,4.)*s),ink)
  "airport":
   line.call(Vector2(0.,-10.),Vector2(0.,7.))
   line.call(Vector2(-9.,0.),Vector2(0.,-4.))
   line.call(Vector2(9.,0.),Vector2(0.,-4.))
   line.call(Vector2(-4.,8.),Vector2(4.,8.))
  _:
   line.call(Vector2(-6.,-7.),Vector2(6.,5.))
   line.call(Vector2(6.,-7.),Vector2(-6.,5.))

# ---- The last picture ----

func summary(g) -> String:
 var jobs:Dictionary=g.world_zones.jobs
 var count=Story.OPS.filter(func(o): return jobs.has(o.id)).size()
 return "General Moreno is under arrest.   %d of %d missions done, %d of %d sites freed. You can keep flying."%[count,Story.OPS.size(),g.world_zones.liberated.size(),g.hostiles.Strongholds.ZONES.size()]
