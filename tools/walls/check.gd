extends SceneTree
# godot --headless --path . -s tools/walls/check.gd
# Buildings, landmarks and bases: shape, the boxes that can be hit, the list of ready-made
# buildings, and the sheets for walls and wear.
const Mason=preload("res://walls/mason.gd")
const Landmarks=preload("res://landmarks.gd")
const Trim=preload("res://walls/trim.gd")
const Kit=preload("res://hostile_kit.gd")
const BASES=["flak","flak_gun","sam","sam_gun","checkpoint","tower","mast","depot","pad","camp","hangar","bunker","radar","radar_gun",
 "seaplane","jet","boat","frigate","deckgun","deckgun_gun","ciws","ciws_gun","wreck_scout","wreck_plane","wreck_cargo"]

func _initialize(): call_deferred("run")

func inside_out(mesh:ArrayMesh) -> int:
 var wrong=0
 for s in mesh.get_surface_count():
  var data=mesh.surface_get_arrays(s)
  var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
  var m:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
  var index:PackedInt32Array=data[Mesh.ARRAY_INDEX]
  for i in range(0,index.size(),3):
   var a=index[i]
   var b=index[i+1]
   var c=index[i+2]
   if (v[c]-v[a]).cross(v[b]-v[a]).dot(m[a]+m[b]+m[c])<-1e-6: wrong+=1
 return wrong

func tris(mesh:ArrayMesh) -> int:
 var n=0
 for s in mesh.get_surface_count(): n+=mesh.surface_get_array_index_len(s)/3
 return n

func shapes():
 var most=0
 var boxes=0
 var n=0
 var kit=Kit.new()
 var all=[]
 for key in Mason.KEYS: all.append([key,Mason.mesh(key)])
 for key in Landmarks.KEYS: all.append([key,Landmarks.mesh(key)])
 for key in BASES: all.append([key,kit.mesh(key)])
 for pair in all:
  var mesh:ArrayMesh=pair[1]
  assert(inside_out(mesh)==0,"%s has %d faces that point inward"%[pair[0],inside_out(mesh)])
  most=maxi(most,tris(mesh))
  n+=1
  # A pilot who sees a wall can hit it, and nothing unseen stops a flight.
  if mesh.has_meta("blocks"):
   var around=mesh.get_aabb().grow(.12)
   for box in mesh.get_meta("blocks"):
    assert(around.encloses(box),"%s %s outside %s"%[pair[0],box,around])
    boxes+=1
 assert(most<16000,str(most))
 print("PASS %d buildings, landmarks and bases with every face outward, %d boxes to hit, at most %d triangles"%[n,boxes,most])

# Guns and crew stand where hostiles.gd expects them.
func seats():
 var kit=Kit.new()
 var H=preload("res://hostiles.gd")
 var n=0
 for key in H.KINDS:
  var spec:Dictionary=H.KINDS[key]
  if not spec.has("muzzle") or not BASES.has(key): continue
  var at:Vector3=spec.muzzle
  var mesh:ArrayMesh=kit.mesh(key+"_gun") if BASES.has(key+"_gun") else kit.mesh(key)
  # Somewhere close to where the shot leaves there is something to fire it.
  var near=INF
  for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: near=minf(near,v.distance_to(at))
  assert(near<1.05,"%s fires %.2f m from its barrel"%[key,near])
  n+=1
 assert(n>=8,str(n)) # The helicopters are in tools/aero.
 print("PASS shots leave the barrels of %d kinds of base, aircraft and ship"%n)

func sheets():
 var age:Image=load("res://walls/age.webp").get_image()
 if age.is_compressed(): age.decompress()
 age.convert(Image.FORMAT_RGBA8)
 assert(age.get_size()==Vector2i(1024,1024))
 var n=1024
 var names=["peeling","rust runs","cracks","grime"]
 for c in 4:
  var low=1.
  var high=0.
  var seam=0.
  var inner=0.
  for i in range(0,n,4):
   var v=age.get_pixel(i,(i*7)%n)[c]
   low=minf(low,v)
   high=maxf(high,v)
   seam+=absf(age.get_pixel(0,i)[c]-age.get_pixel(n-1,i)[c])+absf(age.get_pixel(i,0)[c]-age.get_pixel(i,n-1)[c])
   inner+=absf(age.get_pixel(500,i)[c]-age.get_pixel(501,i)[c])+absf(age.get_pixel(i,500)[c]-age.get_pixel(i,501)[c])
  assert(high-low>.3,"%s %.2f to %.2f"%[names[c],low,high])
  assert(seam<inner*2.5+3.,"%s shows a seam, %.1f against %.1f"%[names[c],seam,inner])
 for file in ["skin","bump"]: assert(load("res://walls/%s.webp"%file) is TextureLayered)
 for coat in Mason.coats():
  for name in ["age","skin","bump","wear"]: assert(coat.get_shader_parameter(name)!=null,name)
 print("PASS peeling paint, rust runs, cracks and grime in one sheet without seams")

func world():
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 var used={}
 var ages={}
 for node in root.find_children("*","MeshInstance3D",true,false): if node.mesh: used[node.mesh]=true
 for key in Mason.stock: if not Mason.KEYS.has(key): print("MISSING in Mason.KEYS: ",key)
 assert(Mason.stock.size()==Mason.KEYS.size(),"buildings are shaped while the game starts")
 for key in Mason.KEYS: assert(used.has(Mason.stock[key]),"no building uses %s"%key)
 assert(Landmarks.stock.size()==Landmarks.KEYS.size())
 # Rubble only appears once something has come down. tools/demolition/check.gd looks after it.
 for key in Landmarks.KEYS: if key not in ["rubble","rubble_b","rubble_light","spill"]: assert(used.has(Landmarks.stock[key]),"nothing uses %s"%key)
 print("PASS %d buildings and %d landmarks come ready-made and all of them stand somewhere"%[Mason.KEYS.size(),Landmarks.KEYS.size()])
 # Roofs: where the pilot is told there is a roof, there is one in the picture at that height.
 var n=0
 var towns=[g.citadel,g.full_world.district]
 for town in g.full_world.network.blocks.values(): if not towns.has(town): towns.append(town)
 var rays={}
 var worst=0.
 for node in root.find_children("*","MeshInstance3D",true,false):
  if node.mesh==null or not node.mesh.has_meta("blocks") or not Mason.stock.values().has(node.mesh): continue
  if not rays.has(node.mesh): rays[node.mesh]=node.mesh.generate_triangle_mesh()
  for box in node.mesh.get_meta("blocks"):
   var top:Vector3=box.get_center()+Vector3.UP*box.size.y*.5
   var hit:Dictionary=rays[node.mesh].intersect_ray(Vector3(top.x,60.,top.z),Vector3.DOWN)
   assert(not hit.is_empty(),str(node.name,box))
   worst=maxf(worst,top.y-hit.position.y)
   assert(top.y-hit.position.y<1.2,"%s %s is %.2f m above what is drawn"%[Mason.stock.find_key(node.mesh),box,top.y-hit.position.y])
   n+=1
 var roofs=0
 for town in towns:
  for i in town.buildings.size():
   var box:AABB=town.buildings[i]
   var roof:AABB=g.roof_at(Vector2(box.get_center().x,box.get_center().z),0.)
   assert(roof.size!=Vector3.ZERO and roof.end.y<box.end.y+3.5 and roof.end.y>box.end.y-7.,str(roof,box))   # Stairs may end in a hut on top.
   roofs+=1
 assert(roofs>100 and n>=roofs,str(roofs," ",n))
 print("PASS %d roofs to land on, at most %.2f m from what is drawn"%[roofs,worst])
 g.queue_free()

func run():
 shapes()
 seats()
 sheets()
 world()
 await process_frame
 quit()
