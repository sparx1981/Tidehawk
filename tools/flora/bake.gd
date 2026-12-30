extends SceneTree

func _initialize():
 var importer=load("res://addons/treegen/runtime_import.gd").new()
 for id in 5:
  var file=FileAccess.open("/tmp/plant%d"%id,FileAccess.READ)
  var parts=[]
  for layer in 2:
   var n=file.get_32()
   var count=file.get_32()
   if n:
    parts.append(importer._mesh(file,n,count).surface_get_arrays(0))
  for tier in 3:
   var step=[10.,11.,1.8,.9,1.][id]/[18.,10.,6.][tier]
   var verts=PackedVector3Array()
   var normals=PackedVector3Array()
   var colors=PackedColorArray()
   var uv=PackedVector2Array()
   var indices=PackedInt32Array()
   for a in parts:
    var cells={}
    var remap=PackedInt32Array()
    var wind=a[Mesh.ARRAY_CUSTOM0]
    for i in a[0].size():
     var v=a[0][i]
     var key=Vector3i((v/step).floor())
     if not cells.has(key):
      cells[key]=verts.size()
      verts.append(v)
      normals.append(a[1][i])
      colors.append(a[3][i])
      uv.append(Vector2(wind[4*i],wind[4*i+1])/255.)
     remap.append(cells[key])
    var faces={}
    var src=a[Mesh.ARRAY_INDEX]
    for j in range(0,src.size(),3):
     var p=remap[src[j]]
     var q=remap[src[j+1]]
     var r=remap[src[j+2]]
     if p==q or q==r or r==p: continue
     var key=Vector3i(mini(p,mini(q,r)),maxi(p,maxi(q,r)),p+q+r)
     if faces.has(key): continue
     faces[key]=true
     indices.append(p)
     indices.append(q)
     indices.append(r)
   var arrays=[]
   arrays.resize(Mesh.ARRAY_MAX)
   arrays[0]=verts
   arrays[1]=normals
   arrays[3]=colors
   arrays[4]=uv
   arrays[Mesh.ARRAY_INDEX]=indices
   var mesh=ArrayMesh.new()
   mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
   print(id," ",tier," ",indices.size()/3," ",mesh.get_aabb())
   var error=ResourceSaver.save(mesh,OS.get_cmdline_user_args()[0]+"/plant%d_%d.res"%[id,tier],ResourceSaver.FLAG_COMPRESS)
   assert(error==OK)
 quit()
