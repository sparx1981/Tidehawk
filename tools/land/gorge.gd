extends SceneTree

# Shapes the ground of Mistfall Gorge from the rules in gorge.gd and saves it.
#   godot --headless --path . -s tools/land/gorge.gd
# Afterwards replant the trees (tools/flora/plant.gd) and redo the distant ground (distant.gd).
func _initialize():
 var w=load("res://world_scale.gd").new()
 w.elevations=FileAccess.get_file_as_bytes("res://island.f32").to_float32_array()
 w.gorge.layout(w)
 var made:PackedFloat32Array=w.gorge.sculpt(w)
 var file=FileAccess.open("res://land/gorge.f32",FileAccess.WRITE)
 file.store_buffer(made.to_byte_array())
 file.close()
 var top=-INF
 for y in made: top=maxf(top,y)
 print("PASS gorge ",w.gorge.size," from ",w.gorge.origin," top ",snappedf(top,.1))
 w.gorge.free()
 w.beaches.free()
 w.network.free()
 w.district.free()
 w.free()
 quit()
