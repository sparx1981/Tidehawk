extends SceneTree

# Packs the plants of nursery.py into meshes and textures the game can load.
#   godot --headless --path . -s tools/flora/press.gd -- FOLDER
const Garden=preload("res://flora/garden.gd")

func _initialize():
 var from=OS.get_cmdline_user_args()[0]
 var total=0
 for s in Garden.NAMES.size():
  var name=Garden.NAMES[s]
  for tier in Garden.TIERS:
   var rows=FileAccess.get_file_as_bytes("%s/%s_%d.f32"%[from,name,tier]).to_float32_array()
   var st=SurfaceTool.new()
   st.begin(Mesh.PRIMITIVE_TRIANGLES)
   st.set_custom_format(0,SurfaceTool.CUSTOM_RGBA_HALF)
   # Godot draws clockwise faces.
   for t in rows.size()/48:
    for c in [0,2,1]:
     var k=(t*3+c)*16
     st.set_normal(Vector3(rows[k+3],rows[k+4],rows[k+5]).normalized())
     st.set_uv(Vector2(rows[k+6],rows[k+7]))
     st.set_color(Color(rows[k+8],rows[k+9],rows[k+10],rows[k+11]))
     st.set_custom(0,Color(rows[k+12],rows[k+13],rows[k+14],rows[k+15]))
     st.add_vertex(Vector3(rows[k],rows[k+1],rows[k+2]))
   st.index()
   var mesh=st.commit()
   mesh.resource_name="%s %d"%[name,tier]
   var path="res://flora/plants/%s_%d.res"%[name,tier]
   ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
   total+=FileAccess.get_file_as_bytes(path).size()
   if tier==0: print(name," corners ",mesh.surface_get_array_len(0)," triangles ",mesh.surface_get_array_index_len(0)/3," box ",mesh.get_aabb().size)
  for kind in ["leaf","bark"]:
   var image=Image.load_from_file("%s/%s_%s.png"%[from,name,kind]) if FileAccess.file_exists("%s/%s_%s.png"%[from,name,kind]) else null
   if image==null or kind=="bark" and (s>=Garden.BARK.size() or Garden.BARK[s]!=name): continue
   image.save_webp("res://flora/plants/%s_%s.webp"%[name,kind],true,.9)
   total+=FileAccess.get_file_as_bytes("res://flora/plants/%s_%s.webp"%[name,kind]).size()
 print("PASS ",Garden.NAMES.size()," plants, ",total/1024," KB")
 quit()
