extends Node3D

const District=preload("res://citadel_district.gd")
const BLOCK=256.
var routes=[]
var streets=0 # Roads before the short drives to the helipads.
var towns=[]
var lots=[]
var blocks={}
func prepare():
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://network.json"))
 lots=data.lots
 streets=data.roads.size()
 for line in data.roads+data.spurs:
  var route=[]
  for p in line: route.append(Vector2(p[0],p[1]))
  routes.append(route)
 for p in data.towns:
  var town=District.new()
  town.streets.free()
  town.center=Vector2(p[0],p[1])
  add_child(town)
  towns.append(town)
  # Lots and rotor margins fit within 80 m of the town centre.
  for dx in [-80.,80.]:
   for dz in [-80.,80.]:
    var key=Vector2i(((town.center+Vector2(dx,dz))/BLOCK).floor())
    blocks[key]=town

# How each landscape builds: kinds of house in order of preference, paint, and walls of houses and halls.
const Trim=District.Trim
const LOOKS={
 "dry":{"kinds":["shops","flats","shops","hall","house"],"paint":["c79a6c","b98058","d9c096","a8785a","cdb48c"],"walls":Trim.PLASTER,"sheds":["a7664a","9a9078"]},
 "valley":{"kinds":["house","shops","house","flats","house"],"paint":["d8b088","9cc0b6","cf9a86","dcc480","e0dacb","8db0c2"],"walls":Trim.PLASTER,"sheds":["7f9a8e","a7664a"]},
 "farm":{"kinds":["house","hall","shops","house","hall"],"paint":["e0dacb","d8c8a2","cba488","bccab2"],"walls":Trim.PLASTER,"sheds":["9c5b42","8b9a8c"]},
 "hills":{"kinds":["house","house","flats","shops","house"],"paint":["bdb5a2","c9bfa8","aba594"],"walls":Trim.STONE,"sheds":["8d9690","84705c"]},
 "city":{"kinds":["flats","shops","flats","shops","flats"],"paint":["c9c4b6","b3a890","c5a88c","a3aaa6","d4c8a8"],"walls":Trim.PLASTER,"sheds":["8f9a9c","a7664a"]},
 "shore":{"kinds":["shops","house","shops","house","flats"],"paint":["e2c6a0","a8cdc6","dba490","ece4d2","9dbdd0"],"walls":Trim.PLASTER,"sheds":["7f9a9e","a7664a"]}}
const TOWN_LOOKS=["dry","valley","farm","dry","dry","hills","hills","valley","city","city","farm","shore","valley","valley","hills","city"]

func build(height_at:Callable,part:Callable,cargo:Material):
 for i in lots.size():
  var lot=lots[i]
  var town=towns[int(lot[0])]
  var middle=Vector2(lot[1],lot[2])
  var size=Vector2(lot[3],lot[4])
  var look:Dictionary=LOOKS[TOWN_LOOKS[int(lot[0])]]
  var floors=clampi(roundi(lot[5]/3.05),2,4)
  var kind:String=look.kinds[(i*7+int(lot[0]))%look.kinds.size()]
  # Houses have two floors, flats at least three, and only low lots take a hall.
  if kind=="hall" and floors>2: kind="house"
  if kind=="flats" and floors<3: kind="shops"
  if kind=="house" and floors>2: kind="shops" if floors==3 else "flats"
  var turn=facing(middle,size)
  var w:float=size.x if turn%2==0 else size.y
  var d:float=size.y if turn%2==0 else size.x
  var letter="a" if turn%2 or i%2 else "b"
  var key="%s %.1f %.1f %d %s"%[kind,w,d,floors,letter] if kind!="hall" else "hall %.1f %.1f 4.4 a 2"%[w,d]
  var paint=Color(look.paint[(i*5+int(lot[0])*3)%look.paint.size()])
  var layer:int=look.walls
  if kind=="hall":
   paint=Color(look.sheds[i%2])
   layer=[Trim.IRON,Trim.BRICK,Trim.PLANKS][i%3]
  town.raise(key,middle-town.center,turn,paint,layer,height_at)
  if size.x>=15.:
   var crate=Vector3(middle.x,height_at.call(middle.x,middle.y)+1.25,middle.y)
   # The service container sits on the side facing away from the cross street.
   crate.x+=signf(middle.x-town.center.x)*(size.x*.5+1.8)
   if town.buildings[-1].end.x<crate.x and crate.x>town.center.x+42.:
    part.call(town,crate,Vector3(2.4,2.5,6.),"87422d").material_override=cargo
    town.add_solid(AABB(crate-Vector3(1.2,1.25,3.),Vector3(2.4,2.5,6.)))

# The side of a lot that lies nearest to a road.
func facing(middle:Vector2,size:Vector2) -> int:
 var best=0
 var nearest=INF
 for turn in 4:
  var way=Vector2(sin(turn*PI*.5),cos(turn*PI*.5)).round()
  var p=middle+way*(size*.5+Vector2.ONE*4.)
  for route in routes:
   for k in range(1,route.size()):
    var a:Vector2=route[k-1]
    var b:Vector2=route[k]
    if p.x<minf(a.x,b.x)-60. or p.x>maxf(a.x,b.x)+60. or p.y<minf(a.y,b.y)-60. or p.y>maxf(a.y,b.y)+60.: continue
    var gap=p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))+turn*.01
    if gap<nearest:
     nearest=gap
     best=turn
 return best

func roof_at(point:Vector2,margin:float=0.) -> AABB:
 var town=blocks.get(Vector2i((point/BLOCK).floor()))
 return town.roof_at(point,margin) if town!=null else AABB()
