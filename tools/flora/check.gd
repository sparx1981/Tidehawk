extends SceneTree

func _initialize():
 call_deferred("check")

func check():
 var game=load("res://main.tscn").instantiate()
 game.checkpoint_path=""
 game.camera_settings_path=""
 root.add_child(game)
 game.set_process(false)
 # The test starts from the GRAPHICS tab of the settings.
 var tap=InputEventScreenTouch.new()
 tap.pressed=true
 tap.position=game.settings_button_rect().get_center()
 game._input(tap)
 game.preferences.select_tab(1)
 tap.position=game.preferences.test_rect(game).get_center()
 game._input(tap)
 var b=game.benchmark
 assert(b and game.state=="GROVE TEST" and not game.is_physics_processing())
 var pose=game.cam.global_transform
 var positions=b.stand.active.map(func(t): return t[0])
 var a=b.grove_triangles()
 assert(a>0)
 assert(game.meadow.visible and game.air_strength==1.)
 b.pose(game,.5)
 b.samples=[16.,16.,17.,18.]
 b.finish(.067)
 b.candidate(game)
 assert(game.cam.global_transform.is_equal_approx(pose))
 assert(game.meadow.visible and game.air_strength==1.)
 assert(game.meadow.cells.size()==49 and game.meadow.pool.is_empty())
 assert(b.stand.improved)
 var mid=b.stand.batches[5].mesh
 var far=b.stand.batches[6].mesh
 assert(mid.surface_get_array_index_len(0)==2030*3 and far.surface_get_array_index_len(0)==1130*3)
 assert(b.stand.render_nodes[5].material_override.get_shader_parameter("spray").get_image().has_mipmaps())
 b.compare(game)
 assert(not b.stand.improved and b.stand.batches[5].mesh!=mid and b.stand.batches[6].mesh!=far)
 assert(b.grove_triangles()==a)
 b.compare(game)
 assert(b.stand.batches[5].mesh==mid and b.stand.batches[6].mesh==far)
 print("PASS palm frond tiers and reversible A/B with identical terrain, grass and airflow")
 var first=game.meadow.center
 var count=game.meadow.cells[first].turf.multimesh.visible_instance_count
 var location=game.meadow.cells[first].turf.multimesh.get_instance_transform(0)
 assert(count>0)
 assert(positions==b.stand.active.map(func(t): return t[0]))
 assert(b.stand.lod(0,31.,false,true)==0 and b.stand.lod(0,32.,false,true)==1)
 assert(b.stand.lod(1,65.,false,true)==2 and b.stand.lod(2,54.,false,true)==1)
 assert(b.stand.lod(0,40.,false)==0 and b.stand.lod(1,40.,false)==1)
 assert(b.stand.lod(3,147.,false)==2 and b.stand.lod(2,161.,false)==3)
 assert(b.stand.colliders.get_child_count()>0)
 for bands in [b.stand.TREES,b.stand.SHRUBS]:
  for i in range(1,bands.size()):
   assert(bands[i-1].z==bands[i].x and bands[i-1].w==bands[i].y)
  for j in 1901:
   var distance=j*.1
   for travel in [-2.99,0.,2.99]:
    var total=0.
    for band in bands:
     if b.stand.resident(band,distance+travel):
      total+=smoothstep(band.x,band.y,distance)-smoothstep(band.z,band.w,distance)
    var expected=1. if bands.size()==4 else 1.-smoothstep(55.,71.,distance)
    assert(is_equal_approx(total,expected))
 print("PASS continuous coverage in both directions and gradual understory fade")
 var seen={}
 for i in 40:
  b.pose(game,i/40.)
  for item in b.stand.active: seen[item[2]]=true
 assert(seen.size()==9)
 b.pose(game,0.)
 assert(game.meadow.cells.size()==49 and game.meadow.get_child_count()==98)
 assert(game.meadow.cells[first].turf.multimesh.visible_instance_count==count)
 assert(game.meadow.cells[first].turf.multimesh.get_instance_transform(0)==location)
 print("PASS pooled, repeatable grass across a complete flight loop")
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
  var mat=b.stand.tree_nodes[i*2].material_override
  assert(mat.get_shader_parameter("pigment")!=null)
  assert(mat.get_shader_parameter("spray").get_image().has_mipmaps())
  tap.position=b.compare_button(game).get_center()
  game._input(tap)
  assert(game.meadow.visible and game.air_strength==1.)
  assert(not b.stand.improved and (b.stand.tree_nodes[i*2].material_override!=mat)==(i==1))
  game._input(tap)
  assert(game.meadow.visible and game.air_strength==1.)
  assert(b.stand.improved and game.cam.global_transform.is_equal_approx(camera))
  assert(b.stand.tree_nodes[i*2].multimesh.mesh==mesh)
  var next=InputEventJoypadButton.new()
  next.pressed=true
  next.button_index=JOY_BUTTON_DPAD_RIGHT
  game._input(next)
 assert(b.selected==0)
 tap.position=b.GROUND_BUTTON.get_center()
 game._input(tap)
 assert(b.ground_view and b.radius==9.)
 game._input(tap)
 assert(not b.ground_view)
 tap.position=b.WASH_BUTTON.get_center()
 game._input(tap)
 assert(not b.hover and game.air_strength==0. and game.meadow.visible)
 var wash=InputEventJoypadButton.new()
 wash.pressed=true
 wash.button_index=JOY_BUTTON_A
 game._input(wash)
 assert(b.hover and game.air_strength==1.)
 print("PASS wind-only and rotor preview on touch and controller")
 tap.position=Vector2(game.hud.size.x-92,175.)
 game._input(tap)
 assert(b.radius==85. and b.stand.pinned==Vector3.INF)
 var scrub=InputEventScreenDrag.new()
 scrub.position=Vector2(tap.position.x,475.)
 for j in 78:
  scrub.position.y=175.+300.*j/77.
  game._input(scrub)
  assert(is_equal_approx(b.radius,85.-j))
 assert(b.rows.size()==2)
 print("PASS interactive distance sweep from 85 m to 8 m")
 tap.position=b.inspect_button(game).get_center()
 game._input(tap)
 assert(not b.inspecting and game.craft.visible and b.rows.size()==2)
 print("PASS six species inspection and scorecard return")
 print("PASS grove A/B, same pose, all nine plants, collision, tier margins, timing and result cycling")
 quit()
