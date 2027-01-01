extends "res://citadel_district.gd"

const GRID=Vector2i(320,160)
const SIDE=161
const STEP=4.9875
const YARD=Vector2(1145,-3280)
const SPUR=[Vector2(1100,-3220),Vector2(1100,-3317),Vector2(1100.99,-3321.97),Vector2(1103.81,-3326.19),Vector2(1108.03,-3329.01),Vector2(1113,-3330),Vector2(1177,-3330),Vector2(1181.97,-3329.01),Vector2(1186.19,-3326.19),Vector2(1189.01,-3321.97),Vector2(1190,-3317),Vector2(1190,-3260)]
var field:Image
var origin:Vector2
var landscape:Node3D

func prepare(start:Vector2):
 origin=start
 center=YARD
 var data=FileAccess.get_file_as_bytes("res://pass.f32")
 field=Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RF,data)
 streets.free()

func add_landscape(ground:Material):
 landscape=preload("res://pass.glb").instantiate()
 add_child(landscape)
 landscape.position=Vector3(origin.x,0.,origin.y)
 var terrain:MeshInstance3D=landscape.find_children("*","MeshInstance3D")[0]
 terrain.material_override=ground
 terrain.create_trimesh_collision()

static func basalt(ground:Material) -> Material:
 var volcanic=ground.duplicate()
 volcanic.set_shader_parameter("rock_color",preload("res://materials/basalt/BaseColor.png"))
 volcanic.set_shader_parameter("rock_normal",preload("res://materials/basalt/Normal.png"))
 volcanic.set_shader_parameter("rock_orm",preload("res://materials/basalt/ORM.png"))
 # Match the surrounding outcrop albedo in linear colour space.
 volcanic.set_shader_parameter("rock_tint",Vector3(.305,.243,.19))
 return volcanic

func depot(height_at:Callable,part:Callable,facade:ShaderMaterial,cargo:Material):
 # Service sheds face the switchback. Keep the ravine and bridge landings open.
 var plots=[
  [-65,-27,19,35,10],[-65,14,20,29,7],[-65,42,19,18,9],
  [-24,-23,18,24,8],[4,-21,23,28,12],[27,-18,13,20,6],
  [-17,11,34,18,9],[64,-27,17,37,10],[83,24,16,17,7]]
 for i in plots.size():
  var p=plots[i]
  var size=Vector2(p[2],p[3])
  var roof=build_block(Vector2(p[0],p[1]),size,p[4],COLORS[i%4],height_at,part,facade)
  for j in 3:
   part.call(self,roof+Vector3(-3.+j*3.,.32,0),Vector3(1.6,.64,size.y*.58),"525f60")
  for j in 2:
   part.call(self,roof+Vector3(size.x*.5+.23,2.-p[4],j*6.-3.),Vector3(.3,4.,4.6),"414b49")
 for i in 6:
  var p=Vector2(1153.+i*4.,-3276.)
  part.call(self,Vector3(p.x,height_at.call(p.x,p.y)+1.3,p.y),Vector3(2.5,2.6,8.),"88462d").material_override=cargo
 # A level concrete deck bridges the cut. Both abutments extend to the sampled floor.
 part.call(self,Vector3(1145,34.45,-3330),Vector3(54,1.5,8.),"75736a")
 for side in [-1,1]:
  part.call(self,Vector3(1145,35.65,-3330+side*3.8),Vector3(54,.9,.36),"bdb59d")
  for x in [1145+side*10,1145+side*21]:
   var bottom:float=height_at.call(x,-3330.)-3.
   part.call(self,Vector3(x,(35.+bottom)*.5,-3330),Vector3(2.,35.-bottom,7.),"68675e")

func clearance(p:Vector2) -> float:
 if p.distance_squared_to(YARD)>120.*120.: return 0.
 if absf(p.x-1145.)<32. and absf(p.y+3330.)<9.: return 36.1
 if Rect2(1147,-3285,32,18).has_point(p): return 37.6
 return surface_y(p,ROTOR_MARGIN)+.64
