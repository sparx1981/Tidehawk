extends SceneTree

func _initialize():
 call_deferred("run")

func run():
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 g.state=""
 var roads=g.roads
 assert(roads.metrics.size()==roads.LOCAL.size()+g.full_world.routes.size())
 var total=0.
 var worst=0.
 var local_peak=0.
 for row in roads.metrics:
  total+=row[2]
  worst=maxf(worst,row[3])
  if not row[0]: local_peak=maxf(local_peak,row[3])
  if not row[0] or row[1]<4: print(row)
 print("length ",total," peak ",worst," local ",local_peak)
 var junction=0
 var crossing=0
 var rows={}
 var tested=0
 var buried=0
 var depth=0.
 for node in roads.get_children():
  if not node is MeshInstance3D: continue
  var arrays=node.mesh.surface_get_arrays(0)
  var v=arrays[Mesh.ARRAY_VERTEX]
  var ids=arrays[Mesh.ARRAY_INDEX]
  var masks=arrays[Mesh.ARRAY_TEX_UV2]
  for j in v.size():
   if Vector2(v[j].x,v[j].z).distance_to(Vector2(-426,-720))<2.:
    junction+=1
    assert(masks[j].x>.54 and masks[j].y>.53)
   if masks[j].x>.54: crossing+=1
  for i in [0,ids.size()-24]:
   for off in [0,23]:
    var j=ids[i+off]
    var key=Vector4(v[j].x,v[j].y,v[j].z,arrays[Mesh.ARRAY_TEX_UV][j].y)
    if rows.has(key): assert(rows[key].distance_to(masks[j])<.001)
    rows[key]=masks[j]
  # SurfaceTool can reorder vertices while computing tangents. Follow
  # the indices of the two carriageway quads, excluding buried skirts.
  for i in range(0,ids.size(),24):
   for edge in [[6,8],[12,14],[13,16],[7,8],[13,14]]:
    var a=v[ids[i+edge[0]]]
    var b=v[ids[i+edge[1]]]
    for fraction in [.25,.5,.75]:
     var p=a.lerp(b,fraction)
     var delta=g.height(p.x,p.z)-p.y
     tested+=1
     if delta>0.:
      buried+=1
      depth=maxf(depth,delta)
      if buried<8: print("buried ",p," by ",delta)
 print("samples ",tested," buried ",buried," worst ",depth)
 assert(tested>400000 and buried==0)
 assert(roads.kit.size()==9)
 print("junction ",junction," reserved ",crossing," panels ",roads.farms.panels," vehicles ",roads.farms.trucks.size())
 assert(junction>=3 and crossing>100)
 assert(roads.farms.panels>=40 and roads.farms.paddocks==3)
 var history=roads.history
 assert(history.pool.size()==history.CAP and history.transfers.size()>=2)
 var cookie=history.images[history.BEAM].get_image()
 assert(cookie.get_pixel(0,0).r<.01 and cookie.get_pixel(32,40).r>.6)
 for j in 32: history.scorch(Vector3(-183,2,-93))
 assert(history.active.size()==history.RESERVE)
 history.tick(history.vehicles[0].origin,13.)
 assert(history.active.is_empty() and history.head.visible)
 history.tick(Vector3(0,300,0),1.)
 assert(not history.head.visible and not history.brake.visible)
 print("PASS junctions, fence runs, pooled impacts, headlight and brake cutoff")
 assert(roads.deck(Vector2(-185,-200))>1.)
 assert(worst<.106 and local_peak<.086)
 for mode in [g.CameraMode.CHASE,g.CameraMode.NOSE]:
  g.camera_mode=mode
  g.craft.rotation=Vector3(0,PI,0)
  g.camera_heading=PI
  for h in [6.,14.,65.]:
   for speed in [Vector3.ZERO,Vector3(0,0,64),Vector3(28,0,0)]:
    g.speed=speed
    g.craft.position=Vector3(0,h,128)
    g.craft.reset_physics_interpolation()
    g.update_camera(.016)
    var aim=g.free_aim()
    assert(absf(aim.y)<.002)
    assert(g.cam.unproject_position(aim).distance_to(g.sight_pixel())<.1)
    assert(aim.z>g.craft.position.z)
    for heavy in [false,true]:
     g.cooldown=0.
     g.reload_time=0.
     g.rockets=8
     g.trigger_buffer=0.
     g.rocket_buffer=0.
     g.rocket_held=false
     g.capture_touch(4,g.weapon_center(g.TouchRole.ROCKET if heavy else g.TouchRole.GUN))
     g.controls(1./60.)
     g.fingers.clear()
     assert(not g.locked and g.weapons.missiles.size()==1)
     var shot=g.weapons.missiles.back()
     assert(shot.heavy==heavy and shot.end.distance_to(aim)<.001)
     var impact=g.weapons.advance(60.)
     assert(impact.size()==1 and impact[0].end.distance_to(aim)<.001)
 print("PASS Chase and Nose, hover, strafe and cruise, three altitudes, cannon and rocket")
 g.queue_free()
 await process_frame
 await process_frame
 quit()
