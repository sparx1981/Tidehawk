extends SceneTree
# The day, the weather, and what they do to guards, wind, lamps and saves.
# godot --headless --fixed-fps 60 -s tools/sky/check.gd
const STEP=1./60.
const Swell=preload("res://swell.gd")
var g
var k
var h
var z
var fixture="user://sky-check.json"

func _initialize(): call_deferred("run")

func close(a,b) -> bool: return absf(a-b)<.002

func day():
 # The original afternoon is unchanged, so older views and the title look the same.
 var old=Vector3(-.677,.530,.510)
 assert(k.heading(k.AFTERNOON).distance_to(old)<.01)
 k.reset(k.AFTERNOON)
 assert(close(g.sun.light_energy,1.82) and g.sun.global_basis.z.distance_to(old)<.02 and k.lamps==0. and k.day==1.)
 # Values flow without jumps, across midnight too.
 var last=k.sample(23.99)
 var up=0
 for i in 2400:
  var at=i*.01
  var now=k.sample(at)
  for key in ["power","lift","day","lamps","stars"]: assert(absf(now[key]-last[key])<.06,"%s at %.2f"%[key,at])
  assert((now.tone-last.tone).length()<.03 and (now.low-last.low).length()<.05)
  assert(k.heading(at).y>=-.001 and close(k.heading(at).length(),1.))
  if now.day>.5: up+=1
  # The light swaps between sun and moon only while it is out.
  if k.heading(at).distance_to(k.heading(at-.01))>.1: assert(now.power<.06,"swap at %.2f"%at)
  last=now
 assert(up>1500 and up<1680,str(up))
 # One game hour takes a real minute, and only flying moves the clock.
 k.reset(12.)
 for i in 60: k.advance(g,1.)
 assert(close(k.hour,13.))
 g.state="PAUSED"
 g.update_view(.05)
 assert(close(k.hour,13.))
 g.state=""
 k.reset(23.98)
 for i in 3: k.advance(g,1.)
 assert(k.hour<.1 and k.clock()=="00:01" and k.label(0.)=="NIGHT")
 print("PASS original afternoon, smooth 24-minute day, moon swap, clock and pause")

func changes():
 k.random.seed=11
 k.reset()
 for i in 290: k.advance(g,1.)
 assert(k.kind=="fair","a new game opens with fair weather")
 var seen={}
 var before=k.kind
 for i in 26000:
  k.advance(g,1.)
  if k.kind!=before:
   assert(k.KINDS[before].next.has(k.kind) or k.kind in ["fair","clear"])
   if k.kind=="mist": assert(k.hour>2. and k.hour<8.1)
   if k.kind=="storm": assert(before=="rain")
   before=k.kind
  seen[k.kind]=seen.get(k.kind,0)+1
  assert(k.cover>0. and k.cover<=1. and k.rain>=0. and k.rain<=1. and k.flash<=1.)
 assert(seen.size()==k.KINDS.size(),str(seen))
 var wet=float(seen.rain+seen.storm)/26000.
 assert(wet>.08 and wet<.40,"rain share %.2f"%wet)
 # A change takes its time.
 k.reset(12.,"cloudy")
 k.change("rain")
 k.advance(g,1.)
 assert(k.rain<.01 and k.label(0.)=="CLOUDY")
 for i in 45: k.advance(g,1.)
 assert(close(k.rain,.62) and k.label(0.)=="RAIN")
 g.update_view(.001)
 assert(g.weather.intensity>.6 and g.weather.rain.visible and g.sun.light_energy<1.3)
 print("PASS six kinds of weather, early fog, storms after rain, %d%% rain and slow changes"%roundi(wet*100.))

func wind():
 k.reset(12.,"fair")
 k.advance(g,1.)
 assert(k.push(30.)==Vector3.ZERO)
 k.reset(12.,"storm")
 var most=0.
 var sum=Vector3.ZERO
 for i in 600:
  k.advance(g,.1)
  most=maxf(most,k.push(40.).length())
  sum+=k.push(0.)
 assert(most>.9 and most<2.,str(most))
 assert(k.push(0.).length()<.5)
 print("PASS storm wind of %.1f m/s at speed, gentle at a hover, none in fair weather"%most)

# The sea follows the weather, and everything that floats follows the sea.
func sea():
 var text=FileAccess.get_file_as_string("res://tide.gdshader")
 var found=[]
 var pattern=RegEx.create_from_string("wave\\(p,vec2\\(([-.\\d]+),([-.\\d]+)\\),([.\\d]+)[^,]*?(?:\\(p\\))?,([.\\d]+),mesh_step")
 for m in pattern.search_all(text): found.append([Vector2(float(m.get_string(1)),float(m.get_string(2))),float(m.get_string(3)),float(m.get_string(4))])
 var known=Swell.WAVES+Swell.ROLLERS
 assert(found.size()==known.size(),str(found))
 for i in known.size():
  assert(found[i][0].is_equal_approx(known[i][0]) and is_equal_approx(found[i][1],known[i][1]) and is_equal_approx(found[i][2],known[i][2]),str(found[i]))
 var open=Vector3(420.,0.,300.)
 assert(g.height(open.x,open.z)<-4.4)
 var tall={}
 for kind in ["mist","clear","fair","cloudy","rain","storm"]:
  k.reset(12.,kind)
  k.advance(g,.001)
  g.weather.steady=k.rain
  g.weather.peak=0.
  var most=0.
  for i in 400:
   g.atmosphere.elapsed+=.21
   most=maxf(most,absf(Swell.height(g,open)))
  tall[kind]=most
 assert(tall.mist<tall.clear and tall.clear<tall.fair and tall.fair<tall.cloudy and tall.cloudy<tall.rain and tall.rain<tall.storm,str(tall))
 assert(tall.mist<.09 and tall.storm>.75 and tall.storm<1.5 and tall.storm>tall.clear*6.,str(tall))
 # It builds over the same time as the clouds, without a jump.
 k.reset(12.,"rain")
 k.change("storm")
 var last:float=k.sea
 for i in 450:
  k.advance(g,.1)
  assert(absf(k.sea-last)<.02)
  last=k.sea
 assert(close(k.sea,k.KINDS.storm.sea))
 # The squall lifts the sea beneath it on a fair day.
 k.reset(12.,"fair")
 g.weather.peak=.9
 var under=Vector3(g.weather.center.x,0.,g.weather.center.y)
 assert(Swell.strength(g,under)>2. and close(Swell.strength(g,under+Vector3(3000.,0.,0.)),.8))
 # The launch rides the same water.
 k.reset(12.,"storm")
 var lift=0.
 for i in 200:
  g.atmosphere.elapsed+=.2
  g.harbor_launch.update_water(g,g.sea_material,g.atmosphere.elapsed,0.,false)
  lift=maxf(lift,absf(g.harbor_launch.body.position.y))
 assert(lift>.05 and lift<1.3,str(lift))
 k.reset(12.,"fair")
 g.weather.steady=0.
 print("PASS waves from %.2f m in fog to %.2f m in a storm, the same in the picture and under every hull"%[tall.mist,tall.storm])

func garrison(rank:int):
 h.reset()
 g.lamps.reset()
 g.hp=100.
 z.liberated.clear()
 var center:Vector3=h.layouts[rank].center
 g.craft.position=center+Vector3(0.,40.,90.)
 h.advance(g,STEP)
 return h.sites[rank]

func guards():
 var site=garrison(6)
 var guard=null
 for u in site.units:
  if u.kind=="rifleman": guard=u
 var out=guard.spec.sight*.8
 var spot=Vector3.ZERO
 for i in 24:
  spot=guard.node.position+Vector3(sin(i*.26),0.,cos(i*.26))*out*.96+Vector3.UP*4.
  g.craft.position=spot
  if h.in_view(g,guard): break
 k.reset(12.)
 assert(h.sees(g,guard,k.sight(0.)) and close(k.sight(0.),1.))
 k.reset(.5)
 assert(not h.sees(g,guard,k.sight(0.)) and close(k.sight(0.),.6))
 k.reset(12.,"mist")
 assert(not h.sees(g,guard,k.sight(0.)))
 k.reset(.5,"storm")
 assert(k.sight(1.)>=.45)
 print("PASS guards see %d%% as far at night, and less in rain or fog"%60)

func beams():
 var site=garrison(6)
 g.craft.position=site.center+Vector3.UP*45.
 k.reset(12.)
 g.lamps.due=0.
 g.lamps.advance(g,STEP)
 assert(g.lamps.beams.all(func(b): return b.unit==null and not b.light.visible))
 k.reset(.5)
 g.lamps.due=0.
 g.lamps.advance(g,STEP)
 var beam=null
 for b in g.lamps.beams:
  if b.unit and b.site==site: beam=b
 assert(beam!=null and beam.light.visible and beam.light.light_energy>10.)
 assert(g.lamps.beams.filter(func(b): return b.unit and b.site==site).size()<=2)
 # Put the aircraft in the light, then beside it, then high above it.
 var lamp:Vector3=beam.unit.node.position
 var tried=false
 for i in 40:
  beam.yaw=i*.157
  var ahead=Vector3(-sin(beam.yaw),0.,-cos(beam.yaw))
  g.craft.position=lamp+ahead*20.+Vector3.UP*5.
  if not h.in_view(g,beam.unit): continue
  tried=true
  var gap:Vector3=g.craft.position-lamp
  assert(g.lamps.finds(beam,gap))
  assert(not g.lamps.finds(beam,gap.rotated(Vector3.UP,.4)) and not g.lamps.finds(beam,gap+Vector3.UP*20.) and not g.lamps.finds(beam,gap*2.))
  site.alert=false
  g.lamps.sweep(g,beam,1.,.001)
  assert(site.alert,"a searchlight raises the alarm")
  break
 assert(tried)
 # Once alert it follows the aircraft, and it dies with its post.
 g.craft.position=lamp+Vector3(12.,6.,12.)
 if h.in_view(g,beam.unit):
  for i in 240: g.lamps.sweep(g,beam,1.,STEP)
  var gap:Vector3=g.craft.position-lamp
  assert(absf(angle_difference(beam.yaw,atan2(-gap.x,-gap.z)))<.05)
 var post=beam.unit
 post.hp=0
 g.lamps.due=0.
 g.lamps.advance(g,STEP)
 assert(beam.unit!=post)
 print("PASS searchlights sweep at night, raise the alarm, follow, and go out with their post")

func lamps():
 k.reset(.5)
 h.reset()
 g.craft.position=z.POSITIONS[0]+Vector3.UP*6.
 for i in 120: g.lamps.advance(g,STEP)
 var lit=g.lamps.pool.filter(func(p): return p.light.visible)
 assert(not lit.is_empty() and lit[0].light.position.distance_to(z.pad_point(0))<4.5)
 k.reset(12.)
 for i in 120: g.lamps.advance(g,STEP)
 assert(g.lamps.pool.all(func(p): return not p.light.visible))
 g.atmosphere.night=1.
 g.atmosphere.update_effects(.01,g.craft,Vector3.ZERO)
 assert(g.atmosphere.beam.spot_range>25.)
 g.atmosphere.night=0.
 g.atmosphere.update_effects(.01,g.craft,Vector3.ZERO)
 assert(close(g.atmosphere.beam.spot_range,8.))
 print("PASS pad lamps and the landing light after dark")

func saves():
 for id in z.POSITIONS.size(): pass
 g.checkpoint_path=fixture
 z.liberated.clear()
 z.destroyed.clear()
 for pair in z.EMPLACEMENTS:
  for id in pair: z.destroyed[id]=true
 k.reset(20.25,"rain")
 assert(g.save_checkpoint()==OK)
 var reader=g.WorldZones.new()
 assert(reader.read_checkpoint(fixture).completed and reader.outlook==[20.25,"rain"])
 var good=JSON.parse_string(FileAccess.get_file_as_string(fixture))
 for bad in [null,[1.],["x","rain"],[3.,4.]]:
  good.sky=bad
  var file=FileAccess.open(fixture,FileAccess.WRITE)
  file.store_string(JSON.stringify(good))
  file.close()
  assert(reader.read_checkpoint(fixture).completed and reader.outlook.is_empty())
 good.version=11
 good.erase("sky")
 var file=FileAccess.open(fixture,FileAccess.WRITE)
 file.store_string(JSON.stringify(good))
 file.close()
 assert(reader.read_checkpoint(fixture).completed and reader.outlook.is_empty())
 DirAccess.remove_absolute(fixture)
 g.checkpoint_path=""
 print("PASS the hour and weather are saved, and older or damaged saves start a fair morning")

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
 k=g.sky
 h=g.hostiles
 z=g.world_zones
 day()
 changes()
 wind()
 sea()
 guards()
 beams()
 lamps()
 saves()
 g.queue_free()
 await process_frame
 quit()
