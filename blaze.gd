extends RefCounted

# What an explosion does beyond its target: it throws back the aircraft,
# flattens and burns grass, fells trees, sets vehicles cooking off and lights
# fires that creep through dry grass with the wind. Now and then one gets away
# and runs before the wind until it meets a road, water, green land or burnt ground.
const Armory=preload("res://armory.gd")
const CAP=30                # Fires alive at once.
const WIDE=48               # The same while one is running.
const TICK=.5
const HEAT=4.               # Hull lost each second low over the heart of a fire.
const CEILING=6.5           # Above this a fire cannot reach the aircraft.
# Chance that a fire spreads on each hop, by region of island_forest.gd.
const DRYNESS=[.30,.06,.52,.80,.16,.34,.22]
const LASTING=4             # Spread stops after this many hops.
const HOPS=26               # And for a fire that got away.
const WILD=.42              # Chance of that in bone dry grass.
const TINDER=.2             # Greener land than this does not carry one.
const TORCHES=5             # Trees in flames at once.
# Machines that carry ammunition go up a second time.
const COOKS=["technical","truck","tank","siege","flak","sam","bunker","checkpoint"]

class Fire:
 var p:Vector3
 var size=1.
 var life=6.
 var age=0.
 var hop=0.
 var order=0
 var beat=0.
 var smoke=0.
 var light:OmniLight3D
 var run=false
 var site=null               # The building it burns on, from demolition.gd.
 var tree=null               # The tree it climbs, from island_forest.gd, and how far up.
 var up=0.

class Echo:
 var p:Vector3
 var wait=1.

var fires=[]
var echoes=[]
var random=RandomNumberGenerator.new()
var beat=0.
var warned=-99.
var spoken=-99.

func _init(): random.seed=4127

func reset():
 for fire in fires:
  if fire.light: fire.light.queue_free()
 fires.clear()
 echoes.clear()

# A rocket, fuel store or falling aircraft. spare has already taken its hit.
func detonate(g,point:Vector3,radius:float,damage:int,spare=null,by="blast"):
 g.hostiles.blast(g,point,radius,damage,spare)
 g.demolition.blast(g,point,radius,damage)
 g.rides.blast(g,point,radius,damage)
 g.operations.scorch(g,point,radius)
 shove(g,point,radius,damage,by)
 var here=Vector2(point.x,point.z)
 var floor:float=g.atmosphere.ground_at(here)
 if floor<.3: return
 # A tree thrown over by fire burns where it lands.
 for item in g.forest.trees_near(here,radius*.62):
  if point.y<item[0].origin.y+g.forest.trunk(item).y+radius*.62: fell(g,item,(item[0].origin-point).slide(Vector3.UP),random.randf()<.25+dryness(g,here))
 if point.y>floor+2.6 or g.roof_at(here,0.).size.y>0.: return
 var ground=Vector3(point.x,floor,point.z)
 g.meadow.push(ground,clampf(radius*.34,.7,1.9))
 g.meadow.char_ground(ground,radius*.72)
 g.forest.shade_dirty=true
 g.weapons.debris(ground+Vector3.UP*.3,roundi(5.+radius*1.6),floor)
 if random.randf()<.35+dryness(g,here):
  var fire=kindle(g,ground,clampf(radius*.34,.9,2.),random.randf_range(5.,8.),0)
  if fire and random.randf()<WILD*dryness(g,here): let_run(g,fire)

# This one gets away from you.
func let_run(g,fire:Fire):
 if runs() or dryness(g,Vector2(fire.p.x,fire.p.z))<TINDER: return
 fire.run=true
 fire.hop=.6
 if g.atmosphere.plumes.size()<3: g.atmosphere.ignite(fire.p)
 if g.hostiles.clock>spoken+25. and g.player.position.distance_to(fire.p)<160.:
  spoken=g.hostiles.clock
  g.hostiles.say("THE WIND HAS CAUGHT THE FIRE",3.)

func runs() -> bool: return fires.any(func(fire): return fire.run)

# Knocks a tree over. lit sets it alight from the crown down.
func fell(g,item,way:Vector3,lit:bool):
 if item[2]>=g.forest.Garden.ROCKS: return
 if not lit or g.forest.burning()>=TORCHES:
  var spot=g.forest.drop(g,item,way)
  if random.randf()<.6: kindle(g,spot,.8,random.randf_range(5.,8.),LASTING)
  return
 climb(g,g.forest.torch(g,item,way,0.))

# Flames along a burning tree. They go down with it.
func climb(g,tree:Dictionary):
 if tree.is_empty(): return
 for up in [.34,.60,.86]:
  var fire=kindle(g,tree.base+Vector3.UP*tree.span*up,1.25-up*.45,tree.hold+random.randf_range(9.,13.),LASTING)
  if fire==null: return
  fire.tree=tree
  fire.up=up

# A burning crown lights the ground it falls on.
func scatter_embers(g,tree:Dictionary):
 var p:Vector3=tree.base.lerp(tree.far,.8)
 var y:float=g.atmosphere.ground_at(Vector2(p.x,p.z))
 if y<.7: return
 var fire=kindle(g,Vector3(p.x,y,p.z),1.1,8.,tree.embers.order)
 if fire==null: return
 fire.run=tree.embers.run
 g.meadow.char_ground(fire.p,1.8)
 g.forest.shade_dirty=true

# Fire on the ground reaches a tree beside it.
func catch_tree(g,fire:Fire):
 var here=Vector2(fire.p.x,fire.p.z)
 if g.forest.burning()>=TORCHES or random.randf()>dryness(g,here)*(.55 if fire.run else .22): return
 var near=g.forest.trees_near(here,fire.size+1.7)
 if near.is_empty(): return
 var wind=Vector2(g.atmosphere.COAST_WIND+g.atmosphere.weather_wind).normalized()
 var tree=g.forest.torch(g,near[0],Vector3(wind.x,0.,wind.y),random.randf_range(5.,9.))
 if tree.is_empty(): return
 tree.embers={"order":fire.order+1,"run":fire.run}
 climb(g,tree)

# Damage and a push fall away from the blast. Rounds that burst well below do nothing.
func shove(g,point:Vector3,radius:float,damage:int,by:String):
 var gap:Vector3=g.player.position-point
 var reach=radius+1.6
 var near=gap.length()
 if near>=reach or g.state!="": return
 var share=1.-smoothstep(reach*.25,reach,near)
 g.speed+=gap.slide(Vector3.UP).limit_length(1.)*share*7.
 var hurt=minf(18.,damage*2.1)*share
 if hurt<.5: return
 g.harm(hurt)
 g.hit=maxf(g.hit,.3*share)
 g.hostiles.last_by=by

func dryness(g,p:Vector2) -> float:
 var y:float=g.atmosphere.ground_at(p)
 return DRYNESS[g.forest.biome(p,y,g.forest.patches.get_noise_2dv(p))]*maxf(0.,1.-g.weather.intensity*1.4)

func kindle(g,p:Vector3,size:float,life:float,order:int) -> Fire:
 if fires.size()>=(WIDE if runs() else CAP): return null
 var fire=Fire.new()
 fire.p=p
 fire.size=size
 fire.life=life
 fire.order=order
 fire.hop=random.randf_range(.9,1.7)
 if fires.filter(func(x): return x.light!=null).size()<4:
  fire.light=OmniLight3D.new()
  fire.light.light_color=Color("ff7a2c")
  fire.light.omni_range=4.5+size*2.2
  fire.light.light_energy=0.
  g.add_child(fire.light)
  fire.light.position=p+Vector3.UP*1.1
 fires.append(fire)
 return fire

# Ammunition and fuel left in a wreck go off a moment later.
func cook(p:Vector3):
 var echo=Echo.new()
 echo.p=p
 echo.wait=random.randf_range(.5,1.4)
 echoes.append(echo)

func spread(g,fire:Fire):
 var wind=Vector2(g.atmosphere.COAST_WIND+g.atmosphere.weather_wind).normalized()
 var here=Vector2(fire.p.x,fire.p.z)
 var dry=dryness(g,here)
 if fire.order>=(HOPS if fire.run else LASTING) or random.randf()>(.88 if fire.run and dry>=TINDER else dry): return
 var way=(wind*(2. if fire.run else 1.1)+Vector2.from_angle(random.randf()*TAU)*(1.15 if fire.run else .8)).normalized()
 var q=here+way*(random.randf_range(2.2,4.2) if fire.run else random.randf_range(1.5,2.7))*maxf(1.,fire.size)
 var y:float=g.atmosphere.ground_at(q)
 if y<.75: return
 if g.roof_at(q,.3).size.y>0.:
  if fire.run: g.demolition.singe(g,Vector3(q.x,y+1.2,q.y))
  return
 # What has burnt does not burn again.
 if fire.run: for scar in g.meadow.scars: if q.distance_to(Vector2(scar.x,scar.y))<scar.z*.55: return
 for other in fires:
  if Vector2(other.p.x,other.p.z).distance_to(q)<1.3: return
 for dz in range(-1,2):
  for dx in range(-1,2):
   for mark in g.meadow.roads.get(Vector2i((q/4.).floor())+Vector2i(dx,dz),[]):
    if q.distance_squared_to(Vector2(mark.x,mark.y))<mark.z: return
 var child=kindle(g,Vector3(q.x,y,q.y),random.randf_range(.8,1.35),random.randf_range(4.,7.),fire.order+1)
 if child:
  child.run=fire.run
  if child.run:
   child.hop=random.randf_range(.5,1.)
   child.size*=1.25
  g.meadow.char_ground(child.p,1.5*child.size)
  g.forest.shade_dirty=true

func advance(g,dt:float):
 g.forest.settle(g,dt)
 g.demolition.advance(g,dt)
 for echo in echoes.duplicate():
  echo.wait-=dt
  if echo.wait>0.: continue
  echoes.erase(echo)
  g.weapons.burst(echo.p+Vector3.UP*.7,true,false,true)
  detonate(g,echo.p,2.8,3)
 beat+=dt
 var due=beat>=TICK
 if due: beat=0.
 for fire in fires.duplicate():
  fire.age+=dt
  var strength=smoothstep(0.,.5,fire.age)*(1.-smoothstep(fire.life*.7,fire.life,fire.age))
  if fire.age>=fire.life:
   if fire.light: fire.light.queue_free()
   fires.erase(fire)
   continue
  if fire.tree!=null and is_instance_valid(fire.tree.node):
   fire.p=fire.tree.node.position+fire.tree.node.basis*(Vector3.UP*fire.tree.span*fire.up)
   if fire.light: fire.light.position=fire.p
  if fire.site!=null: fire.site.heat=maxf(fire.site.heat,strength)
  fire.hop-=dt
  if fire.hop<=0. and fire.tree==null and fire.site==null:
   fire.hop=random.randf_range(.8,1.5) if fire.run else random.randf_range(1.2,2.2)
   spread(g,fire)
   if fire.order<(HOPS if fire.run else LASTING+1): catch_tree(g,fire)
  if fire.light: fire.light.light_energy=strength*(5.+1.5*sin(fire.age*17.+fire.p.x))*(.28 if fire.site!=null else 1.)
  if g.player.position.distance_squared_to(fire.p)<95.*95.: flames(g,fire,strength,dt)
  if due and fire.tree==null: g.hostiles.singe(fire.p,fire.size*.95)
  scorch_aircraft(g,fire,strength,dt)

func flames(g,fire:Fire,strength:float,dt:float):
 # A wide fire shares out its flames, and distant ones need fewer.
 var share=clampf(24./fires.size(),.45,1.)*(1. if g.player.position.distance_squared_to(fire.p)<1600. else .6)
 fire.beat+=dt*strength*(16.+11.*fire.size)*share
 while fire.beat>=1.:
  fire.beat-=1.
  var at=fire.p+Vector3.FORWARD.rotated(Vector3.UP,random.randf()*TAU)*fire.size*.62*sqrt(random.randf())
  # Tongues of flame: narrow, tall and leaning with the wind.
  var climb=random.randf_range(1.5,3.3)*sqrt(fire.size)
  g.weapons.puff(at+Vector3.UP*(.10+climb*.12),Vector3(.5,climb,-.3),Color(random.randf_range(4.4,7.2),random.randf_range(.85,1.9),.12,.9),
   random.randf_range(.26,.52),random.randf_range(.30,.56)*(.7+.4*fire.size),-.10,0.,.42)
 fire.smoke+=dt*strength*1.9*(1. if fire.run else share)
 if fire.smoke>=1.:
  fire.smoke-=1.
  # Above a wide fire the smoke rises in one tall bank.
  if fire.run and random.randf()<.5: g.weapons.puff(fire.p+Vector3.UP*2.2,Vector3(1.9,4.2,-1.),Color(.11,.098,.088,.56),random.randf_range(3.4,5.),2.1,3.4)
  g.weapons.puff(fire.p+Vector3.UP*(.9+fire.size*.6),Vector3(.75,2.1,-.42),Color(.085,.078,.072,.50),random.randf_range(1.5,2.4),.55,1.9*sqrt(fire.size))

func scorch_aircraft(g,fire:Fire,strength:float,dt:float):
 var gap:Vector3=g.player.position-fire.p
 if gap.y>CEILING or gap.y<-1. or g.state!="" or g.mayday.falling: return
 var flat=Vector2(gap.x,gap.z).length()
 var reach=fire.size+1.5
 if flat>=reach: return
 var share=strength*(1.-smoothstep(reach*.45,reach,flat))*(1.-smoothstep(4.6,CEILING,gap.y))
 if share<.05: return
 g.harm(HEAT*share*dt)
 g.hit=maxf(g.hit,.09*share)
 g.hostiles.last_by="fire"
 if g.hostiles.clock>warned+6.:
  warned=g.hostiles.clock
  g.hostiles.say("FIRE BELOW   /   CLIMB OR MOVE AWAY",2.)
