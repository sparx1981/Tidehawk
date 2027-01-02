extends SceneTree

func _initialize():
 call_deferred("run")

func tap(game,position:Vector2):
 var event=InputEventScreenTouch.new()
 event.pressed=true
 event.position=position
 game._input(event)

# The blades really turn: four round one hub, square to each other, and all of them keep some width.
func rotors(game):
 var art=game.title_art
 assert(ResourceLoader.exists(art.SHEET_PATH) and art.sheet.get_size()==art.SHEET)
 for a in 24:
  var at=a*TAU/24.
  var one:Vector2=art.disc(at,1.)-art.HUB
  var other:Vector2=art.disc(at+PI,1.)-art.HUB
  assert(one.normalized().dot(other.normalized())<-.99 and one.length()>40. and one.length()<430.)
  assert(art.normal(one).y<=0. and absf(art.normal(one).dot(one))<.01)

func key(game,code:int):
 var event=InputEventKey.new()
 event.pressed=true
 event.keycode=code
 game._input(event)

# A fresh game starts. One that was left for the title can be resumed, or traded for a new one.
func menu(game):
 var saves=game.saves
 var folder="user://title-check-%d/"%OS.get_process_id()
 DirAccess.make_dir_recursive_absolute(folder)
 game.checkpoint_path=folder+"game.json"
 saves.folder=folder
 var begun=[0]
 saves.restart=func(_g): begun[0]+=1
 assert(not game.under_way() and not 5 in game.title_row() and not game.title_button(5).has_area())
 tap(game,game.title_button(0).get_center())
 assert(game.state=="")
 game.state="PAUSED"
 tap(game,game.menu_button_rect().get_center())
 assert(game.state=="TIDEHAWK" and game.under_way() and game.title_row()==[0,5,1,2,3,4])
 for i in 6:
  var box:Rect2=game.title_button(i)
  assert(box.size.x>150. and box.position.x>=28. and box.end.x<=game.hud.size.x-28.)
  for k in i: assert(not box.intersects(game.title_button(k)))
 # RESUME goes on with the same game, where it was.
 var was:Vector3=game.craft.position
 tap(game,game.title_button(0).get_center())
 assert(game.state=="" and game.craft.position==was and begun[0]==0)
 # NEW GAME asks. Outside the box, KEEP MY GAME and Back all leave things as they are.
 game.stage=2
 game.state="PAUSED"
 key(game,KEY_BACKSPACE)
 assert(FileAccess.file_exists(game.checkpoint_path))
 for way in 3:
  tap(game,game.title_button(5).get_center())
  assert(saves.starting and game.state=="TIDEHAWK")
  if way==0: tap(game,Vector2(30.,30.))
  elif way==1: tap(game,saves.start_rect(game,0).get_center())
  else: game.go_back()
  assert(not saves.starting and not saves.opened and begun[0]==0 and FileAccess.file_exists(game.checkpoint_path))
 # A copy first opens the saves on an empty slot.
 key(game,KEY_N)
 tap(game,saves.start_rect(game,1).get_center())
 assert(saves.opened and saves.selected==1 and not saves.starting)
 saves.press(game,0)
 assert(saves.kept(1))
 saves.close(game)
 # And then a new one begins. The copy stays.
 key(game,KEY_N)
 key(game,KEY_RIGHT)
 key(game,KEY_RIGHT)
 key(game,KEY_ENTER)
 assert(begun[0]==1 and not FileAccess.file_exists(folder+"game.json") and FileAccess.file_exists(saves.file(1)))
 DirAccess.remove_absolute(saves.file(1))
 DirAccess.remove_absolute(folder)
 saves.resume=false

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
 rotors(game)
 menu(game)
 game.set_physics_process(false)
 game.engine.stop()
 boot.queue_free()
 await process_frame
 await process_frame
 print("PASS real startup, notice, monotonic progress, title art, version, turning rotors, resume, new game and touch controls")
 quit()
