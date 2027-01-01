extends SceneTree

# Draws every tree from 16 sides and 3 heights, for the pictures that stand in for far trees.
#   xvfb-run godot --path . -s tools/flora/portrait.gd -- FOLDER
# portraits.py then packs the results into flora/plants.
const Garden=preload("res://flora/garden.gd")
const SIDES=16
const HEIGHTS=[4.,26.,58.]
const PIXELS=408

func _initialize(): call_deferred("draw")

func draw():
 var folder=OS.get_cmdline_user_args()[0]
 var view=SubViewport.new()
 view.size=Vector2i(SIDES,HEIGHTS.size())*PIXELS
 view.transparent_bg=true
 view.own_world_3d=true
 view.msaa_3d=Viewport.MSAA_DISABLED
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var cam=Camera3D.new()
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=HEIGHTS.size()*2.
 cam.position.z=60.
 cam.far=120.
 cam.current=true
 view.add_child(cam)
 var code=FileAccess.get_file_as_string("res://flora/leafy.gdshader").replace("specular_disabled","unshaded")
 var frames=[]
 for s in Garden.TREES:
  var mesh=Garden.mesh(s,0)
  # The leaves left at the distance of the change, at their size there.
  var tier=Garden.mesh(s,2)
  var points=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  var box=mesh.get_aabb()
  var middle=Vector3(0.,box.get_center().y,0.)
  var reach=0.
  for p in points: reach=maxf(reach,p.distance_to(middle))
  reach*=1.06
  frames.append("Vector2(%.2f,%.2f)"%[reach,middle.y])
  var node=MultiMeshInstance3D.new()
  node.multimesh=MultiMesh.new()
  node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  node.multimesh.use_custom_data=true
  node.multimesh.mesh=tier
  node.multimesh.instance_count=SIDES*HEIGHTS.size()
  node.extra_cull_margin=50.
  for row in HEIGHTS.size():
   for i in SIDES:
    var around=TAU*i/SIDES
    var up=deg_to_rad(HEIGHTS[row])
    var toward=Vector3(cos(around)*cos(up),sin(up),sin(around)*cos(up))
    var right=Vector3.UP.cross(toward).normalized()
    var turn=Basis(right,toward.cross(right),toward).transposed()
    var at=Vector3((i-SIDES*.5+.5)*2.,(HEIGHTS.size()*.5-row-.5)*2.,0.)
    var j=row*SIDES+i
    node.multimesh.set_instance_transform(j,Transform3D(turn.scaled(Vector3.ONE/reach),at-turn*middle/reach))
    node.multimesh.set_instance_custom_data(j,Color(1.,1.,1.,0.))
  view.add_child(node)
  for step in [1,2,3]:
   var mat=ShaderMaterial.new()
   mat.shader=Shader.new()
   mat.shader.code="#define PRESS %d\n"%step+code
   mat.set_shader_parameter("leaf",load("res://flora/plants/%s_leaf.webp"%Garden.NAMES[s]))
   mat.set_shader_parameter("bark",load("res://flora/plants/%s_bark.webp"%Garden.BARK[s]))
   mat.set_shader_parameter("bark_gain",Garden.BARK_GAIN[s])
   mat.set_shader_parameter("swell",Garden.SWELL[s])
   mat.set_shader_parameter("fixed_share",Garden.SHARES[2])
   node.material_override=mat
   for i in 3: await process_frame
   await RenderingServer.frame_post_draw
   view.get_texture().get_image().save_png("%s/%s_view%d.png"%[folder,Garden.NAMES[s],step])
  node.queue_free()
  print(Garden.NAMES[s]," ",frames[-1])
 print("const FRAMES=[",", ".join(frames),"]")
 print("DONE")
 quit()
