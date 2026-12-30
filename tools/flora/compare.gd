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
 var bench=preload("res://grove_benchmark.gd").new()
 bench.begin(g)
 for i in 2:
  if i: bench.candidate(g)
  g.craft.visible=true
  await snap(bench,i,"flight")
  g.craft.visible=false
  if "--sweep" in OS.get_cmdline_user_args():
   bench.selected=5
   bench.select_tree(g,0)
   for d in [21,34,57,85]:
    bench.set_radius(g,d)
    await snap(bench,i,"zoom"+str(d))
   bench.tilt=1.18
   bench.set_radius(g,74.)
   await snap(bench,i,"overhead")
   continue
  for j in 6:
   bench.selected=j
   bench.select_tree(g,0)
   await snap(bench,i,str(j))
 quit()

func snap(bench,i,id):
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+str(i)+"-"+id+".png")
 print(i," ",id," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," flora ",bench.grove_triangles())
