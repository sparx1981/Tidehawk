extends Node3D
# Every vehicle in the world that the player can climb into: parked cars and trucks, moored
# fishing boats, machines whose crew has run away, and whatever the player left standing.
# This file keeps them while they stand. rover.gd drives them.
const Motors=preload("res://motor_pool.gd")
const Swell=preload("res://swell.gd")
const Cast=preload("res://cast.gd")
const Dents=preload("res://dents.gd")
const MOST=12            # Left and abandoned vehicles kept at once.
const AWAY=90.           # Only those farther off than this are cleared away.
const SEE=14.            # The name of a vehicle shows from here.
const BOATS_MORE=2.2     # Extra reach from the water or a beach.
const ALIGHT=30.         # Shot down to this, the engine burns, and then the tank goes.
const BURN=6.
# How each one drives. The fields are those of Armory.VEHICLES, and hp is what it can take while empty.
const SPECS={
 "pickup":{"name":"Pickup","about":"QUICK ON ROADS, BUT SOFT",
  "top":30.,"rough":19.,"power":8.5,"grip":12.5,"turn":.56,"climb":.80,"wade":.55,"travel":.20,"land":8.,"hull":1.15,"ram":.9,"sway":1.1,"tone":1.08,"hp":8.},
 "bluetruck":{"name":"Pickup","about":"QUICK ON ROADS, BUT SOFT",
  "top":30.,"rough":19.,"power":8.5,"grip":12.5,"turn":.56,"climb":.80,"wade":.55,"travel":.20,"land":8.,"hull":1.15,"ram":.9,"sway":1.1,"tone":1.04,"hp":8.},
 "farmtruck":{"name":"Farm truck","about":"LOADED WITH HAY, SO TAKE BENDS SLOWLY",
  "top":25.,"rough":18.,"power":6.8,"grip":10.5,"turn":.54,"climb":.80,"wade":.55,"travel":.22,"land":8.,"hull":1.1,"ram":1.,"sway":1.5,"tone":.98,"hp":8.},
 "freight":{"name":"Freight truck","about":"SLOW TO START, HARD TO STOP",
  "top":25.,"rough":13.5,"power":4.6,"grip":10.,"turn":.44,"climb":.55,"wade":.80,"travel":.16,"land":7.,"hull":.72,"ram":2.4,"sway":1.7,"tone":.62,"hp":13.},
 "technical":{"name":"Gun truck","about":"THE GUN IN THE BED IS YOURS","cover":.55,
  "top":29.,"rough":21.,"power":9.,"grip":12.5,"turn":.56,"climb":.88,"wade":.62,"travel":.24,"land":9.,"hull":.90,"ram":1.1,"sway":1.1,
  "gun":1.35,"pace":.12,"warm":.034,"reach":64.,"swing":4.6,"tone":.94,"hp":11.},
 "truck":{"name":"Army truck","about":"HEAVY. IT PUSHES THROUGH BARRICADES","cover":.45,
  "top":24.,"rough":16.,"power":5.4,"grip":11.,"turn":.45,"climb":.74,"wade":.95,"travel":.20,"land":8.5,"hull":.58,"ram":2.6,"sway":1.5,"tone":.66,"hp":14.},
 "tanker":{"name":"Fuel tanker","about":"ONE BAD HIT AND THE LOAD GOES UP","cover":.45,"blast":7.,
  "top":23.,"rough":13.,"power":4.4,"grip":10.,"turn":.44,"climb":.60,"wade":.80,"travel":.16,"land":7.,"hull":1.,"ram":2.3,"sway":1.8,"tone":.64,"hp":10.},
 "tank":{"name":"Tank","about":"TURNS ON THE SPOT, AND THE CANNON RELOADS SLOWLY","cover":.5,"pivot":.95,
  "top":13.,"rough":12.,"power":6.5,"grip":32.,"turn":.5,"climb":1.20,"wade":1.05,"travel":.10,"land":12.,"hull":.22,"ram":6.,"sway":.45,
  "gun":9.,"shell":3.6,"pace":2.5,"warm":0.,"reach":105.,"swing":1.5,"tone":.50,"hp":24.},
 "siege":{"name":"Heavy tank","about":"TWO CANNONS, THICK ARMOR, LITTLE SPEED","cover":.5,"pivot":.75,
  "top":10.5,"rough":9.5,"power":5.,"grip":34.,"turn":.5,"climb":1.15,"wade":1.15,"travel":.10,"land":12.,"hull":.16,"ram":8.,"sway":.4,
  "gun":9.,"shell":3.8,"pace":1.6,"warm":0.,"reach":110.,"swing":1.2,"tone":.44,"hp":34.},
 "juggernaut":{"name":"Juggernaut","about":"ALMOST NOTHING STOPS IT","cover":.5,"pivot":.6,
  "top":8.5,"rough":8.,"power":4.2,"grip":36.,"turn":.5,"climb":1.20,"wade":1.35,"travel":.10,"land":13.,"hull":.10,"ram":12.,"sway":.35,
  "gun":12.,"shell":4.6,"pace":1.5,"warm":0.,"reach":115.,"swing":1.,"tone":.38,"hp":60.},
 "strongbox":{"name":"Armored truck","about":"SLOW AND VERY TOUGH. IT DROPS MINES BEHIND IT","cover":.3,"mines":6,
  "top":19.,"rough":13.,"power":5.4,"grip":11.5,"turn":.50,"climb":.84,"wade":.95,"travel":.16,"land":8.,"hull":.30,"ram":3.2,"sway":1.3,"tone":.56,"hp":32.,"thin":.22},
 "slipper":{"name":"Smugglers' boat","about":"NOTHING ON THE WATER IS FASTER. IT DROPS MINES","water":true,"cover":.55,"mines":5,
  "top":27.,"rough":27.,"power":9.5,"grip":8.5,"turn":1.,"climb":0.,"wade":0.,"travel":.1,"land":6.5,"hull":.48,"ram":1.1,"sway":1.,"tone":1.34,"hp":13.,"thin":.5},
 "boat":{"name":"Raider boat","about":"ONE GUN AT THE BOW","water":true,"cover":.5,
  "top":19.5,"rough":19.5,"power":7.,"grip":8.,"turn":.95,"climb":0.,"wade":0.,"travel":.1,"land":6.,"hull":.72,"ram":1.,"sway":1.,
  "gun":1.35,"pace":.125,"warm":.034,"reach":66.,"swing":4.6,"tone":1.12,"hp":14.},
 "skiff":{"name":"Fishing boat","about":"SMALL AND LIGHT. IT LEAPS OVER WAVES","water":true,
  "top":11.5,"rough":11.5,"power":4.4,"grip":6.,"turn":1.15,"climb":0.,"wade":0.,"travel":.1,"land":4.5,"hull":1.4,"ram":.6,"sway":1.,"tone":1.62,"hp":5.}
}
const CAB=Vector3(0.,1.47,-.92)
const HIGH_CAB=Vector3(0.,1.74,-2.92)
const SHAPES={
 "pickup":{"long":3.95,"wide":1.62,"belt":1.,"front":-.8,"axle":1.15,"tyre":.20,"r":.34,"tall":1.6,"eye":CAB},
 "technical":{"long":3.95,"wide":1.62,"belt":1.,"front":-.8,"axle":1.15,"tyre":.23,"r":.37,"tall":1.9,"eye":CAB,
  "mount":Vector3(0.,1.6,1.02),"tip":Vector3(0.,.06,-1.36),"bore":Vector3(0.,.06,-1.42)},
 "freight":{"long":5.5,"wide":1.94,"belt":1.33,"front":-2.6,"axle":1.66,"tyre":.30,"r":.42,"tall":2.4,"eye":HIGH_CAB},
 "tank":{"long":4.8,"wide":2.42,"belt":1.,"front":-1.6,"axle":1.5,"tyre":.46,"r":.28,"tall":1.9,"eye":Vector3(.32,2.12,.20),
  "mount":Vector3(0.,1.04,.10),"tip":Vector3(0.,.28,-3.15),"pins":Vector3(0.,.28,-.90),"bore":Vector3(0.,.28,-3.2)},
 "boat":{"long":5.9,"wide":2.14,"belt":.9,"front":-.2,"axle":1.9,"tyre":.3,"r":.3,"tall":1.5,"eye":Vector3(0.,1.80,-.30),
  "mount":Vector3(0.,1.04,-1.35),"tip":Vector3(0.,.06,-1.36),"bore":Vector3(0.,.06,-1.42)},
 "strongbox":{"long":6.,"wide":2.16,"belt":1.4,"front":-1.1,"axle":1.75,"tyre":.36,"r":.47,"tall":2.55,"eye":Vector3(-.43,2.02,-1.05)},
 "slipper":{"long":8.,"wide":2.3,"belt":.75,"front":-.1,"axle":2.4,"tyre":.3,"r":.3,"tall":1.1,"half":Vector2(2.9,.9),"eye":Vector3(-.38,1.62,.9),"helm":Vector3(-.38,.16,1.0)},
 "skiff":{"long":5.2,"wide":1.62,"belt":.6,"front":-.8,"axle":1.6,"tyre":.3,"r":.3,"tall":.55,"eye":Vector3(0.,1.45,1.45),"helm":Vector3(0.,.12,1.62)}
}
const LIKE={"bluetruck":"pickup","farmtruck":"pickup","truck":"freight","tanker":"freight","siege":"tank","juggernaut":"tank"}
const SCALES={"siege":1.15,"juggernaut":1.4}
const MODELS={"siege":"juggernaut"}

class Ride extends RefCounted:
 var kind=""
 var node:Node3D
 var hull=100.
 var loose=true           # Cleared away or taken home one day. Parked ones are not.
 var home=null            # Where it belongs, for parked cars and moored boats.
 var dead=false
 var solids:Array=[]
 var glide:=Vector3.ZERO  # It rolls or drifts to a stop first.
 var age=0.
 var puff=0.
 var bob=0.
 var crushed=false        # Flat enough to drive over.
 var dents=Dents.State.new()
 var alight=false         # Burning, until it blows up.
 var near=false           # Close enough to see it rock on the water.
 var far=false

# One of a crew that has had enough.
class Runner:
 var node:MeshInstance3D
 var p:Vector3
 var way:Vector3
 var left=7.
 var steps=0.

var rides:Array[Ride]=[]
var runners:Array[Runner]=[]
var random=RandomNumberGenerator.new()
var told=0
var tick=0.
var beat=0

static func found(kind:String) -> bool: return SPECS.has(kind) or kind.begins_with("skiff")

# Fishing boats differ in paint only. Their colour follows the name.
static func family(kind:String) -> String: return "skiff" if kind.begins_with("skiff") else kind

static func spec_of(kind:String) -> Dictionary: return SPECS[family(kind)]

static func scale_of(kind:String) -> float: return SCALES.get(kind,1.)

# The outline and the places on it, at full size.
static var known={}
static func shape_of(kind:String) -> Dictionary:
 var id=family(kind)
 if known.has(id): return known[id]
 var shape:Dictionary=SHAPES[LIKE.get(id,id)].duplicate()
 shape.scale=scale_of(id)
 if shape.scale!=1.: for key in ["long","wide","belt","front","axle","tyre","r","tall","eye","mount","tip"]: shape[key]=shape[key]*shape.scale
 var size:Dictionary=Motors.SIZES.get(MODELS.get(id,id if id in Motors.SIZES else LIKE.get(id,id)),{})
 shape.track=size.get("front",size.get("track",.7))
 shape.make_read_only()
 known[id]=shape
 return shape

static func parts(g,kind:String) -> Array:
 var kit=g.hostiles.kit
 if family(kind)=="skiff": return [g.townsfolk.meshes[["boat",g.townsfolk.Villagers.HULLS[int(kind.right(1))]]],kit.paint,null,null]
 var model:String=MODELS.get(kind,kind)
 if not SPECS[kind].has("gun"): return [kit.mesh(model),kit.coat(model),null,null]
 return [kit.mesh(model),kit.coat(model),kit.mesh(model+"_gun"),kit.coat(model+"_gun")]

func build(g):
 random.seed=8861
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 for p in g.roads.parking.fleet:
  var ride=Ride.new()
  ride.kind=p.kind
  ride.node=p.node
  ride.loose=false
  ride.home=p.pose
  p.node.reparent(self)
  rides.append(ride)
  hold(g,ride)
 moor(g)

# A boat to borrow on every large beach, beside each mooring, and at both ends of the gorge's lake.
func moor(g):
 var spots=[]
 for site in g.full_world.beaches.SITES:
  if site[3]<.8: continue
  var side:Vector2=site[1].orthogonal()
  for off in [11.,-11.,19.,-19.]:
   var spot=float_line(g,site[0]+side*off,site[1])
   if spot.is_empty(): continue
   spots.append(spot)
   break
 var sea=g.rover.sea
 for id in sea.DOCKS:
  var berth:Vector3=sea.dock(id)
  var best=[]
  var least=INF
  # As close to land as it can float, and clear of the mooring itself.
  for i in 24:
   for reach in [9.,13.,17.,22.]:
    var q=Vector2(berth.x,berth.z)+Vector2.from_angle(TAU*i/24.)*reach
    if not floats(g,Vector3(q.x,0.,q.y)): continue
    var depth:float=-g.height(q.x,q.y)
    if depth<least and depth>.75:
     least=depth
     best=[q,Vector2.from_angle(TAU*i/24.)]
  if not best.is_empty(): spots.append(best)
 var gorge=g.full_world.gorge
 spots.append([gorge.world(gorge.LANDING),-gorge.ALONG])
 var low=float_line(g,gorge.world(gorge.SHORE),gorge.ALONG)
 if not low.is_empty(): spots.append(low)
 for spot in spots:
  var ride=Ride.new()
  ride.kind="skiff%d"%(rides.size()%3)
  ride.loose=false
  ride.node=model(g,ride.kind,rides.size()*3+1)
  ride.bob=random.randf()*TAU
  var out:Vector2=spot[1]
  ride.home=Transform3D(Basis(Vector3.UP,atan2(-out.x,-out.y)+random.randf_range(-.5,.5)),Vector3(spot[0].x,0.,spot[0].y))
  ride.node.transform=ride.home
  rides.append(ride)
  hold(g,ride)

func float_line(g,from:Vector2,out:Vector2) -> Array:
 for reach in range(-20,90,2):
  var q=from+out*reach
  if g.height(q.x,q.y)<-.95: return [q,out] if floats(g,Vector3(q.x,0.,q.y)) else []
 return []

func floats(g,p:Vector3) -> bool:
 for i in 8:
  var q=p+Vector3.FORWARD.rotated(Vector3.UP,TAU*i/8.)*2.8
  if g.rover.sea.barred(g,q): return false
 return g.impacts.solids.push(p+Vector3.UP*.3,2.6,.4,1.)==Vector3.ZERO and g.roads.deck(Vector2(p.x,p.z))<.05

# One standing copy, for boats nobody has made yet.
func model(g,kind:String,seed:int) -> Node3D:
 var made:Array=parts(g,kind)
 var node=MeshInstance3D.new()
 node.mesh=made[0]
 node.material_override=made[1]
 node.visibility_range_end=430.
 node.lod_bias=g.hostiles.kit.LESS
 add_child(node)
 g.hostiles.kit.settle(node,seed,.2,1.)
 return node

# A vehicle put somewhere on purpose. One that belongs there turns up again after it was lost.
func stand(g,kind:String,at:Transform3D,belongs=false) -> Ride:
 var ride=Ride.new()
 ride.kind=kind
 ride.loose=false
 ride.node=model(g,kind,rides.size()*7+5)
 ride.node.transform=at
 if belongs: ride.home=at
 if family(kind)!="skiff" and not wet(ride): ride.node.set_instance_shader_parameter("motion",Vector4(random.randf()*2.,0.,outline(ride).track,0.))
 rides.append(ride)
 hold(g,ride)
 return ride

func wet(ride:Ride) -> bool: return (spec_of(ride.kind) if found(ride.kind) else get_parent().rover.Armory.VEHICLES[ride.kind]).has("water")

func outline(ride:Ride) -> Dictionary:
 if found(ride.kind): return shape_of(ride.kind)
 var rover=get_parent().rover
 if rover.SaddleKit.SHAPES.has(ride.kind): return rover.SaddleKit.SHAPES[ride.kind]
 return rover.Boat.BoatKit.SHAPE if ride.kind=="petrel" else rover.RoverKit.SHAPES[ride.kind]

# ---- Standing still ----

# Solid to everyone while it stands.
func hold(g,ride:Ride):
 release(g,ride)
 var s=outline(ride)
 var tall:float=s.get("tall",s.get("roof",1.5))
 var low=-.35 if wet(ride) else 0.
 var where=Transform3D(ride.node.global_basis.orthonormalized(),ride.node.global_position)
 if wet(ride): where.origin.y=0.
 ride.solids=[g.impacts.solids.add(where,AABB(Vector3(-s.wide*.5,low,-s.long*.5),Vector3(s.wide,tall-low,s.long)),false,ride.node)]
 if spec_gun(ride)!=null and SHAPES.get(LIKE.get(ride.kind,ride.kind),{}).has("pins"):
  ride.solids.append(g.impacts.solids.add(where,AABB(Vector3(-.95,1.,-1.)*s.scale,Vector3(1.9,.75,2.2)*s.scale),false,ride.node))

func spec_gun(ride:Ride): return spec_of(ride.kind).get("gun") if found(ride.kind) else 1.

func release(g,ride:Ride):
 for id in ride.solids: if id>=0: g.impacts.solids.remove(id)
 ride.solids.clear()

func of_node(node) -> Ride:
 for ride in rides: if ride.node==node: return ride
 return null

# Distance from a point to the side of something this long and wide, seen from above.
static func gap(p:Vector3,at:Vector3,yaw:float,shape:Dictionary) -> float:
 if absf(p.y-at.y)>2.6: return INF
 var d=(p-at).slide(Vector3.UP)
 var f=Vector3.FORWARD.rotated(Vector3.UP,yaw)
 var side=f.cross(Vector3.UP)
 return Vector2(maxf(0.,absf(d.dot(side))-shape.wide*.5),maxf(0.,absf(d.dot(f))-shape.long*.5)).length()

static func heading(node:Node3D) -> float:
 var f=-node.global_basis.z
 return atan2(-f.x,-f.z)

# The closest thing to climb into: what it is, the thing and how far off. Empty when there is none.
func offer(g,reach:float) -> Dictionary:
 var p:Vector3=g.walker.feet
 var best={}
 var least=INF
 for ride in rides:
  if ride.dead or ride.alight or ride.node.position.distance_squared_to(p)>pow(reach+8.,2.): continue
  var far=gap(p,ride.node.position,heading(ride.node),outline(ride))-(BOATS_MORE if wet(ride) else 0.)
  if far<reach and far<least:
   least=far
   best={"what":"ride","thing":ride,"kind":ride.kind,"gap":maxf(0.,far),"p":ride.node.position}
 for c in g.townsfolk.cars:
  if c.speed>1.6 or c.p.distance_squared_to(p)>pow(reach+8.,2.): continue
  var far=gap(p,c.p,c.yaw,c.size)
  if far<reach and far<least:
   least=far
   best={"what":"car","thing":c,"kind":c.kind,"gap":far,"p":c.p}
 for b in g.townsfolk.boats:
  if b.p.distance_squared_to(p)>pow(reach+8.,2.): continue
  var far=gap(p,b.p,b.yaw,SHAPES.skiff)-BOATS_MORE
  if far<reach and far<least:
   least=far
   best={"what":"boat","thing":b,"kind":"skiff","gap":maxf(0.,far),"p":b.p}
 return best

static func title(g,kind:String) -> String:
 return spec_of(kind).name if found(kind) else g.rover.Armory.VEHICLES[kind].name

# ---- Taking one, and leaving one ----

# The player climbs in. What they drove before stays where it stood.
func take(g,pick:Dictionary):
 var v=g.rover
 if v.placed: leave(g)
 var at:Vector3
 var yaw:float
 var kind:String=pick.kind
 var hull=100.
 var worn=[]
 var dents=null
 match pick.what:
  "ride":
   var ride:Ride=pick.thing
   at=ride.node.position
   yaw=heading(ride.node)
   hull=ride.hull
   dents=ride.dents
   worn=history(ride.node)
   release(g,ride)
   rides.erase(ride)
   ride.node.queue_free()
   if ride.home!=null: homes.append([kind,ride.home])
  "car":
   at=pick.thing.p
   yaw=pick.thing.yaw
   dents=pick.thing.dents
   worn=history(pick.thing.node)
   g.townsfolk.step_down(g,pick.thing)
  "boat":
   at=pick.thing.p
   yaw=pick.thing.yaw
   kind="skiff%d"%g.townsfolk.hull_of(pick.thing)
   worn=history(pick.thing.node)
   g.townsfolk.ashore(g,pick.thing)
 v.station(g,kind,at,yaw)
 v.hull=hull
 if dents: v.dents=dents
 v.show_dents()
 v.wear_as(worn)
 g.walker.drive_off(g)
 g.hostiles.say("%s   /   %s"%[title(g,kind).to_upper(),spec_of(kind).about if found(kind) else "BACK IN YOUR OWN SEAT"],4.)

var homes:Array=[]       # Parked places now empty: kind and pose.

# How worn each part is, so that it looks the same with someone inside.
static func history(node:Node) -> Array:
 var found_out=[]
 for part in [node]+node.get_children():
  if not part is MeshInstance3D: continue
  var past=part.get_instance_shader_parameter("history")
  if past!=null: found_out.append(past)
 return found_out

# The player's vehicle becomes one of these.
func leave(g) -> Ride:
 var v=g.rover
 if v.wrecked and v.water():
  v.remove(g)
  return null
 var ride=Ride.new()
 ride.kind=v.kind
 ride.hull=v.hull
 ride.dead=v.wrecked
 ride.dents=v.dents
 ride.alight=v.alight and not v.wrecked
 ride.node=v.statue()
 add_child(ride.node)
 ride.node.position.y=v.base.y
 v.remove(g)
 rides.append(ride)
 hold(g,ride)
 return ride

# The pad brings its own vehicles. One left out in the world goes back with it.
func recall(g,kind:String):
 for ride in rides.duplicate(): if ride.kind==kind and not ride.dead: scrap(g,ride)

func scrap(g,ride:Ride):
 release(g,ride)
 rides.erase(ride)
 ride.node.queue_free()

# The crew jumps out and runs. Everything stays as it was, only emptier.
func abandon(g,u):
 var ride=Ride.new()
 ride.kind=u.kind
 ride.hull=random.randf_range(42.,62.)
 ride.node=u.node
 if u.dents: ride.dents=u.dents
 if u.guard: u.guard.hide()
 g.hostiles.kit.unseat(u.node)
 u.node.reparent(self)
 var f=-u.node.global_basis.z.slide(Vector3.UP).normalized()
 if u.track.size()>1: ride.glide=f*minf(5.,u.pace if u.pace>0. else u.spec.move)*.8
 rides.append(ride)
 if ride.glide==Vector3.ZERO: hold(g,ride)
 var s=outline(ride)
 var side=f.cross(Vector3.UP)
 if wet(ride):
  for x in [-1.,1.]: g.atmosphere.waves.splash(ride.node.position+side*x*(s.wide*.5+.8),.3)
 else:
  for x in [-1.,1.] if runners.size()<6 else []:
   var man=Runner.new()
   man.node=g.hostiles.kit.piece(self,"rifleman")
   man.p=ride.node.position+side*x*(s.wide*.5+.5)-f*.6
   var off:Vector3=(man.p-g.player.position).slide(Vector3.UP).normalized()
   man.way=(off+side*x*.9).normalized() if off.length()>.1 else side*x
   runners.append(man)
 for i in 5: g.weapons.puff(ride.node.position+Vector3.UP*1.1,g.weapons.scatter(1.6,1.2),Color(.22,.21,.20,.5),1.2,.35,1.1)
 if told<4 and g.hostiles.clock>=g.hostiles.notice_until:
  told+=1
  g.hostiles.say("THE CREW HAS RUN   /   %s IS YOURS TO TAKE"%("THE "+title(g,ride.kind).to_upper()),4.)

# ---- Damage ----

# Every vehicle within reach of an explosion.
func blast(g,point:Vector3,radius:float,damage:float):
 for c in g.townsfolk.cars.duplicate(): if gap(point,Vector3(c.p.x,point.y,c.p.z),c.yaw,c.size)<radius and absf(point.y-c.p.y-.7)<radius+.8: forsake(g,c)
 for ride in rides.duplicate():
  if ride.dead or ride.node.position.distance_squared_to(point)>pow(radius+6.,2.): continue
  var near=maxf(0.,gap(point,Vector3(ride.node.position.x,point.y,ride.node.position.z),heading(ride.node),outline(ride)))
  near=Vector2(near,maxf(0.,absf(point.y-ride.node.position.y-.7)-.8)).length()
  if near>=radius: continue
  var force:float=g.hostiles.force(near/radius)
  g.dents.blast(g,ride.dents,pose(ride),outline(ride),point,force*clampf(damage/6.,.3,1.))
  harm(g,ride,damage*force)

func harm(g,ride:Ride,damage:float):
 if ride.dead: return
 ride.hull-=damage*100./(spec_of(ride.kind).hp if found(ride.kind) else 14.)
 ride.age=0.
 if ride.hull<=0.: wreck(g,ride)
 else:
  if ride.hull<ALIGHT and not ride.alight:
   ride.alight=true
   ride.puff=0.
   if ride.node.position.distance_to(g.player.position)<12. and g.hostiles.clock>=g.hostiles.notice_until: g.hostiles.say("IT IS BURNING   /   GET AWAY FROM IT",2.5)
  show_dents(g,ride)

# Where it stands, without its size.
func pose(ride:Ride) -> Transform3D: return Transform3D(ride.node.global_basis.orthonormalized(),ride.node.global_position)

func show_dents(_g,ride:Ride): Dents.show(ride.dents,outline(ride),ride.hull,[ride.node]+ride.node.get_children())

# A round that goes into it here.
func pierce(g,ride:Ride,point:Vector3,power:float):
 if ride.dead: return
 g.dents.pierce(g,ride.dents,pose(ride),outline(ride),point,power)
 harm(g,ride,power*.55)

# A driver who is shot at, rammed or blown up jumps out and runs. The car rolls on without one.
func forsake(g,c) -> Ride:
 var ride=Ride.new()
 ride.kind=c.kind
 ride.node=c.node
 ride.dents=c.dents
 ride.glide=Vector3.FORWARD.rotated(Vector3.UP,c.yaw)*minf(7.,c.speed)
 if ride.glide.length()<.3: ride.glide=Vector3.ZERO
 g.townsfolk.step_down(g,c,true)
 c.node.reparent(self)
 rides.append(ride)
 if ride.glide==Vector3.ZERO: hold(g,ride)
 return ride

func wreck(g,ride:Ride):
 ride.dead=true
 ride.alight=false
 ride.hull=0.
 ride.loose=true
 ride.glide=Vector3.ZERO
 if ride.home!=null: homes.append([ride.kind,ride.home])
 ride.home=null
 var p=ride.node.position
 g.weapons.burst(p+Vector3.UP*.6,true,false,true)
 g.hostiles.kit.unseat(ride.node)
 var all=[ride.node]+ride.node.get_children()
 for part in all: if part is MeshInstance3D: part.material_override=g.hostiles.kit.charred
 if wet(ride):
  release(g,ride)
  ride.age=0.
  g.atmosphere.waves.splash(p,.7)
 else:
  ride.node.scale*=Vector3(1.,.88,1.)
  ride.node.rotation.z+=.05 if random.randf()<.5 else -.05
  if g.atmosphere.plumes.size()<3: g.atmosphere.ignite(p)
  g.roads.history.scorch(p)
 var far:float=spec_of(ride.kind).get("blast",2.6) if found(ride.kind) else 2.6
 g.blaze.detonate(g,p+Vector3.UP*.5,far,7 if far>3. else 3,null,"blast")

# Heavy vehicles push others aside, and tanks roll over whatever is not a tank.
func barge(g,v):
 var run:Vector3=v.velocity.slide(Vector3.UP)
 var fast=run.length()
 if fast<2.: return
 for ride in rides.duplicate():
  if ride.crushed or ride.glide!=Vector3.ZERO or wet(ride)!=v.water() or ride.node.position.distance_squared_to(v.base)>150.: continue
  var s=outline(ride)
  var d:Vector3=(ride.node.position-v.base).slide(Vector3.UP).normalized()
  if d.dot(run)<fast*.25: continue
  var met=false
  for rib in v.ribs(): met=met or gap(rib,ride.node.position,heading(ride.node),s)<v.shape.wide*.5+.14
  if not met: continue
  if v.bump_wait<=0. and not ride.dead and fast>3.: dent(g,ride,v,d,fast)
  if v.spec.has("pivot") and not armor(ride):
   crush(g,ride)
   v.velocity*=.72
   v.hurt(g,1.,"a vehicle",fast)
   continue
  var mine:float=v.spec.ram*9.
  var part:float=mine/(mine+(spec_of(ride.kind).hp if found(ride.kind) else 14.))
  # Too heavy to budge. It stops the vehicle like a wall does.
  if part<.36 or v.bump_wait>0. and v.spec.ram<3.: continue
  release(g,ride)
  ride.glide=(d+run/fast).normalized()*fast*part
  ride.age=0.
  v.velocity*=lerpf(.4,.9,part)
  v.hurt(g,.5+fast*fast*.03*(1.-part),"a vehicle",fast)
  harm(g,ride,fast*.10*v.spec.ram)

# Both take a mark where they touched.
func dent(g,ride:Ride,v,d:Vector3,fast:float):
 var s=outline(ride)
 var mid=v.base+d*(v.base-ride.node.position).slide(Vector3.UP).length()*.5+Vector3.UP*.6
 var at:Transform3D=pose(ride)
 var local=at.affine_inverse()*mid
 local=Vector3(clampf(local.x,-s.wide*.5,s.wide*.5),.6,clampf(local.z,-s.long*.5,s.long*.5))
 g.dents.knock(g,ride.dents,at,s,at*local,fast*clampf(v.spec.ram,.6,1.6))
 show_dents(g,ride)
 v.dent(g,at*local,fast*.8)

func armor(ride:Ride) -> bool: return found(ride.kind) and spec_of(ride.kind).has("pivot")

func crush(g,ride:Ride):
 if not ride.dead: wreck(g,ride)
 release(g,ride)
 ride.crushed=true
 ride.node.scale*=Vector3(1.06,.42,1.04)

# ---- Every step ----

func advance(g,dt:float):
 for man in runners.duplicate(): flee(g,man,dt)
 tick-=dt
 var sweep=tick<=0.
 if sweep:
  tick=1.5
  tidy(g)
 # Most of them only stand there. They take turns, a sixth of them in each step.
 beat=(beat+1)%6
 var all=rides.duplicate()
 for i in all.size():
  var ride=all[i]
  var span=dt
  if not ride.alight and not ride.dead and ride.glide==Vector3.ZERO and not (ride.hull<60. and ride.age<40.) and not (ride.near and wet(ride)):
   if i%6!=beat: continue
   ride.age+=dt*5.
  elif ride.far:
   if i%3!=beat%3: continue
   span*=3.
  var gap:float=ride.node.position.distance_squared_to(g.cam.position)
  var close=gap<32000.
  ride.near=close
  # Boats some way off rock in every third step.
  ride.far=gap>4900. and ride.glide==Vector3.ZERO
  ride.age+=span
  if wet(ride):
   if ride.dead: drown(g,ride,span)
   elif close or ride.glide!=Vector3.ZERO: rock(g,ride,span)
  elif ride.glide!=Vector3.ZERO: coast(g,ride,span)
  # A shot-up engine smokes for a while. A burning one does not last.
  if ride.alight and not ride.dead:
   ride.hull-=span*BURN
   if ride.hull<=0.:
    wreck(g,ride)
    continue
  if ride.hull<60. and not ride.dead and close and (ride.alight or ride.age<40.):
   ride.puff-=span
   if ride.puff<=0.: ride.puff=g.dents.fume(g,engine(ride),ride.hull,ride.alight)

func engine(ride:Ride) -> Vector3:
 var s=outline(ride)
 return ride.node.position-ride.node.global_basis.z.normalized()*s.long*(.34 if not wet(ride) else -.4)+Vector3.UP*(s.get("belt",.8)+.1)

func coast(g,ride:Ride,dt:float):
 ride.glide=ride.glide.move_toward(Vector3.ZERO,dt*3.2)
 var p=ride.node.position+ride.glide*dt
 var s=outline(ride)
 var ahead=p+ride.glide.normalized()*s.long*.5
 var y:float=g.walker.floor_at(g,p.x,p.z,ride.node.position.y)
 if absf(y-p.y)>.5 or y<-.3 or g.impacts.solids.push(ahead+Vector3.UP*.8,s.wide*.4,0.,.6)!=Vector3.ZERO: ride.glide=Vector3.ZERO
 else: ride.node.position=Vector3(p.x,lerpf(p.y,y,.2),p.z)
 if ride.glide==Vector3.ZERO: hold(g,ride)

func rock(g,ride:Ride,dt:float):
 if ride.glide!=Vector3.ZERO:
  ride.glide=ride.glide.move_toward(Vector3.ZERO,dt*1.1)
  var p=ride.node.position+ride.glide*dt
  if g.rover.sea.barred(g,p+ride.glide.normalized()*2.8): ride.glide=Vector3.ZERO
  else: ride.node.position=p
  if ride.glide==Vector3.ZERO: hold(g,ride)
 var size=ride.node.scale.x
 var yaw=heading(ride.node)
 var f=Vector3.FORWARD.rotated(Vector3.UP,yaw)
 var pose:Array=Swell.ride(g,ride.node.position,f,2.,.8)
 var t:float=g.atmosphere.elapsed+ride.bob
 ride.node.position.y=pose[0]
 ride.node.basis=(Basis(Vector3.UP,yaw)*Basis.from_euler(Vector3(pose[1]*.8+sin(t*.9)*.012,0.,pose[2]*.7+sin(t*1.3)*.03))).scaled(Vector3.ONE*size)

func drown(g,ride:Ride,dt:float):
 ride.node.position.y-=dt*.34
 ride.node.rotation.x=move_toward(ride.node.rotation.x,.5,dt*.12)
 if ride.age>6.: scrap(g,ride)

# Keeps the count down. Parked cars and moored boats turn up at home again.
func tidy(g):
 var left=rides.filter(func(ride): return ride.loose)
 left.sort_custom(func(a,b): return a.node.position.distance_squared_to(g.player.position)>b.node.position.distance_squared_to(g.player.position))
 for ride in left.slice(0,maxi(0,left.size()-MOST)):
  if ride.node.position.distance_to(g.player.position)>AWAY and not g.cam.is_position_in_frustum(ride.node.position): scrap(g,ride)
 for empty in homes.duplicate():
  var at:Vector3=empty[1].origin
  if at.distance_to(g.player.position)<460. or g.rover.placed and at.distance_to(g.rover.base)<30. or rides.any(func(ride): return ride.node.position.distance_to(at)<9.): continue
  homes.erase(empty)
  var ride=Ride.new()
  ride.kind=empty[0]
  ride.loose=false
  ride.home=empty[1]
  ride.node=model(g,ride.kind,rides.size()*5+3)
  ride.node.transform=ride.home
  if family(ride.kind)!="skiff": ride.node.set_instance_shader_parameter("motion",Vector4(random.randf()*2.,random.randf_range(-.25,.25),outline(ride).track,0.))
  rides.append(ride)
  hold(g,ride)

func flee(g,man:Runner,dt:float):
 man.left-=dt
 if man.left<=0. or man.p.distance_to(g.player.position)>150.:
  man.node.queue_free()
  runners.erase(man)
  return
 var q=man.p+man.way*dt*4.8
 q+=g.impacts.solids.push(q+Vector3.UP*.56,.3,0.,.9).slide(Vector3.UP)
 var y:float=g.walker.floor_at(g,q.x,q.z,man.p.y+.2)
 if y<-.2 or absf(y-man.p.y)>1.: man.way=man.way.rotated(Vector3.UP,dt*5.)
 else: man.p=Vector3(q.x,y,q.z)
 man.steps=fposmod(man.steps+4.8*dt*TAU/Cast.carry(Cast.card(man.node),2.,4.8),TAU)
 man.node.position=man.p
 man.node.rotation.y=atan2(-man.way.x,-man.way.z)
 Cast.step(man.node,man.steps,2.,0.,0.)

# After the player has started over.
func reset():
 for man in runners: man.node.queue_free()
 runners.clear()

# ---- Display ----

# The name of the closest one, for a pilot on foot.
func draw(g):
 var pick=offer(g,SEE)
 if pick.is_empty() or g.rover.placed and not g.rover.wrecked and g.rover.gap(g.walker.feet)<pick.gap: return
 var s:Dictionary=outline(pick.thing) if pick.what=="ride" else (SHAPES.skiff if pick.what=="boat" else shape_of(pick.kind))
 var p:Vector3=pick.p+Vector3.UP*(s.get("tall",s.get("roof",1.5))+.75)
 if g.cam.is_position_behind(p): return
 var at:Vector2=g.cam.unproject_position(p)
 at.y=maxf(at.y,216.)     # Below the line for messages.
 if not Rect2(60.,120.,g.hud.size.x-120.,g.hud.size.y-200.).has_point(at): return
 var words=title(g,pick.kind).to_upper()
 var wide:float=ThemeDB.fallback_font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+26.
 g.hud.draw_rect(Rect2(at-Vector2(wide*.5,19.),Vector2(wide,27.)),Color(.018,.055,.074,.72))
 g.hud.draw_rect(Rect2(at-Vector2(wide*.5,19.),Vector2(3.,27.)),g.GOLD)
 g.label(at,words,16,Color.WHITE,true)
 if pick.what=="ride" and pick.thing.hull<99.5:
  g.hud.draw_rect(Rect2(at+Vector2(-wide*.5,9.),Vector2(wide,4.)),Color("45585b"))
  g.hud.draw_rect(Rect2(at+Vector2(-wide*.5,9.),Vector2(wide*pick.thing.hull*.01,4.)),g.RED if pick.thing.hull<30. else g.GOLD)

# Small gold squares around the pilot on the radar.
func radar(g,middle:Vector2):
 var shown=0
 for ride in rides:
  if ride.dead: continue
  var d=Vector2(ride.node.position.x-g.player.position.x,ride.node.position.z-g.player.position.z)*1.65
  if d.length()>64.: continue
  var hue=Color(g.GOLD,.85)
  if wet(ride): g.hud.draw_circle(middle+d,3.,hue)
  else: g.hud.draw_rect(Rect2(middle+d-Vector2(2.6,2.6),Vector2(5.2,5.2)),hue)
  shown+=1
  if shown>14: return
