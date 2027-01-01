extends RefCounted
# Small things people leave lying about: crates, cases, drums, sacks, bales and wreckage finds.
const STEEL="565a58"
const BLACK="171918"

static func at(f,p:Vector3,turn:float,make:Callable):
 var before:Transform3D=f.frame
 f.frame=before*Transform3D(Basis(Vector3.UP,turn),p)
 make.call()
 f.frame=before

# A box of planks with posts at the corners and a brace across each side.
static func planks(f,size:Vector3,tone:String,brace=true):
 var h=size*.5
 var pale=Color(tone).lightened(.14).to_html(false)
 var dark=Color(tone).darkened(.20).to_html(false)
 f.cloth(Color(tone).darkened(.55).to_html(false)).box(Vector3(0.,h.y,0.),size-Vector3(.07,.05,.07),Vector3.ZERO,Vector2.ONE,0.)
 var rows=maxi(3,roundi(size.y/.19))
 for i in rows:
  var y=(i+.5)*size.y/rows
  f.cloth(tone if i%2 else pale)
  for s in [-1.,1.]:
   f.box(Vector3(0.,y,s*(h.z-.022)),Vector3(size.x-.02,size.y/rows-.014,.036),Vector3.ZERO,Vector2.ONE,.007)
   f.box(Vector3(s*(h.x-.022),y,0.),Vector3(.036,size.y/rows-.014,size.z-.08),Vector3.ZERO,Vector2.ONE,.007)
 var across=maxi(3,roundi(size.z/.19))
 for i in across: f.cloth(pale if i%2 else tone).box(Vector3(0.,size.y-.012,(i+.5)*size.z/across-h.z),Vector3(size.x+.02,.036,size.z/across-.014),Vector3.ZERO,Vector2.ONE,.007)
 f.cloth(dark)
 for s in [-1.,1.]:
  for t in [-1.,1.]:
   f.box(Vector3(s*(h.x-.05),h.y,t*(h.z+.006)),Vector3(.10,size.y,.036),Vector3.ZERO,Vector2.ONE,.008)
   f.box(Vector3(s*(h.x+.006),h.y,t*(h.z-.05)),Vector3(.036,size.y,.10),Vector3.ZERO,Vector2.ONE,.008)
  for y in [.06,size.y-.07]: f.box(Vector3(0.,y,s*(h.z+.004)),Vector3(size.x-.20,.09,.034),Vector3.ZERO,Vector2.ONE,.007)
  if brace: f.box(Vector3(0.,h.y,s*(h.z+.002)),Vector3(Vector2(size.x-.24,size.y-.2).length(),.085,.028),Vector3(0.,0.,s*atan2(size.y-.2,size.x-.24)),Vector2.ONE,.007)

# A shipping case with ribs, latches, handles and a stripe.
static func case(f,size:Vector3,tone:String,stripe:String):
 var h=size*.5
 var dark=Color(tone).darkened(.30).to_html(false)
 f.tint(tone).box(Vector3(0.,size.y*.33,0.),Vector3(size.x,size.y*.64,size.z),Vector3.ZERO,Vector2.ONE,.045)
 f.box(Vector3(0.,size.y*.83,0.),Vector3(size.x*1.02,size.y*.34,size.z*1.02),Vector3.ZERO,Vector2.ONE,.055)
 f.tint(dark)
 for x in [-.36,.36]:
  for s in [-1.,1.]: f.box(Vector3(x*size.x,size.y*.32,s*(h.z+.004)),Vector3(.10,size.y*.52,.030),Vector3.ZERO,Vector2.ONE,.010)
  f.box(Vector3(x*size.x,size.y+.006,0.),Vector3(.10,.026,size.z*.9),Vector3.ZERO,Vector2.ONE,.010)
 f.tint(BLACK).box(Vector3(0.,size.y*.655,0.),Vector3(size.x*1.012,.022,size.z*1.012),Vector3.ZERO,Vector2.ONE,.004)
 f.tint(stripe)
 for s in [-1.,1.]:
  f.box(Vector3(0.,size.y*.33,s*(h.z+.003)),Vector3(size.x*.36,size.y*.17,.012),Vector3.ZERO,Vector2.ONE,.004)
  f.box(Vector3(0.,size.y*.33,s*(h.z+.005)),Vector3(size.y*.17,size.x*.30,.012),Vector3.ZERO,Vector2.ONE,.004)
 f.tint(STEEL)
 for s in [-1.,1.]:
  for x in [-.20,.20]: f.box(Vector3(x*size.x,size.y*.655,s*(h.z+.018)),Vector3(.075,.13,.030),Vector3.ZERO,Vector2.ONE,.008)
  f.limb([Vector3(s*(h.x+.005),size.y*.44,-.14),Vector3(s*(h.x+.06),size.y*.47,-.11),Vector3(s*(h.x+.06),size.y*.47,.11),Vector3(s*(h.x+.005),size.y*.44,.14)],[.014,.014,.014,.014],6)
 f.tint(BLACK)
 for x in [-.3,.3]: f.box(Vector3(x*size.x,.0,0.),Vector3(.12,.07,size.z*.9),Vector3.ZERO,Vector2.ONE,.010)

static func drum(f,tone:String,r=.24,tall=.66):
 f.tint(tone).tube(Vector3(0.,tall*.5,0.),r,r,tall,Vector3.ZERO,18)
 f.tint(Color(tone).darkened(.22).to_html(false))
 for y in [.02,.34,.66,.98]: f.tube(Vector3(0.,tall*y,0.),r*1.035,r*1.035,.026,Vector3.ZERO,18)
 f.tint(STEEL).tube(Vector3(r*.55,tall+.012,0.),.035,.035,.022,Vector3.ZERO,8)

static func sack(f,tone:String):
 f.cloth(tone).skin([rim(.0,.10,.16),rim(.03,.24,.34),rim(.13,.27,.37),rim(.22,.22,.32),rim(.265,.10,.18),rim(.27,.01,.02)])

static func rim(y:float,a:float,b:float) -> PackedVector3Array:
 var row=PackedVector3Array()
 for i in 17:
  var t=TAU*(i%16)/16.
  var bulge=1.+.05*sin(t*3.)
  row.append(Vector3(cos(t)*b*bulge,y,sin(t)*a*bulge))
 return row

static func supply(f):
 case(f,Vector3(1.16,.80,.86),"3f6b4b","d9d2bb")
 f.tint("7dffa6",true).tube(Vector3(0.,.835,0.),.10,.085,.05,Vector3.ZERO,14)

# Paid for with the hangar's credits.
static func cache(f):
 planks(f,Vector3(1.32,.80,1.00),"a8763c")
 f.tint("2f3a3d")
 for x in [-.40,.40]:
  for s in [-1.,1.]: f.box(Vector3(x,.40,s*.522),Vector3(.085,.84,.020),Vector3.ZERO,Vector2.ONE,.005)
  f.box(Vector3(x,.815,0.),Vector3(.085,.022,1.06),Vector3.ZERO,Vector2.ONE,.005)
 f.tint("e0a93e")
 for s in [-1.,1.]: f.box(Vector3(0.,.44,s*.532),Vector3(.34,.20,.020),Vector3.ZERO,Vector2.ONE,.006)
 f.tint("ffce60",true).tube(Vector3(0.,.835,0.),.11,.09,.05,Vector3.ZERO,14)

static func stash(f):
 for i in 7: f.cloth("6f5438" if i%2 else "7d6244").box(Vector3(-1.02+i*.34,.135,0.),Vector3(.30,.045,1.90),Vector3.ZERO,Vector2.ONE,.010)
 for z in [-.78,0.,.78]: f.cloth("5b452e").box(Vector3(0.,.06,z),Vector3(2.36,.11,.12),Vector3.ZERO,Vector2.ONE,.010)
 at(f,Vector3(-.58,.155,-.24),.12,func(): planks(f,Vector3(.96,.84,.94),"96683a"))
 at(f,Vector3(.50,.155,.30),-.20,func(): planks(f,Vector3(.86,.64,.84),"a5773f",false))
 at(f,Vector3(-.56,1.005,-.22),.5,func(): case(f,Vector3(.66,.38,.46),"57593a","b5362a"))
 at(f,Vector3(.82,.155,-.56),0.,func(): drum(f,"3d4a3f",.23,.64))
 at(f,Vector3(.34,.155,-.68),0.,func(): drum(f,"8a4630",.21,.58))
 at(f,Vector3(.46,.80,.30),1.1,func(): sack(f,"b7a47c"))
 at(f,Vector3(-.70,.155,.58),.3,func(): sack(f,"a8956d"))
 at(f,Vector3(-.62,.40,.60),-.5,func(): sack(f,"b7a47c"))
 f.tint(STEEL).tube(Vector3(-1.05,1.20,.84),.022,.018,2.14,Vector3.ZERO,8)
 f.tint(BLACK).tube(Vector3(-1.05,2.27,.84),.075,.075,.05,Vector3.ZERO,12)
 f.tint("ffb02e",true).ball(Vector3(-1.05,2.37,.84),Vector3(.085,.10,.085),Vector3.ZERO,10)

static func raft(f):
 for x in [-1.12,1.12]:
  f.tint("3b4a4f").tube(Vector3(x,.10,0.),.34,.34,2.70,Vector3(PI*.5,0.,0.),20)
  for s in [-1.,1.]: f.ball(Vector3(x,.10,s*1.34),Vector3(.335,.335,.20),Vector3.ZERO,14)
  f.tint("c9b277")
  for z in [-.95,0.,.95]: f.tube(Vector3(x,.10,z),.352,.352,.07,Vector3(PI*.5,0.,0.),20)
 for z in [-.9,.9]: f.cloth("5b452e").box(Vector3(0.,.395,z),Vector3(2.8,.11,.14),Vector3.ZERO,Vector2.ONE,.012)
 for i in 11: f.cloth("6f5438" if i%2 else "7d6244").box(Vector3(-1.34+i*.268,.465,0.),Vector3(.245,.045,2.5+.05*sin(i*2.3)),Vector3.ZERO,Vector2.ONE,.010)

static func recorder(f):
 f.tint("ff6a1a").tube(Vector3(-.12,.21,0.),.17,.17,.46,Vector3(0.,0.,PI*.5),18).box(Vector3(.28,.17,0.),Vector3(.34,.30,.34),Vector3.ZERO,Vector2.ONE,.040)
 f.ball(Vector3(-.35,.21,0.),Vector3(.10,.168,.168),Vector3.ZERO,14)
 f.tint("f4efe2")
 for x in [-.24,-.02]: f.tube(Vector3(x,.21,0.),.175,.175,.05,Vector3(0.,0.,PI*.5),18)
 f.tint(BLACK).box(Vector3(0.,.03,0.),Vector3(.86,.06,.36),Vector3.ZERO,Vector2.ONE,.014)
 f.limb([Vector3(.16,.31,0.),Vector3(.18,.40,0.),Vector3(.38,.40,0.),Vector3(.40,.31,0.)],[.016,.016,.016,.016],6,Vector3.BACK)
 f.tint(STEEL).tube(Vector3(.46,.17,.10),.03,.03,.04,Vector3(0.,0.,PI*.5),8).tube(Vector3(.46,.17,-.10),.03,.03,.04,Vector3(0.,0.,PI*.5),8)

 # The beacon that gives it away.
 f.tint(BLACK).tube(Vector3(-.12,.40,0.),.045,.040,.05,Vector3.ZERO,10)
 f.tint("ffd35c",true).ball(Vector3(-.12,.46,0.),Vector3(.060,.065,.060),Vector3.ZERO,10)

# Points along -Z.
static func missile(f):
 f.tint("dedad0").skin([ring(.60,.01),ring(.595,.060),ring(.56,.072),ring(-.36,.072),ring(-.40,.070)])
 f.tint("b5362a").skin([ring(-.40,.071),ring(-.50,.066),ring(-.62,.050),ring(-.71,.026),ring(-.745,.004)])
 f.tint("3a3d3c")
 for z in [.30,-.22]: f.tube(Vector3(0.,0.,z),.075,.075,.045,Vector3(PI*.5,0.,0.),16)
 for i in 4:
  var a=TAU*i/4.+PI*.25
  var out=Vector3(cos(a),sin(a),0.)
  f.tint("3a3d3c").solid([out*.06+Vector3(0.,0.,.28),out*.06+Vector3(0.,0.,.58),out*.22+Vector3(0.,0.,.60),out*.22+Vector3(0.,0.,.47)].map(func(p): return p-out.cross(Vector3.BACK)*.007)+[out*.06+Vector3(0.,0.,.28),out*.06+Vector3(0.,0.,.58),out*.22+Vector3(0.,0.,.60),out*.22+Vector3(0.,0.,.47)].map(func(p): return p+out.cross(Vector3.BACK)*.007),[[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]],0.)
 f.tint("ffb36b",true).tube(Vector3(0.,0.,.605),.050,.050,.02,Vector3(PI*.5,0.,0.),12)

static func ring(z:float,r:float) -> PackedVector3Array:
 var row=PackedVector3Array()
 for i in 17:
  var a=TAU*(i%16)/16.
  row.append(Vector3(cos(a)*r,sin(a)*r,z))
 return row

# A square bale of hay lying along X, bulging between its two strings.
static func bale(f):
 var rows=[]
 for s in [[-.70,.02],[-.70,.84],[-.66,.95],[-.48,1.01],[-.30,.95],[-.12,1.02],[.12,1.02],[.30,.95],[.48,1.01],[.66,.95],[.70,.84],[.70,.02]]:
  var row=PackedVector3Array()
  for i in 25:
   var a=TAU*(i%24)/24.
   var rough=1.+.018*sin(a*7.+s[0]*9.)
   row.append(Vector3(s[0],.40+signf(sin(a))*pow(absf(sin(a)),.34)*.40*s[1]*rough,signf(cos(a))*pow(absf(cos(a)),.34)*.46*s[1]*rough))
  rows.append(row)
 f.cloth("bf9f52")
 f.skin(rows)
 f.cloth("6f7a4a")
 for x in [-.30,.30]:
  var path=[]
  for i in 13:
   var a=TAU*i/12.
   path.append(Vector3(x,.40+signf(sin(a))*pow(absf(sin(a)),.34)*.389,signf(cos(a))*pow(absf(cos(a)),.34)*.446))
  f.limb(path,path.map(func(_p): return .012),5,Vector3.RIGHT)
