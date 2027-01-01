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
  var skin=node.material_override as ShaderMaterial
  if skin==null or skin.shader==null or not skin.shader.resource_path.ends_with("citadel_facade.gdshader"): continue
  blocks+=1
  assert(skin.get_shader_parameter("rooms")==rooms)
  var span=node.get_instance_shader_parameter("storeys")
  var top=node.global_position.y+node.get_aabb().size.y*node.scale.y*.5
  assert(span is Vector2 and absf(span.y-top)<.01 and span.y-span.x>3. and span.y-span.x<40.)
 assert(blocks>100,str(blocks))
 print("PASS windows on %d buildings line up with the street and stop below the roof"%blocks)
 g.queue_free()
 await process_frame
 quit()
