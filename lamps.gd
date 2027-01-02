extends Node3D

# Lights that matter after dark. A few shared lamps move to the closest pads and
# enemy posts, and garrisons sweep the ground with searchlights. A searchlight that
# finds the aircraft raises the alarm at any distance guards would miss it.
const POOL=5
const BEAMS=3
const REACH=32.             # Metres a searchlight carries.
const WIDE=.15              # Half angle in radians that counts as lit.
const CEILING=17.           # Above this a searchlight passes underneath.
const CARRIERS=["tower","checkpoint","bunker","flak","radar","deckgun"]
const GLOWS=["tower","checkpoint","depot","hangar","bunker","radar","mast","flak"]
const AMBER=Color("ffc27a")
const PAD=Color("bfe6ff")
const FLOOD=Color("ffdcae")

class Beam:
 var unit
 var site
 var light:=SpotLight3D.new()
 var cone:=MeshInstance3D.new()
 var yaw=0.
 var rise=-.2
 var phase=0.

var pool=[]
var beams=[]
var clock=0.
var due=0.
var told=false              # The night hint shows once a session.

func _ready():
 for i in POOL:
  var lamp=OmniLight3D.new()
  lamp.omni_range=10.
  lamp.omni_attenuation=1.2
  lamp.light_energy=0.
  lamp.light_specular=.3
  lamp.visible=false
  lamp.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
  add_child(lamp)
  pool.append({"light":lamp,"want":null,"glow":0.,"power":1.})
 var cone=CylinderMesh.new()
 cone.top_radius=.10
 cone.bottom_radius=REACH*.8*tan(WIDE)
 cone.height=REACH*.8
 cone.radial_segments=20
 cone.rings=1
 cone.cap_top=false
 cone.cap_bottom=false
 for i in BEAMS:
  var beam=Beam.new()
  beam.light.spot_range=REACH
  beam.light.spot_angle=rad_to_deg(WIDE)*1.15
  beam.light.spot_attenuation=.7
  beam.light.spot_angle_attenuation=.5
  beam.light.light_color=Color("e6f2ff")
  beam.cone.mesh=cone
  beam.cone.material_override=ShaderMaterial.new()
  beam.cone.material_override.shader=preload("res://beam.gdshader")
  beam.cone.material_override.render_priority=4
  beam.cone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  beam.cone.layers=2
  beam.cone.rotation.x=PI*.5
  beam.cone.position.z=-cone.height*.5
  beam.light.add_child(beam.cone)
  beam.light.visible=false
  beam.light.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
  add_child(beam.light)
  beams.append(beam)

func reset():
 for beam in beams:
  beam.unit=null
  beam.site=null
  beam.light.visible=false

func advance(g,dt:float):
 clock+=dt
 var dark:float=g.sky.lamps
 if dark>.6 and not told and g.sortie_complete and g.hostiles.clock>=g.hostiles.notice_until:
  told=true
  g.hostiles.say("NIGHT   /   GUARDS SEE LESS FAR. AVOID SEARCHLIGHTS",4.)
 due-=dt
 if due<=0.:
  due=.4
  place(g,dark)
  post(g,dark)
 for lamp in pool:
  lamp.glow=move_toward(lamp.glow,dark if lamp.want!=null else 0.,dt*2.5)
  lamp.light.light_energy=lamp.glow*3.4*lamp.power
  lamp.light.visible=lamp.glow>.02
 for beam in beams: sweep(g,beam,dark,dt)

# Each lamp keeps its place while it is still among the closest.
func place(g,dark:float):
 var spots=[]
 var here:Vector3=g.player.position
 if dark>.05:
  for rank in g.world_zones.decks():
   var p:Vector3=g.world_zones.pad_point(rank)
   if here.distance_squared_to(p)<90.*90. and g.world_zones.pad_unlocked(rank,g.stage): spots.append([p+Vector3.UP*3.4,PAD])
  for site in g.hostiles.sites.values():
   for u in site.units:
    if u.hp>0 and u.kind in GLOWS: spots.append([u.node.position+Vector3.UP*(u.aim+2.2),AMBER])
  for p in g.missions.glows(g)+g.operations.glows(g)+g.hamlets.glows(g): spots.append([p,FLOOD,19.,3.])
 spots.sort_custom(func(a,b): return here.distance_squared_to(a[0])<here.distance_squared_to(b[0]))
 spots.resize(mini(POOL,spots.size()))
 for lamp in pool:
  var kept=false
  for spot in spots:
   if lamp.want!=null and lamp.want.distance_squared_to(spot[0])<.5:
    spots.erase(spot)
    kept=true
    break
  if not kept: lamp.want=null
 for lamp in pool:
  if lamp.want!=null or lamp.glow>.05 or spots.is_empty(): continue
  var spot=spots.pop_front()
  lamp.want=spot[0]
  lamp.light.position=spot[0]
  lamp.light.light_color=spot[1]
  lamp.light.omni_range=spot[2] if spot.size()>2 else 10.
  lamp.power=spot[3] if spot.size()>3 else 1.

# The closest working posts carry searchlights, two at most in each garrison.
func post(g,dark:float):
 var posts=[]
 if dark>=.3:
  for site in g.hostiles.sites.values():
   if site.rank>=g.hostiles.Raids.KEY or not g.hostiles.contested(site.rank,g): continue
   var ready=site.units.filter(func(u): return u.hp>0 and u.stall<=0. and u.kind in CARRIERS)
   ready.sort_custom(func(a,b): return CARRIERS.find(a.kind)<CARRIERS.find(b.kind))
   for u in ready.slice(0,2): posts.append([u,site,g.player.position.distance_squared_to(u.node.position)])
  posts.sort_custom(func(a,b): return a[2]<b[2])
  posts.resize(mini(BEAMS,posts.size()))
 for beam in beams:
  var kept=posts.filter(func(p): return p[0]==beam.unit)
  if kept.is_empty(): beam.unit=null
  else: posts.erase(kept[0])
 for beam in beams:
  if beam.unit!=null or posts.is_empty(): continue
  var next=posts.pop_front()
  beam.unit=next[0]
  beam.site=next[1]
  beam.phase=beam.unit.phase
  beam.yaw=atan2(beam.site.center.x-beam.unit.node.position.x,beam.site.center.z-beam.unit.node.position.z)

func sweep(g,beam:Beam,dark:float,dt:float):
 beam.light.visible=beam.unit!=null and is_instance_valid(beam.unit.node) and beam.unit.hp>0
 if not beam.light.visible: return
 var from:Vector3=beam.unit.node.position+Vector3.UP*(beam.unit.aim+.9)
 var gap:Vector3=g.player.position-from
 var away=Vector2(gap.x,gap.z).length()
 var bearing=atan2(-gap.x,-gap.z)
 var held:bool=g.hostiles.contested(beam.site.rank,g)
 if beam.site.alert and away<REACH and g.hostiles.in_view(g,beam.unit):
  beam.yaw=rotate_toward(beam.yaw,bearing,dt*1.5)
  beam.rise=lerpf(beam.rise,atan2(gap.y,away),1.-exp(-dt*3.))
 else:
  var out=beam.unit.node.position-beam.site.center
  beam.yaw=rotate_toward(beam.yaw,atan2(-out.x,-out.z)+sin(clock*.36+beam.phase)*1.5,dt*.75)
  beam.rise=lerpf(beam.rise,-atan2(from.y-beam.unit.node.position.y-.4,15.),1.-exp(-dt*2.))
 beam.light.position=from
 beam.light.rotation=Vector3(beam.rise,beam.yaw,0.)
 beam.light.light_energy=26.*dark
 beam.cone.material_override.set_shader_parameter("power",dark)
 if held and not beam.site.alert and g.trial.index==0 and finds(beam,gap) and g.hostiles.in_view(g,beam.unit):
  g.hostiles.sound_alarm(g,beam.site)

static func finds(beam:Beam,gap:Vector3) -> bool:
 var away=Vector2(gap.x,gap.z).length()
 return away<REACH and gap.y<CEILING and absf(angle_difference(beam.yaw,atan2(-gap.x,-gap.z)))<WIDE
