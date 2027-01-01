extends Node3D
# Farm pickups and freight trucks left beside roads, in streets and on farms.
# The same models drive, so a parked one is simply a vehicle with no one in it.
const Motors=preload("res://motor_pool.gd")
const REST=520          # Road samples between lay-bys, about one kilometre.
const SEEK=44           # Samples to look along for level ground.
const LEAN=.34          # Most height difference between the corners.
const COATS=["pickup","bluetruck","farmtruck"]
const CLASS={"pickup":"pickup","bluetruck":"pickup","farmtruck":"pickup","freight":"freight"}

class Parked extends RefCounted:
 var node:MeshInstance3D
 var kind=""
 var pose:Transform3D
var fleet:Array[Parked]=[]
var random=RandomNumberGenerator.new()

func build(g,r):
 random.seed=7219
 var streets=0
 for course in r.courses.slice(0,r.courses.size()):
  var line:PackedVector2Array=course[0]
  var half:float=course[2]
  if half<2.5: continue
  if line.size()<40:
   # One at the kerb of every other town street.
   streets+=1
   if streets%2: search(g,r,line,half,int(line.size()*.45),line.size()-5,1)
   continue
  var at=random.randi_range(70,200)
  while at<line.size()-30:
   search(g,r,line,half,at,mini(at+SEEK,line.size()-20),3)
   at+=random.randi_range(REST*2/3,REST*4/3)

func search(g,r,line:PackedVector2Array,half:float,from:int,to:int,step:int):
 var first=1. if random.randf()<.5 else -1.
 for j in range(from,to,step):
  var dir=line[j].direction_to(line[j+1])
  for side in [first,-first]:
   var q=line[j]+dir.orthogonal()*(half*1.36+1.25)*side
   var way=dir*(1. if random.randf()<.5 else -1.)
   if level(g,r,q,way):
    leave(g,r,"freight" if random.randf()<.30 else COATS[random.randi()%COATS.size()],q,way)
    return

# Level, dry, open ground clear of every road.
func level(g,r,q:Vector2,dir:Vector2) -> bool:
 var low=INF
 var high=-INF
 for corner in [Vector2(2.7,1.),Vector2(2.7,-1.),Vector2(-2.7,1.),Vector2(-2.7,-1.),Vector2.ZERO]:
  var p:Vector2=q+dir*corner.x+dir.orthogonal()*corner.y
  var y=g.height(p.x,p.y)
  low=minf(low,y)
  high=maxf(high,y)
 if low<2.2 or high-low>LEAN or g.roof_at(q,4.).size.y>0. or r.deck(q)>0.: return false
 r.approach(q,2.,-999)
 for n in r.neighbours:
  if q.distance_to(Vector2(n.x,n.y))<n.z*1.36+1.05: return false
 for other in fleet:
  if Vector2(other.pose.origin.x,other.pose.origin.z).distance_to(q)<16.: return false
 return true

func leave(g,r,kind:String,q:Vector2,dir:Vector2) -> Parked:
 var size:Dictionary=Motors.SIZES[CLASS[kind]]
 var along=Vector3(dir.x,0.,dir.y)
 var across=along.cross(Vector3.UP)
 var ground=func(v:Vector3): return Vector3(v.x,g.height(v.x,v.z),v.z)
 var middle:Vector3=ground.call(Vector3(q.x,0.,q.y))
 # All four corners rest on the slope.
 var z:Vector3=ground.call(middle-along*size.axles[-1])-ground.call(middle-along*size.axles[0])
 var x:Vector3=ground.call(middle+across*size.track)-ground.call(middle-across*size.track)
 var up=z.cross(x).normalized()
 z=(z-up*z.dot(up)).normalized()
 var pose=Transform3D(Basis(up.cross(z).normalized(),up,z),middle)
 pose.origin.y=(ground.call(middle+across*size.track).y+ground.call(middle-across*size.track).y+middle.y)/3.
 var p=Parked.new()
 p.kind=kind
 p.pose=pose
 p.node=MeshInstance3D.new()
 var kit=g.hostiles.kit
 p.node.mesh=kit.mesh(kind)
 p.node.material_override=kit.steel
 p.node.visibility_range_end=430.
 p.node.lod_bias=kit.LESS
 add_child(p.node)
 p.node.transform=pose
 p.node.set_instance_shader_parameter("motion",Vector4(random.randf()*2.,random.randf_range(-.28,.28),size.get("front",size.track),0.))
 kit.settle(p.node,fleet.size()*5+3,.1,1.)
 var box=AABB(Vector3(-size.wide*.5,0.,-size.long*.5),Vector3(size.wide,size.tall,size.long))
 r.standing.append([box,pose])
 g.contact.stamp(pose.origin,Vector2(size.long,size.wide)*.47,.61,.77,false)
 g.meadow.reserve([q-dir*1.5,q,q+dir*1.5],1.6)
 fleet.append(p)
 return p
