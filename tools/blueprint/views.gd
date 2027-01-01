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
  "gate":[Vector2(-64,-108),10.,0.],
  "gate_low":[Vector2(-43,-115),8.,1.4]}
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
 if "trial" in g:
  g.hud.visible=true
  g.hud.queue_redraw()
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg(args[0]+"approach.jpg",.98)
  root.disable_3d=true
  g.hud.visible=true
  g.atlas.open(g)
  g.trial.focus(g)
  g.atlas.settle()
  for page in ["map","hangar"]:
   if page=="hangar":
    g.craft.position=g.HOME+Vector3.UP*5.
    g.state="TIDEHAWK"
    g.world_zones.run_best_ms=12430
    g.hangar.opened=true
    g.hangar.show_item("high_ground")
   g.hud.queue_redraw()
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg(args[0]+page+".jpg",.98)
 print("Captures complete")
 quit()
