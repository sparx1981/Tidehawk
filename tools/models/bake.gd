extends SceneTree
# Shapes every model and writes them to models/.
# godot --headless --path . -s tools/models/bake.gd
const Foundry=preload("res://foundry.gd")
func _initialize():
 var total=Time.get_ticks_msec()
 for maker in [preload("res://hostile_kit.gd"),preload("res://creatures.gd"),preload("res://villagers.gd"),preload("res://walls/mason.gd"),preload("res://landmarks.gd"),preload("res://monuments.gd"),preload("res://outposts.gd"),preload("res://camps.gd"),preload("res://roadside.gd"),preload("res://sites.gd"),preload("res://offshore.gd")]:
  var group:Dictionary=maker.catalogue()
  var start=Time.get_ticks_msec()
  assert(Foundry.bake(group.name,group.sources,group.keys,group.shape)==OK)
  print("%s: %d models in %d ms, %d kB"%[group.name,group.keys.size(),Time.get_ticks_msec()-start,FileAccess.open(Foundry.FOLDER+group.name+".res",FileAccess.READ).get_length()/1024])
 print("Done in %d ms"%(Time.get_ticks_msec()-total))
 quit()
