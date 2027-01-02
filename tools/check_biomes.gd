extends SceneTree

# Landscapes: where each region lies, what grows there, and that no forest has holes.
const Garden=preload("res://flora/garden.gd")
const Ecology=preload("res://flora/ecology.gd")
var g
var f

func _initialize(): call_deferred("run")

func run():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.preferences.path=""
 g.camera_settings_path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 g.state=""
 f=g.forest
 shelf()
 map()
 trees()
 gaps()
 around()
 titles()
 g.queue_free()
 await process_frame
 await process_frame
 quit()

# The stored heights of the starting islands match the rules that made them.
func shelf():
 var stored=FileAccess.get_file_as_bytes("res://land/shelf.f32").to_float32_array()
 var size=g.WorldZones.GRID_SIZE
 assert(stored.size()==size.x*size.y,"run tools/land/shelf.gd")
 for i in range(0,stored.size(),37):
  var at=Vector2(i%size.x-g.WorldZones.GRID_ORIGIN.x,i/size.x-g.WorldZones.GRID_ORIGIN.y)*g.Terrain.CELL
  assert(absf(stored[i]-g.shape_height(at.x,at.y))<.001,"run tools/land/shelf.gd")
 print("PASS stored heights of the starting islands")

# Regions are wide areas with one border, not specks.
func map():
 var w=g.full_world
 var counts=[0,0,0,0,0,0,0]
 var same=0
 var land=0
 for z in w.SIZE.y:
  for x in w.SIZE.x-1:
   var i=z*w.SIZE.x+x
   if w.elevations[i]<.8 or w.elevations[i+1]<.8: continue
   land+=1
   counts[f.regions[i]]+=1
   if f.regions[i]==f.regions[i+1]: same+=1
 assert(same>land*.975,str(same," ",land))
 for i in 7: assert(counts[i]*w.CELL*w.CELL>250000.,str(Ecology.NAMES[i]," ",counts[i]))
 # The places of the missions keep the landscape of their names.
 for spot in [[Vector2(-1700,-1700),Ecology.RAINFOREST],[Vector2(1300,-3600),Ecology.RIDGE],[Vector2(-2400,-4700),Ecology.DRY],[Vector2(1500,-1400),Ecology.FARM],[Vector2(3700,-2600),Ecology.TOWN],[Vector2(-140,-160),Ecology.DELTA],[Vector2(-120,10),Ecology.FARM]]:
  var y:float=g.atmosphere.ground_at(spot[0])
  var k=f.biome(spot[0],y if spot[1]!=Ecology.DELTA else 1.,0.)
  assert(k==spot[1],str(spot," is ",k))
 print("PASS seven wide regions, in cells ",counts)

# Every planted tree belongs to its region, stands on the ground and keeps off the roads.
func trees():
 var seen=[]
 seen.resize(Garden.NAMES.size())
 seen.fill(0)
 var checked=0
 for key in f.grove:
  for item in f.decode(key):
   seen[item[2]]+=1
  if posmod(hash(key),29)!=0: continue
  var area=Rect2(Vector2(key)*f.SIDE,Vector2.ONE*f.SIDE)
  var marks=f.marks_near(g,area)
  var fixed=f.anchors.get(key,[])
  for item in f.decode(key):
   if item in fixed: continue
   var p=Vector2(item[0].origin.x,item[0].origin.z)
   var s:int=item[2]
   var ground:float=g.atmosphere.ground_at(p)
   var size:float=item[0].basis.x.length()
   assert(item[0].origin.y<ground+.03 and item[0].origin.y>ground-(.9 if s<Garden.TREES else 2.7*size+.1),str(p," ",Garden.NAMES[s]," ",item[0].origin.y-ground))
   assert(f.clear_of(g,p,marks,.3),str(p))
   if s<Garden.TREES:
    var region:int=f.biome(p,ground,f.patches.get_noise_2dv(p))
    var allowed=Ecology.TREES[region][1]+([Ecology.GIANTS[region][0]] if Ecology.GIANTS[region]!=null else [])
    if region in [Ecology.FARM,Ecology.TOWN]: allowed=allowed+[Garden.ROYAL]
    # Woods change their character: palm groves, open pine, palms round dry wells.
    for wood in Ecology.STANDS.get(region,[]): allowed=allowed+wood[2]
    assert(s in allowed,str(p," ",Garden.NAMES[s]," in ",Ecology.NAMES[region]))
   checked+=1
 for s in Garden.NAMES.size():
  if s<Garden.TREES or s>=Garden.ROCKS: assert(seen[s]>500,str(Garden.NAMES[s]," ",seen[s]))
 assert(checked>8000)
 print("PASS ",checked," of the planted trees and boulders stand right ",seen)

# Forests have no bald patches: every 120 m of rainforest and pine forest holds trees.
func gaps():
 var w=g.full_world
 var thin=0
 var blocks=0
 var least=INF
 for z in range(-51,-3):
  for x in range(-40,41):
   var middle=(Vector2(x,z)+Vector2.ONE*.5)*120.
   var whole=true
   var region=-1
   for j in 4:
    for i in 4:
     var p=(Vector2(x,z)+Vector2(i,j)/3.)*120.
     var c=Vector2i(((p-w.ORIGIN)/w.CELL).round())
     if not Rect2i(Vector2i.ZERO,w.SIZE).has_point(c): whole=false; continue
     var y:float=w.elevations[c.y*w.SIZE.x+c.x]
     var slope=absf(w.height_at(p+Vector2(8,0))-y)+absf(w.height_at(p+Vector2(0,8))-y)
     var k=f.regions[c.y*w.SIZE.x+c.x]
     if region<0: region=k
     if k!=region or y<4. or y>240. or slope>7.: whole=false
   if not whole or not region in [Ecology.RAINFOREST,Ecology.RIDGE]: continue
   if g.WorldZones.POSITIONS.any(func(pad): return Vector2(pad.x,pad.z).distance_to(middle)<130.) or middle.distance_to(w.PORT)<220. or middle.distance_to(w.CITADEL)<270.: continue
   var n=0
   for j in 3: for i in 3: n+=f.decode(Vector2i(x,z)*3+Vector2i(i,j)).filter(func(t): return t[2]<Garden.TREES).size()
   blocks+=1
   least=minf(least,n)
   if n<(150 if region==Ecology.RAINFOREST else 40): thin+=1
 assert(blocks>250 and thin<=blocks*.02,str(thin," of ",blocks," least ",least))
 print("PASS ",blocks," blocks of forest without holes, the thinnest holds ",least," trees")

# The plants around the player: same place, same plants.
func around():
 var first=[]
 for point in [Vector2(-1700,-1700),Vector2(1300,-3600),Vector2(-2400,-4700),Vector2(1500,-1400),Vector2(3600,-2700),Vector2(0,22),Vector2(-1700,-1700)]:
  f.stream(g,Vector3(point.x,g.atmosphere.ground_at(point)+14.,point.y),200)
  assert(f.pending.is_empty() and f.growing.is_empty() and f.waiting.is_empty())
  var kinds={}
  for key in f.sectors:
   for item in f.sectors[key]:
    kinds[item[2]]=kinds.get(item[2],0)+1
    if item[2]<Garden.TREES or item[2]>=Garden.ROCKS: continue
    var p=Vector2(item[0].origin.x,item[0].origin.z)
    var y:float=g.atmosphere.ground_at(p)
    assert(absf(item[0].origin.y-y)<.08 and y>.7,str(p))
  if point.x!=0.: assert(kinds.has(Garden.TUFT) and kinds.size()>=6,str(point,kinds))
  if point==Vector2(-1700,-1700):
   var poses=f.sectors[Vector2i((point/f.SIDE).floor())].map(func(t): return t[0])
   if first.is_empty(): first=poses
   else: assert(poses==first and first.size()>60)
 print("PASS bushes, ferns and grass around the player, the same on each visit")

# Crossing into a new landscape shows its name once, and never in a fight.
func titles():
 var a=g.arrivals
 var stay=func(p:Vector2,seconds:float):
  g.craft.position=Vector3(p.x,g.height(p.x,p.y)+30.,p.y)
  for i in int(seconds*60.): a.advance(g,1./60.)
 a.region=-1
 g.hostiles.notice_until=0.
 g.hostiles.rounds.clear()
 stay.call(Vector2(-1700,-1700),4.)
 assert(a.region==Ecology.RAINFOREST and a.left==0.)
 stay.call(Vector2(-2400,-4700),1.5)
 assert(a.region==Ecology.RAINFOREST)
 stay.call(Vector2(-2400,-4700),1.8)
 assert(a.region==Ecology.DRY and a.left>2.)
 g.state=""
 g.hud.queue_redraw()
 # Not again so soon, not over the sea, and not while someone is shooting.
 stay.call(Vector2(1300,-3600),5.)
 assert(a.region==Ecology.DRY and a.left<.1)
 g.hostiles.rounds.append(g.hostiles.Round.new())
 stay.call(Vector2(1300,-3600),14.)
 assert(a.region==Ecology.DRY)
 g.hostiles.rounds.clear()
 stay.call(Vector2(500,500),5.)
 assert(a.region==Ecology.DRY and g.height(500,500)<0.)
 stay.call(Vector2(1300,-3600),4.)
 assert(a.region==Ecology.RIDGE and a.left>0.)
 print("PASS the name of each new landscape")
