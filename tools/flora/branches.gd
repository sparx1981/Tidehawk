extends SceneTree

func _initialize():
 var reader=load("res://addons/treegen/runtime_import.gd").new()
 for id in 6:
  for tier in 2:
   var f=FileAccess.open("/tmp/bough%d%d"%[id,tier],FileAccess.READ)
   var src=reader._mesh(f,f.get_32(),f.get_32()).surface_get_arrays(0)
   src[Mesh.ARRAY_TANGENT]=null
   src[Mesh.ARRAY_CUSTOM0]=null
   var mesh=ArrayMesh.new()
   mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,src)
   var path=OS.get_cmdline_user_args()[0]+"/branch%d_%d.res"%[id,tier]
   var err=ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
   assert(err==OK)
 quit()
