extends MeshInstance3D

const APPROACH=Vector2(-96.,70.)
const EXTENT=Rect2(-98.,-90.,196.,180.)
const PLAZA=Rect2(-18.,-14.,36.,30.)
const CELL=2
const HALF_WIDTH=4.
const SIDEWALK_WIDTH=2.
const ALIGNMENTS=[
 Vector4(-96.,-80.,96.,-80.),Vector4(-96.,-38.,96.,-38.),
 Vector4(-96.,20.,96.,20.),Vector4(APPROACH.x,APPROACH.y,96.,70.),
 Vector4(-60.,-88.,-60.,88.),Vector4(60.,-88.,60.,88.),
 Vector4(0.,-88.,0.,-38.),Vector4(0.,20.,0.,88.)]
const CROSSINGS=[Rect2(-20.,16.,2.,8.),Rect2(18.,16.,2.,8.),
 Rect2(-8.,66.,2.,8.),Rect2(6.,66.,2.,8.)]

var roadways:Array[Rect2]=[]
var along_x:Array[bool]=[]
var plaza:Rect2

func build(center:Vector2,height_at:Callable):
 plaza=Rect2(center+PLAZA.position,PLAZA.size)
 for segment in ALIGNMENTS:
  var start=center+Vector2(segment.x,segment.y)
  var end=center+Vector2(segment.z,segment.w)
  var horizontal=start.y==end.y
  var side=Vector2(0.,HALF_WIDTH) if horizontal else Vector2(HALF_WIDTH,0.)
  roadways.append(Rect2(start-side,end-start+side*2.))
  along_x.append(horizontal)

 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for z in range(int(EXTENT.position.y),int(EXTENT.end.y),CELL):
  for x in range(int(EXTENT.position.x),int(EXTENT.end.x),CELL):
   var offset=Vector2(x,z)
   var midpoint=center+offset+Vector2.ONE*CELL*.5
   var lane=-1
   var junction=false
   var sidewalk=false
   for index in roadways.size():
    var street=roadways[index]
    if street.has_point(midpoint):
     junction=lane>=0
     lane=index
    elif street.grow(SIDEWALK_WIDTH).has_point(midpoint):
     sidewalk=true
   var square=plaza.has_point(midpoint)
   if lane<0 and not (sidewalk or square): continue
   var crossing=false
   if lane>=0 and not junction:
    for stripes in CROSSINGS:
     if stripes.has_point(midpoint-center): crossing=true
   var kind=0. if lane>=0 else (1. if square else .5)
   var paint=Color(kind,1. if junction else 0.,1. if crossing else 0.,1.)
   var near=center+offset
   var corners=[near,near+Vector2(CELL,0.),near+Vector2.ONE*CELL,near+Vector2(0.,CELL)]
   var vertices:Array[Vector3]=[]
   for corner:Vector2 in corners:
    vertices.append(Vector3(corner.x,height_at.call(corner.x,corner.y)+.14,corner.y))
   for index in [0,1,2,0,2,3]:
    var corner:Vector2=corners[index]
    var uv=corner-center
    if lane>=0:
     var axis=roadways[lane].get_center()
     uv=Vector2(corner.y-axis.y,corner.x-center.x) if along_x[lane] else Vector2(corner.x-axis.x,corner.y-center.y)
    surface.set_uv(uv)
    surface.set_color(paint)
    surface.add_vertex(vertices[index])
 surface.generate_normals()
 mesh=surface.commit()
 layers|=preload("res://road_history.gd").ROAD
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var asphalt=ShaderMaterial.new()
 asphalt.shader=preload("res://citadel_streets.gdshader")
 asphalt.set_shader_parameter("grain",preload("res://wear.png"))
 asphalt.set_shader_parameter("macro_map",preload("res://materials/road/Macro.png"))
 asphalt.set_shader_parameter("detail_map",preload("res://materials/road/Detail.png"))
 material_override=asphalt

func reserves(footprint:Rect2) -> bool:
 if plaza.grow(1.).intersects(footprint): return true
 for street in roadways:
  if street.grow(SIDEWALK_WIDTH).intersects(footprint): return true
 return false
