extends RefCounted
# Everything that stands still and can be bumped into, landed on or walked around.
# Each static mesh becomes one turned box or upright cylinder in an 8 m grid.
const CELL=8.
const SMALL=.35          # Ignore lamps, decals and painted lines.
const LARGE=62.          # Ignore terrain, sea and sky.
var into:Array[Transform3D]=[]   # World to shape.
var half:=PackedVector3Array()
var middle:=PackedVector3Array()
var spread:=PackedFloat32Array() # Reach from the middle, seen from above.
var rise:=PackedFloat32Array()   # Top, in world height.
var base:=PackedFloat32Array()
var round_shape:=PackedByteArray()
var cells={}
var owner:Array=[]               # The node a shape belongs to, or null.
var struck=-1                    # What the last line of cast() met.
var stamp:=PackedInt32Array()
var turn=0
var rafts:Array=[]               # Ships: shapes that move as one. Each has solids, at, back and reach.

func build(g):
 var skip={}
 for node in [g.craft,g.sea,g.cam,g.hostiles,g.weapons,g.atmosphere,g.weather,g.heat_haze,g.forest,g.meadow,g.roads,g.salvage,g.lamps,g.sky,g.blaze,g.harbor_launch,g.supply,g.recorder,g.mistfall_crew,g.recovery_cable,g.graffiti,g.full_world.beaches,g.full_world.shelf,g.full_world.distance]:
  if node is Node: skip[node]=true
 for list in [g.survivors,g.cloudspire_gates]:
  for node in list: skip[node]=true
 for gun in g.guns: skip[gun.node]=true
 for crate in g.hangar.crates: skip[crate]=true   # Gone once collected.
 for node in g.get_children():
  if node is MeshInstance3D and node.mesh is ArrayMesh: skip[node]=true   # Terrain tiles.
 # Of the gorge, only what was built there. Falls and streams stop nothing.
 skip[g.sway.stands]=true
 for page in g.sway.sheets: skip[page]=true
 skip[g.full_world.gorge]=true
 for node in g.operations.soft(): skip[node]=true
 gather(g,skip)
 gather(g.full_world.gorge.places,skip)
 for prop in g.roads.standing: add(prop[1],prop[0],false)
 g.roads.standing.clear()

# A group of shapes in the axes of something that sails. shift() moves it.
class Raft:
 var solids
 var at:=Transform3D.IDENTITY
 var back:=Transform3D.IDENTITY
 var reach=0.

func raft(reach:float) -> Raft:
 var r=Raft.new()
 r.solids=get_script().new()
 r.reach=reach
 rafts.append(r)
 return r

static func shift(r:Raft,at:Transform3D):
 r.at=at
 r.back=at.affine_inverse()

func gather(node:Node,skip:Dictionary):
 for child in node.get_children():
  if skip.has(child): continue
  if child is MeshInstance3D and child.mesh and child.is_visible_in_tree():
   # Buildings say which boxes they are made of.
   if child.mesh.has_meta("blocks"): for box in child.mesh.get_meta("blocks"): add(child.global_transform,box,false,child)
   else: add(child.global_transform,child.mesh.get_aabb(),child.mesh is CylinderMesh,child)
  gather(child,skip)

func add(where:Transform3D,box:AABB,tube:bool,node=null) -> int:
 var scale:Vector3=where.basis.get_scale().abs()
 var size:Vector3=box.size*scale
 if size.x>LARGE or size.z>LARGE or maxf(size.y,minf(size.x,size.z))<SMALL: return -1
 var frame=where.basis.orthonormalized()
 var center=where*box.get_center()
 var h=size*.5
 var id=into.size()
 into.append(Transform3D(frame,center).affine_inverse())
 half.append(h)
 owner.append(node)
 middle.append(center)
 var extent=Vector3.ZERO
 for i in 3: extent+=frame[i].abs()*h[i]
 rise.append(center.y+extent.y)
 base.append(center.y-extent.y)
 spread.append(Vector2(extent.x,extent.z).length())
 round_shape.append(1 if tube and frame.y.y>.98 else 0)
 for z in range(floori((center.z-extent.z)/CELL),floori((center.z+extent.z)/CELL)+1):
  for x in range(floori((center.x-extent.x)/CELL),floori((center.x+extent.x)/CELL)+1):
   var key=Vector2i(x,z)
   if not cells.has(key): cells[key]=PackedInt32Array()
   cells[key].append(id)
 stamp.resize(into.size())
 return id

# For what has come down. Numbers of the other shapes stay as they are.
func remove(id:int):
 var m=middle[id]
 var far=spread[id]
 for z in range(floori((m.z-far)/CELL),floori((m.z+far)/CELL)+1):
  for x in range(floori((m.x-far)/CELL),floori((m.x+far)/CELL)+1):
   var key=Vector2i(x,z)
   if not cells.has(key): continue
   var at=cells[key].find(id)
   if at>=0: cells[key].remove_at(at)
 owner[id]=null

# Shapes whose outline comes within reach of a point.
func close_to(p:Vector3,reach:float) -> Array[int]:
 var found:Array[int]=[]
 turn+=1
 for z in range(floori((p.z-reach)/CELL),floori((p.z+reach)/CELL)+1):
  for x in range(floori((p.x-reach)/CELL),floori((p.x+reach)/CELL)+1):
   var here=cells.get(Vector2i(x,z))
   if here==null: continue
   for id in here:
    if stamp[id]==turn: continue
    stamp[id]=turn
    var m=middle[id]
    var wide=reach+spread[id]
    if (m.x-p.x)*(m.x-p.x)+(m.z-p.z)*(m.z-p.z)<wide*wide: found.append(id)
 return found

# Deepest overlap with a ball that is taller than it is wide. tall is added above and below.
# Returns the way out as a vector, or zero.
func push(p:Vector3,r:float,below:float,above:float) -> Vector3:
 var best=Vector3.ZERO
 for other in rafts:
  var q:Vector3=other.back*p
  if Vector2(q.x,q.z).length()>other.reach+r: continue
  var way:Vector3=other.at.basis*other.solids.push(q,r,below,above)
  if way.length_squared()>best.length_squared(): best=way
 for id in close_to(p,r):
  if base[id]>p.y+above or rise[id]<p.y-below: continue
  var local=into[id]*p
  var h=half[id]
  var out=Vector3.ZERO
  if round_shape[id]:
   var flat=Vector2(local.x,local.z)
   var far=flat.length()
   var gap=far-h.x
   if gap>=r: continue
   var way=flat/far if far>.001 else Vector2.RIGHT
   out=Vector3(way.x,0.,way.y)*(r-gap)
  else:
   var near=local.clamp(-h,h)
   var d=into[id].basis.inverse()*(local-near)
   # Height slack counts as contact, so only the part seen from above separates.
   d.y=signf(d.y)*maxf(0.,absf(d.y)-(below if d.y>0. else above))
   var gap=d.length()
   if gap>=r: continue
   if gap>.001: out=d/gap*(r-gap)
   else:
    var x=h.x-absf(local.x)
    var z=h.z-absf(local.z)
    out=Vector3(signf(local.x),0.,0.)*(x+r) if x<z else Vector3(0.,0.,signf(local.z))*(z+r)
    out=into[id].basis.inverse()*out
  if out.length_squared()>best.length_squared(): best=out
 return best

# Highest top under a point, from a given height down. -INF when there is none.
func top(x:float,z:float,from:float) -> float:
 var high=-INF
 for other in rafts:
  var q:Vector3=other.back*Vector3(x,from,z)
  if Vector2(q.x,q.z).length()<other.reach: high=maxf(high,other.solids.top(q.x,q.z,q.y)+other.at.origin.y)
 var here=cells.get(Vector2i(floori(x/CELL),floori(z/CELL)))
 if here==null: return high
 for id in here:
  if base[id]>from or rise[id]<=high: continue
  var m=middle[id]
  if absf(m.x-x)>spread[id] or absf(m.z-z)>spread[id]: continue
  var start=into[id]*Vector3(x,from,z)
  var down=into[id].basis*Vector3.DOWN
  var h=half[id]
  if round_shape[id]:
   if Vector2(start.x,start.z).length()<h.x and rise[id]<=from: high=maxf(high,rise[id])
   continue
  var enter=-INF
  var leave=INF
  for i in 3:
   if absf(down[i])<.0001:
    if absf(start[i])>h[i]: enter=INF
    continue
   var a=(-h[i]-start[i])/down[i]
   var b=(h[i]-start[i])/down[i]
   enter=maxf(enter,minf(a,b))
   leave=minf(leave,maxf(a,b))
  # Starting inside a shape means standing in it, not on it.
  if enter<leave and enter>=0. and enter<INF: high=maxf(high,from-enter)
 return high

# How far a straight line gets before something solid, from 0 to 1. Shapes it starts inside do not count.
func cast(from:Vector3,to:Vector3) -> float:
 var best=1.
 struck=-1
 var span=to-from
 var steps=ceili(Vector2(span.x,span.z).length()/2.)
 turn+=1
 for i in steps+1:
  var p=from+span*(float(i)/maxf(1.,steps))
  var here=cells.get(Vector2i(floori(p.x/CELL),floori(p.z/CELL)))
  if here==null: continue
  for id in here:
   if stamp[id]==turn: continue
   stamp[id]=turn
   if maxf(from.y,to.y)<base[id] or minf(from.y,to.y)>rise[id]: continue
   var a=into[id]*from
   var d=into[id].basis*span
   var h=half[id]
   var enter=0.
   var leave=best
   var axes=[0,1,2]
   if round_shape[id]:
    axes=[1]
    var c=a.x*a.x+a.z*a.z-h.x*h.x
    var q=d.x*d.x+d.z*d.z
    var b=a.x*d.x+a.z*d.z
    if q<.0001:
     if c>0.: continue
    else:
     var root=b*b-q*c
     if root<0.: continue
     enter=maxf(enter,(-b-sqrt(root))/q)
     leave=minf(leave,(-b+sqrt(root))/q)
   for k in axes:
    if absf(d[k])<.0001:
     if absf(a[k])>h[k]: leave=-1.
     continue
    var low=(-h[k]-a[k])/d[k]
    var high=(h[k]-a[k])/d[k]
    enter=maxf(enter,minf(low,high))
    leave=minf(leave,maxf(low,high))
   if enter<leave and enter>0.:
    best=enter
    struck=id
 for other in rafts:
  if other.at.origin.distance_to(from+span*.5)>other.reach+span.length()*.5: continue
  var share:float=other.solids.cast(other.back*from,other.back*to)
  if share>=best: continue
  best=share
  struck=-1
 return best
