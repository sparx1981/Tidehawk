extends SceneTree
func _initialize():
 var world=load("res://world_scale.gd").new()
 var noise=FastNoiseLite.new()
 noise.seed=17497
 noise.frequency=.0018
 var grid=[]
 for z in 41:
  for x in 41:
   grid.append(world.profile(world.ORIGIN+Vector2(320+x,160+z)*world.CELL,noise))
 FileAccess.open("/tmp/base.json",FileAccess.WRITE).store_string(JSON.stringify(grid))
 world.district.streets.free()
 world.district.free()
 world.network.free()
 world.free()
 quit()
