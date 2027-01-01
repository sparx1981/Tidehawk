extends SceneTree
# The pictures of rooms, and the street and roof height each wall needs to place its windows.
# godot --headless -s tools/rooms/check.gd

func _initialize(): call_deferred("run")

func run():
 var sheet=Image.new()
 sheet.load_png_from_buffer(FileAccess.get_file_as_bytes("res://materials/rooms.png"))
 assert(sheet.get_size()==Vector2i(2048,2048))
 var rooms=load("res://materials/rooms.png")
 assert(rooms is TextureLayered and rooms.get_layers()==16 and rooms.get_width()==512)
 var seen=[]
 var glowing=0
 for i in 16:
  var box=Rect2i(Vector2i(i%4,i/4)*512,Vector2i(512,512))
  var room=sheet.get_region(box)
  var small=room.duplicate()
  small.resize(8,8,Image.INTERPOLATE_LANCZOS)
  var mean=0.
  var glow=0.
  for y in 8:
   for x in 8:
    mean+=small.get_pixel(x,y).get_luminance()/64.
    glow+=small.get_pixel(x,y).a/64.
  assert(mean>.12 and mean<.85,"room %d is %.2f bright"%[i,mean])
  if glow>.002: glowing+=1
  for other in seen: assert(other!=small.get_data())
  seen.append(small.get_data())
 assert(glowing>=12,"lamps and screens in %d rooms"%glowing)
 print("PASS sixteen different rooms, with lamps or screens in %d"%glowing)
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 var blocks=0
 for node in root.find_children("*","MeshInstance3D",true,false):
  if node.mesh==null or node.mesh.get_surface_count()!=2 or node.get_surface_override_material_count()!=2: continue
  var skin=node.get_surface_override_material(0) as ShaderMaterial
  if skin==null or skin.shader==null or not skin.shader.resource_path.ends_with("facade.gdshader"): continue
  blocks+=1
  assert(skin.get_shader_parameter("rooms")==rooms)
  # Openings are counted in whole columns and storeys, in cells of a believable size.
  var data=node.mesh.surface_get_arrays(0)
  var high=0.
  for i in data[Mesh.ARRAY_VERTEX].size():
   var uv:Vector2=data[Mesh.ARRAY_TEX_UV][i]
   var cell:Vector2=data[Mesh.ARRAY_TEX_UV2][i]
   var v:Vector3=data[Mesh.ARRAY_VERTEX][i]
   assert(uv.is_equal_approx(uv.round()) and cell.x>1.6 and cell.x<4. and cell.y>2.8 and cell.y<9.,str(uv,cell))
   assert(absf(v.y-uv.y*cell.y)<.5,str(v,uv,cell))
   high=maxf(high,v.y)
  assert(high<=node.mesh.get_meta("top")+.01)
 assert(blocks>100,str(blocks))
 print("PASS windows on %d buildings line up with the street and stop below the roof"%blocks)
 g.queue_free()
 await process_frame
 quit()
