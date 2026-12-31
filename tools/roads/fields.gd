extends SceneTree

func _initialize():
 call_deferred("run")

func run():
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 g.state=""
 g.craft.rotation=Vector3.ZERO
 g.camera_heading=0.
 var args=OS.get_cmdline_user_args()
 # Same poses across releases. Each pair has an overhead and a low approach.
 var views={
  "tar":[Vector2(-426,-714),13.,0.],
  "tar_low":[Vector2(-443,-717),1.95,-1.43],
  "city":[Vector2(4320,-2994),10.,0.],
  "city_low":[Vector2(4306,-3000),1.75,-PI*.5],
  "dirt":[Vector2(-110,18),7.,0.],
  "dirt_low":[Vector2(-104,14),1.6,1.57],
  "marsh":[Vector2(-190,-83),7.,0.],
  "marsh_low":[Vector2(-181.7,-75),2.,.055],
  "cane":[Vector2(-65,-26),6.,0.]}
 for label in views:
  if args.size()>1 and not label in args: continue
  var v=views[label]
  var p=v[0]
  g.camera_mode=g.CameraMode.NOSE if label.ends_with("_low") else g.CameraMode.TACTICAL
  g.craft.rotation.y=v[2]
  var h=g.atmosphere.ground_at(p)+v[1]
  g.craft.position=Vector3(p.x,h,p.y)
  g.craft.reset_physics_interpolation()
  g.full_world.refresh(g.craft.position,25)
  g.update_view(0.)
  g.aim_point=g.free_aim()
  g.hud.visible=false
  print(label," pose ",g.cam.transform)
  g.vegetation(g.craft.position,1.,g.craft.position,25)
  g.populate_forest(10000)
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg(args[0]+label+".jpg",.98)
  print(label," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
 g.queue_free()
 await process_frame
 await process_frame
 quit()
