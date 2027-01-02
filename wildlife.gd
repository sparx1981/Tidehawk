extends Node3D
# Birds, animals and sea life around the player. Each patch of ground always holds the
# same kinds, picked by its region. Nothing here can be hurt: shots pass by, and animals
# run, fly or dive from noise and settle again when it is quiet.
const Creatures=preload("res://creatures.gd")
const Foundry=preload("res://foundry.gd")
const Swell=preload("res://swell.gd")
const Zones=preload("res://world_zones.gd")
const Forest=preload("res://flora/island_forest.gd")
const CELL=96.
const REACH=190.          # Animals appear this far away, where they are a few pixels tall.
const DROP=250.
const TRIES=7
const AMOUNT=[.45,.7,1.,1.3,1.] # Share of the limits below for each quality level.
const MOST={"bird":64,"beast":16,"fish":56,"crab":18,"dolphin":5,"turtle":3,"crocodile":6}
# cruise and beat are speeds in flight. high is the height of a circle, and wide its radius.
const WINGS={
 "gull":{"cruise":7.5,"beat":8.5,"force":.62,"glide":.55,"high":[9.,24.],"wide":[13.,30.],"count":[4,9]},
 "parrot":{"cruise":9.,"beat":17.,"force":.95,"glide":0.,"high":[15.,24.],"wide":[16.,34.],"count":[2,6]},
 "egret":{"cruise":6.5,"beat":5.6,"force":.85,"glide":.15,"high":[8.,15.],"wide":[20.,36.],"count":[2,5]},
 "kite":{"cruise":8.,"beat":5.,"force":.5,"glide":.93,"high":[34.,62.],"wide":[20.,46.],"count":[1,3]},
 "bat":{"cruise":8.,"beat":24.,"force":1.2,"glide":0.,"high":[6.,13.],"wide":[6.,15.],"count":[4,8]}
}
# Speeds in metres a second. bold is the share of a noise's reach at which they run.
const LEGS={
 "goat":{"walk":.75,"run":6.6,"bold":.72,"count":[3,6]},
 "cow":{"walk":.60,"run":5.4,"bold":.55,"count":[3,5]},
 "deer":{"walk":.85,"run":10.5,"bold":1.1,"count":[2,4]},
 "monkey":{"walk":1.1,"run":6.,"bold":.9,"count":[3,5]},
 "jaguar":{"walk":.9,"run":12.,"bold":.85,"count":[1,2]}
}
# What an animal wears while it rests.
const AT_REST={"monkey":"sitting","jaguar":"lounging"}
const WATCH=2.3           # A jaguar sees you coming at this many times the distance where it runs.
const BLACK=.28           # Share of jaguars with a dark coat.
# Kinds and their odds in each region of island_forest.gd.
const LIVES={
 Forest.COAST:{"gull":.34,"goat":.12,"kite":.08},
 Forest.DELTA:{"egret":.62,"monkey":.14,"parrot":.14,"bat":.20},
 Forest.FARM:{"cow":.34,"goat":.28,"egret":.22,"kite":.14,"bat":.18},
 Forest.DRY:{"goat":.34,"cow":.16,"deer":.18,"kite":.34},
 Forest.RAINFOREST:{"jaguar":.055,"parrot":.52,"monkey":.32,"deer":.24,"bat":.25,"kite":.10},
 Forest.RIDGE:{"kite":.50,"goat":.34,"deer":.10},
 Forest.TOWN:{"gull":.20,"bat":.25,"goat":.10}
}

# Livestock that is always there, inside the fences of road_farms.gd.
const PENS=[[Rect2(-120,-2,15,10),"goat"],[Rect2(-201,-90,14,9),"cow"]]

class Bird:
 var p:Vector3
 var v:=Vector3.ZERO
 var seat=null
 var resting=false
 var landing=false
 var phase=0.
 var open=1.
 var force=0.
 var peck=0.
 var wait=0.
 var yaw=0.
 var roll=0.
 var ground=0.
 var look=0.               # Seconds until it checks the ground again.
 var place:Vector3        # Its own spot in the flock: turn, radius and height.

class Flock:
 var kind=""
 var home:Vector3
 var birds:Array[Bird]=[]
 var flying=true
 var turn=0.
 var way=1.
 var wide=20.
 var high=12.
 var left=10.
 var fright=0.

class Beast:
 var node:MeshInstance3D
 var kind=""
 var p:Vector3
 var yaw=0.
 var goal:Vector3
 var doing="stand"        # stand, walk, run, climb, hide, descend
 var left=0.
 var speed=0.
 var phase=0.
 var graze=0.
 var grazing=false
 var tilt=0.
 var coat:Vector4
 var tree=null
 var think=0.
 var gait:=Vector4.INF    # As last sent to the shader.
 var placed:=Vector3.INF
 var probe=0.             # Seconds until it looks where it is going.
 var turning=0.           # Steps in place while it turns to look.
 var barred=false

# A crocodile. It lies on the bank, slides into the water from danger and waits there with
# only its eyes and back showing. It never goes for anybody.
class Croc:
 var node:MeshInstance3D
 var bed:Vector3          # Its place on the bank.
 var pool:Vector3         # The water in front of it.
 var p:Vector3
 var yaw=0.
 var doing="bask"         # bask, slide, dive, float, climb
 var left=0.
 var speed=0.
 var phase=0.
 var jaws=0.
 var gape=0.
 var afloat=0.
 var deep=0.
 var want=0.
 var think=0.
 var tilt=0.
 var fright=0.

class Herd:
 var kind=""
 var home:Vector3
 var beasts:Array[Beast]=[]
 var fright=0.
 var from:=Vector3.ZERO
 var pen=null             # A fenced field they stay in.

class Swimmer:
 var node:MeshInstance3D
 var p:Vector3
 var side=0.
 var back=0.
 var clock=0.
 var airborne=false
 var phase=0.

class Pod:
 var kind=""
 var p:Vector3
 var yaw=0.
 var speed=4.
 var deep=0.              # 1 while diving from danger.
 var fright=0.
 var members:Array[Swimmer]=[]
 var think=0.
 var want=0.

class Shoal:
 var p:Vector3
 var yaw=0.
 var fish:Array[Vector4]=[] # Turn, radius, height and phase.
 var spread=1.
 var fright=0.
 var think=0.

class Crab:
 var p:Vector3
 var yaw=0.
 var phase=0.
 var pace=0.
 var left=0.
 var dug=0.
 var home:Vector3

class Din:
 var p:Vector3
 var reach=0.
 var left=.5

var flocks:Array[Flock]=[]
var herds:Array[Herd]=[]
var pods:Array[Pod]=[]
var shoals:Array[Shoal]=[]
var crabs:Array[Crab]=[]
var crocs:Array[Croc]=[]
var cells={}              # Patches whose animals are out, with what came from each.
var sleepers={}           # Flocks of each patch that wait for the night or the day.
var noises:Array[Din]=[]
var sources=[]            # Point and reach of everything loud right now.
var meshes={}
var coats={}
var batches={}
var buffers={}
var random=RandomNumberGenerator.new()
var sweep=0.
var odd=false
var listen=0.
var focus=Vector3(1e6,0.,1e6)
var dark=false
var visible_share=1.
var calls=[]              # Cries for ambience.gd to play: kind and point.

func build(_g):
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 var group=Creatures.catalogue()
 meshes=Foundry.supply(group.name,group.sources,group.keys,group.shape)
 for key in group.keys: coats[key]=Creatures.coat(key)
 for key in Creatures.MANY:
  var many=MultiMeshInstance3D.new()
  many.multimesh=MultiMesh.new()
  many.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  many.multimesh.use_custom_data=true
  many.multimesh.mesh=meshes[key]
  many.multimesh.custom_aabb=AABB(Vector3.ONE*-DROP,Vector3.ONE*DROP*2.)
  many.multimesh.instance_count=most(key)
  many.multimesh.visible_instance_count=0
  many.material_override=coats[key]
  many.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key in ["fish","crab"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  add_child(many)
  batches[key]=many
  var empty=PackedFloat32Array()
  empty.resize(many.multimesh.instance_count*16)
  buffers[key]=empty

static func most(key:String) -> int: return ceili(MOST.get(key,MOST.bird)*AMOUNT.max())

func limit(key:String) -> int: return ceili(MOST[key]*visible_share)

func clear():
 for herd in herds: for b in herd.beasts: b.node.queue_free()
 for pod in pods: for m in pod.members: m.node.queue_free()
 for c in crocs: c.node.queue_free()
 flocks.clear()
 herds.clear()
 pods.clear()
 shoals.clear()
 crabs.clear()
 crocs.clear()
 cells.clear()
 sleepers.clear()
 noises.clear()
 calls.clear()

func birds_out() -> int: return flocks.reduce(func(n,f): return n+f.birds.size(),0)

func beasts_out() -> int: return herds.reduce(func(n,h): return n+h.beasts.size(),0)

static func flat(a:Vector3,b:Vector3) -> float: return Vector2(a.x-b.x,a.z-b.z).length()

# A blast or a shot. Everything within reach gets away from it.
func startle(point:Vector3,reach:float):
 for n in noises:
  if n.p.distance_squared_to(point)<36.:
   n.reach=maxf(n.reach,reach)
   n.left=.5
   return
 if noises.size()>11: noises.pop_front()
 var n=Din.new()
 n.p=point
 n.reach=reach
 noises.append(n)

# ---- Who lives where ----

func floor_at(g,x:float,z:float) -> float:
 var y:float=g.height(x,z)
 var road:float=g.roads.deck(Vector2(x,z))
 return road if road>.05 and road>y and road-y<1.2 else y

# Dry, open ground with a gentle slope, clear of walls and trunks.
func open(g,x:float,z:float,from:float,step:float) -> bool:
 var y=floor_at(g,x,z)
 if y<.75 or absf(y-from)>step*.95+.06: return false
 if g.roof_at(Vector2(x,z),.5).size.y>0. or g.full_world.gorge.wet(Vector2(x,z)): return false
 var p=Vector3(x,y+.8,z)
 if g.impacts.solids.push(p,.45,.1,.4)!=Vector3.ZERO: return false
 for item in g.forest.trees_near(Vector2(x,z),1.3):
  if flat(item[0].origin,p)<g.forest.trunk(item).x+.35: return false
 return true

func busy(p:Vector3) -> bool:
 for pad in Zones.POSITIONS: if flat(pad,p)<(24. if absf(pad.x)<250. and pad.z>-250. else 70.): return true
 return false

func settle(g,key:Vector2i):
 random.seed=hash(key)+911
 var corner=Vector2(key)*CELL
 var made=[]
 var taken={}
 for pen in PENS:
  var middle:Vector2=pen[0].get_center()
  if Rect2(corner,Vector2.ONE*CELL).has_point(middle): made.append(herd(g,Vector3(middle.x,g.height(middle.x,middle.y),middle.y),pen[1],taken,pen[0].grow(-.9)))
 for i in TRIES:
  var q=corner+Vector2(random.randf(),random.randf())*CELL
  var roll=random.randf()
  var luck=random.randf()
  if not Zones.FOOTPRINT.has_point(q): continue
  var y:float=g.height(q.x,q.y)
  var p=Vector3(q.x,y,q.y)
  if y<-4.6:
   if not taken.has("dolphin") and roll<.10: made.append(pod(g,p,"dolphin",taken))
  elif y<-.9:
   if not taken.has("fish") and roll<.40: made.append(shoal(g,p,taken))
   elif not taken.has("turtle") and roll>.84: made.append(pod(g,p,"turtle",taken))
  elif y<1.9 and y>.25 and (g.full_world.beaches.sand(q)>.5 or roll<.22):
   if not taken.has("crab") and g.full_world.beaches.sand(q)>.5: made.append(cast(g,p,taken))
   if not taken.has("gull") and luck<.62: made.append(flock(g,p,"gull",taken))
  elif y>1.:
   var region:int=g.forest.biome(q,y,g.forest.patches.get_noise_2dv(q))
   # Cattle egrets follow herds and waders keep to the marsh.
   var table:Dictionary=LIVES[region]
   var sum=0.
   for kind in table:
    sum+=table[kind]
    if roll*1.3<sum:
     if asleep(kind,dark):
      if not sleepers.has(key): sleepers[key]=[]
      if not taken.has(kind): sleepers[key].append([p,kind])
      taken[kind]=true
     elif not taken.has(kind):
      made.append(flock(g,p,kind,taken) if WINGS.has(kind) else herd(g,p,kind,taken))
     break
 if Zones.FOOTPRINT.intersects(Rect2(corner,Vector2.ONE*CELL)): bank(g,corner)
 cells[key]=made.filter(func(x): return x!=null)

func flock(g,p:Vector3,kind:String,taken:Dictionary):
 var w:Dictionary=WINGS[kind]
 var n=ceili(random.randi_range(w.count[0],w.count[1])*minf(1.,visible_share+.2))
 if birds_out()+n>limit("bird"): return null
 taken[kind]=true
 var f=Flock.new()
 f.kind=kind
 f.home=p
 f.wide=random.randf_range(w.wide[0],w.wide[1])
 f.high=random.randf_range(w.high[0],w.high[1])
 f.way=1. if random.randf()<.5 else -1.
 f.turn=random.randf()*TAU
 f.left=random.randf_range(8.,34.)
 for i in n:
  var b=Bird.new()
  b.place=Vector3(-i*.16-random.randf()*.20,random.randf_range(-5.,5.),random.randf_range(-3.,3.))
  if kind=="kite": b.place=Vector3(TAU*i/n,random.randf_range(-6.,6.),random.randf_range(-7.,7.))
  b.phase=random.randf()*TAU
  f.birds.append(b)
 f.flying=kind in ["kite","bat"] or random.randf()<.5
 if not f.flying and not roost(g,f): f.flying=true
 for b in f.birds:
  if f.flying:
   b.p=post(f,b)
   b.v=Vector3(-sin(f.turn)*f.way,0.,cos(f.turn)*f.way)*w.cruise
  else:
   b.p=b.seat
   b.resting=true
   b.open=0.
   b.yaw=random.randf()*TAU
 flocks.append(f)
 return f

# Finds somewhere for every bird to sit: sand, shallows or the tops of trees.
func roost(g,f:Flock) -> bool:
 var seats=[]
 var b=Creatures.BIRDS[f.kind]
 var leg=Creatures.standing(b)
 if f.kind=="parrot":
  var trees=g.forest.trees_near(Vector2(f.home.x,f.home.z),42.)
  for i in mini(trees.size(),f.birds.size()*2):
   var item=trees[random.randi()%trees.size()]
   if item[2]==g.forest.PALM: continue
   var at:Vector3=item[0].origin
   seats.append(at+Vector3(random.randf_range(-.8,.8),g.forest.trunk(item).y+random.randf_range(-.3,.2),random.randf_range(-.8,.8)))
 else:
  for i in f.birds.size()*6:
   if seats.size()>=f.birds.size(): break
   var q=Vector2(f.home.x,f.home.z)+Vector2.from_angle(random.randf()*TAU)*sqrt(random.randf())*(9. if f.kind=="gull" else 17.)
   var y:float=g.height(q.x,q.y)
   var low=.12 if f.kind=="gull" else -.26
   var high=2.2 if f.kind=="gull" else 9.
   if y<low or y>high and f.home.y<high or g.roof_at(q,.5).size.y>0.: continue
   seats.append(Vector3(q.x,y+leg,q.y))
 if seats.size()<f.birds.size(): return false
 for i in f.birds.size(): f.birds[i].seat=seats[i]
 return true

func herd(g,p:Vector3,kind:String,taken:Dictionary,pen=null):
 if pen==null and (busy(p) or p.y<1.2): return null
 var n=random.randi_range(LEGS[kind].count[0],LEGS[kind].count[1])
 if beasts_out()+n>limit("beast"): return null
 var h=Herd.new()
 h.kind=kind
 h.home=p
 h.pen=pen
 for i in n*5:
  if h.beasts.size()==n: break
  var q=p+Vector3.FORWARD.rotated(Vector3.UP,random.randf()*TAU)*random.randf_range(1.2,3.+n*1.8)
  if pen and not pen.has_point(Vector2(q.x,q.z)): continue
  if not open(g,q.x,q.z,floor_at(g,q.x+.7,q.z),1.) or h.beasts.any(func(o): return flat(o.p,q)<1.9): continue
  var b=Beast.new()
  b.kind=kind
  b.p=Vector3(q.x,floor_at(g,q.x,q.z),q.z)
  b.yaw=random.randf()*TAU
  b.left=random.randf_range(1.,9.)
  b.grazing=random.randf()<.7
  b.graze=1. if b.grazing else 0.
  var tone=random.randf_range(.80,1.12)
  b.coat=Vector4(tone,tone*random.randf_range(.93,1.02),tone*random.randf_range(.86,1.),random.randf())
  if kind=="jaguar" and random.randf()<BLACK: b.coat=Vector4(.075,.070,.078,b.coat.w)
  b.node=MeshInstance3D.new()
  wear(b,"buck" if kind=="deer" and h.beasts.size()==0 else AT_REST.get(kind,kind))
  b.node.scale=Vector3.ONE*random.randf_range(.86,1.08)*(.62 if h.beasts.size()==n-1 and n>2 else 1.)
  b.node.visibility_range_end=DROP
  add_child(b.node)
  h.beasts.append(b)
 if h.beasts.is_empty(): return null
 taken[kind]=true
 herds.append(h)
 for b in h.beasts: place(g,b,0.)
 return h

func wear(b:Beast,key:String):
 b.node.mesh=meshes[key]
 b.node.material_override=coats[key]
 b.node.set_instance_shader_parameter("coat",b.coat)

func pod(g,p:Vector3,kind:String,taken:Dictionary):
 var out=pods.reduce(func(n,o): return n+(o.members.size() if o.kind==kind else 0),0)
 var n=random.randi_range(2,4) if kind=="dolphin" else 1
 if out+n>limit(kind): return null
 taken[kind]=true
 var o=Pod.new()
 o.kind=kind
 o.p=p
 o.yaw=random.randf()*TAU
 o.want=o.yaw
 o.speed=4.2 if kind=="dolphin" else .8
 for i in n:
  var m=Swimmer.new()
  m.side=(i-(n-1)*.5)*2.3+random.randf_range(-.5,.5)
  m.back=random.randf_range(0.,3.4)
  m.clock=i*.85+random.randf()*.4
  m.node=MeshInstance3D.new()
  m.node.mesh=meshes[kind]
  m.node.material_override=coats[kind]
  m.node.scale=Vector3.ONE*random.randf_range(.9,1.1)
  m.p=Vector3(p.x,-1.2,p.z)
  add_child(m.node)
  o.members.append(m)
 pods.append(o)
 swim(g,o,.016)
 return o

func shoal(_g,p:Vector3,taken:Dictionary):
 var n=random.randi_range(12,20)
 if shoals.size()*16+n>limit("fish"): return null
 taken["fish"]=true
 var s=Shoal.new()
 s.p=p
 s.yaw=random.randf()*TAU
 for i in n: s.fish.append(Vector4(random.randf()*TAU,random.randf_range(.3,1.7),random.randf_range(-.28,.28),random.randf()*TAU))
 shoals.append(s)
 return s

func cast(g,p:Vector3,taken:Dictionary):
 if crabs.size()+4>limit("crab"): return null
 taken["crab"]=true
 var n=random.randi_range(3,6)
 var made=[]
 for i in n:
  var q=p+Vector3(random.randf_range(-6.,6.),0.,random.randf_range(-6.,6.))
  var y:float=g.height(q.x,q.z)
  if y<.15 or y>2.4: continue
  var c=Crab.new()
  c.p=Vector3(q.x,y,q.z)
  c.home=c.p
  c.yaw=random.randf()*TAU
  c.left=random.randf()*3.
  made.append(c)
  crabs.append(c)
 return made

func stream(g):
 visible_share=AMOUNT[g.preferences.quality()]
 var here=Vector2i(floori(focus.x/CELL),floori(focus.z/CELL))
 var ring=ceili(REACH/CELL)
 var far=func(p:Vector3): return flat(p,focus)>DROP
 for f in flocks.duplicate(): if far.call(f.home): flocks.erase(f)
 for h in herds.duplicate():
  if h.beasts.all(func(b): return far.call(b.p)):
   for b in h.beasts: b.node.queue_free()
   herds.erase(h)
 for o in pods.duplicate():
  if far.call(o.p):
   for m in o.members: m.node.queue_free()
   pods.erase(o)
 for s in shoals.duplicate(): if flat(s.p,focus)>120.: shoals.erase(s)
 for c in crabs.duplicate(): if far.call(c.p): crabs.erase(c)
 for c in crocs.duplicate():
  if far.call(c.p):
   c.node.queue_free()
   crocs.erase(c)
 for key in cells.keys():
  var middle=(Vector2(key)+Vector2.ONE*.5)*CELL
  if middle.distance_to(Vector2(focus.x,focus.z))>DROP+CELL:
   cells.erase(key)
   sleepers.erase(key)
 var nearest=null
 var best=REACH+CELL*.5
 for z in range(here.y-ring,here.y+ring+1):
  for x in range(here.x-ring,here.x+ring+1):
   var key=Vector2i(x,z)
   if cells.has(key): continue
   var gap=((Vector2(key)+Vector2.ONE*.5)*CELL).distance_to(Vector2(focus.x,focus.z))
   if gap<best:
    best=gap
    nearest=key
 if nearest!=null: settle(g,nearest)

# ---- Every frame ----

func hear(g):
 sources.clear()
 var spin:float=g.impacts.spin
 if spin>.15 and g.state!="AIRCRAFT LOST": sources.append([g.craft.position,44.*spin])
 if g.walker.active: sources.append([g.player.position,48. if g.walker.firing else 15. if g.walker.running else 9.])
 elif g.rover.active: sources.append([g.player.position,60. if g.rover.firing else (11.+g.rover.velocity.length()*1.1)*(.5 if g.rover.quiet() else 1.)])
 for n in noises: sources.append([n.p,n.reach])

# The loudest thing for an animal here, or null when it is calm.
func threat(p:Vector3,bold:float):
 for s in sources: if s[0].distance_squared_to(p)<s[1]*s[1]*bold*bold: return s[0]
 return null

func advance(g,dt:float,eye:Vector3):
 var moved=flat(eye,focus)>400.
 focus=eye
 var night:bool=g.sky.hour<5.2 or g.sky.hour>19.6
 if moved or night!=dark:
  dark=night
  if moved: clear()
  else: changeover(g)
 sweep-=dt
 if moved:
  for i in 30: stream(g)
 elif sweep<=0.:
  sweep=.12
  stream(g)
 for n in noises.duplicate():
  n.left-=dt
  if n.left<=0.: noises.erase(n)
 hear(g)
 position=Vector3(roundf(eye.x),0.,roundf(eye.z))
 # What is far away moves in every other frame, by twice as much.
 odd=not odd
 for i in flocks.size():
  var f=flocks[i]
  var much=dt
  if f.birds.size() and flat(f.birds[0].p,eye)>70.:
   if (i&1==0)==odd: continue
   much*=2.
  fly(g,f,much)
 for i in herds.size():
  var h=herds[i]
  var much=dt
  if h.beasts.size() and flat(h.beasts[0].p,eye)>60.:
   if (i&1==0)==odd: continue
   much*=2.
  roam(g,h,much)
 for o in pods: swim(g,o,dt)
 for s in shoals: school(g,s,dt)
 for c in crabs: scuttle(g,c,dt)
 for c in crocs: lurk(g,c,dt)
 draw()

static func asleep(kind:String,night:bool) -> bool: return kind in (["parrot","kite"] if night else ["bat"])

# Parrots and soaring birds go to sleep and bats come out, and the other way round.
func changeover(g):
 for key in cells:
  for f in cells[key].duplicate():
   if not f is Flock or not asleep(f.kind,dark): continue
   flocks.erase(f)
   cells[key].erase(f)
   if not sleepers.has(key): sleepers[key]=[]
   sleepers[key].append([f.home,f.kind])
  for s in sleepers.get(key,[]).duplicate():
   if asleep(s[1],dark): continue
   sleepers[key].erase(s)
   var f=flock(g,s[0],s[1],{})
   if f: cells[key].append(f)

func cry(kind:String,p:Vector3):
 if calls.size()<6: calls.append([kind,p])

# ---- Birds ----

func post(f:Flock,b:Bird) -> Vector3:
 var a:float=f.turn+b.place.x*f.way
 var wide:float=f.wide+b.place.y
 return Vector3(f.home.x+cos(a)*wide,maxf(f.home.y,b.ground)+f.high+b.place.z+sin(f.turn*1.7+b.place.y)*1.6,f.home.z+sin(a)*wide)

func fly(g,f:Flock,dt:float):
 var w:Dictionary=WINGS[f.kind]
 f.turn+=f.way*w.cruise/f.wide*dt
 f.left-=dt
 f.fright=maxf(0.,f.fright-dt)
 var scare=null
 for b in f.birds:
  if b.resting: scare=threat(b.p,.9)
  if scare!=null: break
 if scare!=null and not f.flying:
  # One takes off and the rest follow.
  f.flying=true
  f.left=random.randf_range(16.,30.)
  f.fright=4.
  var away=(f.home-scare).slide(Vector3.UP).normalized()
  f.turn=atan2(away.z,away.x)
  for b in f.birds: b.wait=random.randf()*.6
  cry(f.kind,f.birds[0].p)
 elif f.left<=0.:
  f.left=random.randf_range(14.,38.)
  if f.flying:
   var calm=threat(f.home+Vector3.UP,1.3)==null
   if calm and not f.kind in ["kite","bat"] and (random.randf()<.6 or dark) and roost(g,f):
    f.flying=false
    for b in f.birds:
     b.landing=true
     b.wait=random.randf()*3.5
  elif not dark:
   f.flying=true
   for b in f.birds: b.wait=random.randf()*2.2
  if random.randf()<.7 and not dark: cry(f.kind,f.birds[0].p)
 var hub:Vector3=g.craft.position
 var blown:bool=g.impacts.spin>.3
 for b in f.birds:
  b.wait-=dt
  if b.resting:
   if f.flying and b.wait<=0.:
    b.resting=false
    b.landing=false
    b.v=Vector3.FORWARD.rotated(Vector3.UP,b.yaw)*2.+Vector3.UP*2.6
   else:
    rest(f,b,dt)
    continue
  var goal:Vector3=b.seat if b.landing and b.wait<=0. else post(f,b)
  var to=goal-b.p
  var gap=to.length()
  var pace:float=w.cruise*(1.+.5*signf(f.fright))
  if b.landing and b.wait<=0.:
   pace*=clampf(gap/9.,.16,1.)
   # Come in over the ground and settle from just above the spot.
   if gap>2.5: to.y+=minf(2.2,gap*.22)
   if gap<.22:
    b.p=goal
    b.resting=true
    b.landing=false
    b.wait=random.randf()*4.
    continue
  elif gap>20.: pace*=1.25
  var want=to.normalized()*pace
  if blown:
   var d=b.p-hub
   var near=d.length()
   if near<19.: want+=d.normalized()*(19.-near)*1.5
  b.look-=dt
  if b.look<=0.:
   b.look=.3+b.phase*.01
   b.ground=maxf(0.,g.height(b.p.x+b.v.x*.6,b.p.z+b.v.z*.6))
  var ground=b.ground+1.2
  if not b.landing and b.p.y<ground+2.: want.y+=(ground+2.-b.p.y)*2.
  b.v=b.v.lerp(want,1.-exp(-dt*(3.4 if b.landing else 1.9)))
  if f.kind=="bat": b.v+=Vector3(sin(b.phase*.31),sin(b.phase*.23+1.),cos(b.phase*.27))*dt*26.
  b.p+=b.v*dt
  var face=atan2(-b.v.x,-b.v.z)
  var turned=wrapf(face-b.yaw,-PI,PI)
  b.yaw+=turned*(1.-exp(-dt*7.))
  b.roll=lerpf(b.roll,clampf(turned*1.9,-.95,.95),1.-exp(-dt*4.))
  b.open=minf(1.,b.open+dt*5.)
  # Flap to climb and turn, and glide in between.
  var effort=clampf(.5+b.v.y*.35,.0,1.3)
  var coasting=sin(f.turn*3.+b.place.y*2.)<w.glide*2.-1. and b.v.y<1.
  var force:float=0. if coasting and f.fright<=0. else w.force*effort
  if b.landing and gap<4.: force=w.force*1.1
  b.force=lerpf(b.force,force,1.-exp(-dt*4.))
  b.phase+=dt*w.beat*(.75+.35*effort)
  b.peck=0.

func rest(f:Flock,b:Bird,dt:float):
 b.open=maxf(0.,b.open-dt*3.5)
 b.force=b.open*.5
 b.phase+=dt*9.
 b.roll=lerpf(b.roll,0.,minf(1.,dt*6.))
 b.v=Vector3.ZERO
 if b.wait<=0.:
  b.wait=random.randf_range(.7,4.)
  b.place.z=1. if random.randf()<.34 and not f.kind in ["parrot"] else 0.
  if random.randf()<.5: b.v.x=random.randf_range(-.9,.9)
 b.yaw+=b.v.x
 b.peck=lerpf(b.peck,b.place.z*(.75+.25*sin(b.phase*.9)),minf(1.,dt*6.))

# ---- Animals on land ----

func roam(g,h:Herd,dt:float):
 h.fright=maxf(0.,h.fright-dt)
 var legs:Dictionary=LEGS[h.kind]
 var scare=null
 for b in h.beasts:
  if b.doing!="hide": scare=threat(b.p+Vector3.UP*.5,legs.bold)
  if scare!=null: break
 if scare!=null:
  if h.fright<=0.: cry(h.kind,h.beasts[0].p)
  h.fright=5.5
  h.from=scare
 for b in h.beasts:
  b.left-=dt
  b.think-=dt
  match b.doing:
   "climb","hide","descend": scale_tree(g,h,b,dt)
   _:
    if h.fright>0. and b.doing!="run":
     if b.left>.35: b.left=random.randf()*.35
     elif b.left<=0.:
      b.doing="run"
      b.think=0.
      b.tree=null
      if h.kind=="monkey": bolt(g,h,b)
      elif h.kind=="jaguar": wear(b,"jaguar")
    elif h.fright<=0. and b.doing=="run":
     b.doing="stand"
     b.grazing=false
     b.left=random.randf_range(2.,5.)
     h.home=h.home.lerp(b.p,.5)
    elif h.kind=="jaguar" and h.fright<=0. and stare(h,b,legs,dt): pass
    elif b.left<=0. and b.doing!="run": decide(g,h,b)
    move(g,h,b,legs,dt)
  place(g,b,dt)

func decide(g,h:Herd,b:Beast):
 if b.doing=="stand" and random.randf()<.45:
  var q=h.home+Vector3.FORWARD.rotated(Vector3.UP,random.randf()*TAU)*random.randf_range(1.,11.)
  if (h.pen==null or h.pen.has_point(Vector2(q.x,q.z))) and open(g,q.x,q.z,floor_at(g,q.x+.7,q.z),1.):
   b.goal=q
   b.doing="walk"
   b.left=14.
   if AT_REST.has(h.kind): wear(b,h.kind)
   return
 stop(b)

func stop(b:Beast):
 if b.kind=="monkey" and b.doing!="stand" or b.kind=="jaguar" and random.randf()<.6: wear(b,AT_REST[b.kind])
 b.doing="stand"
 b.grazing=random.randf()<.66
 b.left=random.randf_range(2.5,11.)

# A jaguar gets up, turns to whoever comes and looks. It slips away when they come closer.
func stare(_h:Herd,b:Beast,legs:Dictionary,dt:float) -> bool:
 var seen=threat(b.p+Vector3.UP*.5,legs.bold*WATCH)
 if seen==null: return false
 if b.node.mesh!=meshes.jaguar: wear(b,"jaguar")
 b.doing="stand"
 b.grazing=false
 b.left=random.randf_range(2.,5.)
 var bend=wrapf(heading(seen-b.p)-b.yaw,-PI,PI)
 if absf(bend)>.12:
  b.yaw+=clampf(bend,-dt*1.3,dt*1.3)
  b.phase+=dt*5.
  b.turning=.45
  b.placed=Vector3.INF
 return true

# A monkey heads for the closest tree that is not towards the danger.
func bolt(g,h:Herd,b:Beast):
 wear(b,"monkey")
 var best=34.
 for item in g.forest.trees_near(Vector2(b.p.x,b.p.z),30.):
  var at:Vector3=item[0].origin
  var gap=flat(at,b.p)
  if (at-b.p).dot(h.from-b.p)>0.: gap+=12.
  if gap<best and item[2]!=g.forest.PALM:
   best=gap
   b.tree=item

func move(g,h:Herd,b:Beast,legs:Dictionary,dt:float):
 var want=0.
 var aim=b.yaw
 match b.doing:
  "walk":
   want=legs.walk
   aim=heading(b.goal-b.p)
   if flat(b.goal,b.p)<.5: stop(b)
  "run":
   want=legs.run
   if b.tree!=null:
    var at:Vector3=b.tree[0].origin
    aim=heading(at-b.p)
    if flat(at,b.p)<g.forest.trunk(b.tree).x+.35:
     b.doing="climb"
     b.goal=Vector3(at.x,g.forest.trunk(b.tree).y*.85,at.z)
     return
   elif b.think<=0.:
    b.think=random.randf_range(.3,.5)
    b.goal=escape(g,h,b)
   if b.tree==null: aim=heading(b.goal-b.p)
 b.speed=move_toward(b.speed,want,dt*(9. if b.doing=="run" else 2.))
 if b.speed>.02:
  var bend=wrapf(aim-b.yaw,-PI,PI)
  b.yaw+=clampf(bend,-dt*(4.5 if b.doing=="run" else 1.6),dt*(4.5 if b.doing=="run" else 1.6))
  var step=Vector3.FORWARD.rotated(Vector3.UP,b.yaw)*b.speed*dt
  b.probe-=dt
  if b.probe<=0.:
   b.probe=.08 if b.doing=="run" else .2
   var far=b.speed*.22+.45
   var ahead=b.p+step.normalized()*far
   b.barred=b.tree==null and not (h.pen==null or h.pen.has_point(Vector2(ahead.x,ahead.z))) or b.tree==null and not open(g,ahead.x,ahead.z,b.p.y,far)
  if not b.barred: b.p+=step
  else:
   b.speed=0.
   b.probe=0.
   b.think=0.
   if b.doing=="walk": stop(b)
   else: b.yaw+=dt*3.
 if b.speed>.02:
  for o in h.beasts:
   if o==b or o.doing in ["climb","hide","descend"]: continue
   var d=(b.p-o.p).slide(Vector3.UP)
   if d.length_squared()<1.1 and d.length_squared()>1e-5: b.p+=d.normalized()*dt*.9
 var tall:float=Creatures.BEASTS[b.kind].tall
 var gallop=smoothstep(legs.walk*1.6,legs.run*.7,b.speed)
 b.phase+=b.speed*dt*TAU/(tall*lerpf(1.5,3.9,gallop))
 b.graze=move_toward(b.graze,1. if b.doing=="stand" and b.grazing and not AT_REST.has(b.kind) else 0.,dt*1.6)

static func heading(d:Vector3) -> float: return atan2(-d.x,-d.z)

# Tries a fan of headings and takes the clearest one that leads away.
func escape(g,h:Herd,b:Beast) -> Vector3:
 var away=(b.p-h.from).slide(Vector3.UP)
 if away.length_squared()<.01: away=Vector3.RIGHT
 away=away.normalized()
 var best=-INF
 var found=b.p+away*6.
 for turn in [0.,.5,-.5,1.05,-1.05,1.7,-1.7]:
  var way=away.rotated(Vector3.UP,turn)
  var score=cos(turn)+random.randf()*.35
  if h.pen and not h.pen.has_point(Vector2(b.p.x+way.x*3.,b.p.z+way.z*3.)): score-=4.
  var from=b.p
  for reach in [2.5,6.,11.]:
   var q=b.p+way*reach
   if not open(g,q.x,q.z,from.y,flat(q,from)): score-=4./reach
   from=Vector3(q.x,floor_at(g,q.x,q.z),q.z)
  if score>best:
   best=score
   found=b.p+way*8.
 return found

func scale_tree(g,h:Herd,b:Beast,dt:float):
 var root:Vector3=b.tree[0].origin
 var side=(b.p-root).slide(Vector3.UP).normalized()
 if side==Vector3.ZERO: side=Vector3.RIGHT
 var hold=root+side*(g.forest.trunk(b.tree).x*.55+.12)
 match b.doing:
  "climb":
   b.speed=2.6
   b.p=Vector3(hold.x,b.p.y+dt*2.6,hold.z)
   b.yaw=heading(-side)
   b.phase+=dt*13.
   if b.p.y>root.y+b.goal.y:
    b.doing="hide"
    b.node.hide()
    b.left=random.randf_range(14.,24.)
  "hide":
   b.speed=0.
   if b.left<=0. and h.fright<=0. and threat(root+Vector3.UP,1.4)==null:
    b.doing="descend"
    b.node.show()
  "descend":
   b.speed=1.3
   b.p=Vector3(hold.x,b.p.y-dt*1.3,hold.z)
   b.phase-=dt*7.
   if b.p.y<=floor_at(g,hold.x,hold.z)+.1:
    b.p+=side*.5
    b.yaw=heading(side)
    b.goal=h.home
    b.tree=null
    b.doing="walk"
    b.left=12.

func place(g,b:Beast,dt:float):
 var climbing:bool=b.doing in ["climb","descend"]
 if b.doing=="hide": return
 if b.p!=b.placed or absf(b.speed)>.001 or dt==0.:
  var half:float=Creatures.BEASTS[b.kind].long*.5
  var f=Vector3.FORWARD.rotated(Vector3.UP,b.yaw)
  var pitch=PI*.46
  if not climbing:
   var front=floor_at(g,b.p.x+f.x*half,b.p.z+f.z*half)
   var back=floor_at(g,b.p.x-f.x*half,b.p.z-f.z*half)
   pitch=atan2(front-back,half*2.) if b.node.mesh!=meshes.sitting else 0.
   var y=(front+back)*.5
   b.p.y=y if dt==0. or absf(y-b.p.y)<.004 else lerpf(b.p.y,y,1.-exp(-dt*14.))
  b.tilt=pitch if dt==0. else lerp_angle(b.tilt,pitch,1.-exp(-dt*8.))
  b.placed=b.p
  b.node.basis=Basis.from_euler(Vector3(b.tilt,b.yaw,0.)).scaled_local(Vector3.ONE*b.node.scale.x)
 b.node.position=b.p-position
 var legs:Dictionary=LEGS[b.kind]
 var gallop=0. if climbing else smoothstep(legs.walk*1.6,legs.run*.7,b.speed)
 b.turning=maxf(0.,b.turning-dt*2.)
 var gait=Vector4(fmod(b.phase,TAU),maxf(b.turning,clampf(b.speed/legs.walk,0.,1.)),b.graze if b.kind!="jaguar" or b.doing!="stand" else -.12,gallop)
 if gait!=b.gait:
  b.gait=gait
  b.node.set_instance_shader_parameter("gait",gait)

# ---- On the river bank ----

# Looks for a gentle bank in the wetlands with water right in front of it.
func bank(g,corner:Vector2):
 if crocs.size()>=limit("crocodile") or random.randf()>.75: return
 var most=random.randi_range(1,3)
 for i in 26:
  var q=corner+Vector2(random.randf(),random.randf())*CELL
  var y:float=g.height(q.x,q.y)
  if y<.25 or y>1.15 or not Zones.FOOTPRINT.has_point(q) or g.forest.biome(q,y,0.)!=Forest.DELTA: continue
  var p=Vector3(q.x,y,q.y)
  if g.roof_at(q,3.).size.y>0. or g.roads.deck(q)>.0 or flat(p,Zones.POSITIONS[0])<30.: continue
  if crocs.any(func(c): return flat(c.bed,p)<4.5): continue
  var way=null
  for k in 12:
   var d=Vector2.from_angle(TAU*k/12.)
   var clear=true
   for reach in [2.,4.,6.]: if g.height(q.x+d.x*reach,q.y+d.y*reach)>y+.1: clear=false
   if clear and g.height(q.x+d.x*9.,q.y+d.y*9.)<-.75 and g.height(q.x+d.x*13.,q.y+d.y*13.)<-.75:
    way=d
    break
  if way==null or g.impacts.solids.push(p+Vector3.UP*.5,1.2,.1,.4)!=Vector3.ZERO: continue
  if not g.forest.trees_near(q,2.2).is_empty(): continue
  var c=Croc.new()
  c.bed=p
  c.pool=Vector3(q.x+way.x*13.,0.,q.y+way.y*13.)
  c.p=p
  c.yaw=heading(Vector3(way.x,0.,way.y))+random.randf_range(-.7,.7)
  c.left=random.randf_range(4.,20.)
  c.phase=random.randf()*TAU
  c.node=MeshInstance3D.new()
  c.node.mesh=meshes.crocodile
  c.node.material_override=coats.crocodile
  c.node.visibility_range_end=DROP
  c.node.scale=Vector3.ONE*random.randf_range(.78,1.16)
  var tone=random.randf_range(.72,1.08)
  c.node.set_instance_shader_parameter("coat",Vector4(tone,tone*random.randf_range(.94,1.04),tone*random.randf_range(.82,1.),random.randf()))
  if random.randf()<.35:
   c.doing="float"
   c.afloat=1.
   c.p=c.pool
  add_child(c.node)
  crocs.append(c)
  lurk(g,c,0.)
  if crocs.size()>=limit("crocodile") or crocs.filter(func(o): return Rect2(corner,Vector2.ONE*CELL).has_point(Vector2(o.bed.x,o.bed.z))).size()>=most: return

func lurk(g,c:Croc,dt:float):
 c.left-=dt
 c.fright=maxf(0.,c.fright-dt)
 var scare=threat(c.p+Vector3.UP*.3,1.)
 var ground:float=g.height(c.p.x,c.p.z)
 var aim=c.yaw
 var pace=0.
 if scare!=null:
  if c.doing in ["bask","climb"]:
   if c.fright<=0. and random.randf()<.5: cry("crocodile",c.p)
   c.doing="slide"
  elif c.doing=="float": c.doing="dive"
  c.fright=12.
 match c.doing:
  "bask":
   if c.left<=0.:
    # Now and then it opens its mouth to cool down, and some day it goes for a swim.
    c.left=random.randf_range(7.,24.)
    c.gape=random.randf_range(.5,1.) if c.gape==0. and random.randf()<.6 else 0.
    if random.randf()<.10: c.doing="slide"
  "slide":
   aim=heading(c.pool-c.p)
   pace=4.2 if c.fright>0. else .8
   c.gape=0.
   if ground<-.55:
    spray(g,Vector3(c.p.x,Swell.height(g,c.p),c.p.z))
    c.doing="dive" if c.fright>0. else "float"
    c.left=random.randf_range(25.,60.)
  "dive","float":
   if c.doing=="dive":
    pace=2.4
    if c.fright<=0.:
     c.doing="float"
     c.left=random.randf_range(25.,60.)
   else: pace=.28
   c.think-=dt
   if c.think<=0.:
    c.think=random.randf_range(.5,1.4)
    c.want=c.yaw+random.randf_range(-.5,.5)
    if c.fright>0. and scare!=null: c.want=heading(c.p-scare)
    elif flat(c.p,c.pool)>16.: c.want=heading(c.pool-c.p)
    c.want+=steer(g,c)
   aim=c.want
   if c.doing=="float" and c.left<=0. and threat(c.bed,1.5)==null: c.doing="climb"
  "climb":
   aim=heading(c.bed-c.p)
   pace=.75
   if flat(c.bed,c.p)<.5:
    c.doing="bask"
    c.left=random.randf_range(20.,60.)
 c.speed=move_toward(c.speed,pace,dt*(9. if c.doing=="slide" else 1.6))
 var bend=wrapf(aim-c.yaw,-PI,PI)
 var swing:float=(2.6 if c.fright>0. else .8)*(1. if c.speed>.02 else 0.)
 c.yaw+=clampf(bend,-dt*swing,dt*swing)
 var f=Vector3.FORWARD.rotated(Vector3.UP,c.yaw)
 if c.speed>.01:
  # It turns on the spot before it goes the wrong way.
  var step=f*c.speed*dt*clampf(cos(bend)+.25,0.,1.)
  var next:float=g.height(c.p.x+step.x,c.p.z+step.z)
  if not (c.doing in ["dive","float"] and next>-.5): c.p+=step
  elif c.doing=="float": c.think=0.
 ground=g.height(c.p.x,c.p.z)
 var top=Swell.height(g,c.p)
 var wet=smoothstep(.05,-.45,ground-top*.5)
 c.afloat=move_toward(c.afloat,wet,dt*1.6) if dt>0. else wet
 c.deep=move_toward(c.deep,1. if c.doing=="dive" else 0.,dt*(.7 if c.doing=="dive" else .25))
 # Afloat, the eyes and the plates along the back stay above the water.
 var size:float=c.node.scale.x
 var swim_y=maxf(ground+.05,top-.262*size-c.deep*.95)
 var shore=(g.height(c.p.x+f.x,c.p.z+f.z)+g.height(c.p.x-f.x,c.p.z-f.z))*.5
 c.p.y=lerpf(shore,swim_y,c.afloat)
 var slope=atan2(g.height(c.p.x+f.x,c.p.z+f.z)-g.height(c.p.x-f.x,c.p.z-f.z),2.)*(1.-c.afloat)
 c.tilt=slope if dt==0. else lerpf(c.tilt,slope,1.-exp(-dt*6.))
 c.jaws=move_toward(c.jaws,c.gape if c.doing=="bask" else 0.,dt*.7)
 var hard=clampf(c.speed/(1. if c.afloat<.5 else 1.6),.10 if c.afloat>.5 else 0.,1.)
 c.phase+=dt*(2.2+c.speed*2.6)*(1. if hard>0. else 0.)
 c.node.transform=Transform3D(Basis.from_euler(Vector3(c.tilt,c.yaw,0.)).scaled_local(Vector3.ONE*size),c.p-position)
 c.node.set_instance_shader_parameter("gait",Vector4(fmod(c.phase,TAU),hard,c.jaws,c.afloat))

# The smallest turn that keeps a crocodile in the water.
func steer(g,c:Croc) -> float:
 var best=-INF
 var bend=0.
 for turn in [0.,.6,-.6,1.3,-1.3,2.3,-2.3,PI]:
  var score=cos(turn)
  for reach in [3.,6.]:
   var q=c.p+Vector3.FORWARD.rotated(Vector3.UP,c.want+turn)*reach
   score-=maxf(0.,g.height(q.x,q.z)+.9)*4.
  if score>best:
   best=score
   bend=turn
 return bend

# ---- Sea life ----

func swim(g,o:Pod,dt:float):
 o.fright=maxf(0.,o.fright-dt)
 o.think-=dt
 var whale:bool=o.kind=="dolphin"
 var deep=-3.4 if whale else -.9
 var boat:bool=g.rover.active and g.rover.water()
 for n in noises:
  if flat(n.p,o.p)<n.reach*.9: o.fright=9.
 var pace=4.4 if whale else .75
 if o.think<=0.:
  o.think=random.randf_range(.5,1.2)
  o.want=o.yaw+random.randf_range(-.35,.35)
  if whale and boat and o.fright<=0. and flat(g.player.position,o.p)<120.:
   # Come over and play in the bow wave.
   var f:Vector3=g.rover.facing()
   var side=signf((o.p-g.player.position).dot(f.cross(Vector3.UP)))
   o.want=heading(g.player.position+f*(7.+g.rover.velocity.length()*.8)+f.cross(Vector3.UP)*side*6.-o.p)
  # Keep to deep water.
  var best=-INF
  var bend=0.
  for turn in [0.,.5,-.5,1.1,-1.1,2.2,-2.2]:
   var q=o.p+Vector3.FORWARD.rotated(Vector3.UP,o.want+turn)*(13. if whale else 5.)
   var d:float=g.height(q.x,q.z)
   var score=cos(turn)-maxf(0.,d-deep)*3.-(maxf(0.,-4.5-d) if not whale else 0.)
   if score>best:
    best=score
    bend=turn
  o.want+=bend
 if whale and boat and o.fright<=0. and flat(g.player.position,o.p)<120.: pace=clampf(g.rover.velocity.length()*1.04+(2. if flat(g.player.position,o.p)>16. else 0.),4.,15.)
 if o.fright>0.: pace*=1.8
 o.speed=move_toward(o.speed,pace,dt*3.)
 o.yaw+=clampf(wrapf(o.want-o.yaw,-PI,PI),-dt*1.1,dt*1.1)
 var f=Vector3.FORWARD.rotated(Vector3.UP,o.yaw)
 o.p+=f*o.speed*dt
 o.deep=move_toward(o.deep,1. if o.fright>0. else 0.,dt*.8)
 var across=f.cross(Vector3.UP)
 for m in o.members:
  var at=o.p+across*m.side-f*m.back
  var ground:float=g.height(at.x,at.z)
  var top=Swell.height(g,at)
  m.phase+=dt*(4.+o.speed*.9) if whale else dt*2.2
  m.clock+=dt
  if whale:
   var span=clampf(1.05+o.speed*.03,1.,1.5)
   var cycle=5.2
   var u=fposmod(m.clock,cycle)
   var y=-1.25-o.deep*2.6
   var nose=0.
   var air=false
   if u<span and o.deep<.3 and ground<-2.2:
    # A leap: out of the water, over and back in.
    var t=u/span
    y=lerpf(-.75,-.75,t)+sin(t*PI)*2.
    nose=cos(t*PI)*.85
    air=y>-.08
   elif u>cycle*.5 and u<cycle*.5+1.3 and o.deep<.3:
    # Up for a breath.
    var t=(u-cycle*.5)/1.3
    y=lerpf(-1.25,-.06,sin(t*PI))
    nose=cos(t*PI)*.28
   if air!=m.airborne:
    m.airborne=air
    spray(g,Vector3(at.x,top,at.z)+f*.5)
   m.p=Vector3(at.x,maxf(ground+.4,top+y),at.z)
   m.node.transform=Transform3D(Basis.from_euler(Vector3(nose,o.yaw,0.)).scaled_local(Vector3.ONE*m.node.scale.x),m.p-position)
   m.node.set_instance_shader_parameter("gait",Vector4(m.phase,1. if not air else .5,nose*.8,0.))
  else:
   var breath=maxf(0.,sin(m.clock*.21))
   var y=lerpf(top-.75-o.deep*1.5,top-.20,breath)
   m.p=Vector3(at.x,maxf(ground+.10,y),at.z)
   m.node.transform=Transform3D(Basis.from_euler(Vector3(.05*sin(m.clock*.9),o.yaw,.06*sin(m.clock*.7))).scaled_local(Vector3.ONE*m.node.scale.x),m.p-position)
   m.node.set_instance_shader_parameter("gait",Vector4(m.phase,1.,0.,0.))

# White water where a dolphin breaks the surface.
func spray(g,p:Vector3):
 if flat(p,focus)>95.: return
 g.weapons.water_sheet(p,false)
 for i in 9: g.weapons.puff(p,Vector3(random.randf_range(-1.1,1.1),random.randf_range(1.2,3.),random.randf_range(-1.1,1.1)),Color(.86,.94,.97,.7),random.randf_range(.3,.6),random.randf_range(.03,.09),.03,15.,.05)
 g.atmosphere.waves.splash(p,.35)
 cry("dolphin",p)

func school(g,s:Shoal,dt:float):
 s.fright=maxf(0.,s.fright-dt)
 s.think-=dt
 if s.fright<=0. and threat(Vector3(s.p.x,0.,s.p.z),.5)!=null: s.fright=2.5
 if s.think<=0.:
  s.think=random.randf_range(.8,2.2)
  var best=-INF
  var from=s.yaw
  for turn in [0.,.7,-.7,1.6,-1.6,3.]:
   var q=s.p+Vector3.FORWARD.rotated(Vector3.UP,from+turn)*3.5
   var d:float=g.height(q.x,q.z)
   var score=cos(turn)*.5+random.randf()*.4-maxf(0.,d+.75)*6.-maxf(0.,-2.8-d)*.8
   if score>best:
    best=score
    s.yaw=from+turn
 s.p+=Vector3.FORWARD.rotated(Vector3.UP,s.yaw)*dt*(.55 if s.fright<=0. else 2.6)
 s.spread=lerpf(s.spread,2.6 if s.fright>0. else 1.,1.-exp(-dt*(6. if s.fright>0. else .8)))
 for i in s.fish.size():
  s.fish[i].x+=dt*(.5+.35*sin(s.fish[i].w))*(1. if s.fright<=0. else 3.)
  s.fish[i].w+=dt*(5. if s.fright<=0. else 15.)

func scuttle(g,c:Crab,dt:float):
 c.left-=dt
 var scare=threat(c.p,.42)
 if scare!=null:
  # Down its hole.
  c.dug=minf(1.,c.dug+dt*3.)
  c.pace=0.
  c.left=random.randf_range(2.,6.)
  return
 if c.left<=0.:
  c.left=random.randf_range(.5,2.6)
  c.pace=0. if c.pace>0. or random.randf()<.3 else random.randf_range(.25,.8)
  c.yaw=random.randf()*TAU if flat(c.p,c.home)<5. else heading(c.home-c.p)+PI*.5
 if c.left<1.5: c.dug=maxf(0.,c.dug-dt*1.5)
 if c.pace>0. and c.dug<=0.:
  # Crabs walk sideways.
  var q=c.p+Vector3.RIGHT.rotated(Vector3.UP,c.yaw)*c.pace*dt*-1.
  var y:float=g.height(q.x,q.z)
  if y>.12 and y<2.6: c.p=Vector3(q.x,y,q.z)
  else: c.pace=0.
  c.phase+=dt*c.pace*38.

# ---- Drawing ----

func put(key:String,i:int,t:Transform3D,a:float,b:float,c:float,d:float):
 var out:PackedFloat32Array=buffers[key]
 var k=i*16
 var o=t.origin-position
 out[k]=t.basis.x.x; out[k+1]=t.basis.y.x; out[k+2]=t.basis.z.x; out[k+3]=o.x
 out[k+4]=t.basis.x.y; out[k+5]=t.basis.y.y; out[k+6]=t.basis.z.y; out[k+7]=o.y
 out[k+8]=t.basis.x.z; out[k+9]=t.basis.y.z; out[k+10]=t.basis.z.z; out[k+11]=o.z
 out[k+12]=a; out[k+13]=b; out[k+14]=c; out[k+15]=d

func draw():
 var counts={}
 for key in batches: counts[key]=0
 for f in flocks:
  for b in f.birds:
   var i:int=counts[f.kind]
   if i*16>=buffers[f.kind].size(): break
   var climb=0. if b.resting else clampf(asin(clampf(b.v.normalized().y,-1.,1.)),-.7,.7)*.7
   put(f.kind,i,Transform3D(Basis.from_euler(Vector3(climb,b.yaw,b.roll)),b.p),fmod(b.phase,TAU),b.open,b.force,b.peck)
   counts[f.kind]=i+1
 for s in shoals:
  for v in s.fish:
   var i:int=counts.fish
   if i*16>=buffers.fish.size(): break
   var p=s.p+Vector3(cos(v.x)*v.y*s.spread,0.,sin(v.x)*v.y*s.spread)
   p.y=minf(-.30,maxf(s.p.y,-1.5)+v.z*.8)
   put("fish",i,Transform3D(Basis(Vector3.UP,atan2(sin(v.x),-cos(v.x))+.5*sin(v.w*.2)),p),fmod(v.w,TAU),.5,0.,0.)
   counts.fish=i+1
 for c in crabs:
  if c.dug>=1.: continue
  var i:int=counts.crab
  if i*16>=buffers.crab.size(): break
  put("crab",i,Transform3D(Basis(Vector3.UP,c.yaw),c.p-Vector3.UP*c.dug*.17),fmod(c.phase,TAU),clampf(c.pace*2.,0.,1.),0.,0.)
  counts.crab=i+1
 for key in batches:
  var many:MultiMesh=batches[key].multimesh
  if counts[key]>0: many.buffer=buffers[key]
  many.visible_instance_count=counts[key]
  batches[key].visible=counts[key]>0
