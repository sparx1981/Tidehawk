extends Node3D

const Strongholds=preload("res://strongholds.gd")
const Kit=preload("res://hostile_kit.gd")
const WAKE=125.          # Build a garrison this far beyond its perimeter.
const SLEEP=185.
const IDLE=50.          # Beyond this a calm garrison updates ten times a second.
const CALM_AFTER=11.     # Seconds outside the perimeter before an alarm ends.
const CALL_TIME=16.      # A live radio brings help after this long.
const MAX_WAVES=2
const DOWN_TIME=6.
const PAD_CLEAR=4.6
const INK=Color("081e27")
const AMBER=Color("ffcf5e")

# reach: firing range. sight: detection range. move: metres per second.
const KINDS={
 "rifleman":{"hp":2,"arm":"rifle","sight":21.,"move":1.5,"foot":true,"r":.4},
 "skirmisher":{"hp":1,"arm":"rifle","sight":23.,"move":3.6,"foot":true,"r":.4},
 "rocketeer":{"hp":3,"arm":"rpg","sight":23.,"move":1.2,"foot":true,"r":.4,"mark":"rocket"},
 "gunner":{"hp":7,"arm":"mg","sight":21.,"move":.8,"foot":true,"r":.5},
 "incendiary":{"hp":2,"arm":"firebomb","sight":18.,"move":2.1,"foot":true,"r":.5,"blast":3.6},
 "comms":{"hp":2,"arm":"","sight":26.,"move":1.4,"foot":true,"r":.5,"mark":"radio"},
 "medic":{"hp":3,"arm":"","sight":18.,"move":2.2,"foot":true,"r":.5,"mark":"medic"},
 "checkpoint":{"hp":14,"arm":"rifle","sight":22.,"r":1.9,"top":1.9,"muzzle":Vector3(.4,1.1,.2)},
 "tower":{"hp":12,"arm":"sniper","sight":34.,"r":1.3,"top":4.6,"muzzle":Vector3(.12,4.5,-1.2)},
 "flak":{"hp":16,"arm":"flak","sight":24.,"r":1.5,"top":1.,"gun":Vector3(0.,.66,0.),"muzzle":Vector3(0.,.34,-1.95)},
 "mast":{"hp":20,"arm":"","sight":0.,"r":1.4,"top":3.2},
 "depot":{"hp":14,"arm":"","sight":0.,"r":2.3,"top":1.2,"blast":7.5,"crate":true},
 "technical":{"hp":11,"arm":"mg","sight":22.,"move":5.2,"r":1.,"top":.9,"gun":Vector3(0.,.72,.70),"muzzle":Vector3(0.,.47,-1.3)},
 "truck":{"hp":14,"arm":"","sight":0.,"move":3.8,"r":1.4,"top":1.,"crate":true},
 "tanker":{"hp":12,"arm":"","sight":0.,"move":3.8,"r":1.4,"top":1.,"crate":true,"blast":6.},
 "boat":{"hp":14,"arm":"mg","sight":24.,"move":4.2,"r":1.6,"top":.9,"gun":Vector3(0.,.62,-1.35),"muzzle":Vector3(0.,.47,-1.3),"sea":true},
 "hangar":{"hp":18,"arm":"","sight":0.,"r":3.,"top":1.5},
 "scout":{"hp":9,"arm":"mg","sight":32.,"r":1.4,"top":.1,"air":true,"muzzle":Vector3(.48,-.44,-1.7)},
 "seaplane":{"hp":8,"arm":"","sight":0.,"r":1.8,"top":.1,"air":true}
}
# turn is homing in radians per second. Fast flying or a ridge defeats it.
const ARMS={
 "rifle":{"reach":16.,"speed":19.,"damage":1.5,"burst":3,"gap":.12,"rest":2.3,"spread":.050,"size":.62},
 "mg":{"reach":18.,"speed":21.,"damage":2.,"burst":6,"gap":.09,"rest":2.1,"spread":.050,"size":.78},
 "sniper":{"reach":26.,"speed":38.,"damage":5.,"burst":1,"gap":0.,"rest":3.4,"spread":.012,"size":1.15},
 "flak":{"reach":20.,"speed":14.,"damage":8.,"burst":1,"gap":.24,"rest":1.6,"spread":.020,"size":1.5},
 "firebomb":{"reach":11.,"speed":11.,"damage":6.,"burst":1,"gap":0.,"rest":3.,"spread":.05,"size":1.7},
 "rpg":{"reach":18.,"speed":12.5,"damage":13.,"burst":1,"gap":0.,"rest":5.2,"spread":.02,"turn":.55,"life":2.6}
}
# Attack aircraft mark a line on the ground, wait, then rake it end to end.
const RUNS={"seaplane":{"speed":33.,"warn":1.35,"damage":3.,"height":5.5,"rest":7.}}
const TITLES={"rifleman":"rifle fire","skirmisher":"rifle fire","rocketeer":"a rocket soldier","gunner":"a heavy gunner",
 "incendiary":"a firebomb","checkpoint":"checkpoint guards","tower":"a tower sniper","flak":"anti-air fire","depot":"a fuel depot blast",
 "tanker":"a tanker blast","technical":"a gun truck","boat":"a patrol boat","scout":"a scout helicopter","seaplane":"an attack seaplane"}
const SORTIES=3          # Aircraft one hangar can launch per alarm.

class Unit:
 var id:String
 var kind:String
 var spec:Dictionary
 var node:Node3D
 var gun:Node3D
 var hp:int
 var full:int
 var pending=0        # Damage already in the air. ordnance.gd keeps this count.
 var aim=.7
 var core=false       # Must fall before the site is liberated.
 var home:Vector3
 var track:=PackedVector3Array()
 var marks:=PackedFloat32Array() # Distance along the track at each point.
 var along=0.
 var way=1.
 var length=0.
 var course=-1        # Which stretch of road, so queues form only on one road.
 var side=0.
 var lane=0.
 var ahead=Vector3.FORWARD
 var clock=0.
 var burst=0
 var down=0.
 var phase=0.
 var goal:Vector3
 var velocity:Vector3
 var mode=0           # Attack aircraft: 0 away, 1 line marked, 2 on the run.

class Site:
 var rank:int
 var center:Vector3
 var radius:float
 var units:Array[Unit]=[]
 var alert=false
 var calm=0.
 var call=0.
 var waves=0
 var pulse=0.
 var launch=4.
 var sorties=0
 var rest=0.

class Round:
 var p:Vector3
 var v:Vector3
 var life:float
 var damage:float
 var size=1.
 var turn=0.
 var node:Node3D
 var trail=0.
 var by=""

var kit=Kit.new()
var layouts={}           # rank -> settled posts, fixed for the session
var sites={}             # rank -> Site while the player is near
var pads={}              # rank -> forward pad model
var rounds:Array[Round]=[]
var crates=[]
var tracers:=MultiMesh.new()
var random:=RandomNumberGenerator.new()
var notice=""
var last_by=""          # What hit the aircraft last, for the loss screen.
var notice_until=0.
var clock=0.
var unplaced:=PackedStringArray()
var siren:=AudioStreamPlayer.new()

func slug(rank:int) -> String: return Strongholds.ZONES[rank].slug

# Settle every post once, before vegetation reserves its ground.
func build(g):
 random.seed=5101
 var node=MultiMeshInstance3D.new()
 var streak=BoxMesh.new()
 streak.size=Vector3(.11,.11,1.)
 var glow=StandardMaterial3D.new()
 glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glow.albedo_color=Color(5.,.86,.24)
 streak.material=glow
 tracers.transform_format=MultiMesh.TRANSFORM_3D
 tracers.mesh=streak
 tracers.instance_count=160
 tracers.visible_instance_count=0
 tracers.custom_aabb=AABB(Vector3(-6000.,-50.,-8000.),Vector3(12000.,900.,10000.))
 for key in Kit.PARTS: kit.mesh(key) # Weld every model now, not during a fight.
 siren.stream=warble()
 add_child(siren)
 node.multimesh=tracers
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(node)
 for rank in Strongholds.ZONES: settle(g,rank)

# Two short rising tones for an incoming missile.
func warble() -> AudioStreamWAV:
 var tone=AudioStreamWAV.new()
 var samples=PackedByteArray()
 var rate=22050
 samples.resize(int(rate*.24)*2)
 for i in samples.size()/2:
  var t=float(i)/rate
  var part=fmod(t,.12)/.12
  var pitch=1180. if t<.12 else 1560.
  var wave=sin(TAU*pitch*t)+.3*sin(TAU*pitch*2.*t)
  samples.encode_s16(i*2,int(wave*9000.*minf(1.,part*18.)*smoothstep(1.,.55,part)))
 tone.format=AudioStreamWAV.FORMAT_16_BITS
 tone.mix_rate=rate
 tone.data=samples
 return tone

func settle(g,rank:int):
 var zone=Strongholds.ZONES[rank]
 var center:Vector3=g.WorldZones.POSITIONS[rank]
 var middle=Vector2(center.x,center.z)
 var names=Strongholds.ids(rank)
 var solid:Array[Rect2]=[]
 var tall:Array[Rect2]=[]
 footprints(g.get_node(g.WorldZones.NAMES[rank].replace(" ","")),solid,tall)
 for plot in g.roads.farms.PLOTS: solid.append(plot)
 for truck in g.roads.farms.trucks:
  solid.append(Rect2(truck.origin.x-1.6,truck.origin.z-1.6,3.2,3.2))
 for q in g.WorldZones.CACHE_POINTS: solid.append(Rect2(q-Vector2.ONE*2.2,Vector2.ONE*4.4))
 var lanes=[]
 for course in g.roads.courses:
  for i in course[0].size():
   var p:Vector2=course[0][i]
   if p.distance_squared_to(middle)<pow(zone.radius+14.,2.): lanes.append(Vector3(p.x,course[2]*1.3,p.y))
 var taken:Array[Vector3]=[]
 var posts=[]
 for i in zone.posts.size():
  var source=zone.posts[i]
  var kind:String=source[0]
  var options=source[3] if source.size()>3 else {}
  var spec=KINDS[kind]
  var post={"id":names[i],"kind":kind,"pos":center,"track":PackedVector3Array(),"at":options.get("at",.5)}
  if options.has("road"):
   post.merge(road_track(g,middle,zone.radius,options.road,tall),true)
  elif options.has("river") or options.has("water"):
   post.merge(boat_track(g,middle,options),true)
  if options.has("road") or options.has("river") or options.has("water"):
   if post.track.size()<6: unplaced.append(names[i])
   else: post.pos=post.track[int(post.at*(post.track.size()-1))]
  elif spec.has("air"):
   post.pos=Vector3(middle.x+source[1],sight_floor(g,Vector3(middle.x+source[1],0.,middle.y+source[2]))+8.,middle.y+source[2])
  else:
   var spot=clear_spot(g,middle,Vector2(source[1],source[2]),spec.r,solid,lanes,taken,spec.has("foot"))
   if spot==Vector3.INF:
    unplaced.append(names[i])
    spot=Vector3(middle.x+source[1],g.height(middle.x+source[1],middle.y+source[2]),middle.y+source[2])
   taken.append(Vector3(spot.x,spec.r,spot.z))
   post.pos=spot
   if not spec.has("foot"):
    g.contact.stamp(spot,Vector2.ONE*spec.r*.8,.5,.55)
    g.meadow.reserve([Vector2(spot.x,spot.z)],spec.r+.5)
  posts.append(post)
 layouts[rank]={"posts":posts,"center":g.surface_point(center,Vector2.ZERO),"radius":zone.radius}
 if rank<g.WorldZones.FIRST_HIGHLAND: g.meadow.reserve([middle],3.4)

func footprints(node:Node,into:Array[Rect2],tall:Array[Rect2]=[]):
 for child in node.find_children("*","MeshInstance3D",true,false):
  var box:AABB=child.transform*child.mesh.get_aabb()
  var parent=child.get_parent()
  while parent is Node3D and parent!=node.get_parent():
   box=parent.transform*box
   parent=parent.get_parent()
  if box.size.x>=40. or box.size.z>=40.: continue
  into.append(Rect2(box.position.x,box.position.z,box.size.x,box.size.z))
  if box.size.y>.6: tall.append(into[-1])

# Search outward for dry, level ground clear of roads, scenery and other posts.
func clear_spot(g,middle:Vector2,offset:Vector2,r:float,solid:Array[Rect2],lanes:Array,taken:Array[Vector3],foot:bool) -> Vector3:
 for ring in 26:
  var steps=maxi(1,ring*4)
  for step in steps:
   var p=middle+offset+Vector2.from_angle(TAU*step/steps+ring*.7)*ring*.62
   if p.distance_to(middle)<PAD_CLEAR+r: continue
   var y:float=g.height(p.x,p.y)
   if y<.9: continue
   var level=true
   for i in 6:
    var q=p+Vector2.from_angle(TAU*i/6.)*r
    var edge:float=g.height(q.x,q.y)
    if edge<.7 or absf(edge-y)>(.30 if foot else .18)+r*.24: level=false
   if not level or g.roof_at(p,r+.5).size.y>0. or g.roads.deck(p)>0.: continue
   var clear=true
   for box in solid:
    if box.grow(r+.35).has_point(p): clear=false; break
   if not clear: continue
   for lane in lanes:
    if p.distance_squared_to(Vector2(lane.x,lane.z))<pow(lane.y+r,2.): clear=false; break
   if not clear: continue
   for other in taken:
    if p.distance_to(Vector2(other.x,other.z))<other.y+r+.5: clear=false; break
   if clear: return Vector3(p.x,y,p.y)
 return Vector3.INF

# The continuous stretch of road inside the perimeter, clear of the pad.
func road_track(g,middle:Vector2,radius:float,which:int,tall:Array[Rect2]) -> Dictionary:
 var runs=[]
 for course in g.roads.courses:
  var run=PackedVector3Array()
  for i in course[0].size()+1:
   var inside=false
   if i<course[0].size():
    var p:Vector2=course[0][i]
    var d=p.distance_to(middle)
    inside=d<radius and d>PAD_CLEAR
    for box in tall:
     if inside and box.grow(course[2]*.55+.7).has_point(p): inside=false
    if inside: run.append(Vector3(p.x,course[1][i]+.03,p.y))
   if not inside and run.size()>5:
    runs.append({"track":run,"lane":course[2]*.55,"span":run[0].distance_to(run[-1])})
   if not inside: run=PackedVector3Array()
 if runs.is_empty(): return {}
 runs.sort_custom(func(a,b): return a.span>b.span)
 var pick=mini(which,runs.size()-1)
 runs[pick].course=pick
 return runs[pick]

func boat_track(g,middle:Vector2,options:Dictionary) -> Dictionary:
 var route=[]
 if options.has("river"):
  for i in 9:
   var x=middle.x+lerpf(options.river[0],options.river[1],i/8.)
   route.append(Vector2(x,g.Terrain.river_z(x)))
 else:
  for q in options.water: route.append(middle+Vector2(q[0],q[1]))
 var track=PackedVector3Array()
 for p in g.roads.path(route,1.2):
  # Both lanes need water under the keel.
  for side in [Vector2.ZERO,Vector2(2.,0.),Vector2(-2.,0.),Vector2(0.,2.),Vector2(0.,-2.)]:
   if g.height(p.x+side.x,p.y+side.y)>-.42 or g.roads.deck(p+side)>0.: return {}
  track.append(Vector3(p.x,0.,p.y))
 return {"track":track,"lane":1.1,"course":100+int(absf(route[0].x*7.+route[0].y))}

func contested(rank:int,g) -> bool: return g.sortie_complete and g.world_zones.contested(rank)

func remaining(rank:int,g) -> int:
 var count=0
 for id in Strongholds.targets(rank):
  if not g.world_zones.destroyed.has(id): count+=1
 return count

func total(rank:int) -> int: return Strongholds.targets(rank).size()

func awake(rank:int) -> Site: return sites.get(rank)

# The hostile perimeter around the aircraft, or -1 in open airspace.
func zone_at(g,margin=6.) -> int:
 for rank in sites:
  if contested(rank,g) and flat(g.craft.position,sites[rank].center)<sites[rank].radius+margin: return rank
 return -1

static func flat(a:Vector3,b:Vector3) -> float: return Vector2(a.x-b.x,a.z-b.z).length()

func engaged() -> bool:
 if not rounds.is_empty(): return true
 for site in sites.values():
  if site.alert: return true
 return false

# Everything the aircraft may lock. Troops leaving a cleared site are spared.
func marks(g) -> Array:
 var result=[]
 for site in sites.values():
  if not contested(site.rank,g): continue
  for u in site.units:
   if u.hp>0 and u.node.visible: result.append(u)
 return result

# Shots in flight follow a moving target to its present position.
func lead(missiles:Array):
 for shot in missiles:
  if shot.target is Unit and is_instance_valid(shot.target.node): shot.end=shot.target.node.position+Vector3.UP*shot.target.aim

func aim_height(target) -> float: return target.aim if target is Unit else .7

func say(message:String,seconds=4.):
 notice=message
 notice_until=clock+seconds

func reset():
 for rank in sites.keys(): retire(rank)
 for shot in rounds:
  if shot.node: shot.node.queue_free()
 rounds.clear()
 for crate in crates: crate.node.queue_free()
 crates.clear()
 tracers.visible_instance_count=0
 notice=""
 last_by=""

func retire(rank:int):
 for u in sites[rank].units: u.node.queue_free()
 sites.erase(rank)

func raise(g,rank:int):
 var layout=layouts[rank]
 var site=Site.new()
 site.rank=rank
 site.center=layout.center
 site.radius=layout.radius
 sites[rank]=site
 var held=contested(rank,g)
 for post in layout.posts:
  var spec=KINDS[post.kind]
  var lost=g.world_zones.destroyed.has(post.id) or not held
  # Fallen buildings and guns stay as wrecks. Troops and traffic do not.
  if lost and (spec.has("foot") or spec.has("move") or spec.has("air")): continue
  var u=recruit(g,site,post.kind,post.id,post.pos)
  u.core=Strongholds.BOUNTY.has(post.kind)
  if post.track.size()>1: follow(site,u,post,post.at)
  if lost: ruin(u)
 show_pad(g,rank)

func recruit(g,site:Site,kind:String,id:String,point:Vector3) -> Unit:
 var u=Unit.new()
 u.id=id
 u.kind=kind
 u.spec=KINDS[kind]
 # Later garrisons field heavier armour. Troops stay soft at every rank.
 u.hp=u.spec.hp if u.spec.has("foot") else ceili(u.spec.hp*(1.+.06*(site.rank-4)))
 u.full=u.hp
 u.aim=u.spec.get("top",.8)
 u.home=point
 u.goal=point
 u.phase=random.randf()*TAU
 u.clock=random.randf_range(.3,1.7)
 u.node=Node3D.new()
 add_child(u.node)
 u.node.position=point
 u.node.rotation.y=atan2(point.x-site.center.x,point.z-site.center.z)+PI
 kit.piece(u.node,kind)
 if u.spec.has("gun"): u.gun=kit.piece(u.node,kind+"_gun",u.spec.gun)
 match kind:
  "scout":
   spin(g,u,Vector3(0.,.80,0.),4.8,false)
   spin(g,u,Vector3(.10,.46,2.96),.95,true)
  "seaplane":
   spin(g,u,Vector3(0.,0.,-2.46),2.1,false)
   u.node.get_child(-1).rotation.x=PI*.5
   u.node.hide()
 site.units.append(u)
 return u

func spin(g,u:Unit,p:Vector3,diameter:float,vertical:bool):
 g.add_rotor_disk(u.node,diameter,26.,.07,vertical)
 u.node.get_child(-1).position=p

func follow(site:Site,u:Unit,post:Dictionary,at:float):
 var track:PackedVector3Array=post.track
 u.track=track
 u.course=post.course
 u.lane=post.lane
 u.length=0.
 u.marks=PackedFloat32Array([0.])
 for i in track.size()-1:
  u.length+=track[i].distance_to(track[i+1])
  u.marks.append(u.length)
 u.along=u.length*clampf(at,0.,1.)
 u.way=1. if random.randf()<.5 else -1.
 drive(site,u,0.)

func ruin(u:Unit):
 u.hp=0
 for part in u.node.get_children():
  if part is MeshInstance3D: part.material_override=kit.charred
 if u.spec.has("sea") or u.spec.has("air"): return
 if u.kind in ["mast","tower"]:
  # A felled mast lies along the ground from its footing.
  u.node.rotation=Vector3(PI*.46,u.phase,0.)
  u.node.position=u.home+Vector3.UP*.3
 else:
  u.node.scale=Vector3(1.03,.62,1.03)
  if u.gun: u.gun.rotation=Vector3(-.35,u.phase,.24)

# A forward pad is the reward for a cleared site. Highland and city pads exist
# already, so only the farm and marsh sites need a new deck.
func show_pad(g,rank:int):
 if rank>=g.WorldZones.FIRST_HIGHLAND or pads.has(rank): return
 if not g.world_zones.liberated.has(rank): return
 var pad=Node3D.new()
 add_child(pad)
 pad.position=layouts[rank].center
 pads[rank]=pad
 var high=0.
 for i in 8:
  var q=Vector2(pad.position.x,pad.position.z)+Vector2.from_angle(TAU*i/8.)*2.7
  high=maxf(high,g.height(q.x,q.y)-pad.position.y)
 kit.piece(pad,"pad",Vector3.UP*high)

func command(g,site:Site,dt:float):
 var held=contested(site.rank,g)
 var distance=flat(g.craft.position,site.center)
 if not site.alert and distance>site.radius+IDLE:
  site.rest+=dt
  if site.rest<.1: return
  dt=site.rest
 site.rest=0.
 # Garrisons hold fire while a timed Blueprint Run is under way.
 var quiet=not held or g.trial.index>0 or g.hp<=0.
 var radio=false
 var medic:Unit=null
 for u in site.units:
  if u.hp<=0: continue
  if u.kind in ["mast","comms"]: radio=true
  if u.kind=="medic": medic=u
  if not site.alert and not quiet and sees(g,u): sound_alarm(g,site)
 if site.alert:
  site.calm=0. if distance<site.radius+22. and not quiet else site.calm+dt
  if site.calm>CALM_AFTER:
   site.alert=false
   site.call=0.
  elif radio and site.waves<MAX_WAVES:
   site.call+=dt
   if site.call>=CALL_TIME:
    site.call=0.
    site.waves+=1
    reinforce(g,site)
  else: site.call=0.
 if site.alert and living(site,"hangar") and site.sorties<SORTIES and not airborne(site):
  site.launch-=dt
  if site.launch<=0.:
   site.launch=5.
   site.sorties+=1
   recruit(g,site,"seaplane","",site.center)
 site.pulse-=dt
 for u in site.units.duplicate():
  if u.hp<=0:
   if u.spec.has("sea"): sink(site,u,dt)
   elif u.spec.has("air"): crash(g,site,u,dt)
   else: fade(site,u,medic,dt)
   continue
  if u.track.size()>1:
   drive(site,u,dt*(1.35 if site.alert else 1.))
   if u.spec.has("sea"): float_boat(g,u,dt)
  elif u.spec.has("foot"): walk(g,site,u,dt,held)
  elif RUNS.has(u.kind): strafe(g,site,u,dt,quiet)
  elif u.spec.has("air"): soar(g,site,u,dt,held,quiet)
  if held: fight(g,site,u,dt,quiet)
 if medic: tend(site,medic,dt)

func living(site:Site,kind:String) -> bool:
 for u in site.units:
  if u.kind==kind and u.hp>0: return true
 return false

func airborne(site:Site) -> bool:
 for u in site.units:
  if RUNS.has(u.kind) and u.hp>0: return true
 return false

func float_boat(g,u:Unit,dt:float):
 var beat=clock*1.5+u.phase
 u.node.position.y=sin(beat)*.06
 u.node.rotation.z=sin(beat*.77)*.045
 u.down-=dt
 if u.down>0. or u.node.position.distance_squared_to(g.craft.position)>2200.: return
 u.down=.11
 var stern=u.node.position+u.node.basis.z*2.7
 g.atmosphere.waves.splash(stern,.10)
 g.weapons.puff(stern+Vector3.UP*.12,u.node.basis.z*1.6+Vector3.UP*.7,Color(.72,.84,.90,.34),.55,.34,.95,2.4)

# A scout circles its site, then orbits the aircraft once the alarm is up.
func soar(g,site:Site,u:Unit,dt:float,held:bool,quiet:bool):
 var p=u.node.position
 var craft:Vector3=g.craft.position
 var hunting=site.alert and not quiet and flat(craft,site.center)<site.radius+34.
 var want:Vector3
 var top=8.
 if not held:
  want=p+(p-site.center).slide(Vector3.UP).normalized()*30.+Vector3.UP*4.
  top=15.
  if flat(p,site.center)>site.radius+60.:
   u.node.queue_free()
   site.units.erase(u)
   return
 elif hunting:
  u.phase+=dt*.42*u.way
  want=craft+Vector3(cos(u.phase),0.,sin(u.phase))*11.5+Vector3.UP*1.4
  top=15.
 else:
  u.phase+=dt*.24*u.way
  want=site.center+Vector3(cos(u.phase),0.,sin(u.phase))*site.radius*.55
  want.y=u.home.y
 want.y=maxf(want.y,g.flight_surface(Vector2(p.x,p.z))+4.6)
 u.velocity=u.velocity.move_toward(((want-p)*1.5).limit_length(top),dt*13.)
 u.node.position+=u.velocity*dt
 var facing=craft-p if hunting else u.velocity
 if Vector2(facing.x,facing.z).length()>.5:
  u.node.rotation.y=rotate_toward(u.node.rotation.y,atan2(-facing.x,-facing.z),dt*2.8)
 var local=u.velocity.rotated(Vector3.UP,-u.node.rotation.y)
 u.node.rotation.x=lerpf(u.node.rotation.x,clampf(local.z*.03,-.34,.34),minf(1.,dt*5.))
 u.node.rotation.z=lerpf(u.node.rotation.z,clampf(-local.x*.03,-.38,.38),minf(1.,dt*5.))

# The marked line never moves once drawn, so leaving it is always enough.
func strafe(g,site:Site,u:Unit,dt:float,quiet:bool):
 var run=RUNS[u.kind]
 match u.mode:
  0:
   u.clock-=dt
   if u.clock>0.: return
   if quiet or not site.alert:
    u.clock=1.
    return
   u.mode=1
   u.clock=run.warn
   u.ahead=Vector3.FORWARD.rotated(Vector3.UP,random.randf()*TAU)
   u.goal=g.craft.position+g.speed*.35
   var top=0.
   for i in range(-30,31):
    var q:Vector3=u.goal+u.ahead*i*2.6
    top=maxf(top,g.flight_surface(Vector2(q.x,q.z)))
   u.home.y=maxf(top+4.,g.craft.position.y+run.height)
   g.weapons.sound("launch",-20.)
  1:
   u.clock-=dt
   if u.clock>0.: return
   u.mode=2
   u.along=-64.
   u.node.position=Vector3(u.goal.x,u.home.y+6.,u.goal.z)+u.ahead*u.along
   u.burst=0
   u.node.show()
   u.node.rotation=Vector3(0.,atan2(-u.ahead.x,-u.ahead.z),0.)
  2:
   u.along+=run.speed*dt
   var lift=maxf(0.,absf(u.along)-26.)*.16
   u.node.position=Vector3(u.goal.x,u.home.y+lift,u.goal.z)+u.ahead*u.along
   u.node.rotation.x=lerpf(u.node.rotation.x,-.10 if u.along<0. else .20,minf(1.,dt*3.))
   u.velocity=u.ahead*run.speed
   u.clock-=dt
   if u.along>-42. and u.along<-8. and u.clock<=0.:
    u.clock=.075
    u.burst+=1
    rake(g,u,run)
   if u.along>86.:
    u.mode=0
    u.clock=run.rest*random.randf_range(.8,1.2)
    u.node.hide()

func rake(g,u:Unit,run:Dictionary):
 var wing=1.72 if u.burst%2 else -1.72
 var from=u.node.global_transform*Vector3(wing,.4,-1.7)
 var target=u.goal+u.ahead*random.randf_range(-15.,17.)+u.ahead.cross(Vector3.UP)*random.randf_range(-.8,.8)
 var shot=Round.new()
 shot.p=from
 shot.v=from.direction_to(target)*58.
 shot.life=1.1
 shot.damage=run.damage
 shot.size=1.1
 shot.by=u.kind
 rounds.append(shot)
 g.weapons.puff(from,u.ahead*30.,Color(6.,1.5,.3,.8),.05,.3,.2)
 if u.burst%3==0: g.weapons.sound("cannon",-14.)

func sink(site:Site,u:Unit,dt:float):
 u.down-=dt
 u.node.position.y-=dt*.42
 u.node.rotation.x=move_toward(u.node.rotation.x,.42,dt*.16)
 u.node.rotation.z=move_toward(u.node.rotation.z,.35,dt*.12)
 if u.down<=0.:
  u.node.queue_free()
  site.units.erase(u)

func crash(g,site:Site,u:Unit,dt:float):
 u.velocity.y-=dt*11.
 u.velocity.x*=1.-dt*.5
 u.velocity.z*=1.-dt*.5
 u.node.position+=u.velocity*dt
 u.node.rotation.y+=dt*3.4
 u.node.rotation.z+=dt*1.5
 var p=u.node.position
 g.weapons.puff(p,Vector3.UP*1.2,Color(.22,.21,.2,.5),.9,.5,1.5)
 var floor=maxf(0.,sight_floor(g,p))
 if p.y>floor+.4: return
 var wet:bool=floor<=.01
 var point=Vector3(p.x,floor,p.z)
 g.weapons.burst(point,true,wet,true)
 if wet: g.atmosphere.waves.splash(point,.8)
 else:
  g.roads.history.scorch(point)
  blast(g,point,2.8,5,u)
 u.node.queue_free()
 site.units.erase(u)

func sight_floor(g,p:Vector3) -> float:
 var q=Vector2(p.x,p.z)
 return maxf(g.height(p.x,p.z),maxf(g.roof_at(q).end.y,g.roads.deck(q)))

func sees(g,u:Unit) -> bool:
 return u.spec.sight>0. and u.node.position.distance_to(g.craft.position)<u.spec.sight and in_view(g,u)

func sound_alarm(g,site:Site):
 if site.alert: return
 site.alert=true
 site.calm=0.
 site.pulse=.8
 if clock>=notice_until: say("%s   /   HOSTILES ALERTED"%g.WorldZones.NAMES[site.rank].to_upper(),2.6)

# Terrain and rooftops hide the aircraft. Sample the sightline between them.
func in_view(g,u:Unit) -> bool:
 var eye=u.node.position+Vector3.UP*maxf(1.,u.aim)
 var target:Vector3=g.craft.position
 for i in range(1,6):
  var p=eye.lerp(target,i/6.)
  if g.height(p.x,p.z)>p.y+.2: return false
  var roof:AABB=g.roof_at(Vector2(p.x,p.z))
  if roof.size.y>0. and roof.end.y>p.y and roof.end.y>eye.y+.5: return false
 return true

# Traffic keeps to its own side, waits behind slower vehicles and slows to turn.
func drive(site:Site,u:Unit,dt:float):
 for other in site.units:
  if other==u or other.hp<=0 or other.way!=u.way or other.course!=u.course or other.track.is_empty(): continue
  var gap=(other.along-u.along)*u.way
  if gap>0. and gap<4.4: return
 var heading=-u.node.basis.z
 u.along+=u.way*u.spec.move*dt*clampf(heading.dot(u.ahead),.10,1.)
 if u.along>u.length or u.along<0.:
  u.way=-u.way
  u.along=clampf(u.along,0.,u.length)
 u.side=move_toward(u.side,u.way*u.lane,dt*1.5) if dt>0. else u.way*u.lane
 var i=clampi(u.marks.bsearch(u.along)-1,0,u.track.size()-2)
 var a=u.track[i]
 var b=u.track[i+1]
 u.ahead=a.direction_to(b)*u.way
 var across=Vector3(b.z-a.z,0.,a.x-b.x).normalized()
 u.node.position=a.lerp(b,clampf((u.along-u.marks[i])/maxf(u.marks[i+1]-u.marks[i],.001),0.,1.))-across*u.side
 var yaw=atan2(-u.ahead.x,-u.ahead.z)
 var climb=asin(clampf(u.ahead.y,-1.,1.))
 if dt<=0.: u.node.rotation=Vector3(climb,yaw,0.)
 else:
  u.node.rotation.y=rotate_toward(u.node.rotation.y,yaw,dt*2.4)
  u.node.rotation.x=lerpf(u.node.rotation.x,climb,clampf(dt*3.4,0.,1.))

func walk(g,site:Site,u:Unit,dt:float,held:bool):
 var p=u.node.position
 var to=u.goal-p
 to.y=0.
 if to.length()<.3:
  if not held: # Survivors of a cleared site leave it.
   u.goal=p+(p-site.center).slide(Vector3.UP).normalized()*9.
   if flat(p,site.center)>site.radius+8.:
    u.node.queue_free()
    site.units.erase(u)
   return
  u.phase-=dt
  if u.phase>0.: return
  u.phase=random.randf_range(1.2,3.6)
  var span=6. if u.kind in ["skirmisher","incendiary","medic"] else 2.4
  var q=u.home+Vector3(random.randf_range(-span,span),0.,random.randf_range(-span,span))
  if standable(g,site,q,p): u.goal=q
  return
 var step=to.normalized()*minf(to.length(),u.spec.move*(1.5 if site.alert or not held else .7)*dt)
 var next=p+step
 next.y=g.height(next.x,next.z)
 if next.y<.5 or absf(next.y-p.y)>step.length()*1.6+.02:
  u.goal=p
  return
 u.node.position=next
 if not site.alert: u.node.rotation.y=rotate_toward(u.node.rotation.y,atan2(-to.x,-to.z),dt*7.)

func standable(g,site:Site,q:Vector3,from:Vector3) -> bool:
 if flat(q,site.center)<PAD_CLEAR: return false
 for i in range(1,4):
  var p=from.lerp(q,i/3.)
  if g.height(p.x,p.z)<.9 or g.roof_at(Vector2(p.x,p.z),.4).size.y>0.: return false
  for other in site.units:
   if not other.spec.has("foot") and flat(p,other.node.position)<other.spec.r+.4: return false
 return true

func fight(g,site:Site,u:Unit,dt:float,quiet:bool):
 if u.spec.arm=="": return
 u.clock-=dt
 if quiet or not site.alert: return
 var arm=ARMS[u.spec.arm]
 var sharp=(site.rank-4)/11.
 var target:Vector3=g.craft.position
 var mount:Node3D=u.gun if u.gun else u.node
 var from:Vector3=mount.global_transform*u.spec.get("muzzle",Vector3(.13,.92,-.6))
 var distance=from.distance_to(target)
 if distance<arm.reach*1.4: aim_at(u,mount,target,dt)
 if u.burst>0:
  if u.clock<=0.:
   u.burst-=1
   u.clock=arm.gap if u.burst>0 else arm.rest*random.randf_range(.8,1.25)*(1.15-.3*sharp)
   shoot(g,site,u,arm,from,sharp)
  return
 if u.clock>0. or site.pulse>0. or distance>arm.reach or not in_view(g,u): return
 # One trigger at a time keeps a crowded site readable and survivable.
 site.pulse=lerpf(.64,.44,sharp)
 u.burst=arm.burst+(1 if u.spec.arm=="flak" and site.rank>=11 else 0)
 u.clock=0.

func aim_at(u:Unit,mount:Node3D,target:Vector3,dt:float):
 var d=target-mount.global_position
 var yaw=atan2(-d.x,-d.z)
 if u.gun:
  u.gun.rotation.y=rotate_toward(u.gun.rotation.y,yaw-u.node.rotation.y,dt*3.6)
  u.gun.rotation.x=lerpf(u.gun.rotation.x,clampf(atan2(d.y,Vector2(d.x,d.z).length()),-.2,.85),minf(1.,dt*5.))
 elif u.spec.has("foot"): u.node.rotation.y=rotate_toward(u.node.rotation.y,yaw,dt*6.)

func shoot(g,site:Site,u:Unit,arm:Dictionary,from:Vector3,sharp:float):
 var target:Vector3=g.craft.position
 var flight=minf(from.distance_to(target)/arm.speed,.9)
 target+=g.speed*flight*lerpf(.30,.66,sharp)
 var direction=from.direction_to(target)
 var wobble=arm.spread*lerpf(1.35,.8,sharp)
 direction=(direction+Vector3(random.randf_range(-1.,1.),random.randf_range(-1.,1.),random.randf_range(-1.,1.))*wobble).normalized()
 var shot=Round.new()
 shot.p=from
 shot.v=direction*arm.speed
 shot.life=arm.get("life",arm.reach*1.5/arm.speed)
 shot.damage=arm.damage
 shot.size=arm.get("size",1.)
 shot.turn=arm.get("turn",0.)
 shot.by=u.kind
 if shot.turn>0.:
  shot.node=kit.piece(self,"missile",from)
  orient(shot)
  g.weapons.sound("launch",-13.)
 rounds.append(shot)
 var heavy=u.spec.arm in ["flak","rpg"]
 if heavy: g.weapons.muzzle(from,direction,false,true)
 else:
  g.weapons.puff(from,direction*4.,Color(6.,1.5,.3,.8),.07,.24,.2)
  if u.burst%2==0: g.weapons.sound("cannon",-22.)

func orient(shot:Round):
 var d=shot.v.normalized()
 shot.node.look_at_from_position(shot.p,shot.p+d,Vector3.UP if absf(d.y)<.98 else Vector3.FORWARD)

func fly(g,dt:float):
 var plating=.75 if g.world_zones.installed.has("composite") else 1.
 var craft:Vector3=g.craft.position
 for i in range(rounds.size()-1,-1,-1):
  var shot=rounds[i]
  var old=shot.p
  if shot.turn>0.:
   var want=shot.p.direction_to(craft)
   var now=shot.v.normalized()
   var angle=now.angle_to(want)
   if angle>.001: shot.v=now.slerp(want,minf(1.,shot.turn*dt/angle)).normalized()*shot.v.length()
  shot.p+=shot.v*dt
  shot.life-=dt
  var near=Geometry3D.get_closest_point_to_segment(craft,old,shot.p)
  var spent=shot.life<=0.
  if near.distance_to(craft)<1.4 and g.hp>0.:
   g.hit=maxf(g.hit,.32 if shot.damage>=5. else .13)
   g.hp-=shot.damage*plating
   last_by=shot.by
   g.weapons.burst(near,shot.turn>0.,false,true)
   spent=true
  elif shot.turn>0.:
   shot.trail-=dt
   if shot.trail<=0.:
    shot.trail=.03
    g.weapons.puff(shot.p,-shot.v*.12,Color(.62,.59,.56,.36),.62,.20,.62)
    g.weapons.puff(shot.p,-shot.v*.2,Color(5.,1.2,.2,.7),.07,.17,.05)
   if shot.p.y<maxf(0.,g.height(shot.p.x,shot.p.z)): spent=true
   if spent: g.weapons.burst(shot.p,false,false,true)
   else: orient(shot)
  if spent:
   if shot.node: shot.node.queue_free()
   rounds[i]=rounds.back()
   rounds.pop_back()
 var shown=0
 for shot in rounds:
  if shot.node or shown>=tracers.instance_count: continue
  var d=shot.v.normalized()
  var basis=Basis.looking_at(d,Vector3.UP if absf(d.y)<.98 else Vector3.FORWARD)
  tracers.set_instance_transform(shown,Transform3D(basis.scaled_local(Vector3(shot.size,shot.size,shot.size)),shot.p))
  shown+=1
 tracers.visible_instance_count=shown

# The aircraft about to rake a marked line, or null.
func raider() -> Unit:
 for site in sites.values():
  for u in site.units:
   if u.hp>0 and u.mode>0 and u.along<4.: return u
 return null

func cause() -> String: return "Shot down by %s. "%TITLES[last_by] if TITLES.has(last_by) else ""

func incoming() -> int:
 var count=0
 for shot in rounds:
  if shot.turn>0.: count+=1
 return count

# Direct hits arrive from ordnance.gd with the target it locked.
func struck(g,u:Unit,damage:int,point:Vector3,heavy:bool):
 var site=owner_of(u)
 if site==null: return # The site went to sleep while the round was in flight.
 sound_alarm(g,site)
 if u.hp>0:
  u.hp=maxi(0,u.hp-damage)
  g.weapons.burst(point,u.hp==0 and not u.spec.has("foot"),false,not u.spec.has("foot"))
  if u.hp==0: fell(g,site,u)
 if heavy: blast(g,point,2.6,3,u)

# Rockets and burning fuel damage everything nearby, friendly or not.
func blast(g,point:Vector3,radius:float,damage:int,spare:Unit=null):
 for site in sites.values():
  for u in site.units.duplicate():
   if u.hp<=0 or u==spare: continue
   var middle=u.node.position+Vector3.UP*minf(u.aim,1.2)
   if middle.distance_to(point)>radius+u.spec.r*.7: continue
   sound_alarm(g,site)
   u.hp=maxi(0,u.hp-damage)
   if u.hp==0: fell(g,site,u)

func owner_of(u:Unit) -> Site:
 for site in sites.values():
  if u in site.units: return site
 return null

func fell(g,site:Site,u:Unit):
 var point=u.node.position+Vector3.UP*.5
 if u.spec.has("foot"):
  u.down=DOWN_TIME
  u.node.rotation.x=-PI*.5
  u.node.position.y+=.16
 else:
  g.weapons.burst(point,true,false,true)
  if u.spec.has("sea") or u.spec.has("air"): u.down=5.
  else:
   if g.atmosphere.plumes.size()<3: g.atmosphere.ignite(u.node.position)
   g.roads.history.scorch(u.node.position)
  ruin(u)
 if u.spec.has("crate"): drop_crate(g,u.node.position)
 if u.spec.has("blast"):
  g.weapons.burst(point+Vector3.UP,true,false,false)
  blast(g,point,u.spec.blast,8,u)
  if g.craft.position.distance_to(point)<u.spec.blast*.8:
   g.hp-=9.
   last_by=u.kind
   g.hit=.3
 if u.kind=="hangar": say("HANGAR DESTROYED   /   NO MORE AIR ATTACKS")
 if u.kind=="mast": say("RADIO MAST DOWN   /   NO MORE REINFORCEMENTS" if not has_radio(site) else "RADIO MAST DOWN   /   A FIELD RADIO IS STILL LIVE")
 if not u.core: return
 g.world_zones.destroyed[u.id]=true
 if remaining(site.rank,g)==0: liberate(g,site)
 g.save_checkpoint()

func has_radio(site:Site) -> bool:
 for u in site.units:
  if u.hp>0 and u.kind in ["mast","comms"]: return true
 return false

func liberate(g,site:Site):
 var z=g.world_zones
 z.liberated[site.rank]=true
 z.discovered[site.rank]=true
 site.alert=false
 # Rounds already in the air belong to a garrison that has given up.
 for shot in rounds: shot.life=minf(shot.life,.05)
 for u in site.units:
  if u.hp>0: u.goal=u.node.position
 show_pad(g,site.rank)
 say("%s LIBERATED   /   FORWARD PAD OPEN"%g.WorldZones.NAMES[site.rank].to_upper(),7.)

func fade(site:Site,u:Unit,medic:Unit,dt:float):
 if u.down<=0.: return
 u.down-=dt
 if medic and u.down<DOWN_TIME-3.5 and flat(medic.node.position,u.node.position)<1.6:
  u.hp=1
  u.down=0.
  u.node.rotation.x=0.
  u.goal=u.node.position
  return
 if u.down<=0.:
  u.node.queue_free()
  site.units.erase(u)

# A medic runs to the closest fallen soldier. Two seconds there puts them back up.
func tend(site:Site,medic:Unit,_dt:float):
 var best=14.
 for u in site.units:
  if u.down<=0.: continue
  var d=flat(medic.node.position,u.node.position)
  if d<best:
   best=d
   medic.goal=u.node.position

func reinforce(g,site:Site):
 var route={}
 for post in layouts[site.rank].posts:
  if post.track.size()>1 and (route.is_empty() or post.course<route.course): route=post
 if route.is_empty(): return
 var track:PackedVector3Array=route.track
 var count=1 if site.waves==1 else 2
 for i in count:
  var u=recruit(g,site,"technical","",track[0])
  follow(site,u,route,0. if flat(track[0],site.center)>flat(track[-1],site.center) else 1.)
  u.way=1. if u.along<u.length*.5 else -1.
  u.along=clampf(u.along+u.way*i*5.,0.,u.length)
  drive(site,u,0.)
 if site.rank>=8 and site.waves==MAX_WAVES:
  var edge=site.center+Vector3.FORWARD.rotated(Vector3.UP,random.randf()*TAU)*(site.radius+20.)
  recruit(g,site,"scout","",edge+Vector3.UP*14.)
 say("REINFORCEMENTS   /   DESTROY THE RADIO TO STOP THEM")

func drop_crate(g,point:Vector3):
 var node=Node3D.new()
 add_child(node)
 node.position=Vector3(point.x,maxf(point.y,g.height(point.x,point.z))+.1,point.z)
 kit.piece(node,"crate")
 crates.append({"node":node,"life":75.})

func gather(g,dt:float):
 for crate in crates.duplicate():
  crate.life-=dt
  crate.node.rotation.y+=dt*.8
  var d:Vector3=g.craft.position-crate.node.position
  if Vector2(d.x,d.z).length()<3.6 and d.y<12.:
   g.fuel=minf(100.,g.fuel+35.)
   g.rockets=mini(8,g.rockets+4)
   say("FIELD SUPPLIES   /   +35 FUEL   +4 ROCKETS",3.)
   crate.life=0.
  if crate.life<=0.:
   crate.node.queue_free()
   crates.erase(crate)

func advance(g,dt:float):
 clock+=dt
 if g.sortie_complete:
  for rank in layouts:
   var distance=flat(g.craft.position,layouts[rank].center)-layouts[rank].radius
   if sites.has(rank):
    if distance>SLEEP: retire(rank)
   elif distance<WAKE: raise(g,rank)
  for site in sites.values(): command(g,site,dt)
 fly(g,dt)
 gather(g,dt)
 if (incoming()>0 or raider()!=null) and fmod(clock,.42)<dt:
  siren.volume_db=-15.+g.weapons.effects_db
  siren.play()

# Lock preference as a distance factor. A gun beats the soldier beside it.
func weight(target) -> float:
 if not target is Unit: return 1.
 if target.kind in ["rocketeer","comms"]: return .92
 if target.spec.has("foot"): return 1.22
 return 1.12 if target.spec.arm=="" else 1.

func draw_hud(g,radar:Vector2):
 var hud=g.hud
 for u in marks(g):
  var offset:Vector3=u.node.position-g.craft.position
  var blip=Vector2(offset.x,offset.z)*1.65
  if blip.length()<65.:
   if u.core: hud.draw_rect(Rect2(radar+blip-Vector2.ONE*2.5,Vector2.ONE*5.),g.RED)
   else: hud.draw_circle(radar+blip,1.8,Color(g.RED,.75))
  if offset.length()>25.: continue
  var above=u.node.position+Vector3.UP*(u.aim+1.3)
  if g.cam.is_position_behind(above): continue
  var p=g.cam.unproject_position(above)
  if p.y<118. or p.y>hud.size.y-40.: continue
  if u.spec.has("mark"): draw_mark(g,p,u.spec.mark)
  if u.core or u.hp<u.full:
   var wide=42. if u.core else 24.
   hud.draw_rect(Rect2(p.x-wide*.5-1.,p.y-1.,wide+2.,6.),Color(0.,0.,0.,.5))
   hud.draw_rect(Rect2(p.x-wide*.5,p.y,wide*float(u.hp)/u.full,4.),g.RED)
 for crate in crates:
  var above=crate.node.position+Vector3.UP*1.8
  if g.cam.is_position_behind(above) or crate.node.position.distance_to(g.craft.position)>30.: continue
  var p=g.cam.unproject_position(above)
  g.ring(p,9.,Color("7df0a0"))
 draw_threat(g)
 var middle=hud.size.x*.5
 var plane=raider()
 if plane: draw_line_of_fire(g,plane)
 if (incoming()>0 or plane) and fmod(clock,.42)<.28:
  hud.draw_rect(Rect2(middle-154.,196.,308.,34.),Color(.42,.04,.02,.86))
  g.label(Vector2(middle,219.),"MISSILE   /   BREAK AWAY" if incoming()>0 else "AIR ATTACK   /   LEAVE THE RED LINE",17,Color.WHITE,true)
 if clock<notice_until:
  var wide=ThemeDB.fallback_font.get_string_size(notice,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+44.
  hud.draw_rect(Rect2(middle-wide*.5,152.,wide,36.),INK)
  g.label(Vector2(middle,176.),notice,16,AMBER,true)

func draw_line_of_fire(g,u:Unit):
 var last=null
 var glow=Color(g.RED,.55+.3*sin(clock*17.))
 for i in 25:
  var q=u.goal+u.ahead*(i-12)*2.
  q.y=maxf(0.,g.height(q.x,q.z))+.25
  var here=null if g.cam.is_position_behind(q) else g.cam.unproject_position(q)
  if last!=null and here!=null:
   g.hud.draw_line(last,here,Color(.2,0.,0.,.5),15.,true)
   g.hud.draw_line(last,here,glow,9. if i%2 else 4.,true)
  last=here

# A dashed ring marks the airspace a garrison can reach.
func draw_danger(g,rank:int,pos:Vector2):
 var radius=maxf(18.,layouts[rank].radius*g.chart_scale(g.map_chart_rect()))
 for i in 14: g.hud.draw_arc(pos,radius,TAU*i/14.,TAU*(i+.55)/14.,6,Color(g.RED,.85),2.,true)

func summary(g,rank:int) -> String:
 if not g.sortie_complete or not Strongholds.ZONES.has(rank): return ""
 if not g.world_zones.contested(rank): return "   /   Liberated"
 return "   /   %d of %d hostile targets left"%[remaining(rank,g),total(rank)]

func draw_mark(g,p:Vector2,mark:String):
 var c=p-Vector2(0.,11.)
 match mark:
  "rocket":
   g.hud.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-9),c+Vector2(8,6),c+Vector2(-8,6)]),INK)
   g.hud.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-6),c+Vector2(5,4),c+Vector2(-5,4)]),g.RED)
  "radio":
   for r in [3.5,7.5]: g.hud.draw_arc(c+Vector2(0,4),r,-PI*.85,-PI*.15,10,AMBER,2.2,true)
   g.hud.draw_circle(c+Vector2(0,4),2.2,AMBER)
  "medic":
   g.hud.draw_rect(Rect2(c-Vector2(7,2.5),Vector2(14,5)),Color("5fe0bd"))
   g.hud.draw_rect(Rect2(c-Vector2(2.5,7),Vector2(5,14)),Color("5fe0bd"))

func draw_threat(g):
 var rank=zone_at(g,14.)
 if rank<0: return
 var site=sites[rank]
 var box=Rect2(32.,228. if g.pad>=0 else 197.,286.,66.)
 g.hud.draw_rect(box,Color(.018,.055,.074,.77))
 g.hud.draw_rect(Rect2(box.position,Vector2(5.,box.size.y)),g.RED if site.alert else AMBER)
 g.label(box.position+Vector2(17,25),"RANK %d   %s"%[rank,g.WorldZones.NAMES[rank].to_upper()],16)
 var line="TARGETS LEFT  %d / %d"%[remaining(rank,g),total(rank)]
 g.label(box.position+Vector2(17,50),line,16,g.GOLD)
 if site.alert and site.call>0.:
  g.label(box.position+Vector2(202,50),"RADIO %d s"%ceili(CALL_TIME-site.call),14,g.RED)
