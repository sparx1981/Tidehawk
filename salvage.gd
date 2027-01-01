extends RefCounted

# Flight recorders and smuggler crates: how they are found, marked and winched
# aboard. Dustbowl's recorder keeps its own steps in flight.gd.
const Sidework=preload("res://sidework.gd")
const HOLD=1.65
const REACH=3.
const CEILING=9.
const INK=Color("081e27")
const ORANGE=Color("ff9a3d")

class Find:
 var id:String
 var rank=-1              # Recorders only.
 var drop=-1              # Smuggler crates only.
 var name:String
 var point:Vector3
 var node:Node3D
 var prize:Node3D         # What the winch lifts. The wreck stays.
 var signal_range=45.
 var sight=18.

var finds:Array[Find]=[]
var heard={}
var hold=0.
var target:Find=null

func build(g):
 for rank in Sidework.RECORDERS:
  if rank!=g.WorldZones.DUSTBOWL: wreck(g,rank)
 for i in g.hostiles.raids.drops.size():
  var drop=g.hostiles.raids.drops[i]
  var f=Find.new()
  f.id=drop.job.id
  f.drop=i
  f.name=drop.job.name
  f.point=drop.point
  f.signal_range=150.
  f.sight=60.
  f.node=Node3D.new()
  g.add_child(f.node)
  f.node.position=f.point
  f.prize=g.hostiles.kit.piece(f.node,"stash",Vector3.UP*.48 if drop.job.has("sea") else Vector3.ZERO)
  if drop.job.has("sea"): g.hostiles.kit.piece(f.node,"raft")
  else:
   clearing(g,f.point,2.3,5.)
   g.contact.stamp(f.point,Vector2(1.3,1.1),.5,.6)
  finds.append(f)

func wreck(g,rank:int):
 var h=g.hostiles
 var job=Sidework.RECORDERS[rank]
 var pad:Vector3=g.WorldZones.POSITIONS[rank]
 var middle=Vector2(pad.x,pad.z)
 var f=Find.new()
 f.rank=rank
 f.name=g.WorldZones.NAMES[rank]
 f.id=Sidework.recorder(f.name)
 if rank>=g.WorldZones.FIRST_HIGHLAND:
  f.signal_range=150.
  f.sight=34.
 var offset=Vector2(job.at[0],job.at[1])
 var solid:Array[Rect2]=[]
 for plot in g.roads.farms.PLOTS: solid.append(plot)
 for q in g.WorldZones.CACHE_POINTS: solid.append(Rect2(q-Vector2.ONE*1.5,Vector2.ONE*3.))
 var lanes=[]
 for course in g.roads.courses:
  for p in course[0]:
   if p.distance_squared_to(middle+offset)<900.: lanes.append(Vector3(p.x,course[2]*1.3,p.y))
 var taken:Array[Vector3]=[]
 for gun in g.guns: taken.append(Vector3(gun.node.position.x,1.1,gun.node.position.z))
 if h.layouts.has(rank):
  for post in h.layouts[rank].posts:
   if post.track.is_empty(): taken.append(Vector3(post.pos.x,h.KINDS[post.kind].r,post.pos.z))
 var big:bool=job.wreck=="wreck_cargo"
 var spot:Vector3=h.clear_spot(g,middle,offset,2.6 if big else (1.9 if rank<=3 else 2.3),solid,lanes,taken,false,0.)
 if spot==Vector3.INF:
  h.unplaced.append(f.id)
  spot=Vector3(middle.x+offset.x,g.height(middle.x+offset.x,middle.y+offset.y),middle.y+offset.y)
 f.node=Node3D.new()
 g.add_child(f.node)
 f.node.position=spot
 # The wreck settles on the slope it struck.
 var up=Vector3(g.height(spot.x-1.5,spot.z)-g.height(spot.x+1.5,spot.z),3.,g.height(spot.x,spot.z-1.5)-g.height(spot.x,spot.z+1.5)).normalized()
 f.node.basis=Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,job.turn)
 h.kit.piece(f.node,job.wreck)
 f.prize=h.kit.piece(f.node,"recorder",Vector3(-1.9 if big else -1.35,.02,.9))
 f.prize.rotation.y=.5
 f.point=f.node.transform*f.prize.position
 clearing(g,spot,3.6 if big else 2.6,5.4 if rank>=g.WorldZones.FIRST_HIGHLAND else 3.8)
 g.contact.stamp(spot,Vector2(1.5,2.2) if big else Vector2(1.,1.7),.6,.6)
 finds.append(f)

# No grass underfoot and no crown overhead, so the spot shows from the air.
# Small marks around the edge keep trees away and leave the grass there alone.
func clearing(g,p:Vector3,bare:float,wide:float):
 var points=[]
 for i in 8: points.append(Vector2(p.x,p.z)+Vector2.from_angle(TAU*i/8.)*wide)
 # Frontier trees are the largest on the island.
 if wide>5.: for i in 14: points.append(Vector2(p.x,p.z)+Vector2.from_angle(TAU*i/14.)*(wide+4.))
 g.meadow.reserve([Vector2(p.x,p.z)],bare)
 g.meadow.reserve(points,.4)

func taken(g,f:Find) -> bool:
 return (g.world_zones.jobs if f.drop>=0 else g.world_zones.collected_black_boxes).has(f.id)

func restore(g):
 for f in finds: f.prize.visible=not taken(g,f)
 reset_hover()

func reset_hover():
 hold=0.
 target=null

# What the map shows: marked, and not collected yet.
func open(g) -> Array: return finds.filter(func(f): return g.world_zones.spotted.has(f.id) and not taken(g,f)) if g.sortie_complete else []

func recorder(rank:int) -> Find:
 for f in finds: if f.rank==rank: return f
 return null

func mark(g,f:Find):
 g.world_zones.spotted[f.id]=true
 g.save_checkpoint()

# Papers from a stopped convoy point to the closest thing not yet found.
func tip(g,from:Vector3) -> String:
 var best:Find=null
 for f in finds:
  if taken(g,f) or g.world_zones.spotted.has(f.id): continue
  if best==null or f.point.distance_squared_to(from)<best.point.distance_squared_to(from): best=f
 if best==null: return ""
 g.world_zones.spotted[best.id]=true
 return ("SMUGGLER CRATE, " if best.drop>=0 else "FLIGHT RECORDER, ")+best.name.to_upper()

func advance(g,dt:float):
 if not g.sortie_complete: return
 var here=Vector2(g.player.position.x,g.player.position.z)
 var near=false
 for f in finds:
  var distance=here.distance_to(Vector2(f.point.x,f.point.z))
  if distance>f.signal_range or taken(g,f): continue
  var known:bool=g.world_zones.spotted.has(f.id)
  if f.rank>0 and not known and not heard.has(f.id) and distance>f.sight and g.hostiles.clock>=g.hostiles.notice_until:
   heard[f.id]=true
   g.hostiles.say("RECORDER SIGNAL   /   FOLLOW THE ORANGE ARROW ON THE RADAR",5.)
  if distance<=f.sight and not known:
   mark(g,f)
   g.hangar.banner=("FLIGHT RECORDER FOUND" if f.drop<0 else "SMUGGLER CRATE FOUND")+"    /    "+f.name.to_upper()
   g.hangar.until=g.timer+3.
  if distance>REACH+(1.2 if g.rover.active else 0.): continue
  near=true
  if target!=f: hold=0.
  target=f
  var altitude:float=g.player.position.y-maxf(0.,g.atmosphere.ground_at(here))
  if (g.speed.length()>=3. and g.flying()) or altitude>CEILING or altitude<-1.:
   hold=0.
   break
  hold+=dt*(1. if g.flying() else 2.5)
  if hold>=HOLD: collect(g,f)
  break
 if not near: reset_hover()

func collect(g,f:Find):
 var z=g.world_zones
 var ledger:Dictionary=z.jobs if f.drop>=0 else z.collected_black_boxes
 var pin=z.waypoint
 if pin is Vector2 and pin.distance_to(Vector2(f.point.x,f.point.z))<REACH: z.waypoint=null
 ledger[f.id]=true
 reset_hover()
 if g.save_checkpoint()!=OK:
  ledger.erase(f.id)
  z.waypoint=pin
  g.hangar.banner="SAVE FAILED    /    RETRY PICKUP"
  g.hangar.until=g.timer+4.
  return
 z.spotted.erase(f.id)
 f.prize.hide()
 if f.drop>=0:
  g.fuel=100.
  g.rockets=maxi(g.rockets,g.WorldZones.Armory.rockets(z))
  g.hangar.banner="SMUGGLER CRATE    /    +%d CR"%Sidework.DROP_PAY
  g.hostiles.say("FUEL AND ROCKETS FILLED FROM THE CRATE",4.)
  g.radio.tell("crate")
 else:
  g.hangar.banner="FLIGHT RECORDER    /    +%d CR"%Sidework.RECORDER_PAY
  play(g,f.rank)
  g.radio.tell("recorder")
 g.hangar.until=g.timer+4.

# Show what the last crew said. The map card keeps it.
func play(g,rank:int):
 if g.world_zones.logs()==Sidework.RECORDERS.size(): g.hostiles.say("ALL %d RECORDERS FOUND   /   RESCUE ORANGE PAINT EARNED"%Sidework.RECORDERS.size(),9.)
 else: g.hostiles.say("LAST LOG:  "+Sidework.RECORDERS[rank].log,9.)

func chosen(g) -> Find:
 if g.atlas.selection>=0 or g.atlas.chase>=0: return null
 for f in finds:
  if (g.world_zones.spotted.has(f.id) or taken(g,f)) and g.atlas.cursor.is_equal_approx(Vector2(f.point.x,f.point.z)): return f
 return null

# ---- Drawing ----

func icon(g,p:Vector2,f:Find,s=1.): symbol(g,p,f.drop>=0,s)

func symbol(g,p:Vector2,crate:bool,s:float):
 if crate:
  g.hud.draw_colored_polygon(g.atlas.polygon(p,13.*s,4,0.),INK)
  g.hud.draw_colored_polygon(g.atlas.polygon(p,10.*s,4,0.),ORANGE)
  g.hud.draw_rect(Rect2(p-Vector2(4.,1.4)*s,Vector2(8.,2.8)*s),INK)
  g.hud.draw_rect(Rect2(p-Vector2(1.4,4.)*s,Vector2(2.8,8.)*s),INK)
 else:
  g.hud.draw_circle(p,12.*s,INK)
  g.hud.draw_arc(p,9.*s,0.,TAU,24,ORANGE,2.6*s,true)
  g.hud.draw_circle(p,3.6*s,ORANGE)

func flight_hud(g,radar:Vector2):
 if not g.sortie_complete: return
 var here=Vector2(g.player.position.x,g.player.position.z)
 for f in finds:
  var offset=Vector2(f.point.x,f.point.z)-here
  if offset.length()>f.signal_range or taken(g,f): continue
  var known:bool=g.world_zones.spotted.has(f.id)
  if f.drop>=0 and not known: continue
  if offset.length()<40. and known: icon(g,radar+offset*1.65,f,.8)
  else:
   var way=offset.normalized()
   var side=way.orthogonal()
   var tip=radar+way*(76.+2.*sin(g.timer*6.))
   g.hud.draw_colored_polygon(PackedVector2Array([tip+way*3.,tip-way*12.+side*8.,tip-way*12.-side*8.]),INK)
   g.hud.draw_colored_polygon(PackedVector2Array([tip,tip-way*10.+side*5.6,tip-way*10.-side*5.6]),ORANGE)
  var point=f.point+Vector3.UP*1.8
  if known and offset.length()<26. and f!=target and not g.cam.is_position_behind(point):
   var screen:Vector2=g.cam.unproject_position(point)
   if screen.y>152.: icon(g,screen,f)
 if target==null: return
 var center=Vector2(g.hud.size.x*.5,129.)
 var what="FLIGHT RECORDER" if target.drop<0 else "SMUGGLER CRATE"
 g.hud.draw_rect(Rect2(center-Vector2(208.,19.),Vector2(416.,38.)),INK)
 g.label(center+Vector2(0.,6.),("HOLD STEADY    /    " if hold>0. else "HOVER BELOW %d m    /    "%CEILING)+what,16,ORANGE,true)
 if hold>0.: g.hud.draw_rect(Rect2(center+Vector2(-208.,16.),Vector2(416.*hold/HOLD,4.)),g.BLUE)
