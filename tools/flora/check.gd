extends SceneTree

func _initialize():
 call_deferred("check")

func check():
 var game=load("res://main.tscn").instantiate()
 game.checkpoint_path=""
 game.camera_settings_path=""
 root.add_child(game)
 game.set_process(false)
 var tap=InputEventScreenTouch.new()
 tap.pressed=true
 tap.position=game.benchmark_rect().get_center()
 game._input(tap)
 var b=game.benchmark
 assert(b and game.state=="GROVE TEST" and not game.is_physics_processing())
 var pose=game.cam.global_transform
 var positions=b.stand.active.map(func(t): return t[0])
 var a=b.grove_triangles()
 assert(a>0)
 b.pose(game,.5)
 b.samples=[16.,16.,17.,18.]
 b.finish(.067)
 b.candidate(game)
 assert(game.cam.global_transform.is_equal_approx(pose))
 assert(positions==b.stand.active.map(func(t): return t[0]))
 assert(b.stand.lod(0,31.,false,true)==0 and b.stand.lod(0,32.,false,true)==1)
 assert(b.stand.lod(1,65.,false,true)==2 and b.stand.lod(2,54.,false,true)==1)
 assert(b.stand.lod(0,40.,false)==0 and b.stand.lod(1,40.,false)==1)
 assert(b.stand.lod(3,147.,false)==2 and b.stand.lod(2,161.,false)==3)
 assert(b.stand.colliders.get_child_count()>0)
 var seen={}
 for i in 40:
  b.pose(game,i/40.)
  for item in b.stand.active: seen[item[2]]=true
 assert(seen.size()==9)
 assert(b.grove_triangles()>0 and b.grove_triangles()!=a)
 b.samples=[16.,16.,17.,18.]
 b.finish(.067)
 assert(b.rows.size()==2 and b.rows[1][1]==18.)
 for i in [0,1,-1]:
  game._input(tap)
  assert(b.preview==i)
 tap.position=b.inspect_button(game).get_center()
 game._input(tap)
 assert(b.inspecting and not game.craft.visible)
 for i in 6:
  assert(b.selected==i and b.subject.distance_to(game.cam.position)>=8.)
  var camera=game.cam.global_transform
  var mesh=b.stand.tree_nodes[i*2].multimesh.mesh
  assert(mesh.surface_get_array_index_len(0)>45000)
  tap.position=b.compare_button(game).get_center()
  game._input(tap)
  assert(not b.stand.solid and b.stand.tree_nodes[i*2].multimesh.mesh!=mesh)
  game._input(tap)
  assert(b.stand.solid and game.cam.global_transform.is_equal_approx(camera))
  assert(b.stand.tree_nodes[i*2].multimesh.mesh==mesh)
  var next=InputEventJoypadButton.new()
  next.pressed=true
  next.button_index=JOY_BUTTON_DPAD_RIGHT
  game._input(next)
 assert(b.selected==0)
 tap.position=b.inspect_button(game).get_center()
 game._input(tap)
 assert(not b.inspecting and game.craft.visible and b.rows.size()==2)
 print("PASS six species inspection and scorecard return")
 print("PASS grove A/B, same pose, all nine plants, collision, tier margins, timing and result cycling")
 quit()
