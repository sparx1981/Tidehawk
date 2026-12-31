extends SceneTree

# Matched site views. Run with a display and an output prefix after --.
# Add site ranks (4 to 15) to limit the set, "low" for the Chase camera, "hud"
# for the flight display, "fight" to advance eight seconds under fire and
# "empty" to hide the garrison for a matched cost comparison.
func _initialize():
 call_deferred("run")

func run():
 RenderingServer.render_loop_enabled=false
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 g.state=""
 g.stage=3
 g.sortie_complete=true
 var args=OS.get_cmdline_user_args()
 var low="low" in args
 var fight="fight" in args
 g.hud.visible=fight or "hud" in args
 var picked=[]
 for a in args:
  if a.is_valid_int(): picked.append(int(a))
 for rank in range(4,16):
  if not picked.is_empty() and rank not in picked: continue
  var center:Vector3=g.WorldZones.POSITIONS[rank]
  var p=Vector2(center.x,center.z+(9. if low else 0.))
  g.camera_mode=g.CameraMode.CHASE if low else g.CameraMode.TACTICAL
  g.craft.rotation=Vector3.ZERO
  g.camera_heading=0.
  g.speed=Vector3.ZERO
  g.craft.position=Vector3(p.x,maxf(5.,g.flight_surface(p)+3.8),p.y)
  g.craft.reset_physics_interpolation()
  g.full_world.refresh(g.craft.position,25)
  for i in (480 if fight else 40):
   g.weapons.update_particles(1./60.)
   g.hostiles.advance(g,1./60.)
   g.hp=100.
   g.hit=maxf(0.,g.hit-1./60.)
  if "empty" in args: g.hostiles.hide()
  g.update_view(0.)
  g.aim_point=g.free_aim()
  g.vegetation(g.craft.position,1.,g.craft.position,25)
  g.populate_forest(10000)
  RenderingServer.render_loop_enabled=true
  for i in 3: await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg(args[0]+"%02d%s.jpg"%[rank,"_low" if low else ""],.9)
  print("%02d %s calls %d prim %d"%[rank,g.WorldZones.NAMES[rank],
   RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
   RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
  RenderingServer.render_loop_enabled=false
 RenderingServer.render_loop_enabled=true
 print("DONE")
 quit()
