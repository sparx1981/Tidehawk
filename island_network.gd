extends Node3D

const District=preload("res://citadel_district.gd")
const BLOCK=256.
var routes=[]
var towns=[]
var lots=[]
var blocks={}
var density:PackedByteArray
var tree_mesh:ArrayMesh
var tree_material=ShaderMaterial.new()

func prepare():
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://network.json"))
 lots=data.lots
 for line in data.roads:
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
 tree_mesh=canopy()
 tree_material.shader=preload("res://flora/woodland.gdshader")
 tree_material.set_shader_parameter("whole",true)
 tree_material.set_shader_parameter("pigment",Color("39482b"))

# A tapered stem and three overlapping crowns share a single instanced mesh.
func canopy() -> ArrayMesh:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var stem=CylinderMesh.new()
 stem.radial_segments=5
 stem.top_radius=.021
 stem.bottom_radius=.047
 stem.height=1.08
 st.append_from(stem,0,Transform3D(Basis.IDENTITY,Vector3(0,-.28,0)))
 var crown=SphereMesh.new()
 crown.radial_segments=6
 crown.rings=3
 for i in 3:
  var offset=Vector3(.19,.11*i,0.).rotated(Vector3.UP,2.35*i)
  var size=Vector3(.68,.67,.58) if i<2 else Vector3(.63,.73,.64)
  st.append_from(crown,0,Transform3D(Basis.from_scale(size),offset))
 return st.commit()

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

func grove(parent:Node3D,world,start:Vector2i):
 var rng=RandomNumberGenerator.new()
 rng.seed=191+start.x+start.y*world.SIZE.x
 var trees=[]
 for row in range(start.y,mini(start.y+world.TILE,world.SIZE.y-1)):
  for col in range(start.x,mini(start.x+world.TILE,world.SIZE.x-1)):
   var count=roundi(density[row*world.SIZE.x+col]/43.)
   for i in count:
    var p=world.ORIGIN+(Vector2(col,row)+Vector2(rng.randf(),rng.randf()))*world.CELL
    var radius=rng.randf_range(2.,4.7)
    var trunk=Vector3(p.x,world.height_at(p)+radius*.96,p.y)
    trees.append(Transform3D(Basis.from_scale(Vector3(2.,1.55,2.)*radius).rotated(Vector3.UP,rng.randf()*TAU),trunk))
 if trees.is_empty(): return
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=true
 batch.mesh=tree_mesh
 batch.instance_count=trees.size()
 for i in trees.size():
  batch.set_instance_transform(i,trees[i])
  batch.set_instance_color(i,Color(.38,.46,.43).lerp(Color(1.,.98,.72),rng.randf()))
 var node=MultiMeshInstance3D.new()
 node.multimesh=batch
 node.material_override=tree_material
 node.visibility_range_end=1050.
 parent.add_child(node)
