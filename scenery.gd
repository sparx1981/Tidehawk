extends RefCounted

static func maps(mat, prefix, asset):
 var root="res://scans/"+asset+"_"
 mat.set_shader_parameter(prefix+"_color",load(root+"Diffuse.jpg"))
 mat.set_shader_parameter(prefix+"_normal",load(root+"nor_gl.jpg"))
 mat.set_shader_parameter(prefix+"_orm",load(root+"arm.jpg"))

static func pbr(asset):
 var root="res://scans/"+asset+"_"
 var m=StandardMaterial3D.new()
 m.albedo_texture=load(root+"Diffuse.jpg")
 m.normal_enabled=true
 m.normal_texture=load(root+"nor_gl.jpg")
 m.roughness_texture=load(root+"arm.jpg")
 m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
 m.ao_enabled=true
 m.ao_texture=m.roughness_texture
 return m

static func boulder(seed_value):
 var sphere=SphereMesh.new()
 sphere.radial_segments=13
 sphere.rings=7
 var arr=sphere.get_mesh_arrays()
 var n=FastNoiseLite.new()
 n.seed=seed_value
 n.frequency=2.4
 var v=arr[Mesh.ARRAY_VERTEX]
 for i in v.size():
  var p=v[i]
  p*=1.+n.get_noise_3dv(p)*.53
  p.y=min(p.y,.35+p.x*.19)
  p.x+=p.z*.23
  v[i]=p
 arr[Mesh.ARRAY_VERTEX]=v
 arr[Mesh.ARRAY_NORMAL]=null
 arr[Mesh.ARRAY_TANGENT]=null
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.create_from_arrays(arr)
 st.generate_normals()
 st.generate_tangents()
 return st.commit()

# Each palm crown is a single mesh. Individual leaflets lean down off the rachis.
static func crown():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 15:
  var outward=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
  var lateral=outward.cross(Vector3.UP)
  var length=randf_range(1.55,2.6)
  var lift=.4+i*.098
  var tint=Color.from_hsv(randf_range(.19,.26),.76,randf_range(.53,.93))
  for j in 20:
   var f=j/20.
   var u=f+.05
   var p=outward*f*length+Vector3.UP*(f*lift*1.6-f*f*1.9)
   var q=outward*u*length+Vector3.UP*(u*lift*1.6-u*u*1.9)
   var width=.06+sin(f*PI)*.32
   for side in [-1,1]:
    var tip=(lateral*side+outward*.62-Vector3.UP*.61)*width*randf_range(.8,1.18)
    var normal=Vector3.UP.lerp(lateral*side,.32).normalized()
    for pt in [p,q,q+tip*.89,p,q+tip*.89,p+tip]:
     st.set_normal(normal)
     st.set_color(tint)
     st.set_uv(Vector2(pt.x,pt.z))
     st.add_vertex(pt)
 return st.commit()

# Each station gives longitudinal position, half beam, half height and center elevation.
static func loft(parent,stations,mat):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in stations.size():
  var row=stations[j]
  for i in 33:
   var a=i*TAU/32.
   var x=sign(sin(a))*pow(abs(sin(a)),.82)
   var y=sign(cos(a))*pow(abs(cos(a)),.82)
   st.set_uv(Vector2(i/32.,row[0]*.25))
   st.add_vertex(Vector3(x*row[1],y*row[2]+row[3],row[0]))
   if i and j:
    var k=j*33+i
    for idx in [k-34,k-33,k,k-34,k,k-1]: st.add_index(idx)
 st.generate_normals()
 st.generate_tangents()
 var hull=MeshInstance3D.new()
 hull.mesh=st.commit()
 hull.material_override=mat
 parent.add_child(hull)
 return hull

static func batch_instances(parent:Node3D,mesh:Mesh,material:Material,transforms:Array[Transform3D]):
 if transforms.is_empty(): return
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.mesh=mesh
 batch.instance_count=transforms.size()
 for i in transforms.size():
  batch.set_instance_transform(i,transforms[i])
 var node=MultiMeshInstance3D.new()
 node.multimesh=batch
 node.material_override=material
 parent.add_child(node)
