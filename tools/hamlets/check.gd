extends SceneTree

# The small places along the roads and in the forest, and the paint on the walls:
# they stand on free ground, suit their region, keep trees away, light up at night and stay rare.
# Run: godot --headless --fixed-fps 60 -s tools/hamlets/check.gd
const Hamlets=preload("res://hamlets.gd")
const Sites=preload("res://hamlet_sites.gd")
const Paint=preload("res://graffiti_sites.gd")
const Finder=preload("res://tools/graffiti/find.gd")
const WET=["kampung","warung","shrine","hut"]
const DRY=["pueblo","taqueria","rancho","stand"]
var g
var f

func _initialize(): call_deferred("run")

func run():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 g.state=""
 f=g.forest
 places()
 people()
 clearings()
 evening()
 paint()
 g.queue_free()
 await process_frame
 print("DONE")
 quit()

static func flat(p:Vector3) -> Vector2: return Vector2(p.x,p.z)

func places():
 var sums={}
 assert(g.hamlets.places.size()==Sites.LIST.size() and Sites.LIST.size()>=70)
 for i in Sites.LIST.size():
  var p=g.hamlets.places[i]
  var at=flat(p.center)
  sums[p.kind]=sums.get(p.kind,0)+1
  var land:int=f.biome(at,p.center.y,0.)
  # Thatch and shrines on the wet side, painted plaster on the dry one.
  assert(p.kind in (WET if land in [f.COAST,f.DELTA,f.RAINFOREST] else DRY),"%s at %s stands in landscape %d"%[p.kind,at,land])
  assert(p.center.y>1.5 and g.WorldZones.FOOTPRINT.has_point(at))
  # Nothing stands on a road. Huts are far from any.
  var half:Vector2=Hamlets.SIZES[p.kind][0]
  for x in [-1.,-.5,0.,.5,1.]:
   for z in [-1.,0.,1.]:
    var q=flat(p.frame*Vector3(x*half.x,0.,z*half.y))
    assert(g.roads.deck(q)<=0.,"%s at %s reaches a road"%[p.kind,at])
  for op in g.operations.ops: if op.o.kind!="boat": assert(at.distance_to(Vector2(op.center.x,op.center.z))>op.radius+30.,"%s stands inside %s"%[at,op.o.id])
  for j in i: assert(at.distance_to(flat(g.hamlets.places[j].center))>120.)
 for kind in WET+DRY: assert(sums.get(kind,0)>=3,"only %d of %s"%[sums.get(kind,0),kind])
 print("PASS ",Sites.LIST.size()," small places in their own regions, off the roads and clear of missions: ",sums)

func people():
 var homes=g.townsfolk.places.filter(func(p): return p.kind=="hamlet")
 assert(homes.size()==g.hamlets.places.size() and homes.all(func(p): return p.folk>0))
 print("PASS somebody lives at each of them")

# A palm may shade a yard, but no trunk comes up through a house, a wall or a table.
func clearings():
 var looked=0
 var hits=[]
 for p in g.hamlets.places:
  var half:Vector2=Hamlets.SIZES[p.kind][0]
  # The forest only loads round the player, so read the planted squares themselves.
  var from=Vector2i(((flat(p.center)-Vector2.ONE*half.x*1.5)/f.SIDE).floor())
  var to=Vector2i(((flat(p.center)+Vector2.ONE*half.x*1.5)/f.SIDE).floor())
  var items=[]
  for z in range(from.y,to.y+1): for x in range(from.x,to.x+1): items.append_array(f.decode(Vector2i(x,z)))
  var things=g.hamlets.get_children().filter(func(n): return n is MeshInstance3D and flat(n.position).distance_to(flat(p.center))<half.x*1.5)
  assert(things.size()>=1,"%s at %s has %d of %d things"%[p.kind,p.center,things.size(),g.hamlets.get_child_count()])
  for item in items:
   if item[2]>=f.TREE_COUNT: continue
   looked+=1
   for n in things:
    var q:Vector3=n.transform.affine_inverse()*item[0].origin
    var box:AABB=n.mesh.get_aabb().grow(f.trunk(item).x)
    if Rect2(box.position.x,box.position.z,box.size.x,box.size.z).has_point(Vector2(q.x,q.z)): hits.append("%s at %s, %.1f m"%[p.kind,flat(p.center),item[0].basis.y.length()])
 assert(looked>800)
 assert(hits.is_empty(),"%d trees stand in things: %s"%[hits.size(),hits.slice(0,12)])
 print("PASS no tree grows through a house or a wall, out of ",looked," trees around them")

func evening():
 var p=g.hamlets.places.filter(func(x): return x.lights.size()>0)[0]
 g.craft.position=p.center+Vector3.UP*20.
 g.sky.reset(12.,"clear")
 assert(g.hamlets.glows(g).is_empty())
 g.sky.reset(21.,"clear")
 assert(g.hamlets.glows(g).size()>=p.lights.size())
 print("PASS their lamps burn in the evening and not at noon")

func paint():
 var used={}
 assert(Paint.LIST.size()==g.graffiti.pieces.size() and Paint.LIST.size()<=32)
 var known=[]
 for set_name in Finder.SETS: known.append_array(Finder.SETS[set_name])
 for i in Paint.LIST.size():
  var s:Array=Paint.LIST[i]
  var at=Vector2(s[0],s[2])
  used[s[5]]=true
  assert(s.size()==7 and s[5] in known and s[5]<16 and s[4]>1. and s[4]<7. and s[6]>=0. and s[6]<=1.)
  # Rare: two in one area at most, and never the same picture twice there.
  var near=Paint.LIST.filter(func(o): return Vector2(o[0],o[2]).distance_to(at)<150.)
  assert(near.size()<=2,"%d pictures around %s"%[near.size(),at])
  assert(near.size()<2 or near[0][5]!=near[1][5])
 assert(used.size()>=12,"only %d pictures in use"%used.size())
 var sheet=load("res://graffiti.webp").get_image()
 assert(sheet.get_size()==Vector2i(2048,1024))
 # A wall takes its paint down with it.
 var node=g.graffiti.pieces.filter(func(n): return n.position.y>0. and g.roof_at(Vector2(n.position.x,n.position.z)-Vector2(n.global_basis.z.x,n.global_basis.z.z).normalized()*3.,2.).size.y>0.)
 assert(not node.is_empty())
 print("PASS ",Paint.LIST.size()," painted walls and piers, two in an area at most, ",used.size()," of 16 pictures, ",node.size()," on houses")
