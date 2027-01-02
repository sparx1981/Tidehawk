extends Node3D
# Small places along the road and deep in the forest: a food stall, a shrine, a family yard, a hut in a clearing.
# The wet side of the island builds like rural Bali, the dry side like rural Mexico.
# tools/hamlets/find.gd picks the spots and writes hamlet_sites.gd. Trees keep away, see flora/island_forest.gd.
const Roadside=preload("res://roadside.gd")
const Sites=preload("res://hamlet_sites.gd")
# Size of each kind, half along the road and half across, and how far its middle lies from the edge of the road.
const SIZES={
 "kampung":[Vector2(16.,11.5),14.5],"warung":[Vector2(9.,5.5),7.],"shrine":[Vector2(4.5,3.5),5.],"hut":[Vector2(8.,7.),0.],
 "pueblo":[Vector2(16.5,11.5),14.5],"taqueria":[Vector2(11.,5.5),7.],"rancho":[Vector2(10.5,8.),11.],"stand":[Vector2(6.,3.8),5.]}
const FOLK={"kampung":4,"warung":2,"shrine":1,"hut":1,"pueblo":4,"taqueria":3,"rancho":2,"stand":1}
const LAMP=Color("ffc98a")

class Place:
 var kind=""
 var center:Vector3
 var frame:Transform3D
 var lights=[]
 var gap=INF

static var idle=false       # For find.gd: nothing stands yet.
var places:Array[Place]=[]
var turn=0.
var here:Place

func build(g):
 if idle: return
 for i in Sites.LIST.size():
  var s:Array=Sites.LIST[i]
  here=Place.new()
  here.kind=s[0]
  here.center=Vector3(s[1],g.height(s[1],s[2]),s[2])
  turn=s[3]
  here.frame=Transform3D(Basis(Vector3.UP,turn),Vector3(s[1],0.,s[2]))
  places.append(here)
  call(here.kind,g,int(s[4]))
  g.townsfolk.hamlet(here.center,here.frame,SIZES[here.kind][0],FOLK[here.kind])
 here=null

# x runs along the road and z towards it.
func spot(g,x:float,z:float) -> Vector3:
 var p=here.frame*Vector3(x,0.,z)
 return Vector3(p.x,g.height(p.x,p.z),p.z)

func put(g,model:String,x:float,z:float,yaw=0.,raised=0.,room=0.):
 var p=spot(g,x,z)
 # Floors lie on the highest ground under them, and the base reaches down to the lowest.
 if raised>0.: for s in [Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,-1)]: p.y=maxf(p.y,spot(g,x+s.x*raised,z+s.y*raised).y-.06)
 var node=Roadside.piece(self,model,p-Vector3.UP*.03,turn+yaw,300. if raised<1. else 420.)
 var size:Vector3=node.mesh.get_aabb().size
 if size.x>1.2: g.contact.stamp(p,Vector2(size.x,size.z)*.42,.8,.42)
 if room>0.: clear(g,[[x,z]],room)
 else:
  # A narrow strip along walls, washing lines and the like. Grass may touch them, and trees may not.
  var strip=[]
  var long=size.x>size.z
  var n=maxi(1,ceili(maxf(size.x,size.z)/1.6))
  for i in n+1:
   var step=(float(i)/n-.5)*maxf(size.x,size.z)
   var q=Vector3(x,0.,z)+Vector3(step if long else 0.,0.,0. if long else step).rotated(Vector3.UP,yaw)
   strip.append([q.x,q.z])
  clear(g,strip,.45)
 return node

# Bare, trodden earth. Trees and grass keep out.
func clear(g,marks:Array,wide:float):
 var points=[]
 for m in marks: points.append(Vector2((here.frame*Vector3(m[0],0.,m[1])).x,(here.frame*Vector3(m[0],0.,m[1])).z))
 g.meadow.reserve(points,wide)

func path(g,a:Vector2,b:Vector2,wide=1.5):
 var marks=[]
 var n=maxi(1,ceili(a.distance_to(b)/1.7))
 for i in n+1:
  var p=a.lerp(b,float(i)/n)
  marks.append([p.x,p.y])
 clear(g,marks,wide)

func lamp(g,x:float,z:float,up=2.6): here.lights.append(spot(g,x,z)+Vector3.UP*up)

func car(g,x:float,z:float,yaw=0.,kind=""):
 if kind=="": kind=["pickup","bluetruck","farmtruck"][places.size()%3]
 var p=here.frame*Vector3(x,0.,z)
 var way=here.frame.basis*Vector3.RIGHT.rotated(Vector3.UP,yaw)
 g.roads.parking.leave(g,g.roads,kind,Vector2(p.x,p.z),Vector2(way.x,way.z))

# The edge of the road, seen from the middle of this place.
func edge() -> float: return SIZES[here.kind][1]

# ---- Bamboo, thatch and carved stone ----

func kampung(g,n:int):
 var s=-1. if n%2 else 1.
 put(g,"joglo",-7.5*s,-6.,.12*s,3.6,7.)
 put(g,"bale_hut",3.5*s,-8.,0.,1.8,4.2)
 put(g,"rice_barn",9.4*s,-7.6,-.2*s,1.5,3.6)
 put(g,"shrine",13.6*s,-9.,0.,0.,2.4)
 put(g,"split_gate",0.,9.4,0.,1.5,2.6)
 for x in [-14.2,-10.1,-6.,6.,10.1,14.2]: put(g,"yard_wall",x,9.4)
 put(g,"penjor",-2.9,10.6,PI*.5)
 put(g,"penjor",2.9,10.6,-PI*.5)
 put(g,"garden",11.*s,1.4,PI*.5,0.,3.)
 put(g,"clothesline",-1.6*s,-3.2,.3*s)
 put(g,"coop",13.6*s,5.4,-.4*s)
 put(g,"woodpile",6.6*s,-5.,1.4)
 if n%3==0: put(g,"well",4.*s,1.8,.3)
 if n%3==1: put(g,"bale_hut",-12.4*s,3.,PI*.5*s,1.8,4.2)
 path(g,Vector2(0.,-4.),Vector2(0.,edge()+1.),2.1)
 path(g,Vector2(-9.*s,-.5),Vector2(9.*s,-3.),2.2)
 lamp(g,-7.5*s,-.6)
 lamp(g,3.5*s,-5.)

func warung(g,n:int):
 var s=-1. if n%2 else 1.
 put(g,"warung",-3.*s,-1.6,0.,2.,4.)
 put(g,"bale_hut",4.6*s,-1.8,-.15*s,1.8,3.8)
 put(g,"fruit_stand",-7.2*s,.8,.25*s,0.,2.6)
 if n%3: put(g,"penjor",1.*s,3.4,0.)
 put(g,"woodpile",-5.8*s,-4.2,.1)
 path(g,Vector2(-7.,3.),Vector2(7.,3.),2.3)
 path(g,Vector2(0.,3.),Vector2(0.,edge()),2.3)
 if n%2==0: car(g,6.4*s,3.7)
 lamp(g,-3.*s,1.6)

func shrine(g,n:int):
 put(g,"shrine",0.,-1.,0.,0.,2.4)
 put(g,"penjor",-2.5,.6,PI*.5)
 put(g,"penjor",2.5,.6,-PI*.5)
 if n%2: put(g,"yard_wall",0.,-2.9)
 path(g,Vector2(0.,0.),Vector2(0.,edge()),1.3)
 lamp(g,0.,.6,1.6)

func hut(g,n:int):
 var s=-1. if n%2 else 1.
 put(g,"bale_hut",0.,-1.5,.1*s,1.8,4.4)
 put(g,"rice_barn" if n%3==0 else "coop",5.2*s,-2.8,-.4*s,1. if n%3==0 else 0.,2.6)
 put(g,"garden",-5.4*s,1.6,PI*.5+.2,0.,3.)
 put(g,"woodpile",3.2*s,-4.6,.3)
 put(g,"clothesline",3.6*s,2.6,.5*s)
 path(g,Vector2(0.,1.),Vector2(0.,6.5),2.)
 path(g,Vector2(-5.,0.),Vector2(5.,0.),2.2)
 lamp(g,0.,1.4)

# ---- Painted plaster, tiles and bunting ----

func pueblo(g,n:int):
 var s=-1. if n%2 else 1.
 var homes=["casita","casita_blue","casita_rose"]
 put(g,homes[n%3],-9.6*s,-5.6,.28*s,3.1,6.2)
 put(g,homes[(n+1)%3],0.,-8.,0.,3.1,6.2)
 put(g,homes[(n+2)%3] if n%2 else "tiendita",9.8*s,-5.2,-.32*s,3.1,6.2)
 put(g,"palapa",-3.4*s,1.2,0.,0.,3.)
 put(g,"banner_line",2.6*s,3.6,.1)
 put(g,"well",3.8*s,-1.,.4,0.,2.4)
 put(g,"water_tank",14.4*s,-8.4,0.,0.,1.8)
 put(g,"clothesline",5.*s,-9.6,.4*s)
 put(g,"coop",-14.6*s,-.8,.7*s,0.,1.8)
 put(g,"garden",12.8*s,4.6,0.,0.,3.)
 if n%2: put(g,"fruit_stand",-9.*s,8.2,.1,0.,2.8)
 path(g,Vector2(0.,-3.),Vector2(0.,edge()+1.),2.6)
 path(g,Vector2(-9.*s,-1.),Vector2(9.*s,-1.),2.6)
 car(g,-7.6*s,4.2,.5*s)
 lamp(g,-9.*s,-1.8)
 lamp(g,0.,-4.)

func taqueria(g,n:int):
 var s=-1. if n%2 else 1.
 put(g,"taqueria",-3.*s,-1.6,0.,2.,4.)
 put(g,"palapa",2.6*s,-.6,0.,0.,2.8)
 if n%2: put(g,"palapa",7.*s,-1.8,0.,0.,2.8)
 put(g,"banner_line",3.4*s,2.6)
 put(g,"water_tank",-7.4*s,-3.6,0.,0.,1.6)
 path(g,Vector2(-9.,3.2),Vector2(9.,3.2),2.4)
 path(g,Vector2(0.,3.),Vector2(0.,edge()),2.6)
 car(g,-7.8*s,2.4,.2*s)
 lamp(g,-3.*s,1.6)

func rancho(g,n:int):
 var s=-1. if n%2 else 1.
 put(g,["casita_rose","casita","casita_blue"][n%3],-1.6*s,-3.2,.16*s,3.1,6.2)
 put(g,"water_tank",5.2*s,-5.6,0.,0.,1.8)
 put(g,"coop",7.8*s,-1.4,-.5*s,0.,1.8)
 put(g,"clothesline",5.4*s,-2.4,.2*s)
 put(g,"garden",-7.6*s,3.2,.1,0.,3.)
 put(g,"woodpile",-6.6*s,-4.6,1.5)
 path(g,Vector2(0.,1.),Vector2(0.,edge()),2.1)
 car(g,4.6*s,3.,.9*s)
 lamp(g,-1.6*s,.8)

func stand(g,n:int):
 var s=-1. if n%2 else 1.
 put(g,"fruit_stand",-1.6*s,-.6,0.,0.,2.8)
 if n%2: put(g,"palapa",2.6*s,-1.4,0.,0.,2.6)
 path(g,Vector2(-4.,1.6),Vector2(4.,1.6),2.2)
 path(g,Vector2(0.,1.),Vector2(0.,edge()),2.2)
 car(g,3.4*s,1.8)

# ---- Every frame ----

# Somebody leaves a lamp burning until late.
func glows(g) -> Array:
 var spots=[]
 if g.sky.hour>1. and g.sky.hour<17.: return spots
 var here_now:Vector3=g.player.position
 for p in places: if p.center.distance_squared_to(here_now)<28900.: spots.append_array(p.lights)
 return spots
