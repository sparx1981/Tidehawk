extends Node3D

const District=preload("res://citadel_district.gd")
const BLOCK=256.
var routes=[]
var streets=0 # Roads before the short drives to the helipads.
var towns=[]
var lots=[]
var blocks={}
var density:PackedByteArray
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
 density=FileAccess.get_file_as_bytes("res://forest.u8")

func build(height_at:Callable,part:Callable,facade:ShaderMaterial,cargo:Material):
 for i in lots.size():
  var lot=lots[i]
  var town=towns[int(lot[0])]
  var middle=Vector2(lot[1],lot[2])
  var size=Vector2(lot[3],lot[4])
  var style=(i+int(lot[0]))%4
  var roof:Vector3=town.build_block(middle-town.center,size,lot[5],District.COLORS[style],height_at,part,facade)
  if style==0:
   part.call(town,roof+Vector3.UP*.48,Vector3(4.1,.96,3.),"66685c")
   town.buildings[-1].size.y+=.96
  elif style==1:
   part.call(town,roof+Vector3.UP*.18,Vector3(size.x*.67,.36,size.y*.65),"344753")
   town.buildings[-1].size.y+=.36
  elif style==2:
   part.call(town,roof+Vector3(size.x*.5+.24,1.7-lot[5],0),Vector3(.16,3.4,5.),"454b48")
  else:
   part.call(town,roof+Vector3.UP*1.1,Vector3(2.4,2.2,2.4),"858978",2)
   town.buildings[-1].size.y+=2.2
  if size.x>=15.:
   var crate=Vector3(middle.x,height_at.call(middle.x,middle.y)+1.25,middle.y)
   # The service container sits on the side facing away from the cross street.
   crate.x+=signf(middle.x-town.center.x)*(size.x*.5+1.8)
   if town.buildings[-1].end.x<crate.x and crate.x>town.center.x+42.:
    part.call(town,crate,Vector3(2.4,2.5,6.),"87422d").material_override=cargo
    town.buildings.append(AABB(crate-Vector3(1.2,1.25,3.),Vector3(2.4,2.5,6.)))

func roof_at(point:Vector2,margin:float=0.) -> AABB:
 var town=blocks.get(Vector2i((point/BLOCK).floor()))
 return town.roof_at(point,margin) if town!=null else AABB()
