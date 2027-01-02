extends RefCounted
# What is to be seen through the windows of cars, trucks, boats and aircraft: a dark floor at
# the height of the sill, seats, a dashboard with its steering wheel, a headliner, and whoever drives.
# The glass itself is the second surface of a model. See forge.gd and pane.gdshader.
const FLOOR="121110"
const LINER="8f8a7e"
const HIDE="3a3029"
const DASH="1f1e1d"
const CREW=["driver_a","driver_b","driver_c","driver_d","trooper","pilot"]
# Where the driver sits: on the floor behind the steering wheel, and how big the cabin is.
const SEATS={
 "pickup":[Vector3(-.36,1.015,.06),.90],"truck":[Vector3(-.44,1.330,-1.78),1.],"strongbox":[Vector3(-.43,1.54,-.66),1.1],
 "badger":[Vector3(-.34,1.075,.14),1.04],"drover":[Vector3(-.38,1.165,.02),1.12],"mule":[Vector3(-.40,1.205,-.30),1.12],
 "boat":[Vector3(0.,.94,.66),1.05],"seaplane":[Vector3(0.,.44,-.62),.74],"jet":[Vector3(0.,.40,-1.72),.60]}
const SAME={"farmtruck":"pickup","bluetruck":"pickup","technical":"pickup","freight":"truck","tanker":"truck"}

static func seat_of(key:String) -> Array: return SEATS.get(SAME.get(key,key),[])

# Seats, wheel and dashboard, seen from where the driver sits. size is 1 in a car with half a metre of window.
static func fit(f,at:Vector3,size:float,places:Array,front:float,half:float,hide=HIDE):
 for x in places:
  f.cloth(hide).box(Vector3(x,at.y+.145*size,at.z+.20*size),Vector3(.43*size,.36*size,.105*size),Vector3(.16,0.,0.),Vector2(.86,1.),.03)
  f.box(Vector3(x,at.y+.385*size,at.z+.245*size),Vector3(.25*size,.125*size,.075*size),Vector3(.12,0.,0.),Vector2(.9,1.),.025)
 # Dashboard: a long shelf with a hood over the dials.
 f.cloth(DASH).box(Vector3(0.,at.y+.022*size,front+.13*size),Vector3(half*2.,.075*size,.24*size),Vector3(.10,0.,0.),Vector2(.98,.9),.02)
 f.box(Vector3(at.x,at.y+.075*size,front+.15*size),Vector3(.34*size,.06*size,.15*size),Vector3(.16,0.,0.),Vector2(.9,.8),.02)
 wheel(f,at+Vector3(0.,.036,-.242)*size,.165*size)

# The top of a pilot's seat, in a narrow canopy.
static func seat_back(f,key:String):
 var at:Array=SEATS[key]
 f.cloth(HIDE).box(at[0]+Vector3(0.,.20,.19)*at[1],Vector3(.36,.34,.09)*at[1],Vector3(.12,0.,0.),Vector2(.8,1.),.02)

static func wheel(f,p:Vector3,r:float):
 var turn=Basis(Vector3.RIGHT,1.06)
 var ring=[]
 var thick=[]
 for i in 17:
  var a=TAU*i/16.
  ring.append(p+turn*Vector3(cos(a)*r,0.,sin(a)*r))
  thick.append(.015)
 f.cloth("161514").limb(ring,thick,5,Vector3.UP,false)
 for a in [.5,PI-.5,PI*1.5]: f.limb([p,p+turn*Vector3(cos(a)*r,0.,-sin(a)*r)],[.014,.012],4,Vector3.UP,false)
 f.ball(p,Vector3(.045,.03,.045),Vector3(1.06,0.,0.),8)

# A dark floor level with the sills hides the sheet metal below it, and a lining closes the roof.
static func lid(f,ring:PackedVector3Array,out:Vector3,code:String):
 var row=Array(ring)
 row.pop_back()
 f.cloth(code).face(row,out)

# ---- People ----

# Somebody from the hips up, with both hands on a wheel in front. The origin is the floor above.
static func crew(f,key:String):
 var look:Array={"driver_a":["8a5f43","c9c1ae","2a1d16",""],"driver_b":["6e4833","4d6a72","17110e",""],"driver_c":["a87855","a2493a","1d1512","d8cdb2"],
  "driver_d":["7b523a","d2b15a","241914","5b4a36"],"trooper":["8a5f43","5a5940","1a1512","4b4a36"],"pilot":["b98a63","47523f","2a211b","2e3330"]}[key]
 var skin:String=look[0]
 f.cloth(look[1])
 f.limb([Vector3(0.,-.03,.075),Vector3(0.,.08,.065),Vector3(0.,.165,.05),Vector3(0.,.215,.042)],[Vector2(.158,.105),Vector2(.176,.108),Vector2(.172,.092),Vector2(.085,.065)],12)
 for side in [-1.,1.]:
  f.cloth(look[1]).limb([Vector3(side*.165,.165,.05),Vector3(side*.222,.075,-.02),Vector3(side*.232,.03,-.085)],[.056,.050,.045],8)
  f.cloth(skin if key[0]=="d" else look[1]).limb([Vector3(side*.232,.03,-.085),Vector3(side*.190,.062,-.19),Vector3(side*.148,.10,-.265)],[.042,.036,.028],8)
  f.cloth(skin).ball(Vector3(side*.140,.112,-.285),Vector3(.032,.040,.042),Vector3.ZERO,8)
 f.cloth(skin).limb([Vector3(0.,.20,.040),Vector3(0.,.285,.022)],[.050,.047],8)
 f.ball(Vector3(0.,.352,-.002),Vector3(.072,.098,.086),Vector3(.06,0.,0.),14)
 f.box(Vector3(0.,.340,-.090),Vector3(.022,.040,.028),Vector3(-.25,0.,0.),Vector2(.6,.7),.008)
 f.ball(Vector3(0.,.292,-.050),Vector3(.040,.024,.036),Vector3.ZERO,8)
 for side in [-1.,1.]: f.ball(Vector3(side*.073,.347,.006),Vector3(.012,.028,.018),Vector3.ZERO,6)
 # Hair, or a hat, cap or helmet over it.
 f.cloth(look[2]).ball(Vector3(0.,.376,.014),Vector3(.078,.086,.087),Vector3(-.28,0.,0.),12,-.25,1.)
 for side in [-1.,1.]: f.box(Vector3(side*.030,.366,-.083),Vector3(.030,.007,.008),Vector3.ZERO,Vector2.ONE,0.)
 if key=="pilot":
  f.tint(look[3]).ball(Vector3(0.,.378,.008),Vector3(.098,.108,.110),Vector3.ZERO,14,-.35,1.)
  f.tint("18323d").ball(Vector3(0.,.358,-.022),Vector3(.084,.056,.086),Vector3.ZERO,12)
  f.cloth("201f1d").limb([Vector3(.085,.33,-.02),Vector3(.07,.295,-.085),Vector3(.02,.290,-.105)],[.008,.008,.012],5)
 elif key=="driver_c":
  f.cloth(look[3]).tube(Vector3(0.,.405,.004),.155,.150,.014,Vector3(.06,0.,0.),18).tube(Vector3(0.,.445,.006),.086,.070,.080,Vector3(.06,0.,0.),14)
 elif look[3]!="":
  f.cloth(look[3]).ball(Vector3(0.,.392,.006),Vector3(.084,.074,.092),Vector3.ZERO,12,0.,1.).box(Vector3(0.,.400,-.105),Vector3(.120,.012,.090),Vector3(.16,0.,0.),Vector2(.9,1.),.004)

# ---- Walls with windows ----

# One side of a cabin as thin sheet metal round its windows. at(u,v,out) is a point on it: u from
# one corner to the other, v from the sill to the roof. Each window is Rect2 in those two.
static func wall(f,at:Callable,from:float,to:float,windows:Array,out:Vector3,paint:String):
 var low=1.
 var high=0.
 for w in windows:
  low=minf(low,w.position.y)
  high=maxf(high,w.end.y)
 var sheets=[Rect2(from,0.,to-from,low),Rect2(from,high,to-from,1.-high)]
 var u=from
 for w in windows:
  if w.position.x>u+.001: sheets.append(Rect2(u,low,w.position.x-u,high-low))
  u=w.end.x
 if u<to-.001: sheets.append(Rect2(u,low,to-u,high-low))
 var quad=func(r:Rect2,deep:float): return [at.call(r.position.x,r.position.y,deep),at.call(r.end.x,r.position.y,deep),at.call(r.end.x,r.end.y,deep),at.call(r.position.x,r.end.y,deep)]
 for r in sheets:
  f.tint(paint).face(quad.call(r,0.),out)
  f.cloth(LINER if r.position.y>=high-.001 else FLOOR).face(quad.call(r,-.03),-out)
 for w in windows:
  # The edge of the opening, its rubber, and the pane set a little way in.
  var outer=quad.call(w,0.)
  var inner=quad.call(w,-.03)
  var middle:Vector3=(outer[0]+outer[2])*.5
  f.cloth("171918")
  for i in 4:
   var j=(i+1)%4
   f.face([outer[i],outer[j],inner[j],inner[i]],middle-(outer[i]+outer[j])*.5)
   f.face([outer[i]+out*.004,outer[j]+out*.004,outer[j].lerp(middle,.07)+out*.004,outer[i].lerp(middle,.07)+out*.004],out)
  f.pane().face(quad.call(w,-.014),out)
