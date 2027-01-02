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
 junctions(g)
 standing(g)
 var crossing=0
 var patches=0
 var tested=0
 var buried=0
 var depth=0.
 for node in roads.get_children():
  if not node is MeshInstance3D: continue
  var arrays=node.mesh.surface_get_arrays(0)
  var v=arrays[Mesh.ARRAY_VERTEX]
  var ids=arrays[Mesh.ARRAY_INDEX]
  var masks=arrays[Mesh.ARRAY_TEX_UV2]
  for mask in masks: if mask.x>.54: crossing+=1
  if ids==null or ids.is_empty():
   patches+=1
   # Every face of a junction lies above the ground, up to its edge line.
   var lip=arrays[Mesh.ARRAY_TEX_UV]
   for i in range(0,v.size(),3):
    if absf(lip[i].x)>1. or absf(lip[i+1].x)>1. or absf(lip[i+2].x)>1.: continue
    for p in [(v[i]+v[i+1]+v[i+2])/3.,(v[i]+v[i+1])*.5,(v[i+1]+v[i+2])*.5]:
     tested+=1
     if g.height(p.x,p.z)>p.y:
      buried+=1
      print("buried junction ",p)
   continue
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
 assert(roads.kit.size()==7)
 assert(roads.parking.fleet.size()>40)
 print("patches ",patches," reserved ",crossing," panels ",roads.farms.panels," vehicles ",roads.parking.fleet.size())
 assert(patches>=60 and crossing>1000)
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

# Every place where roads meet: square enough, far enough apart, joined without
# a gap, level, and with nothing standing on it.
func junctions(g):
 var j=g.roads.joints
 var towns=0
 for n in j.nodes:
  var count=n.arms.size()
  if count==2:
   assert(n.pos.distance_to(Vector2(-185,-214))<3.)
   continue
  if n.town:
   towns+=1
   assert(count==4)
  else: assert(count==3 and not n.through.is_empty(),str(n.pos))
  for i in count:
   var a=n.arms[i]
   var turn=fposmod(n.arms[(i+1)%count].dir.angle()-a.dir.angle(),TAU)
   assert(turn>(.9 if n.large else .8),str(n.pos)+" "+str(rad_to_deg(turn)))
   for k in j.held(a): assert(absf(a.strip.heights[k]-n.height)<.002)
   # The last row of the road is the first of the junction.
   var at=a.strip.along.bsearch(a.at+a.way*a.cut-.01)
   assert(absf(a.strip.along[at]-a.at-a.way*a.cut)<.02)
   var across=a.strip.facing(at)*a.strip.wide[at]
   for q in [a.strip.points[at]+across,a.strip.points[at]-across]:
    assert(minf(q.distance_to(a.edge(1.)),q.distance_to(a.edge(-1.)))<.01,str(n.pos))
  for q in n.outline: assert(g.roof_at(q,.4).size.y==0.,"building on a junction "+str(q))
  for other in j.nodes:
   if other!=n: assert(other.pos.distance_to(n.pos)>n.radius*.5+other.radius*.5+2.,str(n.pos))
 assert(towns==16)
 # Away from its junctions no road runs onto another one or under a building.
 var clear=0
 for s in j.strips:
  for i in s.points.size():
   var p:Vector2=s.points[i]
   if s.filled(s.along[i]) or near(j,p): continue
   clear+=1
   if s.large and not (s.index==2 and absf(p.y+3330.)<1.):
    # A road may run on top of something level with it, like the dam.
    var built:AABB=g.roof_at(p,s.width*.5)
    assert(built.size.y==0. or absf(built.end.y-g.roads.deck(p))<.12,"building on a road "+str(p))
 # The index used while building is gone, so compare the roads directly.
 var cells={}
 for s in j.strips:
  for i in s.points.size():
   if s.filled(s.along[i]): continue
   var key=Vector2i((s.points[i]/12.).floor())
   if not cells.has(key): cells[key]=[]
   cells[key].append([s,i])
 for key in cells:
  for dz in 2:
   for dx in range(-1,2):
    for a in cells[key]:
     for b in cells.get(key+Vector2i(dx,dz),[]):
      if a[0]==b[0]: continue
      var p:Vector2=a[0].points[a[1]]
      var gap=p.distance_to(b[0].points[b[1]])
      if gap<(a[0].width+b[0].width)*1.05: assert(near(j,p),"roads overlap at "+str(p))
 print("PASS ",j.nodes.size()," junctions, ",towns," town crossings, ",clear," clear stations")

# Wheels and feet stand on the road that is drawn, on junctions and bridges too.
func standing(g):
 var n=0
 for node in g.roads.get_children():
  if not node is MeshInstance3D or not (node.layers&(1<<11)): continue
  for q in node.mesh.get_surface_count():
   var a=node.mesh.surface_get_arrays(q)
   var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
   var ids=a[Mesh.ARRAY_INDEX]
   var plain:bool=ids==null or ids.is_empty()
   for t in range(0,v.size() if plain else ids.size(),9):
    var i=[t,t+1,t+2] if plain else [ids[t],ids[t+1],ids[t+2]]
    # Shoulders slope down beside the road.
    if absf(uv[i[0]].x)>1.01 or absf(uv[i[1]].x)>1.01 or absf(uv[i[2]].x)>1.01: continue
    var p:Vector3=(v[i[0]]+v[i[1]]+v[i[2]])/3.
    var stand=maxf(g.height(p.x,p.z),g.roads.deck(Vector2(p.x,p.z)))
    assert(absf(p.y-stand)<.06,"%s stands at %.2f"%[p,stand])
    n+=1
 assert(n>30000,str(n))
 # Nobody gets in under a solid bank, but one may pass under a bridge.
 var banks=0
 for c in g.roads.courses:
  for i in range(4,c[0].size()-4,9):
   var p:Vector2=c[0][i]
   var ground:float=g.height(p.x,p.y)
   if c[1][i]-ground<1.1 or c[1][i]-ground>2.6: continue
   var low:float=g.roads.surface(p,ground+.5,ground)
   if absf(low-c[1][i])<.15: banks+=1
 assert(banks>5,str(banks))
 print("PASS wheels stand on the road that is drawn in ",n," places, and nobody drives in under ",banks," banks")

func near(j,p:Vector2) -> bool:
 for n in j.nodes: if n.pos.distance_to(p)<n.radius+9.: return true
 return false
