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
 assert(pass_node.landscape.find_children("*","CollisionShape3D").size()==1)
 assert(pass_node.buildings.size()==9)
 for i in 161:
  for edge in [Vector2(i,0),Vector2(i,160),Vector2(0,i),Vector2(160,i)]:
   var coarse=game.FullWorld.sample_height(game.full_world.surface,Vector2(pass_node.GRID)+edge/4.)
   assert(absf(coarse-pass_node.field.get_pixelv(Vector2i(edge)).r)<.15)
 for input in [Vector2.RIGHT,Vector2.ONE,Vector2.UP,Vector2(-1,1)]:
  var v=Vector3.ZERO
  for i in 120: v=m.horizontal(v,input,dt)
  assert(absf(v.length()-64.)<.001)
  var reversed=m.horizontal(v,-input,dt)
  assert(absf(v.distance_to(reversed)-72.*dt)<.001)
  for i in 81: v=m.horizontal(v,Vector2.ZERO,dt)
  assert(v==Vector3.ZERO)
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
 var failed=false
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
   if tick>120: assert(absf(game.speed.length()-64.)<.001)
  print("%s peak %.2f min clearance %.2f largest vertical step %.2f speed %.2f"%[run[0],highest,lowest,largest,game.speed.length()])
  failed=failed or lowest<2.9
 game.queue_free()
 await process_frame
 quit(1 if failed else 0)
