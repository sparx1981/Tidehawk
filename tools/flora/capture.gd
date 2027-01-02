extends SceneTree

func _initialize():
 call_deferred("capture")

func capture():
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 root.add_child(g)
 g.set_process(false)
 g.hud.visible=false
 var bench=preload("res://tools/flora/grove_benchmark.gd").new()
 bench.begin(g)
 for i in 2:
  if i: bench.candidate(g)
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+str(i)+".png")
  print("PASS ",i," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," flora ",bench.grove_triangles())
 quit()
