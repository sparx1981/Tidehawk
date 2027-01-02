extends SceneTree
# Sandy bays: shape, sand, joins with the land around them, trees, lanes, pads, walking and the map.
# godot --headless --path . --fixed-fps 60 -s tools/beaches/check.gd
func _initialize(): call_deferred("run")

func run():
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.preferences.path=""
 g.camera_settings_path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 g.state=""
 var sea=g.full_world.beaches
 assert(sea.bays.size()>=14)
 var steepest=0.
 var least=INF
 for b in sea.bays:
  var dry=0
  for t in [-.5,-.25,0.,.25,.5]:
   var line=sea.spot(b,t,0.)
   assert(absf(g.height(line.x,line.y))<.35)
   # Walk from the shallows to the dunes: never steep, always rising overall.
   var last=null
   for s in range(-24,21 if b.cut==0. else 13,4):
    var p=sea.spot(b,t,s)
    var y:float=g.height(p.x,p.y)
    if last!=null and (s>-12 or not b.fine):
     var rise=absf(y-last)/(4.*b.size)
     steepest=maxf(steepest,rise)
    last=y
    if s>=4:
     assert(y>.02 and sea.sand(p)>.55)
     dry+=1
    if s<=-8: assert(y<-.05 and y>-3.)
   var crest=sea.spot(b,t,40.)
   if b.cut==0.: assert(g.height(crest.x,crest.y)>last-.3 and g.height(crest.x,crest.y)<9.)
  least=minf(least,b.half*2.)
  assert(dry==(25 if b.cut==0. else 15))
 assert(steepest<.16)
 print("PASS ",sea.bays.size()," sandy bays, gentle from the shallows to the dunes, steepest %.2f, shortest %d m"%[steepest,least])
 # Every patch of finer ground meets the coarse ground around it, and the mesh matches the height function.
 var seams=0
 for b in sea.bays:
  if b.fine: continue
  var from=b.origin
  var to=b.origin+Vector2(b.square.size)*g.full_world.CELL
  for i in 200:
   var u=i/199.
   for pair in [[Vector2(lerpf(from.x,to.x,u),from.y),Vector2(0,1)],[Vector2(lerpf(from.x,to.x,u),to.y),Vector2(0,-1)],[Vector2(from.x,lerpf(from.y,to.y,u)),Vector2(1,0)],[Vector2(to.x,lerpf(from.y,to.y,u)),Vector2(-1,0)]]:
    assert(absf(g.height(pair[0].x+pair[1].x*.01,pair[0].y+pair[1].y*.01)-g.height(pair[0].x-pair[1].x*.01,pair[0].y-pair[1].y*.01))<.06)
    seams+=1
 var hits=0
 var points=0
 await physics_frame
 await physics_frame
 var space=g.get_world_3d().direct_space_state
 for b in sea.bays:
  g.full_world.refresh(Vector3(b.at.x,0,b.at.y),100)
  for i in 60:
   var p=sea.spot(b,sin(i*7.3)*.9,-30.+i*1.3)
   for tile in (sea.get_children() if not b.fine else []):
    if not tile is MeshInstance3D: continue
    var box:AABB=tile.get_aabb()
    if p.x>box.position.x and p.x<box.end.x and p.y>box.position.z and p.y<box.end.z: hits+=1
   if not b.fine: points+=1
 assert(hits==points)
 # The game asks for the height instead of colliding. Here the drawn sand must lie at that height.
 for tile in sea.get_children(): if tile is MeshInstance3D: tile.create_trimesh_collision()
 for i in 3: await physics_frame
 for b in sea.bays:
  if b.fine: continue
  for i in 40:
   var p=sea.spot(b,sin(i*3.1)*.6,-20.+i*1.5)
   var ray=PhysicsRayQueryParameters3D.create(Vector3(p.x,60.,p.y),Vector3(p.x,-20.,p.y))
   var found=space.intersect_ray(ray)
   assert(not found.is_empty() and absf(found.position.y-g.height(p.x,p.y))<.03)
 print("PASS ",seams," points along the joins, and ",points," points each under one patch of ground")
 # Nothing grows, stands or is moored on the sand, and patrol boats keep their depth.
 var palms=0
 for b in sea.bays:
  g.forest.stream(g,Vector3(b.at.x,10.,b.at.y),100000)
  for key in g.forest.sectors:
   for item in g.forest.sectors[key]:
    var p=Vector2(item[0].origin.x,item[0].origin.z)
    if not b.box.has_point(p): continue
    var q=sea.place(b,p)
    if absf(q.x)<.6: assert(q.y>20. or item[2]>=6)
    if item[2]==g.forest.PALM and q.y>24. and q.y<56.: palms+=1
 assert(palms>60)
 for id in g.rover.sea.DOCKS:
  var at=g.rover.sea.dock(id)
  assert(sea.sand(Vector2(at.x,at.z))<.5 and g.height(at.x,at.z)< -.5)
 for r in g.hostiles.raids.raids:
  if not r.loop: continue
  for q in r.track: assert(g.height(q.x,q.z)< -1.5)
 var boats=0
 for rank in g.hostiles.layouts:
  for post in g.hostiles.layouts[rank].posts:
   if post.kind in ["boat","frigate"]:
    boats+=1
    for q in post.track: assert(g.height(q.x,q.z)< -.55)
   elif sea.sand(Vector2(post.pos.x,post.pos.z))>.2: assert(g.height(post.pos.x,post.pos.z)>.25) # A guard may stand on a beach, but dry.
 for pad in g.WorldZones.POSITIONS: assert(sea.sand(Vector2(pad.x,pad.z))<.05)
 for k in g.roads.courses.size():
  for p in g.roads.courses[k][0]: assert(sea.sand(p)<.5)
 print("PASS ",palms," palms behind the sand, clear moorings, lanes, pads and roads, ",boats," patrol boats")
 # Rocks block the way, and the loose ground is no invisible wall.
 var bay=sea.bays[0]
 var blocked=0
 for i in 200:
  var p=sea.spot(bay,-.68+i*.0068,12.)
  if not g.impacts.solids.close_to(Vector3(p.x,g.height(p.x,p.y)+1.,p.y),.4).is_empty(): blocked+=1
 assert(blocked<4)
 var stones=0
 for b in sea.bays:
  for i in 120:
   var p=sea.spot(b,(.74+.23*(i%10)/9.)*(1. if i%2 else -1.),-16.+i*.2)
   if not g.impacts.solids.close_to(Vector3(p.x,g.height(p.x,p.y)+.5,p.y),1.).is_empty(): stones+=1
 assert(stones>20)
 print("PASS open sand to land and drive on, rocks at the ends ",stones)
 for b in sea.bays:
  var ring=sea.outline(b)
  assert(ring.size()==30 and not Geometry2D.triangulate_polygon(ring).is_empty())
 print("PASS every bay has a clean outline for the map")
 quit()
