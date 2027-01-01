extends SceneTree
# Rounds stop at walls and trunks, buildings take damage, small ones come down, fires run.
# godot --headless --fixed-fps 60 -s tools/demolition/check.gd
const STEP=1./60.
var g
var d
var b

func _initialize(): call_deferred("run")

func hover(p:Vector3,high:float):
 g.craft.position=Vector3(p.x,g.atmosphere.ground_at(Vector2(p.x,p.z))+high,p.z)
 g.speed=Vector3.ZERO
 g.craft.reset_physics_interpolation()
 g.full_world.refresh(g.craft.position,25)
 g.forest.stream(g,g.craft.position,10000)
 g.meadow.stream(g,g.craft.position,100)

func live(seconds:float):
 for i in ceili(seconds/STEP): b.advance(g,STEP)

# A building of this kind, and a point in front of the wall that faces +Z.
func find(prefix:String,small:bool) -> Array:
 var solids=g.impacts.solids
 var seen={}
 for id in solids.owner.size():
  var node=solids.owner[id]
  if node==null or seen.has(node) or not node.has_meta("piece") or not node.get_meta("piece").begins_with(prefix): continue
  seen[node]=true
  var site=d.site_of(g,node)
  if site==null or site.small!=small or site.harm>0.: continue
  var middle:Vector3=node.global_transform*site.box.get_center()
  var y:float=g.atmosphere.ground_at(Vector2(middle.x,middle.z))+2.
  var out=node.global_basis.z.normalized()
  var from=Vector3(middle.x,y,middle.z)+out*(site.box.size.z*.5+16.)
  hover(from,2.)
  if d.stop(g,from,Vector3(middle.x,y,middle.z),true).site==site: return [site,from,Vector3(middle.x,y,middle.z)]
 assert(false,"no free %s"%prefix)
 return []

func rounds():
 var f=find("house",true)
 var site=f[0]
 # Both kinds of round end on the wall itself, never behind it.
 for heavy in [true,false]:
  var met=d.stop(g,f[1],f[2],heavy)
  assert(met.site==site and met.tree==null and met.hard)
  var local:Vector3=site.node.global_transform.affine_inverse()*met.p
  assert(absf(local.z)>site.box.size.z*.25 and absf(local.z)<site.box.end.z+1.2,str(local))
  assert(met.out.dot(f[1].direction_to(f[2]))<0.)
 # Clear air stays clear, and open ground is hit where it was aimed.
 var sky=d.stop(g,f[1]+Vector3.UP*60.,f[1]+Vector3(40.,60.,0.),true)
 assert(not sky.has("hard") and sky.p==f[1]+Vector3(40.,60.,0.))
 # Trunks stop rounds, and crowns stop rockets.
 hover(Vector3(-1620.,0.,-1500.),8.)
 var tree=null
 for item in g.forest.trees_near(Vector2(-1620.,-1500.),38.): if g.forest.trunk(item).y>7.: tree=item
 var base:Vector3=tree[0].origin
 var size:Vector2=g.forest.trunk(tree)
 var met=d.stop(g,base+Vector3(6.,1.2,0.),base+Vector3(-6.,1.2,0.),false)
 assert(met.tree!=null)
 var crown=base+Vector3.UP*size.y*.8
 var lone=g.forest.pierce(Vector3(20.,size.y*.8,0.),Vector3(-40.,0.,0.),2.,size.y*.5,size.y)
 assert(is_equal_approx(lone,.45),str(lone))
 assert(d.stop(g,crown+Vector3(14.,6.,0.),crown+Vector3(-4.,-2.,0.),true).tree!=null)
 print("PASS rounds end on the first wall, trunk or crown in their way")

func wounds():
 var f=find("flats",false)
 var site=f[0]
 var before=site.node.get_surface_override_material(0)
 var met=d.stop(g,f[1],f[2],true)
 b.detonate(g,met.p+met.out*.3,3.6,8)
 assert(site.harm>=7. and site.wounds.size()==1 and site.wounds[0].w>1.5,str(site.wounds))
 var mat=site.node.get_surface_override_material(0)
 assert(mat!=before and mat.shader==before.shader and before.get_shader_parameter("wound_count")==null)
 assert(mat.get_shader_parameter("wound_count")==1 and mat.get_shader_parameter("wounds").size()==d.WOUNDS)
 # Rounds only chip it, and marks close together share a place in the list.
 var harm=site.harm
 var side=site.node.global_basis.x.normalized()
 for i in 30: d.nick(g,d.stop(g,f[1]+side*(3.+.02*i),f[2]+side*(3.+.02*i),false),f[1].direction_to(f[2]))
 assert(site.harm>harm and site.harm<harm+5. and site.wounds.size()<=3 and site.wounds.any(func(w): return w.w<0.),str(site.wounds))
 # A long barrage fills the list and no more, blackens the block, and leaves it standing.
 for i in 60:
  var at=f[1]+side*randf_range(-4.,4.)+Vector3.UP*randf_range(0.,7.)
  var hit=d.stop(g,at,at+f[1].direction_to(f[2])*22.,true)
  if hit.site!=null: b.detonate(g,hit.p+hit.out*.3,3.6,8)
 assert(site.wounds.size()<=d.WOUNDS and site.wounds.all(func(w): return w.w>0. and w.w<4.))
 assert(mat.get_shader_parameter("wrecked")>.9 and not site.down and site.clock<0. and site.node.visible)
 assert(d.spills.size()<=d.SPILLS and not d.spills.is_empty())
 live(30.)
 assert(site.node.visible and g.roof_at(Vector2(f[2].x,f[2].z)).size.y>0.)
 print("PASS holes, bullet marks and soot on large blocks, which stay up")

func falls():
 for kind in ["house","hall","barn","shed"]:
  var f=find(kind,true)
  var site=f[0]
  var flat=Vector2(f[2].x,f[2].z)
  var roofed:bool=g.roof_at(flat).size.y>0.
  var solids=g.impacts.solids
  assert(solids.cast(f[1],f[2])<1.)
  var count=0
  while site.clock<0. and count<8:
   var met=d.stop(g,f[1],f[2],true)
   b.detonate(g,met.p+met.out*.3,3.6,8)
   count+=1
  assert(count>=(1 if kind in ["barn","shed"] else 2) and count<=6,"%s took %d"%[kind,count])
  # The way is free at once, and only a low heap is left.
  assert(solids.top(flat.x,flat.y,f[2].y+40.)<f[2].y+1.,str(solids.top(flat.x,flat.y,f[2].y+40.)-f[2].y))
  assert(g.roof_at(flat).size.y==0.,"%s %s"%[kind,roofed])
  live(2.)
  assert(site.down and not site.node.visible and site.heap.visible and site.heap.scale.x>.05)
  assert(d.fallen(flat))
  # Nothing more happens to a ruin.
  var harm=site.harm
  b.detonate(g,f[2],3.6,8)
  assert(site.harm==harm)
 # What a mission needs never falls.
 for node in g.impacts.solids.owner:
  if node==null or not node.has_meta("piece"): continue
  if node.get_meta("piece") in ["operations","helipad","platform","ledge","relay","dispatch","crane","lighthouse"]: assert(not d.site_of(g,node).small)
 print("PASS houses, halls, barns and sheds come down, leave rubble and clear the way")

func people():
 var f=find("house",true)
 var site=f[0]
 var folk=g.townsfolk
 var lot=null
 for l in g.full_world.network.lots: if Vector2(l[1],l[2]).distance_to(Vector2(f[2].x,f[2].z))<3.: lot=l
 assert(lot!=null)
 var person=folk.Person.new()
 person.node=MeshInstance3D.new()
 folk.add_child(person.node)
 person.p=Vector3(lot[1],f[2].y,lot[2])+site.node.global_basis.z*site.box.size.z*.5
 person.street=0
 person.doing="inside"
 person.shelter=lot
 person.node.hide()
 folk.people.append(person)
 d.collapse(g,site)
 assert(person.doing=="run" and person.node.visible and person.shelter!=lot)
 assert(Vector2(person.p.x-lot[1],person.p.z-lot[2]).length()>site.box.size.x*.5)
 folk.people.erase(person)
 person.node.queue_free()
 live(3.)
 print("PASS people leave a house before it falls and hide elsewhere")

func trees():
 b.reset()
 hover(Vector3(-1620.,0.,-1500.),8.)
 var f=g.forest
 var big=f.trees_near(Vector2(-1620.,-1500.),38.).filter(func(item): return f.trunk(item).y>6.)
 assert(big.size()>=3)
 # Nothing is left over from the blasts before.
 for old in f.falling: old.node.queue_free()
 f.falling.clear()
 # Rounds wear a trunk through.
 var tree=big[0]
 var count=0
 while not f.downed.has(f.tag(tree)) and count<80:
  f.chip(g,tree,1.,Vector3.RIGHT)
  count+=1
 assert(count>=6 and count<=40,str(count))
 # A burning tree stands, chars, falls and lights the ground.
 tree=big[1]
 b.climb(g,f.torch(g,tree,Vector3.RIGHT,3.))
 var entry=f.falling[-1]
 entry.embers={"order":9,"run":false}
 assert(entry.lit and f.burning()==1 and b.fires.filter(func(x): return x.tree==entry).size()==3)
 live(2.)
 assert(not entry.landed and entry.angle==0. and entry.scorch>.15)
 var high=b.fires[-1].p.y
 live(4.)
 assert(entry.landed and b.fires.filter(func(x): return x.tree==entry)[-1].p.y<high-1.)
 assert(b.fires.any(func(x): return x.order==9))
 live(12.)
 assert(entry.scorch==1. and is_instance_valid(entry.node))
 live(20.)
 assert(f.falling.is_empty())
 print("PASS gunfire fells trees, and burning ones char, fall and spread the fire")

func wildfire():
 var reach={}
 for run in [false,true]:
  var far=0.
  for n in 3:
   b.reset()
   g.meadow.scars.clear()
   b.random.seed=40+n
   var at=Vector3(-2434.,0.,-4709.)
   hover(at,40.)
   at.y=g.atmosphere.ground_at(Vector2(at.x,at.z))
   var fire=b.kindle(g,at,1.3,8.,0)
   if run: b.let_run(g,fire)
   assert(fire.run==run)
   for i in 90*60:
    if b.fires.is_empty(): break
    b.advance(g,STEP)
    assert(b.fires.size()<=(b.WIDE if run else b.CAP) and g.forest.burning()<=b.TORCHES)
    for x in b.fires: far=maxf(far,Vector2(x.p.x-at.x,x.p.z-at.z).length())
   assert(b.fires.is_empty(),"a fire must go out")
  reach[run]=far
 assert(reach[true]>45. and reach[true]<160. and reach[false]<25.,str(reach))
 # Green land and rain hold it.
 var wet=Vector3(-140.,0.,-160.)
 hover(wet,20.)
 var damp=b.kindle(g,wet,1.3,8.,0)
 b.let_run(g,damp)
 assert(not damp.run)
 b.reset()
 print("PASS a fire that gets away runs %d m before the wind and burns out, others stay within %d m"%[reach[true],reach[false]])

func run():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 g.stage=3
 g.sortie_complete=true
 g.state=""
 d=g.demolition
 b=g.blaze
 seed(7)
 rounds()
 wounds()
 falls()
 people()
 trees()
 wildfire()
 g.queue_free()
 await process_frame
 quit()
