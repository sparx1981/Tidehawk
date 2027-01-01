extends RefCounted
# Meshes for the player's patrol boat: a rigid hull between inflatable tubes.
# Front is -Z and the waterline is y=0.
const Kit=preload("res://hostile_kit.gd")
const Land=preload("res://rover_kit.gd")
const TUBE="4f5c44"
const BAND="39432f"
const KEEL="2b3229"
const DECK="3a3f3b"
const TRIM="6a6c52"
# mount: where the gun turns. tip: pin height and barrel length. helm: the driver's feet.
# motors: where each outboard hangs. eye: the driver's view.
const SHAPE={"long":5.6,"wide":2.24,"belt":.95,"front":-.4,"mount":Vector3(0.,.98,-1.30),"tip":Vector3(0.,.24,-1.16),
 "helm":Vector3(0.,.40,.96),"motors":[Vector3(-.36,.62,2.52),Vector3(.36,.62,2.52)],"eye":Vector3(0.,2.42,.50)}
var meshes={}

func mesh(part:String) -> ArrayMesh:
 if not meshes.has(part):
  var f=Kit.Forge.new()
  call(part,f)
  meshes[part]=f.commit()
 return meshes[part]

# ---- Small tools ----

# A round pipe with soft shading along a path. Each point has its own radius.
static func pipe(f,path:Array,radii:Array,sides=14):
 var first:int=f.points.size()
 var n=path.size()
 var far=0.
 for i in n:
  var along:Vector3=(path[mini(i+1,n-1)]-path[maxi(i-1,0)]).normalized()
  var side=along.cross(Vector3.UP).normalized()
  var up=side.cross(along)
  if i: far+=path[i].distance_to(path[i-1])
  for j in sides+1:
   var a=TAU*j/sides
   var out=side*cos(a)+up*sin(a)
   f.points.append(path[i]+out*radii[i])
   f.normals.append(out)
   f.colors.append(f.ink)
   f.uvs.append(Vector2(far,a*radii[i]))
 var row=sides+1
 for i in n-1:
  for j in sides:
   var a=first+i*row+j
   f.indices.append_array([a,a+row+1,a+row,a,a+1,a+row+1])

# The middle line of the tubes, from the port stern round the bow. u runs 0 to 1.
static func rail(u:float) -> Vector3:
 var side=-1. if u<.5 else 1.
 var s=1.-absf(u-.5)*2.        # 0 at the stern, 1 at the bow.
 var straight=.62
 if s<straight:
  var k=s/straight
  return Vector3(side*lerpf(.85,.84,k),lerpf(.50,.53,k),lerpf(2.58,-1.02,k))
 var a=(s-straight)/(1.-straight)*PI*.5
 return Vector3(side*.84*pow(cos(a),.80),.53+.27*pow(sin(a),1.6),-1.02-1.46*sin(a))

static func girth(u:float) -> float:
 var s=1.-absf(u-.5)*2.
 return .255-.02*s

static func outline(inset:float,level:float,count:int) -> Array:
 var ring=[]
 for i in count:
  var p=rail(.04+.92*i/(count-1.))
  var middle=Vector3(0.,0.,clampf(p.z,-.9,2.))
  var way=(Vector3(p.x,0.,p.z)-middle)
  ring.append(Vector3(p.x-way.normalized().x*inset,level,p.z-way.normalized().z*inset))
 return ring

# ---- Hull ----

func body(f):
 keel(f)
 tubes(f)
 floor_plan(f)
 console(f)
 seats(f)
 arch(f)
 stores(f)
 # A badge on each side of the console and cream hull numbers on the tubes.
 for side in [-1.,1.]: Land.new().badge(f,Vector3(side*.375,.86,.34),Vector3(side,0.,0.),.15)
 for side in [-1.,1.]:
  f.tint(Land.CREAM)
  for k in 3:
   var p=Vector3(side*1.094,.55,-.52+k*.20)
   f.box(p,Vector3(.012,.17,.035 if k!=1 else .11))
   if k==1: f.tint(TUBE).box(p+Vector3(side*.004,.0,0.),Vector3(.012,.09,.045)).tint(Land.CREAM)

func keel(f):
 # [z, half width at the chine, chine height, keel height]
 var ribs=[[2.42,.74,.02,-.34],[1.2,.76,.02,-.38],[0.,.75,.04,-.38],[-1.,.66,.10,-.32],[-1.75,.46,.22,-.14],[-2.25,.18,.40,.16],[-2.42,.03,.50,.34]]
 f.tint(KEEL)
 for i in ribs.size()-1:
  var a=ribs[i]
  var b=ribs[i+1]
  for side in [-1.,1.]:
   f.face([Vector3(0.,a[3],a[0]),Vector3(side*a[1],a[2],a[0]),Vector3(side*b[1],b[2],b[0]),Vector3(0.,b[3],b[0])],Vector3(side*.5,-1.,0.))
   f.face([Vector3(side*a[1],a[2],a[0]),Vector3(side*(a[1]+.02),.42,a[0]),Vector3(side*(b[1]+.02),maxf(.42,b[2]+.04),b[0]),Vector3(side*b[1],b[2],b[0])],Vector3(side,0.,0.))
 # A cream boot stripe just over the water, and spray rails below it.
 for i in 4:
  for side in [-1.,1.]:
   var a=Vector3(side*(ribs[i][1]+.016),ribs[i][2]+.12,ribs[i][0])
   var b=Vector3(side*(ribs[i+1][1]+.016),ribs[i+1][2]+.12,ribs[i+1][0])
   f.tint("b9a06a")
   Land.rod(f,a,b,.018,5)
 f.tint(KEEL).box(Vector3(0.,.18,2.42),Vector3(1.50,.66,.10))
 f.tint(Land.STEEL)
 for side in [-1.,1.]: f.box(Vector3(side*.36,.34,2.50),Vector3(.30,.42,.08))

func tubes(f):
 var path=[]
 var radii=[]
 for i in 45:
  var u=i/44.
  path.append(rail(u))
  radii.append(girth(u))
 # Cones close the two stern ends.
 var ends=[[.06,.24],[.20,.17],[.32,.04]]
 for e in ends:
  path.push_front(path[0]+Vector3(0.,.0,e[0]) if e==ends[0] else Vector3(path[0].x,path[0].y+.01,2.58+e[0]))
  radii.push_front(e[1])
  path.append(Vector3(path[-1].x,path[-1].y+(.01 if e!=ends[0] else 0.),2.58+e[0]))
  radii.append(e[1])
 f.tint(TUBE)
 pipe(f,path,radii,16)
 # Darker bands where the air chambers join.
 f.tint(BAND)
 for u in [.015,.10,.20,.30,.385,.455,.545,.615,.70,.80,.90,.985]:
  var strip=[]
  var wide=[]
  for k in [-1.,-.6,.6,1.]:
   strip.append(rail(clampf(u+k*.0062,0.,1.)))
   wide.append(girth(u)+(.008 if absf(k)<1. else -.004))
  pipe(f,strip,wide,16)
 # The rubbing strake runs round the outside.
 var strake=[]
 var thick=[]
 for i in 41:
  var u=.02+.96*i/40.
  var p=rail(u)
  var ahead=(rail(minf(1.,u+.01))-rail(maxf(0.,u-.01))).normalized()
  var out=ahead.cross(Vector3.UP).normalized()*-1.
  if out.dot(Vector3(p.x,0.,p.z+.9 if p.z<-.9 else 0.))<0.: out=-out
  strake.append(p+out*(girth(u)+.004)-Vector3.UP*.03)
  thick.append(.040)
 f.tint("23271f")
 pipe(f,strake,thick,8)
 # Grab lines sag between patches on top of the tubes.
 for side in [-1.,1.]:
  for k in 6:
   var a=.05+k*.062
   var from=rail(a if side<0. else 1.-a)
   var to=rail(a+.055 if side<0. else 1.-a-.055)
   var r=girth(a)
   var lift=Vector3(side*r*.62,r*.80,0.)
   f.tint(BAND).box(from+lift,Vector3(.10,.03,.10),Vector3(0.,0.,-side*.66)).box(to+lift,Vector3(.10,.03,.10),Vector3(0.,0.,-side*.66))
   var line=[]
   for m in 6:
    var t=m/5.
    line.append(from.lerp(to,t)+lift+Vector3(side*.02+side*.05*sin(t*PI),.02-.05*sin(t*PI),0.))
   f.tint("c9b98d")
   pipe(f,line,[.012,.012,.012,.012,.012,.012],5)

func floor_plan(f):
 f.tint(DECK)
 var ring=outline(.16,.40,27)
 for i in ring.size()/2: f.face([ring[i],ring[i+1],ring[-2-i],ring[-1-i]],Vector3.UP)
 # Non-slip panels and a cable trunk.
 f.tint("2c302d")
 for z in [1.75,-.42]:
  for side in [-1.,1.]: f.box(Vector3(side*.34,.405,z),Vector3(.52,.012,.72))
 f.box(Vector3(0.,.405,-1.30),Vector3(.95,.012,.82))
 f.tint(Land.STEEL).tube(Vector3(0.,.42,-1.30),.34,.30,.05,Vector3.ZERO,16)

func console(f):
 f.tint(TRIM).box(Vector3(0.,.78,.30),Vector3(.74,.78,.52),Vector3.ZERO,Vector2(.94,.84))
 f.tint("44473a").box(Vector3(0.,1.22,.34),Vector3(.72,.14,.40),Vector3(.30,0.,0.))
 f.box(Vector3(0.,.60,.02),Vector3(.50,.34,.07))
 f.tint(Land.BLACK)
 for k in 4: f.box(Vector3(0.,.50+k*.065,-.022),Vector3(.40,.022,.02))
 # Instruments face the driver.
 f.tint(Land.BLACK).box(Vector3(0.,1.27,.45),Vector3(.60,.02,.22),Vector3(.55,0.,0.))
 f.tint("3ab0a0",true).box(Vector3(-.14,1.285,.45),Vector3(.20,.012,.14),Vector3(.55,0.,0.))
 f.tint("ffb54a",true).box(Vector3(.16,1.285,.43),Vector3(.10,.012,.06),Vector3(.55,0.,0.))
 # Wheel, throttle and grab rail.
 f.tint(Land.BLACK)
 var hub=Vector3(0.,1.12,.64)
 for k in 12:
  var a=TAU*k/12.
  var b=TAU*(k+1)/12.
  var lay=func(t): return hub+Vector3(cos(t)*.17,sin(t)*.15,-sin(t)*.07)
  Land.rod(f,lay.call(a),lay.call(b),.014,5)
 for k in 3: Land.rod(f,hub,hub+Vector3(cos(TAU*k/3.+.5)*.16,sin(TAU*k/3.+.5)*.14,-sin(TAU*k/3.+.5)*.06),.010,4)
 Land.rod(f,hub,hub+Vector3(0.,-.06,-.14),.025,6)
 f.tint(Land.STEEL)
 Land.rod(f,Vector3(.28,1.24,.46),Vector3(.28,1.40,.52),.014,5)
 f.tint("c2382a").box(Vector3(.28,1.42,.53),Vector3(.05,.06,.05))
 # Raked windscreen in a steel frame.
 for side in [-1.,1.]:
  f.tint(Land.STEEL)
  Land.rod(f,Vector3(side*.38,1.18,.10),Vector3(side*.33,1.66,.30),.016,6)
  Land.rod(f,Vector3(side*.38,1.18,.10),Vector3(side*.40,1.20,.46),.016,6)
  Land.rod(f,Vector3(side*.33,1.66,.30),Vector3(side*.40,1.20,.46),.012,5)
 Land.rod(f,Vector3(-.33,1.66,.30),Vector3(.33,1.66,.30),.016,6)
 f.tint(Land.GLASS)
 f.face([Vector3(-.36,1.21,.11),Vector3(.36,1.21,.11),Vector3(.32,1.64,.285),Vector3(-.32,1.64,.285)],Vector3(0.,.4,-1.))
 f.tint("53707a")
 f.face([Vector3(-.36,1.21,.125),Vector3(.36,1.21,.125),Vector3(.32,1.64,.30),Vector3(-.32,1.64,.30)],Vector3(0.,-.4,1.))
 f.tint(Land.LAMP,true).box(Vector3(.0,1.70,.28),Vector3(.20,.07,.05))

func seats(f):
 for z in [1.20,1.86]:
  for side in ([0.] if z<1.5 else [-.34,.34]):
   f.tint("44473a").box(Vector3(side,.62,z),Vector3(.34,.44,.44),Vector3.ZERO,Vector2(.88,.9))
   f.tint("1d1f1c").box(Vector3(side,.87,z),Vector3(.38,.09,.50))
   f.box(Vector3(side,1.10,z+.23),Vector3(.36,.38,.08),Vector3(.10,0.,0.))

func arch(f):
 f.tint(Land.STEEL)
 for side in [-1.,1.]:
  Land.rod(f,Vector3(side*.78,.66,2.28),Vector3(side*.56,1.92,2.16),.030,8)
  Land.rod(f,Vector3(side*.80,.66,1.86),Vector3(side*.57,1.86,2.14),.022,7)
 Land.rod(f,Vector3(-.57,1.92,2.16),Vector3(.57,1.92,2.16),.030,8)
 Land.rod(f,Vector3(-.64,1.48,2.20),Vector3(.64,1.48,2.20),.018,6)
 f.tint("d7d3c2").tube(Vector3(0.,2.05,2.16),.25,.21,.15,Vector3.ZERO,18).tube(Vector3(0.,2.145,2.16),.21,.10,.05,Vector3.ZERO,18)
 f.tint(Land.LAMP,true)
 for side in [-1.,1.]: f.box(Vector3(side*.40,1.99,2.10),Vector3(.15,.08,.06))
 f.tint("0f9a50",true).box(Vector3(.60,1.94,2.16),Vector3(.05,.06,.06))
 f.tint("c8140c",true).box(Vector3(-.60,1.94,2.16),Vector3(.05,.06,.06))
 Land.new().whip(f,Vector3(.46,1.94,2.16),1.15)
 Land.new().whip(f,Vector3(-.46,1.94,2.16),.85)

func stores(f):
 var land=Land.new()
 land.cans(f,Vector3(-.16,.58,2.22),3,Vector3(.16,0.,0.),"6d3b2a")
 land.chest(f,Vector3(-.40,.52,-.42),Vector3(.30,.22,.50),"4c5639")
 land.chest(f,Vector3(.42,.50,-.50),Vector3(.24,.18,.36),"5d5135")
 # A coiled rope, a lifebuoy and two paddles.
 f.tint("c9b98d")
 for k in 3:
  var coil=[]
  var thick=[]
  for m in 13:
   var a=TAU*m/12.
   coil.append(Vector3(.40+cos(a)*(.15-.02*k),.43+k*.035,-.06+sin(a)*(.15-.02*k)))
   thick.append(.018)
  pipe(f,coil,thick,6)
 f.tint("d8612c")
 ring(f,Vector3(0.,1.68,2.27),.19,.050)
 f.tint(Land.CREAM)
 for k in 4:
  var a=TAU*k/4.+.4
  f.tube(Vector3(cos(a)*.19,1.68+sin(a)*.19,2.27),.056,.056,.05,Vector3(0.,0.,a),8)
 f.tint("8d7a50")
 for side in [-1.,1.]:
  Land.rod(f,Vector3(side*.60,.45,-.95),Vector3(side*.60,.45,.55),.018,5)
  f.box(Vector3(side*.60,.45,-1.05),Vector3(.13,.025,.34))
 f.tint(Land.STEEL).tube(Vector3(0.,.62,-2.16),.045,.045,.20,Vector3.ZERO,8)
 Land.rod(f,Vector3(-.09,.68,-2.16),Vector3(.09,.68,-2.16),.02,6)

# A ring that stands upright and faces forward and back.
static func ring(f,c:Vector3,r:float,thick:float):
 for k in 16:
  var a=TAU*k/16.
  var b=TAU*(k+1)/16.
  Land.rod(f,c+Vector3(cos(a),sin(a),0.)*r,c+Vector3(cos(b),sin(b),0.)*r,thick,8)

# ---- Gun ----

func cradle(f):
 Land.new().gunner(f,-.10)
 f.tint(Land.BLACK).tube(Vector3(0.,-.22,-.08),.085,.055,.74,Vector3.ZERO,10)
 f.tint("4c5639")
 for side in [-1.,1.]: f.box(Vector3(side*.11,-.36,.42),Vector3(.15,.50,.20))
 f.tint(TRIM)
 for side in [-1.,1.]:
  f.box(Vector3(side*.27,.20,-.34),Vector3(.36,.56,.035),Vector3(.08,-side*.34,0.),Vector2(.80,1.))
  f.tint(Land.GLASS).box(Vector3(side*.25,.38,-.372),Vector3(.18,.09,.03),Vector3(.08,-side*.34,0.)).tint(TRIM)
 f.box(Vector3(0.,-.03,-.32),Vector3(.30,.10,.04))

# Two heavy barrels side by side.
func barrel(f):
 f.tint(Land.STEEL).box(Vector3(0.,0.,-.06),Vector3(.26,.14,.40))
 for x in [-.085,.085]:
  f.tint(Land.BLACK).tube(Vector3(x,.02,-.64),.036,.030,.84,Vector3(-PI*.5,0.,0.),9)
  for k in 4: f.tube(Vector3(x,.02,-.36-k*.08),.046,.046,.022,Vector3(-PI*.5,0.,0.),9)
  f.tube(Vector3(x,.02,-1.08),.050,.045,.14,Vector3(-PI*.5,0.,0.),9)
 f.tint("49543a")
 for x in [-.22,.22]: f.box(Vector3(x,-.02,-.04),Vector3(.15,.20,.26))
 f.tint(Land.GOLD)
 for x in [-.14,.14]: f.box(Vector3(x,.06,-.06),Vector3(.05,.03,.07))

# ---- Crew and motors ----

# The driver, standing at the wheel.
func driver(f): Kit.Figures.build(f,Kit.FRIENDS.driver)

# One outboard. It turns about its own upright pin.
func motor(f):
 f.tint("23282a").box(Vector3(0.,.42,.16),Vector3(.34,.46,.54),Vector3.ZERO,Vector2(.80,.78))
 f.tint("2f3638").box(Vector3(0.,.19,.15),Vector3(.30,.06,.50))
 f.tint(Land.GOLD).box(Vector3(0.,.34,.16),Vector3(.345,.035,.545))
 f.tint(Land.CREAM)
 for side in [-1.,1.]: f.box(Vector3(side*.158,.46,.16),Vector3(.02,.07,.26))
 f.tint(Land.STEEL).box(Vector3(0.,-.18,.14),Vector3(.12,.70,.24))
 f.box(Vector3(0.,-.56,.22),Vector3(.24,.025,.42))
 f.tint("23282a").tube(Vector3(0.,-.76,.18),.07,.05,.42,Vector3(PI*.5,0.,0.),10)
 f.box(Vector3(0.,-.92,.10),Vector3(.03,.24,.20))
 f.tint("8f8a76")
 for k in 3:
  var a=TAU*k/3.
  f.box(Vector3(cos(a)*.10,-.76+sin(a)*.10,.42),Vector3(.14,.08,.02),Vector3(.0,.5,a))

# ---- A wooden fishing boat ----

# Half width, keel depth and height of the side at s, from 0 at the bow to 1 at the stern.
static func plank(s:float,k:float,inset:float) -> Vector3:
 var wide=.84*pow(sin(s*PI*.5),.72)*(1.-.10*s*s)-inset
 var deep=.34*(1.-pow(1.-s,3.))+.02-inset
 var high=.50+.36*pow(1.-s,2.2)+.05*s*s
 var a=k*PI*.5
 return Vector3(maxf(.012,wide)*signf(sin(a))*pow(absf(sin(a)),.80),lerpf(high,-deep,pow(cos(a),.72)),lerpf(-2.75,2.35,s)+.55*pow(1.-s,3.)*pow(cos(a),.72))

static func fishing(f,paint:String):
 var n=12
 var m=10
 for side in 2:
  var inset=0. if side==0 else .055
  for i in n:
   for j in m:
    var k0=-1.+2.*j/m
    var k1=-1.+2.*(j+1)/m
    var a=plank(float(i)/n,k0,inset)
    var b=plank(float(i+1)/n,k0,inset)
    var c=plank(float(i+1)/n,k1,inset)
    var d=plank(float(i)/n,k1,inset)
    var out=(a+b+c+d)*.25
    out=Vector3(out.x,out.y-.45,-.25 if i==0 else 0.)
    var row=mini(j,m-1-j)
    if side==0: f.cloth("f0ece0" if row==0 else paint if row<4 else "7a3b2c")
    else: f.cloth("a7794c" if row%2 else "9a6e43")
    f.face([a,b,c,d],out if side==0 else -out)
 # The transom, the rail, the floor and two seats.
 var back=[]
 for j in m+1: back.append(plank(1.,-1.+2.*j/m,0.))
 f.cloth(paint)
 for j in range(1,m): f.face([back[0],back[j],back[j+1]],Vector3.BACK)
 f.cloth("9a6e43")
 for j in range(1,m): f.face([back[0]-Vector3(0.,0.,.05),back[j]-Vector3(0.,0.,.05),back[j+1]-Vector3(0.,0.,.05)],Vector3.FORWARD)
 for side in [-1.,1.]:
  var path=[]
  for i in n+1: path.append(plank(float(i)/n,side,0.)+Vector3(0.,.015,0.))
  f.cloth("6f4a2c").limb(path,Array(range(n+1)).map(func(_i): return .035),6)
 f.limb([back[0],(back[0]+back[-1])*.5,back[-1]],[.035,.035,.035],6)
 var stem=[]
 for k in [1.,.7,.45,.25,0.]: stem.append(plank(0.,k,0.)*Vector3(0.,1.,1.)+Vector3(0.,.03*k,-.01))
 f.limb(stem,[.045,.045,.045,.045,.04],6)
 f.cloth("b58a58").box(Vector3(0.,.10,.55),Vector3(.86,.05,2.9))
 for seat in [[-.75,1.08],[1.15,1.38]]: f.cloth("8c6238").box(Vector3(0.,.36,seat[0]),Vector3(seat[1],.05,.30))
 # Net, floats, a crate of fish, oars and a small outboard.
 f.cloth("5b7d6a").ball(Vector3(.05,.22,-1.55),Vector3(.36,.20,.42),Vector3.ZERO,9).ball(Vector3(-.16,.28,-1.35),Vector3(.24,.15,.26),Vector3.ZERO,8)
 for k in 4: f.cloth("e2692f").ball(Vector3(.20*cos(k*1.7),.38,-1.5+.24*sin(k*1.7)),Vector3.ONE*.06,Vector3.ZERO,6)
 f.cloth("3f6f9a").box(Vector3(-.28,.26,.10),Vector3(.44,.24,.60),Vector3(0.,.1,0.),Vector2.ONE,.02)
 for k in 5: f.cloth("b9c4c9").ball(Vector3(-.28+.10*(k%2)-.05,.39,-.08+k*.09),Vector3(.045,.03,.13),Vector3(0.,k*.7,0.),6)
 for side in [-1.,1.]: f.cloth("b58a58").limb([Vector3(side*.34,.47,-1.0),Vector3(side*.52,.47,1.1)],[.022,.022],6).box(Vector3(side*.54,.47,1.34),Vector3(.12,.02,.50))
 f.tint("2d3136").box(Vector3(0.,.78,2.52),Vector3(.26,.30,.36),Vector3.ZERO,Vector2(.85,.85),.05).tube(Vector3(0.,.20,2.52),.05,.05,.95)
 f.tint("20252a").limb([Vector3(0.,.84,2.36),Vector3(.05,.88,1.95)],[.018,.018],6)
