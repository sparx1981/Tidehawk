extends RefCounted
# The places missions are about, and the small things around them. Each model stands on y=0
# and its front faces +Z. Posts and footings run well below the ground for use on slopes.
const Trim=preload("res://walls/trim.gd")
const Mason=preload("res://walls/mason.gd")
const Foundry=preload("res://foundry.gd")
const SOURCES=["res://forge.gd","res://walls/trim.gd","res://landmarks.gd"]
const KEYS=["helipad","roofpad","beacon","emplacement","operations","barn","silo","airstrip","shed","fieldhut","stilthut","lock","lockhouse",
 "walk_1.68","walk_2.1","walk_5.2","lookout","ranger","ledge","gatehouse","rampart","platform","dispatch","payload","yardlamp","relay","mast",
 "crane","buoy","lighthouse","boathouse","radar","planter","bollard","streetlamp","bench","rubble","rubble_b","rubble_light","spill"]
const DARK="2b2f2e"
const STEEL="6f7674"
const CREAM="cfc7b2"
const WOOD="7a6044"
const OLD_WOOD="65523d"
const CONCRETE="98948a"
const RED="9c4630"
const GREEN="4f6a5f"
const LAMP="ffdca8"
static var stock={}

static func catalogue() -> Dictionary: return {"name":"landmarks","keys":KEYS,"shape":shape,"sources":SOURCES}

static func shape(key:String) -> RefCounted:
 var t=Trim.new()
 if key.begins_with("walk_"): walk(t,float(key.get_slice("_",1)))
 else: load("res://landmarks.gd").new().call(key,t)
 return t

static func mesh(key:String) -> ArrayMesh:
 if stock.is_empty(): stock=Foundry.supply("landmarks",SOURCES,KEYS,shape)
 return stock[key]

static func piece(parent:Node3D,key:String,p:Vector3,yaw=0.,size=Vector3.ONE) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh(key)
 node.material_override=Mason.coats()[1]
 parent.add_child(node)
 node.position=p
 node.rotation.y=yaw
 node.scale=size
 node.set_meta("piece",key)
 return node

# ---- Places to land ----

# A painted letter H and a ring of short strokes.
func markings(t:Trim,y:float,r:float,code:String):
 t.cloth(code)
 for s in [-1.,1.]: t.slab(Vector3(s*r*.28-r*.055,y,-r*.42),Vector3(s*r*.28+r*.055,y+.012,r*.42))
 t.slab(Vector3(-r*.28,y,-r*.055),Vector3(r*.28,y+.012,r*.055))

func circle(t:Trim,y:float,r:float,wide:float,parts:int,code:String,gaps=false):
 t.cloth(code)          # Road paint: dull, and nothing to rust.
 for i in parts:
  if gaps and i%2: continue
  var a=TAU*i/parts
  var b=TAU*(i+1.)/parts
  t.face([Vector3(cos(a)*r,y,sin(a)*r),Vector3(cos(b)*r,y,sin(b)*r),Vector3(cos(b)*(r-wide),y,sin(b)*(r-wide)),Vector3(cos(a)*(r-wide),y,sin(a)*(r-wide))],Vector3.UP)

func helipad(t:Trim):
 t.clad("8a877e",Trim.CONCRETE).tube(Vector3(0.,-1.69,0.),6.25,6.0,4.6,Vector3.ZERO,40)
 t.clad("77746b",Trim.CONCRETE).tube(Vector3(0.,.40,0.),6.16,6.16,.20,Vector3.ZERO,40)
 circle(t,.622,5.35,.22,48,"d8cda4")
 circle(t,.622,3.35,.16,32,"d8cda4",true)
 markings(t,.612,3.9,"e6ddba")
 for i in 8:
  var a=TAU*(i+.5)/8.
  var p=Vector3(cos(a)*5.68,.61,sin(a)*5.68)
  t.tint(DARK).tube(p+Vector3.UP*.04,.13,.11,.09,Vector3.ZERO,10)
  t.tint("ffc05c",true).tube(p+Vector3.UP*.12,.08,.06,.08,Vector3.ZERO,10)
 # A short flight of steps up to it.
 t.clad(CONCRETE,Trim.CONCRETE).steps(Vector3(0.,0.,6.95),Vector3.FORWARD,1.5,3,.20,.30)
 t.solid_box(Vector3(-6.,-4.,-4.4),Vector3(6.,.63,4.4)).solid_box(Vector3(-4.4,-4.,-6.),Vector3(4.4,.63,6.)).solid_box(Vector3(-5.3,-4.,-5.3),Vector3(5.3,.63,5.3))

# On the roofs to be surveyed.
func roofpad(t:Trim):
 t.cloth("3c4443").slab(Vector3(-4.05,0.,-4.05),Vector3(4.05,.03,4.05))
 for s in [-1.,1.]: t.cloth("cfc7ae").slab(Vector3(s*3.91-.065,.03,-3.9),Vector3(s*3.91+.065,.042,3.9)).slab(Vector3(-3.9,.03,s*3.91-.065),Vector3(3.9,.042,s*3.91+.065))
 circle(t,.045,2.9,.14,32,"cfc7ae")
 markings(t,.032,3.,"e6ddba")
 for x in [-4.35,4.35]:
  for z in [-4.35,4.35]:
   t.tint(DARK).tube(Vector3(x,.05,z),.13,.11,.10,Vector3.ZERO,10)
   t.tint("a7dad5",true).tube(Vector3(x,.15,z),.09,.06,.10,Vector3.ZERO,10)
 t.solid_box(Vector3(-4.,-.1,-4.),Vector3(4.,.04,4.))

# The marker in the middle of every site.
func beacon(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).tube(Vector3(0.,-.07,0.),.90,.82,.66,Vector3.ZERO,18)
 t.tint("c8a24a").tube(Vector3(0.,.262,0.),.70,.70,.012,Vector3.ZERO,18)
 # Low enough for skids to come down on either side.
 t.tint(STEEL)
 for i in 3:
  var a=TAU*i/3.
  t.rod([Vector3(cos(a)*.34,.25,sin(a)*.34),Vector3(cos(a)*.07,.40,sin(a)*.07)],.022,6)
 t.tint(DARK).tube(Vector3(0.,.40,0.),.15,.13,.06,Vector3.ZERO,12).tube(Vector3(0.,.60,0.),.12,.03,.05,Vector3.ZERO,12)
 t.tint("ffbc59",true).tube(Vector3(0.,.505,0.),.11,.10,.15,Vector3.ZERO,12)
 t.solid_box(Vector3(-.6,-.5,-.6),Vector3(.6,.26,.6))

func emplacement(t:Trim):
 t.tint("4b4a40").tube(Vector3(0.,-.16,0.),1.02,.96,.60,Vector3.ZERO,22)
 t.tint("3b3a33").tube(Vector3(0.,.18,0.),.74,.66,.10,Vector3.ZERO,20).tube(Vector3(0.,.38,0.),.30,.24,.34,Vector3.ZERO,14)
 for i in 8:
  var a=TAU*i/8.
  t.tint(STEEL).tube(Vector3(cos(a)*.84,.15,sin(a)*.84),.03,.03,.04,Vector3.ZERO,6)
 # Cradle, seat and two barrels.
 t.tint("7d4030")
 for s in [-1.,1.]:
  t.solid([Vector3(s*.30,.50,-.42),Vector3(s*.36,.50,-.42),Vector3(s*.36,.50,.42),Vector3(s*.30,.50,.42),Vector3(s*.30,1.16,-.22),Vector3(s*.36,1.16,-.22),Vector3(s*.36,1.06,.24),Vector3(s*.30,1.06,.24)],
   [[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]],.02)
 t.box(Vector3(0.,.52,0.),Vector3(.86,.12,1.0)).box(Vector3(0.,.94,.10),Vector3(.50,.34,.86))
 t.tint(DARK).box(Vector3(0.,.70,.84),Vector3(.38,.07,.34)).box(Vector3(0.,.92,1.0),Vector3(.38,.40,.07),Vector3(.2,0.,0.)).rod([Vector3(0.,.52,.4),Vector3(0.,.68,.8)],.04,6)
 for s in [-1.,1.]:
  t.tint(DARK).tube(Vector3(s*.13,1.03,-.90),.055,.045,1.5,Vector3(-PI*.5+.06,0.,0.),10)
  t.tint("23272a").tube(Vector3(s*.13,1.165,-1.78),.06,.075,.24,Vector3(-PI*.5+.06,0.,0.),10)
  t.tint("7d4030").tube(Vector3(s*.13,.965,-.35),.085,.075,.42,Vector3(-PI*.5+.06,0.,0.),10)
  t.tint("8b7c4a").box(Vector3(s*.46,1.02,.02),Vector3(.16,.30,.34))
 # Shield of three plates, with a gap for the barrels.
 t.tint("904532")
 for s in [-1.,1.]: t.box(Vector3(s*.50,1.10,-.52),Vector3(.52,.86,.05),Vector3(-.16,s*-.34,0.),Vector2(.8,1.),.012)
 t.box(Vector3(0.,.78,-.60),Vector3(.52,.26,.05),Vector3(-.16,0.,0.),Vector2.ONE,.012)
 t.tint(CREAM).box(Vector3(.52,1.22,-.56),Vector3(.20,.20,.05),Vector3(-.16,-.34,0.),Vector2.ONE,0.)
 t.tint("ff3515",true).tube(Vector3(.26,1.24,.30),.05,.04,.09,Vector3.ZERO,10)

# ---- Huts and farms ----

func operations(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-1.9,-2.,-1.45),Vector3(1.9,.22,1.45),.03)
 t.hut(3.2,2.2,.22,2.35,"8ca095",Trim.IRON,"6c7a78",Trim.IRON,.42,.22)
 t.window(Vector3(-.35,1.55,-1.1),Vector3.FORWARD,1.5,.72,CREAM,2)
 t.door(Vector3(1.05,.22,-1.1),Vector3.FORWARD,.78,1.86,"40605a",Trim.PLANKS,CREAM)
 t.window(Vector3(1.6,1.55,.1),Vector3.RIGHT,.8,.62,CREAM).window(Vector3(-1.6,1.55,.1),Vector3.LEFT,.8,.62,CREAM)
 # Desk with a radio under an awning.
 t.clad(WOOD,Trim.PLANKS,true).slab(Vector3(-1.1,.92,-1.62),Vector3(.4,.98,-1.13))
 for x in [-1.02,.32]: t.slab(Vector3(x-.03,.0,-1.58),Vector3(x+.03,.92,-1.52))
 t.tint("3d4a3c").box(Vector3(-.72,1.13,-1.36),Vector3(.44,.28,.28)).tint(DARK).box(Vector3(-.72,1.13,-1.51),Vector3(.36,.20,.02),Vector3.ZERO,Vector2.ONE,0.)
 t.tint(STEEL).rod([Vector3(-.90,1.27,-1.30),Vector3(-.94,2.0,-1.26)],.008,4)
 t.cloth("a8583a").plate([Vector3(-1.35,2.30,-1.12),Vector3(.55,2.30,-1.12),Vector3(.55,2.02,-2.0),Vector3(-1.35,2.02,-2.0)],.02,Vector3(0.,.95,-.3).normalized())
 t.tint(STEEL)
 for x in [-1.3,.5]: t.rod([Vector3(x,2.02,-1.96),Vector3(x,0.,-1.96)],.022,6)
 # Aerial with a dish, sandbags and a fuel drum.
 t.lattice(Vector3(1.25,2.3,.5),Vector3(1.25,4.5,.5),.20,7,.03)
 t.tint(CREAM).tube(Vector3(1.25,3.75,.28),.06,.36,.14,Vector3(-PI*.5,0.,0.),16)
 t.tint(RED).tube(Vector3(1.62,.66,-1.22),.23,.23,.84,Vector3.ZERO,14)
 t.solid_box(Vector3(-1.9,-1.,-1.45),Vector3(1.9,.22,1.45)).solid_box(Vector3(-1.6,0.,-1.1),Vector3(1.6,2.55,1.1))

func barn(t:Trim):
 t.clad("8a857a",Trim.STONE).slab(Vector3(-2.72,-2.5,-2.22),Vector3(2.72,.34,2.22))
 t.hut(5.3,4.3,.34,2.75,"93402e",Trim.PLANKS,"8c8f89",Trim.IRON,1.55,.42)
 # Posts, white trim, big doors front and back, hay door and a lean-to.
 t.clad(CREAM,Trim.PLANKS)
 for x in [-2.65,2.65]:
  for z in [-2.15,2.15]: t.slab(Vector3(x-.08,.34,z-.08),Vector3(x+.08,2.75,z+.08))
 for z in [-2.15,2.15]:
  var s=signf(z)
  t.slab(Vector3(-1.28,.34,z),Vector3(-1.14,2.56,z+s*.07)).slab(Vector3(1.14,.34,z),Vector3(1.28,2.56,z+s*.07)).slab(Vector3(-1.28,2.42,z),Vector3(1.28,2.58,z+s*.07))
  t.clad("6f3325",Trim.PLANKS).slab(Vector3(-1.14,.34,z),Vector3(1.14,2.42,z+s*.04))
  t.clad(CREAM,Trim.PLANKS)
  for k in [-1.,1.]:
   t.beam(Vector3(k*1.10,.42,z+s*.05),Vector3(k*.06,2.36,z+s*.05),.10,.04).beam(Vector3(k*.06,.42,z+s*.05),Vector3(k*1.10,2.36,z+s*.05),.10,.04)
   t.slab(Vector3(minf(k*.03,k*1.12),1.34,z),Vector3(maxf(k*.03,k*1.12),1.45,z+s*.07))
 for s in [-1.,1.]:
  t.clad("5d2c20",Trim.PLANKS).slab(Vector3(s*2.65-.04,2.95,-.42),Vector3(s*2.65+.04,3.75,.42))
  t.window(Vector3(s*2.65,1.7,0.),Vector3(s,0.,0.),.8,.7,CREAM)
 t.clad("8c8f89",Trim.IRON).plate([Vector3(-2.6,2.5,-2.15),Vector3(2.0,2.5,-2.15),Vector3(2.0,2.0,-3.5),Vector3(-2.6,2.0,-3.5)],.05,Vector3(0.,.94,-.35).normalized())
 t.clad(WOOD,Trim.PLANKS)
 for x in [-2.5,-.3,1.9]: t.slab(Vector3(x-.06,-2.,-3.45),Vector3(x+.06,2.0,-3.33))
 t.cloth("c5a559")
 for p in [Vector3(-1.9,.30,-2.75),Vector3(-.9,.30,-2.8),Vector3(-1.4,.84,-2.78)]: t.box(p,Vector3(.92,.52,.56),Vector3(0.,p.x*.1,0.))
 t.solid_box(Vector3(-2.7,-2.,-2.2),Vector3(2.7,2.8,2.2)).solid_box(Vector3(-2.7,2.7,-1.2),Vector3(2.7,4.1,1.2)).solid_box(Vector3(-2.5,0.,-3.4),Vector3(1.9,2.2,-2.2))

func silo(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).tube(Vector3(0.,-.85,0.),1.06,1.02,2.2,Vector3.ZERO,24)
 t.clad("b4b6ae",Trim.IRON).tube(Vector3(0.,2.75,0.),.92,.92,5.1,Vector3.ZERO,24)
 t.tint("8d918a")
 for y in [1.2,2.2,3.2,4.2]: t.tube(Vector3(0.,y,0.),.945,.945,.05,Vector3.ZERO,24)
 t.clad("a6a9a2",Trim.RUST).tube(Vector3(0.,5.62,0.),.99,.16,.66,Vector3.ZERO,24)
 t.tint(STEEL).tube(Vector3(0.,6.02,0.),.16,.14,.18,Vector3.ZERO,12)
 for s in [-.17,.17]: t.rod([Vector3(s,.3,1.02),Vector3(s,5.35,1.02)],.022,5)
 for i in 15: t.beam(Vector3(-.17,.5+i*.33,1.02),Vector3(.17,.5+i*.33,1.02),.022)
 t.rod([Vector3(.95,.2,.35),Vector3(1.12,1.,.42),Vector3(1.12,5.5,.42),Vector3(.3,6.05,.1)],.075,8)
 t.solid_box(Vector3(-.85,-1.,-.85),Vector3(.85,5.9,.85))

# One strip of old tarmac, 2.35 by 14.2 metres with its top at .09.
func airstrip(t:Trim):
 t.clad("54534d",Trim.GRAVEL).slab(Vector3(-1.175,-.40,-7.1),Vector3(1.175,.09,7.1))
 t.tint("cdbb80")
 for i in 6: t.slab(Vector3(-.06,.09,-5.9+i*2.3),Vector3(.06,.096,-5.1+i*2.3))
 for s in [-1.,1.]:
  for k in 3: t.slab(Vector3(-.85+k*.72,.09,s*6.5-.42),Vector3(-.60+k*.72,.096,s*6.5+.42))
  t.slab(Vector3(s*1.06-.03,.09,-7.),Vector3(s*1.06+.03,.095,7.))
 t.tint("3b3a36")
 for p in [[-.4,-2.1,.9,.14],[.5,1.4,.7,.12],[-.7,3.9,.5,.3],[.2,5.2,.9,.10]]: t.slab(Vector3(p[0]-p[2]*.5,.088,p[1]-p[3]*.5),Vector3(p[0]+p[2]*.5,.094,p[1]+p[3]*.5))

func shed(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-1.75,-2.,-2.05),Vector3(1.75,.14,2.05))
 t.hut(3.2,3.8,.14,2.15,"a08a66",Trim.IRON,"8a5038",Trim.IRON,.62,.25,1)
 t.clad("6e7a70",Trim.SHUTTER).slab(Vector3(-.95,.14,1.9),Vector3(.95,2.0,1.95))
 t.clad(WOOD,Trim.PLANKS).slab(Vector3(-1.08,.14,1.9),Vector3(-.95,2.12,1.99)).slab(Vector3(.95,.14,1.9),Vector3(1.08,2.12,1.99)).slab(Vector3(-1.08,2.0,1.9),Vector3(1.08,2.14,1.99))
 t.window(Vector3(1.6,1.35,-.3),Vector3.RIGHT,1.1,.6)
 t.door(Vector3(-1.6,.14,.7),Vector3.LEFT,.8,1.8,"5a4a38")
 # A wind sock on the corner, drums and a tyre.
 t.tint(CREAM).rod([Vector3(1.55,0.,2.2),Vector3(1.55,4.3,2.2)],.035,8)
 t.cloth("d9692f").tube(Vector3(1.95,4.12,2.2),.17,.13,.5,Vector3(0.,0.,-PI*.5-.25),12)
 t.cloth("e6dfcc").tube(Vector3(2.38,4.01,2.2),.125,.09,.42,Vector3(0.,0.,-PI*.5-.25),12)
 for p in [Vector3(-1.35,.56,2.3),Vector3(-.82,.56,2.45)]: t.clad("5b7282" if p.z<2.4 else RED,Trim.RUST).tube(p,.27,.27,.86,Vector3.ZERO,14)
 t.solid_box(Vector3(-1.65,-1.,-1.95),Vector3(1.65,2.5,1.95)).solid_box(Vector3(-1.7,0.,1.9),Vector3(-.5,1.,2.75))

# A ranger's hut of the wetlands, under palm thatch.
func fieldhut(t:Trim):
 t.clad(OLD_WOOD,Trim.PLANKS)
 for x in [-1.7,0.,1.7]:
  for z in [-1.4,1.4]: t.slab(Vector3(x-.09,-2.5,z-.09),Vector3(x+.09,.5,z+.09))
 t.clad(WOOD,Trim.PLANKS,true).slab(Vector3(-1.95,.38,-1.55),Vector3(1.95,.50,2.35))
 t.hut(3.4,2.7,.5,2.45,"a8946a",Trim.PLANKS,"a68f5c",Trim.THATCH,1.35,.62)
 t.clad("8f7a4b",Trim.THATCH).beam(Vector3(-2.35,3.86,0.),Vector3(2.35,3.86,0.),.36,.16)
 t.door(Vector3(-.75,.5,1.35),Vector3.BACK,.8,1.75,GREEN).window(Vector3(.75,1.55,1.35),Vector3.BACK,.95,.75,WOOD)
 for s in [-1.,1.]: t.window(Vector3(s*1.7,1.55,0.),Vector3(s,0.,0.),.9,.7,WOOD)
 t.clad(OLD_WOOD,Trim.PLANKS)
 for x in [-1.85,1.85]: t.slab(Vector3(x-.06,-2.,2.22),Vector3(x+.06,1.45,2.34))
 t.railing(Vector3(-1.85,.5,2.28),Vector3(-.3,.5,2.28),.85,.3).railing(Vector3(.9,.5,2.28),Vector3(1.85,.5,2.28),.85,.3)
 t.clad(WOOD,Trim.PLANKS).steps(Vector3(.3,-.1,3.15),Vector3.FORWARD,1.0,3,.19,.27)
 t.solid_box(Vector3(-1.95,-1.,-1.55),Vector3(1.95,.5,2.35)).solid_box(Vector3(-1.7,.5,-1.35),Vector3(1.7,2.7,1.35)).solid_box(Vector3(-2.,2.5,-.8),Vector3(2.,3.6,.8))

# The same on tall legs over the water. Its floor is at y=0.
func stilthut(t:Trim):
 t.clad(OLD_WOOD,Trim.PLANKS)
 for x in [-1.55,0.,1.55]:
  for z in [-1.25,1.25]: t.hold(.6,func(): t.slab(Vector3(x-.11,-7.,z-.11),Vector3(x+.11,-.1,z+.11)))
 for s in [-1.25,1.25]: t.beam(Vector3(-1.5,-2.,s),Vector3(0.,-.25,s),.10).beam(Vector3(1.5,-2.,s),Vector3(0.,-.25,s),.10)
 t.clad(WOOD,Trim.PLANKS,true).slab(Vector3(-1.95,-.12,-1.6),Vector3(1.95,.10,1.6))
 t.hut(2.7,2.1,.1,1.95,"7d8b78",Trim.PLANKS,"a68f5c",Trim.THATCH,1.1,.5)
 t.clad("8f7a4b",Trim.THATCH).beam(Vector3(-1.85,3.10,0.),Vector3(1.85,3.10,0.),.32,.15)
 t.window(Vector3(-.5,1.2,1.05),Vector3.BACK,.9,.7,WOOD).door(Vector3(.75,.1,1.05),Vector3.BACK,.72,1.65,"5a4a38")
 t.door(Vector3(1.35,.1,0.),Vector3.RIGHT,.72,1.65,"5a4a38").window(Vector3(-1.35,1.2,0.),Vector3.LEFT,.8,.66,WOOD)
 t.clad(OLD_WOOD,Trim.PLANKS).railing(Vector3(-1.9,.1,1.55),Vector3(1.9,.1,1.55),.85,.32).railing(Vector3(-1.9,.1,-1.55),Vector3(-1.9,.1,1.55),.85,.32)
 t.cloth("c9b184").tube(Vector3(-1.72,.5,-1.2),.16,.05,.8,Vector3(.5,0.,.3),8)
 t.solid_box(Vector3(-1.95,-.12,-1.6),Vector3(1.95,.10,1.6)).solid_box(Vector3(-1.35,.1,-1.05),Vector3(1.35,2.2,1.05)).solid_box(Vector3(-1.7,2.,-.6),Vector3(1.7,2.9,.6))

# ---- Water works ----

# A length of wall beside the lock: 1.91 long, its foot at y=0 and the coping at 1.25.
func lock(t:Trim):
 t.clad("8b887b",Trim.STONE).slab(Vector3(-.955,-4.,-.41),Vector3(.955,1.0,.41))
 t.clad("b0a98f",Trim.CONCRETE).slab(Vector3(-.97,.99,-.53),Vector3(.97,1.25,.53),.03)
 t.tint(DARK).tube(Vector3(.45,1.37,.12),.09,.08,.26,Vector3.ZERO,12).tube(Vector3(.45,1.51,.12),.13,.12,.05,Vector3.ZERO,12)
 t.cloth("3a3a36").box(Vector3(-.3,.45,.44),Vector3(.14,.9,.08))

func lockhouse(t:Trim):
 t.clad("8b887b",Trim.STONE).slab(Vector3(-.95,-2.5,-1.05),Vector3(.95,1.55,1.05))
 t.clad("b0a98f",Trim.CONCRETE).slab(Vector3(-1.2,1.55,-1.3),Vector3(1.2,1.70,1.3))
 t.clad("c2b896",Trim.PLANKS).slab(Vector3(-.85,1.7,-.95),Vector3(.85,3.35,.95))
 for d in [Vector3.FORWARD,Vector3.BACK]: t.window(Vector3(0.,2.65,d.z*.95),d,1.3,.8,WOOD,2)
 for d in [Vector3.LEFT,Vector3.RIGHT]: t.window(Vector3(d.x*.85,2.65,0.),d,1.45,.8,WOOD,2)
 t.clad("8a5038",Trim.IRON)
 t.hip(1.7,1.9,3.45,.62,.42)
 t.door(Vector3(0.,0.,1.05),Vector3.BACK,.75,1.5,GREEN)
 t.tint(STEEL).railing(Vector3(-1.15,1.7,1.25),Vector3(1.15,1.7,1.25),.7,.3)
 t.rod([Vector3(.7,3.6,-.7),Vector3(.7,5.0,-.7)],.02,5)
 t.solid_box(Vector3(-1.2,-1.,-1.3),Vector3(1.2,1.7,1.3)).solid_box(Vector3(-.9,1.7,-1.),Vector3(.9,3.9,1.))

# A stretch of boardwalk 2.6 metres long that runs along Z. The planks' upper side is at .07.
static func walk(t:Trim,wide:float):
 var big=wide>4.
 var half=wide*.5
 var r=RandomNumberGenerator.new()
 r.seed=int(wide*100.)
 for i in 5:
  var code=["8c7653","7d6a4c","94805f"][r.randi()%3]
  var lean=r.randf_range(-.035,.035)
  t.clad(code,Trim.PLANKS,true).box(Vector3(r.randf_range(-.04,.04),0.,-1.04+i*.52),Vector3(wide+r.randf_range(-.06,.08),.14,.485),Vector3(0.,lean,r.randf_range(-.008,.008)),Vector2.ONE,.014)
 t.clad(OLD_WOOD,Trim.PLANKS)
 for s in ([-1.,0.,1.] if big else [-1.,1.]): t.beam(Vector3(s*half*.82,-.17,-1.3),Vector3(s*half*.82,-.17,1.3),.14,.20)
 for s in [-1.,1.]:
  t.tube(Vector3(s*half*.86,-4.0,0.),.14 if big else .095,.12 if big else .085,7.9,Vector3.ZERO,8)
  if big:
   t.slab(Vector3(s*half-.10,.07,-1.3),Vector3(s*half+.10,.25,1.3))
   t.tint(DARK).tube(Vector3(s*(half-.28),.22,0.),.10,.09,.30,Vector3.ZERO,12).tube(Vector3(s*(half-.28),.39,0.),.15,.14,.06,Vector3.ZERO,12)
   t.cloth("2c2e2d").box(Vector3(s*(half+.12),-.5,0.),Vector3(.14,1.1,.30))
   t.clad(OLD_WOOD,Trim.PLANKS)
  else:
   t.tube(Vector3(s*half*.94,.30,0.),.07,.06,1.1,Vector3.ZERO,8)
   t.cloth("b09a6c").rod([Vector3(s*half*.94,.72,-1.3),Vector3(s*half*.94,.60,-.65),Vector3(s*half*.94,.74,0.),Vector3(s*half*.94,.60,.65),Vector3(s*half*.94,.72,1.3)],.022,5)
   t.clad(OLD_WOOD,Trim.PLANKS)
 t.beam(Vector3(-half*.86,-.38,0.),Vector3(half*.86,-.38,0.),.13,.2).beam(Vector3(-half*.86,-2.2,0.),Vector3(half*.86,-.5,0.),.08)
 t.solid_box(Vector3(-half,-.3,-1.3),Vector3(half,.07,1.3))

# ---- Highlands ----

# A lookout with its floor at 9.5.
func lookout(t:Trim):
 var wood="6d5a45"
 t.clad(wood,Trim.PLANKS)
 var foot=func(x,z,y): return Vector3(x*lerpf(3.1,2.35,y/9.2),y,z*lerpf(2.9,2.15,y/9.2))
 for x in [-1.,1.]:
  for z in [-1.,1.]:
   t.hold(.9,func(): t.beam(foot.call(x,z,-2.5),foot.call(x,z,9.2),.34))
   t.clad(CONCRETE,Trim.CONCRETE).slab(foot.call(x,z,0.)-Vector3(.42,2.,.42),foot.call(x,z,0.)+Vector3(.42,.3,.42),.03).clad(wood,Trim.PLANKS)
   t.solid_box(foot.call(x,z,4.)-Vector3(.35,5.,.35),foot.call(x,z,4.)+Vector3(.35,5.,.35))
 for h in [0.,3.0,6.0]:
  for s in [-1.,1.]:
   t.beam(foot.call(-1.,s,h+.3),foot.call(1.,s,h+3.1),.13).beam(foot.call(1.,s,h+.3),foot.call(-1.,s,h+3.1),.13)
   t.beam(foot.call(s,-1.,h+.3),foot.call(s,1.,h+3.1),.13).beam(foot.call(s,1.,h+.3),foot.call(s,-1.,h+3.1),.13)
   t.beam(foot.call(-1.,s,h+3.1),foot.call(1.,s,h+3.1),.18).beam(foot.call(s,-1.,h+3.1),foot.call(s,1.,h+3.1),.18)
 # Floor, breastwork of boards, and a roof on four posts.
 for x in [-2.6,-.9,.9,2.6]: t.beam(Vector3(x,9.22,-3.2),Vector3(x,9.22,3.2),.16,.24)
 t.clad("8d7350",Trim.PLANKS,true).slab(Vector3(-3.5,9.34,-3.2),Vector3(3.5,9.5,3.2))
 t.clad("84694a",Trim.PLANKS)
 for s in [-1.,1.]:
  for k in 3:
   t.slab(Vector3(-3.45,9.72+k*.30,s*3.14-.03),Vector3(3.45,9.95+k*.30,s*3.14+.03))
   if s<0. or k<9: t.slab(Vector3(s*3.44-.03,9.72+k*.30,-3.1),Vector3(s*3.44+.03,9.95+k*.30,3.1 if s<0. else 1.4))
  for z in [-3.1,0.,3.1]: t.hold(.0 if z==0. else .5,func(): t.slab(Vector3(s*3.4-.08,9.5,z-.08),Vector3(s*3.4+.08,10.62 if z==0. else 12.1,z+.08)))
 t.clad("7d8a7a",Trim.IRON)
 t.hip(6.9,6.3,12.15,1.15,.55)
 # Ladder up through the open corner, a lamp and a radio aerial.
 t.tint(STEEL)
 for z in [1.9,2.45]: t.beam(Vector3(3.62,0.,z),Vector3(3.62,10.3,z),.06)
 for i in 30: t.beam(Vector3(3.62,.35+i*.33,1.9),Vector3(3.62,.35+i*.33,2.45),.035)
 t.rod([Vector3(-2.9,12.4,-2.6),Vector3(-2.9,15.6,-2.6)],.03,6)
 t.tint(DARK).tube(Vector3(0.,10.75,-3.1),.05,.05,.3,Vector3.ZERO,8).tube(Vector3(0.,10.98,-3.2),.24,.20,.30,Vector3(PI*.5,0.,0.),14)
 t.tint(LAMP,true).tube(Vector3(0.,10.98,-3.37),.19,.19,.03,Vector3(PI*.5,0.,0.),14)
 t.solid_box(Vector3(-3.5,9.2,-3.2),Vector3(3.5,9.5,3.2)).solid_box(Vector3(-3.3,12.2,-3.1),Vector3(3.3,12.9,3.1))

func ranger(t:Trim):
 t.clad("8a857a",Trim.STONE).slab(Vector3(-2.85,-2.5,-2.1),Vector3(2.85,.42,2.1))
 t.hut(5.2,3.7,.42,2.75,"b3a68c",Trim.PLASTER,"5f6f6c",Trim.IRON,1.05,.48)
 t.clad("8a857a",Trim.STONE)
 for x in [-2.6,2.6]:
  for z in [-1.85,1.85]: t.slab(Vector3(x-.14,.3,z-.14),Vector3(x+.14,2.75,z+.14))
 t.slab(Vector3(-2.15,.4,.4),Vector3(-1.45,4.45,1.1)).slab(Vector3(-2.22,4.45,.33),Vector3(-1.38,4.6,1.17))
 t.door(Vector3(0.,.42,-1.85),Vector3.FORWARD,1.0,1.95,"4d5f55",Trim.PLANKS,CREAM)
 for x in [-1.6,1.55]: t.window(Vector3(x,1.75,-1.85),Vector3.FORWARD,1.0,.85,CREAM).window(Vector3(x,1.75,1.85),Vector3.BACK,1.0,.85,CREAM)
 for s in [-1.,1.]: t.window(Vector3(s*2.6,1.75,-.2),Vector3(s,0.,0.),1.1,.85,CREAM)
 t.tint("8ff6d7",true).slab(Vector3(1.05,2.42,-1.95),Vector3(1.9,2.60,-1.86))
 # Porch of two posts, a wood pile and a mast.
 t.clad("5f6f6c",Trim.IRON).plate([Vector3(-1.3,2.72,-1.9),Vector3(1.3,2.72,-1.9),Vector3(1.3,2.42,-3.1),Vector3(-1.3,2.42,-3.1)],.05,Vector3(0.,.97,-.24).normalized())
 t.clad(WOOD,Trim.PLANKS)
 for x in [-1.2,1.2]: t.slab(Vector3(x-.06,-1.5,-3.05),Vector3(x+.06,2.42,-2.93))
 t.clad("8a857a",Trim.STONE).slab(Vector3(-1.4,-2.,-3.2),Vector3(1.4,.2,-2.1))
 for i in 12: t.clad(OLD_WOOD,Trim.PLANKS).tube(Vector3(1.0+(i%4)*.30+(.15 if (i/4)%2 else 0.),.56+(i/4)*.25,2.35),.14,.14,.85,Vector3(PI*.5,0.,0.),8)
 t.solid_box(Vector3(-2.85,-2.,-2.1),Vector3(2.85,.42,2.1)).solid_box(Vector3(-2.6,.4,-1.85),Vector3(2.6,2.95,1.85)).solid_box(Vector3(-2.6,2.8,-1.),Vector3(2.6,3.6,1.))

# A deck over the gorge. Its upper side is at 0.
func ledge(t:Trim):
 t.clad(OLD_WOOD,Trim.PLANKS)
 for x in [-2.67,0.,2.67]:
  for z in [-1.81,1.81]: t.hold(.6,func(): t.slab(Vector3(x-.13,-7.,z-.13),Vector3(x+.13,-.2,z+.13)))
  t.beam(Vector3(x,-.25,-2.2),Vector3(x,-.25,2.2),.16,.22)
 for s in [-1.81,1.81]: t.beam(Vector3(-2.6,-2.4,s),Vector3(0.,-.4,s),.11).beam(Vector3(2.6,-2.4,s),Vector3(0.,-.4,s),.11)
 for i in 9: t.clad(["80684a","76603f","8b7453"][i%3],Trim.PLANKS,true).box(Vector3(0.,-.07,-2.0+i*.5),Vector3(6.2+sin(i*2.)*.05,.14,.47),Vector3(0.,sin(i*3.)*.006,0.),Vector2.ONE,.014)
 t.clad(WOOD,Trim.PLANKS).railing(Vector3(-3.0,0.,2.15),Vector3(3.0,0.,2.15),.95,.5).railing(Vector3(-3.0,0.,-2.1),Vector3(-3.0,0.,2.15),.95,.5)
 t.tint(DARK).tube(Vector3(2.42,.09,-1.12),.17,.15,.18,Vector3.ZERO,12)
 t.tint("ffc052",true).tube(Vector3(2.42,.27,-1.12),.11,.09,.18,Vector3.ZERO,12)
 t.solid_box(Vector3(-3.1,-.3,-2.25),Vector3(3.1,0.,2.25))

# Gate of the pass. People stand on its roof at 5.3.
func gatehouse(t:Trim):
 t.clad("86847a",Trim.STONE).box(Vector3(0.,1.0,0.),Vector3(9.5,8.4,9.6),Vector3.ZERO,Vector2(.94,.94),.03)
 t.clad("9d988a",Trim.CONCRETE).slab(Vector3(-4.75,4.94,-4.8),Vector3(4.75,5.30,4.8),.03)
 # Merlons round the edge.
 for i in 5:
  for s in [-1.,1.]:
   var k=-3.9+i*1.95
   t.slab(Vector3(k-.55,5.30,s*4.52-.22),Vector3(k+.55,6.12,s*4.52+.22),.02).slab(Vector3(s*4.47-.22,5.30,k-.55),Vector3(s*4.47+.22,6.12,k+.55),.02)
 for s in [-1.,1.]:
  t.slab(Vector3(-4.68,5.30,s*4.52-.14),Vector3(4.68,5.62,s*4.52+.14)).slab(Vector3(s*4.47-.14,5.30,-4.6),Vector3(s*4.47+.14,5.62,4.6))
 # Firing slits under lintels, steel doors, lamps and a painted band.
 for s in [-1.,1.]:
  for x in [-2.9,2.9]:
   t.tint("121413").slab(Vector3(x-.75,3.15,s*4.45-.10),Vector3(x+.75,3.45,s*4.45+.10))
   t.clad("9d988a",Trim.CONCRETE).slab(Vector3(x-1.0,3.45,s*4.45-.24),Vector3(x+1.0,3.72,s*4.45+.24),.02)
   t.tint("121413").slab(Vector3(s*4.4-.10,3.15,x-.75),Vector3(s*4.4+.10,3.45,x+.75))
   t.clad("9d988a",Trim.CONCRETE).slab(Vector3(s*4.4-.24,3.45,x-1.0),Vector3(s*4.4+.24,3.72,x+1.0),.02)
  t.clad("5f6b66",Trim.RUST).slab(Vector3(-.95,0.,s*4.58-.10),Vector3(.95,2.5,s*4.58+.10))
  t.clad("9d988a",Trim.CONCRETE).slab(Vector3(-1.35,-1.,s*4.58-.16),Vector3(-.95,2.75,s*4.58+.24),.02).slab(Vector3(.95,-1.,s*4.58-.16),Vector3(1.35,2.75,s*4.58+.24),.02).slab(Vector3(-1.45,2.6,s*4.58-.16),Vector3(1.45,3.0,s*4.58+.32),.02)
  t.tint("c8a24a").slab(Vector3(-1.3,2.72,s*4.58+s*.25-.03),Vector3(1.3,2.86,s*4.58+s*.25+.10))
  t.tint(LAMP,true).slab(Vector3(-.16,3.05,s*4.58-.05),Vector3(.16,3.18,s*4.58+.2*s+.05))
 t.clad("8a8f8a",Trim.RUST).slab(Vector3(2.7,5.3,-3.6),Vector3(3.7,5.5,-2.6))
 t.solid_box(Vector3(-4.6,-3.,-4.65),Vector3(4.6,5.3,4.65))
 for s in [-1.,1.]: t.solid_box(Vector3(-4.7,5.3,s*4.52-.22),Vector3(4.7,6.0,s*4.52+.22)).solid_box(Vector3(s*4.47-.22,5.3,-4.7),Vector3(s*4.47+.22,6.0,4.7))

# A length of wall across the pass, 4.3 long and 1.97 tall.
func rampart(t:Trim):
 t.clad("85827a",Trim.STONE).box(Vector3(0.,-.1,0.),Vector3(4.29,3.8,.95),Vector3.ZERO,Vector2(1.,.72),.02)
 t.clad("a39c88",Trim.CONCRETE).slab(Vector3(-2.15,1.78,-.48),Vector3(2.15,1.97,.48),.03)
 t.clad("918d82",Trim.STONE).slab(Vector3(-.36,-2.,.30),Vector3(.36,1.5,.62),.02)

# Staging platform with its upper side at .5.
func platform(t:Trim):
 t.clad("57574f",Trim.RUST)
 for x in [-3.9,0.,3.9]:
  for z in [-2.8,2.8]: t.hold(.6,func(): t.slab(Vector3(x-.16,-5.,z-.16),Vector3(x+.16,.2,z+.16)))
  t.beam(Vector3(x,.10,-3.6),Vector3(x,.10,3.6),.20,.26)
 for s in [-2.8,2.8]: t.beam(Vector3(-3.9,-2.2,s),Vector3(0.,0.,s),.10).beam(Vector3(3.9,-2.2,s),Vector3(0.,0.,s),.10)
 t.clad("8d8a80",Trim.CONCRETE).slab(Vector3(-4.65,.22,-3.7),Vector3(4.65,.5,3.7),.03)
 for z in [-2.9,2.9]: t.cloth("c9a93f").slab(Vector3(-3.7,.5,z-.08),Vector3(3.7,.508,z+.08))
 for x in [-3.7,3.7]: t.slab(Vector3(x-.08,.5,-2.9),Vector3(x+.08,.508,2.9))
 circle(t,.506,1.7,.14,28,"c9a93f",true)
 t.tint(STEEL).railing(Vector3(-4.5,.5,-3.6),Vector3(4.5,.5,-3.6),.9,.9)
 t.clad("8d8a80",Trim.CONCRETE).steps(Vector3(0.,-.1,4.6),Vector3.FORWARD,1.6,3,.2,.3)
 t.solid_box(Vector3(-4.65,-1.,-3.7),Vector3(4.65,.5,3.7))

func dispatch(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-2.25,-2.,-1.8),Vector3(2.25,.20,1.8))
 t.hut(4.1,3.1,.2,2.5,"a99679",Trim.IRON,"65757c",Trim.IRON,.55,.28)
 t.door(Vector3(-1.2,.2,1.55),Vector3.BACK,.85,1.9,"45605c",Trim.PLANKS,CREAM).window(Vector3(.75,1.6,1.55),Vector3.BACK,1.7,.8,CREAM,2)
 for s in [-1.,1.]: t.window(Vector3(s*2.05,1.6,0.),Vector3(s,0.,0.),1.2,.75,CREAM)
 t.clad(WOOD,Trim.PLANKS).slab(Vector3(1.3,.2,1.9),Vector3(2.1,.9,2.6)).slab(Vector3(1.45,.9,2.0),Vector3(2.0,1.35,2.5))
 t.clad("c6c3b8",Trim.RUST).slab(Vector3(-1.9,.9,-1.9),Vector3(-1.0,1.5,-1.55))
 t.tint(STEEL).lattice(Vector3(-1.6,2.6,-.9),Vector3(-1.6,5.2,-.9),.22,8,.03)
 t.solid_box(Vector3(-2.25,-1.,-1.8),Vector3(2.25,.2,1.8)).solid_box(Vector3(-2.05,.2,-1.55),Vector3(2.05,2.8,1.55)).solid_box(Vector3(1.3,.2,1.9),Vector3(2.1,1.2,2.6))

# What the helicopter slings: 1.55 by .91 by 1.22, around its middle.
func payload(t:Trim):
 t.clad("6b7350",Trim.PLANKS).box(Vector3(0.,.02,0.),Vector3(1.50,.80,1.16),Vector3.ZERO,Vector2.ONE,.03)
 t.clad(OLD_WOOD,Trim.PLANKS)
 for z in [-.45,0.,.45]: t.slab(Vector3(-.76,-.455,z-.07),Vector3(.76,-.37,z+.07))
 for x in [-.70,.70]:
  for z in [-.53,.53]: t.slab(Vector3(x-.06,-.38,z-.06),Vector3(x+.06,.43,z+.06))
 t.cloth("c89a42")
 for z in [-.34,.34]: t.slab(Vector3(-.77,.415,z-.05),Vector3(.77,.435,z+.05)).slab(Vector3(-.775,-.40,z-.05),Vector3(-.75,.43,z+.05)).slab(Vector3(.75,-.40,z-.05),Vector3(.775,.43,z+.05))
 t.slab(Vector3(-.05,.425,-.6),Vector3(.05,.445,.6))
 t.tint(DARK).tube(Vector3(0.,.49,0.),.16,.12,.10,Vector3.ZERO,12).tube(Vector3(0.,.58,0.),.05,.05,.12,Vector3.ZERO,8)
 t.tint(CREAM).slab(Vector3(-.3,-.1,.58),Vector3(.3,.2,.592))

func yardlamp(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-.16,-1.5,-.16),Vector3(.16,.16,.16),.02)
 t.tint(STEEL).tube(Vector3(0.,1.15,0.),.05,.04,2.1,Vector3.ZERO,10)
 t.tint(DARK).tube(Vector3(0.,2.20,0.),.06,.14,.08,Vector3.ZERO,12).tube(Vector3(0.,2.45,0.),.15,.04,.07,Vector3.ZERO,12)
 t.tint("ffc044",true).tube(Vector3(0.,2.33,0.),.11,.12,.18,Vector3.ZERO,12)

# A radio mast of the summit, 6.6 metres tall. A lamp goes on top.
func relay(t:Trim):
 t.clad("8d8a80",Trim.CONCRETE).slab(Vector3(-2.65,-3.,-2.57),Vector3(2.65,.56,2.57),.04)
 t.tint("b5aea0").lattice(Vector3(0.,.5,0.),Vector3(0.,6.3,0.),.95,7,.085,.42)
 t.tint(STEEL).tube(Vector3(0.,6.45,0.),.20,.20,.06,Vector3.ZERO,12)
 # Three panel aerials and two dishes.
 for i in 3:
  var a=TAU*i/3.
  var out=Vector3(sin(a),0.,cos(a))
  t.tint("d5d6cd").box(out*.62+Vector3.UP*5.55,Vector3(.34,1.35,.14),Vector3(0.,a,0.))
  t.tint(STEEL).beam(Vector3.UP*5.9,out*.58+Vector3.UP*5.9,.05).beam(Vector3.UP*5.2,out*.58+Vector3.UP*5.2,.05)
 for p in [[Vector3(.52,3.9,.1),PI*.5],[Vector3(-.1,3.2,-.56),PI]]:
  t.tint("d5d6cd").tube(p[0]+Vector3(sin(p[1]),0.,cos(p[1]))*.12,.14,.52,.22,Vector3(PI*.5,p[1],0.),18)
 # Cabinet with vents, cable tray and stays.
 t.clad("86908a",Trim.SHUTTER).slab(Vector3(-1.9,.56,-.55),Vector3(-.9,2.25,.55)).tint(DARK).slab(Vector3(-1.95,2.25,-.6),Vector3(-.85,2.33,.6))
 t.tint("c8a24a").slab(Vector3(-1.5,1.5,.55),Vector3(-1.3,1.7,.56))
 t.tint(STEEL).slab(Vector3(-.9,2.0,-.10),Vector3(-.3,2.08,.10))
 for x in [-1.,1.]:
  for z in [-1.,1.]: t.beam(Vector3(x*2.35,.56,z*2.3),Vector3(x*.3,5.0,z*.3),.022)
 t.railing(Vector3(-2.5,.56,2.45),Vector3(-.6,.56,2.45),.9,.6).railing(Vector3(.6,.56,2.45),Vector3(2.5,.56,2.45),.9,.6)
 t.solid_box(Vector3(-2.65,-2.,-2.57),Vector3(2.65,.56,2.57)).solid_box(Vector3(-.45,.5,-.45),Vector3(.45,6.5,.45)).solid_box(Vector3(-1.9,.5,-.55),Vector3(-.9,2.3,.55))

# The tall mast on the roof of Cloudspire station, 12.8 metres.
func mast(t:Trim):
 t.tint("b0543a").lattice(Vector3.ZERO,Vector3(0.,4.2,0.),1.1,4,.09,.80)
 t.tint("d9d4c6").lattice(Vector3(0.,4.2,0.),Vector3(0.,8.4,0.),.88,5,.08,.74)
 t.tint("b0543a").lattice(Vector3(0.,8.4,0.),Vector3(0.,12.4,0.),.65,6,.07,.5)
 t.tint(STEEL).rod([Vector3(0.,12.3,0.),Vector3(0.,12.8,0.)],.05,8)
 for p in [[9.6,.3,.85],[9.2,2.5,.65],[7.4,4.3,.75],[5.6,1.4,.55]]:
  var out=Vector3(sin(p[1]),0.,cos(p[1]))
  t.tint("d5d2c4").tube(Vector3.UP*p[0]+out*.62,p[2]*.25,p[2],.34,Vector3(PI*.5,p[1],0.),22)
  t.tint(STEEL).rod([Vector3.UP*p[0]+out*.5,Vector3.UP*p[0]+out*1.2],.03,6).ball(Vector3.UP*p[0]+out*1.2,Vector3.ONE*.08)
 t.solid_box(Vector3(-.5,0.,-.5),Vector3(.5,12.4,.5))

# ---- Harbour ----

# A portal crane 16 metres wide. People stand on its beam at 15.76.
func crane(t:Trim):
 var paint="b9743a"
 for s in [-1.,1.]:
  t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(s*6.-.8,-4.,-2.6),Vector3(s*6.+.8,.35,2.6),.04)
  t.tint(paint)
  for z in [-1.,1.]: t.lattice(Vector3(s*6.,.35,z*2.1),Vector3(s*6.,14.9,z*.75),.62,11,.10)
  for h in [[3.5,1.75],[7.,1.45],[10.5,1.1]]: t.beam(Vector3(s*6.,h[0],-h[1]),Vector3(s*6.,h[0],h[1]),.20)
  t.solid_box(Vector3(s*6.-.45,0.,-2.3),Vector3(s*6.+.45,15.,-.6)).solid_box(Vector3(s*6.-.45,0.,.6),Vector3(s*6.+.45,15.,2.3))
  t.tint("2c3030")
  for z in [-1.9,1.9]: t.tube(Vector3(s*6.,.50,z),.34,.34,.3,Vector3(0.,0.,PI*.5),16)
 # Two box girders with a walkway between rails.
 t.clad(paint,Trim.RUST)
 for z in [-.85,.85]: t.slab(Vector3(-8.,14.9,z-.28),Vector3(8.,15.62,z+.28),.03)
 t.clad("7c7f78",Trim.SHUTTER,true).slab(Vector3(-8.,15.60,-1.15),Vector3(8.,15.76,1.15))
 t.tint("c9a93f").railing(Vector3(-7.95,15.76,-1.1),Vector3(7.95,15.76,-1.1),1.0,1.1).railing(Vector3(-7.95,15.76,1.1),Vector3(7.95,15.76,1.1),1.0,1.1)
 t.railing(Vector3(-7.95,15.76,-1.1),Vector3(-7.95,15.76,1.1),1.0,.9).railing(Vector3(7.95,15.76,-1.1),Vector3(7.95,15.76,1.1),1.0,.9)
 # Trolley, cable and hook, cab, and a machine house at the end.
 t.tint(DARK).slab(Vector3(1.5,14.45,-.8),Vector3(3.0,14.92,.8),.02)
 for z in [-.2,.2]: t.rod([Vector3(2.25,14.5,z),Vector3(2.25,8.6,z)],.03,5)
 t.tint("c9a93f").box(Vector3(2.25,8.3,0.),Vector3(.5,.7,.6)).tint(DARK).rod([Vector3(2.25,8.,0.),Vector3(2.25,7.6,0.),Vector3(2.45,7.45,0.),Vector3(2.5,7.65,0.)],.06,8)
 t.clad("c2b9a2",Trim.RUST).slab(Vector3(-5.2,12.2,.9),Vector3(-3.2,14.3,2.7),.03)
 for d in [Vector3.LEFT,Vector3.RIGHT]: t.window(Vector3(-4.2+d.x,13.35,1.8),d,1.4,1.1,DARK)
 t.window(Vector3(-4.2,13.35,2.7),Vector3.BACK,1.6,1.1,DARK)
 t.tint(paint).beam(Vector3(-4.2,14.3,1.6),Vector3(-4.2,14.95,1.0),.18)
 t.tint(STEEL)
 for z in [-.25,.25]: t.beam(Vector3(6.55,.3,z),Vector3(6.55,15.9,z),.06)
 for i in 46: t.beam(Vector3(6.55,.5+i*.34,-.25),Vector3(6.55,.5+i*.34,.25),.035)
 t.tint("ff5a3a",true)
 for x in [-7.8,7.8]: t.tube(Vector3(x,16.95,0.),.09,.07,.16,Vector3.ZERO,10)
 t.tint(STEEL)
 for x in [-7.8,7.8]: t.rod([Vector3(x,15.76,0.),Vector3(x,16.87,0.)],.03,6)
 t.solid_box(Vector3(-8.,14.9,-1.15),Vector3(8.,15.76,1.15)).solid_box(Vector3(-5.2,12.2,.9),Vector3(-3.2,14.3,2.7))

# A channel mark. The water line is at y=0 and a lamp goes on top at 1.67.
func buoy(t:Trim):
 t.clad("a04c33",Trim.RUST).tube(Vector3(0.,-.05,0.),.72,.80,.56,Vector3.ZERO,20).tube(Vector3(0.,.33,0.),.80,.40,.22,Vector3.ZERO,20)
 t.tint("2c3030").tube(Vector3(0.,.20,0.),.83,.83,.09,Vector3.ZERO,20)
 t.tint("c8743f")
 for i in 4:
  var a=TAU*(i+.5)/4.
  t.rod([Vector3(cos(a)*.42,.40,sin(a)*.42),Vector3(cos(a)*.16,1.34,sin(a)*.16)],.03,6)
 for h in [[.75,.33],[1.05,.25]]:
  for i in 4: t.beam(Vector3(cos(TAU*(i+.5)/4.)*h[1],h[0],sin(TAU*(i+.5)/4.)*h[1]),Vector3(cos(TAU*(i+1.5)/4.)*h[1],h[0],sin(TAU*(i+1.5)/4.)*h[1]),.03)
 t.tint(CREAM).box(Vector3(0.,.92,.27),Vector3(.30,.26,.02),Vector3(-.26,0.,0.),Vector2.ONE,0.)
 t.tint("3a3f3d").tube(Vector3(0.,1.39,0.),.24,.22,.10,Vector3.ZERO,14)

# ---- The first three islands ----

func lighthouse(t:Trim):
 t.clad("8a857a",Trim.STONE).tube(Vector3(0.,-.55,0.),1.34,1.24,1.9,Vector3.ZERO,24)
 var low=.98
 for i in 4:
  var high=low-.085
  t.clad("dfd6c2" if i%2==0 else "a5442f",Trim.PLASTER).tube(Vector3(0.,1.03+i*1.25,0.),low,high,1.27,Vector3.ZERO,24)
  low=high
 t.door(Vector3(0.,.4,.95),Vector3.BACK,.62,1.35,GREEN,Trim.PLANKS,CREAM)
 t.clad("8a857a",Trim.STONE).slab(Vector3(-.5,-1.,1.0),Vector3(.5,.4,1.55)).slab(Vector3(-.5,-1.,1.5),Vector3(.5,.2,1.85))
 for p in [[2.55,.3],[3.9,2.4],[4.9,4.2]]:
  var out=Vector3(sin(p[1]),0.,cos(p[1]))
  var r=.98-.068*p[0]
  t.tint("18323d").box(out*r+Vector3.UP*p[0],Vector3(.24,.40,.10),Vector3(0.,p[1],0.),Vector2.ONE,0.)
  t.tint(CREAM).box(out*(r+.02)+Vector3.UP*(p[0]-.24),Vector3(.36,.06,.16),Vector3(0.,p[1],0.),Vector2.ONE,0.)
 # Gallery, lantern and cap.
 t.clad(CREAM,Trim.PLASTER).tube(Vector3(0.,5.32,0.),.64,1.02,.20,Vector3.ZERO,24)
 t.tint("303a39").tube(Vector3(0.,5.46,0.),1.10,1.10,.09,Vector3.ZERO,28)
 for i in 14:
  var a=TAU*i/14.
  var b=TAU*(i+1)/14.
  var p=Vector3(cos(a)*1.05,5.5,sin(a)*1.05)
  var q=Vector3(cos(b)*1.05,5.5,sin(b)*1.05)
  t.beam(p,p+Vector3.UP*.62,.028).beam(p+Vector3.UP*.62,q+Vector3.UP*.62,.035).beam(p+Vector3.UP*.33,q+Vector3.UP*.33,.02)
 t.tube(Vector3(0.,5.62,0.),.56,.56,.26,Vector3.ZERO,20)
 t.tint("ffe1a2",true).tube(Vector3(0.,6.15,0.),.27,.27,.66,Vector3.ZERO,16)
 t.tint("303a39")
 for i in 8:
  var a=TAU*i/8.
  t.beam(Vector3(cos(a)*.52,5.7,sin(a)*.52),Vector3(cos(a)*.52,6.6,sin(a)*.52),.045)
 t.tube(Vector3(0.,6.62,0.),.62,.62,.08,Vector3.ZERO,20)
 t.clad("8a3e30",Trim.RUST).tube(Vector3(0.,6.90,0.),.68,.12,.50,Vector3.ZERO,20)
 t.tint("303a39").ball(Vector3(0.,7.22,0.),Vector3.ONE*.13).rod([Vector3(0.,7.25,0.),Vector3(0.,7.9,0.)],.018,5)
 t.solid_box(Vector3(-1.1,-1.,-1.1),Vector3(1.1,.4,1.1)).solid_box(Vector3(-.8,.3,-.8),Vector3(.8,5.5,.8)).solid_box(Vector3(-.55,5.4,-.55),Vector3(.55,7.1,.55))

func boathouse(t:Trim):
 t.clad("59473a",Trim.PLANKS)
 for x in [-1.3,0.,1.3,2.8,4.1]:
  for z in [-.98,.98]: t.tube(Vector3(x,-1.6,z),.10,.09,4.6,Vector3.ZERO,8)
 for i in 7: t.clad(["8c7251","80694a","957c5a"][i%3],Trim.PLANKS).box(Vector3(-1.38+i*.47,.72,0.),Vector3(.44,.14,2.5),Vector3(0.,sin(i*2.)*.01,0.),Vector2.ONE,.012)
 for i in 6: t.clad(["9d8059","8c7251","a58a63"][i%3],Trim.PLANKS).box(Vector3(1.88+i*.47,.72,0.),Vector3(.44,.14,2.1),Vector3(0.,sin(i*3.)*.015,0.),Vector2.ONE,.012)
 t.frame=Transform3D(Basis.IDENTITY,Vector3(-.02,0.,0.))
 t.hut(2.75,2.1,.79,2.75,"7f8f7c",Trim.PLANKS,"8a5038",Trim.IRON,.85,.28)
 t.frame=Transform3D.IDENTITY
 t.clad("45564c",Trim.PLANKS).slab(Vector3(1.355,.79,-.72),Vector3(1.40,2.35,.72))
 t.clad(CREAM,Trim.PLANKS)
 for s in [-1.,1.]:
  t.slab(Vector3(1.35,.79,s*.78-.06),Vector3(1.43,2.47,s*.78+.06))
  t.beam(Vector3(1.42,.90,s*.66),Vector3(1.42,2.25,s*.06),.07,.03)
 t.slab(Vector3(1.35,2.35,-.84),Vector3(1.43,2.47,.84)).slab(Vector3(1.40,.8,-.02),Vector3(1.42,2.35,.02))
 for s in [-1.,1.]: t.window(Vector3(-.1,1.85,s*1.05),Vector3(0.,0.,s),.95,.68,CREAM)
 t.cloth("b9503c")
 for i in 14:
  var a=TAU*i/14.
  t.cloth("b9503c" if (i/2)%2 else "e6dfcc").box(Vector3(.78,1.75+sin(a)*.24,1.10)+Vector3(cos(a)*.24,0.,0.),Vector3(.11,.10,.08),Vector3(0.,0.,a+PI*.5))
 t.clad(WOOD,Trim.PLANKS)
 for k in 2: t.beam(Vector3(-1.1+k*.16,.85,1.12),Vector3(-1.0+k*.2,2.6,1.10),.05)
 t.tint(DARK)
 for x in [2.6,4.1]: t.tube(Vector3(x,.90,.9),.07,.06,.24,Vector3.ZERO,10)
 t.cloth("c9b184").tube(Vector3(3.3,.84,-.72),.24,.20,.10,Vector3.ZERO,16)
 t.solid_box(Vector3(-1.6,-.2,-1.25),Vector3(4.45,.79,1.25)).solid_box(Vector3(-1.4,.7,-1.05),Vector3(1.38,2.9,1.05)).solid_box(Vector3(-1.5,2.8,-.5),Vector3(1.5,3.5,.5))

func radar(t:Trim):
 t.clad("85827a",Trim.CONCRETE).slab(Vector3(-1.25,-2.,-1.12),Vector3(1.25,.36,1.12),.03)
 t.clad("84907f",Trim.SHUTTER).slab(Vector3(-.95,.36,-.85),Vector3(.95,2.25,.85))
 t.clad("6c7468",Trim.RUST).slab(Vector3(-1.02,2.25,-.92),Vector3(1.02,2.38,.92),.02)
 t.door(Vector3(-.4,.36,.85),Vector3.BACK,.68,1.6,"5b6a5e",Trim.SHUTTER).window(Vector3(.45,1.55,.85),Vector3.BACK,.6,.45)
 t.tint(DARK)
 for i in 5: t.slab(Vector3(.95,.8+i*.14,-.45),Vector3(.975,.88+i*.14,.35))
 t.tint("4a5554").tube(Vector3(0.,2.72,0.),.24,.18,.70,Vector3.ZERO,16).tube(Vector3(0.,3.12,0.),.30,.30,.14,Vector3.ZERO,18).box(Vector3(0.,3.28,-.12),Vector3(.5,.26,.5))
 # A bent mesh dish on ribs, its feed horn in front.
 for i in 9:
  var x=-1.5+i*.375
  var back=.16*x*x
  t.tint("8f9a8c").rod([Vector3(x,3.14,back+.16),Vector3(x,3.55,back),Vector3(x,4.0,back+.02),Vector3(x,4.4,back+.18)],.022,5)
 for h in [[3.14,.16],[3.35,.07],[3.55,0.],[3.78,0.],[4.0,.02],[4.2,.09],[4.4,.18]]:
  var path=[]
  for i in 9: path.append(Vector3(-1.5+i*.375,h[0],.16*pow(-1.5+i*.375,2)+h[1]))
  t.rod(path,.018,4)
 t.tint("4a5554").beam(Vector3(0.,3.3,0.),Vector3(0.,3.75,-.02),.14).rod([Vector3(0.,3.25,.1),Vector3(0.,3.4,.9)],.03,6).box(Vector3(0.,3.5,.95),Vector3(.30,.22,.18),Vector3(-.3,0.,0.))
 t.tint("ff9d51",true).tube(Vector3(0.,4.5,.18),.06,.05,.12,Vector3.ZERO,10)
 t.solid_box(Vector3(-1.25,-1.,-1.12),Vector3(1.25,.36,1.12)).solid_box(Vector3(-.95,.3,-.85),Vector3(.95,2.38,.85)).solid_box(Vector3(-1.5,3.1,-.1),Vector3(1.5,4.4,.5))

# ---- The city square ----

func planter(t:Trim):
 t.clad("a8a292",Trim.STONE).slab(Vector3(-2.15,-.6,-1.34),Vector3(2.15,.50,1.34)).clad("b9b3a2",Trim.CONCRETE)
 for s in [-1.,1.]: t.slab(Vector3(-2.22,.50,s*1.25-.17),Vector3(2.22,.62,s*1.25+.17),.02).slab(Vector3(s*2.05-.17,.50,-1.1),Vector3(s*2.05+.17,.62,1.1),.02)
 t.clad("4a3c30",Trim.GRAVEL).slab(Vector3(-1.9,.3,-1.1),Vector3(1.9,.52,1.1))
 t.solid_box(Vector3(-2.2,-.6,-1.4),Vector3(2.2,.62,1.4))

func bollard(t:Trim):
 t.tint("3f4645").tube(Vector3(0.,.40,0.),.12,.10,.86,Vector3.ZERO,14).tube(Vector3(0.,.04,0.),.18,.15,.10,Vector3.ZERO,14).tube(Vector3(0.,.94,0.),.13,.08,.06,Vector3.ZERO,14)
 t.tint(LAMP,true).tube(Vector3(0.,.86,0.),.105,.105,.10,Vector3.ZERO,14)

# The arm points along +X.
func streetlamp(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).tube(Vector3(0.,-.15,0.),.22,.20,.6,Vector3.ZERO,12)
 t.tint("4d5552").tube(Vector3(0.,.42,0.),.12,.09,.6,Vector3.ZERO,12).tube(Vector3(0.,1.95,0.),.075,.055,2.7,Vector3.ZERO,12)
 t.rod([Vector3(0.,3.25,0.),Vector3(.06,3.55,0.),Vector3(.30,3.72,0.),Vector3(.72,3.72,0.)],.04,8)
 t.box(Vector3(.90,3.70,0.),Vector3(.62,.10,.24),Vector3(0.,0.,-.05),Vector2(.8,.8))
 t.tint("ffe9c4",true).box(Vector3(.92,3.645,0.),Vector3(.46,.03,.17),Vector3(0.,0.,-.05),Vector2.ONE,0.)
 t.solid_box(Vector3(-.12,-.3,-.12),Vector3(.12,3.5,.12))

func bench(t:Trim):
 t.tint("3f4645")
 for z in [-.85,.85]: t.slab(Vector3(-.26,0.,z-.04),Vector3(.24,.05,z+.04)).slab(Vector3(-.20,0.,z-.03),Vector3(-.14,.44,z+.03)).slab(Vector3(.14,0.,z-.03),Vector3(.20,.44,z+.03)).beam(Vector3(-.20,.44,z),Vector3(-.34,.92,z),.05)
 t.clad("8c6a48",Trim.PLANKS)
 for i in 4: t.slab(Vector3(-.22+i*.12,.43,-1.05),Vector3(-.12+i*.12,.47,1.05))
 for i in 3: t.beam(Vector3(-.235-i*.04,.58+i*.14,-1.05),Vector3(-.235-i*.04,.58+i*.14,1.05),.03,.11)

# ---- What is left of a building ----

# A heap that fills ten by ten metres. demolition.gd stretches it over the ground plan.
func mound(t:Trim,rng:RandomNumberGenerator,reach:float,high:float,code:String,layer:int,parts:int):
 var at={}
 for z in parts+1:
  for x in parts+1:
   var p=Vector2(x,z)/parts*2.-Vector2.ONE
   var r=p.length()
   var y=high*maxf(0.,1.-pow(r,1.7))*(.55+.45*sin(p.x*4.1+p.y*2.3+high)*cos(p.y*3.7-p.x))+rng.randf_range(-.16,.20)*high*(1.-r*.5)
   if r>.96: y=-.7
   var loose=.28/parts if x%parts and z%parts else 0.
   at[Vector2i(x,z)]=Vector3((p.x+rng.randf_range(-loose,loose)*2.)*reach,y,(p.y+rng.randf_range(-loose,loose)*2.)*reach)
 for z in parts:
  for x in parts:
   var c=[at[Vector2i(x,z)],at[Vector2i(x+1,z)],at[Vector2i(x+1,z+1)],at[Vector2i(x,z+1)]]
   var shade=rng.randf_range(.70,1.15)
   t.clad(Color(code).darkened(maxf(0.,1.-shade)).lightened(maxf(0.,shade-1.)).to_html(false),layer)
   t.face([c[0],c[1],c[2]],Vector3.UP)
   t.face([c[0],c[2],c[3]],Vector3.UP)

# A broken slab of wall, lying as it fell.
func shard(t:Trim,rng:RandomNumberGenerator,p:Vector3,size:float,thick:float,tilt:float):
 var out=Vector3.UP.rotated(Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU),rng.randf_range(.1,tilt))
 var side=out.cross(Vector3.FORWARD).normalized()
 var up=side.cross(out)
 var outline=[]
 var n=rng.randi_range(4,6)
 for i in n:
  var a=TAU*(i+rng.randf_range(-.25,.25))/n
  outline.append(p+(side*cos(a)*1.25+up*sin(a))*size*rng.randf_range(.72,1.1))
 t.plate(outline,thick,out)

# What still stands of a corner: two lengths of wall with a torn top edge.
func stump(t:Trim,rng:RandomNumberGenerator,x:float,z:float,tall:float,paint:Callable,thick=.24):
 for along_x in [true,false]:
  var run=rng.randf_range(1.5,3.4)
  var sx=-signf(x)
  var sz=-signf(z)
  var dir=Vector3(sx,0.,0.) if along_x else Vector3(0.,0.,sz)
  var out=Vector3(0.,0.,-sz) if along_x else Vector3(-sx,0.,0.)
  var base=Vector3(x,-.8,z)
  var parts=5
  var line=[]
  for i in parts+1: line.append(maxf(.25,tall*(1.-pow(i/float(parts),1.3)*.85)+rng.randf_range(-.28,.28)))
  for i in parts:
   paint.call()
   var a=base+dir*run*i/parts
   var b=base+dir*run*(i+1.)/parts
   t.plate([a,b,b+Vector3.UP*(line[i+1]+.8),a+Vector3.UP*(line[i]+.8)],thick,out)

func wreckage(t:Trim,start:int,light:bool):
 var rng=RandomNumberGenerator.new()
 rng.seed=start
 var inside=func(r:float) -> Vector3:
  var d=Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*r
  return Vector3(d.x,1.05*maxf(0.,1.-pow(d.length()/5.3,1.7)),d.y)
 mound(t,rng,5.3,1.05 if light else 1.5,"6f6658" if light else "7d7468",Trim.GRAVEL if light else Trim.STONE,11)
 var own=func(): t.own(rng.randf_range(.46,.80))
 for x in [-4.7,4.7]:
  for z in [-4.7,4.7]: stump(t,rng,x,z,rng.randf_range(.9,2.5)*(.6 if light else 1.),own,.10 if light else .24)
 if light:
  # Bent sheets and boards.
  for i in 17:
   t.clad(["8c8f89","80624b","9a958a"][i%3],[Trim.IRON,Trim.RUST,Trim.IRON][i%3])
   var p=inside.call(4.3)+Vector3.UP*rng.randf_range(.12,.55)
   var out=Vector3.UP.rotated(Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU),rng.randf_range(.1,.75))
   var side=out.cross(Vector3.FORWARD).normalized()
   var up=side.cross(out)
   side=side.rotated(out,rng.randf()*TAU)
   up=up.rotated(out,0.)
   up=side.cross(out)
   var w=rng.randf_range(.45,.7)
   var l=rng.randf_range(.9,1.7)
   var fold=out*rng.randf_range(.1,.5)
   t.plate([p-side*w-up*l,p+side*w-up*l,p+side*w,p-side*w],.02,out)
   t.plate([p-side*w,p+side*w,p+side*w+up*l+fold,p-side*w+up*l+fold],.02,(out-up*fold.length()/l).normalized())
 else:
  for i in 20:
   if i%3==2: t.clad("8f6a55",Trim.BRICK)
   else: own.call()
   shard(t,rng,inside.call(4.6)+Vector3.UP*rng.randf_range(.0,.45),rng.randf_range(.45,1.15),rng.randf_range(.16,.26),.85)
  # Twisted reinforcement.
  t.tint("4a3a2e")
  for i in 9:
   var p=inside.call(4.)
   var lean=Vector3(rng.randf_range(-.7,.7),0.,rng.randf_range(-.7,.7))
   t.rod([p,p+Vector3.UP*.8+lean*.4,p+Vector3.UP*1.2+lean*1.5],.014,5)
 # Rafters and posts.
 for i in 15 if light else 11:
  t.clad(["65523d","4c3d2e","7a6044"][i%3],Trim.PLANKS)
  var p=inside.call(4.2)+Vector3.UP*.1
  var way=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)+Vector3.UP*rng.randf_range(-.06,.62)
  var long=rng.randf_range(1.4,3.6)
  t.beam(p-way.normalized()*long*.35,p+way.normalized()*long*.65,rng.randf_range(.09,.17),-1.,.01)
 # Loose bricks or splinters, also round the edge.
 for i in 85:
  t.clad(["8f5a45","9a9286","7c5040","a59b8c"][i%4] if not light else ["6b5945","57493a","8c8f89","7a6044"][i%4],Trim.BRICK if i%2==0 and not light else Trim.CONCRETE if not light else Trim.PLANKS)
  var p=inside.call(6.1)+Vector3.UP*rng.randf_range(.02,.10)
  var s=rng.randf_range(.10,.30)
  t.box(p,Vector3(s*rng.randf_range(1.,2.4),s*rng.randf_range(.5,1.),s*rng.randf_range(.8,1.4)),Vector3(rng.randf_range(-.7,.7),rng.randf()*TAU,rng.randf_range(-.7,.7)),Vector2.ONE,.008)

func rubble(t:Trim): wreckage(t,71,false)
func rubble_b(t:Trim): wreckage(t,1204,false)
func rubble_light(t:Trim): wreckage(t,388,true)

# Two or three barrows of broken wall, under a hole.
func spill(t:Trim):
 var rng=RandomNumberGenerator.new()
 rng.seed=97
 mound(t,rng,1.05,.34,"7d7468",Trim.STONE,6)
 for i in 6:
  t.own(rng.randf_range(.46,.80))
  var d=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.1,.8)
  shard(t,rng,Vector3(d.x,.30-d.length()*.2,d.y),rng.randf_range(.14,.36),.12,.9)
 for i in 26:
  t.clad(["8f5a45","9a9286","7c5040","a59b8c"][i%4],Trim.BRICK if i%2 else Trim.CONCRETE)
  var d=Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*1.7
  var s=rng.randf_range(.07,.17)
  t.box(Vector3(d.x,maxf(.03,.30-d.length()*.24),d.y),Vector3(s*rng.randf_range(1.,2.2),s*.6,s),Vector3(rng.randf_range(-.6,.6),rng.randf()*TAU,rng.randf_range(-.6,.6)),Vector2.ONE,.006)
