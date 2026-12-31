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
 for label in ["strip","cut","crossing","link","pass"]:
  var p={"strip":Vector2(-216,24),"cut":Vector2(-201,-3),"crossing":Vector2(-101,-110),"link":Vector2(-181,-176),"pass":Vector2(1145,-3330)}[label]
  g.camera_mode=g.CameraMode.CHASE if label=="strip" else g.CameraMode.TACTICAL
  var h=g.atmosphere.ground_at(p)+(14. if label=="strip" else 10.)
  g.craft.position=Vector3(p.x,h,p.y)
  g.craft.reset_physics_interpolation()
  g.full_world.refresh(g.craft.position,25)
  g.update_view(0.)
  g.aim_point=g.free_aim()
  g.vegetation(g.craft.position,1.,g.craft.position,25)
  g.populate_forest(10000)
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(args[0]+label+".png")
  print(label," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
 g.queue_free()
 await process_frame
 await process_frame
 quit()
