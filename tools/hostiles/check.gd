extends SceneTree

# Garrison placement, combat rules, liberation, saves and pad access.
# Run: godot --headless --fixed-fps 60 -s tools/hostiles/check.gd
const STEP=1./60.
var g
var h
var z
var Zones
var fixture="user://hostiles-check.json"

func _initialize():
 call_deferred("run")

func run():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 h=g.hostiles
 z=g.world_zones
 Zones=g.WorldZones.Strongholds.ZONES
 placement()
 perimeter()
 weapons_fire()
 ammunition()
 defenses()
 flares()
 radio_and_troops()
 fuel_and_supplies()
 air_and_water()
 highlands()
 urban()
 camps()
 liberation()
 saves()
 cost()
 g.queue_free()
 await process_frame
 quit()

func ready_for(rank:int):
 h.reset()
 z.destroyed.clear()
 z.liberated.clear()
 g.stage=3
 g.sortie_complete=true
 g.state=""
 g.hp=100.
 g.fuel=100.
 g.rockets=8
 g.speed=Vector3.ZERO
 g.trial.reset()
 h.random.seed=7
 var c:Vector3=h.layouts[rank].center
 g.craft.position=c+Vector3(0.,60.,0.)
 h.advance(g,STEP)
 return h.sites[rank]

func one(site,kind:String):
 for u in site.units:
  if u.kind==kind and u.hp>0: return u
 return null

func all_of(site,kinds:Array) -> Array:
 return site.units.filter(func(u): return u.kind in kinds and u.hp>0)

func destroy(u,site): h.struck(g,u,999,u.node.position,false)

func placement():
 assert(h.unplaced.is_empty(),str(h.unplaced))
 var seen={}
 for rank in Zones:
  var layout=h.layouts[rank]
  var middle=Vector2(layout.center.x,layout.center.z)
  var pad=Vector2(layout.pad.x,layout.pad.z)
  assert(pad.distance_to(middle)<layout.radius-8.)
  assert(layout.posts.size()==Zones[rank].posts.size())
  for post in layout.posts:
   assert(not seen.has(post.id))
   seen[post.id]=true
   var spec=h.KINDS[post.kind]
   if not post.track.is_empty():
    assert(post.track.size()>5 and (post.has("loop") or post.track[0].distance_to(post.track[-1])>9.),post.id)
    for p in post.track:
     if spec.has("sea"): assert(g.height(p.x,p.z)<-.42,post.id)
     else: assert(absf(p.y-maxf(g.height(p.x,p.z),g.roads.deck(Vector2(p.x,p.z))))<4.5,post.id)
    continue
   if spec.has("air"): continue
   if post.has("mount"):
    assert(layout.posts.any(func(other): return other.id==post.mount and h.KINDS[other.kind].has("sinks")),post.id)
    continue
   var p=Vector2(post.pos.x,post.pos.z)
   if post.has("roof"):
    var roof:AABB=g.roof_at(p)
    assert(roof.size.y>5. and absf(post.pos.y-roof.end.y)<.1,post.id)
    var inset=Rect2(roof.position.x,roof.position.z,roof.size.x,roof.size.z).grow(-minf(1.,spec.r))
    assert(inset.has_point(p),post.id)
    for other in layout.posts:
     if other!=post and other.has("roof"): assert(post.pos.distance_to(other.pos)>1.6,post.id+" "+other.id)
    continue
   if post.has("perch"):
    assert(spec.has("foot") and post.pos.y>g.height(p.x,p.y)+4.,post.id)
    continue
   assert(p.distance_to(pad)>=h.pad_clear(rank) and p.distance_to(middle)<layout.radius+4.,post.id)
   assert(g.roof_at(p).size.y==0. and g.roads.deck(p)==0.,post.id)
   assert(post.pos.y>.8,post.id)
   for q in g.WorldZones.CACHE_POINTS: assert(p.distance_to(q)>1.8,post.id)
   for other in layout.posts:
    if other==post or not other.track.is_empty() or h.KINDS[other.kind].has("air") or spec.has("foot") or h.KINDS[other.kind].has("foot"): continue
    var gap=p.distance_to(Vector2(other.pos.x,other.pos.z))
    assert(gap>spec.r+h.KINDS[other.kind].r,post.id+" "+other.id)
 print("PASS %d posts on dry, level, unobstructed ground with unique IDs"%seen.size())

func perimeter():
 var rank=4
 h.reset()
 g.sortie_complete=false
 g.craft.position=h.layouts[rank].center+Vector3.UP*6.
 for i in 60: h.advance(g,STEP)
 assert(h.sites.is_empty() and not h.engaged())
 var site=ready_for(rank)
 assert(not site.alert)
 # A ridge between the gun and the aircraft hides it.
 var bluff=ready_for(6)
 var gun=all_of(bluff,["flak"])[1]
 var hidden=0
 var open=0
 for i in 72:
  var p=gun.node.position+Vector3.FORWARD.rotated(Vector3.UP,TAU*i/72.)*18.
  p.y=maxf(0.,g.height(p.x,p.z))+.3
  g.craft.position=p
  if h.in_view(g,gun): open+=1
  else: hidden+=1
 assert(hidden>5 and open>5,"%d hidden %d open"%[hidden,open])
 site=ready_for(rank)
 g.craft.position=site.center+Vector3.UP*6.
 for i in 40: h.advance(g,STEP)
 assert(site.alert and h.engaged() and h.zone_at(g)==rank)
 # A timed run is a truce.
 ready_for(rank)
 site=h.sites[rank]
 g.trial.index=1
 g.craft.position=site.center+Vector3.UP*6.
 for i in 120: h.advance(g,STEP)
 assert(not site.alert and h.rounds.is_empty() and g.hp==100.)
 g.trial.index=0
 for i in 40: h.advance(g,STEP)
 assert(site.alert)
 # Leaving ends the alarm, and distance retires the models.
 var far=site.center+Vector3(site.radius+60.,30.,0.)
 g.craft.position=far
 for i in int((h.CALM_AFTER+1.)*60.): h.advance(g,STEP)
 assert(not site.alert)
 g.craft.position=site.center+Vector3(site.radius+h.SLEEP+20.,30.,0.)
 h.advance(g,STEP)
 assert(not h.sites.has(rank))
 print("PASS sortie gate, terrain masking, Blueprint Run truce, alarm end and sleep")

func weapons_fire():
 var site=ready_for(4)
 # Effects and tracers are drawn everywhere, not only around HQ.
 for p in g.WorldZones.POSITIONS:
  for cover in [g.weapons.batch.custom_aabb,h.tracers.custom_aabb]: assert(cover.has_point(p+Vector3.UP*200.) and cover.has_point(p))
 # Lock and hit a moving truck through the real controls.
 var truck=one(site,"truck")
 for u in site.units.duplicate():
  if u!=truck:
   u.node.queue_free()
   site.units.erase(u)
 var full:int=truck.hp
 g.fingers={0:{"role":g.TouchRole.GUN,"point":Vector2.ZERO}}
 for i in 60:
  g.craft.position=truck.node.position+Vector3(4.,6.,5.)
  g._physics_process(STEP)
 assert(g.held_target==truck and truck.hp<full and truck.hp>0)
 g.fingers.clear()
 for i in 60: g._physics_process(STEP)
 assert(truck.pending==0)
 # A free rocket damages what it lands beside.
 var before:int=truck.hp
 h.blast(g,truck.node.position+Vector3(1.4,0.,0.),2.6,3)
 assert(truck.hp==before-3)
 # A guided missile strikes a hovering aircraft and loses one at speed.
 for fast in [false,true]:
  site=ready_for(6)
  g.hp=100.
  var soldier=one(site,"rocketeer")
  var arm=h.ARMS.rpg
  var from:Vector3=soldier.node.position+Vector3.UP
  g.craft.position=from+Vector3(0.,7.,-13.)
  g.speed=Vector3.ZERO
  g.townsfolk.heard.clear()
  h.shoot(g,site,soldier,arm,from,0.)
  assert(h.incoming()==1 and g.townsfolk.heard.size()==1)
  for i in 170:
   if fast:
    g.speed=Vector3(30.,0.,0.)
    g.craft.position+=g.speed*STEP
   h.fly(g,STEP)
  assert(h.incoming()==0)
  assert((g.hp==100.)==fast,"hull %s fast %s"%[g.hp,fast])
  if not fast:
   var plain=100.-g.hp
   z.modules.composite=1
   z.fit("composite")
   g.hp=100.
   h.shoot(g,site,soldier,arm,from,0.)
   for i in 170: h.fly(g,STEP)
   assert(is_equal_approx(100.-g.hp,plain*.75))
   z.modules.clear()
   z.unfit("composite")
 g.speed=Vector3.ZERO
 print("PASS moving locks, settled ammunition count, splash, homing, evasion and composite plating")

func fit(id:String,level:int):
 z.modules={id:level}
 z.loadout=z.Armory.empty()
 z.fit(id)

func ammunition():
 # Every round lands for the damage counted against its target.
 var site=ready_for(12)
 var tank=one(site,"tank")
 for check in [["",0,30],["ap",1,54],["ap",3,72],["emp",3,30]]:
  z.modules.clear()
  z.loadout=z.Armory.empty()
  if check[0]!="": fit(check[0],check[1])
  tank.hp=500
  g.weapons.carry=0.
  g.craft.position=tank.node.position+Vector3(5.,3.,5.)
  for i in 30:
   g.weapons.launch(g.craft,tank.node.position+Vector3.UP,tank,false,g.cannon_power(tank),z.Armory.ammo(z),check[1])
   assert(tank.pending==g.weapons.missiles.back().damage)
   g.resolve_impacts(.3)
  assert(tank.pending==0 and 500-tank.hp==check[2],"%s %d"%[check[0],500-tank.hp])
 # Fire keeps burning, spreads to soft targets close by and spares armor.
 fit("fire",2)
 site=ready_for(6)
 var soldier=one(site,"rifleman")
 var friend=one(site,"rocketeer")
 for u in site.units.duplicate():
  if u!=soldier and u!=friend:
   u.node.queue_free()
   site.units.erase(u)
 soldier.hp=60
 friend.hp=60
 h.struck(g,soldier,1,soldier.node.position,false,"fire",2)
 assert(is_equal_approx(soldier.burn,3.))
 for i in 240:
  friend.node.position=soldier.node.position+Vector3(1.2,0.,0.)
  h.smolder(g,site,soldier,STEP) if soldier.burn>0. else null
  if friend.burn>0.: h.smolder(g,site,friend,STEP)
 assert(soldier.hp<=55 and friend.hp<60 and friend.hp>soldier.hp and soldier.burn<=0. and friend.burn<=0.,"%d %d"%[soldier.hp,friend.hp])
 soldier.hp=1
 h.coat(soldier,"fire",1)
 soldier.flame=0.
 h.smolder(g,site,soldier,STEP)
 assert(soldier.hp==0 and soldier.down>0.)
 # EMP rounds stall machines for a moment. Troops ignore them.
 fit("emp",1)
 site=ready_for(12)
 var radar=one(site,"radar")
 assert(h.guiding(site))
 var foot=one(site,"elite")
 for i in 8: h.coat(foot,"emp",1)
 assert(foot.stall==0.)
 for i in 3: h.coat(radar,"emp",1)
 assert(radar.stall==0.)
 h.coat(radar,"emp",1)
 for other in all_of(site,["radar"]): if other!=radar: destroy(other,site)
 assert(radar.stall>1. and not h.guiding(site))
 for i in 10: h.coat(radar,"emp",1)
 assert(radar.charge==0.)
 tank=one(site,"tank")
 for i in 4: h.coat(tank,"emp",1)
 h.coat(tank,"fire",3)
 assert(tank.burn==0.)
 var parked:Vector3=tank.node.position
 g.craft.position=tank.node.position+Vector3(0.,12.,14.)
 for i in 60: h.advance(g,STEP)
 assert(tank.stall>0. and tank.node.position.distance_to(parked)<.01)
 for i in 90: h.advance(g,STEP)
 assert(tank.stall<=0. and radar.stall<=0. and h.guiding(site))
 # Island guns stall too, but not for good.
 var gun=g.guns[0]
 g.stage=0
 gun.hp=60
 gun.charge=0.
 gun.delay=0.
 for i in 4: g.weapons.missiles.append({"body":Node3D.new(),"start":gun.node.position,"end":gun.node.position,"target":gun,"damage":1,"age":1.,"duration":1.,"heavy":false,"ammo":"emp","grade":1,"trail":Color.WHITE})
 for shot in g.weapons.missiles: g.add_child(shot.body)
 gun.pending=4
 g.resolve_impacts(.01)
 assert(gun.hp==56 and is_equal_approx(gun.delay,1.2) and gun.charge==-1. and gun.pending==0)
 gun.hp=0
 # Rockets reach further and hit harder with the splash extender.
 site=ready_for(6)
 var crowd=one(site,"rifleman")
 for level in [0,3]:
  if level>0: fit("splash",level)
  crowd.hp=40
  var middle:Vector3=crowd.node.position+Vector3.UP*minf(crowd.aim,1.2)
  h.blast(g,middle+Vector3(4.,0.,0.),z.Armory.blast(z),z.Armory.blast_damage(z))
  assert(40-crowd.hp==(5 if level==3 else 0))
 z.modules.clear()
 z.loadout=z.Armory.empty()
 print("PASS counted damage, burning, spreading fire, stalled machines and wider rocket blasts")

# Hover, let a launcher fire, and count what reaches the hull.
func under_fire(site,act:Callable) -> float:
 var launcher=one(site,"rocketeer")
 var from:Vector3=launcher.node.position+Vector3.UP
 g.hp=100.
 g.speed=Vector3.ZERO
 g.craft.position=from+Vector3(0.,7.,-13.)
 h.shoot(g,site,launcher,h.ARMS.rpg,from,0.)
 for i in 200:
  act.call(i)
  h.fly(g,STEP)
  g.defenses.advance(g,STEP)
 return 100.-g.hp

func defenses():
 var d=g.defenses
 var site=ready_for(6)
 var idle=func(_i): pass
 assert(under_fire(site,idle)>10.)
 # Flares draw off a missile already in the air, and one fired a second later.
 for level in [1,2,3]:
  fit("flares",level)
  d.reset(g)
  assert(under_fire(site,func(i): if i==(45 if level<3 else 62): d.use(g))==0. and h.incoming()==0,"level %d"%level)
  assert(is_equal_approx(d.span,[12.,9.,6.][level-1]))
 d.reset(g)
 d.use(g)
 for i in 60: d.advance(g,STEP)
 assert(under_fire(site,idle)==0.)
 # The glare also spoils a gunner's aim while it lasts.
 var gunner=one(site,"gunner")
 var spot_from:Vector3=gunner.node.position+Vector3.UP
 g.craft.position=spot_from+Vector3(0.,6.,12.)
 var drift=[0.,0.]
 for lit in 2:
  h.rounds.clear()
  d.left=2. if lit==1 else 0.
  for i in 40: h.shoot(g,site,gunner,h.ARMS.mg,spot_from,0.)
  for shot in h.rounds: drift[lit]+=shot.v.angle_to(spot_from.direction_to(g.craft.position))
 h.rounds.clear()
 assert(drift[1]>drift[0]*2.)
 # The button does nothing until it is ready. A pad reloads it.
 d.flares.clear()
 d.use(g)
 assert(d.flares.is_empty() and d.wait>0.)
 d.left=0.
 d.service(g)
 assert(d.ready(g))
 # Inside the smoke nobody can aim. Leaving it, or waiting, ends that.
 fit("smoke",1)
 d.reset(g)
 site=ready_for(6)
 var soldier=one(site,"rifleman")
 g.craft.position=soldier.node.position+Vector3(0.,9.,8.)
 assert(h.in_view(g,soldier) and h.sees(g,soldier))
 d.use(g)
 assert(d.hidden(g) and not h.sees(g,soldier))
 h.sound_alarm(g,site)
 h.rounds.clear()
 for i in 240:
  h.advance(g,STEP)
  d.advance(g,STEP)
 assert(h.rounds.is_empty() and d.hidden(g))
 g.craft.position.x+=d.RADIUS+1.
 assert(not d.hidden(g))
 g.craft.position.x-=d.RADIUS+1.
 var fired=0
 for i in 300:
  h.advance(g,STEP)
  d.advance(g,STEP)
  fired=maxi(fired,h.rounds.size())
 assert(not d.hidden(g) and fired>0)
 # Camouflage that matches the ground shortens the range guards see from.
 site=ready_for(6)
 var guard=one(site,"rifleman")
 for other in site.units.duplicate():
  if other!=guard:
   other.node.queue_free()
   site.units.erase(other)
 fit("desert",1)
 guard.node.position=site.center+Vector3.UP*12. # Nothing in the way.
 g.craft.position=guard.node.position+Vector3(guard.spec.sight*.93,1.,0.)
 h.advance(g,STEP)
 assert(not site.alert)
 z.loadout=z.Armory.empty()
 h.advance(g,STEP)
 assert(site.alert)
 # The stealth helicopter gets closer still, and its paint helps on top.
 for check in [["stealth",.62,false],["stealth",.57,true],["heavy",.98,true]]:
  site=ready_for(6)
  guard=one(site,"rifleman")
  for other in site.units.duplicate():
   if other!=guard:
    other.node.queue_free()
    site.units.erase(other)
  fit(check[0],1)
  guard.node.position=site.center+Vector3.UP*12.
  g.craft.position=guard.node.position+Vector3(guard.spec.sight*check[1],1.,0.)
  h.advance(g,STEP)
  assert(site.alert==check[2],check[0])
 # Radar weapons reach it less far, and missiles turn after it more slowly.
 var turns={}
 for id in ["scout","stealth"]:
  site=ready_for(12)
  z.loadout=z.Armory.empty()
  z.loadout.craft=[id]
  var battery=one(site,"sam")
  g.craft.position=battery.node.position+Vector3(0.,9.,12.)
  h.rounds.clear()
  h.launch(g,site,battery,h.ARMS.sam,battery.node.position+Vector3.UP*2.,Vector3.UP)
  turns[id]=h.rounds[0].turn
  # Hold the battery's trigger open just past the shorter reach.
  for other in site.units.duplicate():
   if other!=battery:
    other.node.queue_free()
    site.units.erase(other)
  battery.node.position=site.center+Vector3.UP*14.
  g.craft.position=battery.node.position+Vector3(h.ARMS.sam.reach*.8,4.,0.)
  h.sound_alarm(g,site)
  h.rounds.clear()
  site.pulse=0.
  var launched=false
  for i in 240:
   h.advance(g,STEP)
   launched=launched or not h.rounds.is_empty()
  assert(launched==(id=="scout"),id)
 assert(is_equal_approx(turns.stealth,turns.scout*.6))
 # A bigger aircraft catches rounds that pass the scout by.
 for check in [["scout",false],["heavy",true]]:
  site=ready_for(6)
  z.loadout=z.Armory.empty()
  z.loadout.craft=[check[0]]
  g.craft.position=site.center+Vector3.UP*20.
  g.hp=100.
  h.rounds.clear()
  h.launch(g,site,one(site,"rifleman"),h.ARMS.rifle,g.craft.position+Vector3(-2.,1.6,0.),Vector3.RIGHT)
  for i in 30: h.fly(g,STEP)
  assert((g.hp<100.)==check[1],check[0])
 g.hp=100.
 z.loadout=z.Armory.empty()
 z.modules={}
 # The jammer silences anti-air, launchers, aircraft and radios. Rifles fire on.
 fit("jammer",3)
 d.reset(g)
 site=ready_for(12)
 h.sound_alarm(g,site)
 h.rounds.clear()
 site.call=5.
 g.craft.position=site.center+Vector3(0.,9.,0.)
 d.use(g)
 var loud={}
 for i in 500:
  g.hp=100.
  h.advance(g,STEP)
  d.advance(g,STEP)
  for shot in h.rounds: loud[shot.by]=true
 assert(d.jamming() and site.call==0. and site.waves==0)
 assert(not loud.is_empty() and not loud.has("sam") and not loud.has("flak") and not loud.has("gunship"),str(loud))
 for i in 800:
  g.hp=100.
  h.advance(g,STEP)
  d.advance(g,STEP)
  for shot in h.rounds: loud[shot.by]=true
 assert(not d.jamming() and (loud.has("sam") or loud.has("gunship") or loud.has("flak")),str(loud))
 # Each plate stops one heavy hit. Small arms pass, and a pad rebuilds them.
 fit("reactive",1)
 d.reset(g)
 g.hp=100.
 for check in [[8.,92.,2],[13.,92.,1],[9.,92.,0],[13.,79.,0]]:
  g.harm(check[0])
  assert(is_equal_approx(g.hp,check[1]) and d.plates==check[2],"%.1f %d"%[g.hp,d.plates])
 g.craft.position=g.HOME+Vector3.UP*5.
 g.speed=Vector3.ZERO
 g.mission(STEP)
 assert(d.plates==2)
 # Touch, key and controller all reach the same button, and only when fitted.
 g.state=""
 var spot:Vector2=g.weapon_center(g.TouchRole.DEFENSE)
 for role in [g.TouchRole.GUN,g.TouchRole.ROCKET]: assert(spot.distance_to(g.weapon_center(role))>120.)
 for way in 3:
  for on in [false,true]:
   z.loadout=z.Armory.empty()
   if on: fit("flares",1)
   d.reset(g)
   g.pad=-1
   g.fingers.clear()
   var e
   if way==0:
    e=InputEventScreenTouch.new()
    e.position=spot
   elif way==1:
    e=InputEventKey.new()
    e.keycode=KEY_F
   else:
    e=InputEventJoypadButton.new()
    e.button_index=JOY_BUTTON_X
   e.pressed=true
   g._input(e)
   assert((d.wait>0.)==on and d.flares.size()==(6 if on else 0),"way %d fitted %s"%[way,on])
 g.fingers.clear()
 h.rounds.clear()
 z.modules.clear()
 z.loadout=z.Armory.empty()
 d.reset(g)
 print("PASS flares, smoke, jamming, reactive plates, recharge and the defense button")

# A soldier raises a pistol, a red star climbs, and help comes. Stopping the soldier stops the call.
func flares():
 var s=g.signals
 s.reset()
 s.stopped=0
 var site=ready_for(4)
 for u in all_of(site,["mast","comms"]): destroy(u,site)
 h.sound_alarm(g,site)
 var step=func(seconds):
  for i in roundi(seconds*60.):
   g.craft.position=site.center+Vector3(0.,34.,0.)
   h.advance(g,STEP)
   s.advance(g,STEP)
 step.call(s.FIRST+.2)
 assert(site.signaller!=null and site.signaller.figure!=null and s.stars.is_empty())
 step.call(1.5)
 assert(site.signaller.lift>.9 and site.signaller.raised>.9)             # The arm is up.
 destroy(site.signaller,site)
 step.call(.1)
 assert(site.signaller==null and site.flares==1 and site.waves==0 and s.stopped==1 and s.stars.is_empty())
 var before=all_of(site,["technical"]).size()
 step.call(s.AGAIN+s.RAISE+2.5)
 assert(site.waves==1 and site.flares==0 and all_of(site,["technical"]).size()==before+1 and s.stars.size()==1)
 var star=s.stars[0]
 step.call(1.5)
 assert(star.p.y>g.height(star.p.x,star.p.z)+20. and star.light.light_energy>1. and s.lights().size()==1)
 step.call(s.LIFE)
 assert(s.stars.is_empty() and site.waves==1)
 # Camps without a road get a squad on foot.
 var wave=h.squad(g,site,3)
 assert(wave.size()==3 and wave.all(func(u): return u.figure!=null and u.node.position.distance_to(site.center)>site.radius*.9 and g.height(u.home.x,u.home.z)>.5))
 h.reset()
 s.reset()
 print("PASS flare guns call help unless the soldier is stopped first")

func radio_and_troops():
 var site=ready_for(4)
 site.flares=0
 g.craft.position=site.center+Vector3.UP*70.
 h.sound_alarm(g,site)
 var strength=all_of(site,["technical"]).size()
 for i in int((h.CALL_TIME+1.)*60.):
  g.craft.position=site.center+Vector3.UP*70.
  h.advance(g,STEP)
 assert(site.waves==1 and all_of(site,["technical"]).size()==strength+1)
 for i in int(h.CALL_TIME*60.*3.): h.advance(g,STEP)
 assert(site.waves==h.MAX_WAVES)
 var paid=z.credits(3)
 for u in all_of(site,["technical"]):
  if not u.core: destroy(u,site)
 assert(z.credits(3)==paid)
 site=ready_for(4)
 site.flares=0
 for u in all_of(site,["mast","comms"]): destroy(u,site)
 assert(not h.has_radio(site) and site.alert)
 for i in int((h.CALL_TIME+4.)*60.): h.advance(g,STEP)
 assert(site.waves==0)
 # A medic returns a fallen soldier to the fight. Without one, the body goes.
 site=ready_for(6)
 var medic=one(site,"medic")
 var fallen=one(site,"rifleman")
 fallen.node.position=medic.node.position+Vector3(1.,0.,0.)
 destroy(fallen,site)
 assert(fallen.hp==0)
 for i in 330: h.advance(g,STEP)
 assert(fallen.hp==1 and fallen in site.units)
 destroy(medic,site)
 destroy(fallen,site)
 for i in 420: h.advance(g,STEP)
 assert(not fallen in site.units)
 print("PASS radio reinforcements, wave limit, silenced radio, no farmed credits and medic revival")

func fuel_and_supplies():
 var site=ready_for(7)
 var tank=one(site,"depot")
 var near=one(site,"gunner")
 near.node.position=tank.node.position+Vector3(4.,0.,0.)
 destroy(tank,site)
 assert(near.hp==0 and z.destroyed.has(tank.id))
 site=ready_for(4)
 var truck=one(site,"truck")
 destroy(truck,site)
 assert(h.crates.size()==1)
 g.fuel=50.
 g.rockets=2
 g.craft.position=h.crates[0].node.position+Vector3.UP*5.
 h.advance(g,STEP)
 assert(is_equal_approx(g.fuel,85.) and g.rockets==6 and h.crates.is_empty())
 h.drop_crate(g,site.center)
 g.craft.position=site.center+Vector3.UP*5.
 h.advance(g,STEP)
 assert(g.fuel==100. and g.rockets==8)
 print("PASS fuel chain blast, convoy crate, supply amounts and limits")

func air_and_water():
 var site=ready_for(10)
 # Boats stay afloat on their channel and sink when destroyed.
 var boat=one(site,"boat")
 for i in 900:
  h.advance(g,STEP)
  assert(g.height(boat.node.position.x,boat.node.position.z)<0. and absf(boat.node.position.y)<.1)
 assert(z.Strongholds.price(boat.id)==300)
 destroy(boat,site)
 for i in 400: h.advance(g,STEP)
 assert(not boat in site.units and z.destroyed.has(boat.id))
 # The scout hunts over uneven ground without touching it.
 var scout=one(site,"scout")
 h.sound_alarm(g,site)
 for i in 1200:
  g.craft.position=site.center+Vector3(sin(i*.006)*26.,6.,cos(i*.009)*26.)
  g.hp=100.
  h.advance(g,STEP)
  if scout.hp<=0: break
  var p=scout.node.position
  assert(p.y>h.sight_floor(g,p)+1.2,"scout at %s"%p)
 assert(scout.hp>0 and scout.node.position.distance_to(g.craft.position)<24.)
 destroy(scout,site)
 for i in 240: h.advance(g,STEP)
 assert(not scout in site.units)
 # An attack run marks its line first. Leaving it costs nothing. Staying does.
 var hurt={}
 for stay in [true,false]:
  site=ready_for(9)
  for u in site.units.duplicate():
   if u.kind!="hangar":
    u.node.queue_free()
    site.units.erase(u)
  h.sound_alarm(g,site)
  g.craft.position=site.center+Vector3.UP*8.
  var plane=null
  var lead=0
  for i in 900:
   h.sound_alarm(g,site)
   site.calm=0.
   h.advance(g,STEP)
   if plane==null: plane=one(site,"seaplane")
   if plane and plane.mode==1:
    lead+=1
    if not stay: g.craft.position+=h.way_out(g)*12.*STEP
   if plane and plane.mode==2: assert(plane.node.position.y>h.sight_floor(g,plane.node.position)+2.)
   if plane and plane.mode==0 and lead>0: break
  assert(plane!=null and lead>=70,"%s lead %d"%[plane,lead])
  for i in 80: h.fly(g,STEP)
  hurt[stay]=100.-g.hp
 assert(hurt[true]>5. and hurt[false]==0.,str(hurt))
 # Three sorties per alarm, and none once the hangar is gone.
 site=ready_for(9)
 g.craft.position=site.center+Vector3.UP*60.
 h.sound_alarm(g,site)
 for i in 3600:
  site.calm=0.
  h.advance(g,STEP)
  g.hp=100.
  var plane=one(site,"seaplane")
  if plane and plane.mode==2: destroy(plane,site)
 assert(site.sorties==h.SORTIES)
 site=ready_for(9)
 h.sound_alarm(g,site)
 destroy(one(site,"hangar"),site)
 for i in 900:
  site.calm=0.
  h.advance(g,STEP)
 assert(site.sorties==0)
 print("PASS patrol boats, scout flight, marked attack runs and hangar destruction")

# Keep only the named units, so one weapon can be judged alone.
func thin(site,keep:Array):
 for u in site.units.duplicate():
  if u in keep: continue
  u.node.queue_free()
  site.units.erase(u)

func highlands():
 # Launchers lose most of their homing once the last radar falls.
 var turns=[]
 for blind in [false,true]:
  var site=ready_for(13)
  g.hp=100.
  if blind:
   for u in all_of(site,["radar"]): destroy(u,site)
  var launcher=one(site,"sam")
  g.craft.position=launcher.node.position+Vector3(0.,12.,-20.)
  h.shoot(g,site,launcher,h.ARMS.sam,launcher.node.position+Vector3.UP*2.,0.)
  turns.append(h.rounds.back().turn)
 assert(is_equal_approx(turns[1],turns[0]*h.BLIND),str(turns))
 # A bunker covers its front and never the ground behind it.
 var fired={}
 for behind in [false,true]:
  var site=ready_for(11)
  var bunker=one(site,"bunker")
  thin(site,[bunker])
  h.sound_alarm(g,site)
  var out:Vector3=-bunker.node.basis.z*(-1. if behind else 1.)
  var shots=0
  for i in 600:
   g.craft.position=bunker.node.position+out*11.+Vector3.UP*7.
   g.hp=100.
   site.calm=0.
   h.advance(g,STEP)
   if bunker.burst>0: shots+=1
  fired[behind]=shots
 assert(fired[false]>20 and fired[true]==0,str(fired))
 # A spotter marks a fixed circle. Staying costs hull. Leaving does not.
 var hurt={}
 for stay in [true,false]:
  var site=ready_for(12)
  var spotter=one(site,"spotter")
  thin(site,[spotter])
  h.sound_alarm(g,site)
  g.craft.position=spotter.node.position+Vector3(8.,5.,8.)
  g.hp=100.
  var warned=0
  for i in 900:
   site.calm=0.
   h.advance(g,STEP)
   if not h.strikes.is_empty():
    warned+=1
    if not stay: g.craft.position+=h.way_out(g)*9.*STEP
   elif warned>0: break
  assert(warned>=90,"warned %d"%warned)
  hurt[stay]=100.-g.hp
 assert(hurt[true]>=10. and hurt[false]==0.,str(hurt))
 # Gunships clear the slopes and use both weapons.
 for rank in [11,12,13]:
  var site=ready_for(rank)
  var ship=one(site,"gunship")
  thin(site,[ship])
  h.sound_alarm(g,site)
  var used={}
  for i in 1500:
   var q=site.center+Vector3(sin(i*.005)*30.,0.,cos(i*.007)*30.)
   g.craft.position=Vector3(q.x,g.flight_surface(Vector2(q.x,q.z))+6.,q.z)
   g.hp=100.
   site.calm=0.
   h.advance(g,STEP)
   var p=ship.node.position
   assert(p.y>h.sight_floor(g,p)+1.2,"gunship %d at %s"%[rank,p])
   if ship.burst>0: used[ship.arm()]=true
  assert(used.size()==2,str(used))
 # Berserkers close in from their posts but stay inside the perimeter.
 var site=ready_for(11)
 var brute=one(site,"berserker")
 thin(site,[brute])
 h.sound_alarm(g,site)
 g.craft.position=brute.home+Vector3(14.,7.,6.)
 var start=h.flat(brute.node.position,g.craft.position)
 for i in 420:
  g.hp=100.
  site.calm=0.
  h.advance(g,STEP)
 assert(h.flat(brute.node.position,g.craft.position)<start-5. and h.flat(brute.node.position,site.center)<site.radius+1.)
 print("PASS radar guidance, bunker blind side, marked barrages, gunship flight and berserker charge")

func urban():
 # A frigate shrugs off every hit until its four guns are gone.
 var site=ready_for(14)
 var ship=one(site,"frigate")
 var guns=all_of(site,["deckgun","ciws"])
 assert(ship.spec.has("boss") and guns.size()==4 and guns.all(func(u): return u.host==ship))
 var full:int=ship.hp
 var began:Vector3=ship.node.position
 g.craft.position=began+Vector3(0.,9.,14.)
 for i in 900:
  g.hp=100.
  h.advance(g,STEP)
  for u in guns: assert(u.node.position.distance_to(ship.node.transform*u.home)<.01)
  for end in [-12.,0.,11.]:
   var p:Vector3=ship.node.transform*Vector3(0.,0.,end)
   assert(g.height(p.x,p.z)<-1.2,"aground at %s"%p)
 assert(ship.node.position.distance_to(began)>8.)
 for i in guns.size():
  assert(not ship in h.marks(g))
  destroy(ship,site)
  # The last gun's own blast may reach the hull it was shielding.
  h.struck(g,guns[i],999,guns[i].node.position,i<guns.size()-1)
  assert(ship.hp==full and guns[i].hp==0)
 assert(ship in h.marks(g))
 destroy(ship,site)
 assert(ship.hp==0 and z.destroyed.has(ship.id))
 for i in 60*14: h.advance(g,STEP)
 assert(not ship in site.units and guns.all(func(u): return not u in site.units))
 # The survey launch waits clear of the whole patrol ring.
 for i in ship.track.size()-1:
  var along:Vector3=(ship.track[i+1]-ship.track[i]).normalized()
  for reach in [-13.,-6.,0.,6.,13.]: assert(h.flat(ship.track[i]+along*reach,g.harbor_launch.route[0])>6.,"launch %d"%i)
 # Guns stay destroyed after a break, and a sunk ship never returns.
 for sunk in [false,true]:
  site=ready_for(14)
  var gun=all_of(site,["deckgun"])[0]
  var lost=[gun]
  if sunk: lost=all_of(site,["deckgun","ciws"])+[one(site,"frigate")]
  for u in lost: destroy(u,site)
  h.reset()
  h.advance(g,STEP)
  site=h.sites[14]
  assert((one(site,"frigate")==null)==sunk)
  assert(all_of(site,["deckgun","ciws"]).size()==(0 if sunk else 3))
 # Jets use the marked line too, launch from the hangar and stay above roofs.
 for rank in [14,15]:
  site=ready_for(rank)
  thin(site,[one(site,"hangar")])
  g.craft.position=site.pad+Vector3.UP*8.
  var lead=0
  var jet=null
  for i in 1200:
   h.sound_alarm(g,site)
   site.calm=0.
   g.hp=100.
   h.advance(g,STEP)
   if jet==null: jet=one(site,"jet")
   if jet and jet.mode==1: lead+=1
   if jet and jet.mode==2: assert(jet.node.position.y>h.sight_floor(g,jet.node.position)+2.)
   if jet and jet.mode==0 and lead>0: break
  assert(jet!=null and lead>=70,"rank %d lead %d"%[rank,lead])
  h.reset()
 # The Warden hunts between the towers without touching one.
 site=ready_for(15)
 var warden=one(site,"warden")
 thin(site,[warden])
 h.sound_alarm(g,site)
 var used={}
 for i in 3600:
  var q=site.center+Vector3(sin(i*.0021)*78.,0.,cos(i*.0034)*66.)
  g.craft.position=Vector3(q.x,g.flight_surface(Vector2(q.x,q.z))+5.,q.z)
  g.hp=100.
  site.calm=0.
  h.advance(g,STEP)
  var p=warden.node.position
  assert(p.y>h.sight_floor(g,p)+1.,"warden at %s"%(p-site.center))
  if warden.burst>0: used[warden.arm()]=true
 assert(used.size()==3,str(used))
 # A tower between the aircraft and a launcher stops the missile.
 site=ready_for(15)
 thin(site,[])
 var tower:AABB=g.citadel.buildings[1]
 var level:float=tower.end.y-6.
 var beyond=Vector3(tower.end.x+14.,level,tower.get_center().z)
 var launch=Vector3(tower.position.x-10.,level,tower.get_center().z)
 var launcher=h.recruit(g,site,"sam","",launch)
 launcher.hp=0
 g.craft.position=beyond
 g.hp=100.
 h.shoot(g,site,launcher,h.ARMS.sam,launch,0.)
 for i in 240: h.fly(g,STEP)
 assert(g.hp==100. and h.rounds.is_empty())
 # Street patrols keep to the carriageway and every rooftop crew holds its roof.
 site=ready_for(15)
 var roofs=site.units.filter(func(u): return u.perch)
 assert(roofs.size()>=17)
 h.sound_alarm(g,site)
 for i in 900:
  g.hp=100.
  site.calm=0.
  g.craft.position=site.center+Vector3(sin(i*.01)*30.,40.,cos(i*.01)*30.)
  h.advance(g,STEP)
  for u in site.units:
   if u.track.size()>1 and u.hp>0: assert(g.roof_at(Vector2(u.node.position.x,u.node.position.z)).size.y==0.,u.id)
 for u in roofs: assert(u.node.position.distance_to(u.home)<.05,u.id)
 print("PASS frigate shield and sinking, strike jets, Warden flight, tower cover, streets and rooftops")

func camps():
 for rank in Zones:
  if not Zones[rank].has("camp"): continue
  var site=ready_for(rank)
  var camp:Vector3=z.camps[rank]
  # Ground forces cannot reach a camp, and its alarm distance ends a chase.
  assert(h.flat(camp,site.center)>site.radius+30.,"camp %d"%rank)
  g.craft.position=camp+Vector3.UP*4.
  assert(z.service_pad_at(g.craft.position,3)==z.CAMP+rank and z.service_pad_at(g.craft.position,2)==-1)
  g.hp=30.
  g.fuel=30.
  g.rockets=1
  g.speed=Vector3.ZERO
  for i in 240:
   h.advance(g,STEP)
   g.mission(STEP)
  assert(g.state=="" and g.hp==100. and g.fuel>99. and g.rockets==8 and not site.alert,"camp %d"%rank)
  # A loss inside the perimeter continues from the camp.
  g.craft.position=site.center+Vector3(9.,8.,4.)
  g.hp=0.
  g.mission(STEP)
  go_down()
  assert(g.state=="AIRCRAFT LOST" and z.nearest_pad(g.craft.position,3)==z.CAMP+rank)
  g.respawn()
  assert(g.state=="" and h.flat(g.craft.position,camp)<.1 and g.hp==100.)
  assert(g.craft.position.y>g.flight_surface(Vector2(camp.x,camp.z))+3.)
 # A commander's garrison is worth one blueprint, once.
 var site=ready_for(12)
 z.collected_caches.clear()
 z.modules.clear()
 assert(z.blueprints()==0 and one(site,"juggernaut").spec.has("boss"))
 for u in site.units.duplicate():
  if u.core and u.hp>0: destroy(u,site)
 assert(z.liberated.has(12) and z.blueprints()==1)
 print("PASS field camp repairs, retries beside frontier sites and the commander's blueprint")

func liberation():
 for rank in Zones:
  var site=ready_for(rank)
  var center:Vector3=site.pad
  var over:Vector3=center+Vector3.UP*5.
  assert(z.contested(rank) and not z.pad_unlocked(rank,3) and z.service_pad_at(over,3)==-1)
  g.craft.position=over
  assert(g.travel_blocker(rank)=="Destroy every target here to open this pad.")
  assert(g.atlas.site_facts(g,rank,[]).chip=="HELD   %d OF %d TARGETS LEFT"%[h.total(rank),h.total(rank)] or g.atlas.status(g,rank)=="unseen")
  var before:int=z.credits(3)
  var worth=0
  for id in z.Strongholds.targets(rank): worth+=z.Strongholds.price(id)
  for u in site.units.duplicate():
   if u.core and u.hp>0 and not u.spec.has("sinks"): destroy(u,site)
  for u in site.units.duplicate():
   if u.core and u.hp>0: destroy(u,site)
  assert(z.liberated.has(rank) and h.remaining(rank,g)==0 and not z.contested(rank))
  assert(z.credits(3)==before+worth+Zones[rank].reward)
  assert(z.pad_unlocked(rank,3) and z.service_pad_at(over,3)==rank)
  assert(h.marks(g).all(func(u): return not u in site.units) and g.atlas.site_facts(g,rank,[]).chip=="FREED")
  if rank<g.WorldZones.FIRST_HIGHLAND: assert(h.pads.has(rank))
  # Survivors hold fire. The pad repairs, and travel links it to HQ.
  for i in 90: h.advance(g,STEP)
  g.hp=50.
  g.fuel=50.
  g.rockets=0
  g.speed=Vector3.ZERO
  g.craft.position=over
  for i in 60:
   h.advance(g,STEP)
   g.mission(STEP)
  assert(g.hp>70. and g.fuel>75. and g.rockets==8 and g.active_service==rank)
  for shot in g.weapons.missiles: shot.body.queue_free()
  g.weapons.missiles.clear()
  g.state="WORLD MAP"
  assert(g.travel_to(0))
  g.state="WORLD MAP"
  assert(g.travel_to(rank))
  assert(g.craft.position.y>=g.height(center.x,center.z)+4.9)
  # A loss nearby returns to this pad with full supplies and no reload.
  g.craft.position=center+Vector3(-12.,6.,8.)
  g.hp=0.
  g.mission(STEP)
  go_down()
  assert(g.state=="AIRCRAFT LOST" and z.nearest_pad(g.craft.position,3)==rank)
  var confirm=InputEventKey.new()
  confirm.pressed=true
  confirm.keycode=KEY_ENTER
  g._input(confirm)
  assert(g.state=="" and g.hp==100. and g.fuel==100. and g.rockets==8)
  assert(Vector2(g.craft.position.x-center.x,g.craft.position.z-center.z).length()<.1)
 # The last site to fall says so.
 var last=ready_for(15)
 for rank in Zones: if rank!=15: z.liberated[rank]=true
 for u in last.units.duplicate():
  if u.core and u.hp>0: destroy(u,last)
 assert(z.liberated.size()==12 and "ALL 12 MAINLAND SITES FREE" in h.notice)
 print("PASS locked pads, bounties, liberation rewards, repair, travel and nearest-pad retry")

func write(data:Dictionary):
 var file=FileAccess.open(fixture,FileAccess.WRITE)
 file.store_string(JSON.stringify(data))
 file.close()

func saves():
 ready_for(4)
 var first=z.Strongholds.targets(5)[0]
 for id in z.Strongholds.targets(4): z.destroyed[id]=true
 z.liberated[4]=true
 z.destroyed[first]=true
 for pair in z.EMPLACEMENTS:
  for id in pair: z.destroyed[id]=true
 assert(z.write_checkpoint(fixture,3,true)==OK)
 var good=JSON.parse_string(FileAccess.get_file_as_string(fixture))
 assert(good.version==12.)
 var reader=g.WorldZones.new()
 assert(reader.read_checkpoint(fixture).completed)
 assert(reader.liberated.keys()==[4] and reader.destroyed.has(first) and reader.discovered[4])
 assert(reader.credits(3)==z.credits(3))
 # A cleared site restores every target even if the list is short.
 var short=good.duplicate(true)
 short.destroyed=[]
 write(short)
 assert(reader.read_checkpoint(fixture).completed)
 assert(reader.destroyed.has_all(z.Strongholds.targets(4)) and not reader.destroyed.has(first))
 # A stop between the last target and the reward still pays out.
 var late=good.duplicate(true)
 late.liberated=[]
 write(late)
 assert(reader.read_checkpoint(fixture).completed and reader.liberated.has(4))
 for bad in [[99],[0],[4,4],["4"],[4.5],null,4,{"4":true}]:
  var broken=good.duplicate(true)
  broken.liberated=bad
  write(broken)
  assert(reader.read_checkpoint(fixture).is_empty(),str(bad))
 var early=good.duplicate(true)
 early.completed=false
 write(early)
 assert(reader.read_checkpoint(fixture).is_empty())
 # Build 50 saves have no garrison data. Every site begins contested.
 var old=good.duplicate(true)
 old.version=8
 old.erase("liberated")
 old.installed=[]
 old.cannon_perk=""
 old.destroyed=[]
 write(old)
 assert(reader.read_checkpoint(fixture).completed and reader.liberated.is_empty() and reader.contested(4))
 # Spending beyond the ledger is refused.
 var rich=good.duplicate(true)
 rich.rescued=3
 rich.modules={"cooling":1}
 rich.loadout={"extra":["cooling"]}
 write(rich)
 assert(reader.read_checkpoint(fixture).completed and reader.power("cooling")==1 and reader.loadout.ammo.is_empty())
 rich.modules={"ap":3,"fire":3,"emp":3,"cooling":3,"splash":3}
 write(rich)
 assert(reader.read_checkpoint(fixture).is_empty() and reader.modules=={"cooling":1})
 # No blueprint has been earned here, so armor cannot be owned.
 rich.modules={"composite":1}
 rich.loadout={}
 write(rich)
 assert(reader.read_checkpoint(fixture).is_empty())
 for bad in [{"laser":1},{"cooling":0},{"cooling":4},{"cooling":1.5},{"cooling":"1"},{"cooling":true},{"high_ground":2},["cooling"],null]:
  var broken=good.duplicate(true)
  broken.modules=bad
  write(broken)
  assert(reader.read_checkpoint(fixture).is_empty(),str(bad))
 for bad in [{"extra":["cooling","cooling"]},{"extra":["racks"]},{"ammo":["cooling"]},{"extra":["high_ground"]},{"wings":[]},{"extra":"cooling"},{"extra":[1]},{"extra":["cooling","splash","racks"]},null]:
  var broken=good.duplicate(true)
  broken.modules={"cooling":1}
  broken.loadout=bad
  write(broken)
  assert(reader.read_checkpoint(fixture).is_empty(),str(bad))
 # Build 55 saves keep both perks, and both are fitted.
 var past=good.duplicate(true)
 past.version=9
 past.erase("modules")
 past.erase("loadout")
 past.installed=["cooling"]
 past.cannon_perk="high_ground"
 past.run_best_ms=9000
 write(past)
 assert(reader.read_checkpoint(fixture).completed)
 var kept=z.Armory.empty()
 kept.extra=["cooling","high_ground"]
 assert(reader.modules=={"cooling":1} and reader.loadout==kept)
 past.run_best_ms=0
 write(past)
 assert(reader.read_checkpoint(fixture).is_empty())
 DirAccess.remove_absolute(fixture)
 # Restored wrecks stay down and are not live targets.
 ready_for(4)
 h.reset()
 z.destroyed["cane-valley/flak-1"]=true
 g.craft.position=h.layouts[4].center+Vector3.UP*60.
 h.advance(g,STEP)
 var site=h.sites[4]
 assert(all_of(site,["flak"]).size()==1 and h.remaining(4,g)==h.total(4)-1)
 print("PASS version 10 saves, build 50 and 55 upgrades, interrupted reward, tampering and restored wrecks")

func cost():
 var worst=0.
 for rank in Zones:
  ready_for(rank)
  var site=h.sites[rank]
  h.sound_alarm(g,site)
  var spent=0
  for i in 600:
   g.craft.position=site.center+Vector3(sin(i*.02)*14.,7.,cos(i*.02)*14.)
   g.hp=100.
   var t=Time.get_ticks_usec()
   h.advance(g,STEP)
   spent+=Time.get_ticks_usec()-t
  worst=maxf(worst,spent/600000.)
 print("PASS garrison update cost, worst site average %.2f ms per tick"%worst)

func go_down():
 assert(g.state=="" and g.mayday.falling)
 for i in 400:
  if g.state!="": return
  g.mayday.fall(g,.05)
