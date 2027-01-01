extends SceneTree

# Plants near and far: no gap and no jump between the models and the pictures, smooth loading,
# and the graphics test.
const Garden=preload("res://flora/garden.gd")
var g
var f

func _initialize(): call_deferred("check")

func check():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.preferences.path=""
 g.camera_settings_path=""
 root.add_child(g)
 g.set_process(false)
 f=g.forest
 models()
 distance()
 flight()
 fall()
 meadow()
 survey()
 g.queue_free()
 await process_frame
 await process_frame
 quit()

func models():
 var most=0
 for s in Garden.NAMES.size():
  var last=INF
  for tier in Garden.TIERS:
   var mesh=Garden.mesh(s,tier)
   var arrays=mesh.surface_get_arrays(0)
   var count=arrays[Mesh.ARRAY_INDEX].size()/3 if arrays[Mesh.ARRAY_INDEX] else arrays[Mesh.ARRAY_VERTEX].size()/3
   assert(count<=last and count>0,str(Garden.NAMES[s],tier))
   last=count
   most=maxi(most,count)
   if s>=Garden.ROCKS: continue
   # Cards carry a rank. A lighter model holds the lowest ranks only.
   var extra:PackedByteArray=arrays[Mesh.ARRAY_CUSTOM0]
   var highest=0.
   for i in range(6,extra.size(),8): highest=maxf(highest,extra.decode_half(i))
   assert(highest<=Garden.SHARES[tier]+.01,str(Garden.NAMES[s],tier,highest))
  assert(Garden.mesh(s,0).get_aabb().size.y>Garden.SPANS[s]*.55)
 assert(most<4000)
 for s in Garden.TREES:
  assert(Garden.FRAMES[s].x>Garden.SPANS[s]*.4)
 print("PASS ",Garden.NAMES.size()," plants and boulders in three weights, at most ",most," triangles")

func distance():
 for level in 4:
  f.set_level(level)
  var band:Vector2=f.BAND*f.spread_scale
  for start in [f.full,f.full*.62]:
   for j in 2400:
    var d=j*.1
    # The list in use holds every card the shader draws, from wherever the camera moved since.
    for drift in [-3.4,0.,3.4]:
     var held=Garden.SHARES[f.tier_at(maxf(0.,d+drift),start)]
     assert(held+.001>=minf(1.,f.share_at(d,start)),str(level," ",d," ",held))
  assert(band.x>f.full*1.4 and f.limit>band.y*3.)
  f.stream(g,Vector3(-1700.,90.,-1700.),1000)
  # Blocks without pictures lie wholly inside the reach of the models, and the squares reach past it.
  var eye=f.watched
  for key in f.blocks:
   var node=f.blocks[key]
   if node==null or node.layers!=0: continue
   for item in f.decode(key*2): assert(item[0].origin.distance_to(eye)<band.x+4.)
  for i in 32:
   var p=Vector2(eye.x,eye.z)+Vector2.from_angle(TAU*i/32.)*band.y
   assert(f.sectors.has(Vector2i((p/f.SIDE).floor())),str(level,i))
   p=Vector2(eye.x,eye.z)+Vector2.from_angle(TAU*i/32.)*f.limit*.97
   assert(f.blocks.has(Vector2i((p/f.SIDE/f.BLOCK).floor())))
 f.set_level(2)
 print("PASS leaf cards, models and far pictures meet without a gap on all four levels")

# 64 m/s is faster than any aircraft. One small job each frame must keep up.
func flight():
 var eye=Vector3(-2600.,130.,-2400.)
 f.stream(g,eye,1000)
 var worst=0
 for i in 600:
  eye+=Vector3(.8,0.,.6)*64./60.
  var t=Time.get_ticks_usec()
  f.stream(g,eye,1)
  worst=maxi(worst,Time.get_ticks_usec()-t)
  for k in 24:
   var p=Vector2(eye.x,eye.z)+Vector2.from_angle(TAU*k/24.)*f.BAND.x
   assert(f.sectors.has(Vector2i((p/f.SIDE).floor())),str(i))
   p=Vector2(eye.x,eye.z)+Vector2.from_angle(TAU*k/24.)*(f.limit-90.)
   assert(f.blocks.has(Vector2i((p/f.SIDE/f.BLOCK).floor())),str(i))
 assert(f.growing.size()<40)
 var count=f.get_child_count()
 for i in 300:
  eye+=Vector3(-.8,0.,-.6)*64./60.
  f.stream(g,eye,1)
 assert(f.get_child_count()<count+60)
 print("PASS flight at 64 m/s with every tree in place, slowest frame ",worst," us here")

func fall():
 var at=Vector2(-1700.,-1700.)
 f.stream(g,Vector3(at.x,60.,at.y),1000)
 var item=f.trees_near(at,30.)[0]
 var key=Vector2i((Vector2(item[0].origin.x,item[0].origin.z)/f.SIDE).floor())
 var block=Vector2i((Vector2(key)/f.BLOCK).floor())
 var far:int=f.blocks[block].multimesh.instance_count
 f.drop(g,item,Vector3.RIGHT)
 assert(not item in f.sectors[key] and f.blocks[block].multimesh.instance_count==far-1)
 assert(f.falling.size()==1 and f.falling[0].node.multimesh.instance_count==1)
 for i in 400: f.settle(g,1./60.)
 assert(f.falling[0].landed)
 f.stream(g,Vector3(1300.,160.,-3600.),1000)
 f.stream(g,Vector3(at.x,60.,at.y),1000)
 assert(not f.sectors[key].any(func(o): return o[0]==item[0]) and f.blocks[block].multimesh.instance_count==far-1)
 var stones=f.trees_near(at,130.,true).size()-f.trees_near(at,130.).size()
 assert(stones>0)
 print("PASS a felled tree stays down, near and far, and ",stones," boulders stay put")

func meadow():
 var m=g.meadow
 var spot=Vector3(-1700.,31.,-1700.)
 m.stream(g,spot,1000)
 assert(m.cells.size()==49 and m.pool.is_empty())
 var first=m.center
 var count=m.cells[first].turf.multimesh.visible_instance_count
 var place=m.cells[first].turf.multimesh.get_instance_transform(0)
 assert(count>0)
 m.stream(g,spot+Vector3(300.,0.,0.),1000)
 m.stream(g,spot,1000)
 assert(m.cells[first].turf.multimesh.visible_instance_count==count and m.cells[first].turf.multimesh.get_instance_transform(0)==place)
 # Crops stand in rows. The ground shader draws the same fields from the same numbers.
 var Soil=preload("res://land/soil.gd")
 var crops=0
 var kinds={}
 for j in 4000:
  var p=Vector2(900.,-1700.)+Vector2(j%80,j/80)*13.7
  var field=Soil.field_at(p)
  kinds[snappedf(field.x,.1)]=kinds.get(snappedf(field.x,.1),0)+1
  if field.y<5.: continue
  var q:Vector2=p+Soil.to_row(p)
  assert(Soil.field_at(q).z<.01 and p.distance_to(q)<=Soil.ROW*.5+.01,str(p))
  crops+=1
 assert(kinds.size()==3 and kinds.values().min()>300,str(kinds))
 var text=FileAccess.get_file_as_string("res://land/fields.gdshaderinc")
 for part in ["mat2(vec2(%.4f,%.4f)"%[cos(Soil.PLOUGH),sin(Soil.PLOUGH)],"FIELD=vec2(%.1f,%.1f)"%[Soil.FIELD.x,Soil.FIELD.y],"6.2831853/%.2f"%Soil.ROW]:
  assert(part.replace(".0,",".,").replace(".0)",".)").replace("vec2(0.","vec2(.").replace(",0.",",.") in text,part)
 print("PASS repeatable grass, and ",crops," places in fields with their rows")

func survey():
 var tap=InputEventScreenTouch.new()
 tap.pressed=true
 tap.position=g.settings_button_rect().get_center()
 g._input(tap)
 g.preferences.select_tab(1)
 tap.position=g.preferences.test_rect(g).get_center()
 var mine=g.preferences.values.duplicate()
 g._input(tap)
 var b=g.benchmark
 assert(b and g.state=="GROVE TEST" and not g.is_physics_processing())
 for i in 4:
  assert(b.phase==i and g.preferences.quality()==i and f.level==i and Engine.max_fps==0)
  for k in 5: b.pose(g,k*.2)
  assert(f.sectors.size()>10)
  b.samples=[16.,16.,16.,16.5] if i<3 else [24.,25.,24.,24.]
  b.finish(g,(.0645 if i<3 else .097))
  g.hud.queue_redraw()
 assert(b.phase==4 and b.rows.size()==4 and g.preferences.values==mine)
 assert(b.choose(60.)==2 and b.choose(30.)==3)
 b.best=b.choose(60.)
 assert("HIGH" in b.advice())
 assert(not b.use_button(g).intersects(b.leave_button(g)) and b.use_button(g).end.y<g.hud.size.y)
 for i in 4: b.rows[i][0]=20.
 assert(b.choose(60.)==0)
 b.best=0
 assert("LOW" in b.advice())
 print("PASS graphics test on all four levels, its advice, and your own settings afterwards")
