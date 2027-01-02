extends SceneTree

func _initialize():
 call_deferred("run")

func run():
 var game=load("res://main.tscn").instantiate()
 game.checkpoint_path=""
 game.camera_settings_path=""
 root.add_child(game)
 game.set_process(false)
 game.set_physics_process(false)
 var dt=1./60.
 assert(Engine.physics_ticks_per_second==60)
 var m=game.Motion
 var pass_node=game.full_world.district
 assert(pass_node.landscape.find_children("*","CollisionShape3D").is_empty())
 assert(pass_node.buildings.size()==9)
 for i in 161:
  for edge in [Vector2(i,0),Vector2(i,160),Vector2(0,i),Vector2(160,i)]:
   var coarse=game.FullWorld.sample_height(game.full_world.surface,Vector2(pass_node.GRID)+edge/4.)
   assert(absf(coarse-pass_node.field.get_pixelv(Vector2i(edge)).r)<.15)
 for input in [Vector2.RIGHT,Vector2.ONE,Vector2.UP,Vector2(-1,1)]:
  var motion=m.new()
  var v=Vector3.ZERO
  for i in 300: v=motion.horizontal(v,input,dt)
  assert(absf(v.length()-m.TOP_SPEED)<.05)
  # Reversing never pulls harder than its limit, in any frame.
  for i in 60:
   var old=v
   v=motion.horizontal(v,-input,dt)
   assert(old.distance_to(v)<m.REVERSE*dt+.001)
  for i in 300: v=motion.horizontal(v,Vector2.ZERO,dt)
  assert(v.length()<.01)
 for target in [0.,120.]:
  var expected=m.new().follow(50.,target,.5)
  for hz in [30,60,120]:
   var spring=m.new()
   var y=50.
   for i in int(hz/2.): y=spring.follow(y,target,1./hz)
   assert(absf(y-expected)<.001)
 print("PASS seams, collision, reversal, braking, diagonal speed and spring subdivision")
 var runs=[
  ["ocean",Vector2(0,600),Vector2.RIGHT],
  ["ridge",Vector2(762,-3460),Vector2.RIGHT],
  ["bridge",Vector2(876,-3330),Vector2.RIGHT],
  ["warehouse",Vector2(876,-3301),Vector2.RIGHT],
  ["urban",Vector2(4040,-3093),Vector2.RIGHT],
  ["diagonal",Vector2(810,-3730),Vector2.ONE],
  ["reverse ridge",Vector2(1710,-3460),Vector2.LEFT]]
 var net=game.full_world.network
 assert(net.towns.size()==16)
 var count=0
 var worst=0.
 var roads=0.
 for line in net.routes:
  var curve=Curve2D.new()
  for i in line.size():
   var tangent:Vector2=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)])/6.
   if line.size()==2: tangent=Vector2.ZERO
   curve.add_point(line[i],-tangent,tangent)
  curve.bake_interval=4.
  var road=curve.get_baked_points()
  for i in range(1,road.size()):
   var start=road[i-1]
   var end=road[i]
   var length=start.distance_to(end)
   if length<.01: continue
   roads+=length
   var h=game.full_world.height_at(end)
   var side=start.direction_to(end).orthogonal()*2.604
   for p in [end-side,end,end+side]:
    assert(game.full_world.height_at(p)>.35)
   worst=maxf(worst,absf(h-game.full_world.height_at(start))/length)
 for town in net.towns:
  assert(town.buildings.size()>0)
  for block in town.buildings:
   var c=block.get_center()
   var point=Vector2(c.x,c.z)
   assert(game.flight_surface(point)>=block.end.y-.01)
   count+=1
  var start=town.center-Vector2(410.,19.2)
  runs.append(["town "+str(town.center),start,Vector2.RIGHT])
 runs.append(["volcano",Vector2(1690,-4270),Vector2.RIGHT])
 runs.append(["north shore",Vector2(880,-6500),Vector2.DOWN])
 runs.append(["wetland",Vector2(-185,-600),Vector2.DOWN])
 runs.append(["starter",Vector2(-385,-12),Vector2.RIGHT])
 print("Network ",count," roofs, ",roads," m of roads, max grade ",worst)
 var failed=worst>.15
 for run in runs:
  var start:Vector2=run[1]
  game.craft.position=Vector3(start.x,game.flight_surface(start)+5.,start.y)
  game.speed=Vector3.ZERO
  game.motion.vertical_speed=0.
  var lowest=INF
  var largest=0.
  var highest=0.
  for tick in 900:
   var old=game.craft.position.y
   game.advance_flight(run[2],dt)
   var pos=game.craft.position
   var surface=game.flight_surface(Vector2(pos.x,pos.z))
   highest=maxf(highest,surface)
   lowest=minf(lowest,pos.y-surface)
   largest=maxf(largest,absf(old-pos.y))
   if tick>300: assert(absf(game.speed.length()-m.TOP_SPEED)<.05)
  print("%s peak %.2f min clearance %.2f largest vertical step %.2f speed %.2f"%[run[0],highest,lowest,largest,game.speed.length()])
  failed=failed or lowest<2.9
 game.queue_free()
 await process_frame
 quit(1 if failed else 0)
