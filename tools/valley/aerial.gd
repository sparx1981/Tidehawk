extends SceneTree

func _initialize():
 call_deferred("capture")

func capture():
 root.scaling_3d_scale=.65
 var game=load("res://main.tscn").instantiate()
 game.checkpoint_path=""
 game.camera_settings_path=""
 root.add_child(game)
 game.set_process(false)
 game.state=""
 game.stage=3
 game.sortie_complete=true
 game.world_zones.surveyed=game.WorldZones.PORT_SOVEREIGN-game.WorldZones.FIRST_SURVEY
 game.world_zones.cloudspire_links=game.WorldZones.CLOUDSPIRE_ONLINE
 game.world_zones.ironclad_supplied=true
 game.world_zones.mistfall_rescued=true
 game.set_physics_process(false)
 game.craft.position=Vector3(1324,120,-3230)
 game.craft.visible=false
 game.hud.visible=false
 game.full_world.refresh(game.craft.position,25)
 game.update_view(.016)
 game.cam.position=Vector3(1440,320,-2950)
 game.cam.fov=57.
 game.cam.far=1500.
 game.cam.look_at(Vector3(1324,70,-3230))
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
 quit()
