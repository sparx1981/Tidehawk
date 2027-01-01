extends SceneTree

# Stores the heights of the starting islands, which take over a second to work out.
# Run again after a change to shape_height in flight.gd or to what it uses:
#   godot --headless --path . -s tools/land/shelf.gd

func _initialize(): call_deferred("run")

func run():
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.preferences.path=""
 g.camera_settings_path=""
 root.add_child(g)
 var file=FileAccess.open("res://land/shelf.f32",FileAccess.WRITE)
 file.store_buffer(g.shape_islands().to_byte_array())
 file.close()
 print("PASS heights stored")
 quit()
