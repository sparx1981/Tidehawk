extends Node3D

const Strongholds=preload("res://strongholds.gd")
const Kit=preload("res://hostile_kit.gd")
const Armory=preload("res://armory.gd")
const Raids=preload("res://raids.gd")
const Skywatch=preload("res://skywatch.gd")
const Frontier=preload("res://frontier.gd")
const Swell=preload("res://swell.gd")
const WAKE=125.          # Build a garrison this far beyond its perimeter.
const SLEEP=185.
const IDLE=50.          # Beyond this a calm garrison updates ten times a second.
const CALM_AFTER=11.     # Seconds outside the perimeter before an alarm ends.
const CALL_TIME=16.      # A live radio brings help after this long.
const MAX_WAVES=2
const Cast=preload("res://cast.gd")
const Airframe=preload("res://airframe.gd")
const DOWN_TIME=6.
const PAD_CLEAR=4.6
const HIGH_PAD_CLEAR=9.4  # Frontier sites have a 12 m deck.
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
 "transformer":{"hp":5,"arm":"","sight":0.,"r":2.2,"top":1.3,"blast":6.},
 "vent":{"hp":9,"arm":"","sight":0.,"r":1.3,"top":1.2},
 "generator":{"hp":12,"arm":"","sight":0.,"r":2.1,"top":1.2,"blast":4.5},
 "crusher":{"hp":26,"arm":"","sight":0.,"r":3.2,"top":3.},
 "conveyor":{"hp":16,"arm":"","sight":0.,"r":2.4,"top":2.2},
 "technical":{"hp":11,"arm":"mg","sight":22.,"move":5.2,"r":1.3,"top":1.1,"gun":Vector3(0.,1.6,1.02),"muzzle":Vector3(0.,.06,-1.36)},
 "truck":{"hp":14,"arm":"","sight":0.,"move":3.8,"r":1.8,"top":1.3,"crate":true},
 "tanker":{"hp":12,"arm":"","sight":0.,"move":3.8,"r":1.8,"top":1.3,"crate":true,"blast":6.},
 "boat":{"hp":14,"arm":"mg","sight":24.,"move":4.2,"r":1.6,"top":.9,"gun":Vector3(0.,1.04,-1.35),"muzzle":Vector3(0.,.06,-1.36),"sea":true},
 "hangar":{"hp":18,"arm":"","sight":0.,"r":3.,"top":1.5},
 "scout":{"hp":9,"arm":"mg","sight":32.,"r":1.4,"top":.1,"air":true,"copter":"wasp","muzzle":Vector3(.72,-.46,-1.)},
 "seaplane":{"hp":8,"arm":"","sight":0.,"r":1.8,"top":.1,"air":true},
 "officer":{"hp":6,"arm":"carbine","sight":20.,"move":1.4,"foot":true,"r":.4},
 "chief":{"hp":34,"arm":"carbine","sight":30.,"move":2.,"foot":true,"r":.4,"boss":"COMMANDER"},
 "pickup":{"hp":12,"arm":"","sight":0.,"move":7.,"r":1.5,"top":1.1},
 "runner":{"hp":18,"arm":"mg","sight":26.,"move":9.,"r":1.6,"top":.9,"gun":Vector3(0.,1.04,-1.35),"muzzle":Vector3(0.,.06,-1.36),"sea":true,"model":"boat"},
 "carrier":{"hp":22,"arm":"","sight":0.,"r":3.6,"top":2.2,"blast":6.},
 "elite":{"hp":5,"arm":"carbine","sight":26.,"move":2.8,"foot":true,"r":.4},
 "berserker":{"hp":4,"arm":"scatter","sight":20.,"move":4.2,"foot":true,"r":.4,"rush":true},
 "spotter":{"hp":3,"arm":"","sight":36.,"move":.6,"foot":true,"r":.5,"mark":"eye"},
 "bunker":{"hp":24,"arm":"autocannon","sight":25.,"r":1.9,"top":1.,"muzzle":Vector3(0.,.88,-2.3),"arc":-.17},
 "radar":{"hp":15,"arm":"","sight":0.,"r":1.6,"top":1.2,"gun":Vector3(0.,1.25,.34)},
 "sam":{"hp":15,"arm":"sam","sight":34.,"r":1.7,"top":1.,"gun":Vector3(0.,.72,0.),"muzzle":Vector3(0.,.9,-1.5)},
 "tank":{"hp":22,"turret":true,"arm":"cannon","sight":25.,"move":2.6,"r":1.8,"top":1.1,"gun":Vector3(0.,1.04,.10),"muzzle":Vector3(0.,.28,-3.15)},
 "gunship":{"hp":17,"arms":["chain","pod"],"arm":"chain","sight":36.,"r":1.8,"top":.1,"air":true,"copter":"hind","muzzle":Vector3(0.,-.98,-3.4),"racks":Vector3(1.25,-.52,-.3),"orbit":14.5,"lift":2.2,"pace":13.},
 "juggernaut":{"hp":62,"turret":true,"arms":["cannon","autocannon","rpg"],"arm":"cannon","sight":28.,"move":1.5,"r":2.4,"top":1.7,"gun":Vector3(0.,1.04,.10),"muzzle":Vector3(0.,.28,-3.15),"scale":1.4,"boss":"JUGGERNAUT"},
 "siege":{"hp":32,"turret":true,"arms":["cannon","autocannon"],"arm":"cannon","sight":26.,"move":2.,"r":2.,"top":1.3,"gun":Vector3(0.,1.04,.10),"muzzle":Vector3(0.,.28,-3.15),"scale":1.15,"model":"juggernaut"},
 "jet":{"hp":8,"arm":"","sight":0.,"r":1.8,"top":.1,"air":true},
 "frigate":{"hp":64,"arm":"","sight":0.,"move":1.7,"r":4.5,"top":2.6,"sea":true,"yaw":.5,"stern":12.,"sinks":13.,"boss":"FRIGATE"},
 "deckgun":{"hp":14,"arm":"cannon","sight":32.,"r":1.2,"top":.8,"gun":Vector3(0.,.40,0.),"muzzle":Vector3(0.,.44,-2.8)},
 "ciws":{"hp":10,"arm":"flak","sight":30.,"r":.9,"top":.9,"gun":Vector3(0.,.50,0.),"muzzle":Vector3(0.,.40,-1.6)},
 "warden":{"hp":58,"arms":["chain","pod","rpg"],"arm":"chain","sight":40.,"r":2.3,"top":.1,"air":true,"copter":"hind","muzzle":Vector3(0.,-.98,-3.4),"racks":Vector3(1.25,-.52,-.3),"orbit":15.,"lift":2.6,"pace":13.5,"scale":1.25,"boss":"WARDEN"}
}
# turn is homing in radians per second. Fast flying or a ridge defeats it.
const ARMS={
 "rifle":{"reach":16.,"speed":19.,"damage":1.5,"burst":3,"gap":.12,"rest":2.3,"spread":.050,"size":.62},
 "mg":{"reach":18.,"speed":21.,"damage":2.,"burst":6,"gap":.09,"rest":2.1,"spread":.050,"size":.78},
 "sniper":{"reach":26.,"speed":38.,"damage":5.,"burst":1,"gap":0.,"rest":3.4,"spread":.012,"size":1.15},
 "flak":{"reach":20.,"speed":14.,"damage":8.,"burst":1,"gap":.24,"rest":1.6,"spread":.020,"size":1.5},
 "firebomb":{"reach":11.,"speed":11.,"damage":6.,"burst":1,"gap":0.,"rest":3.,"spread":.05,"size":1.7},
 "rpg":{"reach":18.,"speed":12.5,"damage":13.,"burst":1,"gap":0.,"rest":5.2,"spread":.02,"turn":.55,"life":2.6},
 "carbine":{"reach":18.,"speed":23.,"damage":1.5,"burst":4,"gap":.10,"rest":2.4,"spread":.042,"size":.7},
 "scatter":{"reach":10.,"speed":20.,"damage":1.5,"burst":1,"gap":0.,"rest":2.6,"spread":.12,"size":.6,"pellets":5},
 "autocannon":{"reach":21.,"speed":23.,"damage":3.,"burst":5,"gap":.16,"rest":2.8,"spread":.032,"size":1.1},
 "cannon":{"reach":23.,"speed":26.,"damage":12.,"burst":1,"gap":0.,"rest":5.2,"spread":.014,"size":1.9},
 "chain":{"reach":19.,"speed":25.,"damage":1.5,"burst":6,"gap":.08,"rest":2.2,"spread":.045,"size":.9},
 "pod":{"reach":18.,"speed":17.,"damage":5.,"burst":3,"gap":.22,"rest":3.2,"spread":.06,"size":1.6},
 "sam":{"reach":36.,"speed":16.,"damage":15.,"burst":1,"gap":0.,"rest":10.,"spread":.01,"turn":1.,"life":3.4,"scale":1.45}
}
const BLIND=.38          # Launcher homing once every radar at the site is down.
# A spotter calls shells onto a marked circle. It never follows the aircraft.
const BARRAGE={"reach":40.,"warn":1.7,"rest":8.,"radius":4.6,"damage":13.}
const HEAVY=["flak","rpg","sam","cannon","pod"]
# Attack aircraft mark a line on the ground, wait, then rake it end to end.
const RUNS={"seaplane":{"speed":33.,"warn":1.35,"damage":3.,"height":5.5,"rest":7.,"from":-64.,"gap":.075},
 "jet":{"speed":56.,"warn":1.35,"damage":3.5,"height":7.,"rest":8.,"from":-90.,"gap":.05}}
const TITLES={"charge":"your own charges","rifleman":"rifle fire","skirmisher":"rifle fire","rocketeer":"a rocket soldier","gunner":"a heavy gunner",
 "incendiary":"a firebomb","checkpoint":"checkpoint guards","tower":"a tower sniper","flak":"anti-air fire","depot":"a fuel depot blast","transformer":"a burning transformer","generator":"a burning generator",
 "tanker":"a tanker blast","technical":"a gun truck","boat":"a patrol boat","scout":"a scout helicopter","seaplane":"an attack seaplane",
 "elite":"special forces","officer":"an enemy officer","chief":"a commander","runner":"the drug boat","berserker":"a berserker","spotter":"a mortar barrage","bunker":"a bunker gun","sam":"a guided missile","tank":"a tank",
 "gunship":"an attack gunship","juggernaut":"the Juggernaut",
 "siege":"a heavy tank","jet":"a strike jet","deckgun":"a deck gun","ciws":"the frigate's flak","warden":"the Warden","blast":"your own blast","skywatch":"a homing rocket","frontier":"a missile at the edge of the map"}
const SORTIES=3          # Aircraft one hangar can launch per alarm.

class Unit:
 var id:String
 var kind:String
 var spec:Dictionary
 var node:Node3D
 var gun:Node3D
 var hp:int
 var full:int
 var least=0          # Gunfire and flames leave this much. Some have to be taken alive.
 var frail=false      # Explosions do not care about that.
 var bound=false      # Caught. Harmless, and out of reach of everything.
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
 var perch=false      # Holds a roof or lookout and never walks.
 var inside=false     # Under a roof, where aircraft neither see it nor are seen.
 var carry=Vector3.ZERO # The speed of somebody it follows. Its shots start with it, or they would never arrive.
 var off=false        # An aircraft on its way home. It fights no more.
 var loop=false       # Sails a closed ring instead of turning back.
 var host:Unit        # The ship that carries this gun, at home as its seat.
 var pick=0           # Which of several weapons fires next.
 var burn=0.          # Seconds left alight, from incendiary rounds.
 var flame=0.
 var stall=0.         # Seconds left stalled, from EMP rounds.
 var charge=0.
 var ready=0.         # When EMP rounds may charge it again.
 var pace=0.          # Convoys keep one speed. Others use their own.
 var figure:MeshInstance3D # A person. See cast.gd.
 var guard:MeshInstance3D # Who stands in a tower or behind a mounted gun.
 var was:Vector3      # Where they stood a moment ago, for their steps.
 var steps=0.
 var stride=0.
 var lift=0.          # Aim above level.
 var raised=0.        # 0 weapon low, 1 at the shoulder.
 var drop=0.          # How far they have fallen over.
 var body:MeshInstance3D # A vehicle with wheels or tracks that turn.
 var dents=null       # What shows of the damage it took. See dents.gd.
 var steer=0.
 var wide=.73         # Middle of the front wheels, where they turn.
 var facing=0.
 var beat=null        # Rounds, eyes and ears of a guard in a walled base. See missions.gd.

 func arm() -> String: return spec.arms[pick%spec.arms.size()] if spec.has("arms") else spec.arm

class Site:
 var rank:int          # Keys from Raids.KEY up are convoys and smuggler drops.
 var level:int         # How tough the crew is, on the scale of ranks.
 var title:String
 var center:Vector3
 var pad:Vector3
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
 var flares=0          # Pistols left to call help with. See signals.gd.
 var signaller:Unit
 var signal_wait=9.
 var raised=0.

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
 var lure=null        # A flare this missile follows instead.

var kit=Kit.new()
var raids=Raids.new()
var skywatch=Skywatch.new()
var frontier=Frontier.new()
var layouts={}           # rank -> settled posts, fixed for the session
var sites={}             # rank -> Site while the player is near
var pads={}              # rank -> forward pad model
var rounds:Array[Round]=[]
var crates=[]
var strikes=[]          # Marked circles waiting for mortar shells.
var tracers:=MultiMesh.new()
var random:=RandomNumberGenerator.new()
var notice=""
var crashed="a wall"
var grounded=false         # The last loss was on foot.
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
 siren.stream=warble()
 add_child(siren)
 node.multimesh=tracers
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(node)
 for rank in Strongholds.ZONES: settle(g,rank)
 for rank in Strongholds.ZONES:
  if Strongholds.ZONES[rank].has("camp"): pitch(g,rank)
 raids.build(g)
 skywatch.build(self)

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
 var heart=middle
 if zone.has("heart"): heart+=Vector2(zone.heart[0],zone.heart[1])
 var names=Strongholds.ids(rank)
 var apron=pad_clear(rank)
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
   if p.distance_squared_to(heart)<pow(zone.radius+14.,2.): lanes.append(Vector3(p.x,course[2]*1.3,p.y))
 if rank==g.WorldZones.CITADEL:
  for i in g.citadel.streets.roadways.size():
   for p in street_line(g,i): lanes.append(Vector3(p.x,5.,p.y))
 var taken:Array[Vector3]=[]
 var posts=[]
 for i in zone.posts.size():
  var source=zone.posts[i]
  var kind:String=source[0]
  var options=source[3] if source.size()>3 else {}
  var spec=KINDS[kind]
  var post={"id":names[i],"kind":kind,"pos":center,"track":PackedVector3Array(),"at":options.get("at",.5)}
  if options.has("road"):
   post.merge(road_track(g,heart,zone.radius,options.road,tall,apron,middle),true)
  elif options.has("street"):
   var track=PackedVector3Array()
   for p in street_line(g,options.street):
    if p.distance_to(heart)<zone.radius: track.append(Vector3(p.x,g.height(p.x,p.y)+.17,p.y))
   post.merge({"track":track,"lane":2.,"course":200+options.street},true)
  elif options.has("river") or options.has("water"):
   post.merge(boat_track(g,middle,options),true)
  elif options.has("ring"):
   post.merge(ring_track(g,middle,options.ring),true)
  if options.has("mount"):
   post.mount=zone.slug+"/"+options.mount
   post.seat=Vector3(options.seat[0],options.seat[1],options.seat[2])
  elif options.has("road") or options.has("street") or options.has("river") or options.has("water") or options.has("ring"):
   if post.track.size()<6: unplaced.append(names[i])
   else: post.pos=post.track[int(post.at*(post.track.size()-1))]
  elif options.has("perch"):
   var q=middle+Vector2(source[1],source[2])
   post.pos=Vector3(q.x,g.height(q.x,q.y)+options.perch,q.y)
   post.perch=true
  elif options.has("roof"):
   var q=middle+Vector2(source[1],source[2])
   var roof:AABB=g.roof_at(q)
   if roof.size.y<=0.: unplaced.append(names[i])
   post.pos=Vector3(q.x,roof.end.y+.02,q.y)
   post.roof=true
  elif spec.has("air"):
   post.pos=Vector3(middle.x+source[1],sight_floor(g,Vector3(middle.x+source[1],0.,middle.y+source[2]))+8.,middle.y+source[2])
  else:
   var spot=clear_spot(g,middle,Vector2(source[1],source[2]),spec.r,solid,lanes,taken,spec.has("foot"),apron)
   if spot==Vector3.INF:
    unplaced.append(names[i])
    spot=Vector3(middle.x+source[1],g.height(middle.x+source[1],middle.y+source[2]),middle.y+source[2])
   taken.append(Vector3(spot.x,spec.r,spot.z))
   post.pos=spot
   if not spec.has("foot"):
    g.contact.stamp(spot,Vector2.ONE*spec.r*.8,.5,.55)
    g.meadow.reserve([Vector2(spot.x,spot.z)],spec.r+.5)
  posts.append(post)
 layouts[rank]={"posts":posts,"center":Vector3(heart.x,maxf(0.,g.height(heart.x,heart.y)),heart.y),"pad":center,"radius":zone.radius}
 if rank<g.WorldZones.FIRST_HIGHLAND: g.meadow.reserve([middle],3.4)

func pad_clear(rank:int) -> float: return HIGH_PAD_CLEAR if rank>=11 else PAD_CLEAR

# Friendly camps sit beyond the reach of frontier garrisons, so a repair or a
# retry never means a flight back across the map.
func pitch(g,rank:int):
 var center:Vector3=g.WorldZones.POSITIONS[rank]
 var middle=Vector2(center.x,center.z)
 var lanes=[]
 for course in g.roads.courses:
  for p in course[0]:
   if p.distance_squared_to(middle)<22500.: lanes.append(Vector3(p.x,course[2]*1.3,p.y))
 var offset=Vector2(Strongholds.ZONES[rank].camp[0],Strongholds.ZONES[rank].camp[1])
 var solid:Array[Rect2]=[]
 var taken:Array[Vector3]=[]
 var spot=clear_spot(g,middle,offset,3.3,solid,lanes,taken,false,0.)
 if spot==Vector3.INF:
  unplaced.append("camp-%d"%rank)
  return
 g.world_zones.camps[rank]=spot
 g.meadow.reserve([Vector2(spot.x,spot.z)],5.)
 var node=Node3D.new()
 add_child(node)
 node.position=spot
 kit.piece(node,"camp",Vector3.UP*crown(g,spot))

# Height of the ground around a round deck above its middle.
func crown(g,p:Vector3) -> float:
 var high=0.
 for i in 8:
  var q=Vector2(p.x,p.z)+Vector2.from_angle(TAU*i/8.)*2.7
  high=maxf(high,g.height(q.x,q.y)-p.y)
 return high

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
func clear_spot(g,middle:Vector2,offset:Vector2,r:float,solid:Array[Rect2],lanes:Array,taken:Array[Vector3],foot:bool,apron:float) -> Vector3:
 for ring in 26:
  var steps=maxi(1,ring*4)
  for step in steps:
   var p=middle+offset+Vector2.from_angle(TAU*step/steps+ring*.7)*ring*.62
   if p.distance_to(middle)<apron+r: continue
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
func road_track(g,middle:Vector2,radius:float,which:int,tall:Array[Rect2],apron:float,pad:Vector2) -> Dictionary:
 var runs=[]
 for course in g.roads.courses:
  var run=PackedVector3Array()
  for i in course[0].size()+1:
   var inside=false
   if i<course[0].size():
    var p:Vector2=course[0][i]
    var d=p.distance_to(middle)
    inside=d<radius and p.distance_to(pad)>apron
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

func street_line(g,index:int) -> Array:
 var street:Rect2=g.citadel.streets.roadways[index]
 var along=Vector2.RIGHT if street.size.x>street.size.y else Vector2.DOWN
 var span=maxf(street.size.x,street.size.y)
 var line=[]
 for i in int(span/2.)+1: line.append(street.get_center()+along*(i*2.-span*.5))
 return line

# A closed course for a ship, with deep water under its whole beam.
func ring_track(g,middle:Vector2,ring:Array) -> Dictionary:
 var track=PackedVector3Array()
 for i in 49:
  var a=TAU*i/48.
  var p=middle+Vector2(ring[0],ring[1])+Vector2(cos(a)*ring[2],sin(a)*ring[3]).rotated(ring[4])
  for side in 8:
   var q=p+Vector2.from_angle(TAU*side/8.)*4.
   if g.height(q.x,q.y)>-1.6 or g.roads.deck(q)>0.: return {}
  track.append(Vector3(p.x,0.,p.y))
 return {"track":track,"lane":0.,"course":300,"loop":true}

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

func contested(rank:int,g) -> bool: return g.sortie_complete and (rank>=Raids.KEY or g.world_zones.contested(rank))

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
  if contested(rank,g) and flat(g.player.position,sites[rank].center)<sites[rank].radius+margin: return rank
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
   if u.hp>0 and u.node.visible and not guarded(site,u) and not (u.inside and g.flying()) and not g.operations.screened(g,site,u): result.append(u)
 return result

# Guns on a deck shield the hull beneath them.
func guarded(site:Site,u:Unit) -> bool:
 if u.bound: return true
 if not u.spec.has("sinks"): return false
 for other in site.units:
  if other.host==u and other.hp>0: return true
 return false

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
 strikes.clear()
 tracers.visible_instance_count=0
 notice=""
 notice_until=0.
 last_by=""
 skywatch.reset()
 frontier.reset()

func retire(rank:int):
 for u in sites[rank].units: u.node.queue_free()
 sites.erase(rank)

func raise(g,rank:int):
 var layout=layouts[rank]
 var site=Site.new()
 site.rank=rank
 site.level=rank
 site.title=g.WorldZones.NAMES[rank]
 site.center=layout.center
 site.radius=layout.radius
 site.pad=layout.pad
 site.flares=2
 sites[rank]=site
 var held=contested(rank,g)
 for post in layout.posts:
  var spec=KINDS[post.kind]
  var lost=g.world_zones.destroyed.has(post.id) or not held
  # Fallen buildings and guns stay as wrecks. Troops and traffic do not.
  if lost and (spec.has("foot") or spec.has("move") or spec.has("air")): continue
  var host:Unit=null
  if post.has("mount"):
   # Guns are listed ahead of their ship, so raise the ship first.
   for other in layout.posts:
    if other.id==post.mount and not g.world_zones.destroyed.has(other.id): host=embark(g,site,other)
   if host==null or not held: continue
  if spec.has("sinks") and embarked(site,post.id): continue
  var u=recruit(g,site,post.kind,post.id,post.pos)
  if host:
   u.host=host
   u.home=post.seat
   ride(u)
  u.core=Strongholds.BOUNTY.has(post.kind)
  if post.track.size()>1: follow(site,u,post,post.at)
  u.perch=post.has("perch") or post.has("roof")
  if lost: ruin(u)
 show_pad(g,rank)

func embarked(site:Site,id:String) -> Unit:
 for u in site.units:
  if u.id==id: return u
 return null

func embark(g,site:Site,post:Dictionary) -> Unit:
 var ship=embarked(site,post.id)
 if ship: return ship
 ship=recruit(g,site,post.kind,post.id,post.pos)
 ship.core=true
 follow(site,ship,post,post.at)
 return ship

func ride(u:Unit):
 u.node.position=u.host.node.transform*u.home
 if u.hp>0: u.node.rotation=u.host.node.rotation
 else: u.node.rotation.y=u.host.node.rotation.y

func recruit(g,site:Site,kind:String,id:String,point:Vector3) -> Unit:
 var u=Unit.new()
 u.id=id
 u.kind=kind
 u.spec=KINDS[kind]
 # Later garrisons field heavier armour. Troops stay soft at every rank.
 u.hp=u.spec.hp if u.spec.has("foot") else ceili(u.spec.hp*(1.+.06*(site.level-4)))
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
 u.node.scale=Vector3.ONE*u.spec.get("scale",1.)
 var model:String=u.spec.get("model",kind)
 var main:Node3D=Airframe.foe(g,u.node,u.spec.copter,u.spec.has("boss")) if u.spec.has("copter") else kit.piece(u.node,model)
 if u.spec.has("foot"):
  u.figure=main
  u.was=point
 elif model in kit.ROLLING:
  u.body=main
  u.was=point
  var size:Dictionary=kit.Motors.SIZES[model]
  u.wide=size.get("front",size.track)
 if u.spec.has("gun"): u.gun=kit.piece(u.node,model+"_gun",u.spec.gun)
 match kind:
  "tower": u.guard=kit.piece(u.node,"warder",Vector3(0.,3.81,.16))
  "technical","boat","runner":
   u.guard=kit.piece(u.node,"crewman")
   watch(g,site,u,0.,false)
  "jet": u.node.hide()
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
 u.loop=post.get("loop",false)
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
 if u.spec.has("copter"):
  Airframe.burn(u.node,kit.charred)
  return
 kit.unseat(u.node)
 for part in u.node.get_children():
  if part.has_meta("card"): part.hide()
  elif part is MeshInstance3D: part.material_override=kit.charred
 if u.spec.has("sea") or u.spec.has("air"): return
 if u.kind in ["mast","tower"]:
  # A felled mast lies along the ground from its footing.
  u.node.rotation=Vector3(PI*.46,u.phase,0.)
  u.node.position=u.home+Vector3.UP*.3
 else:
  # Structures cave in. Vehicles burst their tyres and settle to one side.
  if u.kind=="carrier": u.node.rotation.z=.13
  elif u.body:
   u.node.scale=Vector3(1.,.86,1.)*u.spec.get("scale",1.)
   u.node.rotation.z+=.05 if u.phase>PI else -.05
  else: u.node.scale=Vector3(1.03,.62,1.03)*u.spec.get("scale",1.)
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
 kit.piece(pad,"pad",Vector3.UP*crown(g,pad.position))

func command(g,site:Site,dt:float):
 var held=contested(site.rank,g)
 var distance=flat(g.player.position,site.center)
 if not site.alert and distance>site.radius+IDLE:
  site.rest+=dt
  if site.rest<.1: return
  dt=site.rest
 site.rest=0.
 # Garrisons hold fire while a timed Blueprint Run is under way.
 var quiet=not held or g.trial.index>0 or g.hp<=0. or g.operations.calm(g,site.rank)
 var radio=false
 var cover:float=Armory.stealth(g.world_zones,site.level)*g.sky.sight(g.weather.intensity)*g.sway.eyes(g,site)
 var medic:Unit=null
 for u in site.units:
  if u.hp<=0 or u.bound: continue
  if u.kind in ["mast","comms"] and u.stall<=0. and not g.defenses.jamming(): radio=true
  if u.kind=="medic": medic=u
  if not site.alert and not quiet and (sees(g,u,cover) if u.beat==null else g.missions.notices(g,site,u,cover,dt)): sound_alarm(g,site)
 var yard=g.missions.yard_of(site.rank)
 if yard: radio=yard.powered
 elif radio and g.missions.dark(g,site.rank): radio=false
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
    g.radio.tell("reinforced")
  else: site.call=0.
 g.signals.watch(g,site,dt)
 if site.alert and living(site,"hangar") and site.sorties<SORTIES and not airborne(site):
  site.launch-=dt
  if site.launch<=0.:
   site.launch=5.
   site.sorties+=1
   recruit(g,site,"jet" if site.rank>=14 else "seaplane","",site.center)
 site.pulse-=dt
 for u in site.units.duplicate():
  if u.host: ride(u)
  if u.bound: continue
  if u.burn>0. and u.hp>0: smolder(g,site,u,dt)
  if u.hp<=0:
   if u.spec.has("sea"): sink(g,site,u,dt)
   elif u.spec.has("air"): crash(g,site,u,dt)
   else: fade(site,u,medic,dt)
   continue
  if u.stall>0. and u.mode==0:
   idle(g,u,dt)
   continue
  if u.track.size()>1:
   drive(site,u,dt*(1.35 if site.alert else 1.))
   if u.spec.has("sea"): float_boat(g,u,dt)
  elif u.kind=="radar": u.gun.rotation.y+=dt*.9
  elif u.perch and u.spec.has("foot"):
   if not held: # Nobody holds a roof after the site falls.
    u.hp=0
    u.down=.01
  elif u.beat: g.missions.patrol(g,site,u,dt)
  elif u.spec.has("foot"): walk(g,site,u,dt,held)
  elif RUNS.has(u.kind): strafe(g,site,u,dt,quiet)
  elif u.spec.has("air"): soar(g,site,u,dt,held and not u.off,quiet)
  if u.kind=="spotter": observe(g,site,u,dt,quiet or not held)
  if held and not u.off: fight(g,site,u,dt,quiet)
  if u.figure: pose(g,site,u,dt,held)
  elif u.body: roll(u,dt)
  if u.guard: watch(g,site,u,dt,held)
 if medic: tend(site,medic,dt)

func living(site:Site,kind:String) -> bool:
 for u in site.units:
  if u.kind==kind and u.hp>0: return true
 return false

# A stalled radar guides nothing until it restarts.
func guiding(site:Site) -> bool:
 for u in site.units:
  if u.kind=="radar" and u.hp>0 and u.stall<=0.: return true
 return false

# Incendiary rounds set soft targets alight. EMP rounds stall machines.
func coat(u:Unit,ammo:String,grade:int):
 if ammo=="fire" and u.kind in Armory.WEAK.fire: u.burn=maxf(u.burn,Armory.BURN[grade-1])
 if ammo!="emp" or u.spec.has("foot") or clock<u.ready: return
 u.charge+=Armory.CHARGE[grade-1]
 if u.charge<1.: return
 u.charge=0.
 # Commanders restart in half the time, and nothing can be held still for good.
 var boss:bool=u.spec.has("boss")
 u.stall=Armory.STALL[grade-1]*(.5 if boss else 1.)
 u.ready=clock+u.stall+(3. if boss else 1.)

func smolder(g,site:Site,u:Unit,dt:float):
 u.burn-=dt
 u.flame-=dt
 if random.randf()<dt*16.:
  var wide:float=clampf(u.spec.r*.6,.35,1.2)
  var p=u.node.position+Vector3(random.randf_range(-wide,wide),minf(u.aim,1.4)*random.randf_range(.6,1.3),random.randf_range(-wide,wide))
  g.weapons.puff(p,Vector3.UP*random.randf_range(1.6,3.),Color(6.5,random.randf_range(1.3,2.6),.2,.95),.42,.5,.1)
  if random.randf()<.3: g.weapons.puff(p+Vector3.UP*.6,Vector3.UP*2.2,Color(.10,.09,.08,.5),1.,.4,1.1)
 if u.flame>0.: return
 u.flame=.5
 # Flames reach soft targets close by, and each jump burns for less time.
 for other in site.units:
  if other==u or other.hp<=0 or other.burn>0. or u.burn<.8 or not other.kind in Armory.WEAK.fire: continue
  if other.node.position.distance_to(u.node.position)<2.2+other.spec.r: other.burn=u.burn-.7
 if guarded(site,u) or u.hp<=u.least: return
 u.hp-=1
 if u.hp==0: fell(g,site,u)

# A stalled machine stops where it is. Aircraft wallow.
func idle(g,u:Unit,dt:float):
 u.stall-=dt
 u.flame-=dt
 if u.spec.has("air"):
  u.velocity*=maxf(0.,1.-dt*2.4)
  u.node.position+=u.velocity*dt
  u.node.rotation.z=sin(clock*7.)*.16
 if u.flame>0. or not u.node.visible: return
 u.flame=.07
 var spark=Vector3(random.randf_range(-1.,1.),random.randf_range(.2,1.),random.randf_range(-1.,1.)).normalized()
 var p=u.node.position+Vector3.UP*u.aim*.6+spark*u.spec.r*random.randf_range(.5,1.)
 g.weapons.puff(p,spark*random.randf_range(4.,8.),Color(1.,4.2,7.5,1.),.20,.13,0.,0.,.10)
 if random.randf()<.35: g.weapons.puff(p,Vector3.ZERO,Color(.6,2.6,5.,.55),.14,.7,.3)

func airborne(site:Site) -> bool:
 for u in site.units:
  if RUNS.has(u.kind) and u.hp>0: return true
 return false

func float_boat(g,u:Unit,dt:float):
 var beat=clock*1.5+u.phase
 var long:float=u.spec.get("stern",2.7)
 # A long ship cuts through the small waves and lifts to the big ones.
 var ride=Swell.ride(g,u.node.position,-u.node.basis.z.slide(Vector3.UP).normalized(),long*.72,1.1 if long<5. else 2.2)
 var heavy=.75 if long<5. else .45
 u.node.position.y=ride[0]*heavy+sin(beat)*.02
 u.node.rotation.x=ride[1]*heavy
 u.node.rotation.z=ride[2]*heavy*.7+sin(beat*.77)*.03
 u.down-=dt
 if u.down>0. or u.node.position.distance_squared_to(g.player.position)>2200.: return
 u.down=.11
 var stern=u.node.position+u.node.basis.z*long
 g.atmosphere.waves.splash(stern,.10 if long<5. else .24)
 g.weapons.puff(stern+Vector3.UP*.12,u.node.basis.z*1.6+Vector3.UP*.7,Color(.72,.84,.90,.34),.55,.34,.95,2.4)

# A scout circles its site, then orbits the aircraft once the alarm is up.
func soar(g,site:Site,u:Unit,dt:float,held:bool,quiet:bool):
 var p=u.node.position
 var craft:Vector3=g.player.position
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
  want=craft+Vector3(cos(u.phase),0.,sin(u.phase))*u.spec.get("orbit",11.5)+Vector3.UP*u.spec.get("lift",1.4)
  top=u.spec.get("pace",15.)
 else:
  u.phase+=dt*.24*u.way
  want=site.center+Vector3(cos(u.phase),0.,sin(u.phase))*site.radius*.55
  want.y=u.home.y
 want.y=maxf(want.y,g.flight_surface(Vector2(p.x,p.z))+4.6)
 # Climb over a building before crossing it.
 var course=Vector2(want.x-p.x,want.z-p.z)
 var reach=course.length()
 for step in [4.,9.,15.]:
  var roof:float=g.roof_at(Vector2(p.x,p.z)+course.normalized()*minf(step,reach),4.7).end.y
  if roof<=0.: continue
  want.y=maxf(want.y,roof+4.6)
  if roof+2.>p.y:
   want.x=p.x
   want.z=p.z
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
   if quiet or not site.alert or g.defenses.jamming():
    u.clock=1.
    return
   u.mode=1
   u.clock=run.warn
   u.ahead=Vector3.FORWARD.rotated(Vector3.UP,random.randf()*TAU)
   u.goal=g.player.position+g.speed*.35
   var top=0.
   for i in range(-30,31):
    var q:Vector3=u.goal+u.ahead*i*2.6
    top=maxf(top,g.flight_surface(Vector2(q.x,q.z)))
   u.home.y=maxf(top+4.,g.player.position.y+run.height)
   g.weapons.sound("launch",-20.)
  1:
   u.clock-=dt
   if u.clock>0.: return
   u.mode=2
   u.along=run.from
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
    u.clock=run.gap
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

func sink(g,site:Site,u:Unit,dt:float):
 u.down-=dt
 if u.spec.has("sinks"):
  # Fires run the length of a ship as it settles.
  u.clock-=dt
  if u.clock<=0.:
   u.clock=random.randf_range(.45,1.1)
   var p=u.node.transform*Vector3(random.randf_range(-1.6,1.6),2.4,random.randf_range(-9.,8.))
   if p.y>.2: g.weapons.burst(p,true,false,true)
 u.node.position.y-=dt*.42
 u.node.rotation.x=move_toward(u.node.rotation.x,.42,dt*.16)
 u.node.rotation.z=move_toward(u.node.rotation.z,.35,dt*.12)
 if u.down<=0.:
  for other in site.units.duplicate():
   if other.host!=u: continue
   other.node.queue_free()
   site.units.erase(other)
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
  g.blaze.detonate(g,point,3.2,5,u)
 u.node.queue_free()
 site.units.erase(u)

# With the alarm up, a spotter who can see the aircraft marks a circle.
func observe(g,site:Site,u:Unit,dt:float,quiet:bool):
 u.clock-=dt
 if quiet or not site.alert: return
 var d:Vector3=g.player.position-u.node.position
 u.node.rotation.y=rotate_toward(u.node.rotation.y,atan2(-d.x,-d.z),dt*4.)
 if u.clock>0. or not strikes.is_empty() or d.length()>BARRAGE.reach or not in_view(g,u): return
 u.clock=BARRAGE.rest*random.randf_range(.85,1.2)
 strikes.append({"point":g.player.position+g.speed*.55,"clock":BARRAGE.warn})
 g.weapons.sound("launch",-19.)

func shell(g,dt:float):
 for strike in strikes.duplicate():
  strike.clock-=dt
  if strike.clock>0.: continue
  strikes.erase(strike)
  var p:Vector3=strike.point
  for i in 4:
   var q=p+Vector3(cos(i*1.57+.5),random.randf_range(-.2,.2),sin(i*1.57+.5))*(1.4+.5*i)
   g.weapons.burst(q,i==0,false,i<2)
  if flat(g.player.position,p)<BARRAGE.radius and absf(g.player.position.y-p.y)<9. and g.hp>0.:
   g.harm(BARRAGE.damage)
   g.hit=maxf(g.hit,.32)
   last_by="spotter"

func sight_floor(g,p:Vector3) -> float:
 var q=Vector2(p.x,p.z)
 return maxf(g.height(p.x,p.z),maxf(g.roof_at(q).end.y,g.roads.deck(q)))

func sees(g,u:Unit,cover=1.) -> bool:
 return u.spec.sight>0. and u.node.position.distance_to(g.player.position)<u.spec.sight*cover*(g.rover.noticed() if g.rover.active else g.walker.noticed()) and in_view(g,u)

func sound_alarm(g,site:Site):
 if site.alert: return
 site.alert=true
 site.calm=0.
 site.pulse=.8
 g.radio.tell("alarm" if g.flying() else "intruder")
 if clock>=notice_until: say("%s   /   HOSTILES ALERTED"%site.title.to_upper(),2.6)

# Terrain and rooftops hide the aircraft. Sample the sightline between them.
func in_view(g,u:Unit) -> bool:
 if g.defenses.hidden(g) or u.inside and g.flying(): return false
 var eye=u.node.position+Vector3.UP*maxf(1.,u.aim)
 var target:Vector3=g.player.position
 for i in range(1,6):
  var p=eye.lerp(target,i/6.)
  if g.height(p.x,p.z)>p.y+.2: return false
  var roof:AABB=g.roof_at(Vector2(p.x,p.z))
  if roof.size.y>0. and roof.end.y>p.y+.2: return false
 return g.flying() or not g.walker.covered(g,eye,target)

# Traffic keeps to its own side, waits behind slower vehicles and slows to turn.
func drive(site:Site,u:Unit,dt:float):
 for other in site.units:
  if other==u or other.hp<=0 or other.way!=u.way or other.course!=u.course or other.track.is_empty(): continue
  var gap=(other.along-u.along)*u.way
  if gap>0. and gap<6.8: return
 var heading=-u.node.basis.z
 u.along+=u.way*(u.pace if u.pace>0. else u.spec.move)*dt*clampf(heading.dot(u.ahead),.10,1.)
 if u.loop: u.along=fposmod(u.along,u.length)
 elif u.along>u.length or u.along<0.:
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
  u.node.rotation.y=rotate_toward(u.node.rotation.y,yaw,dt*u.spec.get("yaw",2.4))
  u.node.rotation.x=lerpf(u.node.rotation.x,climb,clampf(dt*3.4,0.,1.))

func walk(g,site:Site,u:Unit,dt:float,held:bool):
 var p=u.node.position
 if u.spec.has("rush") and site.alert and held:
  # Charge the ground beneath the aircraft, within the perimeter.
  u.along-=dt
  if u.along<=0.:
   u.along=.5
   var under=Vector3(g.player.position.x,p.y,g.player.position.z)
   if flat(under,site.center)<site.radius and flat(under,p)>4. and standable(g,site,p.move_toward(under,6.),p): u.goal=p.move_toward(under,6.)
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
 next.y=p.y if aloft(g,p) else g.height(next.x,next.z)
 if next.y<.5 or absf(next.y-p.y)>step.length()*1.6+.02:
  u.goal=p
  return
 u.node.position=next
 if not site.alert: u.node.rotation.y=rotate_toward(u.node.rotation.y,atan2(-to.x,-to.z),dt*7.)

# Wheels and tracks turn with the ground covered, and the front wheels into a bend.
func roll(u:Unit,dt:float):
 if dt<=0.: return
 var ahead=-u.node.basis.z.normalized()
 var far=(u.node.position-u.was).dot(ahead)/u.spec.get("scale",1.)
 var bend=angle_difference(u.facing,u.node.rotation.y)
 u.was=u.node.position
 u.facing=u.node.rotation.y
 if absf(far)<.0004 or absf(far)>2.: return
 u.steps=fposmod(u.steps+far,900.)
 u.steer=lerpf(u.steer,clampf(atan(bend*2.6/maxf(absf(far),.01)),-.55,.55),minf(1.,dt*6.))
 u.body.set_instance_shader_parameter("motion",Vector4(u.steps,u.steer,u.wide,0.))

# Steps follow the ground covered. A weapon comes up when there is something to aim at.
func pose(g,site:Site,u:Unit,dt:float,held:bool):
 if dt<=0.: return
 var moved=flat(u.node.position,u.was)
 u.was=u.node.position
 var pace=minf(moved/dt,7.)
 var who=Cast.card(u.figure)
 u.stride=move_toward(u.stride,Cast.stride_at(pace),dt*5.)
 u.steps=fposmod(u.steps+moved*TAU/Cast.carry(who,u.stride,pace),TAU)
 var busy=held and site.alert
 var rise=0.
 if u==site.signaller: rise=1.35
 elif busy and u.kind!="medic":
  var d:Vector3=g.player.position-u.node.position
  rise=clampf(atan2(d.y-1.,maxf(1.,Vector2(d.x,d.z).length())),-.5,1.2)*(1. if u.spec.arm!="" else .45 if u.kind=="spotter" else 0.)
 u.lift=lerpf(u.lift,rise+.02*sin(clock*1.7+u.phase),minf(1.,dt*6.))
 u.raised=move_toward(u.raised,1. if busy or u.kind=="spotter" else 0.,dt*3.5)
 Cast.step(u.figure,u.steps,u.stride,u.lift*u.raised,u.raised)

# A sniper in a tower turns to the helicopter. A gunner keeps both hands on the mounted gun.
func watch(g,site:Site,u:Unit,dt:float,held:bool):
 if u.gun:
  u.guard.rotation.y=u.gun.rotation.y
  Cast.post(u.guard,"gunner",u.spec.gun+u.guard.basis*Vector3(0.,.13,.46))
  return
 var busy=held and site.alert
 var d:Vector3=g.player.position-u.guard.global_position
 if busy: u.guard.rotation.y=rotate_toward(u.guard.rotation.y,atan2(-d.x,-d.z)-u.node.rotation.y,dt*3.)
 u.lift=lerpf(u.lift,clampf(atan2(d.y-1.,maxf(1.,Vector2(d.x,d.z).length())),-.6,1.2) if busy else 0.,minf(1.,dt*6.))
 u.raised=move_toward(u.raised,1. if busy else 0.,dt*3.)
 Cast.step(u.guard,0.,0.,u.lift,u.raised)

# Where a person's weapon ends, raised with their aim.
static func muzzle_of(u:Unit) -> Vector3:
 if u.spec.has("turret"):
  var pins=Vector3(0.,.28,-.90)
  return pins+(u.spec.muzzle-pins).rotated(Vector3.RIGHT,u.lift)
 if u.figure: return Cast.tip(Cast.card(u.figure),u.lift)
 if u.guard and not u.gun: return u.guard.transform*Cast.tip(Cast.card(u.guard),u.lift)
 # Rockets leave from the racks, from each side in turn.
 if u.spec.has("racks") and u.arm()!="chain": return u.spec.racks*Vector3(1. if u.burst%2 else -1.,1.,1.)
 return u.spec.get("muzzle",Vector3.UP)

# On a deck or a platform rather than on the ground.
func aloft(g,p:Vector3) -> bool: return p.y-g.height(p.x,p.z)>1.2

func standable(g,site:Site,q:Vector3,from:Vector3) -> bool:
 if flat(q,site.pad)<pad_clear(site.rank): return false
 if aloft(g,from):
  # Not over the edge, and not through a wall.
  for i in range(1,7):
   var p=from.lerp(Vector3(q.x,from.y,q.z),i/6.)
   if absf(g.impacts.solids.top(p.x,p.z,from.y+.4)-from.y)>.12 or g.impacts.solids.push(p+Vector3.UP*.8,.45,0.,.6)!=Vector3.ZERO: return false
  return true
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
 if g.defenses.hidden(g) or g.defenses.blinds(g,u):
  u.burst=0
  u.clock=maxf(u.clock,.4)
  return
 if not g.flying() and u.arm()=="sam": return # It only tracks aircraft.
 var arm=ARMS[u.arm()]
 var sharp=(site.level-4)/11.
 # Radar-aimed weapons pick up the stealth helicopter late.
 var reach:float=arm.reach*(Armory.frame(g.world_zones).lock if u.arm() in ["flak","sam"] else 1.)
 var target:Vector3=g.player.position
 var mount:Node3D=u.gun if u.gun else u.node
 var from:Vector3=mount.global_transform*muzzle_of(u)
 var distance=from.distance_to(target)
 if distance<arm.reach*1.4: aim_at(u,mount,target,dt)
 if u.burst>0:
  if u.clock<=0.:
   u.burst-=1
   u.clock=arm.gap if u.burst>0 else arm.rest*random.randf_range(.8,1.25)*(1.15-.3*sharp)
   shoot(g,site,u,arm,from,sharp)
   if u.burst==0: u.pick+=1
  return
 if u.clock>0. or site.pulse>0. or distance>reach or not in_view(g,u): return
 # A bunker covers only the ground its slit faces.
 if u.spec.has("arc") and (-u.node.basis.z).dot(u.node.position.direction_to(target).slide(Vector3.UP).normalized())<u.spec.arc: return
 # One trigger at a time keeps a crowded site readable and survivable.
 # Frontier weapons hit harder, so they take longer turns.
 site.pulse=.95 if site.level>=11 else lerpf(.64,.44,sharp)
 u.burst=arm.burst
 u.clock=0.

func aim_at(u:Unit,mount:Node3D,target:Vector3,dt:float):
 var d=target-mount.global_position
 var yaw=atan2(-d.x,-d.z)
 if u.gun:
  u.gun.rotation.y=rotate_toward(u.gun.rotation.y,yaw-u.node.rotation.y,dt*3.6)
  var rise=atan2(d.y,Vector2(d.x,d.z).length())
  if u.spec.has("turret"):
   # Only the barrel lifts.
   u.lift=lerpf(u.lift,clampf(rise,-.10,.50),minf(1.,dt*5.))
   u.gun.set_instance_shader_parameter("motion",Vector4(0.,0.,.7,u.lift))
  else: u.gun.rotation.x=lerpf(u.gun.rotation.x,clampf(rise,-.2,.85),minf(1.,dt*5.))
 elif u.spec.has("foot"): u.node.rotation.y=rotate_toward(u.node.rotation.y,yaw,dt*6.)

func shoot(g,site:Site,u:Unit,arm:Dictionary,from:Vector3,sharp:float):
 var target:Vector3=g.player.position
 var flight=minf(from.distance_to(target)/arm.speed,.9)
 target+=(g.speed-u.carry)*flight*lerpf(.14,.56,sharp)
 var direction=from.direction_to(target)
 var wobble=arm.spread*lerpf(1.35,.8,sharp)*g.preferences.haze()*g.sway.shaking(g,site)+(.17 if g.defenses.dazzling() else 0.)+Armory.frame(g.world_zones).blur
 var straight=direction
 for i in arm.get("pellets",1):
  direction=(straight+Vector3(random.randf_range(-1.,1.),random.randf_range(-1.,1.),random.randf_range(-1.,1.))*wobble).normalized()
  launch(g,site,u,arm,from,direction)
 g.gunshot(from,55.)
 if u.arm() in HEAVY: g.weapons.muzzle(from,direction,false,true)
 else:
  g.weapons.puff(from,direction*4.,Color(6.,1.5,.3,.8),.07,.24,.2)
  if u.burst%2==0: g.weapons.sound("cannon",-22.)

func launch(g,site:Site,u:Unit,arm:Dictionary,from:Vector3,direction:Vector3):
 var shot=Round.new()
 shot.p=from
 shot.v=direction*arm.speed+u.carry
 shot.life=arm.get("life",arm.reach*1.5/arm.speed)
 shot.damage=arm.damage
 shot.size=arm.get("size",1.)
 shot.turn=arm.get("turn",0.)
 if u.arm()=="sam" and (not guiding(site) or g.missions.dark(g,site.rank)): shot.turn*=BLIND
 shot.turn*=Armory.frame(g.world_zones).lock
 shot.by=u.kind
 if shot.turn>0.:
  shot.node=kit.piece(self,"missile",from)
  shot.node.scale=Vector3.ONE*arm.get("scale",1.)
  orient(shot)
  g.weapons.sound("launch",-13.)
 rounds.append(shot)

func orient(shot:Round):
 var d=shot.v.normalized()
 var big=shot.node.scale
 shot.node.look_at_from_position(shot.p,shot.p+d,Vector3.UP if absf(d.y)<.98 else Vector3.FORWARD)
 shot.node.scale=big

func fly(g,dt:float):
 var craft:Vector3=g.player.position
 var size:float=g.girth()
 var afoot:bool=not g.flying()
 for i in range(rounds.size()-1,-1,-1):
  var shot=rounds[i]
  var old=shot.p
  if shot.turn>0.:
   var want=shot.p.direction_to(shot.lure.p if shot.lure!=null else craft)
   var now=shot.v.normalized()
   var angle=now.angle_to(want)
   # Heat from a flare pulls harder than radar or a wire ever could.
   var turn:float=4. if shot.lure!=null else (skywatch.steer(g,shot) if shot.by=="skywatch" else shot.turn)
   if angle>.001: shot.v=now.slerp(want,minf(1.,turn*dt/angle)).normalized()*shot.v.length()
   if shot.lure!=null and shot.p.distance_to(shot.lure.p)<1.1: shot.life=0.
  shot.p+=shot.v*dt
  shot.life-=dt
  var near=Geometry3D.get_closest_point_to_segment(craft,old,shot.p)
  var spent=shot.life<=0.
  # A missile that took a flare passes the aircraft by.
  if near.distance_to(craft)<size and g.hp>0. and shot.lure==null:
   g.hit=maxf(g.hit,.32 if shot.damage>=5. else .13)
   g.harm(shot.damage)
   last_by=shot.by
   if afoot: g.walker.sting(g,-shot.v,shot.turn>0.)
   if not g.walker.active: g.weapons.burst(near,shot.turn>0.,false,true)
   spent=true
  elif shot.turn>0.:
   shot.trail-=dt
   if shot.trail<=0.:
    shot.trail=.03
    g.weapons.puff(shot.p,-shot.v*.12,Color(.62,.59,.56,.36),.62,.20,.62)
    g.weapons.puff(shot.p,-shot.v*.2,Color(5.,1.2,.2,.7),.07,.17,.05)
   # Hills and buildings stop a missile that is chasing the aircraft.
   if shot.p.y<maxf(0.,sight_floor(g,shot.p)): spent=true
   if spent: g.weapons.burst(shot.p,false,false,true)
   else: orient(shot)
  elif afoot and not spent and shot.p.distance_squared_to(craft)<900.:
   # Ground, walls and trunks stop rounds aimed at the pilot.
   if shot.p.y<sight_floor(g,shot.p) or g.walker.covered(g,old,shot.p):
    spent=true
    g.weapons.puff(old,-shot.v*.06+Vector3.UP,Color(.55,.5,.42,.5),.35,.08,.5,2.)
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

func cause() -> String:
 if last_by=="fall": return "You fell too far."
 if last_by=="fire": return "You stayed too low over a fire." if not grounded else "Burned by a fire on the ground."
 if last_by=="crash": return "You crashed into %s."%crashed
 if last_by=="fuel": return "You ran out of fuel. Hover over a pad or camp to refuel."
 return ("Hit by %s." if grounded else "Shot down by %s.")%TITLES.get(last_by,"enemy fire")

func incoming() -> int:
 var count=0
 for shot in rounds:
  if shot.turn>0. and shot.lure==null: count+=1
 return count

# Direct hits arrive from ordnance.gd with the target it locked.
func struck(g,u:Unit,damage:int,point:Vector3,heavy:bool,ammo="",grade=0):
 var site=owner_of(u)
 if site==null or guarded(site,u): return # Asleep since the round was fired, or shielded.
 sound_alarm(g,site)
 if u.hp>0:
  u.hp=maxi(0 if heavy and u.frail else u.least,u.hp-damage)
  g.weapons.burst(point,u.hp==0 and not u.spec.has("foot"),false,not u.spec.has("foot"))
  if u.hp==0:
   fell(g,site,u,not heavy)
   if heavy and u.spec.has("foot"): g.radio.tell("overkill")
  else: coat(u,ammo,grade)
  if u.body and u.hp>0: show_dents(g,u,point,heavy,damage)
 if heavy: g.blaze.detonate(g,point,Armory.blast(g.world_zones),Armory.blast_damage(g.world_zones),u)

# Broken lamps, glass and holes on trucks and tanks that are still going.
func show_dents(g,u:Unit,point:Vector3,heavy:bool,damage:float):
 if not g.rides.SPECS.has(u.kind): return
 if u.dents==null: u.dents=g.rides.Dents.State.new()
 var shape:Dictionary=g.rides.shape_of(u.kind)
 var at=Transform3D(u.node.global_basis.orthonormalized(),u.node.global_position)
 if heavy: g.dents.blast(g,u.dents,at,shape,point,.7)
 else: g.dents.pierce(g,u.dents,at,shape,point,minf(2.,damage*.5))
 g.dents.show(u.dents,shape,100.*u.hp/maxf(1.,u.full),[u.body])

# Full damage in the inner half of a blast, a third of it at the rim.
static func force(share:float) -> float: return 1. if share<=.55 else lerpf(1.,.34,clampf((share-.55)/.45,0.,1.))

# A ground fire lights soft targets that stand in it.
func singe(point:Vector3,radius:float):
 for site in sites.values():
  for u in site.units:
   if u.hp<=0 or u.burn>0. or not u.kind in Armory.WEAK.fire or guarded(site,u): continue
   if Vector2(u.node.position.x-point.x,u.node.position.z-point.z).length()<radius+u.spec.r*.5 and absf(u.node.position.y-point.y)<2.5: u.burn=1.3

# Rockets and burning fuel damage everything nearby, friendly or not.
func blast(g,point:Vector3,radius:float,damage:int,spare:Unit=null):
 for site in sites.values():
  for u in site.units.duplicate():
   if u.hp<=0 or u==spare or guarded(site,u): continue
   var middle=u.node.position+Vector3.UP*minf(u.aim,1.2)
   var gap=middle.distance_to(point)
   var reach:float=radius+u.spec.r*.7
   # Troops just outside the blast are thrown down and stop firing for a moment.
   if gap<reach*1.7 and u.spec.has("foot"): u.clock=maxf(u.clock,1.6)
   if gap>reach: continue
   sound_alarm(g,site)
   u.hp=maxi(0 if u.frail else u.least,u.hp-maxi(1,roundi(damage*force(gap/reach))))
   if u.hp==0: fell(g,site,u)

func owner_of(u:Unit) -> Site:
 for site in sites.values():
  if u in site.units: return site
 return null

# Gunfire makes the crew of a vehicle run for it. Rockets, blasts and fire wreck the vehicle as well.
func fell(g,site:Site,u:Unit,guns=false):
 var point=u.node.position+Vector3.UP*.5
 var left:bool=guns and u.host==null and g.rides.SPECS.has(u.kind)
 if left:
  u.down=0.
  site.units.erase(u)
  g.rides.abandon(g,u)
 elif u.spec.has("foot"):
  u.down=DOWN_TIME
  u.drop=0.
 else:
  g.weapons.burst(point,true,false,true)
  if u.spec.has("sea") or u.spec.has("air"): u.down=u.spec.get("sinks",5.)
  elif u.host==null:
   if g.atmosphere.plumes.size()<3: g.atmosphere.ignite(u.node.position)
   g.roads.history.scorch(u.node.position)
  ruin(u)
 if u.spec.has("crate"): drop_crate(g,u.node.position+(u.node.basis.z.slide(Vector3.UP).normalized()*3.6 if left else Vector3.ZERO))
 if left: pass
 elif u.spec.has("blast"):
  g.weapons.burst(point+Vector3.UP,true,false,false)
  g.blaze.detonate(g,point,u.spec.blast,8,u,u.kind)
 elif u.kind in g.blaze.COOKS and u.host==null and random.randf()<.6: g.blaze.cook(u.node.position)
 if u.kind in ["depot","mast","tower"]: g.radio.tell(u.kind,"",u.kind!="tower")
 elif u.kind in ["tank","siege","juggernaut"]: g.radio.tell("armor")
 if u.kind=="hangar": say("HANGAR DESTROYED   /   NO MORE AIR ATTACKS")
 if u.host and not guarded(site,u.host): say("DECK GUNS DOWN   /   SINK THE FRIGATE")
 if u.kind=="radar": say("RADAR DOWN   /   MISSILES TRACK POORLY" if not living(site,"radar") else "RADAR DOWN   /   ANOTHER STILL GUIDES MISSILES")
 if u.spec.has("boss"): say("%s DESTROYED"%u.spec.boss if not left else "%s BEATEN   /   IT IS YOURS TO TAKE"%u.spec.boss)
 if u.kind=="mast": say(("RADIO MAST DOWN   /   ONLY A FLARE CAN CALL HELP NOW" if site.flares>0 and site.waves<MAX_WAVES else "RADIO MAST DOWN   /   NO MORE REINFORCEMENTS") if not has_radio(site) else "RADIO MAST DOWN   /   A FIELD RADIO IS STILL LIVE")
 if not u.core: return
 if site.rank>=Raids.KEY:
  if site.rank>=g.operations.KEY: g.operations.lost(g,site,u)
  elif site.rank>=g.sway.KEY: g.sway.lost(g,site,u)
  else: raids.lost(g,site,u)
  return
 g.world_zones.destroyed[u.id]=true
 if remaining(site.rank,g)==0: liberate(g,site)
 elif remaining(site.rank,g)*2<total(site.rank): g.radio.tell("losing")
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
 strikes.clear()
 for u in site.units:
  if u.hp>0: u.goal=u.node.position
 show_pad(g,site.rank)
 var prize="FORWARD PAD OPEN   /   +1 BLUEPRINT" if Strongholds.ZONES[site.rank].has("boss") else "FORWARD PAD OPEN"
 if z.liberated.size()==Strongholds.ZONES.size(): prize="ALL %d MAINLAND SITES FREE"%z.liberated.size()
 say("%s LIBERATED   /   %s"%[g.WorldZones.NAMES[site.rank].to_upper(),prize],7. if z.liberated.size()<Strongholds.ZONES.size() else 14.)

func fade(site:Site,u:Unit,medic:Unit,dt:float):
 if u.down<=0.: return
 u.down-=dt
 if u.figure and u.drop<1.:
  # They go down and let go of the weapon, every other one forward.
  u.drop=minf(1.,u.drop+dt*1.25)
  Cast.step(u.figure,u.steps,u.stride*(1.-u.drop),0.,0.)
  Cast.collapse(u.figure,u.drop,u.phase>PI or u.stride>1.)
 if medic and u.down<DOWN_TIME-3.5 and flat(medic.node.position,u.node.position)<1.6:
  u.hp=1
  u.burn=0.
  u.down=0.
  Cast.perform(u.figure,"")
  u.drop=0.
  u.was=u.node.position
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
 if g.missions.yard_of(site.rank):
  g.missions.reinforce(g,site)
  return
 var route={}
 for post in layouts[site.rank].posts if layouts.has(site.rank) else []:
  if post.track.size()>1 and (route.is_empty() or post.course<route.course): route=post
 if route.is_empty():
  squad(g,site,3)
  return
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
 say("REINFORCEMENTS   /   DESTROY THE RADIO TO STOP THEM" if has_radio(site) else "REINFORCEMENTS")

# Without a road they come on foot, out of sight, from the far side.
func squad(g,site:Site,count:int,kinds=["rifleman","skirmisher","rifleman"]) -> Array:
 var away=(site.center-g.player.position).slide(Vector3.UP)
 away=away.normalized() if away.length()>1. else Vector3.FORWARD
 var came=[]
 for attempt in 14:
  var way=away.rotated(Vector3.UP,(attempt/2+1)*.28*(1. if attempt%2 else -1.)-.28)
  var from=site.center+way*(site.radius+6.+attempt%3*3.)
  from.y=g.height(from.x,from.z)
  if from.y<.6 or g.roof_at(Vector2(from.x,from.z),.6).size.y>0. or flat(from,g.player.position)<18.: continue
  var u=recruit(g,site,kinds[came.size()%kinds.size()],"",from)
  # They take up ground between the middle and the edge.
  var to=site.center+way.rotated(Vector3.UP,random.randf_range(-.5,.5))*site.radius*random.randf_range(.25,.6)
  to.y=g.height(to.x,to.z)
  u.home=to if to.y>.6 else from
  u.goal=u.home
  u.phase=6.
  came.append(u)
  if came.size()>=count: break
 return came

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
  var d:Vector3=g.player.position-crate.node.position
  if Vector2(d.x,d.z).length()<3.6 and d.y<12.:
   g.fuel=minf(100.,g.fuel+35.)
   var most:int=Armory.rockets(g.world_zones)
   g.rockets=mini(most,g.rockets+4)
   say("FIELD SUPPLIES   /   +35 FUEL"+("   +4 ROCKETS" if most>0 else ""),3.)
   crate.life=0.
  if crate.life<=0.:
   crate.node.queue_free()
   crates.erase(crate)

func advance(g,dt:float):
 clock+=dt
 if g.sortie_complete:
  for rank in layouts:
   var distance=flat(g.player.position,layouts[rank].center)-layouts[rank].radius
   if sites.has(rank):
    if distance>SLEEP: retire(rank)
   elif distance<WAKE: raise(g,rank)
  raids.advance(g,dt)
  g.missions.advance(g,dt)
  g.operations.advance(g,dt)
  for site in sites.values(): command(g,site,dt)
  skywatch.advance(g,self,dt)
 g.sway.advance(g,dt)
 frontier.advance(g,self,dt)
 fly(g,dt)
 shell(g,dt)
 gather(g,dt)
 if (incoming()>0 or raider()!=null or not strikes.is_empty()) and fmod(clock,.42)<dt:
  siren.volume_db=-15.+g.alarm_db
  siren.play()

# Lock preference as a distance factor. A gun beats the soldier beside it.
func weight(target) -> float:
 if not target is Unit: return 1.
 if target.kind in ["rocketeer","comms","spotter"]: return .92
 if target.spec.has("foot"): return 1.22
 return 1.12 if target.spec.arm=="" else 1.

func draw_hud(g,radar:Vector2):
 var hud=g.hud
 for u in marks(g):
  var offset:Vector3=u.node.position-g.player.position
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
  if g.defenses.blinds(g,u):
   hud.draw_circle(p-Vector2(0.,15.),14.,INK)
   g.hangar.glyph(g,"jammer",p-Vector2(0.,15.),.40,Color("5fd8ff"))
  if u.core or u.hp<u.full:
   var wide=42. if u.core else 24.
   hud.draw_rect(Rect2(p.x-wide*.5-1.,p.y-1.,wide+2.,6.),Color(0.,0.,0.,.5))
   hud.draw_rect(Rect2(p.x-wide*.5,p.y,wide*float(u.hp)/u.full,4.),g.RED)
   if u.stall>0. or u.burn>0.:
    var c=p+Vector2(wide*.5+17.,1.)
    hud.draw_circle(c,13.,INK)
    g.hangar.glyph(g,"emp" if u.stall>0. else "fire",c,.36,Color("5fd8ff") if u.stall>0. else AMBER)
 for crate in crates:
  var above=crate.node.position+Vector3.UP*1.8
  if g.cam.is_position_behind(above) or crate.node.position.distance_to(g.player.position)>30.: continue
  var p=g.cam.unproject_position(above)
  g.ring(p,9.,Color("7df0a0"))
 raids.draw_radar(g,radar)
 g.sway.draw_radar(g,radar)
 skywatch.draw(g,self,radar)
 frontier.draw(g,self,radar)
 draw_threat(g)
 draw_refuge(g,radar)
 var middle=hud.size.x*.5
 var plane=raider()
 if plane: draw_line_of_fire(g,plane)
 for strike in strikes: draw_circle_of_fire(g,strike)
 draw_boss(g)
 if (incoming()>0 or plane or not strikes.is_empty()) and fmod(clock,.42)<.28:
  hud.draw_rect(Rect2(middle-154.,196.,308.,34.),Color(.42,.04,.02,.86))
  g.label(Vector2(middle,219.),("MISSILE   /   DROP FLARES" if g.defenses.ready(g) and g.defenses.fitted(g)=="flares" else "MISSILE   /   BREAK AWAY") if incoming()>0 else ("AIR ATTACK   /   LEAVE THE RED LINE" if plane else "BARRAGE   /   LEAVE THE RED CIRCLE"),17,Color.WHITE,true)
 g.mayday.draw(g)
 var out=way_out(g)
 if out!=Vector3.ZERO: draw_way_out(g,Vector2(middle+182.,213.),out)
 if clock<notice_until:
  var wide=ThemeDB.fallback_font.get_string_size(notice,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+44.
  hud.draw_rect(Rect2(middle-wide*.5,152.,wide,36.),INK)
  g.label(Vector2(middle,176.),notice,16,AMBER,true)

# The ring closes as the shells fall.
func draw_circle_of_fire(g,strike:Dictionary):
 var glow=Color(g.RED,.6+.3*sin(clock*17.))
 var left=clampf(strike.clock/BARRAGE.warn,0.,1.)
 for span in [BARRAGE.radius,BARRAGE.radius*left]:
  var last=null
  for i in 29:
   var q=strike.point+Vector3(cos(TAU*i/28.),0.,sin(TAU*i/28.))*span
   q.y=maxf(0.,g.height(q.x,q.z))+.25
   var here=null if g.cam.is_position_behind(q) else g.cam.unproject_position(q)
   if last!=null and here!=null:
    if span==BARRAGE.radius: g.hud.draw_line(last,here,Color(.2,0.,0.,.5),12.,true)
    g.hud.draw_line(last,here,glow,6. if span==BARRAGE.radius else 3.,true)
   last=here

func draw_boss(g):
 for site in sites.values():
  if not site.alert: continue
  for u in site.units:
   if u.hp<=0 or not u.spec.has("boss"): continue
   # A shielded ship shows what its guns have left.
   var shielded=guarded(site,u)
   var left=0. if shielded else float(u.hp)
   var full=0. if shielded else float(u.full)
   for other in site.units:
    if not shielded or other.host!=u: continue
    left+=other.hp
    full+=other.full
   var box=Rect2(g.hud.size.x*.5-190.,261.,380.,12.)
   g.label(Vector2(g.hud.size.x*.5,254.),u.spec.boss+("   /   DESTROY ITS GUNS FIRST" if shielded else ""),17,Color.WHITE,true)
   g.hud.draw_rect(box.grow(2.),INK)
   g.hud.draw_rect(Rect2(box.position,Vector2(box.size.x*left/full,box.size.y)),AMBER if shielded else g.RED)
   return

# Point to the nearest repair when the hull or tank runs low.
func draw_refuge(g,radar:Vector2):
 if g.active_service>=0 or g.mayday.falling or (g.hp>=45. and g.fuel>=30. if not g.rover.active else g.rover.hull>=45.): return
 var id=g.world_zones.nearest_pad(g.player.position,g.stage)
 var to:Vector3=g.world_zones.pad_point(id)-g.player.position
 var way=Vector2(to.x,to.z).normalized()
 var tip=radar+way*68.
 var teal:Color=g.atlas.FREED
 g.hud.draw_colored_polygon(PackedVector2Array([tip+way*13.,tip+way.orthogonal()*8.,tip-way.orthogonal()*8.]),teal)
 if g.mayday.showing(g): return
 var y=300. if g.pad>=0 else 269.
 g.hud.draw_rect(Rect2(32.,y,286.,32.),Color(.018,.055,.074,.77))
 g.label(Vector2(49.,y+22.),"REPAIR   %s   %s"%["CAMP" if id>=g.WorldZones.CAMP and id<g.WorldZones.POST else "PAD",g.distance_text(Vector2(to.x,to.z).length())],16,teal)

# The shortest way off a marked line or out of a marked circle.
func way_out(g) -> Vector3:
 var plane=raider()
 if plane:
  var across:Vector3=plane.ahead.cross(Vector3.UP)
  return across*(1. if across.dot(g.player.position-plane.goal)>=0. else -1.)
 for strike in strikes:
  var away:Vector3=(g.player.position-strike.point).slide(Vector3.UP)
  if away.length()<BARRAGE.radius+1.5: return away.normalized() if away.length()>.3 else -g.cam.global_basis.z.slide(Vector3.UP).normalized()
 return Vector3.ZERO

# Up on the arrow is forward in the current view.
func draw_way_out(g,p:Vector2,out:Vector3):
 var right:Vector3=g.cam.global_basis.x.slide(Vector3.UP).normalized()
 var way=Vector2(out.dot(right),out.dot(right.cross(Vector3.UP))).normalized()
 var side=way.orthogonal()
 g.hud.draw_circle(p,21.,INK)
 g.hud.draw_colored_polygon(PackedVector2Array([p+way*15.,p+side*10.-way*1.,p-side*10.-way*1.]),AMBER)
 g.hud.draw_line(p-way*13.,p,AMBER,6.,true)

# Behind the aircraft the ground below is off the screen, so the line rises to
# flight height there.
func draw_line_of_fire(g,u:Unit):
 var last=null
 var raised:bool=g.camera_mode!=g.CameraMode.TACTICAL
 var glow=Color(g.RED,.55+.3*sin(clock*17.))
 for i in 25:
  var q=u.goal+u.ahead*(i-12)*2.
  q.y=maxf(0.,g.height(q.x,q.z))+.25
  if raised: q.y=maxf(q.y,u.goal.y-1.4)
  var here=null if g.cam.is_position_behind(q) else g.cam.unproject_position(q)
  if last!=null and here!=null:
   g.hud.draw_line(last,here,Color(.2,0.,0.,.5),15.,true)
   g.hud.draw_line(last,here,glow,9. if i%2 else 4.,true)
  last=here

# A dashed ring marks the airspace a garrison can reach. Zoomed out, the
# colour of the zone says enough.
func draw_danger(g,rank:int,pos:Vector2):
 var zoom:float=g.atlas.zoom
 var radius:float=layouts[rank].radius*zoom
 if radius<34.: return
 var shift:Vector3=layouts[rank].center-layouts[rank].pad
 pos+=Vector2(shift.x,shift.z)*zoom
 g.hud.draw_circle(pos,radius,Color(g.RED,.10))
 g.atlas.dashed_ring(g,pos,radius)

func draw_mark(g,p:Vector2,mark:String):
 var c=p-Vector2(0.,11.)
 match mark:
  "rocket":
   g.hud.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-9),c+Vector2(8,6),c+Vector2(-8,6)]),INK)
   g.hud.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-6),c+Vector2(5,4),c+Vector2(-5,4)]),g.RED)
  "radio":
   for r in [3.5,7.5]: g.hud.draw_arc(c+Vector2(0,4),r,-PI*.85,-PI*.15,10,AMBER,2.2,true)
   g.hud.draw_circle(c+Vector2(0,4),2.2,AMBER)
  "eye":
   g.hud.draw_arc(c,6.5,0.,TAU,16,INK,5.,true)
   g.hud.draw_arc(c,6.5,0.,TAU,16,g.RED,2.4,true)
   g.hud.draw_circle(c,2.4,g.RED)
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
 var raid:bool=rank>=Raids.KEY
 g.label(box.position+Vector2(17,25),site.title.to_upper() if raid else "RANK %d   %s"%[rank,site.title.to_upper()],16)
 var base:bool=g.missions.yard_of(rank)!=null
 var line=g.missions.orders(g,rank) if base else g.operations.orders(g,rank) if rank>=g.operations.KEY else g.sway.orders(g,rank) if rank>=g.sway.KEY else raids.orders(g,rank) if raid else "TARGETS LEFT  %d / %d"%[remaining(rank,g),total(rank)]
 g.label(box.position+Vector2(17,50),line,16,g.GOLD)
 if base and not (site.alert and site.call>0.):
  var unseen:bool=g.missions.hidden(rank)
  g.label(box.position+Vector2(202,50),"HIDDEN" if unseen else "SEEN",14,Color("62e08f") if unseen else Color("9fb0b5"))
 if site.alert and site.call>0.:
  g.label(box.position+Vector2(202,50),"RADIO %d s"%ceili(CALL_TIME-site.call),14,g.RED)
