extends SceneTree

func _initialize():
 call_deferred("run")

func tap(game,position:Vector2):
 var event=InputEventScreenTouch.new()
 event.pressed=true
 event.position=position
 game._input(event)

func run():
 var scene=ProjectSettings.get_setting("application/run/main_scene")
 assert(scene=="res://startup.tscn")
 var boot=load(scene).instantiate()
 root.add_child(boot)
 var output=OS.get_cmdline_user_args()
 var previous=0.
 var captured=false
 # The notice comes up over black, holds loading only while it fades in, and a tap skips it.
 assert(boot.FICTION=="This game is a work of fiction. Any resemblance to actual persons, living or dead, places, organizations, or events is purely coincidental.")
 assert(boot.notice<boot.LASTS and boot.LASTS>=2. and boot.LASTS<=4. and boot.reading() and boot.progress<.1)
 var waited=0
 while boot.notice<(1.4 if not output.is_empty() else boot.FADE+.2) and waited<600:
  await process_frame
  waited+=1
 assert(waited<600 and not boot.reading())
 if not output.is_empty():
  await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_jpg(output[0]+"-notice.jpg",.95)==OK)
 var tapped=InputEventScreenTouch.new()
 tapped.pressed=true
 boot._input(tapped)
 assert(boot.notice==boot.LASTS)
 while is_instance_valid(boot.panel):
  await process_frame
  assert(boot.progress>=previous and not boot.failed)
  previous=boot.progress
  if not output.is_empty() and not captured and boot.progress>=.24 and boot.progress<1.:
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_jpg(output[0]+"-loading.jpg",.95)==OK)
   captured=true
 assert(boot.progress==1.)
 var game=boot.get_child(0)
 var preset=ConfigFile.new()
 assert(preset.load("res://export_presets.cfg")==OK)
 var build="BUILD %d"%preset.get_value("preset.0.options","version/code")
 assert(game.state=="TIDEHAWK" and game.release_label(0).ends_with(build),game.release_label(0))
 assert(ResourceLoader.exists(game.title_art.ART_PATH))
 if not output.is_empty():
  await RenderingServer.frame_post_draw
  assert(captured and root.get_texture().get_image().save_jpg(output[0]+"-title.jpg",.95)==OK)
 tap(game,Vector2(640,320))
 assert(game.state=="TIDEHAWK")
 tap(game,game.settings_button_rect().get_center())
 assert(game.preferences.opened)
 if not output.is_empty():
  game.preferences.select_tab(game.preferences.TABS.size()-1)
  for i in 3: await process_frame
  await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_jpg(output[0]+"-settings.jpg",.95)==OK)
 game.preferences.opened=false
 tap(game,game.hangar_button_rect().get_center())
 assert(game.hangar.opened)
 game.hangar.opened=false
 tap(game,game.changelog_button_rect().get_center())
 assert(game.changelog_open)
 game.changelog_open=false
 tap(game,game.title_button(0).get_center())
 assert(game.state=="")
 game.set_physics_process(false)
 game.engine.stop()
 boot.queue_free()
 await process_frame
 await process_frame
 print("PASS real startup, notice, monotonic progress, title art, version and touch controls")
 quit()
