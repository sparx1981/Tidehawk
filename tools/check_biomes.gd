extends SceneTree

func _initialize():
 call_deferred("run")

func run():
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.preferences.path=""
 g.camera_settings_path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 g.state=""
 var f=g.forest
 var counts=[0,0,0,0,0,0,0,0,0]
 var zones=[0,0,0,0,0,0,0]
 var baseline=[]
 for point in [Vector2(0,22),Vector2(-3250,-2750),Vector2(-1580,-1450),Vector2(1110,-3430),Vector2(2150,-4010),Vector2(3700,-2420),Vector2(4320,-3070),Vector2(-100,0),Vector2(0,22)]:
  var eye=Vector3(point.x,g.atmosphere.ground_at(point)+14.,point.y)
  f.stream(g,eye,200)
  assert(f.pending.is_empty() and f.sectors.size()==169)
  var total=0
  var local=[0,0,0,0,0,0]
  for key in f.sectors:
   for item in f.sectors[key]:
    var species=item[2]
    var base=item[0].origin
    var p=Vector2(base.x,base.z)
    counts[species]+=1
    if species>=6: continue
    total+=1
    assert(f.far_slots[species][item[3]][0]==item[0])
    if p.distance_to(point)<175.: local[species]+=1
    if f.anchors.has(key) and item in f.anchors[key]: continue
    var y=g.atmosphere.ground_at(p)
    assert(absf(base.y+.08-y)<.005 and f.clear_site(g,p))
    var zone=f.biome(p,y,f.patches.get_noise_2dv(p))
    assert(species in f.MIX[zone])
    zones[zone]+=1
  for i in 6:
   total-=f.far_slots[i].size()
   assert(f.far_slots[i].is_empty() or f.batches[i*4+3].visible_instance_count==f.far_slots[i].size())
  assert(total==0)
  if point==Vector2(0,22):
   var transforms=f.sectors[Vector2i.ZERO].map(func(t): return t[0])
   if baseline.is_empty(): baseline=transforms
   else: assert(transforms==baseline and not transforms.is_empty())
  print("PASS ",point," within 175 m ",local)
 assert(0 not in counts and 0 not in zones)
 print("PASS all species and biome groups, clearance, grounding and deterministic return ",zones)
 # Fly across sector seams at 64 m/s. Every ground sector in the
 # billboard fade must already be resident, including ahead of the craft.
 var start=Vector3(-3250.,138.,-2750.)
 f.stream(g,start,200)
 for frame in 200:
  var eye=start+Vector3(1.,0.,-1.).normalized()*frame*64./60.
  f.stream(g,eye,2)
  assert(f.sectors.size()<=169)
  for j in 48:
   var sample=Vector2(eye.x,eye.z)+Vector2.from_angle(TAU*j/48.)*440.
   assert(f.sectors.has(Vector2i((sample/f.SIDE).floor())))
 print("PASS 64 m/s diagonal flight across sector seams with a loaded fade ring")
 g.queue_free()
 await process_frame
 await process_frame
 quit()
