extends RefCounted
# Every vehicle that is not the player's own: farm pickups, freight trucks, gun trucks,
# army trucks, tankers and tanks. Bodies are skinned over curved sections.
# Front is -Z and the wheels rest on y=0. Wheels and tracks move in machine.gdshader.
const Cabins=preload("res://cabins.gd")
const BLACK="171918"
const STEEL="565a58"
const GLASS="18323d"
const RUBBER="1d1c1b"
const LAMP="ffe9bd"
const RUST="96412d"
const TIMBER="6f5438"
# long: from bumper to bumper. track: half the distance between the wheels.
const SIZES={
 "pickup":{"long":3.9,"wide":1.62,"tall":1.6,"track":.73,"r":.34,"axles":[-1.17,1.13]},
 "technical":{"long":3.9,"wide":1.62,"tall":1.6,"track":.74,"r":.37,"axles":[-1.17,1.13]},
 "freight":{"long":5.5,"wide":1.94,"tall":2.4,"track":.80,"front":.865,"r":.42,"axles":[-1.85,1.02,1.92]},
 "truck":{"long":5.5,"wide":1.94,"tall":2.4,"track":.80,"front":.865,"r":.42,"axles":[-1.85,1.02,1.92]},
 "strongbox":{"long":6.,"wide":2.16,"tall":2.6,"track":.84,"front":.92,"r":.47,"axles":[-1.95,1.05,2.05]},
 "tanker":{"long":5.5,"wide":1.94,"tall":2.2,"track":.80,"front":.865,"r":.42,"axles":[-1.85,1.02,1.92]},
 "tank":{"long":4.8,"wide":2.42,"tall":1.6,"track":.98,"r":.28,"axles":[-1.5,-.9,-.3,.3,.9,1.5]},
 "juggernaut":{"long":4.8,"wide":2.5,"tall":1.9,"track":.98,"r":.28,"axles":[-1.5,-.9,-.3,.3,.9,1.5]}
}

# ---- Sections ----

static func bend(v:float,e:float) -> float: return signf(v)*pow(absf(v),e)

# A rounded rectangle standing across the body at z.
static func rib(z:float,half:float,low:float,high:float,e=.36,n=20) -> PackedVector3Array:
 var row=PackedVector3Array()
 for i in n+1:
  var a=TAU*(i%n)/n+TAU/n*.5
  row.append(Vector3(bend(cos(a),e)*half,(low+high)*.5+bend(sin(a),e)*(high-low)*.5,z))
 return row

# The same, lying flat at a height.
static func slice(y:float,half:float,front:float,back:float,e=.34,n=20) -> PackedVector3Array:
 var row=PackedVector3Array()
 for i in n+1:
  var a=TAU*(i%n)/n+TAU/n*.5
  row.append(Vector3(bend(cos(a),e)*half,y,(front+back)*.5+bend(sin(a),e)*(back-front)*.5))
 return row

# Skins stations of (z, half width, low, high), closed at both ends.
static func hull(f,stations:Array,e=.36):
 var rows=[]
 var a=stations[0]
 var b=stations[-1]
 rows.append(rib(a[0],a[1]*.02,(a[2]+a[3])*.5-.004,(a[2]+a[3])*.5+.004,e))
 rows.append(rib(a[0],a[1]*.90,a[2]+.02,a[3]-.02,e))
 for s in stations: rows.append(rib(s[0]+(.012 if s==a else -.012 if s==b else 0.),s[1],s[2],s[3],e))
 rows.append(rib(b[0],b[1]*.90,b[2]+.02,b[3]-.02,e))
 rows.append(rib(b[0],b[1]*.02,(b[2]+b[3])*.5-.004,(b[2]+b[3])*.5+.004,e))
 f.skin(rows)

# Skins layers of (y, half width, front, back) and closes the top.
static func dome(f,layers:Array,e=.34):
 var rows=[]
 for s in layers: rows.append(slice(s[0],s[1],s[2],s[3],e))
 var t=layers[-1]
 rows.append(slice(t[0]+.004,t[1]*.9,lerpf(t[2],t[3],.05),lerpf(t[2],t[3],.95),e))
 rows.append(slice(t[0]+.005,.004,(t[2]+t[3])*.5-.004,(t[2]+t[3])*.5+.004,e))
 f.skin(rows)

static func rod(f,path:Array,r:float,sides=6):
 var radii=[]
 for p in path: radii.append(r)
 f.limb(path,radii,sides,Vector3.RIGHT if absf((path[-1]-path[0]).normalized().x)<.9 else Vector3.UP)

# ---- Wheels ----

static func wheel(f,side:float,track:float,z:float,r:float,wide:float,paint:String,steer=false,twin=false):
 f.joint=Vector2(z,r+(10. if steer else 0.))
 var x=side*track
 var ring=func(u,q):
  var row=PackedVector3Array()
  for i in 19:
   var a=TAU*(i%18)/18.
   row.append(Vector3(x+u*wide*.5,r+cos(a)*q,z+sin(a)*q))
  return row
 f.cloth(RUBBER)
 f.skin([ring.call(-.70,r*.58),ring.call(-.96,r*.74),ring.call(-.94,r*.92),ring.call(-.70,r*.995),ring.call(0.,r),ring.call(.70,r*.995),ring.call(.94,r*.92),ring.call(.96,r*.74),ring.call(.70,r*.58)])
 f.lettering(Vector3(x,r,z),side,Vector2(r*.735,side*wide*.486),Vector2(r*.915,side*wide*.482),RUBBER)
 # Blocks of tread across the shoulder.
 f.cloth("111010")
 for i in 16:
  var a=TAU*i/16.
  for s in [-1.,1.]: f.box(Vector3(x+s*wide*.30,r+cos(a+s*.1)*r*.985,z+sin(a+s*.1)*r*.985),Vector3(wide*.34,r*.055,r*.20),Vector3(a+s*.1,0.,0.),Vector2.ONE,0.)
 var flat=Vector3(0.,0.,PI*.5)
 var hub=Vector3(x+side*wide*(.10 if twin else .43),r,z)
 # Dark inside, whichever way one looks past the hub.
 f.tint(BLACK).tube(hub-Vector3(side*(.03 if twin else .06),0.,0.),r*(.95 if twin else .84),r*(.95 if twin else .84),.02,flat,16)
 f.tint(paint).tube(hub,r*.56,r*.50,.035,Vector3(0.,0.,-side*PI*.5),16)
 f.tint(BLACK)
 for i in 6:
  var a=TAU*(i+.5)/6.
  f.tube(hub+Vector3(side*.016,cos(a)*r*.35,sin(a)*r*.35),r*.085,r*.085,.012,flat,8)
 f.tint(STEEL).tube(hub+Vector3(side*.03,0.,0.),r*.19,r*.15,.06,Vector3(0.,0.,-side*PI*.5),10)
 f.joint=Vector2.ZERO

# The dark opening over a wheel and the lip round it.
static func arch(f,side:float,half:float,z:float,r:float,paint:String):
 var opening=[]
 for i in 15:
  var a=lerpf(-.30,PI+.30,i/14.)
  opening.append(Vector3(side*(half+.010),r+.01+sin(a)*(r+.075),z+cos(a)*(r+.075)))
 f.cloth("0f0f0e").face(opening,Vector3(side,0.,0.))
 var path=[]
 for i in 11:
  var a=lerpf(-.22,PI+.22,i/10.)
  path.append(Vector3(side*(half+.006),r+.01+sin(a)*(r+.085),z+cos(a)*(r+.085)))
 f.tint(paint)
 rod(f,path,.026,6)

static func lamp(f,p:Vector3,r:float,rim:String):
 f.tint(rim).tube(p+Vector3(0.,0.,.012),r+.022,r+.026,.05,Vector3(PI*.5,0.,0.),14)
 f.tint(LAMP,true).ball(p+Vector3(0.,0.,-.010),Vector3(r,r,.022),Vector3.ZERO,10)

static func mirror(f,side:float,p:Vector3,out:float,tall:float):
 f.tint(BLACK)
 rod(f,[p,p+Vector3(side*out*.6,.05,-.02),p+Vector3(side*out,.06,-.02)],.012,5)
 f.box(p+Vector3(side*(out+.05),.08,-.02),Vector3(.10,tall,.045),Vector3.ZERO,Vector2.ONE,.016)

# ---- Pickup, as it leaves the factory and as a gun truck ----

static func pickup(f,paint:String,rig:String):
 var half=1.95
 var dark=Color(paint).darkened(.38).to_html(false)
 var armed=rig=="gun"
 f.rigged=true
 f.tint(paint)
 # Nose and cab in one skin, from the grille back to the bulkhead.
 hull(f,[[-1.90,.70,.42,.76],[-1.84,.765,.37,.825],[-1.70,.795,.34,.885],[-1.35,.81,.33,.930],[-.86,.81,.33,.975],[-.62,.81,.33,1.020],[.38,.81,.33,1.020],[.46,.80,.35,1.005]],.30)
 # Glass all round, a roof over it and pillars between.
 f.pane(GLASS)
 dome(f,[[1.000,.775,-.80,.445],[1.12,.758,-.68,.435],[1.30,.722,-.47,.412],[1.46,.682,-.30,.385],[1.50,.668,-.25,.375]])
 f.tint(paint)
 dome(f,[[1.462,.694,-.318,.398],[1.500,.690,-.305,.394],[1.545,.668,-.255,.375],[1.575,.605,-.170,.320]])
 Cabins.lid(f,slice(1.466,.690,-.314,.394),Vector3.DOWN,Cabins.LINER)
 Cabins.lid(f,slice(1.027,.765,-.775,.430),Vector3.UP,Cabins.FLOOR)
 Cabins.fit(f,Cabins.SEATS.pickup[0],Cabins.SEATS.pickup[1],[-.36,.36],-.74,.68)
 for side in [-1.,1.]:
  f.tint(paint)
  rod(f,[Vector3(side*.752,1.000,-.765),Vector3(side*.738,1.12,-.650),Vector3(side*.706,1.30,-.440),Vector3(side*.672,1.475,-.275)],.030)
  rod(f,[Vector3(side*.778,1.000,.02),Vector3(side*.732,1.30,.02),Vector3(side*.692,1.480,.02)],.024)
  f.limb([Vector3(side*.748,.99,.395),Vector3(side*.700,1.30,.370),Vector3(side*.660,1.480,.345)],[Vector2(.055,.050),Vector2(.050,.046),Vector2(.045,.040)],8)
  # Door seams, handles, sill and the crease along the side.
  f.tint(dark)
  for z in [-.66,.02,.36]: f.box(Vector3(side*.811,.70,z),Vector3(.010,.56,.014),Vector3.ZERO,Vector2.ONE,0.)
  f.box(Vector3(side*.808,.46,-.15),Vector3(.018,.035,1.06),Vector3.ZERO,Vector2.ONE,.008)
  f.tint(BLACK)
  for z in [-.10,.28]: f.box(Vector3(side*.818,.885,z),Vector3(.022,.026,.11),Vector3.ZERO,Vector2.ONE,.008)
  f.box(Vector3(side*.78,.335,-.02),Vector3(.075,.060,1.50),Vector3.ZERO,Vector2.ONE,.018)
  mirror(f,side,Vector3(side*.77,1.02,-.56),.07,.14)
  for z in SIZES.pickup.axles: arch(f,side,.812,z,SIZES.technical.r if armed else SIZES.pickup.r,dark if armed else paint)
 # Wipers and the shut line of the bonnet.
 rod(f,[Vector3(-.50,1.035,-.800),Vector3(-.16,1.14,-.690)],.008,4)
 rod(f,[Vector3(.06,1.035,-.800),Vector3(.40,1.14,-.690)],.008,4)
 f.tint(dark).box(Vector3(0.,.990,-.86),Vector3(1.40,.010,.016),Vector3.ZERO,Vector2.ONE,0.)
 for x in [-.34,.34]: f.limb([Vector3(x,.915,-1.72),Vector3(x,.957,-1.30),Vector3(x*1.05,.988,-.92)],[Vector2(.040,.008),Vector2(.046,.010),Vector2(.040,.008)],6)
 # Grille, lamps, bumper and plate.
 f.tint(BLACK).box(Vector3(0.,.640,-1.890),Vector3(.90,.185,.05),Vector3.ZERO,Vector2.ONE,.020)
 f.tint("8d8f88" if not armed else STEEL)
 for k in 4: f.box(Vector3(0.,.580+k*.042,-1.917),Vector3(.86,.014,.016),Vector3.ZERO,Vector2.ONE,.004)
 for side in [-1.,1.]:
  lamp(f,Vector3(side*.585,.655,-1.895),.082,BLACK)
  f.tint("e08a2c").box(Vector3(side*.715,.655,-1.850),Vector3(.060,.100,.06),Vector3(0.,-side*.5,0.),Vector2.ONE,.014)
 f.joint=Vector2(-1.9,40.425)
 f.tint("9a9c96" if not armed else BLACK)
 f.limb([Vector3(-.80,.425,-1.72),Vector3(-.76,.425,-1.90),Vector3(-.60,.425,-1.965),Vector3(.60,.425,-1.965),Vector3(.76,.425,-1.90),Vector3(.80,.425,-1.72)],[Vector2(.030,.075),Vector2(.034,.080),Vector2(.036,.082),Vector2(.036,.082),Vector2(.034,.080),Vector2(.030,.075)],8,Vector3.BACK)
 if not armed: f.tint("e6dcc0").box(Vector3(0.,.425,-2.006),Vector3(.34,.085,.010),Vector3.ZERO,Vector2.ONE,.003)
 f.joint=Vector2.ZERO
 # Load bed.
 for side in [-1.,1.]:
  f.tint(paint).box(Vector3(side*.762,.690,1.175),Vector3(.096,.68,1.41),Vector3.ZERO,Vector2.ONE,.034)
  f.tint(BLACK).box(Vector3(side*.762,1.034,1.175),Vector3(.108,.024,1.42),Vector3.ZERO,Vector2.ONE,.010)
  f.tint("ff3b22",true).box(Vector3(side*.765,.800,1.884),Vector3(.075,.19,.016),Vector3.ZERO,Vector2.ONE,.006)
  f.tint(BLACK).box(Vector3(side*.73,.20,1.13+.47),Vector3(.20,.24,.016),Vector3(.08,0.,0.),Vector2.ONE,0.)
 f.tint(dark).box(Vector3(0.,.600,1.17),Vector3(1.46,.05,1.42),Vector3.ZERO,Vector2.ONE,0.)
 f.tint(BLACK)
 for k in 7: f.box(Vector3(-.60+k*.20,.632,1.17),Vector3(.045,.016,1.36),Vector3.ZERO,Vector2.ONE,0.)
 f.tint(paint).box(Vector3(0.,.800,1.862),Vector3(1.44,.42,.060),Vector3.ZERO,Vector2.ONE,.022).box(Vector3(0.,.800,.500),Vector3(1.50,.42,.05),Vector3.ZERO,Vector2.ONE,.018)
 f.tint(dark).box(Vector3(0.,.800,1.895),Vector3(.90,.20,.008),Vector3.ZERO,Vector2.ONE,0.)
 f.joint=Vector2(1.9,40.430)
 f.tint("9a9c96" if not armed else BLACK).box(Vector3(0.,.430,1.905),Vector3(1.50,.130,.12),Vector3.ZERO,Vector2.ONE,.034)
 f.joint=Vector2.ZERO
 # Under it all: frame, axles and exhaust.
 f.tint(BLACK).box(Vector3(0.,.36,0.),Vector3(1.10,.16,3.4),Vector3.ZERO,Vector2.ONE,0.)
 for z in SIZES.pickup.axles: f.tube(Vector3(0.,.35,z),.05,.05,1.40,Vector3(0.,0.,PI*.5),8)
 f.tint(STEEL).tube(Vector3(.50,.28,1.78),.030,.030,.42,Vector3(PI*.5,0.,0.),8)
 var size=SIZES.technical if armed else SIZES.pickup
 for side in [-1.,1.]:
  for z in size.axles: wheel(f,side,size.track,z,size.r,.23 if armed else .20,"3a3a34" if armed else "c9c5b6",z<0.)
 if armed: gun_truck(f,dark)
 elif rig=="farm": farm_load(f)

static func farm_load(f):
 f.cloth("c9ab5c").box(Vector3(-.34,.80,.92),Vector3(.62,.32,.46),Vector3(0.,.08,0.),Vector2.ONE,.06).box(Vector3(.33,.80,.96),Vector3(.60,.32,.46),Vector3(0.,-.06,0.),Vector2.ONE,.06).box(Vector3(-.04,1.10,.94),Vector3(.64,.30,.46),Vector3(0.,.22,0.),Vector2.ONE,.06)
 f.tint("4f6f86").tube(Vector3(-.42,.87,1.52),.17,.17,.44,Vector3.ZERO,14)
 f.tint(TIMBER).box(Vector3(.30,.74,1.52),Vector3(.56,.20,.40),Vector3(0.,.1,0.))

static func gun_truck(f,dark:String):
 # Bar over the cab, ram at the front, and what a patrol brings along.
 f.tint(BLACK)
 for side in [-1.,1.]:
  rod(f,[Vector3(side*.70,1.04,.56),Vector3(side*.66,1.60,.52),Vector3(side*.50,1.72,.50),Vector3(0.,1.74,.50)],.030)
  rod(f,[Vector3(side*.66,1.58,.53),Vector3(side*.74,1.05,1.10)],.024)
  rod(f,[Vector3(side*.42,.40,-2.00),Vector3(side*.42,.86,-2.04),Vector3(side*.38,.96,-1.90)],.030)
 rod(f,[Vector3(-.42,.86,-2.04),Vector3(.42,.86,-2.04)],.028)
 rod(f,[Vector3(-.42,.62,-2.05),Vector3(.42,.62,-2.05)],.022)
 for x in [-.20,.20]: lamp(f,Vector3(x,1.69,.44),.066,BLACK)
 f.cloth("77704f").tube(Vector3(0.,1.625,.02),.085,.085,1.02,Vector3(0.,0.,PI*.5),10)
 f.cloth("5d5135").tube(Vector3(0.,1.615,.19),.070,.070,.90,Vector3(0.,0.,PI*.5),10)
 f.tint(RUST)
 for k in 2: f.box(Vector3(.60,.82,.66+k*.17),Vector3(.20,.34,.13),Vector3.ZERO,Vector2.ONE,.030)
 f.tint("5d6a3c").box(Vector3(-.52,.74,1.56),Vector3(.32,.22,.44)).box(Vector3(-.50,.94,1.58),Vector3(.28,.16,.36),Vector3(0.,.2,0.))
 # Stripe on the doors, so the sides tell apart from a farm truck.
 for side in [-1.,1.]: f.tint(RUST).box(Vector3(side*.812,.72,-.32),Vector3(.010,.22,.50),Vector3.ZERO,Vector2.ONE,.004)
 # Spare wheel lying on the bonnet, and the post for the gun.
 f.cloth(RUBBER).tube(Vector3(0.,1.010,-1.28),.30,.30,.15,Vector3(.10,0.,0.),18)
 f.tint(dark).tube(Vector3(0.,1.020,-1.28),.17,.15,.16,Vector3(.10,0.,0.),14)
 f.tint(STEEL).tube(Vector3(0.,.66,1.02),.20,.17,.05,Vector3.ZERO,14).tube(Vector3(0.,1.12,1.02),.055,.045,.92,Vector3.ZERO,10)
 for a in 3: rod(f,[Vector3(sin(a*2.1)*.24,.64,1.02+cos(a*2.1)*.24),Vector3(0.,1.05,1.02)],.018,5)
 f.tint(BLACK).tube(Vector3(-.72,1.42,1.80),.008,.005,1.10,Vector3.ZERO,5)
 f.cloth("b5362a").face([Vector3(-.72,1.94,1.80),Vector3(-.72,1.70,1.80),Vector3(-.70,1.76,2.16),Vector3(-.70,1.92,2.18)],Vector3.LEFT)
 f.face([Vector3(-.715,1.94,1.80),Vector3(-.715,1.70,1.80),Vector3(-.695,1.76,2.16),Vector3(-.695,1.92,2.18)],Vector3.RIGHT)

# The heavy machine gun of trucks and boats. Its pins are at the origin.
static func heavy_gun(f):
 f.tint(STEEL).box(Vector3(0.,-.07,.02),Vector3(.15,.12,.22))
 f.tint("2a2a28").box(Vector3(0.,.05,.06),Vector3(.13,.17,.66)).box(Vector3(0.,.155,.00),Vector3(.11,.040,.42))
 f.tube(Vector3(0.,.06,-.44),.050,.042,.34,Vector3(-PI*.5,0.,0.),12).tube(Vector3(0.,.06,-.92),.026,.022,.72,Vector3(-PI*.5,0.,0.),10).tube(Vector3(0.,.06,-1.30),.036,.040,.10,Vector3(-PI*.5,0.,0.),10)
 f.tint(BLACK)
 for k in 5: f.tube(Vector3(0.,.06,-.34-k*.05),.056,.056,.018,Vector3(PI*.5,0.,0.),12)
 for side in [-1.,1.]: rod(f,[Vector3(side*.05,.05,.38),Vector3(side*.11,.05,.46),Vector3(side*.12,.13,.48)],.016)
 f.tint("5d6a3c").box(Vector3(-.20,.02,.02),Vector3(.22,.24,.30))
 f.tint("c69a3d")
 for k in 6: f.tube(Vector3(-.085-k*.008,.150-k*.004,-.02),.011,.007,.10,Vector3(PI*.5,0.,0.),5)
 # Shield in two leaves with a slot between them.
 for side in [-1.,1.]:
  f.tint("575a48").box(Vector3(side*.215,.05,-.24),Vector3(.27,.38,.028),Vector3(.10,-side*.34,0.),Vector2(.80,1.),.010)
  f.tint(RUST).box(Vector3(side*.222,.19,-.262),Vector3(.20,.045,.010),Vector3(.10,-side*.34,0.),Vector2.ONE,.003)
  for y in [-.07,.10]: f.tint(BLACK).ball(Vector3(side*.13,y,-.272),Vector3.ONE*.013,Vector3.ZERO,6)
 f.tint(STEEL).box(Vector3(0.,.25,.10),Vector3(.020,.10,.020)).box(Vector3(0.,.20,-.20),Vector3(.050,.030,.10))

# ---- Six-wheeled trucks ----

static func lorry(f,paint:String,civil:bool):
 f.rigged=true
 var dark=Color(paint).darkened(.35).to_html(false)
 # Ladder frame, tanks and axles.
 f.tint(BLACK)
 for x in [-.36,.36]: f.box(Vector3(x,.70,.10),Vector3(.10,.18,5.1),Vector3.ZERO,Vector2.ONE,.014)
 for z in [-1.0,-.1,.55,1.48,2.4]: f.box(Vector3(0.,.70,z),Vector3(.74,.12,.10),Vector3.ZERO,Vector2.ONE,0.)
 for z in SIZES.truck.axles: f.tube(Vector3(0.,.42,z),.075,.075,1.5,Vector3(0.,0.,PI*.5),8).ball(Vector3(0.,.42,z),Vector3(.17,.17,.20))
 f.tint(STEEL).tube(Vector3(-.70,.60,-.30),.20,.20,.86,Vector3(PI*.5,0.,0.),16)
 f.tint(BLACK)
 for z in [-.56,-.04]: f.tube(Vector3(-.70,.60,z),.206,.206,.035,Vector3(PI*.5,0.,0.),16)
 f.tint(dark).box(Vector3(.70,.60,-.30),Vector3(.36,.38,.82),Vector3.ZERO,Vector2.ONE,.030)
 f.tint(STEEL).box(Vector3(.885,.60,-.30),Vector3(.016,.05,.12),Vector3.ZERO,Vector2.ONE,.005)
 # Cab: painted to the window line, glass above, then the roof.
 f.tint(paint)
 dome(f,[[.56,.865,-2.60,-1.24],[.62,.935,-2.685,-1.20],[.80,.950,-2.700,-1.19],[1.28,.950,-2.680,-1.19],[1.345,.935,-2.655,-1.20]],.27)
 f.pane(GLASS)
 dome(f,[[1.33,.918,-2.635,-1.215],[1.55,.900,-2.590,-1.220],[1.86,.865,-2.500,-1.235]],.27)
 f.tint(paint)
 dome(f,[[1.84,.888,-2.525,-1.215],[1.905,.884,-2.515,-1.215],[1.975,.845,-2.450,-1.245],[2.010,.760,-2.340,-1.320]],.30)
 # The back of the cab is sheet metal.
 f.box(Vector3(0.,1.595,-1.222),Vector3(1.66,.53,.044),Vector3.ZERO,Vector2(.96,1.),.008)
 Cabins.lid(f,slice(1.845,.884,-2.520,-1.220,.30),Vector3.DOWN,Cabins.LINER)
 Cabins.lid(f,slice(1.352,.905,-2.615,-1.230,.27),Vector3.UP,Cabins.FLOOR)
 Cabins.fit(f,Cabins.SEATS.truck[0],Cabins.SEATS.truck[1],[-.44,.44],-2.50,.82)
 f.cloth("2b2622").box(Vector3(0.,1.44,-1.33),Vector3(1.5,.16,.16),Vector3.ZERO,Vector2.ONE,.03)
 for side in [-1.,1.]:
  f.tint(paint)
  rod(f,[Vector3(side*.872,1.33,-2.600),Vector3(side*.852,1.56,-2.550),Vector3(side*.820,1.87,-2.465)],.036)
  rod(f,[Vector3(side*.925,1.33,-1.86),Vector3(side*.872,1.87,-1.86)],.022)
  f.limb([Vector3(side*.885,1.33,-1.30),Vector3(side*.842,1.87,-1.31)],[Vector2(.060,.085),Vector2(.055,.080)],8)
  f.tint(dark)
  for z in [-2.38,-1.42]: f.box(Vector3(side*.951,1.00,z),Vector3(.010,.62,.014),Vector3.ZERO,Vector2.ONE,0.)
  f.tint(BLACK).box(Vector3(side*.956,1.16,-1.54),Vector3(.024,.030,.13),Vector3.ZERO,Vector2.ONE,.008)
  # Steps, mirrors and the arch of the front wheel.
  for y in [.40,.60]: f.box(Vector3(side*.86,y,-1.22),Vector3(.20,.035,.30),Vector3.ZERO,Vector2.ONE,.010)
  rod(f,[Vector3(side*.93,1.84,-2.46),Vector3(side*1.08,1.80,-2.56),Vector3(side*1.08,1.42,-2.58),Vector3(side*.95,1.36,-2.56)],.014,5)
  f.box(Vector3(side*1.085,1.62,-2.545),Vector3(.13,.32,.05),Vector3(0.,side*.2,0.),Vector2.ONE,.020)
  arch(f,side,.945,-1.85,.42,dark)
  # Guards over the double axle, flaps and tail lamps.
  var path=[]
  for i in 9:
   var t=i/8.
   path.append(Vector3(side*.80,.93-.22*pow(absf(t-.5)*2.,5.),lerpf(.50,2.44,t)))
  f.cloth("20201e").limb(path,path.map(func(_p): return Vector2(.165,.014)),6)
  f.box(Vector3(side*.80,.46,2.50),Vector3(.34,.46,.018),Vector3(.06,0.,0.),Vector2.ONE,0.)
  f.tint("ff3b22",true).box(Vector3(side*.74,.78,2.690),Vector3(.20,.085,.02),Vector3.ZERO,Vector2.ONE,.008)
  f.tint("e08a2c").box(Vector3(side*.90,.78,2.690),Vector3(.085,.085,.02),Vector3.ZERO,Vector2.ONE,.008)
  for k in 2: f.tint("e08a2c").box(Vector3(side*.975,.94,-.2+k*1.9),Vector3(.014,.04,.09),Vector3.ZERO,Vector2.ONE,.004)
 f.joint=Vector2(2.66,40.56)
 f.tint(BLACK).box(Vector3(0.,.56,2.66),Vector3(1.80,.11,.08))
 f.joint=Vector2.ZERO
 rod(f,[Vector3(-.50,1.37,-2.668),Vector3(-.14,1.58,-2.605)],.009,4)
 rod(f,[Vector3(.10,1.37,-2.668),Vector3(.46,1.58,-2.605)],.009,4)
 # Face: grille, lamps and bumper.
 f.box(Vector3(0.,1.00,-2.690),Vector3(1.12,.36,.05),Vector3.ZERO,Vector2.ONE,.020)
 f.tint("9a9c96" if civil else STEEL)
 for k in 6: f.box(Vector3(0.,.865+k*.054,-2.718),Vector3(1.06,.018,.018),Vector3.ZERO,Vector2.ONE,.005)
 for side in [-1.,1.]: lamp(f,Vector3(side*.745,.92,-2.690),.095,BLACK)
 f.joint=Vector2(-2.70,40.53)
 f.tint("c9c5b6" if civil else dark)
 f.limb([Vector3(-.94,.53,-2.42),Vector3(-.92,.53,-2.64),Vector3(-.76,.53,-2.775),Vector3(.76,.53,-2.775),Vector3(.92,.53,-2.64),Vector3(.94,.53,-2.42)],[Vector2(.040,.115),Vector2(.045,.120),Vector2(.050,.125),Vector2(.050,.125),Vector2(.045,.120),Vector2(.040,.115)],8,Vector3.BACK)
 for side in [-1.,1.]: f.tint(LAMP,true).tube(Vector3(side*.60,.53,-2.828),.045,.045,.012,Vector3(PI*.5,0.,0.),10)
 f.joint=Vector2.ZERO
 # Stack and air cleaner behind the cab.
 f.tint(STEEL).tube(Vector3(.72,1.58,-1.08),.055,.055,1.50,Vector3.ZERO,10)
 f.tint(BLACK).tube(Vector3(.72,1.50,-1.08),.080,.080,.70,Vector3.ZERO,12).tube(Vector3(.72,2.36,-1.05),.055,.055,.14,Vector3(.5,0.,0.),10).tube(Vector3(-.64,1.38,-1.06),.13,.13,.44,Vector3.ZERO,14)
 for side in [-1.,1.]:
  for z in SIZES.truck.axles:
   wheel(f,side,SIZES.truck.front if z<0. else SIZES.truck.track,z,.42,.28 if z<0. else .34,"b9b5a5" if civil else dark,z<0.,z>0.)

# The general's armored truck: plates at an angle, slits for windows, and a door nobody opens by hand.
static func strongbox(f):
 f.rigged=true
 var tone="3f4a46"
 var dark="2b3330"
 var size=SIZES.strongbox
 f.tint(BLACK)
 for x in [-.40,.40]: f.box(Vector3(x,.74,.10),Vector3(.12,.20,5.5),Vector3.ZERO,Vector2.ONE,.014)
 for z in size.axles: f.tube(Vector3(0.,size.r,z),.085,.085,1.6,Vector3(0.,0.,PI*.5),8).ball(Vector3(0.,size.r,z),Vector3(.19,.19,.22))
 # The body: a belt line that stands out, sides that lean in above and below.
 var ring=func(y:float,half:float,front:float,back:float): return [Vector3(-half,y,front),Vector3(half,y,front),Vector3(half,y,back),Vector3(-half,y,back)]
 var shell=func(a:Array,b:Array,soft=.03): f.solid(a+b,[[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]],soft)
 f.tint(tone)
 shell.call(ring.call(.72,.74,-2.35,2.72),ring.call(1.34,1.06,-2.62,2.92))
 shell.call(ring.call(1.34,1.06,-.10,2.92),ring.call(2.42,.86,-.10,2.78))
 shell.call(ring.call(2.35,.88,-1.07,-.06),ring.call(2.42,.86,-1.02,-.06),.02)
 # Bonnet, with armored flaps over the radiator.
 shell.call(ring.call(1.33,1.02,-2.60,-1.30),ring.call(1.56,.86,-2.40,-1.30))
 f.tint(dark).box(Vector3(0.,1.12,-2.56),Vector3(1.24,.40,.10),Vector3(.13,0.,0.),Vector2.ONE,.02)
 for k in 5: f.tint(STEEL).box(Vector3(0.,.98+k*.072,-2.615),Vector3(1.14,.034,.05),Vector3(.5,0.,0.),Vector2.ONE,.006)
 # The cab is hollow: slits of glass in thick frames, with a seat and a wheel behind them.
 var edge=func(v:float): return Vector3(lerpf(1.06,.86,v),lerpf(1.34,2.42,v),lerpf(-1.62,-1.02,v))
 var bow=func(u:float,v:float,out:float): return Vector3(u*edge.call(v).x,edge.call(v).y+out*.48,edge.call(v).z-out*.88)
 var panes=[Rect2(-.82,.38,.72,.36),Rect2(.10,.38,.72,.36)]
 Cabins.wall(f,bow,-1.,1.,panes,Vector3(0.,.48,-.88),tone)
 for w in panes: rod(f.tint(dark),[bow.call(w.position.x,w.position.y,.02),bow.call(w.end.x,w.position.y,.02),bow.call(w.end.x,w.end.y,.02),bow.call(w.position.x,w.end.y,.02),bow.call(w.position.x,w.position.y,.02)],.034,4)
 var half:float=edge.call(.15).x-.03
 f.cloth(Cabins.FLOOR).face([Vector3(-half,1.50,-1.52),Vector3(half,1.50,-1.52),Vector3(half,1.50,-.10),Vector3(-half,1.50,-.10)],Vector3.UP)
 f.cloth(Cabins.LINER).face([Vector3(-.86,2.345,-1.06),Vector3(.86,2.345,-1.06),Vector3(.86,2.345,-.10),Vector3(-.86,2.345,-.10)],Vector3.DOWN)
 f.face([Vector3(-half,1.50,-.105),Vector3(half,1.50,-.105),Vector3(.86,2.35,-.105),Vector3(-.86,2.35,-.105)],Vector3.FORWARD)
 Cabins.fit(f,Cabins.SEATS.strongbox[0],Cabins.SEATS.strongbox[1],[-.43,.43],-1.50,.90)
 for s in [-1.,1.]:
  var flank=func(u:float,v:float,out:float): return Vector3(s*(edge.call(v).x+out),edge.call(v).y,lerpf(edge.call(v).z,-.10,u))
  var slit=Rect2(.26,.38,.46,.34)
  Cabins.wall(f,flank,0.,1.,[slit],Vector3(s,0.,0.),tone)
  rod(f.tint(dark),[flank.call(.26,.38,.02),flank.call(.72,.38,.02),flank.call(.72,.72,.02),flank.call(.26,.72,.02),flank.call(.26,.38,.02)],.032,4)
  rod(f.tint(tone),[edge.call(0.)*Vector3(s,1.,1.),edge.call(1.)*Vector3(s,1.,1.)],.040,6)
  # Doors, hinges, ports, steps and a stripe of warning paint.
  f.tint(dark)
  for z in [-1.20,-.18]: f.box(Vector3(s*1.055,1.38,z),Vector3(.014,.62,.016),Vector3.ZERO,Vector2.ONE,0.)
  f.box(Vector3(s*1.07,1.46,-.34),Vector3(.03,.05,.16),Vector3.ZERO,Vector2.ONE,.008)
  for z in [.55,1.45,2.3]: f.tube(Vector3(s*.965,1.86,z),.11,.11,.06,Vector3(0.,0.,PI*.5+s*.182),12)
  for i in 7: f.cloth("c99a2e" if i%2 else "23211e").box(Vector3(s*1.062,1.24,.2+i*.36),Vector3(.012,.12,.36),Vector3.ZERO,Vector2.ONE,0.)
  f.tint(BLACK).box(Vector3(s*1.02,.52,-.55),Vector3(.24,.05,.95),Vector3.ZERO,Vector2.ONE,.012)
  f.box(Vector3(s*.92,.90,-.55),Vector3(.04,.72,.05),Vector3.ZERO,Vector2.ONE,.01)
  rod(f,[Vector3(s*.96,1.60,-1.50),Vector3(s*1.16,1.74,-1.62),Vector3(s*1.16,1.98,-1.62)],.016,5)
  f.box(Vector3(s*1.16,1.86,-1.60),Vector3(.16,.30,.05),Vector3(0.,s*.2,0.),Vector2.ONE,.02)
  arch(f,s,1.03,size.axles[0],.47,dark)
  var path=[]
  for i in 9:
   var t=i/8.
   path.append(Vector3(s*.88,1.02-.24*pow(absf(t-.5)*2.,5.),lerpf(.48,2.62,t)))
  f.cloth("20201e").limb(path,path.map(func(_p): return Vector2(.19,.016)),6)
  f.tint("ff3b22",true).box(Vector3(s*.80,1.10,2.91),Vector3(.20,.09,.02),Vector3.ZERO,Vector2.ONE,.008)
  for z in size.axles: wheel(f,s,size.front if z<0. else size.track,z,.47,.30 if z<0. else .36,dark,z<0.,z>0.)
 # Back doors with bars and a wheel lock.
 f.tint(dark).box(Vector3(0.,1.72,2.875),Vector3(1.34,1.10,.05),Vector3(-.07,0.,0.),Vector2.ONE,.02)
 for x in [-.33,.33]: f.tint(tone).box(Vector3(x,1.72,2.905),Vector3(.60,1.00,.05),Vector3(-.07,0.,0.),Vector2.ONE,.02)
 f.tint(STEEL).tube(Vector3(0.,1.66,2.95),.17,.17,.05,Vector3(PI*.5-.07,0.,0.),16)
 for y in [1.38,2.04]: f.box(Vector3(0.,y,2.95),Vector3(1.2,.07,.05),Vector3.ZERO,Vector2.ONE,.01)
 # Roof: hatch, lamps, aerials and a rack of cans.
 f.tint(dark).tube(Vector3(0.,2.46,.10),.42,.42,.10,Vector3.ZERO,20).tube(Vector3(0.,2.53,.10),.34,.32,.06,Vector3.ZERO,20)
 f.box(Vector3(0.,2.50,-.92),Vector3(1.50,.14,.16),Vector3.ZERO,Vector2.ONE,.03)
 for x in [-.56,-.19,.19,.56]: lamp(f,Vector3(x,2.50,-1.00),.065,BLACK)
 f.tint(BLACK)
 for x in [-.7,.7]: rod(f,[Vector3(x,2.42,2.4),Vector3(x,3.5,2.56)],.011,4)
 for i in 3: f.tint("5a5940").box(Vector3(-.42+i*.42,2.58,1.75),Vector3(.34,.30,.18),Vector3.ZERO,Vector2.ONE,.03)
 # A ram in front.
 f.joint=Vector2(-2.70,40.53)
 f.tint(BLACK).box(Vector3(0.,.66,-2.80),Vector3(2.04,.34,.16),Vector3(-.16,0.,0.),Vector2(.94,1.),.03)
 for x in [-.55,.55]: rod(f,[Vector3(x,.62,-2.86),Vector3(x,1.42,-2.78),Vector3(x*.9,1.52,-2.56)],.040,7)
 rod(f,[Vector3(-.55,1.28,-2.80),Vector3(.55,1.28,-2.80)],.034,7)
 f.joint=Vector2.ZERO
 for s in [-1.,1.]: lamp(f,Vector3(s*.82,1.10,-2.60),.10,BLACK)
 f.joint=Vector2(2.66,40.56)
 f.tint(BLACK).box(Vector3(0.,.62,2.86),Vector3(2.0,.20,.12),Vector3.ZERO,Vector2.ONE,.02)
 f.joint=Vector2.ZERO

static func bed(f,tone:String):
 f.tint(BLACK).box(Vector3(0.,.86,.86),Vector3(1.10,.12,3.5),Vector3.ZERO,Vector2.ONE,0.)
 f.cloth(tone).box(Vector3(0.,.965,.86),Vector3(1.94,.09,3.62),Vector3.ZERO,Vector2.ONE,.018)

static func army_truck(f):
 lorry(f,"5a5940",false)
 bed(f,TIMBER)
 # Board sides under a canvas drawn over five hoops.
 for side in [-1.,1.]:
  for k in 2: f.cloth("75583a" if k else "684d32").box(Vector3(side*.945,1.10+k*.17,.86),Vector3(.045,.155,3.56),Vector3.ZERO,Vector2.ONE,.012)
  f.tint(BLACK)
  for k in 5: f.box(Vector3(side*.970,1.18,-.84+k*.85),Vector3(.028,.38,.055),Vector3.ZERO,Vector2.ONE,.008)
 var rows=[]
 for k in 17:
  var t=k/16.
  var sag=sin(t*4.*PI)*sin(t*4.*PI)
  rows.append(rib(lerpf(-.90,2.62,t),.965-.022*sag,1.30,2.40-.045*sag,.50,22))
 f.cloth("8a4630")
 f.skin(rows)
 f.cloth("2a1c16")
 for end in [[-.885,-1.],[2.605,1.]]:
  var ring=Array(rib(end[0],.95,1.31,2.375,.50,22)).slice(0,22)
  f.face(ring,Vector3(0.,0.,end[1]))
 f.cloth("c9b277")
 for k in 5:
  var hoop=[]
  for p in Array(rib(lerpf(-.88,2.60,k/4.),.972,1.30,2.408,.50,22)).slice(0,12): hoop.append(p)
  f.limb(hoop,hoop.map(func(_p): return .016),5,Vector3.BACK)
 f.cloth(TIMBER).box(Vector3(0.,1.20,2.655),Vector3(1.86,.34,.045),Vector3.ZERO,Vector2.ONE,.012)
 f.tint("5d6a3c").box(Vector3(-.40,1.44,2.34),Vector3(.60,.40,.44)).box(Vector3(.36,1.40,2.36),Vector3(.56,.32,.40),Vector3(0.,.12,0.))

static func tank_truck(f):
 lorry(f,"5a5940",false)
 f.tint(BLACK)
 for z in [-.55,.45,1.45,2.25]: f.box(Vector3(0.,.94,z),Vector3(1.30,.34,.10))
 f.tint("a3452c")
 var rows=[]
 for s in [[-.94,.02],[-.935,.42],[-.90,.66],[-.82,.80],[-.70,.875],[-.55,.90],[.35,.90],[1.35,.90],[2.20,.90],[2.35,.875],[2.47,.80],[2.55,.66],[2.585,.42],[2.59,.02]]: rows.append(rib(s[0],s[1],1.63-s[1]*.66,1.63+s[1]*.66,.80,24))
 f.skin(rows)
 f.tint("e0a93e")
 for z in [-.30,.82,1.94]: f.skin([rib(z-.05,.90,1.036,2.224,.80,24),rib(z-.045,.912,1.026,2.234,.80,24),rib(z+.045,.912,1.026,2.234,.80,24),rib(z+.05,.90,1.036,2.224,.80,24)])
 # Walkway, hatches, ladder and valves.
 f.tint(STEEL).box(Vector3(0.,2.235,.82),Vector3(.46,.030,3.0),Vector3.ZERO,Vector2.ONE,.006)
 for z in [-.25,.82,1.85]: f.tint(BLACK).tube(Vector3(0.,2.285,z),.19,.19,.09,Vector3.ZERO,16).tube(Vector3(0.,2.345,z),.05,.05,.05,Vector3.ZERO,8)
 f.tint(STEEL)
 for side in [-1.,1.]:
  rod(f,[Vector3(side*.26,2.24,-.62),Vector3(side*.26,2.46,-.60),Vector3(side*.26,2.46,2.24),Vector3(side*.26,2.24,2.26)],.014,5)
  rod(f,[Vector3(.42+side*.15,.84,2.70),Vector3(.42+side*.15,1.70,2.70),Vector3(.38+side*.15,2.24,2.34)],.016,5)
 for k in 5: rod(f,[Vector3(.27,.98+k*.18,2.70),Vector3(.57,.98+k*.18,2.70)],.012,5)
 f.tint(BLACK).tube(Vector3(-.40,1.02,2.60),.075,.075,.18,Vector3(PI*.5,0.,0.),12)
 f.tint("ffb02e",true).tube(Vector3(-.60,1.46,2.58),.045,.045,.03,Vector3(PI*.5,0.,0.),10)
 f.cloth("d8cfba").box(Vector3(.0,1.50,2.605),Vector3(.34,.34,.02),Vector3(0.,0.,PI*.25),Vector2.ONE,.006)

static func freight(f):
 lorry(f,"2f6f7a",true)
 bed(f,"5c4c3a")
 # A ribbed box with doors at the back.
 f.tint("d9d3c0").box(Vector3(0.,1.70,.86),Vector3(1.94,1.38,3.60),Vector3.ZERO,Vector2.ONE,.030)
 f.tint("c4bda8")
 for side in [-1.,1.]:
  for k in 15: f.box(Vector3(side*.975,1.70,-.76+k*.232),Vector3(.030,1.22,.085),Vector3.ZERO,Vector2.ONE,.012)
  f.tint("c8622f").box(Vector3(side*.992,1.34,.86),Vector3(.010,.13,3.50),Vector3.ZERO,Vector2.ONE,.004)
  f.tint("c4bda8")
 f.box(Vector3(0.,2.385,.86),Vector3(1.97,.035,3.63),Vector3.ZERO,Vector2.ONE,.012)
 f.tint("8d8f88")
 for side in [-1.,1.]:
  f.box(Vector3(side*.47,1.70,2.668),Vector3(.90,1.28,.022),Vector3.ZERO,Vector2.ONE,.008)
  for x in [.16,.72]: f.tint(STEEL).tube(Vector3(side*x,1.70,2.692),.014,.014,1.30,Vector3.ZERO,6)
  f.tint("8d8f88")
 f.cloth("35383a").box(Vector3(0.,2.16,-1.02),Vector3(.90,.42,.34),Vector3.ZERO,Vector2.ONE,.040)

# ---- Tracked vehicles ----

static func tracks(f,skirts:String):
 # The loop runs along the ground, up round the idler, back over the rollers and down the sprocket.
 var loop=[]
 var centers=[[Vector2(-1.98,.52),.31,-1],[Vector2(1.98,.55),.30,1]]
 for i in 7: loop.append(Vector2(lerpf(1.58,-1.58,i/6.),.035))
 for i in 8:
  var a=lerpf(-PI*.62,-PI*1.5,i/7.)
  loop.append(centers[0][0]+Vector2(cos(a),sin(a))*centers[0][1])
 for i in 5:
  var t=(i+1)/6.
  loop.append(Vector2(lerpf(-1.98,1.98,t),.83-.022*sin(t*3.*PI)*sin(t*3.*PI)))
 for i in 8:
  var a=lerpf(PI*.5,-PI*.38,i/7.)
  loop.append(centers[1][0]+Vector2(cos(a),sin(a))*centers[1][1])
 var n=loop.size()
 var middle=Vector2(0.,.45)
 for side in [-1.,1.]:
  var far=0.
  f.cloth("2b2a27")
  f.joint=Vector2(0.,-1.)
  var first:int=f.points.size()
  for i in n+1:
   var p:Vector2=loop[i%n]
   var along:Vector2=(loop[(i+1)%n]-loop[(i+n-1)%n]).normalized()
   var out=Vector2(-along.y,along.x)
   if out.dot(p-middle)<0.: out=-out
   if i: far+=p.distance_to(loop[i-1])
   for v in [[-.215,.030,out],[.215,.030,out],[.215,-.030,-out],[-.215,-.030,-out]]:
    var q=p+out*v[1]
    f.put(Vector3(side*.98+v[0],q.y,q.x),Vector3(signf(v[0])*.35,v[2].y,v[2].x),Vector2(far,v[0]))
  for i in n:
   var a=first+i*4
   for pair in [[0,1],[1,2],[2,3],[3,0]]:
    f.tri(a+pair[0],a+pair[1],a+4+pair[1])
    f.tri(a+pair[0],a+4+pair[1],a+4+pair[0])
  f.joint=Vector2.ZERO
  for z in SIZES.tank.axles:
   f.joint=Vector2(z,.34)
   for half in [-1.,1.]:
    f.cloth(RUBBER).tube(Vector3(side*.98+half*.105,.34,z),.275,.275,.13,Vector3(0.,0.,PI*.5),18)
   f.tint(skirts).tube(Vector3(side*(.98+.172),.34,z),.205,.185,.03,Vector3(0.,0.,-side*PI*.5),16)
   f.tint(STEEL).tube(Vector3(side*(.98+.195),.34,z),.075,.060,.05,Vector3(0.,0.,-side*PI*.5),10)
   f.tint(BLACK)
   for k in 6: f.tube(Vector3(side*(.98+.187),.34+cos(k*TAU/6.)*.135,z+sin(k*TAU/6.)*.135),.020,.020,.012,Vector3(0.,0.,PI*.5),6)
   f.joint=Vector2.ZERO
  for end in centers:
   f.tint(STEEL).tube(Vector3(side*.98,end[0].y,end[0].x),end[1]-.05,end[1]-.05,.30,Vector3(0.,0.,PI*.5),16)
   f.tint(BLACK).tube(Vector3(side*1.14,end[0].y,end[0].x),.13,.11,.05,Vector3(0.,0.,-side*PI*.5),12)
   for k in 9: f.tint(STEEL).box(Vector3(side*1.135,end[0].y+cos(k*TAU/9.)*.20,end[0].x+sin(k*TAU/9.)*.20),Vector3(.020,.075,.050),Vector3(k*TAU/9.,0.,0.),Vector2.ONE,.006)
  for z in [-1.05,0.,1.05]: f.tint(STEEL).tube(Vector3(side*.94,.735,z),.060,.060,.22,Vector3(0.,0.,PI*.5),10)

static func tank(f,paint:String,heavy:bool):
 f.rigged=true
 var dark=Color(paint).darkened(.30).to_html(false)
 tracks(f,dark)
 f.tint(paint)
 f.prism([Vector2(-2.34,.72),Vector2(-1.34,1.03),Vector2(2.26,1.03),Vector2(2.40,.80),Vector2(2.18,.34),Vector2(-1.86,.34)],1.46,1.50,.035)
 # Sponsons over the tracks and thin mudguards at the ends.
 for side in [-1.,1.]:
  f.tint(paint).box(Vector3(side*.98,.965,.46),Vector3(.50,.13,3.52),Vector3.ZERO,Vector2.ONE,.030)
  f.limb([Vector3(side*.98,.93,-1.28),Vector3(side*.98,.925,-1.80),Vector3(side*.98,.86,-2.16),Vector3(side*.98,.70,-2.38)],[Vector2(.245,.018),Vector2(.245,.018),Vector2(.245,.018),Vector2(.235,.016)],6)
  f.limb([Vector3(side*.98,.94,2.20),Vector3(side*.98,.88,2.36),Vector3(side*.98,.72,2.46)],[Vector2(.245,.018),Vector2(.245,.018),Vector2(.235,.016)],6)
  # Boxes, tools and a towing cable along the top.
  f.tint(dark).box(Vector3(side*1.02,1.085,-.55),Vector3(.34,.15,.78)).box(Vector3(side*1.02,1.085,1.62),Vector3(.34,.15,.86))
  f.tint(STEEL)
  for z in [-.78,-.32,1.38,1.86]: f.box(Vector3(side*1.195,1.10,z),Vector3(.014,.07,.05),Vector3.ZERO,Vector2.ONE,.004)
  rod(f,[Vector3(side*.84,1.065,1.30),Vector3(side*.86,1.075,.50),Vector3(side*.80,1.070,-.30),Vector3(side*.70,1.060,-1.10)],.018)
  # Lamps behind a guard, hooks and tail lamps.
  lamp(f,Vector3(side*.60,.945,-1.78),.072,BLACK)
  f.tint(BLACK)
  rod(f,[Vector3(side*.48,.90,-1.80),Vector3(side*.48,1.04,-1.84),Vector3(side*.72,1.04,-1.84),Vector3(side*.72,.90,-1.80)],.012,5)
  f.tint(STEEL).tube(Vector3(side*.42,.56,-2.14),.055,.055,.05,Vector3(0.,0.,PI*.5),10).tube(Vector3(side*.42,.56,2.33),.055,.055,.05,Vector3(0.,0.,PI*.5),10)
  f.tint("ff3b22",true).box(Vector3(side*.66,.86,2.375),Vector3(.12,.06,.02),Vector3(-.5,0.,0.),Vector2.ONE,.006)
  # Silencers on the back plate.
  f.tint("5b4436").tube(Vector3(side*.36,.94,2.42),.085,.085,.46,Vector3(0.,0.,PI*.5),12)
  # Side skirts: plates on a tank, thick blocks on the heavy one.
  if heavy:
   for k in 6:
    f.tint(RUST if k%3==1 else dark).box(Vector3(side*1.265,.70,-1.62+k*.66),Vector3(.10,.50,.61),Vector3.ZERO,Vector2.ONE,.026)
    f.tint(BLACK).box(Vector3(side*1.318,.70,-1.62+k*.66),Vector3(.014,.30,.38),Vector3.ZERO,Vector2.ONE,.004)
  else:
   for k in 4: f.tint(paint if k%2 else dark).box(Vector3(side*1.225,.80,-1.25+k*.84),Vector3(.026,.30,.80),Vector3(0.,0.,side*.05),Vector2.ONE,.008)
 # Driver's hatch, engine louvres and track links hung on the nose.
 f.tint(dark).tube(Vector3(-.32,1.050,-1.02),.21,.19,.05,Vector3.ZERO,16)
 f.tint(GLASS).box(Vector3(-.32,1.085,-1.24),Vector3(.20,.055,.05),Vector3(.3,0.,0.))
 f.tint(BLACK).box(Vector3(0.,1.036,1.66),Vector3(1.16,.020,.98),Vector3.ZERO,Vector2.ONE,0.)
 f.tint(dark)
 for k in 9: f.box(Vector3(0.,1.055,1.24+k*.105),Vector3(1.14,.022,.055),Vector3(.5,0.,0.),Vector2.ONE,0.)
 f.cloth("2b2a27")
 for k in 6: f.box(Vector3(-.50+k*.20,.865,-1.94),Vector3(.18,.055,.24),Vector3(-.30,0.,0.),Vector2.ONE,.014)
 if heavy:
  for k in 6: f.tint(RUST if k%2 else dark).box(Vector3(-.60+k*.24,.965,-1.60),Vector3(.22,.085,.34),Vector3(-.30,0.,0.),Vector2.ONE,.016)
  f.tint("ff4a22",true).box(Vector3(0.,.94,2.405),Vector3(.80,.05,.03),Vector3(-.5,0.,0.),Vector2.ONE,.006)

# The turret turns about the origin, which sits on the deck.
static func turret(f,paint:String,heavy:bool):
 var dark=Color(paint).darkened(.30).to_html(false)
 var k=1.12 if heavy else 1.
 f.tint(BLACK).tube(Vector3(0.,-.01,.05),.74,.74,.06,Vector3.ZERO,26)
 f.tint(paint)
 dome(f,[[.02,.74*k,-.84*k,1.02*k],[.09,.90*k,-1.02*k,1.22*k],[.22,.93*k,-1.06*k,1.28*k],[.38,.84*k,-.90*k,1.20*k],[.50,.68*k,-.60*k,1.02*k],[.545,.56*k,-.44*k,.90*k]],.56)
 # Mantlet and barrel with its sleeve and brake.
 var bores=[-.24,.24] if heavy else [0.]
 f.rigged=true
 f.joint=Vector2(-.90*k,20.28)
 f.tint(dark).ball(Vector3(0.,.28,-.96*k),Vector3(.50 if heavy else .34,.23,.26),Vector3.ZERO,14)
 for x in bores:
  f.tint(dark).tube(Vector3(x,.28,-1.36),.125,.098,.50,Vector3(-PI*.5,0.,0.),14)
  f.tint(paint).tube(Vector3(x,.28,-2.20),.078,.064,1.40,Vector3(-PI*.5,0.,0.),14).tube(Vector3(x,.28,-2.25),.105,.105,.36,Vector3(PI*.5,0.,0.),14)
  f.tint(BLACK).tube(Vector3(x,.28,-2.98),.105,.100,.26,Vector3(-PI*.5,0.,0.),14).tube(Vector3(x,.28,-3.115),.055,.055,.012,Vector3(PI*.5,0.,0.),12)
 f.joint=Vector2.ZERO
 # Commander's cupola with glass blocks, loader's hatch and the roof gun.
 f.tint(dark).tube(Vector3(.32,.60,.34),.25,.23,.15,Vector3.ZERO,18).tube(Vector3(.32,.690,.34),.19,.17,.035,Vector3.ZERO,16).tube(Vector3(-.30,.565,.34),.21,.20,.05,Vector3.ZERO,16)
 for i in 7: f.tint(GLASS).box(Vector3(.32+sin(i*TAU/7.)*.235,.615,.34+cos(i*TAU/7.)*.235),Vector3(.10,.055,.03),Vector3(0.,i*TAU/7.,0.))
 f.tint(BLACK)
 rod(f,[Vector3(.32,.68,.12),Vector3(.32,.84,.08)],.018)
 f.box(Vector3(.32,.87,.02),Vector3(.065,.085,.40)).tube(Vector3(.32,.88,-.38),.016,.013,.44,Vector3(-PI*.5,0.,0.),8).box(Vector3(.22,.85,.04),Vector3(.12,.13,.17))
 f.tint(RUST).box(Vector3(-.30,.598,.34),Vector3(.26,.014,.10),Vector3.ZERO,Vector2.ONE,.004)
 # Smoke tubes on the cheeks, and a rack of kit across the back.
 for side in [-1.,1.]:
  for i in 4: f.tint(STEEL).tube(Vector3(side*(.80+i*.045)*k,.36,(-.46+i*.095)*k),.036,.036,.16,Vector3(-1.05,0.,-side*.55),10)
  f.tint(BLACK)
  rod(f,[Vector3(side*.66*k,.16,1.12*k),Vector3(side*.64*k,.16,1.46*k),Vector3(0.,.16,1.50*k)],.014,5)
  rod(f,[Vector3(side*.66*k,.38,1.06*k),Vector3(side*.64*k,.38,1.46*k),Vector3(0.,.38,1.50*k)],.014,5)
  rod(f,[Vector3(side*.64*k,.16,1.46*k),Vector3(side*.64*k,.38,1.46*k)],.012,5)
 f.cloth("77704f").tube(Vector3(-.10,.30,1.34*k),.11,.11,.92,Vector3(0.,0.,PI*.5),10)
 f.cloth("57593a").box(Vector3(.44,.29,1.34*k),Vector3(.30,.22,.20),Vector3.ZERO,Vector2.ONE,.050)
 f.tint(BLACK).tube(Vector3(-.56*k,1.10,.92*k),.010,.005,1.20,Vector3.ZERO,5)
 f.tint("ff4a22",true).ball(Vector3(-.44,.47,-.62),Vector3(.055,.045,.055),Vector3.ZERO,8)
 if heavy:
  # Rocket boxes on the sides and armour blocks over the front.
  for side in [-1.,1.]:
   f.tint(dark).box(Vector3(side*1.20,.40,.28),Vector3(.32,.40,1.06),Vector3(.20,0.,0.),Vector2.ONE,.030)
   for i in 4: f.tint("ff8a2a",true).tube(Vector3(side*1.20-.075+(i%2)*.15,.43+(i/2)*.16,-.265-(i/2)*.03),.050,.050,.02,Vector3(PI*.5+.2,0.,0.),10)
   for i in 3: f.tint(RUST if i==1 else paint).box(Vector3(side*(.36+i*.21),.40,(-.99+i*.13)*k),Vector3(.20,.24,.085),Vector3(-.34,-side*.40,0.),Vector2.ONE,.016)
