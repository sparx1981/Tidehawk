extends SceneTree
# Finds a mooring near each service pad and prints the table for boat.gd.
# Run: godot --headless --path . -s tools/boats/docks.gd
const DEEP=-.75
const ROOM=6.5
const CELL=6.
var g
var known={}
var bodies=[]

func _initialize(): call_deferred("run")

func depth(x:float,z:float) -> float: return g.height(x,z)

func open_water(c:Vector2i) -> bool:
 var p=Vector2(c)*CELL
 if depth(p.x,p.y)>-.5: return false
 var deck:float=g.roads.deck(p)
 return deck<.05 or deck>2.3

# Size of the water this cell belongs to. Cells beyond the cap count as open sea.
func body(c:Vector2i) -> int:
 if known.has(c): return known[c]
 var id=bodies.size()
 var queue=[c]
 known[c]=id
 var k=0
 while k<queue.size() and k<60000:
  var here:Vector2i=queue[k]
  k+=1
  for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   var n=here+d
   if known.has(n) or not open_water(n): continue
   known[n]=id
   queue.append(n)
 bodies.append(queue.size())
 return id

func clear_at(q:Vector3) -> bool:
 for ring in [[3.,8],[ROOM,12]]:
  for i in ring[1]:
   var c=q+Vector3.FORWARD.rotated(Vector3.UP,TAU*i/ring[1])*ring[0]
   if depth(c.x,c.z)>(DEEP if ring[0]<4. else -.55) or g.roads.deck(Vector2(c.x,c.z))>.05: return false
 if g.impacts.solids.push(q+Vector3.UP*.6,ROOM-1.,.4,2.)!=Vector3.ZERO: return false
 return g.forest.trees_near(Vector2(q.x,q.z),ROOM).is_empty()

func run_length(q:Vector3,way:Vector3) -> float:
 var far=0.
 var side=way.cross(Vector3.UP)
 while far<160.:
  # Keep a good margin on both sides of the boat.
  for x in [-3.,-1.5,0.,1.5,3.]:
   var c=q+way*(far+4.)+side*x
   if depth(c.x,c.z)>-.5 or (g.roads.deck(Vector2(c.x,c.z))>.05 and g.roads.deck(Vector2(c.x,c.z))<2.3): return far
  if g.impacts.solids.push(q+way*(far+4.)+Vector3.UP*.6,2.6,.4,2.)!=Vector3.ZERO: return far
  if not g.forest.trees_near(Vector2(q.x,q.z)+Vector2(way.x,way.z)*(far+4.),3.).is_empty(): return far
  far+=2.
 return far

func run():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 await process_frame
 g.set_process(false)
 g.set_physics_process(false)
 var rows=[]
 for rank in 16:
  var p:Vector3=g.world_zones.pad_point(rank)
  g.forest.stream(g,p,100000)
  var found=[]
  for ring in range(8,122,2):
   var count=maxi(16,int(ring*1.2))
   for i in count:
    var q=p+Vector3.FORWARD.rotated(Vector3.UP,TAU*i/count)*ring
    q.y=0.
    if depth(q.x,q.z)>DEEP or not clear_at(q): continue
    var id=body(Vector2i((Vector2(q.x,q.z)/CELL).round()))
    if bodies[id]<400: continue
    var best=0.
    var heading=0.
    for k in 24:
     var run_on=run_length(q,Vector3.FORWARD.rotated(Vector3.UP,TAU*k/24.))
     if run_on>best:
      best=run_on
      heading=TAU*k/24.
    if best<40.: continue
    found=[snappedf(q.x,.1),snappedf(q.z,.1),snappedf(wrapf(heading,-PI,PI),.01),ring,best,bodies[id],id]
    break
   if not found.is_empty(): break
  print(rank," ",g.world_zones.pad_name(rank)," ",found)
  if not found.is_empty(): rows.append(" %d:[%s,%s,%s]"%[rank,found[0],found[1],found[2]])
 print("const DOCKS={\n"+",\n".join(rows)+"\n}")
 # Roads that cross water, and how high they stand.
 var crossings={}
 for c in known:
  var deck:float=g.roads.deck(Vector2(c)*CELL)
  if deck>.05: crossings[Vector2i(Vector2(c)*CELL/60.)]=snappedf(deck,.1)
 print("bridges over known water ",crossings)
 print("DONE")
 quit()
