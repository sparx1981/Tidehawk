extends RefCounted
# How the patrol boat rides the sea: steering, waves, shores, its wake and the moorings.
# rover.gd owns the boat's place, gun, camera and damage, and asks this file for the rest.
const Cast=preload("res://cast.gd")
const BoatKit=preload("res://boat_kit.gd")
const Swell=preload("res://swell.gd")
# Pads with open water close by: [x, z, heading]. Made by tools/boats/docks.gd.
const DOCKS={
 0:[-13.4,13.2,2.09],
 1:[-15.8,-26.1,0.0],
 2:[13.8,-41.1,0.0],
 3:[28.0,-8.0,-2.09],
 4:[-29.5,-34.2,0.0],
 5:[-110.0,43.0,2.88],
 6:[-230.9,-28.9,0.52],
 7:[-236.0,-10.6,0.26],
 8:[-42.5,-73.5,-1.83],
 9:[-127.0,-185.0,-1.83],
 10:[-248.7,-121.3,0.26],
 14:[3768.0,-2333.5,-3.14]
}
const AROUND=17.         # Metres from a mooring that count as being there.
const FLOATS=-.30        # The hull touches where the seabed is higher than this.
const LOW=2.1            # A road lower than this blocks the way.
const FALL=12.
const TRAIL=12
const SPACING=3.4
const SINKING=5.
const HALF=Vector2(1.9,.9) # Where a hull feels the waves: metres ahead and to the side of its middle.
var kit=BoatKit.new()
var crew:=MeshInstance3D.new()
var buoys={}
var trail:=PackedVector4Array()
var run=0.               # Distance covered since the last point of the wake.
var level=0.             # Height of the water under the hull.
var planing=0.
var spray=0.
var ripple=0.
var sinking=-1.
var smooth=0.            # The camera's own height, steadier than the hull.
var wash:=AudioStreamPlayer.new()

func build(g,v):
 Cast.dress(crew,"driver")
 crew.hide()
 v.chassis.add_child(crew)
 wash.stream=rush()
 wash.volume_db=-80.
 v.add_child(wash)
 trail.resize(TRAIL)
 for id in DOCKS:
  var buoy=MeshInstance3D.new()
  buoy.mesh=buoy_mesh()
  buoy.material_override=g.hostiles.kit.paint
  buoy.visibility_range_end=420.
  buoy.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
  g.add_child(buoy)
  buoys[id]=buoy

# Who drives: standing at the wheel of a boat, or astride a bike or a jet ski.
func crewed(id:String,shape:Dictionary):
 if shape.has("seat"):
  Cast.dress(crew,"rider")
  Cast.perform(crew,"ride:trail" if id=="moth" else "ride:ski")
  crew.position=shape.seat
  return
 Cast.dress(crew,"driver")
 if shape.has("helm"):
  Cast.perform(crew,"steer")
  crew.position=shape.helm

func buoy_mesh() -> ArrayMesh:
 var f=BoatKit.Kit.Forge.new()
 f.tint("d8612c").tube(Vector3(0.,.06,0.),.46,.52,.50,Vector3.ZERO,16).tube(Vector3(0.,.42,0.),.52,.26,.24,Vector3.ZERO,16)
 f.tint("e6dcc0").tube(Vector3(0.,.10,0.),.535,.535,.12,Vector3.ZERO,16)
 f.tint("2b2f2f").tube(Vector3(0.,.98,0.),.05,.04,.95,Vector3.ZERO,8)
 for k in 3:
  var a=TAU*k/3.
  BoatKit.Land.rod(f,Vector3(cos(a)*.24,.50,sin(a)*.24),Vector3(cos(a)*.05,1.20,sin(a)*.05),.018,5)
 f.tint("0c8f6c",true).tube(Vector3(0.,1.52,0.),.10,.08,.17,Vector3.ZERO,10)
 f.tint("2b2f2f").tube(Vector3(0.,1.63,0.),.11,.05,.05,Vector3.ZERO,10)
 return f.commit()

# A loop of rushing water. Its volume follows the speed.
func rush() -> AudioStreamWAV:
 var rate=22050
 var count=int(rate*1.6)
 var bytes=PackedByteArray()
 bytes.resize(count*2)
 var random=RandomNumberGenerator.new()
 random.seed=41
 var low=0.
 var slow=0.
 var raw=[]
 for i in count:
  low=lerpf(low,random.randf_range(-1.,1.),.34)
  slow=lerpf(slow,low,.05)
  raw.append((low-slow)*(.78+.22*sin(TAU*i/count*3.)))
 # The tail fades into the start, so the loop has no seam.
 var blend=int(rate*.2)
 var length=count-blend
 for i in length:
  var t=minf(1.,float(i)/blend)
  var sample:float=raw[i]*t+(raw[length+i]*(1.-t) if i<blend else 0.)
  bytes.encode_s16(i*2,int(clampf(sample*1.5,-1.,1.)*13000.))
 var wave=AudioStreamWAV.new()
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate=rate
 wave.data=bytes
 wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
 wave.loop_end=length
 return wave

# ---- Moorings ----

func dock(id:int) -> Vector3: return Vector3(DOCKS[id][0],0.,DOCKS[id][1])

# The open mooring closest to a point, or -1.
func nearest(g,p:Vector3) -> int:
 var best=-1
 var least=INF
 for id in DOCKS:
  if not g.world_zones.pad_unlocked(id,g.stage): continue
  var far=Vector2(DOCKS[id][0]-p.x,DOCKS[id][1]-p.z).length()
  if far<least:
   least=far
   best=id
 return best

# The mooring the boat is at, or -1.
func at_dock(g,p:Vector3) -> int:
 var id=nearest(g,p)
 return id if id>=0 and g.walker.flat(dock(id),p)<AROUND else -1

# ---- Water ----

static func depth(g,p:Vector3) -> float: return -g.height(p.x,p.z)

# Too shallow, or under a road too low to pass.
func barred(g,p:Vector3) -> bool:
 if g.height(p.x,p.z)>FLOATS: return true
 var road:float=g.roads.deck(Vector2(p.x,p.z))
 return road>.05 and road<LOW

# ---- Driving ----

# One step at the wheel. gas and turn run from -1 to 1.
func drive(v,g,push_on:float,turn:float,hand:bool,dt:float):
 var spec:Dictionary=v.spec
 var f:Vector3=v.facing()
 var side=f.cross(Vector3.UP)
 var along:float=v.velocity.dot(f)
 var slide:float=v.velocity.dot(side)
 var deep=depth(g,v.base)
 var thin=1.-smoothstep(.32,.68,deep)
 var top:float=spec.rough*lerpf(1.,.86,g.weather.intensity)*lerpf(1.,.24,thin)
 var old=along
 if v.grounded:
  if hand: along=move_toward(along,0.,dt*12.)
  elif push_on*along<-.4: along=move_toward(along,0.,dt*13.*absf(push_on))
  elif push_on!=0.:
   var want=top*(push_on if push_on>0. else push_on*.24)
   var pull:float=spec.power*clampf(1.2-absf(along)/maxf(top,.1),.14,1.)
   # It takes a moment to climb over its own bow wave.
   if along>0.: pull*=lerpf(.60,1.,smoothstep(5.,11.,along))
   along=move_toward(along,want,dt*(pull if absf(along)<absf(want) else 5.+9.*thin))
  else: along=move_toward(along,0.,dt*(1.1+absf(along)*.17+6.*thin*minf(1.,absf(along))))
  var grip:float=spec.grip*(.60 if hand else 1.)*lerpf(.55,1.,smoothstep(2.,12.,absf(along)))+absf(slide)*.55
  var held=move_toward(slide,0.,dt*grip)
  if absf(along)>2.: along=signf(along)*sqrt(along*along+(slide*slide-held*held)*.5)
  slide=held
  v.wheel_turn=move_toward(v.wheel_turn,turn,dt*3.4)
  # An outboard steers with its thrust, and with the water running past it.
  var bite=minf(1.,absf(along)/6.+absf(push_on)*.55)
  var most=minf(spec.turn,17.5*spec.get("carve",1.)/maxf(absf(along),4.))*(1.45 if hand and absf(along)>5. else 1.)
  v.spin=lerpf(v.spin,v.wheel_turn*most*bite*(1. if along>-.6 else -1.),1.-exp(-dt*3.4))
 else: v.spin*=exp(-dt*.5)
 v.yaw=wrapf(v.yaw-v.spin*dt,-PI,PI)
 planing=lerpf(planing,smoothstep(7.,16.,absf(along)),1.-exp(-dt*2.6))
 # The bow lifts while it climbs onto the plane. The hull banks into turns.
 var hump=smoothstep(1.5,6.5,along)*(1.-smoothstep(9.,17.,along))
 var trim=.105*hump*clampf(push_on,0.,1.)+.040*planing+clampf((along-old)/maxf(dt,.0001)*.004,-.07,.06)
 v.lean=v.lean.lerp(Vector2(trim,clampf(v.spin*along*-.019,-.34,.34)*spec.sway),1.-exp(-dt*3.6))
 v.velocity=f*along+side*slide+Vector3.UP*v.velocity.y
 var step:Vector3=v.velocity.slide(Vector3.UP)*dt
 v.base+=step
 var bounds:Rect2=g.hostiles.frontier.sea()
 v.base.x=clampf(v.base.x,bounds.position.x,bounds.end.x)
 v.base.z=clampf(v.base.z,bounds.position.y,bounds.end.y)
 shore(v,g)
 v.contact(g,dt)
 settle(v,g,dt)
 wake(v,g,along,dt)

# Push off from sand, banks and low bridges.
func shore(v,g):
 var r:float=v.shape.wide*.5
 for rib in v.ribs():
  if g.height(rib.x,rib.z)<-2.6 and g.roads.deck(Vector2(rib.x,rib.z))<.05: continue
  var out=Vector3.ZERO
  var hits=0
  for i in 8:
   var way=Vector3.FORWARD.rotated(Vector3.UP,TAU*i/8.)
   if not barred(g,rib+way*r): continue
   out-=way
   hits+=1
  if hits==0: continue
  if out.length()<.1: out=-v.velocity.slide(Vector3.UP) if v.velocity.length()>.5 else dock_way(g,v)
  out=out.normalized()
  var into:float=-v.velocity.dot(out)
  v.base+=out*(.05+.03*hits)
  if into>0.: v.velocity+=out*into
  # A glancing touch turns the bow along the shore.
  v.yaw=wrapf(v.yaw+clampf((rib-v.base).cross(out).y*.016,-.026,.026),-PI,PI)
  if into>9.: v.hurt(g,(into-8.)*(into-8.)*.055+1.,"the shore",into)
  if into>1.5 and v.told<=0.:
   v.told=4.
   var road:float=g.roads.deck(Vector2(rib.x,rib.z)-Vector2(out.x,out.z)*r)
   g.hostiles.say("THE BRIDGE IS TOO LOW" if road>.05 and road<LOW and g.height(rib.x-out.x*r,rib.z-out.z*r)<FLOATS else "TOO SHALLOW FOR THE BOAT",1.8)

func dock_way(g,v) -> Vector3:
 var id=nearest(g,v.base)
 return (dock(id)-v.base).slide(Vector3.UP) if id>=0 else Vector3.FORWARD

# Float on the waves. A fast hull skips from crest to crest.
func settle(v,g,dt:float):
 var f:Vector3=v.facing()
 var side=f.cross(Vector3.UP)
 var half:Vector2=v.shape.get("half",HALF)
 var bow=Swell.height(g,v.base+f*half.x)
 var stern=Swell.height(g,v.base-f*half.x)
 var port=Swell.height(g,v.base-side*half.y)
 var star=Swell.height(g,v.base+side*half.y)
 var was=level
 level=(bow+stern+port+star)*.25
 var rise:float=clampf((level-was)/maxf(dt,.0001),-3.,3.)
 var line=level+.11*planing
 var deep:float=line-v.base.y
 var old:float=v.velocity.y
 if deep>-.05:
  if not v.grounded and old<-1.6: slam(v,g,-old)
  v.grounded=true
  v.velocity.y+=clampf(deep*84.-(v.velocity.y-rise)*12.,-FALL,70.)*dt
 else:
  v.velocity.y-=FALL*dt
  v.grounded=deep>-.22
 v.base.y=clampf(v.base.y+v.velocity.y*dt,-.6,6.)
 var calm=1.-.45*planing
 var normal=(Vector3.UP-f*(bow-stern)/(half.x*2.)*calm-side*(star-port)/(half.y*2.)*calm).normalized()
 v.up=v.up.slerp(normal if v.grounded else Vector3.UP,1.-exp(-dt*5.5)).normalized()
 v.sprung=0.
 pose(v,f)

func slam(v,g,hard:float):
 for i in 12:
  var way=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12.)
  g.weapons.puff(v.base+way*1.2+Vector3.UP*.1,way*(1.6+hard)+v.velocity*.35+Vector3.UP*(1.+hard*.5),Color(.84,.92,.94,.5),.55,.16,.6,7.)
 v.say(g,g.impacts.thud,lerpf(-26.,-13.,clampf(hard/8.,0.,1.)),.7)
 g.atmosphere.waves.splash(v.base,minf(.5,hard*.09))
 if hard>v.spec.land and v.active: v.hurt(g,minf(30.,(hard-v.spec.land)*4.),"the water",hard)

func pose(v,f:Vector3):
 v.position=v.base+Vector3.UP*v.MIDDLE
 v.basis=Basis(f.cross(v.up).normalized(),v.up,-f.slide(v.up).normalized()).orthonormalized()
 v.chassis.position=Vector3.DOWN*v.MIDDLE
 v.chassis.rotation=Vector3(v.lean.x,0.,v.lean.y)
 v.bodywork.position=Vector3.ZERO
 v.mount.position=v.shape.get("mount",Vector3.ZERO)
 if v.ridden():
  v.steer()
  for i in v.shape.racks.size(): v.wheels[i].transform=v.chassis.transform*Transform3D(Basis.IDENTITY,v.shape.racks[i])
 if not v.shape.has("motors"): return
 for i in 2:
  # The motors hang on the hull, so they follow its trim.
  var hold:Transform3D=v.chassis.transform*Transform3D(Basis.IDENTITY,v.shape.motors[i])
  v.wheels[i].transform=hold*Transform3D(Basis(Vector3.UP,v.wheel_turn*.46),Vector3.ZERO)

# ---- An empty boat ----

# It drifts to a stop and bobs. A wreck goes down.
func idle(v,g,dt:float):
 if g.player.position.distance_squared_to(v.position)>90000.: return
 if v.wrecked:
  sinking+=dt
  v.base.y=-.32*sinking-.02*sinking*sinking
  v.up=v.up.slerp((Vector3.UP-v.facing()*.9).normalized(),1.-exp(-dt*.5)).normalized()
  pose(v,v.facing())
  if fmod(sinking,.16)<dt: g.weapons.puff(Vector3(v.base.x+randf_range(-1.2,1.2),.05,v.base.z+randf_range(-1.8,1.8)),Vector3.UP*.5,Color(.80,.88,.90,.4),.9,.18,.5,1.)
  if sinking>SINKING: v.remove(g)
  return
 v.velocity=v.velocity.lerp(Vector3(0.,v.velocity.y,0.),1.-exp(-dt*1.4))
 v.lean=v.lean.lerp(Vector2.ZERO,1.-exp(-dt*3.))
 planing=lerpf(planing,0.,1.-exp(-dt*3.))
 settle(v,g,dt)

# ---- Wake and sound ----

func wake(v,g,along:float,dt:float):
 if not v.active: return
 var fast=absf(along)
 var f:Vector3=v.facing()
 var side=f.cross(Vector3.UP)
 var size:float=v.shape.get("half",HALF).x/HALF.x
 ripple-=dt*maxf(1.,fast)
 if ripple<=0. and v.grounded and fast>1.5:
  ripple=1.3
  g.atmosphere.waves.splash(v.base-f*2.3*size,lerpf(.05,.17,clampf(fast/20.,0.,1.)))
  for x in [-1.,1.]: g.atmosphere.waves.splash(v.base+f*.9*size+side*x*1.15*size,lerpf(.03,.11,clampf(fast/20.,0.,1.)))
 spray-=dt
 if spray<=0. and v.grounded and fast>3.:
  spray=lerpf(.10,.040,clampf(fast/22.,0.,1.))
  var force=clampf(fast/22.,0.,1.)
  # Sheets of water leave both sides of the hull, and the motors churn up a tail.
  var from:Vector3=v.base+f*lerpf(1.5,-.2,planing)*size
  for x in [-1.,1.]: g.weapons.puff(from+side*x*.95*size+Vector3.UP*.08,side*x*randf_range(1.6,3.6)*(.5+force)+v.velocity*.38+Vector3.UP*randf_range(.7,2.)*(.4+force),Color(.86,.93,.95,.42),.50,.13,.55,6.5)
  # The jet throws a tall plume behind the ski.
  if v.ridden() and fast>9.: g.weapons.puff(v.base-f*1.6+Vector3.UP*.1,v.velocity*.55+Vector3.UP*randf_range(3.,5.2)*force+side*randf_range(-.6,.6),Color(.90,.95,.97,.44),.62,.10,.75,7.)
  g.weapons.puff(v.base-f*2.9*size+side*randf_range(-.5,.5)*size+Vector3.UP*.06,-f*randf_range(1.,3.)+v.velocity*.25+Vector3.UP*randf_range(.8,2.4)*(.4+force*.9),Color(.88,.94,.96,.46),.60,.17,.85,5.)
 var share=clampf(fast/v.spec.rough,0.,1.1)
 var want=lerpf(.16,1.,share)
 if absf(v.gas)>.1: want=maxf(want,.42+.5*share)
 if not v.grounded: want=1.15
 v.revs=lerpf(v.revs,want,1.-exp(-dt*4.))

# Runs every drawn frame, for the foam trail, the buoys and the sound.
func view(v,g,dt:float):
 var here:bool=v.placed and v.water()
 crew.visible=v.placed and v.active and v.shape.has("helm") and not (g.camera_mode==g.CameraMode.NOSE and not g.garage.opened)
 for id in buoys:
  var buoy:MeshInstance3D=buoys[id]
  buoy.visible=g.sortie_complete and g.world_zones.pad_unlocked(id,g.stage)
  if not buoy.visible: continue
  var turn:float=DOCKS[id][2]
  var p=dock(id)+Vector3(4.6,0.,-1.5).rotated(Vector3.UP,turn)
  if p.distance_squared_to(g.cam.position)>180000.: continue
  p.y=Swell.height(g,p)
  buoy.position=p
  buoy.rotation=Vector3(sin(g.atmosphere.elapsed*1.3+id)*.07,0.,cos(g.atmosphere.elapsed*1.1+id)*.07)
 var live:bool=here and not v.wrecked
 var fast:float=v.velocity.length() if live else 0.
 wash.volume_db=(g.engine_db-9.+minf(13.,fast*.62)) if live and v.active and fast>1. and g.state=="" else -80.
 wash.pitch_scale=clampf(.72+fast*.018,.5,1.4)
 if live and v.active and not wash.playing: wash.play()
 elif wash.playing and not (live and v.active): wash.stop()
 foam(v,g,live,dt)

# A chain of points behind the stern: place, metres astern and strength.
func foam(v,g,live:bool,dt:float):
 var strongest=0.
 if live:
  var pose:Transform3D=v.get_global_transform_interpolated() if g.is_physics_processing() else v.global_transform
  var ahead=-pose.basis.z.slide(Vector3.UP).normalized()
  var tail=pose.origin-ahead*1.6
  var spot=Vector2(tail.x,tail.z)
  var far=spot.distance_to(Vector2(trail[0].x,trail[0].y))
  if far>30.: trail.fill(Vector4(spot.x,spot.y,0.,0.))
  elif far>.0:
   run+=far
   for i in TRAIL: trail[i].z+=far
  if run>SPACING:
   run=0.
   for i in range(TRAIL-1,0,-1): trail[i]=trail[i-1]
  var force=smoothstep(1.2,11.,v.velocity.slide(Vector3.UP).length())*(1. if v.grounded else .35)
  trail[0]=Vector4(spot.x,spot.y,0.,force)
 for i in TRAIL:
  if i>0 or not live: trail[i].w=maxf(0.,trail[i].w-dt*.13)
  strongest=maxf(strongest,trail[i].w)
 g.sea_material.set_shader_parameter("hull_wake",trail)
 g.sea_material.set_shader_parameter("hull_wake_on",strongest)

# ---- Display ----

# The way to a mooring, when one is near.
func draw(v,g):
 var id=nearest(g,v.base)
 if id<0: return
 var far:float=g.walker.flat(dock(id),v.base)
 if far<AROUND or far>260.: return
 var p:Vector2=g.guide_position(dock(id)+Vector3.UP*2.2,Rect2(55.,154.,g.hud.size.x-110.,g.hud.size.y-224.))
 # Markers for things behind sit along the bottom edge. This one gets a row of its own.
 if p.y>g.hud.size.y-122.: p.y=g.hud.size.y-122.
 mark(g,p,1.,g.atlas.FREED)
 g.label(p+Vector2(0.,31.),"DOCK  "+g.distance_text(far),14,g.atlas.FREED,true)

# An anchor in a circle.
static func mark(g,p:Vector2,s:float,hue:Color):
 g.hud.draw_circle(p,13.*s,Color("081e27"))
 g.hud.draw_arc(p,12.*s,0.,TAU,24,hue,1.6*s,true)
 g.hud.draw_arc(p+Vector2(0.,-5.6)*s,1.9*s,0.,TAU,10,hue,1.5*s,true)
 g.hud.draw_line(p+Vector2(0.,-3.6)*s,p+Vector2(0.,7.)*s,hue,1.9*s,true)
 g.hud.draw_line(p+Vector2(-3.4,-1.4)*s,p+Vector2(3.4,-1.4)*s,hue,1.7*s,true)
 g.hud.draw_arc(p+Vector2(0.,1.2)*s,5.8*s,PI*.06,PI*.94,14,hue,1.9*s,true)

# The boat seen from above.
static func emblem(g,p:Vector2,s:float):
 g.hud.draw_circle(p,13.*s,Color("081e27"))
 g.hud.draw_arc(p,12.*s,0.,TAU,24,g.GOLD,1.6*s,true)
 g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(0.,-8.)*s,p+Vector2(3.8,-2.5)*s,p+Vector2(3.6,6.5)*s,p+Vector2(-3.6,6.5)*s,p+Vector2(-3.8,-2.5)*s]),g.GOLD)
 g.hud.draw_rect(Rect2(p+Vector2(-1.5,-1.)*s,Vector2(3.,3.)*s),Color("081e27"))
