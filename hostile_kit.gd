extends RefCounted
const Forge=preload("res://forge.gd")
const Foundry=preload("res://foundry.gd")

# Hostile models are welded into one vertex-coloured mesh per moving part.
# A gun truck costs two draws. Every copy shares the mesh and one material.
const RUST="96412d"
const DARK="2c2a28"
const SAND="8f7e5c"
const OLIVE="5a5940"
const STEEL="565a58"
const CONCRETE="85837a"
const TIMBER="6f5438"
const GLASS="18323d"
const LAMP="ff4a22"
const SKIN="b98a63"
const PARTS=["rifleman","skirmisher","rocketeer","gunner","incendiary","comms","medic",
 "technical","technical_gun","truck","tanker","flak","flak_gun","checkpoint","tower","mast","depot",
 "boat","boat_gun","scout","seaplane","hangar","elite","berserker","spotter","tank","tank_gun","sam","sam_gun",
 "bunker","radar","radar_gun","gunship","juggernaut","juggernaut_gun",
 "frigate","deckgun","deckgun_gun","ciws","ciws_gun","jet","warden","camp","missile","crate","pad",
 "wreck_scout","wreck_plane","wreck_cargo","recorder","stash","raft"]
var meshes={}
var paint:ShaderMaterial
var charred:StandardMaterial3D

func _init():
 paint=ShaderMaterial.new()
 paint.shader=preload("res://hostile.gdshader")
 paint.set_shader_parameter("wear",preload("res://wear.png"))
 flesh=ShaderMaterial.new()
 flesh.shader=preload("res://people.gdshader")
 flesh.set_shader_parameter("wear",preload("res://wear.png"))
 steel=ShaderMaterial.new()
 steel.shader=preload("res://machine.gdshader")
 steel.set_shader_parameter("wear",preload("res://wear.png"))
 charred=StandardMaterial3D.new()
 charred.albedo_color=Color("1f1c1a")
 charred.roughness=.96

func mesh(key:String) -> ArrayMesh:
 if not meshes.has(key): meshes[key]=shape(key).commit()
 return meshes[key]

func shape(key:String) -> RefCounted:
 var f=Forge.new()
 if look(key): Figures.build(f,look(key))
 else: call("make_"+key,f)
 return f

static func catalogue() -> Dictionary:
 var kit=new()
 return {"name":"kit","keys":PARTS+PARKED+FRIENDS.keys(),"shape":func(key): return kit.shape(key),
  "sources":["res://forge.gd","res://people.gd","res://motor_pool.gd","res://stores.gd","res://hostile_kit.gd"]}

# Has every model ready now, not during a fight.
func weld():
 var group=catalogue()
 meshes.merge(Foundry.supply(group.name,group.sources,group.keys,group.shape),true)

# A phone shows no more than this, and a busy base has thirty of them.
const LESS=.22

func piece(parent:Node3D,key:String,p=Vector3.ZERO) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh(key)
 node.material_override=coat(key)
 node.visibility_range_end=420.
 node.lod_bias=LESS
 parent.add_child(node)
 node.position=p
 return node

# Infantry. Each role changes the silhouette seen from above, not only the paint.
const PEOPLE={
 "rifleman":{"top":"6a5a45","legs":"594d3c","vest":"5c4a33","hat":"helmet","cap":RUST,"face":"balaclava","scarf":"a14c33","hold":"rifle"},
 "skirmisher":{"top":"9a8862","legs":"7d6c4c","vest":"4c4331","hat":"hood","cap":"7c6544","face":"goggles","scarf":"c2a875","hold":"short","bulk":.94,"pads":false},
 "rocketeer":{"top":"585640","legs":"4b4a38","vest":"6b4a30","hat":"helmet","cap":RUST,"face":"beard","hold":"launcher","pack":"rucksack","bulk":1.05},
 "gunner":{"top":"45433f","legs":"3b3a36","vest":"55524a","gear":"6a655a","hat":"helmet","cap":"33322f","face":"balaclava","hold":"mg","pack":"belts","bulk":1.24},
 "incendiary":{"top":"7a4328","legs":"5f3825","vest":"3a342c","hat":"helmet","cap":"c8832f","face":"gasmask","hold":"flamer","pack":"tanks","bulk":1.08},
 "comms":{"top":"5f6a52","legs":"525a45","vest":"454b38","hat":"cap","cap":"c9b784","face":"plain","hold":"radio","pack":"radio"},
 "medic":{"top":"9a9b8a","legs":"7f806f","vest":"d8d6c6","gear":"b9b6a2","hat":"helmet","cap":"e6e4d6","cross":true,"face":"plain","hold":"kit","pack":"medic"},
 "elite":{"top":"2a2e31","legs":"24282a","vest":"1b1e20","gear":"33393c","gloves":"17191a","boots":"161718","hat":"helmet","cap":"1b1e20","mount":true,"face":"visor","hold":"carbine","pack":"light","bulk":1.12},
 "berserker":{"top":"84301f","legs":"2e2a27","vest":"3a2c22","hat":"hair","cap":"1c1613","face":"beard","bare":true,"gloves":"2b2320","hold":"shotgun","pack":"axe","bulk":1.14,"scarf":"1f1c1a"},
 "spotter":{"top":"66703f","legs":"565f38","vest":"454c2c","hat":"cap","cap":"4f5630","face":"plain","hold":"glasses","pack":"rucksack","bulk":1.02},
 "warder":{"top":"5d4f42","legs":"51463a","vest":"463b33","hat":"helmet","cap":RUST,"face":"balaclava","hold":"rifle"}
}
# The pilot's own side wears green. They drive, fire the mounted guns and help in camps.
const FRIENDS={
 "driver":{"top":"54603f","legs":"4a5538","vest":"d8612c","gear":"b9502a","hat":"helmet","cap":"3a4530","face":"goggles","hold":"wheel"},
 "mate":{"top":"54603f","legs":"4a5538","vest":"454f31","hat":"helmet","cap":"3a4530","face":"goggles","hold":"grips","bust":true},
 "castaway":{"top":"ea7933","legs":"d86a2a","hat":"hair","cap":"3b2a1c","face":"plain","gloves":"","pads":false,"hold":"wave"},
 "stray":{"top":"ea7933","legs":"d86a2a","hat":"cap","cap":"c75a20","face":"plain","gloves":"","pads":false,"hold":"none","skin":"7d5537"},
 "ranger":{"top":"ea7933","legs":"4a5538","vest":"5d6640","hat":"cap","cap":"3b4e47","face":"plain","gloves":"","hold":"none"}
}
const Figures=preload("res://people.gd")
const Motors=preload("res://motor_pool.gd")
const Stores=preload("res://stores.gd")
const ROLLING=["pickup","farmtruck","bluetruck","freight","technical","truck","tanker","tank","juggernaut"]
const PARKED=["pickup","farmtruck","bluetruck","freight","cache","bale"]
const TURRETS=["tank_gun","juggernaut_gun"]
var steel:ShaderMaterial
var flesh:ShaderMaterial

static func look(key:String) -> Dictionary: return PEOPLE.get(key,FRIENDS.get(key,{}))

# Figures bend, everything else is stiff.
func coat(key:String) -> ShaderMaterial: return flesh if look(key) else steel if key in ROLLING or key in TURRETS else paint

# Land vehicles face negative Z and rest on their wheels at y=0.
func wheels(f:Forge,x:float,rows:Array,r:float,wide=.2):
 f.tint("191817")
 for z in rows:
  for side in [-1.,1.]: f.tube(Vector3(x*side,r,z),r,r,wide,Vector3(0.,0.,PI*.5),10)

func make_jeep(f:Forge):
 wheels(f,.48,[-.68,.68],.25)
 f.tint(SAND).box(Vector3(0.,.44,0.),Vector3(1.,.30,2.15))
 f.box(Vector3(0.,.66,-.70),Vector3(.90,.17,.70),Vector3.ZERO,Vector2(.9,.9))
 f.tint(GLASS).box(Vector3(0.,.88,-.29),Vector3(.86,.32,.06),Vector3(.3,0.,0.))
 f.tint(RUST).box(Vector3(0.,.67,.72),Vector3(.86,.20,.62))
 f.tint(DARK).box(Vector3(-.22,.72,.05),Vector3(.32,.30,.34)).box(Vector3(.22,.72,.05),Vector3(.32,.30,.34))
 f.tint("ffd9a0",true).box(Vector3(-.34,.55,-1.09),Vector3(.15,.12,.04)).box(Vector3(.34,.55,-1.09),Vector3(.15,.12,.04))

func make_pickup(f:Forge): Motors.pickup(f,"a9b08a","")
func make_farmtruck(f:Forge): Motors.pickup(f,"8f3b2c","farm")
func make_bluetruck(f:Forge): Motors.pickup(f,"44687d","")
func make_freight(f:Forge): Motors.freight(f)
func make_technical(f:Forge): Motors.pickup(f,"8a7650","gun")
func make_technical_gun(f:Forge): Motors.heavy_gun(f)
func make_truck(f:Forge): Motors.army_truck(f)
func make_tanker(f:Forge): Motors.tank_truck(f)
func make_tank(f:Forge): Motors.tank(f,"5a5940",false)
func make_tank_gun(f:Forge): Motors.turret(f,"5a5940",false)
func make_juggernaut(f:Forge): Motors.tank(f,"47463c",true)
func make_juggernaut_gun(f:Forge): Motors.turret(f,"47463c",true)

# Structures share a dark, sandbagged base so targets read clearly on grass.
func sandbags(f:Forge,radius:float,count:int,gap=0):
 for i in count:
  if i<gap: continue
  var a=TAU*i/count
  f.tint(SAND if i%2 else "7f7152").box(Vector3(sin(a)*radius,.19,cos(a)*radius),Vector3(TAU*radius/count*1.08,.38,.36),Vector3(0.,a,0.),Vector2(.94,.62))

func make_flak(f:Forge):
 f.tint(DARK).tube(Vector3(0.,.08,0.),1.15,1.08,.30,Vector3.ZERO,14)
 sandbags(f,1.34,12,2)
 f.tint(STEEL).tube(Vector3(0.,.44,0.),.42,.30,.48,Vector3.ZERO,10)

func make_flak_gun(f:Forge):
 f.tint(RUST).box(Vector3(0.,.18,.10),Vector3(.94,.56,.92),Vector3.ZERO,Vector2(.78,.74))
 f.tint(DARK)
 for x in [-.22,.22]:
  f.tube(Vector3(x,.34,-1.02),.075,.06,1.62,Vector3(-PI*.5,0.,0.),8)
  f.tube(Vector3(x,.34,-1.80),.10,.10,.18,Vector3(PI*.5,0.,0.),8)
 f.tint(LAMP,true).box(Vector3(0.,.55,.10),Vector3(.24,.15,.24))

func make_sam(f:Forge):
 f.tint(CONCRETE).box(Vector3(0.,.10,0.),Vector3(2.9,.34,2.9))
 f.tint("c69a3d")
 for side in [-1.,1.]: f.box(Vector3(side*1.34,.28,0.),Vector3(.12,.03,2.7))
 f.tint(DARK).box(Vector3(-1.02,.62,1.00),Vector3(.62,.72,.62))
 f.tint(LAMP,true).box(Vector3(-1.02,1.03,1.00),Vector3(.16,.11,.16))
 f.tint(STEEL).tube(Vector3(0.,.50,0.),.46,.34,.52,Vector3.ZERO,10)

func make_sam_gun(f:Forge):
 f.tint(OLIVE).box(Vector3(0.,.18,.10),Vector3(.60,.34,.86))
 for x in [-.50,.50]:
  for y in [.24,.64]:
   f.tint(OLIVE).box(Vector3(x,y,-.10),Vector3(.38,.36,1.74),Vector3(.30,0.,0.))
   f.tint("efe6d3").tube(Vector3(x,y+.27,-.98),.12,.03,.30,Vector3(-PI*.5+.30,0.,0.),8)
 f.tint(RUST).box(Vector3(0.,.62,.36),Vector3(.44,.44,.12),Vector3(-.2,0.,0.))

func make_checkpoint(f:Forge):
 f.tint(TIMBER).box(Vector3(-1.30,.80,.0),Vector3(1.16,1.60,1.24))
 f.tint(RUST).box(Vector3(-1.30,1.68,0.),Vector3(1.50,.16,1.60),Vector3(.07,0.,0.))
 f.tint(GLASS).box(Vector3(-1.30,1.04,-.63),Vector3(.76,.44,.05)).box(Vector3(-.71,1.04,0.),Vector3(.05,.44,.76))
 f.tint(DARK).box(Vector3(-.40,.46,-.9),Vector3(.20,.92,.20))
 for i in 5: f.tint("e8dfca" if i%2 else "b5362a").box(Vector3(.02+i*.44,.92,-.9),Vector3(.45,.13,.12))
 for i in 3:
  f.tint(SAND if i%2 else "7f7152").box(Vector3(.05+i*.72,.19,.42),Vector3(.76,.38,.42),Vector3.ZERO,Vector2(.94,.62))
 f.tint(SAND).box(Vector3(.40,.54,.42),Vector3(.76,.32,.38),Vector3.ZERO,Vector2(.94,.62)).box(Vector3(1.12,.54,.42),Vector3(.76,.32,.38),Vector3.ZERO,Vector2(.94,.62))
 f.tint(LAMP,true).box(Vector3(-1.30,1.83,-.46),Vector3(.17,.15,.17))

func make_tower(f:Forge):
 f.tint(TIMBER)
 for x in [-1.,1.]:
  for z in [-1.,1.]:
   f.box(Vector3(x*.86,1.90,z*.86),Vector3(.17,4.02,.17),Vector3(z*-.07,0.,x*.07))
  f.box(Vector3(x*.90,1.40,0.),Vector3(.10,.10,2.10),Vector3(.72,0.,0.)).box(Vector3(0.,1.40,x*.90),Vector3(2.10,.10,.10),Vector3(0.,0.,.72))
 f.tint("84663f").box(Vector3(0.,3.74,0.),Vector3(2.20,.15,2.20))
 for side in [-1.,1.]:
  f.tint("7a5c38").box(Vector3(side*1.05,4.07,0.),Vector3(.09,.56,2.20)).box(Vector3(0.,4.07,side*1.05),Vector3(2.20,.56,.09))
  f.tint(TIMBER)
  for z in [-1.,1.]: f.box(Vector3(side*.96,4.62,z*.96),Vector3(.11,1.20,.11))
 f.tint(RUST).box(Vector3(0.,5.36,0.),Vector3(2.66,.42,2.66),Vector3.ZERO,Vector2(.24,.24))
 f.tint(LAMP,true).box(Vector3(0.,5.66,0.),Vector3(.18,.20,.18))
 f.frame.origin=Vector3(0.,3.81,.16)
 Figures.build(f,PEOPLE.warder)

func make_mast(f:Forge):
 f.tint(CONCRETE).box(Vector3(0.,.14,0.),Vector3(2.30,.40,2.30))
 f.tint(OLIVE).box(Vector3(.62,.78,.62),Vector3(.86,.90,.86))
 for x in [-1.,1.]:
  for z in [-1.,1.]: f.tint(RUST).box(Vector3(x*.36,3.60,z*.36),Vector3(.10,6.70,.10),Vector3(z*-.045,0.,x*.045))
 for y in 6:
  f.tint("d8cfba" if y%2 else RUST)
  var wide=.98-y*.10
  f.box(Vector3(0.,.95+y*1.04,0.),Vector3(wide,.07,wide))
 f.tint("d8d2c0").tube(Vector3(0.,5.30,-.50),.66,.20,.30,Vector3(PI*.5-.25,0.,0.),14).tube(Vector3(.50,4.20,0.),.44,.14,.24,Vector3(0.,0.,PI*.5),12)
 f.tint(DARK).box(Vector3(0.,7.40,0.),Vector3(.06,1.10,.06))
 f.tint(LAMP,true).box(Vector3(0.,7.98,0.),Vector3(.24,.24,.24))

func make_depot(f:Forge):
 f.tint(CONCRETE).box(Vector3(0.,.08,0.),Vector3(4.3,.30,3.0))
 for x in [-1.10,1.10]:
  f.tint("a3452c").tube(Vector3(x,1.04,0.),.84,.84,1.66,Vector3.ZERO,16)
  f.tint("c0573a").tube(Vector3(x,1.98,0.),.84,.30,.22,Vector3.ZERO,16)
  f.tint("e6b244").tube(Vector3(x,1.20,0.),.86,.86,.16,Vector3.ZERO,16)
 f.tint(STEEL).box(Vector3(0.,.86,0.),Vector3(.70,.12,.12)).box(Vector3(0.,.52,1.16),Vector3(2.60,.12,.12))
 f.tint(DARK).box(Vector3(0.,.58,1.24),Vector3(.46,.76,.34))
 f.tint(LAMP,true).box(Vector3(0.,1.02,1.24),Vector3(.18,.13,.18))

func make_missile(f:Forge): Stores.missile(f)

func make_crate(f:Forge): Stores.supply(f)
func make_cache(f:Forge): Stores.cache(f)
func make_bale(f:Forge): Stores.bale(f)

# Forward pad for a liberated farm or marsh site. The survey beacon stays lit
# in the middle as the approach light.
func make_pad(f:Forge):
 f.tint("4d5250").tube(Vector3(0.,-.42,0.),3.05,2.94,1.1,Vector3.ZERO,28)
 f.tint("e7dfbf")
 for i in 28:
  if i%2: continue
  var a=TAU*(i+.5)/28.
  f.box(Vector3(cos(a)*2.55,.14,sin(a)*2.55),Vector3(.13,.03,.50),Vector3(0.,-a,0.))
 for side in [-1.,1.]: f.box(Vector3(side*1.40,.14,0.),Vector3(.18,.03,1.50))
 for i in 6:
  var a=TAU*i/6.
  f.tint("4ff0c0",true).box(Vector3(cos(a)*2.78,.20,sin(a)*2.78),Vector3(.16,.12,.16))

# A convex deck outline lofted from the waterline. Bow toward negative Z.
func hull(f:Forge,half:float,stern:float,bow:float,low:float,high:float,flare=.78):
 var length=stern-bow
 var outline=[Vector2(-half,stern),Vector2(half,stern),Vector2(half,bow+length*.34),Vector2(half*.68,bow+length*.13),
  Vector2(0.,bow),Vector2(-half*.68,bow+length*.13),Vector2(-half,bow+length*.34)]
 var middle=(stern+bow)*.5
 var deck=[]
 for i in outline.size():
  var a:Vector2=outline[i]
  var b:Vector2=outline[(i+1)%outline.size()]
  deck.append(Vector3(a.x,high,a.y))
  var out=(b-a).orthogonal()
  if out.dot((a+b)*.5-Vector2(0.,middle))<0.: out=-out
  f.face([Vector3(a.x*flare,low,middle+(a.y-middle)*.94),Vector3(b.x*flare,low,middle+(b.y-middle)*.94),Vector3(b.x,high,b.y),Vector3(a.x,high,a.y)],Vector3(out.x,0.,out.y))
 f.face(deck,Vector3.UP)

func make_boat(f:Forge):
 f.tint("47525a")
 hull(f,1.05,2.7,-3.1,-.5,.55)
 f.tint(RUST)
 for side in [-1.,1.]: f.box(Vector3(side*1.03,.42,1.05),Vector3(.10,.16,3.1))
 f.tint(DARK).box(Vector3(0.,.57,.5),Vector3(1.66,.05,3.9))
 f.tint("6b7478").box(Vector3(0.,1.02,.55),Vector3(1.24,.92,1.45),Vector3.ZERO,Vector2(.84,.78))
 f.tint(GLASS).box(Vector3(0.,1.18,-.16),Vector3(1.02,.32,.06),Vector3(.22,0.,0.))
 f.tint(RUST).box(Vector3(0.,1.52,.60),Vector3(1.20,.09,1.30))
 f.tint(STEEL).box(Vector3(0.,2.04,.86),Vector3(.07,1.02,.07)).box(Vector3(0.,2.20,.86),Vector3(.86,.07,.07))
 f.tint(LAMP,true).box(Vector3(0.,2.58,.86),Vector3(.15,.15,.15))
 f.tint(DARK).box(Vector3(-.34,.78,2.36),Vector3(.36,.52,.42)).box(Vector3(.34,.78,2.36),Vector3(.36,.52,.42))
 # Post of the bow gun.
 f.tint(STEEL).tube(Vector3(0.,.79,-1.35),.055,.045,.40,Vector3.ZERO,10).tube(Vector3(0.,.60,-1.35),.19,.16,.05,Vector3.ZERO,14)

func make_boat_gun(f:Forge):
 make_technical_gun(f)

# Aircraft are centred on the rotor or wing. hostiles.gd adds the spinning disks.
func make_scout(f:Forge):
 f.tint("3a4145").box(Vector3(0.,-.10,-.35),Vector3(1.06,1.02,1.62),Vector3.ZERO,Vector2(.62,.66))
 f.tint(GLASS).box(Vector3(0.,-.06,-1.06),Vector3(.88,.66,.62),Vector3(.12,0.,0.),Vector2(.56,.44))
 f.tint(RUST).box(Vector3(0.,.30,.30),Vector3(.62,.30,1.10),Vector3.ZERO,Vector2(.7,.7))
 f.tint("3a4145").tube(Vector3(0.,.10,1.75),.20,.09,2.5,Vector3(PI*.5,0.,0.),8)
 f.tint(RUST).box(Vector3(0.,.44,2.84),Vector3(.07,.92,.42),Vector3(-.3,0.,0.)).box(Vector3(0.,.12,2.46),Vector3(1.10,.05,.30))
 f.tint(STEEL).tube(Vector3(0.,.56,0.),.07,.07,.42,Vector3.ZERO,8)
 f.tint(DARK)
 for side in [-1.,1.]:
  f.box(Vector3(side*.62,-.92,-.20),Vector3(.07,.07,2.3))
  for z in [-.72,.40]: f.box(Vector3(side*.50,-.72,z),Vector3(.05,.44,.05),Vector3(0.,0.,side*.45))
 f.box(Vector3(.48,-.44,-1.05),Vector3(.12,.12,1.10))
 f.tint(LAMP,true).box(Vector3(0.,-.64,.10),Vector3(.13,.09,.13)).box(Vector3(0.,.94,3.02),Vector3(.09,.11,.09))

func make_seaplane(f:Forge):
 f.tint("6d5a3f").box(Vector3(0.,0.,-.30),Vector3(.86,.94,3.4),Vector3.ZERO,Vector2(.74,.92))
 f.box(Vector3(0.,.10,2.30),Vector3(.56,.60,2.2),Vector3.ZERO,Vector2(.6,.86))
 f.tint(DARK).tube(Vector3(0.,.0,-2.16),.50,.40,.46,Vector3(-PI*.5,0.,0.),12)
 f.tint(GLASS).box(Vector3(0.,.58,-.72),Vector3(.60,.36,1.10),Vector3.ZERO,Vector2(.66,.6))
 f.tint(RUST).box(Vector3(0.,.52,-.42),Vector3(8.4,.11,1.34),Vector3.ZERO,Vector2(.96,.8))
 f.tint("d8cfba")
 for side in [-1.,1.]: f.box(Vector3(side*3.2,.585,-.42),Vector3(.62,.02,1.10))
 f.tint(RUST).box(Vector3(0.,.34,3.12),Vector3(2.7,.08,.76)).box(Vector3(0.,.82,3.18),Vector3(.09,1.04,.82),Vector3(-.2,0.,0.))
 for side in [-1.,1.]:
  f.tint("8a8f8a").box(Vector3(side*1.04,-1.02,-.30),Vector3(.46,.40,3.5),Vector3.ZERO,Vector2(.8,.84))
  f.tint(DARK).box(Vector3(side*.82,-.52,-.95),Vector3(.07,.92,.07),Vector3(0.,0.,side*.32)).box(Vector3(side*.82,-.52,.50),Vector3(.07,.92,.07),Vector3(0.,0.,side*.32))
  f.box(Vector3(side*1.72,.44,-1.20),Vector3(.10,.10,.90))
 f.tint(LAMP,true).box(Vector3(-4.2,.52,-.42),Vector3(.10,.12,.20)).box(Vector3(4.2,.52,-.42),Vector3(.10,.12,.20))

func make_hangar(f:Forge):
 f.tint(CONCRETE).box(Vector3(0.,.06,0.),Vector3(5.2,.30,5.4))
 f.tint(RUST).tube(Vector3(0.,.30,.20),2.25,2.25,4.5,Vector3(PI*.5,0.,0.),18)
 f.tint("6f3022")
 for z in [-1.9,-.9,.2,1.3,2.35]: f.tube(Vector3(0.,.30,z),2.31,2.31,.10,Vector3(PI*.5,0.,0.),18)
 f.tint("1c1a19").box(Vector3(0.,1.02,-2.08),Vector3(3.1,1.70,.10),Vector3.ZERO,Vector2(.80,1.))
 f.tint("6d5a3f").box(Vector3(0.,.86,-2.42),Vector3(.62,.62,1.0))
 f.tint("d8cfba").box(Vector3(0.,2.57,.20),Vector3(.50,.03,1.70)).box(Vector3(0.,2.57,-.40),Vector3(1.50,.03,.40))
 f.tint(DARK).box(Vector3(2.05,.62,-2.3),Vector3(.54,.80,.54)).box(Vector3(-2.05,.50,-2.3),Vector3(.60,.60,.60))
 f.tint(LAMP,true).box(Vector3(0.,2.18,-2.12),Vector3(.30,.20,.16))

# Concrete gun house. The slit faces negative Z, so its back is blind.
func make_bunker(f:Forge):
 f.tint(CONCRETE).box(Vector3(0.,.52,.10),Vector3(3.5,1.36,3.1),Vector3.ZERO,Vector2(.86,.84))
 f.tint("767469").box(Vector3(0.,1.32,.06),Vector3(3.5,.30,3.2),Vector3.ZERO,Vector2(.94,.94))
 f.tint("121414").box(Vector3(0.,.86,-1.36),Vector3(2.2,.34,.22))
 f.tint(DARK).tube(Vector3(-.32,.88,-1.74),.075,.06,.86,Vector3(-PI*.5,0.,0.),8).tube(Vector3(.32,.88,-1.74),.075,.06,.86,Vector3(-PI*.5,0.,0.),8)
 f.tint(RUST).box(Vector3(0.,1.49,.30),Vector3(1.05,.06,1.05)).box(Vector3(0.,.55,1.52),Vector3(.86,1.10,.10))
 f.tint(LAMP,true).box(Vector3(0.,1.55,-.62),Vector3(.34,.10,.16))
 for side in [-1.,1.]:
  for i in 3: f.tint(SAND if i%2 else "7f7152").box(Vector3(side*(1.30+i*.36),.16+.02*i,-1.62+i*.42),Vector3(.72,.36,.42),Vector3(0.,side*-.62,0.),Vector2(.94,.62))

func make_radar(f:Forge):
 f.tint(CONCRETE).box(Vector3(0.,.10,0.),Vector3(2.7,.36,2.7))
 f.tint(OLIVE).box(Vector3(0.,.72,.34),Vector3(1.50,.92,1.30))
 f.tint(RUST).box(Vector3(0.,1.21,.34),Vector3(1.58,.08,1.38))
 f.tint(DARK).box(Vector3(0.,.72,1.01),Vector3(1.0,.50,.06))
 f.tint(LAMP,true).box(Vector3(-.95,.52,-.95),Vector3(.18,.24,.18)).box(Vector3(.95,.52,-.95),Vector3(.18,.24,.18))

func make_radar_gun(f:Forge):
 f.tint(STEEL).tube(Vector3(0.,.34,0.),.16,.11,.80,Vector3.ZERO,10)
 f.tint("d8cfba")
 for i in 5:
  var a=(i-2)*.24
  f.box(Vector3(sin(a)*2.3,1.18,1.55-cos(a)*2.05),Vector3(.60,1.20,.09),Vector3(-.16,-a,0.))
 f.tint(RUST).box(Vector3(0.,1.18,-.36),Vector3(2.5,.09,.10)).box(Vector3(0.,.86,-.98),Vector3(.09,.09,1.0),Vector3(.30,0.,0.))
 f.tint(LAMP,true).box(Vector3(0.,1.02,-1.44),Vector3(.20,.20,.20))

func make_gunship(f:Forge):
 f.tint("33383a").box(Vector3(0.,-.06,-.30),Vector3(1.12,1.06,3.0),Vector3.ZERO,Vector2(.70,.88))
 f.box(Vector3(0.,-.30,-2.05),Vector3(.78,.60,.90),Vector3.ZERO,Vector2(.72,.66))
 f.tint(GLASS).box(Vector3(0.,.38,-1.42),Vector3(.62,.46,.96),Vector3(.18,0.,0.),Vector2(.68,.60)).box(Vector3(0.,.62,-.60),Vector3(.64,.46,.90),Vector3(.10,0.,0.),Vector2(.68,.64))
 f.tint(RUST).box(Vector3(0.,.62,.52),Vector3(1.34,.50,1.40),Vector3.ZERO,Vector2(.76,.84))
 f.tint("33383a").tube(Vector3(0.,.14,2.62),.30,.13,3.2,Vector3(PI*.5,0.,0.),8)
 f.tint(RUST).box(Vector3(0.,.62,4.06),Vector3(.10,1.26,.60),Vector3(-.34,0.,0.)).box(Vector3(0.,.10,3.72),Vector3(1.70,.06,.42))
 f.tint(STEEL).tube(Vector3(0.,1.0,-.10),.11,.09,.46,Vector3.ZERO,8)
 f.tint("33383a").box(Vector3(0.,-.10,-.10),Vector3(3.5,.12,.72),Vector3.ZERO,Vector2(.98,.74))
 for side in [-1.,1.]:
  f.tint(DARK).tube(Vector3(side*1.06,-.36,-.20),.22,.22,1.22,Vector3(PI*.5,0.,0.),10)
  f.tint(RUST).tube(Vector3(side*1.66,-.30,-.20),.14,.12,1.40,Vector3(-PI*.5,0.,0.),8)
  f.tint(DARK).box(Vector3(side*.58,-.84,-.90),Vector3(.10,.52,.10)).tube(Vector3(side*.62,-1.08,-.90),.20,.20,.14,Vector3(0.,0.,PI*.5),8)
 f.tint(STEEL).tube(Vector3(0.,-.74,-2.06),.07,.055,1.10,Vector3(-PI*.5,0.,0.),8)
 f.tint(LAMP,true).box(Vector3(-1.78,-.08,-.10),Vector3(.10,.13,.26)).box(Vector3(1.78,-.08,-.10),Vector3(.10,.13,.26)).box(Vector3(0.,1.24,4.24),Vector3(.10,.12,.10))

# A friendly landing point outside a frontier perimeter.
func make_camp(f:Forge):
 make_pad(f)
 f.tint("3f6b4b").box(Vector3(-2.35,.50,1.55),Vector3(.86,.70,.74),Vector3(0.,.5,0.)).box(Vector3(-2.75,.44,.70),Vector3(.66,.58,.60),Vector3(0.,.2,0.))
 f.tint("d9d2bb").box(Vector3(-2.35,.50,1.55),Vector3(.89,.14,.77),Vector3(0.,.5,0.))
 f.tint("2f6f7a")
 for x in [2.12,2.68]: f.tube(Vector3(x,.52,1.70-(x-2.12)*.7),.25,.25,.78,Vector3.ZERO,10)
 f.tint(STEEL).tube(Vector3(2.55,1.75,-1.35),.05,.04,3.4,Vector3.ZERO,6)
 f.tint("37c6c0").box(Vector3(2.98,3.10,-1.35),Vector3(.86,.52,.04))
 f.tint("eef4ea").box(Vector3(2.98,3.10,-1.35),Vector3(.86,.12,.05))
 f.tint("4ff0c0",true).box(Vector3(2.55,3.54,-1.35),Vector3(.18,.18,.18))

# The deck lies 1.7 m above the waterline. Guns mount on it as separate units.
func make_frigate(f:Forge):
 f.tint("4b555c")
 hull(f,2.5,11.6,-13.2,-1.3,1.7,.70)
 f.tint(RUST)
 for side in [-1.,1.]: f.box(Vector3(side*2.44,1.30,2.6),Vector3(.16,.42,17.6))
 f.tint("5e6663").box(Vector3(0.,1.74,1.2),Vector3(4.3,.08,19.6))
 f.tint("6f7a7e").box(Vector3(0.,2.85,-2.2),Vector3(3.5,2.3,5.4),Vector3.ZERO,Vector2(.86,.86))
 f.box(Vector3(0.,4.55,-2.9),Vector3(2.7,1.3,3.0),Vector3.ZERO,Vector2(.84,.82))
 f.tint(GLASS).box(Vector3(0.,4.66,-4.34),Vector3(2.3,.42,.10),Vector3(.24,0.,0.))
 f.tint(RUST).box(Vector3(0.,5.24,-2.8),Vector3(2.4,.12,2.6))
 f.tint(DARK).box(Vector3(0.,3.05,2.3),Vector3(1.7,2.7,1.9),Vector3.ZERO,Vector2(.78,.80))
 f.tint(RUST).box(Vector3(0.,4.10,2.3),Vector3(1.55,.34,1.72))
 f.tint(STEEL).box(Vector3(0.,6.9,-2.4),Vector3(.22,3.2,.22),Vector3.ZERO,Vector2(.5,.5)).box(Vector3(0.,7.1,-2.4),Vector3(2.6,.10,.10)).box(Vector3(0.,6.3,-2.4),Vector3(1.8,.10,.10))
 f.tint("d8cfba").box(Vector3(0.,5.86,-3.5),Vector3(2.0,.66,.10),Vector3(-.12,0.,0.))
 f.tint(LAMP,true).box(Vector3(0.,8.60,-2.4),Vector3(.26,.26,.26)).box(Vector3(-1.20,5.2,-1.5),Vector3(.16,.16,.16)).box(Vector3(1.20,5.2,-1.5),Vector3(.16,.16,.16))
 f.tint("d8cfba")
 for side in [-1.,1.]: f.box(Vector3(side*.80,1.80,9.2),Vector3(.16,.03,1.9))
 f.box(Vector3(0.,1.80,9.2),Vector3(1.5,.03,.16))
 f.tint(OLIVE)
 for side in [-1.,1.]: f.box(Vector3(side*1.72,2.10,4.4),Vector3(.62,.62,2.0),Vector3.ZERO,Vector2(.8,.9))

func make_deckgun(f:Forge):
 f.tint(STEEL).tube(Vector3(0.,.20,0.),.98,.86,.46,Vector3.ZERO,14)

func make_deckgun_gun(f:Forge):
 f.tint("6f7a7e").box(Vector3(0.,.42,.16),Vector3(1.50,.92,1.74),Vector3.ZERO,Vector2(.70,.66))
 f.tint(RUST).box(Vector3(0.,.90,.22),Vector3(.80,.04,.70))
 f.tint(DARK).tube(Vector3(0.,.44,-1.62),.11,.085,2.2,Vector3(-PI*.5,0.,0.),10)
 f.tint(LAMP,true).box(Vector3(0.,.98,.22),Vector3(.24,.14,.24))

func make_ciws(f:Forge):
 f.tint(STEEL).tube(Vector3(0.,.26,0.),.52,.44,.56,Vector3.ZERO,12)

func make_ciws_gun(f:Forge):
 f.tint("e4ded0").tube(Vector3(0.,.86,.12),.40,.40,.76,Vector3.ZERO,12).tube(Vector3(0.,1.34,.12),.40,.12,.24,Vector3.ZERO,12)
 f.tint(RUST).box(Vector3(0.,.36,.10),Vector3(1.0,.50,.80))
 f.tint(DARK)
 for x in [-.12,.12]: f.tube(Vector3(x,.40,-.86),.06,.05,1.30,Vector3(-PI*.5,0.,0.),8)
 f.tint(LAMP,true).box(Vector3(0.,.70,-.30),Vector3(.18,.12,.08))

func make_jet(f:Forge):
 f.tint("3d4347").box(Vector3(0.,0.,.2),Vector3(1.05,.78,5.4),Vector3.ZERO,Vector2(.72,.94))
 f.tube(Vector3(0.,.02,-3.55),.42,.03,2.2,Vector3(-PI*.5,0.,0.),10)
 f.tint(GLASS).box(Vector3(0.,.48,-1.70),Vector3(.52,.40,1.5),Vector3.ZERO,Vector2(.6,.66))
 for side in [-1.,1.]:
  f.tint(RUST).box(Vector3(side*1.72,.02,1.05),Vector3(2.7,.10,2.0),Vector3(0.,side*-.46,0.),Vector2(.94,.9))
  f.tint("d8cfba").box(Vector3(side*2.10,.09,1.18),Vector3(.50,.02,1.2),Vector3(0.,side*-.46,0.))
  f.tint("3d4347").box(Vector3(side*.62,.72,2.45),Vector3(.09,1.20,1.05),Vector3(-.34,0.,side*-.30))
  f.box(Vector3(side*1.02,.02,2.95),Vector3(1.4,.08,.86),Vector3(0.,side*-.34,0.))
  f.tint(DARK).box(Vector3(side*.66,-.10,-.70),Vector3(.44,.52,1.5))
  f.tint("ffb347",true).tube(Vector3(side*.26,.02,3.02),.24,.14,.30,Vector3(PI*.5,0.,0.),10)

func make_warden(f:Forge):
 make_gunship(f)
 f.tint(RUST).box(Vector3(0.,-.16,-1.34),Vector3(1.16,.20,1.5),Vector3.ZERO,Vector2(.9,.9))
 for side in [-1.,1.]:
  f.tint(DARK).tube(Vector3(side*1.66,.22,-.10),.24,.24,1.4,Vector3(PI*.5,0.,0.),10)
  f.tint("efe6d3").tube(Vector3(side*1.66,.22,-.94),.17,.02,.34,Vector3(-PI*.5,0.,0.),8)
  f.tint(LAMP,true).box(Vector3(side*.40,.30,-2.30),Vector3(.18,.08,.16))
 f.tint("d8cfba").box(Vector3(0.,.885,.52),Vector3(.24,.03,1.1))

# Crash sites. Each wreck lies nose toward -z, broken where it struck.
func make_wreck_scout(f:Forge):
 f.tint("58685c").box(Vector3(0.,.44,-.55),Vector3(1.16,.92,1.75),Vector3(.10,0.,.20),Vector2(.72,.80))
 f.tint(GLASS).box(Vector3(.06,.56,-1.36),Vector3(.86,.58,.44),Vector3(.42,0.,.20),Vector2(.7,.7))
 f.tint(DARK).box(Vector3(.20,.96,-.32),Vector3(.52,.34,.92),Vector3(0.,0.,.20))
 f.tint("4c5a50").box(Vector3(.16,.34,1.34),Vector3(.30,.34,1.55),Vector3(.10,-.16,.2),Vector2(.8,1.))
 f.box(Vector3(.78,.16,2.74),Vector3(.22,.24,1.30),Vector3(0.,-.62,.5),Vector2(.8,1.))
 f.tint("c9563a").box(Vector3(1.10,.40,3.22),Vector3(.07,.72,.42),Vector3(.3,-.62,.7))
 f.tint("3a3f3c").box(Vector3(-1.30,.12,-.30),Vector3(2.60,.05,.24),Vector3(0.,.36,.06)).box(Vector3(1.24,.66,-.72),Vector3(1.60,.05,.24),Vector3(0.,-.5,-.55))
 f.box(Vector3(.50,.10,-2.5),Vector3(1.5,.05,.22),Vector3(0.,.9,0.))
 f.tint(STEEL).tube(Vector3(-.66,.12,.1),.045,.045,1.9,Vector3(PI*.5,0.,0.),6).box(Vector3(-1.1,.10,1.5),Vector3(.60,.05,.44),Vector3(0.,.4,.1))

func make_wreck_plane(f:Forge):
 f.tint("b9b09a").box(Vector3(0.,.46,-.35),Vector3(.94,.84,2.60),Vector3(.10,0.,-.12),Vector2(.74,.94))
 f.tint(GLASS).box(Vector3(-.04,.94,-.62),Vector3(.70,.34,.92),Vector3(.10,0.,-.12),Vector2(.7,.6))
 f.tint("a8452e").box(Vector3(-.04,.40,-1.86),Vector3(.74,.66,.56),Vector3(.16,0.,-.12),Vector2(.8,.8))
 f.tint(DARK).tube(Vector3(-.06,.34,-2.24),.13,.02,.34,Vector3(-PI*.5,0.,0.),8).box(Vector3(.16,.50,-2.22),Vector3(.13,.92,.05),Vector3(0.,0.,.6))
 f.tint("b9b09a").box(Vector3(-2.1,.28,-.42),Vector3(3.10,.10,.96),Vector3(0.,.06,.05),Vector2(1.,.9))
 f.box(Vector3(2.42,.10,.62),Vector3(2.50,.10,.94),Vector3(.05,-.42,0.),Vector2(1.,.9))
 f.tint("a8452e").box(Vector3(-3.42,.35,-.47),Vector3(.44,.11,.98),Vector3(0.,.06,.05)).box(Vector3(3.36,.12,1.04),Vector3(.44,.11,.96),Vector3(.05,-.42,0.))
 f.tint("a59c86").box(Vector3(.22,.34,1.72),Vector3(.52,.50,1.46),Vector3(.14,-.22,-.12),Vector2(.7,1.))
 f.tint("a8452e").box(Vector3(.46,.74,2.52),Vector3(.08,.92,.56),Vector3(-.3,-.22,-.16),Vector2(1.,.62))
 f.tint("b9b09a").box(Vector3(.44,.36,2.46),Vector3(1.70,.07,.46),Vector3(0.,-.22,-.10))
 f.tint(DARK).tube(Vector3(-.52,.20,-.9),.20,.20,.13,Vector3(0.,.3,PI*.5),10)

func make_wreck_cargo(f:Forge):
 f.tint("6f7a78").tube(Vector3(0.,.82,-1.30),1.10,1.04,3.20,Vector3(PI*.5+.06,0.,0.),12)
 f.tint(DARK).tube(Vector3(0.,.84,.34),.96,.96,.10,Vector3(PI*.5+.06,0.,0.),12)
 f.tint("6f7a78").tube(Vector3(0.,.70,-3.20),.40,1.06,.94,Vector3(PI*.5,0.,0.),12)
 f.tint(GLASS).box(Vector3(0.,1.28,-3.02),Vector3(1.10,.34,.34),Vector3(.6,0.,0.))
 f.tint("6f7a78").tube(Vector3(1.05,.62,3.10),1.0,.46,2.70,Vector3(PI*.5,-.36,0.),12)
 f.tint("d08a35").box(Vector3(.52,1.72,4.10),Vector3(.12,1.90,.96),Vector3(-.28,-.36,.10),Vector2(1.,.6))
 f.tint("65706e").box(Vector3(.52,.92,4.20),Vector3(2.90,.10,.74),Vector3(0.,-.36,.10))
 f.box(Vector3(-2.80,.34,-1.00),Vector3(3.90,.16,1.30),Vector3(0.,.10,.09),Vector2(1.,.88))
 f.box(Vector3(2.75,.16,-.10),Vector3(3.30,.16,1.24),Vector3(.06,-.5,0.),Vector2(1.,.88))
 f.tint(DARK).tube(Vector3(-2.50,.40,-1.86),.34,.30,1.00,Vector3(PI*.5,.10,0.),10)
 f.tint("8a6a3c").box(Vector3(-.70,.30,1.34),Vector3(.72,.60,.72),Vector3(0.,.5,0.)).box(Vector3(.34,.26,1.70),Vector3(.60,.52,.60),Vector3(.2,.2,.3))

func make_recorder(f:Forge): Stores.recorder(f)

# A smuggler's load: crates under a net, with a marker lamp on a pole.
func make_stash(f:Forge): Stores.stash(f)

func make_raft(f:Forge): Stores.raft(f)
