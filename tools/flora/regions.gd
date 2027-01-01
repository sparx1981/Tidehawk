extends SceneTree

# Saves the heights of the whole island, for regions.py.
#   godot --headless --path . -s tools/flora/regions.gd -- FILE
func _initialize(): call_deferred("go")

func go():
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 root.add_child(g)
 var file=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
 file.store_buffer(g.full_world.elevations.to_byte_array())
 file.close()
 print("PASS heights of ",g.full_world.SIZE)
 quit()
