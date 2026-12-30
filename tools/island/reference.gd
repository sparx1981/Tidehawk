extends SceneTree
func _initialize():
 var world=load("res://world_scale.gd").new()
 var noise=FastNoiseLite.new()
 noise.seed=17497
 noise.frequency=.0018
 var data=PackedFloat32Array()
 for z in world.SIZE.y:
  for x in world.SIZE.x:
   data.append(world.profile(world.ORIGIN+Vector2(x,z)*world.CELL,noise))
 FileAccess.open("/tmp/reference.f32",FileAccess.WRITE).store_buffer(data.to_byte_array())
 var lines=[]
 for route in world.FRONTIER_ROADS:
  var curve=Curve2D.new()
  for i in route.size():
   var tangent:Vector2=(route[mini(i+1,route.size()-1)]-route[maxi(i-1,0)])/6.
   if route==world.Pass.SPUR: tangent=Vector2.ZERO
   curve.add_point(route[i],-tangent,tangent)
  curve.bake_interval=2.
  for point in curve.get_baked_points(): lines.append([point.x,point.y])
 FileAccess.open("/tmp/roads.json",FileAccess.WRITE).store_string(JSON.stringify(lines))
 world.district.streets.free()
 world.district.free()
 world.network.free()
 world.free()
 quit()
