extends SceneTree
# Picks the places of hamlets.gd and writes hamlet_sites.gd. Run it again when roads, missions or bases move,
# then plant the trees again with tools/flora/plant.gd.
#   godot --headless --path . -s tools/hamlets/find.gd
const Hamlets=preload("res://hamlets.gd")
# For each landscape: metres of road for one place, and the kinds in their odds.
const RULES={
 0:[420.,["warung","shrine","warung","hut"]],                                       # Coast
 1:[300.,["warung","shrine","kampung"]],                                            # Delta
 2:[760.,["rancho","stand","pueblo","taqueria","rancho"]],                          # Farmland
 3:[700.,["taqueria","rancho","pueblo","stand","rancho"]],                          # Savanna
 4:[430.,["warung","shrine","kampung","warung","kampung","shrine"]],                # Rainforest
 5:[980.,["rancho","stand","taqueria","rancho"]],                                   # Highlands
 6:[900.,["stand","taqueria","rancho"]]}                                            # City gardens
const FOREST=16            # Huts in clearings, away from any road.
var g
var f
var picked=[]
var busy=[]

func _initialize(): call_deferred("go")

func go():
 Hamlets.idle=true
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.preferences.path=""
 g.camera_settings_path=""
 root.add_child(g)
 await process_frame
 g.set_process(false)
 g.set_physics_process(false)
 f=g.forest
 for op in g.operations.ops: busy.append([Vector2(op.center.x,op.center.z),op.radius+75. if op.o.kind!="boat" else 0.])
 for s in g.hostiles.layouts:
  var c=g.hostiles.layouts[s].get("center",null) if g.hostiles.layouts[s] is Dictionary else null
  if c is Vector3: busy.append([Vector2(c.x,c.z),110.])
 for p in g.WorldZones.POSITIONS: busy.append([Vector2(p.x,p.z),75.])
 for town in g.full_world.network.towns: busy.append([town.center,125.])
 for b in g.sway.boards: for m in b.clearing: busy.append([Vector2(m.x,m.y),26.])
 var random=RandomNumberGenerator.new()
 random.seed=2207
 var owed={}
 var turn_of={}
 for c in g.roads.courses.size():
  var course:Array=g.roads.courses[c]
  var line:PackedVector2Array=course[0]
  if course[2]<2.5 or line.size()<60: continue
  for i in range(12,line.size()-12):
   var p=line[i]
   var land=f.biome(p,g.atmosphere.ground_at(p),0.)
   if not owed.has(land):
    owed[land]=.6
    turn_of[land]=0
   owed[land]+=line[i].distance_to(line[i-1])/RULES[land][0]
   if owed[land]<1. or i%2: continue
   var kinds:Array=RULES[land][1]
   var kind:String=kinds[turn_of[land]%kinds.size()]
   var size:Array=Hamlets.SIZES[kind]
   var way=(line[i+2]-line[i-2]).normalized()
   for side in ([1.,-1.] if random.randf()<.5 else [-1.,1.]):
    var out=way.orthogonal()*side
    var at=p+out*(course[2]*1.36+1.+size[1])
    var turn=atan2(-out.x,-out.y)
    if not fits(at,turn,size[0],land,course[1][i],2.1 if size[0].x>12. else 1.5): continue
    picked.append([kind,snappedf(at.x,.1),snappedf(at.y,.1),snappedf(turn,.001),random.randi()%6])
    busy.append([at,maxf(150.,RULES[land][0]*.42)])
    owed[land]-=1.
    turn_of[land]+=1
    break
  # What a road could not hold is not owed by the next one for ever.
  for land in owed: owed[land]=minf(owed[land],1.4)
 var beside=picked.size()
 for attempt in 60000:
  if picked.size()>=beside+FOREST: break
  var box:Rect2=g.WorldZones.FOOTPRINT
  var at=box.position+Vector2(random.randf(),random.randf())*box.size
  var y:float=g.atmosphere.ground_at(at)
  if y<4. or y>240. or f.biome(at,y,0.)!=4: continue
  if not fits(at,random.randf()*TAU,Hamlets.SIZES.hut[0],4,y,1.5,34.): continue
  picked.append(["hut",snappedf(at.x,.1),snappedf(at.y,.1),snappedf(random.randf()*TAU,.001),random.randi()%6])
  busy.append([at,330.])
 var file=FileAccess.open("res://hamlet_sites.gd",FileAccess.WRITE)
 file.store_string("extends RefCounted\n# Written by tools/hamlets/find.gd: kind, x, z, turn and a number that varies the layout.\nconst LIST=[\n")
 file.store_string(",\n".join(picked.map(func(p): return " "+JSON.stringify(p))))
 file.store_string("]\n")
 file.close()
 var sums={}
 for p in picked: sums[p[0]]=sums.get(p[0],0)+1
 print("PASS ",beside," places beside the road and ",picked.size()-beside," in the forest: ",sums)
 g.queue_free()
 await process_frame
 quit()

# Level ground, dry and free, at the height of the road.
func fits(at:Vector2,turn:float,half:Vector2,land:int,level:float,uneven:float,lonely=0.) -> bool:
 for b in busy: if at.distance_to(b[0])<b[1]+half.x: return false
 var frame=Transform2D(-turn,at)
 var low=INF
 var high=-INF
 var marks=f.marks_near(g,Rect2(at-Vector2.ONE*(half.x+6.),Vector2.ONE*(half.x+6.)*2.))
 var x=-half.x
 while x<=half.x+.1:
  var z=-half.y
  while z<=half.y+.1:
   var p=frame*Vector2(x,z)
   var y:float=g.atmosphere.ground_at(p)
   low=minf(low,y)
   high=maxf(high,y)
   if high-low>uneven or y<1.6 or not g.WorldZones.FOOTPRINT.has_point(p): return false
   if g.full_world.contains_detail(p) or not f.clear_of(g,p,marks,6.) or g.roof_at(p,2.).size.y>0.: return false
   if g.full_world.water_within(p,4.): return false
   z+=2.5
  x+=2.5
 if absf((low+high)*.5-level)>1.6: return false
 if lonely>0.:
  for a in 12: if g.roads.deck(at+Vector2.from_angle(a*TAU/12.)*lonely)>0.: return false
 return true
