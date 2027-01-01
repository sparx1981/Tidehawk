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
 g.camera_mode=g.CameraMode.TACTICAL
 g.craft.rotation=Vector3.ZERO
 var args=OS.get_cmdline_user_args()
 for trial in ["hover","cruise","low"]:
  g.craft.position=g.HOME+Vector3.UP*(5. if trial=="low" else (74. if trial=="cruise" else 65.))
  g.speed=Vector3.FORWARD*64. if trial=="cruise" else Vector3.ZERO
  g.altitude_trim=0. if trial=="low" else 60.
  g.craft.reset_physics_interpolation()
  g.update_view(0.)
  var size=root.get_visible_rect().size
  var span=g.sea_material.get_shader_parameter("outer_span")
  var depth=g.cam.far
  var mirror=g.reflected.far
  var clipped=false
  for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE,Vector2(.5,0.)]:
   var ray=g.cam.project_ray_normal(uv*size)
   var point=g.cam.position+ray*((g.cam.position.y+1.)/-ray.y)
   var d=-g.cam.to_local(point).z
   var edge=(point-g.sea.position).abs()
   if d>140.: clipped=true
   assert(d<depth and d<mirror)
   assert(maxf(edge.x,edge.z)<span+26.)
  assert(clipped==(trial!="low"))
  if trial=="low": assert(depth==140. and mirror==140. and span==110.)
  print("PASS ",trial," depth ",depth," half width ",span+26.)
  if args.is_empty(): continue
  for i in 2:
   g.cam.far=depth if i else 140.
   g.reflected.far=mirror if i else 140.
   g.sea_material.set_shader_parameter("outer_span",span if i else 110.)
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(args[0]+trial+str(i)+".png")
   print(trial,i," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
 # Test a wide display and a descent from above the highlands.
 g.craft.position=Vector3(-3250.,480.,-2750.)
 g.speed=Vector3.RIGHT*64.
 g.update_camera(0.)
 assert(g.sea.custom_aabb.end.x>=g.sea_material.get_shader_parameter("outer_span")+26.)
 var reach=g.tactical_water_reach(g.cam.transform,g.sea.position,g.cam.fov,3.)
 var ray=-g.cam.basis.z+(g.cam.basis.y+g.cam.basis.x*3.)*tan(deg_to_rad(g.cam.fov*.5))
 var corner=g.cam.position-ray*(g.cam.position.y/ray.y)
 assert(absf(corner.x-g.sea.position.x)<reach.y and -g.cam.to_local(corner).z<reach.x)
 for mode in [g.CameraMode.CHASE,g.CameraMode.NOSE]:
  g.camera_mode=mode
  g.update_camera(0.)
  assert(g.cam.far==5800. and g.reflected.far==420. and g.sea_material.get_shader_parameter("outer_span")==820.)
  # The sea reaches the horizon.
  assert(g.sea_material.get_shader_parameter("horizon_span")==5000. and g.sea.custom_aabb.end.x>=5800.)
 print("PASS highland bounds, ultrawide corner, chase and nose defaults")
 g.queue_free()
 await process_frame
 await process_frame
 quit()
