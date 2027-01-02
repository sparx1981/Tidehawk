extends "res://ops/op.gd"
# A wildfire closes in on three of ours. Land inside the ring, take them aboard and get clear.
const FIRST=33.
const LAST=8.5
const LASTS=150.           # Seconds until the ring is as small as it gets.
const AWAY=140.
const FLAMES=17
const TONGUES=96           # Flame cards in the ring, and clouds of smoke above them.
const CLOUDS=26
const SEEN=700.
var burning=[]
var beat=0.
var smoke=0.
var wall:MultiMeshInstance3D  # Flames and smoke, one draw for all of them.
var land:Callable
var turn_of=0
var power=0.

func furnish(g):
 radius=46.
 reach=240.
 bare(g,[[0.,0.],[4.,0.],[-4.,0.],[0.,4.],[0.,-4.]],6.)
 var wreck=put(g,"wreck_scout",-6.5,-5.,.8)
 wreck.visibility_range_end=600.
 put(g,"crates",5.4,-3.4,.6)

func prepare(g):
 land=g.height
 burning.clear()
 burning.resize(FLAMES)
 for i in 3: guest(g,["ranger","mate","mate"][i],i%2,spot(g,-1.4+i*1.5,-2.2+.6*(i%2)),["wave","kneel","kneel"][i])

func arrive(g): tell(g,"fire_in",o.name)

func wide() -> float: return lerpf(FIRST,LAST,clampf(clock/LASTS,0.,1.))

func all_in() -> bool: return aboard()==guests.size()

# A tall column of smoke shows the way from far off.
func idle(g,dt:float):
 blazing(dt,0. if done(g) else 1. if not all_in() or clock<LASTS+14. else 0.)
 if done(g) or gap>1500.: return
 smoke-=dt
 if smoke>0.: return
 smoke=.55 if gap>300. else .8
 g.weapons.puff(center+Vector3(randf_range(-16.,16.),9.,randf_range(-16.,16.)),Vector3(3.2,7.5,-1.8),Color(.13,.115,.10,.50),randf_range(8.,11.),6.,5.)

func run(g,dt:float):
 clock+=dt
 if not all_in():
  flames(g,dt)
  for who in guests: if fetch(g,who,dt,15.): pass
  if all_in():
   tell(g,"fire_up")
   g.hostiles.say("EVERYONE IS ABOARD   /   GET CLEAR OF THE FIRE",5.)
  elif clock>LASTS+14.: fail(g,"THEY RAN FOR IT THROUGH THE SMOKE","fire_lost")
  elif clock>LASTS*.6: once(g,"fire_close")
  return
 # It keeps burning below for a while.
 if clock<LASTS+14.: flames(g,dt)
 if gap>AWAY: finish(g,"ALL THREE ARE SAFE")

# The wall of fire. A few cards move each frame, so the ring closes without a jump.
func blazing(dt:float,goal:float):
 if gap>SEEN or goal==0. and power<=.01:
  if wall: wall.hide()
  return
 if wall==null: raise()
 wall.show()
 power=move_toward(power,goal,dt*.35)
 for n in 9:
  turn_of=(turn_of+1)%(TONGUES+CLOUDS)
  place_card(turn_of)

func raise():
 wall=MultiMeshInstance3D.new()
 var many=MultiMesh.new()
 many.transform_format=MultiMesh.TRANSFORM_3D
 many.use_custom_data=true
 many.mesh=QuadMesh.new()
 many.instance_count=TONGUES+CLOUDS
 wall.multimesh=many
 var coat=ShaderMaterial.new()
 coat.shader=preload("res://wildfire.gdshader")
 coat.set_shader_parameter("wear",preload("res://wear.png"))
 wall.material_override=coat
 wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 wall.custom_aabb=AABB(center-Vector3(60.,10.,60.),Vector3(120.,60.,120.))
 wall.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 root.add_child(wall)
 wall.global_transform=Transform3D.IDENTITY
 power=1.
 for i in TONGUES+CLOUDS: place_card(i)

func place_card(i:int):
 var it=card(i)
 wall.multimesh.set_instance_transform(i,it[0])
 wall.multimesh.set_instance_custom_data(i,it[1])

# Where a card stands and how it burns: its place, and seed, strength, smoke or flame, lean.
func card(i:int) -> Array:
 # Fixed odds for each card, so that it keeps its place in the ring.
 var a=fposmod(i*.6180339,1.)
 var b=fposmod(i*.7548777,1.)
 var c=fposmod(i*.5698403,1.)
 var cloud=i>=TONGUES
 var far=wide()*(lerpf(.97,1.42,b*b) if not cloud else lerpf(1.05,1.45,b))
 var q=Vector2.from_angle(a*TAU)*far
 var p=Vector3(center.x+q.x,0.,center.z+q.y)
 p.y=land.call(p.x,p.z)-.25
 var size=Vector2(lerpf(4.2,8.,c),lerpf(3.4,8.6,b*c+.25*c)) if not cloud else Vector2(lerpf(9.,15.,c),lerpf(16.,27.,b))
 if cloud: p.y+=1.6
 # Nothing burns on water.
 var live=power if p.y>.6 else 0.
 return [Transform3D(Basis.from_scale(Vector3(size.x,size.y*(1. if cloud else .35+.65*live),1.)),p),
  Color(c,live*(.58 if cloud else 1.),1. if cloud else 0.,.55 if cloud else .10)]

# Each place in the ring burns again a little closer to the middle.
func flames(g,dt:float):
 beat-=dt
 if beat>0. or gap>210.: return
 beat=.2
 for n in 4:
  var i=randi()%FLAMES
  if burning[i]!=null and burning[i] in g.blaze.fires and burning[i].age<burning[i].life*.55: continue
  var a=TAU*(i+randf()*.5)/FLAMES
  var r=wide()*randf_range(.94,1.16)
  var p=spot(g,sin(a)*r,cos(a)*r)
  if p.y<.8: continue
  burning[i]=g.blaze.kindle(g,p,randf_range(1.5,2.2),randf_range(6.,9.),g.blaze.LASTING)
  if burning[i]==null: return
  g.meadow.char_ground(p,4.2)
  g.forest.shade_dirty=true

func rest(g):
 if not done(g) and all_in() and guests.size()>0:
  finish(g,"ALL THREE ARE SAFE")
  if done(g): return
 super(g)

func calm(_g) -> bool: return true

func after(g): for who in guests: who.node.hide()

func bars(g) -> Array: return [] if all_in() or site(g)==null else [["FIRE CLOSING IN",clampf(clock/LASTS,0.,1.),Color("ff8a3c")]]

func dots(g) -> Array: return guests.filter(func(who): return not who.aboard and apart(who.node.position,g.player.position)>6.).map(func(who): return [who.node.position+Vector3.UP*2.1,FRIEND])

func orders(_g) -> String: return "FLY CLEAR OF THE FIRE" if all_in() else "LAND INSIDE THE RING   %d / %d ABOARD"%[aboard(),guests.size()]
func brief() -> String: return "Three of our soldiers are trapped by fire. Land close to them and fly them out."
