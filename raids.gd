extends RefCounted

# Convoys and boat patrols that travel the island, and the guards at smuggler
# drops. Far away each is one moving point. Near the player it becomes a small
# garrison, and hostiles.gd drives, aims and damages it like any other.
const Sidework=preload("res://sidework.gd")
const KEY=200             # Site keys from here up are convoys. Below are ranks.
const DROP_KEY=KEY+50     # Smuggler drops.
const PACE=6.
const GAP=8.5
const WAKE=170.
const SLEEP=230.
const REPLACE=300.        # Seconds until a replacement sets out.
const CARGO=["truck","tanker"]
const AWAY=Vector3(1e6,0.,1e6)

class Raid:
 var key:int
 var job:Dictionary
 var track:=PackedVector3Array()
 var marks:=PackedFloat32Array()
 var length=0.
 var loop=false
 var lane=0.
 var at=0.
 var way=1.
 var wait=0.
 var point:Vector3
 var ahead=Vector3.FORWARD
 var blocks=[]            # Where a checkpoint of ours bars the road, as distances along the track.

class Drop:
 var key:int
 var job:Dictionary
 var point:Vector3
 var posts=[]

var raids:Array[Raid]=[]
var drops:Array[Drop]=[]
var followed=-1           # The convoy a waypoint moves with.

func build(g):
 for i in Sidework.CONVOYS.size():
  var raid=Raid.new()
  raid.key=KEY+i
  raid.job=Sidework.CONVOYS[i]
  raid.loop=raid.job.has("loop")
  raid.track=water(g,raid.job.loop) if raid.loop else road(g,raid.job.legs)
  raid.lane=0. if raid.loop else 1.55
  raid.marks.append(0.)
  for n in raid.track.size()-1:
   raid.length+=raid.track[n].distance_to(raid.track[n+1])
   raid.marks.append(raid.length)
  raids.append(raid)
 for i in Sidework.DROPS.size():
  var drop=Drop.new()
  drop.key=DROP_KEY+i
  drop.job=Sidework.DROPS[i]
  place(g,drop)
  drops.append(drop)
 restart()

# Every convoy has its own place to start, so they never bunch together.
func restart():
 followed=-1
 for i in raids.size():
  raids[i].at=raids[i].length*fposmod(.22+i*.618,1.)
  raids[i].way=1. if i%2==0 or raids[i].loop else -1.
  raids[i].wait=0.
  locate(raids[i])

func road(g,legs:Array) -> PackedVector3Array:
 var track=PackedVector3Array()
 var turns=[]
 for leg in legs:
  if not track.is_empty(): turns.append(track[-1])
  var course:Array=g.roads.courses[leg[0]]
  var last:int=course[0].size()-1
  for i in range(int(last*leg[1]),int(last*leg[2])+1):
   var p=Vector3(course[0][i].x,course[1][i]+.03,course[0][i].y)
   if track.is_empty() or track[-1].distance_to(p)>.2: track.append(p)
 # Roads meet in the middle of a town. Cut the corner as a driver would.
 for corner in turns:
  var near=[]
  for i in track.size(): if track[i].distance_to(corner)<11.: near.append(i)
  if near.size()<3 or near[0]==0 or near[-1]==track.size()-1: continue
  var a=track[near[0]]
  var b=track[near[-1]]
  for i in near:
   var t=float(i-near[0])/(near[-1]-near[0])
   track[i]=a.lerp(corner,t).lerp(corner.lerp(b,t),t)
 return track

# A smooth closed course through the given points.
func water(g,points:Array) -> PackedVector3Array:
 var route=[]
 for q in points: route.append(Vector2(q[0],q[1]))
 var track=PackedVector3Array()
 var n=route.size()
 for i in n:
  var a:Vector2=route[i]
  var b:Vector2=route[(i+1)%n]
  var steps=maxi(2,int(a.distance_to(b)/3.))
  for k in steps:
   var p=a.cubic_interpolate(b,route[i-1],route[(i+2)%n],float(k)/steps)
   track.append(Vector3(p.x,0.,p.y))
 track.append(track[0])
 return track

func place(g,drop:Drop):
 var h=g.hostiles
 var job=drop.job
 if job.has("sea"):
  var middle=Vector2(job.at[0],job.at[1])
  drop.point=Vector3(middle.x,0.,middle.y)
  var course:Dictionary=h.ring_track(g,middle,[0.,0.,13.,13.,0.])
  if course.is_empty(): h.unplaced.append(job.id)
  for i in job.units.size():
   drop.posts.append({"kind":job.units[i],"pos":drop.point,"at":float(i)/job.units.size(),"course":course})
  return
 var course:Array=g.roads.courses[job.road[0]]
 var i=int(course[0].size()*job.road[1])
 var middle:Vector2=course[0][i]
 var along:Vector2=(course[0][i+3]-middle).normalized()
 var side=along.orthogonal()
 var edge:float=course[2]
 var lanes=[]
 for n in range(maxi(0,i-60),mini(course[0].size(),i+60)): lanes.append(Vector3(course[0][n].x,edge*1.15,course[0][n].y))
 var solid:Array[Rect2]=[]
 var taken:Array[Vector3]=[]
 var spot:Vector3=h.clear_spot(g,middle,side*(edge+6.5),2.,solid,lanes,taken,false,0.)
 if spot==Vector3.INF: h.unplaced.append(job.id)
 drop.point=spot
 taken.append(Vector3(spot.x,2.,spot.z))
 var wants=[along*-9.+side*(edge+3.4),along*9.-side*(edge+3.),along*5.+side*(edge+8.),along*-5.+side*(edge+9.),side*-(edge+5.)]
 for n in job.units.size():
  var spec=h.KINDS[job.units[n]]
  var p:Vector3=h.clear_spot(g,middle,wants[n],spec.r,solid,lanes,taken,spec.has("foot"),0.)
  if p==Vector3.INF:
   h.unplaced.append(job.id+"/%d"%n)
   continue
  taken.append(Vector3(p.x,spec.r,p.z))
  drop.posts.append({"kind":job.units[n],"pos":p})
  if not spec.has("foot"): g.meadow.reserve([Vector2(p.x,p.z)],spec.r+.5)

# ---- Travel ----

# Convoys turn round before a checkpoint that has changed hands.
func block(g):
 for raid in raids:
  raid.blocks.clear()
  if raid.loop: continue
  for op in g.operations.ops:
   if op.o.kind!="post" or not g.operations.done(g,op): continue
   var best=14.
   var at=-1.
   for i in range(0,raid.track.size(),2):
    var d:float=g.hostiles.flat(raid.track[i],op.center)
    if d<best:
     best=d
     at=raid.marks[i]
   if at>=0.: raid.blocks.append(at)

func barred(raid:Raid,at:float,way:float) -> bool:
 for b in raid.blocks: if (b-at)*way>0. and absf(b-at)<30.: return true
 return false

func locate(raid:Raid):
 var i=clampi(raid.marks.bsearch(raid.at)-1,0,raid.track.size()-2)
 var a=raid.track[i]
 var b=raid.track[i+1]
 raid.point=a.lerp(b,clampf((raid.at-raid.marks[i])/maxf(raid.marks[i+1]-raid.marks[i],.001),0.,1.))
 raid.ahead=a.direction_to(b)*raid.way

# The first time, a convoy runs until it is stopped. After that, replacements
# come only while the site that sends them is still held.
func running(g,raid:Raid) -> bool:
 return raid.wait<=0. and (not g.world_zones.jobs.has(raid.job.id) or g.world_zones.contested(raid.job.home))

func on_map(g,raid:Raid) -> bool: return g.sortie_complete and (running(g,raid) or cargo_left(g,raid)>0)

func cargo_left(g,raid:Raid) -> int:
 var site=g.hostiles.sites.get(raid.key)
 return 0 if site==null else site.units.filter(func(u): return u.core and u.hp>0).size()

func advance(g,dt:float):
 var h=g.hostiles
 for raid in raids:
  var site=h.sites.get(raid.key)
  if site:
   for u in site.units: if u.hp>0 and u.track.size()>1 and barred(raid,u.along,u.way): u.way=-u.way
   trail(site,raid)
   if h.flat(g.player.position,site.center)>SLEEP: h.retire(raid.key)
   continue
  if raid.wait>0.:
   raid.wait-=dt
   continue
  if not running(g,raid): continue
  raid.at+=raid.way*PACE*dt
  if raid.loop: raid.at=fposmod(raid.at,raid.length)
  elif barred(raid,raid.at,raid.way): raid.way=-raid.way
  elif raid.at>raid.length or raid.at<0.:
   raid.way=-raid.way
   raid.at=clampf(raid.at,0.,raid.length)
  locate(raid)
  if h.flat(g.player.position,raid.point)<WAKE: muster(g,raid)
 for drop in drops:
  var distance:float=h.flat(g.player.position,drop.point)
  if h.sites.has(drop.key):
   if distance>SLEEP: h.retire(drop.key)
  elif distance<WAKE and not g.world_zones.jobs.has(drop.job.id): guard(g,drop)
 if followed>=0:
  if on_map(g,raids[followed]): g.world_zones.waypoint=Vector2(raids[followed].point.x,raids[followed].point.z)
  else: unfollow(g)

func unfollow(g):
 if followed>=0: g.world_zones.waypoint=null
 followed=-1

# The perimeter and the map mark move with the vehicles still running.
func trail(site,raid:Raid):
 var middle=Vector3.ZERO
 var count=0
 for u in site.units:
  if u.hp<=0 or u.track.is_empty(): continue
  if count==0:
   raid.at=u.along
   raid.way=u.way
   raid.point=u.node.position
   raid.ahead=u.ahead
  middle+=u.node.position
  count+=1
 if count>0: site.center=middle/count

func gather(g,key:int,job:Dictionary,point:Vector3,radius:float):
 var site=g.hostiles.Site.new()
 site.rank=key
 site.level=job.level
 site.title=job.name
 site.center=point
 site.pad=AWAY
 site.radius=radius
 g.hostiles.sites[key]=site
 return site

func muster(g,raid:Raid):
 var h=g.hostiles
 var site=gather(g,raid.key,raid.job,raid.point,22.)
 var place_in_line=0
 for kind in raid.job.units:
  if h.KINDS[kind].has("air"):
   h.recruit(g,site,kind,"",raid.point+Vector3.UP*10.)
   continue
  var u=h.recruit(g,site,kind,raid.job.id,raid.point)
  u.core=kind in CARGO or raid.loop
  ride(u,raid.track,raid.marks,raid.length,raid.loop,raid.lane,raid.key)
  u.way=raid.way
  u.along=raid.at-raid.way*place_in_line*GAP
  if raid.loop: u.along=fposmod(u.along,raid.length)
  elif u.along<0. or u.along>raid.length:
   # Those still short of the turn come the other way.
   u.along=-u.along if u.along<0. else 2.*raid.length-u.along
   u.way=-u.way
  h.drive(site,u,0.)
  place_in_line+=1

func ride(u,track:PackedVector3Array,marks:PackedFloat32Array,length:float,loop:bool,lane:float,course:int):
 u.track=track
 u.marks=marks
 u.length=length
 u.loop=loop
 u.lane=lane
 u.course=course
 u.pace=PACE if course<DROP_KEY else 4.

func guard(g,drop:Drop):
 var h=g.hostiles
 var site=gather(g,drop.key,drop.job,drop.point,20.)
 for post in drop.posts:
  var u=h.recruit(g,site,post.kind,drop.job.id,post.pos)
  if not post.has("course") or post.course.is_empty(): continue
  h.follow(site,u,post.course,post.at)
  u.pace=4.
  u.way=1.

# Stop every supply truck, or sink every boat, and the job is done.
func lost(g,site,u):
 if site.rank>=DROP_KEY: return
 var raid=raids[site.rank-KEY]
 if raid.wait>0. or cargo_left(g,raid)>0: return
 raid.wait=REPLACE
 if u.spec.has("sea"): g.hostiles.drop_crate(g,u.node.position)
 var z=g.world_zones
 var text="PATROL BEATEN" if raid.loop else "CONVOY BEATEN"
 if not z.jobs.has(raid.job.id):
  z.jobs[raid.job.id]=true
  text+="   /   +%d CR"%Sidework.CONVOY_PAY
 if followed==site.rank-KEY: unfollow(g)
 var clue:String=g.salvage.tip(g,u.node.position)
 if clue!="": text+="   /   MAP MARKED: "+clue
 g.hostiles.say(text,7.)
 g.radio.tell("patrol" if raid.loop else "convoy")
 g.music.celebrate()
 g.save_checkpoint()

# The line under a convoy's name while the player is over it.
func orders(g,key:int) -> String:
 if key>=DROP_KEY: return "HOVER LOW TO TAKE THE CRATE" if not g.world_zones.jobs.has(drops[key-DROP_KEY].job.id) else "CRATE TAKEN"
 var raid=raids[key-KEY]
 var left=cargo_left(g,raid)
 if left==0: return "JOB DONE"
 return "%s LEFT  %d"%["BOATS" if raid.loop else "SUPPLY TRUCKS",left]

# ---- Drawing ----

func chevron(g,p:Vector2,ahead:Vector3,r:float,color:Color):
 var tip=Vector2(ahead.x,ahead.z).normalized()
 var side=tip.orthogonal()
 for layer in [[r+4.,Color(.02,.045,.06)],[r,color]]:
  var s:float=layer[0]
  for hand in [-1.,1.]: g.hud.draw_colored_polygon(PackedVector2Array([p+tip*s,p-tip*s*.28,p-tip*s*.86+side*s*.86*hand]),layer[1])

# Nearby convoys sit on the rim of the radar and point the way they travel.
func draw_radar(g,radar:Vector2):
 for raid in raids:
  if not on_map(g,raid): continue
  var offset=Vector2(raid.point.x-g.player.position.x,raid.point.z-g.player.position.z)
  if offset.length()<46. or offset.length()>320.: continue
  chevron(g,radar+offset.normalized()*67.,raid.ahead,8.,g.RED)
