extends RefCounted
# Meshes for the two things the pilot rides astride: the quiet dirt bike and the jet ski.
# Front is -Z. The bike's tyres rest on y=0, and the jet ski's waterline is y=0.
const Kit=preload("res://hostile_kit.gd")
const Figures=preload("res://people.gd")
const BLACK="171918"
const STEEL="2f3433"
const PALE="8f9690"
const GREEN="4c5a3c"
const SAND="8d7d57"
const CLOTH="1d1f1e"
const GOLD="b98a34"
const LAMP="ffe9bd"
const MINT="5fe0bd"
# mount: the steering head. rake: the line the bars turn about. fore, aft: the two axles of the bike.
# seat, pegs, grips: where the rider sits, stands and holds on, pegs and grips on the right side.
# lean: how far forward the rider bends. half: how far from the middle the hull feels the waves.
const SHAPES={
 "moth":{"long":1.80,"wide":.62,"belt":.85,"tall":1.0,"front":-.5,"axle":.62,"r":.30,"tyre":.11,"fork":true,
  "mount":Vector3(0.,.80,-.42),"rake":Vector3(0.,.50,.20),"fore":Vector3(0.,.30,-.62),"aft":Vector3(0.,.30,.62),
  "seat":Vector3(0.,.83,.12),"pegs":Vector3(.17,.33,.08),"grips":Vector3(.31,1.02,-.34),"lean":.40,"helm":Vector3.ZERO,"eye":Vector3(0.,1.52,-.16)},
 "tern":{"long":2.90,"wide":1.06,"belt":.45,"tall":.78,"front":-.5,"fork":true,
  "mount":Vector3(0.,.68,-.50),"rake":Vector3(0.,.50,.16),"seat":Vector3(0.,.64,.16),"pegs":Vector3(.29,.09,.02),"grips":Vector3(.30,.85,-.32),"lean":.36,
  "helm":Vector3.ZERO,"half":Vector2(1.05,.42),"racks":[Vector3(-.25,.325,1.20),Vector3(0.,.325,1.20),Vector3(.25,.325,1.20)],"eye":Vector3(0.,1.36,-.12)}
}
var meshes={}

func mesh(id:String,part:String) -> ArrayMesh:
 var key=id+part
 if not meshes.has(key):
  var f=Kit.Forge.new()
  call(part if part in ["rider","mine"] else id+"_"+part,f,SHAPES[id])
  meshes[key]=f.commit()
 return meshes[key]

# ---- Small tools ----

static func rod(f,from:Vector3,to:Vector3,r:float,sides=7): f.tube((from+to)*.5,r,r,from.distance_to(to),Basis(Quaternion(Vector3.UP,from.direction_to(to))).get_euler(),sides)

# A ring of round section about the x axis, such as a tyre or a rim.
static func hoop(f,r:float,thick:Vector2,around=28,sides=10):
 var rows=[]
 for i in around+1:
  var a=TAU*(i%around)/around
  var out=Vector3(0.,sin(a),cos(a))
  rows.append(f.ring(out*r,Vector3.RIGHT,out,thick,sides))
 f.skin(rows)

# The same outline on both sides, with a soft edge: a fairing or a side panel.
static func plate(f,outline:Array,x:float,thick:float,tilt=0.):
 for side in [-1.,1.]:
  var before:Transform3D=f.frame
  f.frame=before*Transform3D(Basis(Vector3.BACK,side*-tilt),Vector3(side*x,0.,0.))
  f.prism(outline,thick,thick,.018)
  f.frame=before

# ---- The dirt bike ----

func moth_body(f,s:Dictionary):
 # Twin spars from the steering head to the swing arm, and a cradle under the motor.
 f.tint(PALE)
 for side in [-1.,1.]:
  f.limb([Vector3(side*.045,.76,-.40),Vector3(side*.105,.72,-.24),Vector3(side*.125,.60,-.02),Vector3(side*.115,.44,.15)],[Vector2(.022,.050),Vector2(.020,.048),Vector2(.020,.044),Vector2(.022,.046)],8)
  rod(f,Vector3(side*.05,.68,-.40),Vector3(side*.09,.30,-.20),.020)
  rod(f,Vector3(side*.09,.30,-.20),Vector3(side*.09,.28,.14),.020)
  rod(f,Vector3(side*.10,.66,.06),Vector3(side*.075,.80,.52),.017)
  rod(f,Vector3(side*.11,.46,.14),Vector3(side*.075,.78,.46),.015)
 f.tube(Vector3(0.,.79,-.415),.046,.046,.17,Vector3(.38,0.,0.),12)
 # A ribbed battery between the spars, and the motor behind it.
 f.tint(BLACK).box(Vector3(0.,.545,-.12),Vector3(.20,.38,.30),Vector3(.10,0.,0.),Vector2(.94,.92))
 f.tint(STEEL)
 for i in 6: f.box(Vector3(0.,.40+i*.056,-.125),Vector3(.222,.020,.31),Vector3(.10,0.,0.),Vector2.ONE,.008)
 f.tint(MINT,true).box(Vector3(.113,.635,-.20),Vector3(.006,.014,.060),Vector3(.10,0.,0.))
 f.tint(STEEL).tube(Vector3(0.,.395,.10),.112,.112,.19,Vector3(0.,0.,PI*.5),20)
 f.tint(PALE)
 for side in [-1.,1.]:
  f.tube(Vector3(side*.100,.395,.10),.082,.070,.022,Vector3(0.,0.,-side*PI*.5),18)
  for k in 5: f.tube(Vector3(side*.113,.395+sin(TAU*k/5.)*.052,.10+cos(TAU*k/5.)*.052),.009,.009,.012,Vector3(0.,0.,PI*.5),6)
 f.cloth(BLACK).limb([Vector3(.06,.70,-.28),Vector3(.13,.58,-.10),Vector3(.10,.46,.08)],[.012,.012,.012],6)
 # Skid plate, swing arm, belt and shock absorber.
 f.tint(PALE).box(Vector3(0.,.262,-.03),Vector3(.20,.016,.36),Vector3.ZERO,Vector2.ONE,.006).box(Vector3(0.,.315,-.235),Vector3(.19,.016,.13),Vector3(-.95,0.,0.),Vector2.ONE,.006)
 f.tint(STEEL)
 for side in [-1.,1.]: f.limb([Vector3(side*.075,.415,.16),Vector3(side*.095,.385,.34),Vector3(side*.092,.305,.64)],[Vector2(.018,.038),Vector2(.017,.036),Vector2(.014,.026)],8)
 f.box(Vector3(0.,.385,.30),Vector3(.17,.05,.05))
 f.cloth(BLACK).box(Vector3(-.062,.425,.37),Vector3(.016,.014,.50),Vector3(.17,0.,0.),Vector2.ONE,.004).box(Vector3(-.062,.300,.37),Vector3(.016,.014,.50),Vector3(.02,0.,0.),Vector2.ONE,.004)
 f.tint(GOLD)
 rod(f,Vector3(.02,.70,.11),Vector3(.02,.42,.25),.020,10)
 f.tint(PALE)
 for i in 7: f.tube(Vector3(.02,.665-i*.030,.128+i*.0152),.036,.036,.010,Vector3(-.47,0.,0.),12)
 # Side panels, a narrow tank cover and the long seat.
 f.tint(GREEN)
 plate(f,[Vector2(-.47,.72),Vector2(-.41,.87),Vector2(-.12,.89),Vector2(-.02,.78),Vector2(-.10,.66),Vector2(-.30,.58)],.128,.022,.10)
 plate(f,[Vector2(.10,.66),Vector2(.06,.77),Vector2(.40,.81),Vector2(.66,.88),Vector2(.62,.80),Vector2(.34,.64)],.098,.018,.06)
 f.tint(SAND)
 plate(f,[Vector2(-.42,.765),Vector2(-.39,.835),Vector2(-.18,.85),Vector2(-.12,.775)],.146,.012,.10)
 f.tint(GREEN).limb([Vector3(0.,.84,-.40),Vector3(0.,.885,-.30),Vector3(0.,.885,-.16),Vector3(0.,.850,-.04)],[Vector2(.060,.040),Vector2(.100,.046),Vector2(.105,.045),Vector2(.085,.035)],14)
 f.cloth(CLOTH).limb([Vector3(0.,.868,-.20),Vector3(0.,.848,-.06),Vector3(0.,.826,.12),Vector3(0.,.836,.34),Vector3(0.,.866,.54)],[Vector2(.060,.026),Vector2(.085,.034),Vector2(.100,.038),Vector2(.095,.036),Vector2(.070,.024)],14)
 f.cloth("2c2f2c").box(Vector3(0.,.866,.22),Vector3(.13,.006,.30),Vector3(-.04,0.,0.),Vector2.ONE,.003)
 # Rear guard with its lamp, a tool roll and the pegs.
 f.tint(GREEN).limb([Vector3(0.,.835,.44),Vector3(0.,.872,.62),Vector3(0.,.915,.80),Vector3(0.,.920,.94)],[Vector2(.075,.010),Vector2(.075,.010),Vector2(.065,.009),Vector2(.045,.007)],10)
 f.tint("ff3a20",true).box(Vector3(0.,.905,.955),Vector3(.060,.022,.014))
 f.cloth("6b5a3a").limb([Vector3(-.12,.935,.66),Vector3(.12,.935,.66)],[.050,.050],12)
 f.cloth(BLACK)
 for x in [-.06,.06]: f.tube(Vector3(x,.935,.66),.053,.053,.018,Vector3(0.,0.,PI*.5),12)
 f.tint(STEEL)
 for side in [-1.,1.]:
  f.box(Vector3(side*.155,.325,.08),Vector3(.11,.018,.052),Vector3.ZERO,Vector2.ONE,.005)
  for k in 4: f.box(Vector3(side*(.115+k*.027),.340,.08),Vector3(.008,.016,.050),Vector3.ZERO,Vector2.ONE,.002)
 # The side stand, folded down on the left.
 rod(f,Vector3(-.09,.30,.06),Vector3(-.19,.045,.02),.013)
 f.box(Vector3(-.195,.030,.02),Vector3(.060,.012,.050),Vector3.ZERO,Vector2.ONE,.004)

# Fork, bars, lamp and front guard. They turn together about the steering head.
func moth_bars(f,s:Dictionary):
 f.frame=Transform3D(Basis.IDENTITY,-s.mount)
 var way:Vector3=s.rake.normalized()
 for side in [-1.,1.]:
  var foot=s.fore+Vector3(side*.088,0.,0.)
  f.tint(BLACK)
  rod(f,foot-way*.03,foot+way*.30,.030,12)
  f.tint(GOLD)
  rod(f,foot+way*.28,foot+way*.66,.024,12)
  f.tint(GREEN)
  rod(f,foot+way*.02+Vector3(side*.006,0.,-.034),foot+way*.27+Vector3(side*.006,0.,-.034),.022,8)
 f.tint(STEEL)
 for far in [.50,.655]: f.box(s.fore+way*far,Vector3(.25,.030,.080),Vector3(.38,0.,0.),Vector2.ONE,.010)
 f.tube(s.fore,.014,.014,.24,Vector3(0.,0.,PI*.5),10)
 f.limb([Vector3(-.345,1.020,-.325),Vector3(-.21,1.032,-.355),Vector3(-.095,.965,-.380),Vector3(.095,.965,-.380),Vector3(.21,1.032,-.355),Vector3(.345,1.020,-.325)],[.0125,.0125,.0125,.0125,.0125,.0125],8)
 f.cloth(BLACK).limb([Vector3(-.085,1.015,-.366),Vector3(.085,1.015,-.366)],[Vector2(.030,.026),Vector2(.030,.026)],10,Vector3.UP)
 for side in [-1.,1.]:
  f.cloth(BLACK).limb([Vector3(side*.245,1.029,-.347),Vector3(side*.350,1.019,-.324)],[.019,.019],10)
  f.tint(PALE).limb([Vector3(side*.215,1.022,-.372),Vector3(side*.270,1.018,-.402),Vector3(side*.345,1.008,-.386)],[.006,.006,.005],6)
  # Hand guards.
  f.tint(SAND).limb([Vector3(side*.19,.995,-.400),Vector3(side*.27,1.005,-.445),Vector3(side*.36,1.005,-.415),Vector3(side*.372,1.012,-.335)],[Vector2(.048,.007),Vector2(.056,.007),Vector2(.050,.007),Vector2(.020,.006)],8,Vector3.UP)
 # A small screen, the lamp mask and the guard over the wheel.
 f.tint(MINT,true).box(Vector3(0.,.998,-.398),Vector3(.072,.038,.006),Vector3(-.75,0.,0.),Vector2.ONE,.003)
 f.tint(BLACK).box(Vector3(0.,.990,-.402),Vector3(.092,.056,.016),Vector3(-.75,0.,0.),Vector2.ONE,.006)
 f.tint(GREEN).limb([Vector3(0.,.965,-.455),Vector3(0.,.905,-.500),Vector3(0.,.815,-.505),Vector3(0.,.760,-.480)],[Vector2(.062,.020),Vector2(.098,.030),Vector2(.088,.028),Vector2(.050,.018)],14)
 f.tint(BLACK).tube(Vector3(0.,.868,-.525),.060,.060,.030,Vector3(-PI*.5+.08,0.,0.),16)
 f.tint(LAMP,true).tube(Vector3(0.,.868,-.543),.048,.048,.008,Vector3(-PI*.5+.08,0.,0.),16)
 f.tint(GREEN).limb([Vector3(0.,.600,-.975),Vector3(0.,.655,-.860),Vector3(0.,.672,-.700),Vector3(0.,.655,-.560),Vector3(0.,.585,-.420)],[Vector2(.030,.006),Vector2(.062,.009),Vector2(.072,.010),Vector2(.070,.010),Vector2(.058,.007)],10)
 f.cloth(BLACK).limb([Vector3(.11,.98,-.37),Vector3(.13,.80,-.50),Vector3(.10,.50,-.58),Vector3(.10,.33,-.62)],[.007,.007,.007,.007],6)
 f.frame=Transform3D.IDENTITY

func moth_wheel(f,s:Dictionary):
 f.cloth("1c1b1a")
 hoop(f,s.r-.058,Vector2(.052,.056),32,12)
 # Knobs: a row in the middle and one on each shoulder.
 f.cloth("131312")
 for i in 26:
  var a=TAU*i/26.
  f.box(Vector3(0.,sin(a),cos(a))*(s.r-.004),Vector3(.040,.016,.030),Vector3(PI*.5-a,0.,0.),Vector2.ONE,0.)
  var b=TAU*(i+.5)/26.
  for side in [-1.,1.]: f.box(Vector3(side*.036,sin(b)*(s.r-.018),cos(b)*(s.r-.018)),Vector3(.026,.018,.030),Vector3(PI*.5-b,0.,0.),Vector2.ONE,0.)
 f.tint(BLACK)
 hoop(f,s.r-.108,Vector2(.030,.012),32,8)
 f.tint(PALE)
 for i in 18:
  var a=TAU*i/18.
  var b=a+(.34 if i%2 else -.34)
  var side=-1. if i%4<2 else 1.
  rod(f,Vector3(side*.030,sin(a)*.030,cos(a)*.030),Vector3(0.,sin(b)*(s.r-.112),cos(b)*(s.r-.112)),.0032,4)
 f.tint(STEEL).tube(Vector3.ZERO,.032,.032,.12,Vector3(0.,0.,PI*.5),12)
 f.tint(PALE).tube(Vector3(.052,0.,0.),.092,.092,.005,Vector3(0.,0.,PI*.5),20)
 f.tint(STEEL).tube(Vector3(-.055,0.,0.),.070,.070,.010,Vector3(0.,0.,PI*.5),18)

# ---- The jet ski ----

# Slices across the hull: z, half width, and the heights of the keel, the chine and the rail.
const SLICES=[[-1.45,.05,.33,.345,.38],[-1.36,.20,.14,.25,.375],[-1.14,.36,-.05,.12,.36],[-.80,.47,-.17,.02,.335],[-.40,.52,-.21,-.03,.30],[.10,.53,-.22,-.05,.26],[.70,.52,-.22,-.05,.235],[1.18,.48,-.21,-.05,.225],[1.40,.43,-.17,-.03,.22]]
const FLOOR=.075         # The foot wells lie this high, below the rail.

func tern_body(f,s:Dictionary):
 # The tub: a deep vee that rises to the bow, with sunken foot wells.
 var rows=[]
 var rail=[]
 var deck=[]
 for r in SLICES:
  var z:float=r[0]
  var floor=lerpf(FLOOR,r[4]-.02,smoothstep(-.55,-1.0,z)) if z<0. else lerpf(FLOOR,r[4]-.01,smoothstep(.72,1.0,z))
  var row=PackedVector3Array()
  var half=[[0.,r[2]],[.50,lerpf(r[2],r[3],.55)],[.86,r[3]],[.90,r[3]+.035],[.985,lerpf(r[3],r[4],.55)],[1.,r[4]]]
  for p in half: row.append(Vector3(p[0]*r[1],p[1],z))
  row.append(Vector3(0.,floor-.012,z))
  for i in range(half.size()-1,-1,-1): row.append(Vector3(-half[i][0]*r[1],half[i][1],z))
  rows.append(row)
  rail.append(Vector3(r[1]+.006,r[4]-.006,z))
  deck.append([Vector3(r[1],r[4],z),Vector3(r[1]*.90,r[4]+.005,z),Vector3(r[1]*.80,floor+.02,z),Vector3(r[1]*.74,floor,z),Vector3(0.,floor,z)])
 f.cloth("232927")
 f.skin(rows)
 for i in deck.size()-1:
  for k in 4:
   for side in [1.,-1.]:
    var turn=Vector3(side,1.,1.)
    f.face([deck[i][k]*turn,deck[i+1][k]*turn,deck[i+1][k+1]*turn,deck[i][k+1]*turn],Vector3.UP)
 f.cloth("232927").face([Vector3(-.43,-.03,1.40),Vector3(.43,-.03,1.40),Vector3(.43,.215,1.40),Vector3(-.43,.215,1.40)],Vector3.BACK)
 f.face([Vector3(-.43,-.03,1.40),Vector3(.43,-.03,1.40),Vector3(0.,-.17,1.40)],Vector3.BACK)
 # A sand stripe along the sides, and one rubber rail from stern to stern around the bow.
 for side in [-1.,1.]:
  var stripe=[]
  for r in SLICES.slice(1): stripe.append(Vector3(side*(r[1]*.992+.002),lerpf(r[3],r[4],.62),r[0]))
  f.cloth(SAND).limb(stripe,stripe.map(func(_p): return Vector2(.006,.030)),8)
 var around=[]
 for i in range(rail.size()-1,-1,-1): around.append(rail[i]*Vector3(-1.,1.,1.))
 around.append_array(rail)
 f.cloth(BLACK).limb(around,around.map(func(_p): return .024),8)
 # The hood climbs from the bow to the bars, with a raised spine.
 f.cloth(GREEN).limb([Vector3(0.,.36,-1.41),Vector3(0.,.375,-1.28),Vector3(0.,.405,-1.06),Vector3(0.,.455,-.82),Vector3(0.,.500,-.60),Vector3(0.,.485,-.40)],[Vector2(.10,.026),Vector2(.235,.060),Vector2(.345,.105),Vector2(.375,.155),Vector2(.315,.185),Vector2(.215,.160)],22)
 f.cloth(SAND).limb([Vector3(0.,.437,-1.25),Vector3(0.,.512,-1.05),Vector3(0.,.617,-.81),Vector3(0.,.690,-.62)],[Vector2(.034,.007),Vector2(.062,.008),Vector2(.070,.009),Vector2(.055,.007)],10)
 for side in [-1.,1.]:
  f.cloth(BLACK).limb([Vector3(side*.205,.440,-1.10),Vector3(side*.285,.500,-.92),Vector3(side*.300,.545,-.72)],[Vector2(.030,.010),Vector2(.046,.012),Vector2(.030,.010)],8)
  f.tint(LAMP,true).limb([Vector3(side*.120,.418,-1.265),Vector3(side*.205,.428,-1.175)],[Vector2(.022,.012),Vector2(.018,.011)],8)
  # Shoulders that run back from the hood beside the knees.
  f.cloth(GREEN).limb([Vector3(side*.30,.37,-.74),Vector3(side*.385,.315,-.46),Vector3(side*.425,.265,-.10),Vector3(side*.435,.235,.24)],[Vector2(.070,.060),Vector2(.072,.055),Vector2(.050,.036),Vector2(.026,.016)],10)
  f.cloth("343a36")
  for k in 10: f.box(Vector3(side*.285,FLOOR+.006,-.30+k*.12),Vector3(.16,.010,.040),Vector3.ZERO,Vector2.ONE,.003)
  f.cloth(SAND).limb([Vector3(side*.212,.420,-.34),Vector3(side*.226,.395,.06),Vector3(side*.214,.400,.56)],[Vector2(.006,.026),Vector2(.006,.030),Vector2(.005,.012)],8)
 # The pedestal under the seat, tapering to the stern.
 f.cloth(GREEN).limb([Vector3(0.,.34,-.52),Vector3(0.,.33,-.20),Vector3(0.,.33,.20),Vector3(0.,.345,.60),Vector3(0.,.36,.94)],[Vector2(.220,.250),Vector2(.215,.235),Vector2(.215,.215),Vector2(.205,.200),Vector2(.150,.150)],18)
 f.cloth(CLOTH).limb([Vector3(0.,.605,-.34),Vector3(0.,.580,-.16),Vector3(0.,.545,.12),Vector3(0.,.555,.44),Vector3(0.,.590,.64),Vector3(0.,.565,.88)],[Vector2(.085,.050),Vector2(.130,.062),Vector2(.170,.070),Vector2(.180,.070),Vector2(.180,.066),Vector2(.125,.046)],16)
 f.cloth("31352f").limb([Vector3(0.,.642,.50),Vector3(0.,.668,.64),Vector3(0.,.636,.83)],[Vector2(.095,.010),Vector2(.112,.012),Vector2(.085,.010)],10)
 f.tint(PALE).limb([Vector3(-.115,.44,.96),Vector3(-.115,.535,1.03),Vector3(.115,.535,1.03),Vector3(.115,.44,.96)],[.013,.013,.013,.013],8)
 # The stern platform with its mine rack.
 f.cloth("343a36").box(Vector3(0.,.222,1.18),Vector3(.78,.020,.38),Vector3.ZERO,Vector2.ONE,.008)
 f.tint(STEEL)
 for z in [1.07,1.33]: f.box(Vector3(0.,.246,z),Vector3(.76,.030,.024),Vector3.ZERO,Vector2.ONE,.006)
 # The jet nozzle.
 f.tint(STEEL).tube(Vector3(0.,-.045,1.44),.105,.085,.14,Vector3(PI*.5,0.,0.),16)
 f.tint(BLACK).tube(Vector3(0.,-.045,1.512),.068,.068,.008,Vector3(PI*.5,0.,0.),16)

func tern_bars(f,s:Dictionary):
 f.frame=Transform3D(Basis.IDENTITY,-s.mount-Vector3.UP*.08)
 f.tint(BLACK).limb([Vector3(0.,.72,-.52),Vector3(0.,.80,-.47),Vector3(0.,.885,-.425)],[Vector2(.085,.075),Vector2(.070,.056),Vector2(.060,.040)],12)
 f.tint(STEEL).limb([Vector3(-.345,.930,-.300),Vector3(-.20,.935,-.360),Vector3(-.07,.905,-.405),Vector3(.07,.905,-.405),Vector3(.20,.935,-.360),Vector3(.345,.930,-.300)],[.014,.014,.014,.014,.014,.014],8)
 f.cloth(BLACK).limb([Vector3(-.075,.925,-.400),Vector3(.075,.925,-.400)],[Vector2(.030,.030),Vector2(.030,.030)],10,Vector3.UP)
 for side in [-1.,1.]:
  f.cloth(BLACK).limb([Vector3(side*.235,.935,-.348),Vector3(side*.350,.930,-.298)],[.020,.020],10)
  f.tint(PALE).limb([Vector3(side*.205,.925,-.385),Vector3(side*.270,.922,-.392),Vector3(side*.335,.918,-.358)],[.006,.006,.005],6)
  # Mirrors on the cowl.
  f.cloth(GREEN).limb([Vector3(side*.10,.840,-.560),Vector3(side*.185,.895,-.600)],[.012,.010],6)
  f.ball(Vector3(side*.225,.905,-.605),Vector3(.052,.032,.018),Vector3(0.,side*.25,0.),10)
 f.tint(MINT,true).box(Vector3(0.,.868,-.505),Vector3(.095,.042,.006),Vector3(-.75,0.,0.),Vector2.ONE,.003)
 f.tint(BLACK).box(Vector3(0.,.860,-.510),Vector3(.118,.060,.018),Vector3(-.75,0.,0.),Vector2.ONE,.006)
 f.cloth(GREEN).limb([Vector3(0.,.800,-.700),Vector3(0.,.850,-.610),Vector3(0.,.905,-.545)],[Vector2(.105,.020),Vector2(.112,.018),Vector2(.080,.009)],12)
 f.frame=Transform3D.IDENTITY

# A squat drum with a collar of horns. It sits in the rack and floats after it drops.
func mine(f,_s:Dictionary):
 f.tint("3d453a").limb([Vector3(0.,-.085,0.),Vector3(0.,-.06,0.),Vector3(0.,.05,0.),Vector3(0.,.075,0.)],[.085,.118,.118,.085],16)
 f.tint("c8832f").tube(Vector3(0.,0.,0.),.1205,.1205,.026,Vector3.ZERO,16)
 f.tint(BLACK).tube(Vector3(0.,.088,0.),.052,.044,.026,Vector3.ZERO,12)
 f.tint("ff3a20",true).ball(Vector3(0.,.104,0.),Vector3(.020,.014,.020),Vector3.ZERO,8)
 f.tint(STEEL)
 for k in 6: f.tube(Vector3(cos(TAU*k/6.)*.122,.030,sin(TAU*k/6.)*.122),.013,.008,.040,Vector3(0.,-TAU*k/6.,-PI*.5),6)

# ---- The rider ----

# Sits astride, knees bent, leaning to the bars.
func rider(f,s:Dictionary):
 var look:Dictionary=Kit.FRIENDS.driver.duplicate()
 look.vest="454f31"
 look.gear="39422a"
 var k:float=Figures.SIZE
 var hip=.93
 var base=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*k),s.seat)
 var trunk=base*Transform3D(Basis(Vector3.RIGHT,-s.lean),Vector3.ZERO)*Transform3D(Basis.IDENTITY,Vector3(0.,-hip,0.))
 f.frame=trunk
 Figures.torso(f,look.merged({"bust":true}),1.)
 # Hips, and the head held up level.
 f.cloth(look.legs).limb([Vector3(0.,.865,.030),Vector3(0.,.93,.014),Vector3(0.,1.00,.004),Vector3(0.,1.06,0.)],[Vector2(.150,.110),Vector2(.176,.130),Vector2(.170,.116),Vector2(.160,.108)],12)
 f.cloth(Figures.DARK).limb([Vector3(0.,1.00,.004),Vector3(0.,1.035,.002)],[Vector2(.180,.126),Vector2(.178,.124)],12)
 for side in [-1.,1.]:
  var grip:Vector3=s.grips*Vector3(side,1.,1.)
  var hand=trunk.affine_inverse()*grip
  var shoulder=Vector3(side*.188,1.425,0.)
  # The fist closes around the grip, so the wrist stops short of it.
  Figures.arm(f,look,1.,side,[hand-shoulder.direction_to(hand)*.045,Vector3(side*.9,-.9,.3),Vector3.UP])
 f.frame=trunk*Transform3D(Basis(Vector3.RIGHT,s.lean*.85),Vector3(0.,1.50,.01))*Transform3D(Basis.IDENTITY,Vector3(0.,-1.50,-.01))
 Figures.head(f,look)
 f.frame=base
 for side in [-1.,1.]:
  var foot:Vector3=(s.pegs*Vector3(side,1.,1.)-s.seat)/k+Vector3(0.,.085,.02)
  var top=Vector3(side*.10,-.02,-.01)
  var knee=Figures.elbow(top,foot,Vector3(side*.35,.5,-1.),.46,.45)
  f.cloth(look.legs).limb([top,top.lerp(knee,.35),top.lerp(knee,.8),knee,knee.lerp(foot,.25),knee.lerp(foot,.6),knee.lerp(foot,.9)],[.108,.100,.080,.076,.074,.066,.056],10)
  f.cloth(Figures.DARK).ball(knee+Vector3(side*.01,.030,-.048),Vector3(.058,.062,.042),Vector3.ZERO,8)
  f.cloth(look.get("boots","2f2921")).limb([knee.lerp(foot,.62),knee.lerp(foot,.85),foot+Vector3(0.,.01,0.)],[.068,.060,.056],10)
  f.limb([foot+Vector3(0.,-.030,.080),foot+Vector3(0.,-.026,.030),foot+Vector3(side*.004,-.034,-.060),foot+Vector3(side*.010,-.048,-.150)],[Vector2(.040,.034),Vector2(.048,.048),Vector2(.050,.042),Vector2(.044,.028)],10)
  f.cloth("171614").box(foot+Vector3(side*.004,-.080,-.035),Vector3(.096,.022,.27),Vector3(0.,-side*.05,0.),Vector2.ONE,.010)
 f.frame=Transform3D.IDENTITY
