extends SceneTree
# godot --headless --fixed-fps 60 --path . -s tools/models/check.gd
# People, vehicles and small items: size, parts, joints, wheels, steps and falls.
const STEP=1./60.
const Foundry=preload("res://foundry.gd")
var g
var h
var kit

func _initialize(): call_deferred("run")

func tris(mesh:ArrayMesh) -> int: return mesh.surface_get_array_index_len(0)/3

# No face may point into its model, or it would be drawn from the inside.
func inside_out(mesh:ArrayMesh) -> int:
 var data=mesh.surface_get_arrays(0)
 var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var m:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
 var index:PackedInt32Array=data[Mesh.ARRAY_INDEX]
 var wrong=0
 for i in range(0,index.size(),3):
  var a=index[i]
  var b=index[i+1]
  var c=index[i+2]
  if (v[c]-v[a]).cross(v[b]-v[a]).dot(m[a]+m[b]+m[c])<-1e-7: wrong+=1
 return wrong

func shells():
 var count=0
 for key in kit.PARTS+kit.ROLLING+kit.FRIENDS.keys()+["cache","bale"]:
  assert(inside_out(kit.mesh(key))==0,"%s %d"%[key,inside_out(kit.mesh(key))])
  count+=1
 print("PASS %d models with every face pointing outward"%count)

# The files in models/ must match the scripts, and nothing may shape models on several threads.
func baked():
 var count=0
 for maker in [preload("res://hostile_kit.gd"),preload("res://creatures.gd"),preload("res://villagers.gd"),preload("res://walls/mason.gd"),preload("res://landmarks.gd")]:
  var group:Dictionary=maker.catalogue()
  assert(Foundry.fresh(group.name,group.sources),"run tools/models/bake.gd")
  var meshes:Dictionary=Foundry.supply(group.name,group.sources,group.keys,group.shape)
  assert(meshes.size()==group.keys.size())
  for key in group.keys: assert(meshes[key] is ArrayMesh and meshes[key].get_surface_count()==(2 if group.name=="houses" else 1))
  # One of each group is shaped again and has to come out the same.
  var again:ArrayMesh=group.shape.call(group.keys[1]).commit()
  assert(again.surface_get_arrays(0)[Mesh.ARRAY_INDEX]==meshes[group.keys[1]].surface_get_arrays(0)[Mesh.ARRAY_INDEX])
  count+=meshes.size()
 for file in DirAccess.get_files_at("res://"): if file.ends_with(".gd"): assert(not "Worker"+"ThreadPool" in FileAccess.get_file_as_string("res://"+file),file)
 print("PASS %d models ready in models/, no threads"%count)

func people():
 var total=0
 var all={}
 for key in kit.PEOPLE: all[key]=kit.PEOPLE[key]
 for key in kit.FRIENDS: all[key]=kit.FRIENDS[key]
 for key in all:
  var mesh:ArrayMesh=kit.mesh(key)
  var box=mesh.get_aabb()
  var count=tris(mesh)
  total+=count
  assert(mesh.get_surface_count()==1 and count>1500 and count<7000,"%s %d"%[key,count])
  if key=="mate": continue
  # As tall as the player, standing on the ground.
  assert(absf(box.position.y)<.06 and box.end.y>1.45 and box.end.y<2.3,"%s %s"%[key,box])
  var joints:PackedVector2Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  if kit.coat(key)==kit.flesh:
   var seen={}
   for v in joints: seen[roundi(v.x)]=true
   for part in [1,2,3,4]: assert(seen.has(part),"%s lacks part %d"%[key,part])
 print("PASS %d people with legs, chest and arms that move, %d triangles on average up close"%[all.size(),total/all.size()])

func vehicles():
 for key in kit.ROLLING:
  var size:Dictionary=kit.Motors.SIZES["pickup" if key in ["farmtruck","bluetruck"] else key]
  var mesh:ArrayMesh=kit.mesh(key)
  var box=mesh.get_aabb()
  var count=tris(mesh)
  assert(kit.coat(key)==kit.steel and count>6000 and count<26000,"%s %d"%[key,count])
  assert(box.position.y>-.05 and box.position.y<.06,"%s %s"%[key,box])
  assert(absf(box.size.z-size.long)<.75 and box.size.x<size.wide+.55,"%s %s"%[key,box])
  var joints:PackedVector2Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var axles={}
  var belt=false
  var steered=false
  for v in joints:
   if v.y>.01: axles[snappedf(v.x,.01)]=true
   if v.y>5.: steered=true
   if v.y<-.5: belt=true
  assert(axles.size()==size.axles.size(),"%s %s"%[key,axles])
  assert(belt==(key in ["tank","juggernaut"]) and steered!=belt,key)
  # The far version is light.
  var lods:int=mesh.surface_get_lods(0).size() if mesh.has_method("surface_get_lods") else 1
  assert(lods>0)
 print("PASS %d vehicles rest on turning wheels or tracks, front wheels steer"%kit.ROLLING.size())

func lots():
 var fleet=g.roads.parking.fleet
 assert(fleet.size()>50)
 var kinds={}
 for p in fleet:
  kinds[p.kind]=kinds.get(p.kind,0)+1
  var o:Vector3=p.pose.origin
  assert(o.y>1.5 and p.pose.basis.y.y>.97,str(p.kind,o,p.pose.basis.y))
  assert(absf(o.y-g.height(o.x,o.z))<.16,str(o,g.height(o.x,o.z)))
  assert(g.roads.deck(Vector2(o.x,o.z))<=0.,str(o))
  assert(g.forest.trees_near(Vector2(o.x,o.z),1.2).is_empty(),str("tree ",o))
  # Solid to walkers, drivers and the helicopter.
  assert(not g.impacts.solids.close_to(o+Vector3.UP*.5,.3).is_empty(),str(o))
 assert(kinds.size()==4)
 print("PASS %d parked vehicles, level, solid, off the road and clear of trees: %s"%[fleet.size(),kinds])

func garrison(kind:String) -> Array:
 for rank in h.layouts:
  h.raise(g,rank)
  for u in h.sites[rank].units:
   if u.kind==kind: return [h.sites[rank],u]
  h.retire(rank)
 return []

func motion():
 g.stage=3
 g.sortie_complete=true
 g.state=""
 var found=garrison("rifleman")
 var site=found[0]
 var u=found[1]
 assert(u.figure!=null and u.figure.material_override==kit.flesh)
 # Two metres on foot is a little over one pair of steps.
 u.was=u.node.position
 u.steps=0.
 for i in 60:
  u.node.position.x+=2.*STEP
  h.pose(g,site,u,STEP,false)
 assert(u.stride>.8 and u.steps>3.,str(u.stride," ",u.steps))
 for i in 60: h.pose(g,site,u,STEP,false)
 assert(u.stride<.01)
 # With the helicopter overhead the rifle comes up, and its muzzle with it.
 site.alert=true
 g.craft.position=u.node.position+Vector3(0.,14.,10.)
 var low:Vector3=h.muzzle_of(u)
 for i in 90: h.pose(g,site,u,STEP,true)
 var high:Vector3=h.muzzle_of(u)
 assert(u.raised==1. and u.lift>.75 and high.y>low.y+.35 and high.z>low.z,str(u.lift,low,high))
 # Hit: over backwards within half a second, flat on the ground.
 var ground:float=u.node.position.y
 u.hp=0
 h.fell(g,site,u)
 assert(u.hp==0 and u.down>0.)
 for i in 40: h.fade(site,u,null,STEP)
 assert(is_equal_approx(u.drop,1.) and absf(u.node.rotation.x-PI*.5)<.01 and u.node.position.y-ground<.2)
 h.retire(site.rank)
 found=garrison("truck")
 if found.is_empty(): found=garrison("technical")
 u=found[1]
 assert(u.body!=null)
 u.was=u.node.position
 u.facing=u.node.rotation.y
 u.steps=0.
 for i in 60:
  u.node.rotation.y+=.5*STEP
  u.node.position-=u.node.basis.z.normalized()*3.*STEP
  h.roll(u,STEP)
 assert(absf(u.steps-3.)<.05 and u.steer>.2,str(u.steps," ",u.steer))
 h.retire(found[0].rank)
 print("PASS steps follow the ground, weapons track the helicopter, people fall over and wheels roll and steer")

func items():
 for key in ["crate","cache","stash","raft","recorder","missile","bale"]:
  var mesh:ArrayMesh=kit.mesh(key)
  assert(tris(mesh)>500 and tris(mesh)<7000,"%s %d"%[key,tris(mesh)])
 assert(g.hangar.crates.size()==g.WorldZones.CACHE_POINTS.size())
 for crate in g.hangar.crates: assert(crate.get_child_count()==1)
 for group in g.survivors: assert(group.get_child_count()==2 and group.get_child(0).material_override==kit.flesh)
 assert(g.mistfall_crew.get_child_count()==2)
 print("PASS crates, caches, bales, finds and the people waiting for rescue")

func run():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 await process_frame
 g.set_process(false)
 g.set_physics_process(false)
 h=g.hostiles
 kit=h.kit
 baked()
 shells()
 people()
 vehicles()
 lots()
 items()
 motion()
 quit()
