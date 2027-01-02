extends SceneTree
# Sunbeams, lamp glow, haze, shadows, corner shade, speed effects, wheel tracks and the LIGHT tab.
# godot --headless --path . --fixed-fps 60 -s tools/light/check.gd
const STEP=1./60.
var g
var p
var r

func _initialize(): call_deferred("run")

func close(a,b,by=.01) -> bool: return absf(a-b)<by

func look(from:Vector3,hour:float,weather:String,turn=0.,tilt=0.):
 g.sky.reset(hour,weather)
 g.craft.position=from
 g.cam.position=from
 var sun:Vector3=g.sky.heading(hour)
 var flat=Vector3(sun.x,0.,sun.z).normalized().rotated(Vector3.UP,turn)
 g.cam.look_at(from+flat+Vector3.UP*tilt)
 g.cam.force_update_transform()
 g.sky.advance(g,.0001)
 r.reset()
 r.advance(g,20.)
 g.sky.advance(g,.0001)

func spot(want:int,tall=1.8) -> Vector3:
 var rng=RandomNumberGenerator.new()
 rng.seed=3
 for i in 20000:
  var q=Vector2(rng.randf_range(-700.,5200.),rng.randf_range(-4200.,-250.))
  var y:float=g.height(q.x,q.y)
  if y<3. or g.forest.biome(q,y,0.)!=want or g.roof_at(q,6.).size.y!=0.: continue
  return Vector3(q.x,y+tall,q.y)
 return Vector3.ZERO

func air():
 var beach=Vector3(-40.,24.,-420.)
 look(beach,18.3,"clear")
 var dusk=[r.shafts.visible,r.flare.visible,g.environment.glow_intensity,g.environment.adjustment_saturation,r.low_sun]
 assert(dusk[0] and dusk[1] and dusk[4]>.5,str(dusk))
 assert(not r.halos.visible or r.halos.multimesh.visible_instance_count>=0)
 look(beach,18.3,"clear",PI)
 assert(not r.shafts.visible and not r.flare.visible)
 look(beach,12.5,"clear")
 assert(r.low_sun<.05 and g.environment.adjustment_saturation<dusk[3])
 look(beach,18.3,"storm")
 assert(not r.flare.visible and r.clear<.2)
 # Rays between the trees in the jungle, and an eye that adjusts to the shade.
 var jungle=spot(g.forest.RAINFOREST)
 g.forest.stream(g,jungle,100000)
 look(jungle,9.,"clear")
 assert(r.canopy.visible and r.canopy.multimesh.visible_instance_count>4,str(r.canopy.multimesh.visible_instance_count))
 # They lie along the sunlight. The glass of a cockpit once took the place of their shader, and they stood upright.
 var code:String=r.canopy.material_override.shader.code
 assert("sky_sun.xyz*(VERTEX.y+.5)" in code and r.canopy.material_override.shader!=load("res://cockpit_glass.gdshader"))
 var shade:float=g.environment.tonemap_exposure
 var thick:float=r.air.x
 look(spot(g.forest.DRY,40.),9.,"clear",PI)
 assert(g.environment.tonemap_exposure<=shade and r.air.x<thick,"%s %s"%[g.environment.tonemap_exposure,shade])
 # A blast dazzles for a moment, and only close by.
 r.dazzle(g,g.cam.position+Vector3(300.,0.,0.),1.)
 assert(r.punch==0.)
 r.dazzle(g,g.cam.position+Vector3(10.,0.,0.),.55)
 assert(r.punch>.4)
 r.advance(g,.01)
 var bright:float=g.environment.glow_intensity
 for i in 60: r.advance(g,STEP)
 assert(r.punch==0. and g.environment.glow_intensity<bright)
 print("PASS sunbeams, flare, rays in the jungle, haze by landscape and dazzle")

func night():
 var lamp:Vector3=g.citadel.streetlights[0]
 var from=lamp+Vector3(12.,2.,12.)
 look(from,23.,"clear")
 var many:int=r.halos.multimesh.visible_instance_count
 assert(r.halos.visible and r.rounds.visible and many>3 and r.rounds.multimesh.visible_instance_count>0,"%s %s %d %d"%[r.halos.visible,r.rounds.visible,many,r.rounds.multimesh.visible_instance_count])
 for l in r.fixed: assert(l[0].distance_to(from)<=250.1)
 # Patches of light lie on the ground, under the lamps.
 var patch:Vector3=r.lit.filter(func(l): return l[1]>.25)[0][0].origin
 assert(absf(patch.y-g.flight_surface(Vector2(patch.x,patch.z)))<.5,str(patch))
 look(from,12.,"clear")
 assert(not r.rounds.visible and r.fixed.is_empty())
 print("PASS %d lamps glow at night and none by day"%many)
 # Headlights glow toward whoever they shine at, not toward the driver behind them.
 var c=g.roads.courses[9]
 var d:Vector2=(c[0][161]-c[0][160]).normalized()
 var p=Vector3(c[0][160].x,c[1][160],c[0][160].y)
 var f=Vector3(d.x,0.,d.y)
 g.rover.station(g,"pickup",p,atan2(-d.x,-d.y))
 g.rover.enter(g)
 g.sky.reset(23.,"clear")
 g.rover.view(g,STEP)
 assert(g.rover.lamp.visible and g.rover.lenses().size()==2)
 var seen=[]
 for eye in [p-f*6.+Vector3.UP*2.,p+f*12.+Vector3.UP*1.2]:
  g.cam.global_position=eye
  var sum=0.
  for l in r.moving(g,eye,1.): if l.size()>6 and l[0].distance_to(p)<4.: sum+=l[5]*smoothstep(-.02,.45,l[6].dot(l[0].direction_to(eye)))
  seen.append(sum)
 assert(seen[0]<.01 and seen[1]>1.,str(seen))
 # Each broken lamp takes its glow and half of the light.
 var full:float=g.rover.lamp.light_energy
 g.rover.dents.bits=1
 g.rover.view(g,STEP)
 assert(g.rover.lenses().size()==1 and g.rover.lamp.light_energy<full*.8)
 g.rover.dents.bits=3
 g.rover.view(g,STEP)
 assert(g.rover.lenses().is_empty() and not g.rover.lamp.visible)
 g.rover.remove(g)
 g.player=g.craft
 print("PASS headlights glow forward only, and broken ones go dark")

func shadows():
 var wood=spot(g.forest.RAINFOREST)
 g.forest.stream(g,wood,100000)
 var n=0
 for block in g.forest.blocks.values():
  var cast=block.get_child(1)
  assert(cast.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and cast.multimesh==block.multimesh)
  n+=1
 assert(n>0)
 # Further from the ground the shadows reach further, in steps.
 var ends=[]
 for up in [3.,60.,140.]:
  look(wood+Vector3.UP*up,11.,"clear")
  ends.append(g.sun.directional_shadow_max_distance)
  assert(g.sun.directional_shadow_split_1<g.sun.directional_shadow_split_2 and g.sun.directional_shadow_split_2<g.sun.directional_shadow_split_3 and g.sun.directional_shadow_split_3<1.)
  for m in g.forest.ground_materials: assert(close(m.get_shader_parameter("shadow_reach"),ends[-1],.1))
 assert(close(ends[0],150.,1.) and ends[1]>ends[0] and ends[2]>ends[1],str(ends))
 assert(g.sun.shadow_enabled and g.sun.shadow_opacity>.3)
 p.put(g,"shadows",0)
 for m in g.forest.ground_materials: assert(m.get_shader_parameter("shadow_reach")==0.)
 p.put(g,"shadows",3)
 print("PASS %d blocks of trees cast real shadows, which reach %s m"%[n,str(ends)])

# Each row does what it says, and the quality level sets them all.
func rows():
 look(Vector3(-40.,24.,-420.),18.3,"clear")
 for pair in [["beams",r.shafts],["flare",r.flare],["halos",r.halos]]:
  p.put(g,pair[0],0)
  r.advance(g,STEP)
  assert(not pair[1].visible,pair[0])
  p.put(g,pair[0],1)
  r.advance(g,STEP)
  assert(pair[1].visible,pair[0])
 p.put(g,"haze",0)
 r.advance(g,STEP)
 assert(g.mist_material.get_shader_parameter("veil").x==0.)
 p.put(g,"haze",1)
 r.advance(g,STEP)
 assert(g.mist_material.get_shader_parameter("veil").x>0.)
 var taps=[]
 for i in 3:
  p.put(g,"corners",i)
  assert(g.occlusion.visible==(i>0))
  taps.append(g.occlusion.material_override.get_shader_parameter("taps"))
 assert(taps[2]>taps[1])
 p.put(g,"quality",0)
 assert(not g.occlusion.visible and p.of("beams")==0 and p.of("blur")==0 and p.of("focus")==0)
 p.put(g,"quality",3)
 assert(g.occlusion.visible and p.of("beams")==2 and p.of("blur")==2 and p.of("focus")==2)
 p.put(g,"quality",2)
 # A settings file from before these rows existed keeps its level.
 var folder=OS.get_cache_dir().path_join("tidehawk_light_%d.cfg"%Time.get_ticks_usec())
 for level in 4:
  var old=ConfigFile.new()
  for id in p.PRESETS[level]: if id not in ["corners","beams","haze","halos","flare","blur","focus"]: old.set_value("options",id,p.PRESETS[level][id])
  assert(old.save(folder)==OK)
  p.path=folder
  p.restore(g)
  assert(p.quality()==level,str(level))
 DirAccess.remove_absolute(folder)
 p.path=""
 p.values=p.defaults()
 p.apply(g)
 print("PASS every light option switches, and older settings files keep their level")

func speed():
 var q=g.rush
 g.place_at(0)
 g.state=""
 var settle=func(v:float):
  g.speed=Vector3.FORWARD.rotated(Vector3.UP,g.craft.rotation.y)*v
  for i in 240: q.advance(g,STEP)
  g.update_camera(STEP)
  q.view(g)
 for mode in [1,2]:
  g.set_camera(mode)
  settle.call(0.)
  var still:float=g.cam.fov
  assert(not q.visible)
  settle.call(42.)
  assert(close(g.cam.fov-still,q.KICK[mode],.1) and q.visible,"%d %s"%[mode,g.cam.fov-still])
  assert(close(g.reflected.fov,g.cam.fov,.001))
 # The streaks run away from the point you fly toward.
 assert(q.paint.get_shader_parameter("course").z>.7)
 p.put(g,"blur",0)
 q.view(g)
 assert(not q.visible)
 p.put(g,"blur",1)
 p.put(g,"wide",0)
 settle.call(42.)
 assert(q.kick(g,2)==0. and q.visible)
 p.put(g,"wide",1)
 p.put(g,"calm",1)
 settle.call(42.)
 assert(q.kick(g,2)==0. and not q.visible)
 p.put(g,"calm",0)
 g.state="PAUSED"
 q.view(g)
 assert(not q.visible)
 g.state=""
 settle.call(0.)
 g.set_camera(0)
 print("PASS the view opens and blurs with speed, and Reduced motion stops both")

# Drives a vehicle in a straight line, and returns how many pieces of track it left.
# Without a screen the pieces cannot be read back, so their end points are checked.
func track(from:Vector3,heading:float,kind:String,push=.7,seconds=3.,turn=0.) -> int:
 var v=g.rover
 g.walker.active=false
 g.forest.stream(g,from,100000)
 v.station(g,kind,from,heading)
 v.enter(g)
 var ruts=v.ruts
 ruts.multimesh.visible_instance_count=0
 ruts.next=0
 ruts.lift()
 for i in roundi(seconds*60.):
  v.bump_wait=1.
  g.walker.trunks.clear()
  v.drive(g,push,turn,false,STEP)
  ruts.advance(g,STEP)
  for end in ruts.ends.values(): assert(absf(end[0].y-v.floor_at(g,end[0],end[0].y+.3))<.1,str(end[0]))
 var n:int=ruts.multimesh.visible_instance_count
 v.leave()
 return n

func wheels():
 var ruts=g.rover.ruts
 var feel=func(want:int) -> float: return ruts.feel(g,spot(want,0.))
 ruts.soak=0.
 var dry=feel.call(g.forest.DRY)
 var jungle=feel.call(g.forest.RAINFOREST)
 assert(dry<.35 and jungle>dry+.2,"%s %s"%[dry,jungle])
 ruts.soak=1.
 assert(feel.call(g.forest.DRY)>dry+.3)
 ruts.soak=0.
 var bay=g.full_world.beaches.bays[0]
 var sands=Vector3.ZERO
 for i in 400:
  var q:Vector2=bay.box.position+Vector2(fposmod(i*.618,1.),fposmod(i*.381,1.))*bay.box.size
  if g.full_world.beaches.sand(q)>.95 and g.height(q.x,q.y)>.3: sands=Vector3(q.x,g.height(q.x,q.y),q.y)
 assert(sands!=Vector3.ZERO)
 ruts.feel(g,sands)
 assert(ruts.sandy>.9 and ruts.soft>.6)
 # Four wheels, one piece every .62 m or so, on the ground and behind the vehicle.
 var start=spot(g.forest.FARM,0.)
 var n=track(start,0.,"pickup")
 var far:float=g.rover.base.distance_to(start)
 assert(n>12 and n<=far/ruts.STEP*4.+8.,"%d pieces in %.1f m"%[n,far])
 # A road keeps its surface unless the vehicle slides.
 var road=[]
 for course in g.roads.courses:
  var line:PackedVector2Array=course[0]
  for i in range(20,line.size()-60,20):
   var a=line[i]
   var b=line[i+40]
   if road.is_empty() and Geometry2D.get_closest_point_to_segment(line[i+20],a,b).distance_to(line[i+20])<.3: road=[Vector3(a.x,g.roads.deck(a),a.y),atan2(a.x-b.x,a.y-b.y)]
 assert(not road.is_empty())
 assert(track(road[0],road[1],"pickup",.4,1.5)==0)
 # Old pieces make room for new ones.
 for i in ruts.COUNT*2: ruts.lay(0,start+Vector3(i*.7,0.,0.),Vector3.UP,.2,.5)
 assert(ruts.multimesh.visible_instance_count==ruts.COUNT)
 # Rain fills the ground faster than it drains.
 g.weather.intensity=.8
 for i in 60: ruts.advance(g,1.)
 assert(ruts.soak==1.)
 g.weather.intensity=0.
 for i in 60: ruts.advance(g,1.)
 assert(ruts.soak>.6 and close(ruts.material_override.get_shader_parameter("flood"),ruts.soak))
 print("PASS %d pieces of track in %.0f m, deeper in mud, none on a road"%[n,far])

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
 p=g.preferences
 r=g.radiance
 air()
 night()
 shadows()
 rows()
 speed()
 wheels()
 g.queue_free()
 await process_frame
 quit()
