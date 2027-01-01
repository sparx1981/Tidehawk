extends RefCounted

# The player's helicopters: their models, paint and moving parts. armory.gd
# holds how each one flies. flight.gd builds the light scout part by part. The
# others are welded into a few meshes, built when first shown.
const Armory=preload("res://armory.gd")
const Kit=preload("res://hostile_kit.gd")
const Scenery=preload("res://scenery.gd")
const STEEL="222728"
const BLACK="101413"
const WORN="4b4f4d"
const MAIN=24.              # Rotor speeds, in radians a second.
const FAN=32.
const DOOR=1.75             # How far the weapon bays swing open.

class Body:
 var root:Node3D
 var hull:ShaderMaterial    # Fuselage.
 var metal:Material         # Scanned metal for wings and fins in factory paint.
 var panels:ShaderMaterial  # The same parts under a paint job.
 var trim:Array[MeshInstance3D]=[]
 var rotor:Node3D
 var tail:Node3D
 var doors:Array[Node3D]=[]
 var gunners:Array[Node3D]=[] # Each turns with a gun, whose barrels are its first child.
 var riders:Array[Node3D]=[]  # Passengers on the bench, shown when they are aboard.
 var finish=0               # Pattern without paint. 0 is scanned green metal.
 var gun=Vector3(0.,-.61,-2.84)
 var pod=Vector3(1.86,-.31,-.95)
 var nose=Vector3(0.,.22,-2.64)
 var mouth=Vector4(-2.5,-.36,1.3,1.)

var bodies={}
var flown=""
var coat=""
var bay=0.

func current() -> Body: return bodies[flown]

# The scout arrives as loose parts under one node.
func adopt(g,root:Node3D,hull:ShaderMaterial,metal:Material,rotor:Node3D,tail:Node3D):
 var b=Body.new()
 b.root=root
 b.hull=hull
 b.metal=metal
 b.panels=g.shader(preload("res://panel.gdshader"))
 b.rotor=rotor
 b.tail=tail
 for part in root.get_children():
  if part is MeshInstance3D and part.material_override==metal: b.trim.append(part)
 bodies["scout"]=b
 flown="scout"

func display(g,id:String,paint:String):
 if not bodies.has(id): bodies[id]=build(g,id)
 if id!=flown:
  bodies[flown].root.hide()
  flown=id
  coat="-"
  bay=0.
 var b:Body=bodies[id]
 b.root.show()
 g.rotor=b.rotor
 g.tail=b.tail
 g.weapons.gun=b.gun
 g.weapons.pod=b.pod
 if paint==coat: return
 coat=paint
 var pattern:int=Armory.ITEMS[paint].value[0] if paint!="" else b.finish
 for skin in [b.hull,b.panels]: skin.set_shader_parameter("livery",pattern)
 for part in b.trim: part.material_override=b.panels if pattern>0 else b.metal

# Rotors turn, and the stealth helicopter opens its bays to fire.
func animate(g,dt:float):
 var b=current()
 b.rotor.rotation.y+=dt*MAIN*g.impacts.spin
 b.tail.rotation.x+=dt*FAN*g.impacts.spin
 if not b.riders.is_empty():
  var full:int=g.missions.carried() if g.missions else 0
  for i in b.riders.size(): b.riders[i].visible=i<full
 if b.doors.is_empty(): return
 var want=1. if g.reload_time>.12 or g.rocket_buffer>0. else 0.
 bay=move_toward(bay,want,dt*(9. if want>0. else 2.6))
 for i in 2: b.doors[i].rotation.z=[-1.,1.][i]*DOOR*smoothstep(0.,1.,bay)

# ---- Models ----

func build(g,id:String) -> Body:
 var b=Body.new()
 b.root=Node3D.new()
 g.craft.add_child(b.root)
 b.hull=g.shader(preload("res://hull.gdshader"))
 Scenery.maps(b.hull,"skin","green_metal_rust")
 b.metal=bodies["scout"].metal
 b.panels=g.shader(preload("res://panel.gdshader"))
 b.rotor=Node3D.new()
 b.root.add_child(b.rotor)
 b.tail=Node3D.new()
 b.root.add_child(b.tail)
 var skin=Kit.Forge.new()   # Painted panels.
 var gear=Kit.Forge.new()   # Bare metal, rubber and lamps.
 call(id,g,b,skin,gear)
 b.trim.append(add(b.root,skin,b.metal))
 var fittings=add(b.root,gear,g.hostiles.kit.paint)
 if id=="transport": g.hostiles.kit.settle(fittings,4,.08,.14)
 b.hull.set_shader_parameter("mouth",b.mouth)
 return b

func add(parent:Node3D,f,material:Material) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=f.commit()
 node.material_override=material
 parent.add_child(node)
 return node

# Blades blur into the disk. The hub and blade roots stay solid.
func hub(b:Body,blades:int,y:float,arm:float,material:Material):
 b.rotor.position.y=y
 var f=Kit.Forge.new()
 f.tint("797974").tube(Vector3.ZERO,.22,.22,.16,Vector3.ZERO,12)
 for i in blades:
  var a=TAU*i/blades
  f.box(Vector3(cos(a),0.,sin(a))*arm*.62,Vector3(arm,.10,.13),Vector3(0.,-a,0.))
 add(b.rotor,f,material)

func heavy(g,b:Body,skin,gear):
 var glass=g.surfaces["183544false"]
 b.gun=Vector3(0.,-.93,-3.25)
 b.pod=Vector3(1.55,-.46,-1.)
 b.nose=Vector3(0.,.20,-3.5)
 b.mouth=Vector4(-3.08,-.40,1.5,1.)
 Scenery.loft(b.root,[
  [-3.14,.02,.02,-.34],[-3.05,.28,.19,-.33],[-2.72,.43,.33,-.30],
  [-2.15,.54,.46,-.24],[-1.45,.64,.60,-.15],[-.6,.74,.74,-.07],
  [.5,.77,.80,-.01],[1.35,.64,.66,.06],[2.05,.42,.45,.15],
  [2.6,.31,.32,.21],[5.0,.17,.21,.42],[5.55,.05,.1,.46]],b.hull)
 # Gunner in front, pilot behind and above.
 Scenery.loft(b.root,[[-2.62,.16,.05,.02],[-2.32,.40,.25,.13],[-1.8,.49,.41,.24],[-1.36,.46,.38,.28],[-1.16,.25,.2,.26]],glass)
 Scenery.loft(b.root,[[-1.34,.25,.12,.56],[-1.1,.46,.34,.56],[-.55,.51,.44,.58],[-.1,.45,.35,.56],[.1,.2,.14,.5]],glass)
 for side in [-1.,1.]:
  var pod=Scenery.loft(b.root,[[-.52,.20,.18,0.],[-.42,.30,.29,0.],[.2,.35,.34,0.],[1.0,.33,.32,0.],[1.55,.22,.22,0.]],b.hull)
  pod.position=Vector3(side*.86,.60,.35)
  gear.tint(BLACK).tube(Vector3(side*.86,.60,-.19),.17,.17,.05,Vector3(PI*.5,0.,0.),14)
  gear.tint(WORN).tube(Vector3(side*.90,.63,2.02),.17,.22,.46,Vector3(-PI*.5,0.,side*.16),12)
  gear.tint(BLACK).tube(Vector3(side*.90,.63,2.26),.14,.14,.02,Vector3(PI*.5,0.,0.),12)
  # Avionics bays along the cheeks.
  skin.box(Vector3(side*.78,-.34,-.62),Vector3(.36,.46,2.1),Vector3.ZERO,Vector2(.58,.92))
  skin.box(Vector3(side*1.62,-.04,.08),Vector3(1.9,.15,.92),Vector3(0.,0.,side*-.05),Vector2(1.,.72))
  skin.box(Vector3(side*2.58,-.09,.08),Vector3(.09,.26,1.12))
  # Rocket pod inboard, four guided missiles outboard.
  gear.tint(WORN).box(Vector3(side*1.55,-.20,.04),Vector3(.10,.24,.72)).box(Vector3(side*2.22,-.20,.04),Vector3(.10,.24,.72))
  gear.tint("3d4238").tube(Vector3(side*1.55,-.46,.02),.27,.27,1.62,Vector3(PI*.5,0.,0.),16)
  gear.tint("565b4c").tube(Vector3(side*1.55,-.46,-.84),.22,.27,.12,Vector3(PI*.5,0.,0.),16)
  gear.tint(BLACK)
  for j in 7:
   var hole=Vector3.ZERO if j==6 else Vector3(cos(TAU*j/6.),sin(TAU*j/6.),0.)*.145
   gear.tube(Vector3(side*1.55,-.46,-.905)+hole,.05,.05,.02,Vector3(PI*.5,0.,0.),8)
  gear.tint(STEEL).box(Vector3(side*2.22,-.42,.04),Vector3(.09,.30,1.0)).box(Vector3(side*2.22,-.44,.04),Vector3(.34,.06,1.0))
  for x in [-.15,.15]:
   for y in [-.31,-.57]:
    var p=Vector3(side*2.22+x,y,-.06)
    gear.tint("5d6250").tube(p,.082,.082,1.28,Vector3(PI*.5,0.,0.),10)
    gear.tint("b9b49a").tube(p-Vector3(0.,0.,.70),.082,.03,.14,Vector3(-PI*.5,0.,0.),10)
    gear.tint("30352c").box(p+Vector3(0.,0.,.46),Vector3(.27,.018,.16)).box(p+Vector3(0.,0.,.46),Vector3(.018,.27,.16))
  # Fixed wheels on trailing struts.
  gear.tint(STEEL).box(Vector3(side*.76,-.82,-.95),Vector3(.12,.62,.13),Vector3(-.5,0.,side*.28))
  gear.tint(BLACK).tube(Vector3(side*.90,-1.10,-.78),.30,.30,.20,Vector3(0.,0.,PI*.5),14)
  gear.tint(WORN).tube(Vector3(side*.90,-1.10,-.78),.14,.14,.215,Vector3(0.,0.,PI*.5),10)
  for j in 5: gear.tint(BLACK).box(Vector3(side*.34,1.135,.30+j*.14),Vector3(.30,.03,.07))
  gear.tint("ff3018" if side<0. else "31ffb6",true).box(Vector3(side*2.63,-.02,-.20),Vector3(.07,.10,.16))
 # Transmission housing, fins and tailplane.
 skin.box(Vector3(0.,.88,.62),Vector3(1.10,.50,2.5),Vector3.ZERO,Vector2(.52,.66))
 skin.box(Vector3(0.,.72,1.95),Vector3(.52,.34,1.1),Vector3(.18,0.,0.),Vector2(.5,.9))
 skin.box(Vector3(0.,1.06,5.42),Vector3(.18,1.86,.78),Vector3(.42,0.,0.),Vector2(.8,.72))
 skin.box(Vector3(0.,.08,5.22),Vector3(.13,.62,.62),Vector3(-.3,0.,0.),Vector2(1.,1.3))
 skin.box(Vector3(0.,.24,5.30),Vector3(2.7,.10,.58),Vector3.ZERO,Vector2(.97,.7))
 for side in [-1.,1.]: skin.box(Vector3(side*1.34,.30,5.33),Vector3(.07,.42,.56))
 # Sensor turret on the nose and the chain gun under it.
 gear.tint(STEEL).tube(Vector3(0.,-.33,-3.20),.24,.24,.44,Vector3(0.,0.,PI*.5),14)
 gear.tint(Kit.GLASS).box(Vector3(.11,-.33,-3.43),Vector3(.15,.20,.05)).box(Vector3(-.11,-.33,-3.43),Vector3(.13,.13,.05))
 gear.tint(STEEL).tube(Vector3(0.,-.74,-2.12),.27,.20,.26,Vector3.ZERO,12).box(Vector3(0.,-.90,-2.10),Vector3(.24,.20,.72))
 gear.tint(BLACK).tube(Vector3(0.,-.93,-2.80),.055,.048,.95,Vector3(-PI*.5,0.,0.),10).tube(Vector3(0.,-.93,-3.22),.075,.075,.13,Vector3(PI*.5,0.,0.),10)
 gear.tint(STEEL).box(Vector3(0.,-.18,4.72),Vector3(.09,.62,.10),Vector3(.35,0.,0.))
 gear.tint(BLACK).tube(Vector3(0.,-.46,4.84),.17,.17,.12,Vector3(0.,0.,PI*.5),12)
 gear.tint("ff2816",true).box(Vector3(0.,1.98,5.86),Vector3(.12,.13,.18))
 # Mast, and the radar dome that stands over the rotor.
 gear.tint(STEEL).tube(Vector3(0.,1.24,0.),.14,.11,.60,Vector3.ZERO,12).tube(Vector3(0.,1.62,0.),.075,.075,.40,Vector3.ZERO,10)
 gear.tint("6a6e63").tube(Vector3(0.,1.76,0.),.16,.40,.12,Vector3.ZERO,18).tube(Vector3(0.,1.92,0.),.46,.46,.20,Vector3.ZERO,18).tube(Vector3(0.,2.07,0.),.46,.22,.10,Vector3.ZERO,18)
 # Cockpit frames.
 gear.tint(STEEL).box(Vector3(0.,.53,-2.12),Vector3(.05,.05,.95),Vector3(-.42,0.,0.)).box(Vector3(0.,.98,-.62),Vector3(.05,.05,.90))
 for side in [-1.,1.]:
  gear.box(Vector3(side*.47,.30,-1.60),Vector3(.045,.62,.05),Vector3(0.,0.,side*.30)).box(Vector3(side*.48,.66,-.55),Vector3(.045,.60,.05),Vector3(0.,0.,side*.32))
 g.add_rotor_disk(b.rotor,9.4,MAIN,.105)
 hub(b,4,1.47,.62,g.hostiles.kit.paint)
 b.tail.position=Vector3(.24,1.52,5.60)
 g.add_rotor_disk(b.tail,1.74,FAN,.15,true)
 var boss=Kit.Forge.new()
 boss.tint(STEEL).tube(Vector3(-.05,0.,0.),.09,.07,.26,Vector3(0.,0.,PI*.5),10)
 add(b.tail,boss,g.hostiles.kit.paint)

# A long cabin, open on both sides, with a gunner in each doorway and a bench along the back.
func transport(g,b:Body,skin,gear):
 var glass=g.surfaces["183544false"]
 b.gun=Vector3(0.,-.66,-3.30)
 b.pod=Vector3(1.98,-.06,1.32)
 b.nose=Vector3(0.,.22,-3.50)
 b.mouth=Vector4(-3.10,-.40,1.5,1.)
 # Nose and cockpit, closed at the front of the cabin.
 Scenery.loft(b.root,[
  [-3.42,.02,.02,-.30],[-3.33,.28,.17,-.29],[-3.05,.52,.32,-.25],[-2.62,.74,.48,-.17],
  [-2.10,.90,.62,-.06],[-1.62,.98,.70,.02],[-1.28,1.,.725,.05],[-1.17,.99,.72,.05],[-1.16,.02,.02,.05]],b.hull)
 # Behind the cabin the body narrows into the tail boom.
 Scenery.loft(b.root,[
  [1.15,.02,.02,.05],[1.16,.99,.72,.05],[1.60,.95,.69,.07],[2.15,.80,.58,.14],[2.75,.56,.44,.23],
  [3.4,.36,.33,.31],[4.6,.25,.27,.40],[5.9,.17,.21,.48],[6.3,.05,.10,.52]],b.hull)
 # Windscreen in two panes, side windows and the chin windows by the pedals.
 Scenery.loft(b.root,[[-2.86,.34,.06,.08],[-2.62,.60,.22,.14],[-2.22,.80,.36,.22],[-1.78,.90,.44,.27],[-1.50,.92,.44,.29],[-1.38,.60,.34,.30]],glass)
 gear.cloth(STEEL).limb([Vector3(0.,.135,-2.84),Vector3(0.,.365,-2.62),Vector3(0.,.588,-2.22),Vector3(0.,.718,-1.78),Vector3(0.,.738,-1.48)],[.020,.022,.022,.022,.022],6)
 for side in [-1.,1.]:
  gear.cloth(STEEL).limb([Vector3(side*.655,.10,-2.50),Vector3(side*.66,.34,-2.34),Vector3(side*.60,.56,-2.06),Vector3(side*.52,.66,-1.80)],[.018,.020,.020,.018],6)
  gear.limb([Vector3(side*.905,.10,-1.80),Vector3(side*.895,.40,-1.79),Vector3(side*.68,.645,-1.78)],[.018,.020,.018],6)
  gear.tint(Kit.GLASS).ball(Vector3(side*.44,-.41,-2.66),Vector3(.20,.10,.24),Vector3(.3,side*.3,0.),10)
  # Cockpit door seam, handle and step.
  gear.tint(BLACK).box(Vector3(side*.99,-.24,-1.30),Vector3(.02,.66,.016)).box(Vector3(side*.965,-.24,-1.86),Vector3(.03,.62,.016),Vector3(0.,side*-.16,0.))
  gear.tint(WORN).box(Vector3(side*1.,-.14,-1.44),Vector3(.02,.03,.12)).box(Vector3(side*1.02,-.66,-1.50),Vector3(.12,.03,.24))
 # The cabin: floor, ceiling, corner posts and the bench with its webbing.
 for z in [-1.135,1.135]: gear.cloth("454b3f").box(Vector3(0.,.04,z),Vector3(1.86,1.27,.03),Vector3.ZERO,Vector2(.92,1.),.01)
 skin.box(Vector3(0.,-.645,0.),Vector3(1.94,.10,2.34))
 skin.box(Vector3(0.,.715,0.),Vector3(1.74,.13,2.34),Vector3.ZERO,Vector2(.80,1.))
 gear.cloth("3b3f38").box(Vector3(0.,-.588,0.),Vector3(1.84,.014,2.30),Vector3.ZERO,Vector2.ONE,.004)
 gear.tint(WORN)
 for x in [-.45,0.,.45]: gear.box(Vector3(x,-.578,0.),Vector3(.03,.012,2.24),Vector3.ZERO,Vector2.ONE,.003)
 for side in [-1.,1.]:
  for z in [-1.12,1.12]: gear.tint(STEEL).box(Vector3(side*.95,.03,z),Vector3(.07,1.28,.10))
  gear.tint(STEEL).box(Vector3(side*.955,.635,0.),Vector3(.05,.06,2.30))
  # The sliding door is parked behind its opening, on a rail.
  skin.box(Vector3(side*1.035,.05,1.86),Vector3(.055,1.20,1.30),Vector3(0.,side*.075,0.),Vector2(1.,.97))
  gear.tint(Kit.GLASS)
  for z in [1.56,2.10]: gear.box(Vector3(side*lerpf(1.085,1.045,(z-1.56)/.54),.24,z),Vector3(.018,.42,.40),Vector3(0.,side*.075,0.),Vector2.ONE,.05)
  gear.tint(WORN).box(Vector3(side*1.02,.69,1.35),Vector3(.03,.035,2.5),Vector3(0.,side*.03,0.)).box(Vector3(side*1.085,-.10,1.34),Vector3(.02,.04,.14))
 gear.cloth("5a5b46").box(Vector3(0.,-.235,.90),Vector3(1.60,.05,.40),Vector3.ZERO,Vector2.ONE,.02)
 for x in [-.58,0.,.58]:
  gear.cloth("5a5b46").box(Vector3(x,.05,1.10),Vector3(.44,.52,.03),Vector3(-.06,0.,0.),Vector2.ONE,.012)
  gear.cloth("8a3b2a").box(Vector3(x,.05,1.075),Vector3(.045,.52,.012),Vector3(-.06,0.,0.),Vector2.ONE,.004)
 gear.tint(WORN)
 for x in [-.78,-.27,.27,.78]: gear.tube(Vector3(x,-.42,.74),.014,.014,.34,Vector3.ZERO,6)
 # Engines on the roof, the gearbox fairing between them and the exhausts.
 skin.box(Vector3(0.,.93,.28),Vector3(.72,.40,2.3),Vector3.ZERO,Vector2(.62,.74))
 skin.box(Vector3(0.,.80,1.72),Vector3(.50,.34,1.3),Vector3(.20,0.,0.),Vector2(.5,.85))
 for side in [-1.,1.]:
  var pod=Scenery.loft(b.root,[[-.62,.17,.16,0.],[-.52,.26,.25,0.],[.05,.29,.28,0.],[.95,.28,.27,0.],[1.50,.19,.19,0.]],b.hull)
  pod.position=Vector3(side*.56,.94,.10)
  gear.tint(BLACK).tube(Vector3(side*.56,.94,-.535),.15,.15,.03,Vector3(PI*.5,0.,0.),16)
  gear.tint(WORN).tube(Vector3(side*.60,.95,1.72),.155,.19,.36,Vector3(-PI*.5,0.,side*.20),14)
  gear.tint(BLACK).tube(Vector3(side*.64,.95,1.905),.125,.125,.02,Vector3(PI*.5,0.,side*.20),14)
  for j in 4: gear.box(Vector3(side*.80,.98,.10+j*.15),Vector3(.03,.10,.07),Vector3(0.,0.,side*-.25))
  # Stub wings reach out from the roof behind the doorway, each with one light rocket pod.
  skin.box(Vector3(side*1.46,.52,1.32),Vector3(1.16,.10,.52),Vector3(0.,0.,side*-.30),Vector2(1.,.72))
  gear.tint(STEEL).limb([Vector3(side*.99,.02,1.32),Vector3(side*1.50,.47,1.32)],[.030,.030],6).box(Vector3(side*1.98,.22,1.32),Vector3(.09,.24,.44))
  gear.tint("3d4238").tube(Vector3(side*1.98,-.06,1.30),.235,.235,1.36,Vector3(PI*.5,0.,0.),16)
  gear.tint("565b4c").tube(Vector3(side*1.98,-.06,.58),.19,.235,.11,Vector3(PI*.5,0.,0.),16)
  gear.tint(BLACK)
  for j in 7:
   var hole=Vector3.ZERO if j==6 else Vector3(cos(TAU*j/6.),sin(TAU*j/6.),0.)*.125
   gear.tube(Vector3(side*1.98,-.06,.52)+hole,.043,.043,.02,Vector3(PI*.5,0.,0.),8)
  gear.tint("ff3018" if side<0. else "31ffb6",true).box(Vector3(side*2.06,.36,1.12),Vector3(.07,.06,.12))
  # Main wheels on long struts beside the cockpit doors.
  gear.tint(STEEL).limb([Vector3(side*.86,-.34,-1.22),Vector3(side*1.12,-.78,-1.02),Vector3(side*1.14,-.98,-.96)],[.055,.045,.040],8).limb([Vector3(side*.88,-.56,-.40),Vector3(side*1.10,-.90,-.90)],[.030,.030],6)
  gear.cloth(BLACK).tube(Vector3(side*1.22,-.98,-.94),.27,.27,.15,Vector3(0.,0.,PI*.5),18)
  gear.tint(WORN).tube(Vector3(side*1.22,-.98,-.94),.12,.12,.165,Vector3(0.,0.,PI*.5),12)
 # Tail wheel, canted fin with the rotor high on it, and the wide tailplane.
 gear.tint(STEEL).limb([Vector3(0.,.16,4.35),Vector3(0.,-.42,4.62),Vector3(0.,-.60,4.72)],[.050,.038,.032],8)
 gear.cloth(BLACK).tube(Vector3(0.,-.62,4.74),.17,.17,.11,Vector3(0.,0.,PI*.5),16)
 skin.box(Vector3(0.,1.10,6.12),Vector3(.18,1.72,.82),Vector3(.52,0.,0.),Vector2(.8,.68))
 skin.box(Vector3(0.,.44,5.98),Vector3(3.2,.10,.62),Vector3.ZERO,Vector2(.96,.74))
 gear.tint("ff2816",true).box(Vector3(0.,1.93,6.66),Vector3(.11,.12,.16))
 gear.tint(STEEL).box(Vector3(0.,.10,3.4),Vector3(.05,.16,.30),Vector3.ZERO,Vector2(.4,.6)).box(Vector3(0.,.72,3.0),Vector3(.04,.20,.24),Vector3.ZERO,Vector2(.4,.5))
 # Sensor ball and the nose gun under it.
 gear.tint(STEEL).ball(Vector3(0.,-.40,-3.30),Vector3.ONE*.20,Vector3.ZERO,14)
 gear.tint(Kit.GLASS).ball(Vector3(0.,-.39,-3.42),Vector3(.11,.10,.10),Vector3.ZERO,10)
 gear.tint(STEEL).tube(Vector3(0.,-.60,-2.52),.16,.12,.18,Vector3.ZERO,12).box(Vector3(0.,-.68,-2.56),Vector3(.18,.15,.46))
 miniguns(gear,Vector3(0.,-.66,-2.78),Vector3.FORWARD,.52)
 # Winch arm over the right doorway.
 gear.tint(STEEL).limb([Vector3(.80,.84,-.78),Vector3(1.10,.96,-.78),Vector3(1.28,.92,-.78)],[.045,.040,.034],8).tube(Vector3(1.28,.83,-.78),.055,.055,.14,Vector3.ZERO,10)
 gear.tint(STEEL).tube(Vector3(0.,1.24,0.),.15,.12,.44,Vector3.ZERO,12)
 for side in [-1.,1.]: doorway(g,b,side)
 for i in 3:
  var who=MeshInstance3D.new()
  who.mesh=seated(["castaway","stray","ranger"][i])
  who.material_override=g.hostiles.kit.paint
  who.position=Vector3([-.58,.58,0.][i],-.205,.96)
  who.hide()
  b.root.add_child(who)
  b.riders.append(who)
 g.add_rotor_disk(b.rotor,10.6,MAIN,.100)
 hub(b,4,1.50,.70,g.hostiles.kit.paint)
 b.tail.position=Vector3(.26,1.62,6.38)
 g.add_rotor_disk(b.tail,1.9,FAN,.14,true)
 var boss=Kit.Forge.new()
 boss.tint(STEEL).tube(Vector3(-.06,0.,0.),.09,.07,.28,Vector3(0.,0.,PI*.5),10)
 add(b.tail,boss,g.hostiles.kit.paint)

# Six barrels in a ring, along way from p.
func miniguns(f,p:Vector3,way:Vector3,long:float):
 var turn=Basis(Quaternion(Vector3.UP,way))
 f.tint(BLACK)
 for k in 6: f.tube(p+turn*Vector3(cos(TAU*k/6.)*.036,long*.5,sin(TAU*k/6.)*.036),.012,.011,long,turn.get_euler(),6)
 f.tint(STEEL)
 for far in [.10,.55,.96]: f.tube(p+way*long*far,.054,.054,.026,turn.get_euler(),12)
 f.tube(p-way*.10,.070,.060,.22,turn.get_euler(),12)

# One gunner and a six-barrelled gun on a post. The node turns, and its first child tips.
func doorway(g,b:Body,side:float):
 var node=Node3D.new()
 node.position=Vector3(side*.84,-.10,-.62)
 node.rotation.y=-side*PI*.5
 b.root.add_child(node)
 b.gunners.append(node)
 var gun=Kit.Forge.new()
 miniguns(gun,Vector3(0.,0.,-.16),Vector3.FORWARD,.58)
 gun.tint("49543a").box(Vector3(.15,-.05,.02),Vector3(.14,.20,.22))
 gun.tint(WORN).limb([Vector3(.15,.05,.02),Vector3(.10,.12,-.02),Vector3(.02,.05,-.06)],[Vector2(.040,.014),Vector2(.040,.014),Vector2(.040,.014)],6)
 gun.tint(STEEL).limb([Vector3(-.10,.02,.16),Vector3(-.10,.03,.25)],[.014,.014],6).limb([Vector3(.10,.02,.16),Vector3(.10,.03,.25)],[.014,.014],6).box(Vector3(0.,.01,.14),Vector3(.24,.035,.035))
 add(node,gun,g.hostiles.kit.paint)
 var man=Kit.Forge.new()
 man.tint(STEEL).tube(Vector3(0.,-.28,-.04),.030,.038,.52,Vector3.ZERO,10)
 # The gunner kneels behind it.
 var before:Transform3D=man.frame
 man.frame=Transform3D(Basis.IDENTITY,Vector3(0.,-1.015,.54))
 Kit.Figures.build(man,Kit.FRIENDS.mate)
 man.frame=before
 man.cloth("4a5538").ball(Vector3(0.,-.30,.56),Vector3(.17,.16,.20),Vector3.ZERO,10)
 for x in [-.10,.10]: man.limb([Vector3(x,-.26,.52),Vector3(x*1.2,-.30,.28),Vector3(x*1.2,-.45,.32)],[.082,.068,.052],8)
 add(node,man,g.hostiles.kit.paint)

# A passenger on the bench. The knees are at the front and the feet on the floor.
func seated(key:String) -> ArrayMesh:
 var f=Kit.Forge.new()
 var look:Dictionary=Kit.FRIENDS[key].duplicate()
 look.bust=true
 look.hold="none"
 var k:float=Kit.Figures.SIZE
 f.frame=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*k),Vector3(0.,-.93*k+.09,0.))
 Kit.Figures.torso(f,look,1.)
 Kit.Figures.head(f,look)
 for side in [-1.,1.]: Kit.Figures.arm(f,look,1.,side,[Vector3(side*.13,1.04,-.27),Vector3(side,-.4,.5)])
 f.cloth(look.legs).ball(Vector3(0.,.93,0.),Vector3(.19,.13,.16),Vector3.ZERO,10)
 for side in [-1.,1.]:
  var x=side*.11
  f.cloth(look.legs).limb([Vector3(x,.93,-.04),Vector3(x*1.1,.94,-.26),Vector3(x*1.2,.93,-.43),Vector3(x*1.2,.80,-.47),Vector3(x*1.2,.56,-.45)],[.100,.092,.078,.070,.056],9)
  f.cloth("2f2921").limb([Vector3(x*1.2,.60,-.45),Vector3(x*1.2,.49,-.45)],[.064,.056],8).limb([Vector3(x*1.2,.475,-.42),Vector3(x*1.25,.47,-.60)],[Vector2(.048,.036),Vector2(.046,.028)],8)
 return f.commit()

# Flat facets that send radar away. Each row is z, half width, top, edge,
# bottom, and the half widths of the top and bottom faces.
func facets(parent:Node3D,rows:Array,material:Material) -> MeshInstance3D:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 var rings=[]
 for r in rows:
  var ring=[]
  for p in [[r[5],r[2]],[r[1],r[3]+.05],[r[1],r[3]-.05],[r[6],r[4]],[-r[6],r[4]],[-r[1],r[3]-.05],[-r[1],r[3]+.05],[-r[5],r[2]]]: ring.append(Vector3(p[0],p[1],r[0]))
  rings.append(ring)
 for j in range(1,rings.size()):
  for i in 8:
   var k=(i+1)%8
   var quad=[[rings[j-1][i],i],[rings[j-1][k],i+1],[rings[j][k],i+1],[rings[j][i],i]]
   for n in [0,1,2,0,2,3]:
    st.set_uv(Vector2(quad[n][1]/8.,quad[n][0].z*.25))
    st.add_vertex(quad[n][0])
 st.generate_normals()
 st.generate_tangents()
 var node=MeshInstance3D.new()
 node.mesh=st.commit()
 node.material_override=material
 parent.add_child(node)
 return node

func stealth(g,b:Body,skin,gear):
 b.finish=5
 b.gun=Vector3(0.,-.66,-2.95)
 b.pod=Vector3(1.25,-.30,-.9)
 b.nose=Vector3(0.,.20,-3.25)
 b.mouth=Vector4(-2.98,-.24,1.5,.82)
 facets(b.root,[
  [-3.05,.03,-.19,-.22,-.25,.02,.02],[-2.5,.43,.0,-.21,-.45,.20,.22],
  [-1.7,.72,.25,-.17,-.60,.36,.38],[-.6,.92,.58,-.13,-.68,.44,.50],
  [.6,.95,.70,-.08,-.66,.45,.50],[1.7,.68,.64,.02,-.43,.30,.32],
  [2.6,.40,.55,.14,-.17,.18,.18],[4.5,.23,.52,.27,.03,.10,.10],[5.0,.13,.48,.3,.12,.07,.07]],b.hull)
 facets(b.root,[
  [-2.44,.10,.04,-.02,-.08,.05,.08],[-1.82,.40,.50,.16,.02,.19,.36],
  [-1.25,.47,.74,.32,.10,.24,.42],[-.55,.46,.88,.46,.28,.25,.42],[.12,.30,.80,.60,.50,.20,.28]],g.surfaces["183544false"])
 gear.tint(STEEL)
 for z in [-1.28,-.50]:
  gear.box(Vector3(0.,.765 if z<-1. else .895,z),Vector3(.50,.035,.06))
  for side in [-1.,1.]: gear.box(Vector3(side*.355,.55 if z<-1. else .69,z),Vector3(.04,.50,.06),Vector3(0.,0.,side*.47))
 # Engine deck with buried intakes. Exhaust cools along the tail.
 facets(b.root,[
  [-.50,.33,.80,.66,.45,.20,.32],[.05,.60,1.07,.70,.40,.26,.52],[1.25,.60,1.08,.66,.38,.26,.52],
  [2.3,.37,.84,.58,.38,.17,.32],[3.5,.13,.61,.52,.40,.06,.10]],b.hull)
 for side in [-1.,1.]:
  gear.tint(BLACK).box(Vector3(side*.47,.80,-.215),Vector3(.05,.17,.44),Vector3(0.,side*-.46,side*.62))
  gear.box(Vector3(side*.33,.44,2.9),Vector3(.05,.07,1.9),Vector3(.02,side*-.045,0.))
  # Short wings fold the missile bays into the sides.
  skin.box(Vector3(side*1.02,-.11,.12),Vector3(.44,.10,1.9),Vector3(0.,0.,side*-.10),Vector2(.9,.78))
  gear.tint("ff3018" if side<0. else "31ffb6",true).box(Vector3(side*1.24,-.12,-.30),Vector3(.05,.05,.16))
  # Each bay door carries two missiles and swings out to fire.
  var door=Node3D.new()
  b.root.add_child(door)
  door.position=Vector3(side*.93,-.20,.1)
  b.doors.append(door)
  var plate=Kit.Forge.new()
  plate.box(Vector3(side*-.205,-.25,0.),Vector3(.05,.60,1.62),Vector3(0.,0.,side*-.70))
  b.trim.append(add(door,plate,b.metal))
  var load=Kit.Forge.new()
  for j in 2:
   var p=Vector3(side*-.205,-.25,0.)+Vector3(side*-.10,.08,0.)+Vector3(side*.15,.18,0.)*(j-.5)
   load.tint("5d6250").tube(p,.07,.07,1.3,Vector3(PI*.5,0.,0.),8)
   load.tint("b9b49a").tube(p-Vector3(0.,0.,.72),.07,.02,.14,Vector3(-PI*.5,0.,0.),8)
  add(door,load,g.hostiles.kit.paint)
 # Shrouded tail fan, canted fin and tailplane on top.
 var c=Vector3(0.,.66,5.34)
 for i in 20:
  var a=TAU*i/20.
  var n=TAU*(i+1)/20.
  var u=Vector3(0.,sin(a),cos(a))
  var v=Vector3(0.,sin(n),cos(n))
  for side in [-1.,1.]:
   var x=Vector3(side*.15,0.,0.)
   skin.face([c+u*.53+x,c+v*.53+x,c+v*.76+x*.8,c+u*.76+x*.8],Vector3(side,0.,0.))
  skin.face([c+u*.76-Vector3(.12,0.,0.),c+v*.76-Vector3(.12,0.,0.),c+v*.76+Vector3(.12,0.,0.),c+u*.76+Vector3(.12,0.,0.)],u+v)
  skin.face([c+u*.53-Vector3(.15,0.,0.),c+v*.53-Vector3(.15,0.,0.),c+v*.53+Vector3(.15,0.,0.),c+u*.53+Vector3(.15,0.,0.)],-u-v)
 skin.box(Vector3(0.,1.63,5.68),Vector3(.13,.86,.66),Vector3(.38,0.,0.),Vector2(.7,.74))
 skin.box(Vector3(0.,2.02,5.86),Vector3(2.0,.08,.50),Vector3.ZERO,Vector2(.94,.62))
 gear.tint(STEEL).tube(c,.13,.13,.16,Vector3(0.,0.,PI*.5),12)
 for i in 3:
  var a=TAU*i/3.+.5
  gear.box(c+Vector3(-.09,sin(a)*.32,cos(a)*.32),Vector3(.04,.05,.46),Vector3(-a,0.,0.))
 gear.tint("ff2816",true).box(Vector3(0.,2.09,5.98),Vector3(.10,.06,.14))
 # Chin gun and a small faceted sensor.
 gear.tint(STEEL).box(Vector3(0.,-.56,-2.02),Vector3(.40,.24,.62),Vector3.ZERO,Vector2(1.2,1.2))
 gear.tint(BLACK)
 for x in [-.06,.06]: gear.tube(Vector3(x,-.60,-2.56),.032,.028,.72,Vector3(-PI*.5,0.,0.),8)
 gear.tint(STEEL).box(Vector3(0.,-.17,-2.93),Vector3(.24,.15,.26),Vector3(.2,0.,0.),Vector2(.6,.6))
 gear.tint(Kit.GLASS).box(Vector3(0.,-.16,-3.06),Vector3(.13,.09,.04))
 # Low hub under a smooth fairing.
 skin.box(Vector3(0.,1.13,.10),Vector3(.50,.22,.74),Vector3.ZERO,Vector2(.5,.6))
 gear.tint(STEEL).tube(Vector3(0.,1.20,0.),.15,.12,.24,Vector3.ZERO,12)
 g.add_rotor_disk(b.rotor,9.1,MAIN,.085,false,5)
 hub(b,5,1.34,.54,g.hostiles.kit.paint)
 var cap=Kit.Forge.new()
 cap.tint(STEEL).tube(Vector3(0.,.11,0.),.30,.14,.12,Vector3.ZERO,12)
 add(b.rotor,cap,g.hostiles.kit.paint)
 b.tail.position=c
 g.add_rotor_disk(b.tail,1.05,FAN,.30,true,5)
