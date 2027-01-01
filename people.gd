extends RefCounted
# Sculpts a person: boots, trousers, vest, arms that hold something, a head and
# what is on it. Drawn 1.78 m tall, facing negative Z, then set to this world's size.
const SIZE=.85
const DARK="23221f"
const WOOD="7a5230"
const SKIN="b98a63"

# Keys of a look: top, legs, vest, boots, gloves, skin, hat and its colour, bulk,
# hold (what the hands carry) and pack. An empty vest leaves it off.
static func build(f,look:Dictionary):
 f.rigged=true
 f.frame=f.frame.scaled_local(Vector3.ONE*SIZE)
 var bulk:float=look.get("bulk",1.)
 if not look.get("bust",false): legs(f,look,bulk)
 torso(f,look,bulk)
 head(f,look)
 var hands=hold(f,look.get("hold","none"),look)
 for side in [-1.,1.]: arm(f,look,bulk,side,hands[0 if side<0. else 1])
 pack(f,look.get("pack",""))
 f.joint=Vector2.ZERO

static func legs(f,look:Dictionary,bulk:float):
 var w=lerpf(1.,bulk,.6)
 for side in [-1.,1.]:
  f.joint=Vector2(1. if side<0. else 2.,0.)
  var x=side*.098*w
  f.cloth(look.legs).limb([Vector3(x*.86,.985,.008),Vector3(x,.86,.006),Vector3(x*1.05,.70,0.),Vector3(x*1.10,.585,-.008),Vector3(x*1.12,.52,-.014),Vector3(x*1.13,.45,-.004),Vector3(x*1.14,.37,.014),Vector3(x*1.15,.30,.010),Vector3(x*1.15,.262,.004),Vector3(x*1.15,.235,.004)],
   [Vector2(.096,.112)*w,Vector2(.101,.113)*w,Vector2(.090,.099)*w,Vector2(.078,.086)*w,Vector2(.073,.082)*w,Vector2(.069,.074)*w,Vector2(.070,.079)*w,Vector2(.071,.078)*w,Vector2(.069,.073),Vector2(.054,.058)],9)
  # Cargo pocket and knee pad.
  f.box(Vector3(x+side*.088*w,.74,.006),Vector3(.030,.15,.125),Vector3(0.,0.,side*.05),Vector2.ONE,.014)
  if look.get("pads",true): f.cloth(DARK).ball(Vector3(x*1.12,.520,-.076),Vector3(.056,.070,.030),Vector3.ZERO,8)
  # Boot: shaft, foot and sole.
  f.cloth(look.get("boots","2f2921")).limb([Vector3(x*1.15,.295,.006),Vector3(x*1.16,.20,.008),Vector3(x*1.17,.12,.010),Vector3(x*1.18,.075,.004)],[Vector2(.061,.066),Vector2(.055,.060),Vector2(.049,.058),Vector2(.047,.064)],9)
  f.limb([Vector3(x*1.18,.052,.072),Vector3(x*1.18,.060,.030),Vector3(x*1.19,.060,-.040),Vector3(x*1.21,.046,-.110),Vector3(x*1.22,.038,-.160)],[Vector2(.040,.034),Vector2(.047,.050),Vector2(.049,.046),Vector2(.052,.034),Vector2(.042,.026)],8)
  f.cloth("171614").box(Vector3(x*1.20,.013,-.045),Vector3(.100,.026,.285),Vector3(0.,-side*.05,0.),Vector2.ONE,.010)
 f.joint=Vector2.ZERO
 f.cloth(look.legs).limb([Vector3(0.,.885,.008),Vector3(0.,.94,.008),Vector3(0.,1.00,.004),Vector3(0.,1.06,0.)],[Vector2(.135,.095)*w,Vector2(.172,.118)*w,Vector2(.170,.116)*w,Vector2(.160,.108)*w],12)
 f.cloth(DARK).limb([Vector3(0.,.995,.004),Vector3(0.,1.00,.004),Vector3(0.,1.035,.002),Vector3(0.,1.04,.002)],[Vector2(.170,.118)*w,Vector2(.180,.126)*w,Vector2(.178,.124)*w,Vector2(.168,.116)*w],12,Vector3.RIGHT,false)
 f.tint("8a8672").box(Vector3(0.,1.017,-.128*w),Vector3(.050,.034,.014))

static func torso(f,look:Dictionary,b:float):
 f.joint=Vector2(3.,1.)
 f.cloth(look.top).limb([Vector3(0.,1.02,.002),Vector3(0.,1.12,0.),Vector3(0.,1.24,-.004),Vector3(0.,1.35,-.004),Vector3(0.,1.425,0.),Vector3(0.,1.475,.008),Vector3(0.,1.515,.012),Vector3(0.,1.545,.010)],
  [Vector2(.158,.108)*b,Vector2(.161,.112)*b,Vector2(.178,.124)*b,Vector2(.190,.126)*b,Vector2(.184,.110)*b,Vector2(.140,.088)*b,Vector2(.083,.072),Vector2(.064,.064)],12)
 var vest:String=look.get("vest","")
 if vest!="":
  var deep=.120*b
  f.cloth(vest)
  f.box(Vector3(0.,1.275,-deep-.018),Vector3(.285*b,.33,.058),Vector3(.03,0.,0.),Vector2(.80,1.),.022)
  f.box(Vector3(0.,1.275,deep+.012),Vector3(.300*b,.35,.060),Vector3(-.03,0.,0.),Vector2(.82,1.),.022)
  f.limb([Vector3(0.,1.095,0.),Vector3(0.,1.105,0.),Vector3(0.,1.235,0.),Vector3(0.,1.245,0.)],[Vector2(.165,.116)*b,Vector2(.184,.132)*b,Vector2(.198,.140)*b,Vector2(.182,.124)*b],12,Vector3.RIGHT,false)
  for side in [-1.,1.]:
   var x=side*.098*b
   f.limb([Vector3(x,1.405,-deep-.030),Vector3(x*1.05,1.462,-.084),Vector3(x*1.08,1.488,-.020),Vector3(x*1.08,1.486,.040),Vector3(x*1.04,1.450,.094),Vector3(x,1.400,deep+.020)],[Vector2(.030,.012),Vector2(.032,.014),Vector2(.034,.014),Vector2(.034,.014),Vector2(.032,.014),Vector2(.030,.012)],6)
  # Magazine pouches with flaps, a radio at the shoulder and a pouch at the hip.
  var gear:String=look.get("gear",vest)
  for k in 3:
   var x=(k-1)*.094*b
   f.cloth(gear).box(Vector3(x,1.160,-deep-.066),Vector3(.076,.135,.048),Vector3.ZERO,Vector2.ONE,.014)
   f.cloth(DARK).box(Vector3(x,1.212,-deep-.070),Vector3(.080,.040,.056),Vector3.ZERO,Vector2.ONE,.012)
  f.box(Vector3(-.088*b,1.365,-deep-.058),Vector3(.046,.095,.034),Vector3.ZERO,Vector2.ONE,.010)
  f.tint(DARK).tube(Vector3(-.104*b,1.475,-deep-.054),.006,.004,.15)
 f.joint=Vector2.ZERO
 if not look.get("bust",false):
  f.cloth(look.get("gear",vest if vest!="" else look.legs)).box(Vector3(-.178*b,.965,.045),Vector3(.056,.13,.115),Vector3(0.,0.,.06),Vector2.ONE,.018)
  f.cloth(DARK).box(Vector3(.172*b,.930,-.02),Vector3(.046,.165,.075),Vector3(0.,0.,-.05),Vector2(1.,1.),.014)

static func head(f,look:Dictionary):
 f.joint=Vector2(3.,1.)
 var skin:String=look.get("skin",SKIN)
 var hat:String=look.get("hat","helmet")
 var tone:String=look.get("cap","4a4f38")
 var face:String=look.get("face","goggles")
 # The head leans a little over the stock of a shouldered weapon.
 var c=Vector3(.018 if look.get("hold","none") in ["rifle","carbine","launcher"] else 0.,0.,-.012)
 var wrapped:bool=face in ["balaclava","gasmask","visor"]
 var flesh:String=look.get("wrap",DARK) if wrapped else skin
 f.cloth(flesh)
 f.limb([Vector3(0.,1.49,.012),Vector3(0.,1.55,.008),c+Vector3(0.,1.61,.012)],[.060,.052,.052],9,Vector3.RIGHT,false)
 var rows=[]
 for r in [[1.552,0.,0.,-.040],[1.558,.026,.026,-.046],[1.578,.044,.050,-.036],[1.604,.057,.072,-.018],[1.636,.065,.085,-.006],[1.672,.071,.092,.002],[1.708,.074,.096,.006],[1.744,.073,.094,.008],[1.776,.060,.078,.010],[1.798,.034,.046,.012],[1.804,0.,0.,.012]]:
  rows.append(f.ring(c+Vector3(0.,r[0],r[3]),Vector3.RIGHT,Vector3.BACK,Vector2(r[1],r[2]),12))
 f.skin(rows)
 if not wrapped:
  f.limb([c+Vector3(0.,1.700,-.088),c+Vector3(0.,1.675,-.102),c+Vector3(0.,1.655,-.104)],[.009,.013,.015],6)
  f.cloth(Color(skin).darkened(.28).to_html(false)).box(c+Vector3(0.,1.622,-.086),Vector3(.040,.008,.010),Vector3.ZERO,Vector2.ONE,.003)
  for side in [-1.,1.]:
   f.cloth(skin).ball(c+Vector3(side*.074,1.676,.012),Vector3(.011,.027,.017),Vector3.ZERO,6)
   if face!="goggles":
    f.cloth("ece6da").ball(c+Vector3(side*.030,1.694,-.084),Vector3(.014,.008,.008),Vector3.ZERO,6)
    f.cloth("1b1512").ball(c+Vector3(side*.030,1.694,-.090),Vector3(.0065,.0070,.005),Vector3.ZERO,6)
    f.cloth(look.get("hair","2a1f18")).box(c+Vector3(side*.030,1.712,-.088),Vector3(.034,.007,.010),Vector3(0.,0.,side*-.10),Vector2.ONE,.003)
 if face=="beard": f.cloth(look.get("hair","2a1f18")).limb([c+Vector3(0.,1.545,-.052),c+Vector3(0.,1.575,-.050),c+Vector3(0.,1.606,-.030),c+Vector3(0.,1.632,-.012)],[Vector2(.030,.028),Vector2(.049,.050),Vector2(.061,.066),Vector2(.066,.072)],10,Vector3.RIGHT,false)
 match face:
  "goggles","balaclava":
   f.cloth(DARK).limb([c+Vector3(0.,1.682,.002),c+Vector3(0.,1.686,.002),c+Vector3(0.,1.704,.002),c+Vector3(0.,1.708,.002)],[Vector2(.073,.094),Vector2(.079,.101),Vector2(.079,.101),Vector2(.075,.096)],12,Vector3.RIGHT,false)
   for side in [-1.,1.]:
    f.cloth(DARK).box(c+Vector3(side*.033,1.692,-.094),Vector3(.060,.050,.030),Vector3(0.,side*-.30,0.),Vector2.ONE,.012)
    f.tint("18323d").box(c+Vector3(side*.034,1.692,-.108),Vector3(.048,.036,.012),Vector3(0.,side*-.30,0.),Vector2.ONE,.005)
  "gasmask":
   f.cloth("2b2c28").ball(c+Vector3(0.,1.640,-.070),Vector3(.056,.060,.050))
   f.tint("3a3d36").tube(c+Vector3(.032,1.605,-.118),.030,.030,.046,Vector3(PI*.5,-.45,0.))
   for side in [-1.,1.]: f.tint("ffb042",true).ball(c+Vector3(side*.034,1.694,-.088),Vector3(.022,.021,.014),Vector3.ZERO,8)
  "visor":
   f.tint("15181a").ball(c+Vector3(0.,1.675,-.026),Vector3(.083,.088,.090),Vector3.ZERO,12)
   f.tint("ff4a22",true).box(c+Vector3(0.,1.692,-.112),Vector3(.096,.016,.012),Vector3.ZERO,Vector2.ONE,.004)
 match hat:
  "helmet": helmet(f,c,tone,look)
  "cap":
   dome(f,c,tone,Vector2(.082,.104),1.705,1.818,0.)
   f.cloth(tone).limb([c+Vector3(0.,1.722,-.084),c+Vector3(0.,1.720,-.120),c+Vector3(0.,1.712,-.158)],[Vector2(.064,.008),Vector2(.062,.008),Vector2(.042,.006)],8)
  "straw":
   dome(f,c,tone,Vector2(.084,.104),1.715,1.835,0.)
   f.cloth(tone).limb([c+Vector3(0.,1.716,0.),c+Vector3(0.,1.720,0.),c+Vector3(0.,1.734,0.)],[Vector2(.190,.205),Vector2(.188,.203),Vector2(.088,.108)],14,Vector3.RIGHT,false)
   f.cloth(DARK).limb([c+Vector3(0.,1.734,0.),c+Vector3(0.,1.756,0.)],[Vector2(.088,.108),Vector2(.087,.106)],12,Vector3.RIGHT,false)
  "hair","long":
   dome(f,c,tone,Vector2(.081,.104),1.690,1.820,-.030)
   if hat=="long": f.cloth(tone).limb([c+Vector3(0.,1.77,.060),c+Vector3(0.,1.68,.082),c+Vector3(0.,1.58,.080),c+Vector3(0.,1.50,.076)],[Vector2(.066,.040),Vector2(.072,.036),Vector2(.066,.030),Vector2(.046,.020)],8)
  "hood":
   dome(f,c,tone,Vector2(.090,.112),1.640,1.832,-.060)
   f.cloth(tone).limb([c+Vector3(0.,1.50,.020),c+Vector3(0.,1.555,.016),c+Vector3(0.,1.605,.018)],[Vector2(.108,.100),Vector2(.092,.090),Vector2(.078,.080)],10,Vector3.RIGHT,false)
 if look.has("scarf"):
  f.cloth(look.scarf).limb([Vector3(0.,1.498,.006),Vector3(0.,1.512,.004),Vector3(.004,1.545,.002),Vector3(0.,1.572,.004),Vector3(0.,1.580,.006)],[Vector2(.070,.070),Vector2(.098,.092),Vector2(.092,.090),Vector2(.074,.076),Vector2(.058,.060)],10,Vector3.RIGHT,false)
  f.limb([Vector3(.030,1.530,-.084),Vector3(.040,1.470,-.110),Vector3(.046,1.410,-.140)],[Vector2(.034,.014),Vector2(.038,.014),Vector2(.026,.008)],6)

# A cap of rows from a brim at y=low up to the crown. It can dip lower at the back.
static func dome(f,c:Vector3,tone:String,wide:Vector2,low:float,high:float,dip:float):
 var rows=[]
 for k in 7:
  var a=k/6.*PI*.5
  var row=PackedVector3Array()
  for i in 13:
   var b=TAU*(i%12)/12.
   var back=smoothstep(-.5,.6,sin(b))
   row.append(c+Vector3(cos(b)*wide.x*pow(cos(a),.72),lerpf(low+dip*back,high,pow(sin(a),.92)),.006+sin(b)*wide.y*pow(cos(a),.72)))
  rows.append(row)
 f.cloth(tone)
 f.skin(rows)

static func helmet(f,c:Vector3,tone:String,look:Dictionary):
 # Shell, rolled rim, liner and straps. It comes down over the ears and the neck.
 var drop=func(b): return -.040*smoothstep(-.75,.35,sin(b))
 var rows=[]
 for r in [[1.706,.088,.112,0.],[1.700,.104,.129,1.],[1.708,.110,.135,1.],[1.722,.107,.131,.9],[1.752,.104,.126,.45],[1.790,.093,.113,.1],[1.822,.070,.086,0.],[1.842,.040,.050,0.],[1.849,0.,0.,0.]]:
  var row=PackedVector3Array()
  for i in 15:
   var b=TAU*(i%14)/14.
   row.append(c+Vector3(cos(b)*r[1],r[0]+drop.call(b)*(r[3] if r[1]<.1 or r[3]<1. else 1.)*1.,.004+sin(b)*r[2]))
  rows.append(row)
 f.cloth(tone)
 f.skin(rows)
 f.cloth(DARK).limb([c+Vector3(0.,1.738,.004),c+Vector3(0.,1.760,.004)],[Vector2(.1085,.131),Vector2(.1055,.127)],14,Vector3.RIGHT,false)
 for side in [-1.,1.]: f.limb([c+Vector3(side*.086,1.690,-.030),c+Vector3(side*.072,1.620,-.045),c+Vector3(side*.030,1.556,-.062)],[Vector2(.008,.004),Vector2(.008,.004),Vector2(.008,.004)],5,Vector3.BACK)
 if look.get("mount",false):
  f.tint(DARK).box(c+Vector3(0.,1.775,-.122),Vector3(.036,.046,.026))
  for side in [-1.,1.]: f.tube(c+Vector3(side*.026,1.800,-.150),.020,.020,.070,Vector3(PI*.5-.35,0.,0.))
 if look.get("cross",false):
  f.tint("2f9d84").box(c+Vector3(0.,1.845,.004),Vector3(.086,.010,.030),Vector3.ZERO,Vector2.ONE,.002).box(c+Vector3(0.,1.846,.004),Vector3(.030,.010,.086),Vector3.ZERO,Vector2.ONE,.002)

# ---- Arms ----

# Where a bent arm puts its elbow. The hint says which way it points.
static func elbow(s:Vector3,w:Vector3,hint:Vector3,upper:float,fore:float) -> Vector3:
 var d=clampf(s.distance_to(w),.05,(upper+fore)*.995)
 var a=(upper*upper-fore*fore+d*d)/(2.*d)
 var h=sqrt(maxf(0.,upper*upper-a*a))
 var way=s.direction_to(w)
 return s+way*a+(hint-way*hint.dot(way)).normalized()*h

static func arm(f,look:Dictionary,b:float,side:float,wrist:Array):
 var s=Vector3(side*.188*b,1.425,0.)
 var w:Vector3=wrist[0]
 var e=elbow(s,w,wrist[1],.285,.275)
 var sleeve:String=look.top
 var bare:bool=look.get("bare",false)
 f.joint=Vector2(4.,.15)
 f.cloth(sleeve).ball(s+Vector3(-side*.012,-.002,0.),Vector3(.070*b,.072,.072))
 f.joint=Vector2(4.,1.)
 f.cloth(look.get("skin",SKIN) if bare else sleeve)
 f.limb([s+Vector3(0.,-.012,0.),s.lerp(e,.35),s.lerp(e,.75),e,e.lerp(w,.25),e.lerp(w,.6),e.lerp(w,.90)],[.061*b,.058*b,.050*b,.047,.046,.040,.034],8,Vector3.BACK)
 var gloves:String=look.get("gloves","3a3329")
 f.cloth(look.get("skin",SKIN) if gloves=="" else gloves)
 if not bare: f.limb([e.lerp(w,.86),e.lerp(w,.98)],[.039,.037],8,Vector3.BACK,false)
 # A closed fist: palm, thumb and a block of bent fingers.
 var way=e.direction_to(w)
 var palm=w+way*.045
 f.limb([w,palm,w+way*.082],[Vector2(.029,.024),Vector2(.041,.031),Vector2(.034,.027)],8,wrist[2] if wrist.size()>2 else Vector3.UP)
 f.limb([w+way*.02+Vector3(-side*.022,.012,0.),palm+Vector3(-side*.036,.018,-.014)],[.013,.010],6)

# ---- What the hands carry ----

# Returns the left and then the right hand: wrist, elbow hint and the palm's long side.
static func hold(f,kind:String,look:Dictionary) -> Array:
 f.joint=Vector2(4.,1.)
 match kind:
  "rifle","carbine":
   rifle(f,Vector3(.088,1.425,-.095),kind=="carbine")
   return [[Vector3(.030,1.350,-.415),Vector3(-.5,-1.,-.1)],[Vector3(.118,1.335,-.215),Vector3(.9,-.8,.2)]]
  "short":
   rifle(f,Vector3(.110,1.190,-.10),true)
   return [[Vector3(.045,1.118,-.400),Vector3(-.7,-.8,.1)],[Vector3(.140,1.102,-.200),Vector3(.9,-.5,.7)]]
  "launcher":
   var o=Vector3(.155,1.520,0.)
   f.tint("4f5238").tube(o+Vector3(0.,0.,-.10),.046,.046,1.04,Vector3(PI*.5,0.,0.))
   f.tint("2b2b27").tube(o+Vector3(0.,0.,.44),.060,.046,.13,Vector3(-PI*.5,0.,0.)).tube(o+Vector3(0.,0.,-.64),.056,.046,.06,Vector3(PI*.5,0.,0.))
   f.cloth(WOOD).tube(o+Vector3(0.,0.,.05),.056,.056,.24,Vector3(PI*.5,0.,0.))
   f.tint("596038").tube(o+Vector3(0.,0.,-.72),.036,.082,.16,Vector3(-PI*.5,0.,0.)).tube(o+Vector3(0.,0.,-.90),.082,.020,.22,Vector3(-PI*.5,0.,0.))
   f.tint("ff8a2a",true).tube(o+Vector3(0.,0.,-1.02),.022,.012,.04,Vector3(-PI*.5,0.,0.))
   f.tint(DARK).box(o+Vector3(0.,-.085,-.20),Vector3(.026,.105,.040),Vector3(-.25,0.,0.)).box(o+Vector3(0.,-.080,-.36),Vector3(.026,.095,.036)).box(o+Vector3(-.055,.055,-.25),Vector3(.036,.050,.10))
   return [[Vector3(.090,1.395,-.345),Vector3(-.6,-1.,0.)],[Vector3(.180,1.400,-.165),Vector3(.9,-.8,.1)]]
  "mg":
   var o=Vector3(.150,1.085,-.10)
   f.tint("2a2a28").box(o+Vector3(0.,0.,-.12),Vector3(.060,.100,.36)).box(o+Vector3(0.,.062,-.10),Vector3(.050,.026,.24))
   f.tube(o+Vector3(0.,.010,-.62),.019,.016,.66,Vector3(-PI*.5,0.,0.)).tube(o+Vector3(0.,.010,-.97),.026,.026,.09,Vector3(PI*.5,0.,0.))
   f.tint("3c3d3a").tube(o+Vector3(0.,-.022,-.50),.011,.011,.40,Vector3(PI*.5,0.,0.))
   for k in 5: f.tube(o+Vector3(0.,.010,-.36-k*.055),.027,.027,.022,Vector3(PI*.5,0.,0.))
   f.cloth(DARK).box(o+Vector3(0.,-.012,.16),Vector3(.042,.110,.22),Vector3.ZERO,Vector2(.9,1.))
   f.tint("6b4a2c").box(o+Vector3(-.010,-.125,-.14),Vector3(.135,.150,.170))
   f.tint("c69a3d")
   for k in 6: f.tube(o+Vector3(-.045-k*.004,-.030-k*.014,-.14),.009,.005,.075,Vector3(PI*.5,0.,0.),5)
   f.tint("2a2a28").box(o+Vector3(0.,.105,-.22),Vector3(.018,.018,.16)).box(o+Vector3(0.,.085,-.15),Vector3(.014,.040,.018)).box(o+Vector3(0.,.085,-.29),Vector3(.014,.040,.018))
   for side in [-1.,1.]: f.tube(o+Vector3(side*.040,-.030,-.74),.008,.006,.24,Vector3(1.15,side*.25,0.))
   return [[Vector3(.060,1.175,-.320),Vector3(-1.,-.5,.1)],[Vector3(.185,1.030,.020),Vector3(.9,-.3,.9)]]
  "flamer":
   var o=Vector3(.145,1.100,-.12)
   f.tint("3a3935").tube(o+Vector3(0.,0.,-.20),.026,.026,.62,Vector3(PI*.5,0.,0.)).tube(o+Vector3(0.,0.,-.56),.040,.052,.13,Vector3(-PI*.5,0.,0.))
   f.tint("d9792a").tube(o+Vector3(0.,-.060,-.24),.032,.032,.20,Vector3(PI*.5,0.,0.))
   f.tint("ffb042",true).ball(o+Vector3(0.,.032,-.645),Vector3(.018,.030,.018),Vector3.ZERO,6)
   f.cloth(DARK).limb([o+Vector3(.02,-.02,.10),o+Vector3(.10,-.14,.16),o+Vector3(.10,-.06,.34),o+Vector3(.02,.10,.40)],[.014,.014,.014,.014],6)
   return [[Vector3(.060,1.055,-.400),Vector3(-.8,-.8,.1)],[Vector3(.170,1.030,-.095),Vector3(.9,-.4,.7)]]
  "shotgun":
   var o=Vector3(.120,1.150,-.10)
   f.cloth(WOOD).box(o+Vector3(0.,-.020,.10),Vector3(.040,.080,.24),Vector3(.18,0.,0.),Vector2(.8,1.)).box(o+Vector3(0.,-.018,-.37),Vector3(.046,.046,.20))
   f.tint("2c2b29").box(o+Vector3(0.,0.,-.12),Vector3(.042,.066,.22))
   for x in [-.014,.014]: f.tube(o+Vector3(x,.012,-.44),.0145,.0145,.46,Vector3(PI*.5,0.,0.))
   return [[Vector3(.050,1.075,-.405),Vector3(-.7,-.8,.1)],[Vector3(.145,1.085,-.100),Vector3(.9,-.5,.8)]]
  "radio":
   f.tint(DARK).box(Vector3(.120,1.640,-.035),Vector3(.042,.150,.046),Vector3(.1,0.,-.12))
   return [[Vector3(-.235,.915,-.080),Vector3(-.5,0.,1.),Vector3.BACK],[Vector3(.150,1.530,-.055),Vector3(1.,-.6,-.4)]]
  "kit":
   f.cloth("eceadd").box(Vector3(.262,.700,-.085),Vector3(.130,.230,.330),Vector3.ZERO,Vector2(.9,.92),.030)
   f.tint("2f9d84").box(Vector3(.330,.700,-.085),Vector3(.010,.040,.120)).box(Vector3(.331,.700,-.085),Vector3(.010,.120,.040))
   f.cloth(DARK).limb([Vector3(.262,.820,-.150),Vector3(.262,.870,-.110),Vector3(.262,.870,-.060),Vector3(.262,.820,-.020)],[.010,.011,.011,.010],6)
   return [[Vector3(-.130,1.180,-.290),Vector3(-.9,-.9,.2)],[Vector3(.255,.940,-.060),Vector3(.5,0.,1.),Vector3.BACK]]
  "glasses":
   var o=Vector3(0.,1.690,-.150)
   f.tint(DARK)
   for x in [-.034,.034]: f.tube(o+Vector3(x,0.,-.030),.032,.024,.13,Vector3(PI*.5,0.,0.))
   f.box(o+Vector3(0.,.004,-.020),Vector3(.050,.022,.040))
   for x in [-.034,.034]: f.tint("6fd6ff",true).tube(o+Vector3(x,0.,-.097),.026,.026,.008,Vector3(PI*.5,0.,0.))
   return [[Vector3(-.080,1.620,-.155),Vector3(-1.,-.8,-.3)],[Vector3(.080,1.620,-.155),Vector3(1.,-.8,-.3)]]
  "wheel": return [[Vector3(-.165,1.075,-.300),Vector3(-.8,-.8,.1)],[Vector3(.165,1.075,-.300),Vector3(.8,-.8,.1)]]
  "grips": return [[Vector3(-.120,1.215,-.330),Vector3(-.8,-.8,.1)],[Vector3(.120,1.215,-.330),Vector3(.8,-.8,.1)]]
  "wave": return [[Vector3(-.330,1.800,-.060),Vector3(-1.,-.2,-.2),Vector3.RIGHT],[Vector3(.255,.930,-.070),Vector3(.5,0.,1.),Vector3.BACK]]
  "hoe":
   f.cloth(WOOD).tube(Vector3(.05,1.02,-.33),.013,.013,1.45,Vector3(.35,0.,.30))
   return [[Vector3(-.020,1.250,-.290),Vector3(-.8,-.8,.2)],[Vector3(.160,1.020,-.230),Vector3(.9,-.4,.6)]]
  "rod":
   f.cloth(WOOD).limb([Vector3(.06,1.02,-.22),Vector3(.05,1.20,-.60),Vector3(.02,1.62,-1.45),Vector3(0.,1.86,-2.05),Vector3(0.,1.90,-2.35)],[.015,.013,.010,.007,.004],5)
   f.tint(DARK).tube(Vector3(.06,1.05,-.34),.032,.032,.05,Vector3(0.,0.,PI*.5),8)
   f.cloth("e8e6df").limb([Vector3(0.,1.90,-2.35),Vector3(0.,.9,-2.75),Vector3(0.,-.30,-2.95)],[.003,.003,.003],3)
   return [[Vector3(-.010,1.120,-.400),Vector3(-.9,-.8,.1)],[Vector3(.110,1.000,-.240),Vector3(.9,-.6,.6)]]
  "basket":
   f.cloth("a98146").limb([Vector3(0.,.97,-.33),Vector3(0.,1.00,-.33),Vector3(0.,1.10,-.34),Vector3(0.,1.13,-.34)],[Vector2(.13,.10),Vector2(.17,.13),Vector2(.20,.15),Vector2(.19,.14)],12)
   for k in 6: f.cloth("d8612c" if k%2 else "c9b23a").ball(Vector3(sin(k*1.1)*.10,1.145,-.34+cos(k*1.1)*.07),Vector3.ONE*.045,Vector3.ZERO,6)
   return [[Vector3(-.185,1.030,-.290),Vector3(-.9,-.3,.6)],[Vector3(.185,1.030,-.290),Vector3(.9,-.3,.6)]]
 return [[Vector3(-.245,.920,-.060),Vector3(-.5,0.,1.),Vector3.BACK],[Vector3(.245,.920,-.060),Vector3(.5,0.,1.),Vector3.BACK]]

# The bore starts at o and runs along negative Z.
static func rifle(f,o:Vector3,black:bool):
 var steel="27272a" if black else "2d2b28"
 var wood="23241f" if black else WOOD
 f.tint(steel).box(o+Vector3(0.,-.012,-.17),Vector3(.036,.064,.235)).box(o+Vector3(0.,.026,-.15),Vector3(.030,.020,.17))
 if black:
  f.cloth(wood).box(o+Vector3(0.,-.012,-.36),Vector3(.046,.050,.19)).box(o+Vector3(0.,-.018,.035),Vector3(.034,.090,.10),Vector3.ZERO,Vector2(.9,.8))
  f.tint(steel).tube(o+Vector3(0.,.004,-.04),.014,.014,.14,Vector3(PI*.5,0.,0.)).tube(o+Vector3(0.,.060,-.17),.019,.019,.12,Vector3(PI*.5,0.,0.)).box(o+Vector3(0.,.040,-.17),Vector3(.016,.020,.06))
  f.tube(o+Vector3(0.,0.,-.53),.010,.010,.20,Vector3(PI*.5,0.,0.)).tube(o+Vector3(0.,0.,-.66),.019,.019,.15,Vector3(PI*.5,0.,0.))
 else:
  f.cloth(wood).box(o+Vector3(0.,-.030,.020),Vector3(.034,.090,.185),Vector3(.14,0.,0.),Vector2(.85,1.)).box(o+Vector3(0.,-.014,-.37),Vector3(.042,.046,.175)).tube(o+Vector3(0.,.022,-.37),.017,.017,.16,Vector3(PI*.5,0.,0.))
  f.tint(steel).tube(o+Vector3(0.,0.,-.58),.010,.010,.28,Vector3(PI*.5,0.,0.)).tube(o+Vector3(0.,.022,-.50),.009,.009,.12,Vector3(PI*.5,0.,0.)).tube(o+Vector3(0.,0.,-.73),.014,.014,.05,Vector3(PI*.5,0.,0.))
  f.box(o+Vector3(0.,.028,-.66),Vector3(.010,.056,.018)).box(o+Vector3(0.,.044,-.26),Vector3(.018,.018,.030))
 # Curved magazine, trigger guard and grip.
 for k in 3: f.box(o+Vector3(0.,-.068-k*.046,-.205-k*k*.008),Vector3(.026,.056,.060),Vector3(-.10-k*.14,0.,0.),Vector2.ONE,.006)
 f.box(o+Vector3(0.,-.062,-.125),Vector3(.008,.006,.060),Vector3.ZERO,Vector2.ONE,.002)
 f.cloth(wood).box(o+Vector3(0.,-.076,-.082),Vector3(.030,.092,.040),Vector3(.30,0.,0.),Vector2.ONE,.010)

static func pack(f,kind:String):
 f.joint=Vector2(3.,1.)
 match kind:
  "radio":
   f.cloth("4e5338").box(Vector3(0.,1.270,.235),Vector3(.300,.400,.150),Vector3.ZERO,Vector2(.94,.92),.028)
   f.tint("33352c").box(Vector3(0.,1.420,.240),Vector3(.240,.110,.120))
   f.cloth("3f432e")
   for x in [-.085,.085]: f.box(Vector3(x,1.190,.322),Vector3(.120,.170,.050),Vector3.ZERO,Vector2.ONE,.016)
   f.tint(DARK).tube(Vector3(.110,1.56,.250),.012,.009,.20).tube(Vector3(.110,2.10,.250),.007,.004,.92)
   f.tint("ffd05a",true).ball(Vector3(.110,2.570,.250),Vector3.ONE*.030,Vector3.ZERO,6)
  "medic":
   f.cloth("e4e2d4").box(Vector3(0.,1.270,.240),Vector3(.320,.420,.170),Vector3.ZERO,Vector2(.92,.90),.040)
   f.tint("2f9d84").box(Vector3(0.,1.300,.326),Vector3(.170,.052,.012),Vector3.ZERO,Vector2.ONE,.004).box(Vector3(0.,1.300,.327),Vector3(.052,.170,.012),Vector3.ZERO,Vector2.ONE,.004)
   f.box(Vector3(0.,1.474,.240),Vector3(.150,.010,.046),Vector3.ZERO,Vector2.ONE,.002).box(Vector3(0.,1.475,.240),Vector3(.046,.010,.130),Vector3.ZERO,Vector2.ONE,.002)
   f.cloth("b9b6a2").tube(Vector3(0.,1.040,.235),.060,.060,.300,Vector3(0.,0.,PI*.5))
  "tanks":
   for x in [-.088,.088]:
    f.tint("d9792a").tube(Vector3(x,1.245,.230),.078,.078,.400).ball(Vector3(x,1.445,.230),Vector3(.078,.050,.078)).ball(Vector3(x,1.045,.230),Vector3(.078,.045,.078))
    f.tint("3a3935").tube(Vector3(x,1.505,.230),.020,.016,.050).tube(Vector3(x,1.330,.230),.081,.081,.022).tube(Vector3(x,1.150,.230),.081,.081,.022)
   f.tube(Vector3(0.,1.515,.230),.012,.012,.180,Vector3(0.,0.,PI*.5))
  "light":
   f.cloth("33352c").box(Vector3(0.,1.290,.200),Vector3(.260,.300,.090),Vector3.ZERO,Vector2(.9,.9),.026)
  "rucksack":
   f.cloth("57593a").box(Vector3(0.,1.280,.235),Vector3(.310,.400,.160),Vector3.ZERO,Vector2(.88,.86),.045)
   f.cloth("6b6a48").tube(Vector3(0.,1.520,.225),.062,.062,.330,Vector3(0.,0.,PI*.5))
   for x in [-.090,.090]: f.cloth("4a4c32").box(Vector3(x,1.190,.325),Vector3(.110,.170,.055),Vector3.ZERO,Vector2.ONE,.020)
  "belts":
   f.tint("c69a3d")
   for k in 15:
    var t=k/14.
    f.tube(Vector3(lerpf(.150,-.160,t),lerpf(1.420,1.080,t),-.168-.020*sin(t*PI)),.010,.006,.064,Vector3(0.,0.,1.15),5)
  "axe":
   f.cloth(WOOD).tube(Vector3(.02,1.270,.185),.016,.014,.66,Vector3(0.,0.,.72))
   f.tint("6c6f6e").box(Vector3(-.215,1.500,.185),Vector3(.060,.200,.020),Vector3(0.,0.,.72),Vector2(.6,1.),.006)
