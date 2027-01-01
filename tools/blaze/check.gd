extends SceneTree
# Grass variety, blasts, fires and falling trees.
# godot --headless --fixed-fps 60 -s tools/blaze/check.gd
const STEP=1./60.
var g
var z
var h
var b

func _initialize(): call_deferred("run")

func hover(p:Vector3,high:float):
 g.craft.position=Vector3(p.x,g.atmosphere.ground_at(Vector2(p.x,p.z))+high,p.z)
 g.altitude_trim=high-5.
 g.motion.vertical_speed=0.
 g.speed=Vector3.ZERO
 g.craft.reset_physics_interpolation()
 g.full_world.refresh(g.craft.position,25)
 g.forest.stream(g,g.craft.position,10000)
 g.meadow.stream(g,g.craft.position,100)

# Open level ground of a region, away from roads and roofs.
func open_ground(region:int,from:Vector2) -> Vector3:
 for i in 6000:
  var p=from+Vector2.from_angle(i*2.39996)*sqrt(i)*3.
  var y:float=g.atmosphere.ground_at(p)
  if y<1. or g.forest.biome(p,y,g.forest.patches.get_noise_2dv(p))!=region: continue
  var clear=true
  for q in [Vector2(6,0),Vector2(0,6),Vector2(-6,0),Vector2(0,-6),Vector2.ZERO]:
   if absf(g.atmosphere.ground_at(p+q)-y)>1.2 or g.roof_at(p+q,2.).size.y>0. or g.meadow.roads.has(Vector2i(((p+q)/4.).floor())): clear=false
  if clear: return Vector3(p.x,y,p.y)
 assert(false,"no open ground")
 return Vector3.ZERO

func grass():
 var looks={}
 for place in [[1,Vector2(-140,-160)],[2,Vector2(-158,42)],[3,Vector2(-2400,-4700)],[4,Vector2(-1620,-1500)],[5,Vector2(1180,-3250)]]:
  hover(open_ground(place[0],place[1]),5.)
  var m=g.meadow
  assert(m.cells.size()==49 and m.pool.is_empty())
  var clumps=0
  var plants=0
  for key in m.cells:
   var patch=m.cells[key]
   var ring=maxi(absi(key.x-m.center.x),absi(key.y-m.center.y))
   assert(patch.count<=m.COUNT and patch.extra<=m.EXTRA)
   assert(patch.turf.multimesh.mesh==(m.near if ring<2 else (m.middle if ring==2 else m.distant))[patch.region])
   clumps+=patch.turf.multimesh.visible_instance_count
   plants+=patch.extra
  assert(clumps>4000 and plants>60,"%d clumps %d plants"%[clumps,plants])
  for key in m.cells: looks[m.cells[key].region]=m.near[m.cells[key].region]
  assert(looks.has(place[0]))
 assert(looks.size()>=5)
 # Every region has its own clump, and a cell always grows back the same.
 var key=g.meadow.center
 var patch=g.meadow.cells[key]
 var first=patch.turf.multimesh.get_instance_transform(3)
 var count=patch.count
 g.meadow.fill(g,key,patch)
 assert(patch.count==count and patch.turf.multimesh.get_instance_transform(3)==first)
 print("PASS grass clumps, plants and detail levels in five regions, repeatable cells")

func ready_for(rank:int):
 h.reset()
 b.reset()
 g.hp=100.
 z.liberated.clear()
 hover(z.POSITIONS[rank]+Vector3(0.,0.,60.),30.)
 h.advance(g,STEP)
 assert(h.sites.has(rank))
 return h.sites[rank]

func one(site,kind:String):
 for u in site.units:
  if u.kind==kind and u.hp>0: return u
 assert(false,kind)

func blasts():
 var A=z.Armory
 assert(h.force(0.)==1. and h.force(.5)==1. and is_equal_approx(h.force(1.),.34))
 var site=ready_for(6)
 var target=one(site,"rifleman")
 var middle:Vector3=target.node.position+Vector3.UP*minf(target.aim,1.2)
 var hurt=[]
 for gap in [0.,2.6,3.7,4.4]:
  target.hp=40
  h.blast(g,middle+Vector3(gap,0.,0.),A.blast(z),8)
  hurt.append(40-target.hp)
 assert(hurt[0]==8 and hurt[1]<8 and hurt[1]>hurt[2] and hurt[2]>0 and hurt[3]==0,str(hurt))
 # A near miss throws troops down, so they stop firing.
 target.clock=0.
 h.blast(g,middle+Vector3(5.,0.,0.),A.blast(z),8)
 assert(target.hp==40 and target.clock>=1.6)
 # A direct rocket hit also reaches the neighbours of its target.
 var other=one(site,"gunner")
 var was:Vector3=other.node.position
 other.node.position=target.node.position+Vector3(1.6,0.,0.)
 other.hp=40
 target.hp=40
 h.struck(g,target,6,middle,true)
 assert(target.hp==34 and other.hp<40)
 other.node.position=was
 # Close rockets hurt and push the aircraft. The same blast out of reach does not.
 for near in [true,false]:
  g.hp=100.
  g.state=""
  g.speed=Vector3.ZERO
  b.shove(g,g.craft.position-Vector3(2. if near else 9.,2.,0.),3.6,10,"blast")
  assert((g.hp<100. and g.hp>80. and g.speed.x>1.) if near else (g.hp==100. and g.speed==Vector3.ZERO))
 assert(h.cause().contains("your own blast"))
 h.last_by=""
 g.hp=100.
 b.detonate(g,g.craft.position-Vector3(1.,1.5,0.),3.6,5)
 assert(g.hp<100. and h.last_by=="blast")
 # Ammunition in a wreck goes off a moment later.
 b.cook(middle)
 other.node.position=target.node.position+Vector3(1.,0.,0.)
 other.hp=40
 for i in 100: b.advance(g,STEP)
 assert(b.echoes.is_empty() and other.hp<40)
 print("PASS blast falloff, stunned troops, splash from direct hits, aircraft damage and secondary explosions")

func fires():
 # Dry grass carries a fire, wet ground does not, and burnt grass stays burnt.
 var spread={}
 for place in [[3,Vector2(-2400,-4700)],[1,Vector2(-140,-160)]]:
  h.reset()
  b.reset()
  g.meadow.scars.clear()
  var at=open_ground(place[0],place[1])
  hover(at+Vector3(30.,0.,0.),30.)
  var most=0
  b.random.seed=5
  for n in 6:
   b.kindle(g,at+Vector3(n*4.,0.,0.),1.2,8.,0)
  for i in 900:
   b.advance(g,STEP)
   most=maxi(most,b.fires.size())
   assert(b.fires.size()<=b.CAP)
  spread[place[0]]=g.meadow.scars.size()
  for i in 3600: b.advance(g,STEP)
  assert(b.fires.is_empty(),"fires must go out")
 assert(spread[3]>=5 and spread[1]<=2,str(spread))
 # Fire spreads only over land without roads or roofs.
 for scar in g.meadow.scars: assert(g.atmosphere.ground_at(Vector2(scar.x,scar.y))>=.7)
 var at=open_ground(2,Vector2(-158,42))
 hover(at,5.)
 var key=Vector2i((Vector2(at.x,at.z)/g.meadow.SIDE).floor())
 var count:int=g.meadow.cells[key].count
 assert(count>100 and g.meadow.cells[key].charred==0)
 var middle=(Vector2(key)+Vector2(.5,.5))*g.meadow.SIDE
 g.meadow.char_ground(Vector3(middle.x,at.y,middle.y),4.)
 g.meadow.stream(g,g.craft.position,100)
 assert(g.meadow.cells[key].count==count and g.meadow.cells[key].charred>8,str(g.meadow.cells[key].charred))
 # Low over a fire the hull burns. Higher up it does not.
 for high in [5.,9.]:
  b.reset()
  g.hp=100.
  hover(at,high)
  b.kindle(g,at,1.6,8.,9)
  for i in 120: b.advance(g,STEP)
  assert(g.hp<97. if high<6. else g.hp==100.,"%.1f at %.0f m"%[g.hp,high])
 assert(h.cause().contains("fire"))
 b.reset()
 # A fire sets troops alight, and armor ignores it.
 var site=ready_for(6)
 var soldier=one(site,"rifleman")
 soldier.burn=0.
 h.singe(soldier.node.position,1.)
 assert(soldier.burn>0.)
 var tough=one(site,"flak")
 tough.burn=0.
 h.singe(tough.node.position,1.)
 assert(tough.burn==0.)
 print("PASS fires spread in dry grass only, go out, burn grass and troops, and heat a low aircraft")

func trees():
 var at=open_ground(4,Vector2(-1620,-1500))
 h.reset()
 b.reset()
 hover(at,8.)
 var f=g.forest
 var near=f.trees_near(Vector2(at.x,at.z),30.)
 assert(not near.is_empty())
 var tree=near[0]
 var base:Vector3=tree[0].origin
 var size:Vector2=f.trunk(tree)
 assert(size.x>.1 and size.x<1.6 and size.y>2.)
 var standing=f.trees_near(Vector2(base.x,base.z),.5).size()
 b.detonate(g,base+Vector3(.8,0.,0.),3.6,5)
 assert(f.trees_near(Vector2(base.x,base.z),.5).size()==standing-1 and f.falling.size()>=1)
 var node=f.falling[0].node
 for i in 300: b.advance(g,STEP)
 assert(f.falling[0].landed and node.basis.y.y<.6)
 # It stays down after the sector unloads and loads again.
 hover(at+Vector3(900.,0.,0.),8.)
 hover(at,8.)
 assert(f.trees_near(Vector2(base.x,base.z),.5).size()==standing-1)
 for i in 1400: b.advance(g,STEP)
 assert(f.falling.is_empty())
 # Limits on fragments, rings and particles hold under a long barrage.
 for i in 40:
  g.weapons.burst(at,true,false,true)
  b.detonate(g,at+Vector3(i*.2,0.,0.),3.6,5)
  g.weapons.update_particles(STEP)
 assert(g.weapons.particles.size()<=g.weapons.LIMIT and g.weapons.chunks.size()<=g.weapons.CHUNKS and g.weapons.rings.size()<=5)
 assert(b.fires.size()<=b.CAP and g.meadow.scars.size()<=g.meadow.SCARS and f.falling.size()<=7)
 for i in 400: g.weapons.update_particles(STEP)
 assert(g.weapons.particles.is_empty() and g.weapons.chunks.is_empty() and g.weapons.rings.is_empty())
 print("PASS trees fall from blasts and stay down, and effects stay inside their limits")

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
 z=g.world_zones
 h=g.hostiles
 b=g.blaze
 grass()
 blasts()
 fires()
 trees()
 g.queue_free()
 await process_frame
 quit()
