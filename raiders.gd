extends RefCounted
# Enemy aircraft and ships, and what is left of aircraft that came down. Noses point toward -Z.
# hostiles.gd adds the spinning rotors and knows where each gun sits, so those points must stay.
const Trim=preload("res://walls/trim.gd")
const Motors=preload("res://motor_pool.gd")
const Stores=preload("res://stores.gd")
const Forts=preload("res://forts.gd")
const RED="96412d"
const DARK="2c2a28"
const BLACK="171918"
const STEEL="565a58"
const GLASS="18323d"
const CREAM="d8cfba"
const LAMP="ff4a22"

# ---- Shapes ----

static func at(t:Trim,p:Vector3,turn:Vector3,make:Callable,size=Vector3.ONE):
 var before:Transform3D=t.frame
 t.frame=before*Transform3D(Basis.from_euler(turn).scaled_local(size),p)
 make.call()
 t.frame=before

# Skins a wing over its sections, from one tip to the other: [x, y, z of the middle, chord, thickness].
static func wing(t:Trim,sections:Array):
 var rows=[]
 var cut=func(s:Array,k:float) -> PackedVector3Array:
  var row=PackedVector3Array()
  for i in 15:
   var a=TAU*(i%14)/14.
   var u=(1.-cos(a))*.5
   row.append(Vector3(s[0],s[1]+sin(a)*s[4]*.5*k*(.25+1.1*pow(1.-u,.65)),s[2]+(u-.5)*s[3]*lerpf(.96,1.,k)))
  return row
 rows.append(cut.call(sections[0],.02))
 for s in sections: rows.append(cut.call(s,1.))
 rows.append(cut.call(sections[-1],.02))
 t.skin(rows)

# A wing that stands upright: [height, z of the middle, chord, thickness] from the root up.
static func fin(t:Trim,p:Vector3,sections:Array,lean=0.):
 var before:Transform3D=t.frame
 t.frame=before*Transform3D(Basis(Vector3.BACK,PI*.5+lean),p)
 wing(t,sections.map(func(s): return [s[0],0.,s[1],s[2],s[3]]))
 t.frame=before

# A surface over a grid of points, smooth across it. `away` points out of the thing it covers.
static func sheet(t:Trim,rows:Array,away:Vector3):
 var n:int=rows[0].size()
 var start:int=t.points.size()
 for j in rows.size():
  for i in n:
   var across:Vector3=rows[j][mini(i+1,n-1)]-rows[j][maxi(i-1,0)]
   var along:Vector3=rows[mini(j+1,rows.size()-1)][i]-rows[maxi(j-1,0)][i]
   var normal=across.cross(along)
   if normal.length_squared()<1e-12: normal=away
   if normal.dot(away)<0.: normal=-normal
   t.put(rows[j][i],normal.normalized(),Vector2(rows[j][i].z,rows[j][i].y+rows[j][i].x*.3))
 for j in rows.size()-1:
  for i in n-1:
   var a=start+j*n+i
   t.tri(a,a+1,a+n+1)
   t.tri(a,a+n+1,a+n)

# A hull with a raked bow and a flat stern. deck is its height over the water, rail how far the
# sides rise above that at the bow and along the rest.
static func ship(t:Trim,bow:float,stern:float,half:float,deck:float,low:float,flare:float,rail:Vector2,tone:String,boot:String,floor_code:String,n=14):
 var rows=[]
 for j in n+1:
  var u=pow(j/float(n),1.25)
  var wide=half*(1.-pow(1.-minf(u/.58,1.),2.1))*(1.-.10*smoothstep(.75,1.,u))
  var top=deck+lerpf(rail.x,rail.y,smoothstep(.0,.38,u))
  var z=func(h:float): return lerpf(bow,stern,u)+(1.-clampf((h-low)/(top-low),0.,1.))*(stern-bow)*.13*pow(1.-u,2.)
  rows.append({"u":u,"deck":Vector3(wide-.05,deck,z.call(deck)),"rail":Vector3(wide,top,z.call(top)),"line":Vector3(wide*lerpf(flare,.94,u*.6),.10,z.call(.10)),
   "chine":Vector3(wide*flare*.80,low*.55,z.call(low*.55)),"keel":Vector3(0.,low*lerpf(.55,1.,smoothstep(0.,.3,u)),z.call(low))})
 for s in [-1.,1.]:
  var m=Vector3(s,1.,1.)
  t.tint(boot)
  sheet(t,rows.map(func(r): return [r.keel*m,r.chine*m]),Vector3(s*.3,-1.,0.))
  sheet(t,rows.map(func(r): return [r.chine*m,(r.chine*m).lerp(r.line*m,.6),r.line*m]),Vector3(s,-.2,-.01))
  t.clad(tone,Trim.RUST)
  sheet(t,rows.map(func(r): return [r.line*m,(r.line*m).lerp(r.rail*m,.5),r.rail*m]),Vector3(s,.1,-.01))
  t.tint(tone)
  sheet(t,rows.map(func(r): return [(r.rail-Vector3(minf(.05,r.rail.x),0.,0.))*m,r.deck*m]),Vector3(-s,0.,0.))
  t.tint(DARK).limb(rows.map(func(r): return r.rail*m),rows.map(func(_r): return .035),6,Vector3.RIGHT,false)
 t.clad(floor_code,Trim.RUST)
 sheet(t,rows.map(func(r): return [r.deck*Vector3(-1.,1.,1.),Vector3(0.,r.deck.y+.01,r.deck.z),r.deck]),Vector3.UP)
 var end:Dictionary=rows[-1]
 var flip=Vector3(-1.,1.,1.)
 t.tint(boot).face([end.keel,end.chine,end.line,end.line*flip,end.chine*flip],Vector3.BACK)
 t.clad(tone,Trim.RUST).face([end.line,end.rail,end.rail*flip,end.line*flip],Vector3.BACK)

static func tyre(t:Trim,p:Vector3,r:float,wide:float):
 t.cloth("1b1a19").tube(p,r,r,wide,Vector3(0.,0.,PI*.5),16).tube(p,r*.9,r*.9,wide*1.22,Vector3(0.,0.,PI*.5),16)
 t.tint(STEEL).tube(p,r*.5,r*.5,wide*1.26,Vector3(0.,0.,PI*.5),12)

# Seven tubes in a drum.
static func pod(t:Trim,p:Vector3,r:float,long:float,tone:String):
 t.tint(tone).tube(p,r,r,long,Vector3(PI*.5,0.,0.),16).tube(p+Vector3(0.,0.,long*.5+.05),r*.5,r,.10,Vector3(PI*.5,PI,0.),16)
 t.tube(p-Vector3(0.,0.,long*.5+.03),r*.86,r,.06,Vector3(PI*.5,0.,0.),16)
 t.tint(BLACK)
 for i in 7:
  var q=Vector3.ZERO if i==6 else Vector3(cos(TAU*i/6.),sin(TAU*i/6.),0.)*r*.56
  t.tube(p+q-Vector3(0.,0.,long*.5+.062),r*.20,r*.20,.012,Vector3(PI*.5,0.,0.),8)

static func rocket(t:Trim,p:Vector3,r:float,long:float,tone="efe6d3"):
 t.tint(tone).tube(p,r,r,long,Vector3(PI*.5,0.,0.),12).tube(p-Vector3(0.,0.,long*.5+r),r,.012,r*2.,Vector3(-PI*.5,0.,0.),12)
 t.tint(RED).tube(p-Vector3(0.,0.,long*.34),r*1.03,r*1.03,.05,Vector3(PI*.5,0.,0.),12)
 t.tint(DARK).box(p+Vector3(0.,0.,long*.42),Vector3(r*5.,.015,r*2.),Vector3(0.,0.,PI*.25)).box(p+Vector3(0.,0.,long*.42),Vector3(.015,r*5.,r*2.),Vector3(0.,0.,PI*.25))

# ---- Helicopters ----

# The cabin of a light helicopter, without its tail.
static func cabin(t:Trim,tone:String,broken=false):
 t.tint(tone)
 Motors.hull(t,[[-.82,.50,-.60,.40],[-.40,.56,-.64,.46],[.20,.56,-.62,.47],[.68,.45,-.48,.44],[1.05,.23,-.18,.34]],.58)
 Motors.hull(t,[[-1.46,.18,-.46,-.30],[-1.22,.38,-.58,-.26],[-.80,.505,-.63,-.24]],.58)
 if not broken:
  t.tint(GLASS)
  Motors.hull(t,[[-1.44,.17,-.40,-.16],[-1.32,.31,-.46,.02],[-1.08,.42,-.50,.25],[-.80,.485,-.52,.395]],.58)
  t.tint(DARK)
  t.rod([Vector3(0.,-.20,-1.47),Vector3(0.,.03,-1.335),Vector3(0.,.26,-1.085),Vector3(0.,.41,-.80)],.018,6)
 for s in [-1.,1.]:
  if not broken: t.tint(DARK).rod([Vector3(s*.36,-.28,-1.24),Vector3(s*.40,.02,-1.10),Vector3(s*.40,.28,-.84)],.016,6)
  # Doors with a window, a handle and a hinge.
  t.tint(GLASS).box(Vector3(s*.535,.06,-.42),Vector3(.05,.36,.52),Vector3(0.,0.,s*.05),Vector2(1.,.82),.02)
  t.tint(DARK).box(Vector3(s*.566,-.22,-.42),Vector3(.012,.012,.56),Vector3.ZERO,Vector2.ONE,0.).box(Vector3(s*.566,-.20,-.24),Vector3(.02,.03,.12),Vector3.ZERO,Vector2.ONE,0.)
  for z in [-.71,-.13]: t.box(Vector3(s*.558,-.08,z),Vector3(.012,.74,.014),Vector3.ZERO,Vector2.ONE,0.)

static func scout(t:Trim):
 var tone="3a4145"
 cabin(t,tone)
 t.tint(tone).limb([Vector3(0.,.08,.92),Vector3(0.,.13,1.5),Vector3(0.,.16,2.3),Vector3(0.,.17,2.98)],[.21,.135,.105,.085],12)
 # Engine cowl with an intake on each side and an exhaust.
 t.tint(RED)
 Motors.hull(t,[[-.30,.17,.40,.54],[-.02,.27,.36,.67],[.50,.27,.34,.66],[.98,.13,.28,.46]],.6)
 for s in [-1.,1.]:
  t.tint(DARK).box(Vector3(s*.262,.52,.06),Vector3(.03,.15,.24),Vector3.ZERO,Vector2.ONE,.012)
  for k in 3: t.tint(STEEL).box(Vector3(s*.280,.47+k*.05,.06),Vector3(.014,.012,.22),Vector3.ZERO,Vector2.ONE,0.)
 t.tint(STEEL).limb([Vector3(0.,.50,.90),Vector3(0.,.58,1.06),Vector3(0.,.66,1.16)],[.085,.085,.095],10,Vector3.RIGHT,false).tint(BLACK).tube(Vector3(0.,.665,1.165),.08,.08,.01,Vector3(.75,0.,0.),10)
 # Mast with its swash plate.
 t.tint(STEEL).tube(Vector3(0.,.72,0.),.055,.045,.28,Vector3.ZERO,10).tube(Vector3(0.,.72,0.),.13,.13,.035,Vector3.ZERO,14).tube(Vector3(0.,.84,0.),.10,.07,.06,Vector3.ZERO,12)
 for i in 3: t.rod([Vector3(cos(i*2.09)*.12,.64,sin(i*2.09)*.12),Vector3(cos(i*2.09)*.10,.80,sin(i*2.09)*.10)],.012,5)
 # Tail: fin above and below, and a tailplane with end plates.
 t.tint(RED)
 fin(t,Vector3(0.,.14,2.86),[[-.34,.16,.26,.035],[0.,.0,.44,.06],[.44,.22,.34,.05],[.80,.40,.24,.03]])
 wing(t,[[-.60,.16,2.44,.22,.025],[0.,.16,2.40,.30,.04],[.60,.16,2.44,.22,.025]])
 for s in [-1.,1.]: t.box(Vector3(s*.60,.17,2.46),Vector3(.022,.24,.26),Vector3.ZERO,Vector2(1.,.7),.008)
 t.tint(STEEL).tube(Vector3(.05,.46,2.96),.05,.05,.10,Vector3(0.,0.,PI*.5),8).rod([Vector3(0.,.18,2.98),Vector3(0.,-.30,3.16),Vector3(0.,-.34,3.30)],.016,5)
 # Skids.
 t.tint(DARK)
 for s in [-1.,1.]:
  t.rod([Vector3(s*.64,-.74,-1.50),Vector3(s*.64,-.86,-1.36),Vector3(s*.64,-.92,-1.16),Vector3(s*.64,-.92,.86)],.036,8)
  for z in [-.78,.34]: t.rod([Vector3(s*.20,-.58,z),Vector3(s*.44,-.68,z),Vector3(s*.64,-.92,z)],.030,6)
 # Gun on the right, its belt, and a box on the left to balance it.
 t.tint(STEEL).box(Vector3(.50,-.34,-.50),Vector3(.10,.14,.34),Vector3.ZERO,Vector2.ONE,.015).tint(BLACK).tube(Vector3(.48,-.44,-.95),.045,.045,.60,Vector3(-PI*.5,0.,0.),10)
 for i in 4: t.tube(Vector3(.48+cos(i*PI*.5)*.022,-.44+sin(i*PI*.5)*.022,-1.44),.012,.012,.56,Vector3(-PI*.5,0.,0.),6)
 t.tube(Vector3(.48,-.44,-1.66),.04,.04,.04,Vector3(-PI*.5,0.,0.),10)
 t.tint("5a5940").box(Vector3(-.56,-.42,-.40),Vector3(.18,.26,.56),Vector3.ZERO,Vector2.ONE,.03)
 t.tint(DARK).ball(Vector3(0.,-.56,-1.28),Vector3.ONE*.12,Vector3.ZERO,10).tint(GLASS).tube(Vector3(0.,-.57,-1.385),.06,.06,.02,Vector3(PI*.5,0.,0.),10)
 t.tint(DARK).rod([Vector3(-.22,.48,.55),Vector3(-.26,.92,.66)],.010,4)
 t.tint(LAMP,true).ball(Vector3(0.,-.68,.10),Vector3(.06,.05,.06),Vector3.ZERO,8).ball(Vector3(0.,.98,3.30),Vector3(.04,.05,.04),Vector3.ZERO,8)

static func gunship(t:Trim):
 var tone="33383a"
 t.tint(tone)
 Motors.hull(t,[[-2.58,.14,-.44,-.16],[-2.38,.28,-.54,-.02],[-1.95,.40,-.58,.12],[-1.25,.50,-.62,.26],[-.40,.60,-.62,.50],[.60,.60,-.58,.56],[1.30,.46,-.42,.52],[1.95,.28,-.14,.44],[2.70,.20,.02,.38],[4.10,.12,.12,.36]],.50)
 # Gunner in front, pilot behind and above, each under flat panes.
 t.tint(GLASS)
 Motors.hull(t,[[-2.10,.12,.02,.14],[-1.86,.27,.02,.38],[-1.42,.31,.04,.54],[-1.10,.25,.10,.55]],.42)
 Motors.hull(t,[[-1.14,.22,.26,.60],[-.92,.31,.26,.84],[-.44,.33,.30,.92],[-.06,.22,.34,.84]],.42)
 t.tint(tone)
 for s in [-1.,1.]:
  t.rod([Vector3(s*.11,.12,-2.11),Vector3(s*.235,.37,-1.86),Vector3(s*.265,.53,-1.42),Vector3(s*.21,.55,-1.10)],.020,5)
  t.rod([Vector3(s*.19,.58,-1.15),Vector3(s*.26,.83,-.92),Vector3(s*.275,.91,-.44),Vector3(s*.19,.83,-.06)],.020,5)
  for z in [[-1.64,.50],[-.68,.90]]: t.rod([Vector3(s*.31,z[1]-.36,z[0]),Vector3(s*.29,z[1]-.05,z[0]),Vector3(0.,z[1]+.02,z[0])],.016,5)
 # Engines: red cowls with round intakes and side exhausts.
 for s in [-1.,1.]:
  t.tint(RED)
  at(t,Vector3(s*.50,0.,0.),Vector3.ZERO,func(): Motors.hull(t,[[-.16,.17,.44,.80],[.04,.24,.38,.88],[.70,.25,.38,.88],[1.26,.16,.42,.76]],.62))
  t.tint(BLACK).tube(Vector3(s*.50,.62,-.17),.135,.135,.02,Vector3(PI*.5,0.,0.),14).tint(STEEL).tube(Vector3(s*.50,.62,-.20),.06,.015,.10,Vector3(-PI*.5,0.,0.),10)
  t.tint(STEEL).limb([Vector3(s*.54,.60,1.10),Vector3(s*.62,.63,1.34),Vector3(s*.76,.68,1.50)],[.15,.15,.16],12,Vector3.UP,false)
  t.tint(BLACK).ball(Vector3(s*.72,.665,1.46),Vector3.ONE*.125,Vector3.ZERO,10)
  for k in 4: t.tint(DARK).box(Vector3(s*.735,.62,.16+k*.15),Vector3(.02,.20,.05),Vector3.ZERO,Vector2.ONE,.006)
 t.tint(tone)
 Motors.hull(t,[[-.42,.14,.70,.88],[-.20,.26,.62,1.02],[.50,.27,.60,1.00],[1.30,.14,.46,.72]],.5)
 t.tint(STEEL).tube(Vector3(0.,1.12,-.10),.085,.075,.30,Vector3.ZERO,12).tube(Vector3(0.,1.08,-.10),.19,.19,.05,Vector3.ZERO,16).tube(Vector3(0.,1.25,-.10),.20,.12,.09,Vector3.ZERO,14)
 for i in 4: t.rod([Vector3(cos(i*PI*.5+.4)*.17,1.02,sin(i*PI*.5+.4)*.17-.10),Vector3(cos(i*PI*.5+.4)*.15,1.22,sin(i*PI*.5+.4)*.15-.10)],.016,5)
 # Stub wings with their load.
 t.tint(tone)
 wing(t,[[-1.76,-.14,-.02,.46,.07],[-.5,-.02,-.08,.80,.13],[.5,-.02,-.08,.80,.13],[1.76,-.14,-.02,.46,.07]])
 for s in [-1.,1.]:
  for x in [1.06,1.60]: t.tint(STEEL).box(Vector3(s*x,-.19,-.06),Vector3(.07,.20,.54),Vector3.ZERO,Vector2(1.,.9),.012)
  pod(t,Vector3(s*1.06,-.42,-.16),.20,1.10,"41463f")
  for k in [-1.,1.]: rocket(t,Vector3(s*1.60+k*.10,-.34,-.10),.065,1.05,"8c8c78")
  # Wheels on struts.
  t.tint(STEEL).limb([Vector3(s*.44,-.48,-.60),Vector3(s*.64,-.74,-.74),Vector3(s*.64,-1.06,-.90)],[.07,.055,.05],8)
  tyre(t,Vector3(s*.66,-1.08,-.90),.20,.13)
 # Gun turret under the chin and the eye in the nose.
 t.tint(STEEL).tube(Vector3(0.,-.64,-1.78),.20,.16,.18,Vector3.ZERO,14).box(Vector3(0.,-.74,-1.78),Vector3(.20,.16,.50),Vector3.ZERO,Vector2.ONE,.02)
 t.tint(BLACK).tube(Vector3(0.,-.74,-2.26),.042,.036,.80,Vector3(-PI*.5,0.,0.),10).tube(Vector3(0.,-.74,-2.62),.060,.060,.12,Vector3(-PI*.5,0.,0.),10).tube(Vector3(0.,-.74,-2.06),.075,.065,.20,Vector3(-PI*.5,0.,0.),10)
 t.tint(DARK).ball(Vector3(0.,-.28,-2.60),Vector3(.17,.15,.15),Vector3.ZERO,12).tint(GLASS).tube(Vector3(.06,-.28,-2.735),.055,.055,.03,Vector3(PI*.5,0.,0.),10).tube(Vector3(-.07,-.27,-2.73),.035,.035,.03,Vector3(PI*.5,0.,0.),8)
 # Tail.
 t.tint(RED)
 fin(t,Vector3(0.,.20,3.86),[[-.30,.20,.34,.05],[0.,.02,.62,.10],[.55,.26,.46,.08],[1.06,.48,.34,.05]])
 wing(t,[[-.86,.20,3.72,.30,.03],[0.,.20,3.66,.44,.07],[.86,.20,3.72,.30,.03]])
 t.tint(STEEL).tube(Vector3(.07,.86,4.12),.07,.06,.14,Vector3(0.,0.,PI*.5),10)
 t.limb([Vector3(0.,.10,3.50),Vector3(0.,-.28,3.66)],[.035,.03],6)
 tyre(t,Vector3(0.,-.34,3.68),.11,.07)
 t.tint(DARK).rod([Vector3(0.,.40,2.5),Vector3(0.,.72,2.62)],.012,4)
 # Numbers and panel lines stand out pale.
 t.cloth(CREAM)
 for s in [-1.,1.]: t.box(Vector3(s*.606,-.06,.30),Vector3(.008,.16,.10),Vector3.ZERO,Vector2.ONE,0.).box(Vector3(s*.606,-.06,.46),Vector3(.008,.16,.10),Vector3.ZERO,Vector2.ONE,0.)
 t.tint(LAMP,true)
 for s in [-1.,1.]: t.ball(Vector3(s*1.78,-.13,-.08),Vector3(.05,.06,.12),Vector3.ZERO,8)
 t.ball(Vector3(0.,1.26,4.36),Vector3(.05,.06,.05),Vector3.ZERO,8)

# The boss wears more armour and carries more.
static func warden(t:Trim):
 gunship(t)
 t.tint(RED)
 for s in [-1.,1.]:
  t.box(Vector3(s*.55,-.12,-1.20),Vector3(.07,.46,1.10),Vector3(0.,s*-.13,s*.06),Vector2(1.,.84),.02)
  t.box(Vector3(s*.66,-.20,.20),Vector3(.07,.62,1.30),Vector3(0.,0.,s*.04),Vector2(1.,.90),.02)
  t.tint(DARK)
  for z in [-.30,.20,.70]:
   for y in [-.42,.02]: t.tube(Vector3(s*.70,y,z),.022,.022,.02,Vector3(0.,0.,PI*.5),6)
  pod(t,Vector3(s*1.66,.18,-.10),.22,1.25,"3a2b26")
  t.tint(STEEL).box(Vector3(s*1.66,-.02,-.05),Vector3(.09,.16,.60),Vector3.ZERO,Vector2.ONE,.01)
  t.tint(LAMP,true).box(Vector3(s*.30,.02,-2.38),Vector3(.13,.05,.06),Vector3(0.,s*-.5,0.),Vector2.ONE,.012)
  t.tint(RED)
 t.cloth(CREAM).box(Vector3(0.,1.025,.45),Vector3(.20,.012,.62),Vector3.ZERO,Vector2.ONE,0.)
 # Sensor mast behind the rotor.
 t.tint(DARK).tube(Vector3(0.,1.02,.86),.10,.13,.20,Vector3.ZERO,12).tube(Vector3(0.,1.16,.86),.19,.08,.10,Vector3.ZERO,14)

# ---- Aeroplanes ----

static func seaplane(t:Trim):
 var tone="6d5a3f"
 t.tint(tone)
 Motors.hull(t,[[-1.95,.40,-.42,.40],[-1.5,.44,-.46,.44],[-.4,.45,-.46,.50],[.7,.38,-.38,.46],[1.9,.25,-.18,.38],[3.45,.09,.08,.32]],.56)
 # Radial engine: a short cowl, cylinders inside, a spinner and exhaust stubs.
 t.tint(DARK).tube(Vector3(0.,-.01,-2.10),.47,.44,.34,Vector3(-PI*.5,0.,0.),20).tint(BLACK).tube(Vector3(0.,-.01,-2.275),.38,.38,.02,Vector3(PI*.5,0.,0.),18)
 for i in 9: t.tint(STEEL).tube(Vector3(cos(TAU*i/9.)*.24,-.01+sin(TAU*i/9.)*.24,-2.30),.055,.055,.08,Vector3(PI*.5,0.,0.),8)
 t.tint(RED).tube(Vector3(0.,-.01,-2.40),.12,.03,.24,Vector3(-PI*.5,0.,0.),12)
 for s in [-1.,1.]: t.tint("4a3a30").limb([Vector3(s*.38,-.22,-1.96),Vector3(s*.47,-.28,-1.72),Vector3(s*.47,-.29,-1.44)],[.05,.05,.05],8)
 t.tint(GLASS)
 Motors.hull(t,[[-1.40,.18,.36,.48],[-1.16,.30,.32,.74],[-.40,.32,.34,.80],[.10,.22,.34,.62]],.45)
 t.tint(tone)
 for z in [-1.16,-.78,-.40]: t.rod([Vector3(-.315,.44,z),Vector3(-.25,.76,z),Vector3(0.,.80,z),Vector3(.25,.76,z),Vector3(.315,.44,z)],.018,5)
 # Wing in red with cream bands, struts and guns.
 t.tint(RED)
 wing(t,[[-4.2,.62,-.36,.86,.07],[-2.9,.57,-.40,1.20,.13],[-.3,.50,-.44,1.36,.17],[.3,.50,-.44,1.36,.17],[2.9,.57,-.40,1.20,.13],[4.2,.62,-.36,.86,.07]])
 for s in [-1.,1.]:
  t.cloth(CREAM).box(Vector3(s*3.2,.648,-.44),Vector3(.44,.012,.84),Vector3(0.,0.,s*.045),Vector2(1.,.94),0.).box(Vector3(s*3.2,.505,-.44),Vector3(.44,.012,.84),Vector3(0.,0.,s*.045),Vector2(1.,.94),0.)
  t.tint(tone)
  for z in [-.74,-.08]: t.beam(Vector3(s*.42,-.30,z),Vector3(s*2.3,.49,z),.07,.03)
  t.tint(BLACK).tube(Vector3(s*1.72,.48,-1.30),.030,.026,.62,Vector3(-PI*.5,0.,0.),8).tube(Vector3(s*1.72,.48,-1.05),.05,.05,.30,Vector3(-PI*.5,0.,0.),8)
  # Floats on struts and wires.
  t.tint("8a8f8a")
  at(t,Vector3(s*1.04,0.,0.),Vector3.ZERO,func(): Motors.hull(t,[[-2.25,.06,-1.00,-.88],[-1.95,.17,-1.16,-.84],[-1.2,.23,-1.24,-.82],[-.1,.23,-1.24,-.82],[.02,.22,-1.16,-.82],[1.45,.07,-1.0,-.86]],.55))
  t.tint(RED).box(Vector3(s*1.04,-.92,1.44),Vector3(.02,.30,.22),Vector3.ZERO,Vector2(1.,.8),.006)
  t.tint(DARK)
  for z in [-1.05,.30]: t.beam(Vector3(s*.34,-.32,z*.8),Vector3(s*1.02,-.84,z),.06,.03)
  t.beam(Vector3(s*.34,-.32,.24),Vector3(s*1.02,-.84,-1.05),.02)
  t.tint(LAMP,true).ball(Vector3(s*4.22,.62,-.50),Vector3(.05,.05,.10),Vector3.ZERO,8)
 t.tint(DARK).beam(Vector3(-.98,-.86,-1.05),Vector3(.98,-.86,-1.05),.04).beam(Vector3(-.98,-.86,.30),Vector3(.98,-.86,.30),.04)
 t.tint(RED)
 wing(t,[[-1.36,.30,3.14,.48,.04],[0.,.28,3.08,.82,.08],[1.36,.30,3.14,.48,.04]])
 fin(t,Vector3(0.,.26,3.06),[[0.,0.,.86,.08],[.55,.14,.66,.06],[1.06,.28,.42,.04]])

static func jet(t:Trim):
 var tone="3d4347"
 t.tint(tone)
 Motors.hull(t,[[-4.62,.02,-.02,.04],[-4.1,.16,-.14,.18],[-3.2,.32,-.26,.34],[-2.1,.44,-.34,.42],[-.6,.50,-.38,.42],[1.2,.56,-.36,.36],[2.95,.46,-.26,.28]],.60)
 t.tint(DARK).tube(Vector3(0.,.01,-4.86),.014,.008,.50,Vector3(-PI*.5,0.,0.),6)
 t.tint(GLASS)
 Motors.hull(t,[[-2.85,.05,.28,.34],[-2.45,.22,.28,.58],[-1.85,.27,.30,.70],[-1.1,.20,.32,.58],[-.5,.06,.34,.44]],.55)
 t.tint(tone).rod([Vector3(-.245,.42,-2.1),Vector3(-.16,.66,-2.1),Vector3(.16,.66,-2.1),Vector3(.245,.42,-2.1)],.016,5)
 for s in [-1.,1.]:
  # Square intakes along the sides run back to the engines.
  t.tint(tone)
  at(t,Vector3(s*.60,0.,0.),Vector3.ZERO,func(): Motors.hull(t,[[-1.35,.22,-.36,.18],[-.6,.25,-.38,.20],[1.0,.22,-.34,.20],[2.7,.14,-.24,.20]],.30))
  t.tint(BLACK).box(Vector3(s*.61,-.09,-1.37),Vector3(.34,.44,.02),Vector3.ZERO,Vector2.ONE,0.)
  t.tint(RED)
  wing(t,[[s*.50,.02,.70,2.70,.14],[s*1.6,.01,1.28,1.70,.10],[s*2.9,.0,1.86,.72,.05]])
  t.cloth(CREAM).box(Vector3(s*2.0,.058,1.52),Vector3(.22,.010,.92),Vector3(0.,s*-.40,0.),Vector2.ONE,0.)
  t.tint(tone)
  wing(t,[[s*.50,.02,2.90,.94,.07],[s*1.55,.02,3.22,.46,.03]])
  fin(t,Vector3(s*.52,.24,2.10),[[0.,.0,1.20,.08],[.60,.34,.84,.06],[1.14,.66,.50,.04]],s*-.24)
  t.tint(RED)
  fin(t,Vector3(s*.52+s*.24,1.16,2.10),[[0.,.56,.56,.05],[.20,.68,.44,.035]],s*-.24)
  rocket(t,Vector3(s*2.94,.0,1.55),.06,1.5)
  rocket(t,Vector3(s*1.62,-.20,.95),.08,1.7)
  t.tint(DARK).box(Vector3(s*1.62,-.07,1.05),Vector3(.05,.16,.66),Vector3.ZERO,Vector2.ONE,.01)
  # Nozzle and its glow.
  t.tint("4a4642").tube(Vector3(s*.25,.01,3.08),.25,.20,.36,Vector3(PI*.5,0.,0.),16)
  t.tint("ffb347",true).tube(Vector3(s*.25,.01,3.262),.165,.165,.01,Vector3(PI*.5,0.,0.),14)
 t.tint(DARK).box(Vector3(0.,-.40,-.3),Vector3(.20,.10,1.9),Vector3.ZERO,Vector2(.9,.9),.03)

# ---- Ships ----

static func boat(t:Trim):
 ship(t,-3.1,2.7,1.05,.55,-.5,.72,Vector2(.34,.14),"47525a","5d2c22","5b6058",12)
 # Fenders along the sides.
 t.cloth("1f1e1c")
 for s in [-1.,1.]:
  for z in [-.5,.7,1.9]: t.ball(Vector3(s*1.09,.36,z),Vector3(.10,.20,.10),Vector3.ZERO,8)
 # Wheelhouse: raked panes, a red roof and a door behind.
 t.tint("6b7478")
 t.solid([Vector3(-.62,.55,-.24),Vector3(.62,.55,-.24),Vector3(.62,.55,1.24),Vector3(-.62,.55,1.24),Vector3(-.58,1.02,-.16),Vector3(.58,1.02,-.16),Vector3(.58,1.02,1.20),Vector3(-.58,1.02,1.20)],
  [[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]],.03)
 t.tint(GLASS)
 t.solid([Vector3(-.56,1.02,-.14),Vector3(.56,1.02,-.14),Vector3(.56,1.02,1.16),Vector3(-.56,1.02,1.16),Vector3(-.50,1.44,.10),Vector3(.50,1.44,.10),Vector3(.50,1.44,1.12),Vector3(-.50,1.44,1.12)],
  [[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]],.01)
 t.tint("6b7478")
 for p in [[Vector3(-.56,1.02,-.14),Vector3(-.50,1.44,.10)],[Vector3(0.,1.02,-.145),Vector3(0.,1.44,.095)],[Vector3(.56,1.02,-.14),Vector3(.50,1.44,.10)],[Vector3(-.565,1.02,.50),Vector3(-.505,1.44,.55)],[Vector3(.565,1.02,.50),Vector3(.505,1.44,.55)],[Vector3(-.56,1.02,1.16),Vector3(-.50,1.44,1.12)],[Vector3(.56,1.02,1.16),Vector3(.50,1.44,1.12)]]: t.beam(p[0],p[1],.055)
 t.tint(RED).box(Vector3(0.,1.50,.58),Vector3(1.22,.11,1.34),Vector3.ZERO,Vector2(.94,.94),.03)
 t.door(Vector3(0.,.58,1.235),Vector3.BACK,.46,.80,"47525a",Trim.RUST,"3b4346")
 # Mast with radar bar, aerials and a searchlight.
 t.tint(STEEL).beam(Vector3(-.16,1.55,.98),Vector3(-.05,2.30,.90),.045).beam(Vector3(.16,1.55,.98),Vector3(.05,2.30,.90),.045).beam(Vector3(-.42,2.10,.91),Vector3(.42,2.10,.91),.04)
 t.tint(CREAM).box(Vector3(0.,2.38,.88),Vector3(.80,.09,.10),Vector3(0.,.5,0.),Vector2.ONE,.02).tint(DARK).tube(Vector3(0.,2.31,.88),.07,.06,.08,Vector3.ZERO,10)
 for s in [-1.,1.]: t.tint(DARK).rod([Vector3(s*.40,2.10,.91),Vector3(s*.44,2.86,1.02)],.010,4)
 t.tint(DARK).tube(Vector3(.38,1.66,.18),.09,.11,.16,Vector3(-PI*.5,0.,0.),12).tint("ffe3ac",true).tube(Vector3(.38,1.66,.095),.095,.095,.01,Vector3(-PI*.5,0.,0.),12)
 Forts.lamp(t,Vector3(0.,2.46,.88),.07)
 # Engines, ammunition, a life ring and ropes.
 for s in [-1.,1.]:
  t.tint("23272a").box(Vector3(s*.40,.92,2.62),Vector3(.32,.40,.44),Vector3.ZERO,Vector2(.86,.86),.05).tube(Vector3(s*.40,.30,2.78),.07,.06,.90,Vector3.ZERO,8)
  t.tint(RED).box(Vector3(s*.40,1.00,2.62),Vector3(.335,.06,.455),Vector3.ZERO,Vector2.ONE,.012)
 Forts.ammo(t,Vector3(-.50,.57,-.72),.5)
 Forts.ammo(t,Vector3(.46,.57,1.70),.1,"6b5a3a")
 var ring=[]
 for i in 15: ring.append(Vector3(.645,.82+cos(TAU*i/14.)*.17,.62+sin(TAU*i/14.)*.17))
 t.cloth("d8612c").limb(ring,range(15).map(func(_i): return .042),6,Vector3.RIGHT,false)
 t.cloth("a08c62").tube(Vector3(-.52,.60,1.86),.20,.20,.07,Vector3.ZERO,12).tube(Vector3(-.52,.66,1.86),.16,.16,.05,Vector3.ZERO,12)
 t.tint(STEEL).railing(Vector3(-.96,.62,1.5),Vector3(-.96,.62,2.5),.42,.5).railing(Vector3(.96,.62,1.5),Vector3(.96,.62,2.5),.42,.5)
 # Post of the bow gun.
 t.tint(STEEL).tube(Vector3(0.,.79,-1.35),.055,.045,.40,Vector3.ZERO,10).tube(Vector3(0.,.60,-1.35),.19,.16,.05,Vector3.ZERO,14)

# The deck lies 1.7 m above the waterline. Guns mount on it as separate units.
static func frigate(t:Trim):
 var grey="5b666c"
 ship(t,-13.2,11.6,2.5,1.7,-1.3,.66,Vector2(.55,.0),"4b555c","5d2c22","5a625c",20)
 t.cloth(RED)
 # Its number, and a red band along the side.
 for s in [-1.,1.]:
  for z in 9: t.box(Vector3(s*2.475,1.42,-3.4+z*1.56),Vector3(.05,.20,1.50),Vector3.ZERO,Vector2.ONE,0.)
  t.tint(STEEL).railing(Vector3(s*2.38,1.7,-5.6),Vector3(s*2.38,1.7,5.0),.72,1.3).railing(Vector3(s*2.34,1.7,5.0),Vector3(s*2.14,1.7,7.4),.72,1.3)
  t.cloth(RED)
 # Breakwater and capstans on the bow.
 t.tint(grey)
 for s in [-1.,1.]: t.beam(Vector3(0.,1.90,-10.2),Vector3(s*1.55,1.90,-9.5),.06,.44)
 for p in [Vector3(-.45,1.84,-10.9),Vector3(.45,1.84,-10.9)]: t.tint(DARK).tube(p,.14,.11,.28,Vector3.ZERO,12).tube(p+Vector3.UP*.16,.17,.17,.05,Vector3.ZERO,12)
 # Deckhouse: two storeys with sloped sides, and the bridge above.
 var block=func(x0:float,x1:float,y0:float,y1:float,front0:float,front1:float,back0:float,back1:float,tone:String):
  t.clad(tone,Trim.RUST).solid([Vector3(-x0,y0,front0),Vector3(x0,y0,front0),Vector3(x0,y0,back0),Vector3(-x0,y0,back0),Vector3(-x1,y1,front1),Vector3(x1,y1,front1),Vector3(x1,y1,back1),Vector3(-x1,y1,back1)],
   [[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]],.04)
 block.call(1.95,1.74,1.70,3.98,-5.5,-4.9,1.30,1.10,"6f7a7e")
 block.call(1.52,1.38,3.98,5.20,-4.55,-4.15,-1.05,-1.25,"737e82")
 # Bridge windows all the way round, with a brow over them.
 for i in 7: t.tint(GLASS).box(Vector3(-1.17+i*.39,4.78,-4.375),Vector3(.33,.40,.05),Vector3(.33,0.,0.),Vector2.ONE,.01)
 for s in [-1.,1.]:
  for i in 4: t.tint(GLASS).box(Vector3(s*1.445,4.78,-3.78+i*.50),Vector3(.05,.40,.40),Vector3(0.,0.,s*.11),Vector2.ONE,.01)
  # Bridge wings, doors, portholes, ladders and vents.
  t.clad("6f7a7e",Trim.RUST).slab(Vector3(s*1.40,3.98,-4.1),Vector3(s*2.10,4.06,-2.8)).tint(grey).slab(Vector3(s*2.06,4.06,-4.1),Vector3(s*2.12,4.72,-2.8),.01).slab(Vector3(minf(s*1.5,s*2.1),4.06,-4.14),Vector3(maxf(s*1.5,s*2.1),4.72,-4.08),.01)
  t.tint(DARK).tube(Vector3(s*1.80,4.40,-3.9),.13,.13,.16,Vector3(PI*.5,0.,0.),12)
  for z in [-3.9,-2.9,-.9,.1]: t.tint(DARK).tube(Vector3(s*1.87,2.95,z),.13,.13,.05,Vector3(0.,0.,PI*.5+s*.092),12).tint(GLASS).tube(Vector3(s*1.885,2.95,z),.095,.095,.05,Vector3(0.,0.,PI*.5+s*.092),12)
  t.tint(grey).box(Vector3(s*1.905,2.45,-1.9),Vector3(.06,1.30,.62),Vector3(0.,0.,s*.092),Vector2.ONE,.02).tint(DARK).box(Vector3(s*1.945,2.45,-1.70),Vector3(.03,.14,.05),Vector3.ZERO,Vector2.ONE,.006)
  # Platforms for the guns at the back of the deckhouse.
  t.clad("6f7a7e",Trim.RUST).slab(Vector3(s*.95,3.90,-.05),Vector3(s*2.12,4.0,1.18),.02).tint(grey).beam(Vector3(s*2.0,3.90,.1),Vector3(s*1.82,2.9,.1),.09).beam(Vector3(s*2.0,3.90,1.05),Vector3(s*1.82,2.9,1.05),.09)
  # Life rafts, torpedo tubes and a boat under its davit.
  for z in [4.1,4.6]: t.tint(CREAM).tube(Vector3(s*1.98,2.06,z),.20,.20,.42,Vector3(PI*.5,0.,0.),12)
  for k in 3: t.tint("5a5940").tube(Vector3(s*(1.62+(k%2)*.20),1.98+k*.19,3.0),.12,.12,1.7,Vector3(PI*.5,s*.12,0.),12)
  t.tint(DARK).box(Vector3(s*1.70,1.80,3.0),Vector3(.52,.20,.9),Vector3.ZERO,Vector2.ONE,.02)
 t.tint(RED).box(Vector3(0.,5.25,-2.75),Vector3(2.62,.10,3.0),Vector3.ZERO,Vector2(.95,.95),.02)
 # Funnel with a black top and louvres.
 t.clad("5d676b",Trim.RUST).solid([Vector3(-.85,1.70,1.45),Vector3(.85,1.70,1.45),Vector3(.85,1.70,3.45),Vector3(-.85,1.70,3.45),Vector3(-.62,4.05,1.85),Vector3(.62,4.05,1.85),Vector3(.62,4.05,3.35),Vector3(-.62,4.05,3.35)],
  [[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]],.10)
 t.tint(RED).box(Vector3(0.,3.72,2.58),Vector3(1.40,.34,1.66),Vector3(0.,0.,0.),Vector2(.95,.96),.06)
 t.tint(BLACK).box(Vector3(0.,4.12,2.60),Vector3(1.26,.30,1.52),Vector3.ZERO,Vector2(.96,.96),.06)
 for z in [2.25,2.90]: t.tube(Vector3(0.,4.36,z),.24,.22,.36,Vector3(.16,0.,0.),12)
 for s in [-1.,1.]:
  for k in 5: t.tint(DARK).box(Vector3(s*(.80-k*.022),2.3+k*.20,2.45),Vector3(.03,.07,.90),Vector3(0.,0.,s*.10),Vector2.ONE,.006)
 # Lattice mast, radar, spars, aerials and a flag.
 t.tint(STEEL).lattice(Vector3(0.,5.2,-2.2),Vector3(0.,8.2,-2.2),.62,5,.055,.45)
 t.beam(Vector3(-1.25,7.1,-2.2),Vector3(1.25,7.1,-2.2),.07).beam(Vector3(-.9,6.3,-2.2),Vector3(.9,6.3,-2.2),.06)
 for x in [-1.2,-.6,.6,1.2]: t.tint(DARK).rod([Vector3(x,7.1,-2.2),Vector3(x,7.86,-2.2)],.014,4)
 t.tint(CREAM).box(Vector3(0.,5.98,-3.35),Vector3(2.0,.62,.09),Vector3(-.12,0.,0.),Vector2.ONE,.03).tint(STEEL)
 for i in 6: t.box(Vector3(-.85+i*.34,5.98,-3.29),Vector3(.03,.60,.06),Vector3(-.12,0.,0.),Vector2.ONE,0.)
 t.beam(Vector3(0.,5.3,-3.3),Vector3(0.,5.8,-3.3),.14)
 t.tint(CREAM).ball(Vector3(-.85,5.56,-1.75),Vector3(.30,.34,.30),Vector3.ZERO,14).ball(Vector3(.85,5.56,-1.75),Vector3(.30,.34,.30),Vector3.ZERO,14)
 Forts.lamp(t,Vector3(0.,8.34,-2.2),.14)
 for s in [-1.,1.]: Forts.lamp(t,Vector3(s*1.14,5.36,-1.45),.09)
 # Landing deck at the stern.
 t.cloth("3f4744").slab(Vector3(-1.75,1.712,7.7),Vector3(1.75,1.722,11.0))
 t.cloth(CREAM)
 for s in [-1.,1.]: t.slab(Vector3(s*.62-.08,1.724,8.5),Vector3(s*.62+.08,1.732,10.2))
 t.slab(Vector3(-.62,1.724,9.27),Vector3(.62,1.732,9.43))
 for i in 20:
  var a=TAU*i/20.
  if i%2==0: t.box(Vector3(cos(a)*1.45,1.728,9.35+sin(a)*1.45),Vector3(.10,.008,.42),Vector3(0.,-a,0.),Vector2.ONE,0.)
 t.solid_box(Vector3(-2.3,-1.,-8.),Vector3(2.3,1.7,11.5)).solid_box(Vector3(-1.9,1.7,-5.3),Vector3(1.9,4.,1.2)).solid_box(Vector3(-1.45,4.,-4.4),Vector3(1.45,5.3,-1.1)).solid_box(Vector3(-.75,1.7,1.5),Vector3(.75,4.4,3.4)).solid_box(Vector3(-.3,5.3,-2.5),Vector3(.3,8.3,-1.9))

static func deckgun(t:Trim):
 t.clad("5b666c",Trim.RUST).tube(Vector3(0.,.14,0.),1.0,.96,.50,Vector3.ZERO,24)
 t.tint(DARK).tube(Vector3(0.,.395,0.),.90,.90,.03,Vector3.ZERO,24)
 Forts.bolts(t,.06,1.04,16,.028)

static func deckgun_gun(t:Trim):
 t.tint("6f7a7e")
 Motors.dome(t,[[.02,.78,-.72,.96],[.30,.76,-.74,.94],[.62,.62,-.58,.82],[.84,.44,-.34,.66]],.40)
 t.tint(DARK).box(Vector3(0.,.44,-.74),Vector3(.44,.50,.20),Vector3.ZERO,Vector2(.9,.9),.05)
 t.tint("4b5356").tube(Vector3(0.,.44,-1.06),.16,.13,.56,Vector3(-PI*.5,0.,0.),14)
 t.tint(DARK).tube(Vector3(0.,.44,-1.96),.085,.070,1.50,Vector3(-PI*.5,0.,0.),12).tube(Vector3(0.,.44,-2.66),.105,.105,.20,Vector3(-PI*.5,0.,0.),12)
 for k in 3: t.tube(Vector3(0.,.44,-1.30-k*.14),.13,.13,.04,Vector3(-PI*.5,0.,0.),12)
 t.cloth(RED).box(Vector3(0.,.856,.20),Vector3(.50,.010,.56),Vector3.ZERO,Vector2.ONE,0.)
 t.tint(DARK).tube(Vector3(.36,.80,.30),.14,.13,.08,Vector3.ZERO,12).box(Vector3(-.40,.72,-.12),Vector3(.14,.16,.20),Vector3.ZERO,Vector2.ONE,.02)
 t.tint(GLASS).box(Vector3(-.40,.74,-.225),Vector3(.09,.07,.01),Vector3.ZERO,Vector2.ONE,0.)
 t.door(Vector3(0.,.06,.94),Vector3.BACK,.42,.50,"5b666c",Trim.RUST,"3b4346")
 Forts.lamp(t,Vector3(0.,.92,.20),.09)

static func ciws(t:Trim):
 t.clad("5b666c",Trim.RUST).tube(Vector3(0.,.20,0.),.54,.46,.60,Vector3.ZERO,18)
 t.tint(DARK).tube(Vector3(0.,.50,0.),.42,.42,.03,Vector3.ZERO,18)
 Forts.bolts(t,.02,.56,10,.024)

static func ciws_gun(t:Trim):
 t.tint("e4ded0").tube(Vector3(0.,.92,.16),.36,.36,.60,Vector3.ZERO,18)
 t.ball(Vector3(0.,1.22,.16),Vector3(.36,.36,.36),Vector3.ZERO,18,0.)
 t.tint(STEEL).tube(Vector3(0.,.64,.16),.38,.38,.05,Vector3.ZERO,18)
 t.tint(RED)
 for s in [-1.,1.]: t.box(Vector3(s*.40,.34,.10),Vector3(.14,.62,.62),Vector3.ZERO,Vector2(1.,.72),.03)
 t.box(Vector3(0.,.10,.10),Vector3(.86,.16,.74),Vector3.ZERO,Vector2.ONE,.03)
 t.tint(DARK).box(Vector3(0.,.40,.02),Vector3(.52,.34,.62),Vector3.ZERO,Vector2.ONE,.03).tube(Vector3(0.,.30,.44),.20,.20,.44,Vector3(0.,0.,PI*.5),14)
 # Six barrels in clamps.
 for i in 6: t.tint(BLACK).tube(Vector3(cos(TAU*i/6.)*.068,.40+sin(TAU*i/6.)*.068,-.90),.022,.020,1.30,Vector3(-PI*.5,0.,0.),6)
 for z in [-.42,-.90,-1.44]: t.tint(STEEL).tube(Vector3(0.,.40,z),.112,.112,.045,Vector3(PI*.5,0.,0.),14)
 Forts.lamp(t,Vector3(0.,.60,-.24),.055)

# ---- Wrecks ----
# Each lies nose toward -Z, broken where it struck.

static func blade(t:Trim,p:Vector3,long:float,turn:Vector3,bent:float):
 at(t,p,turn,func():
  var rows=[]
  for i in 7:
   var u=i/6.
   var y=-bent*u*u*long*.5
   rows.append(PackedVector3Array([Vector3(u*long,y+.018,-.11),Vector3(u*long,y+.022,.0),Vector3(u*long,y+.006,.12),Vector3(u*long,y-.012,.0),Vector3(u*long,y+.018,-.11)]))
  t.tint("33383a").skin(rows))

static func wreck_scout(t:Trim):
 var tone="58685c"
 # Cabin on its side, windscreen gone.
 at(t,Vector3(-.05,.62,-.55),Vector3(.10,.16,.46),func():
  cabin(t,tone,true)
  t.cloth("171513").box(Vector3(0.,-.06,-.90),Vector3(.80,.64,.10),Vector3.ZERO,Vector2(.8,.8),.03)
  t.tint(DARK).rod([Vector3(0.,-.20,-1.44),Vector3(.05,.06,-1.30),Vector3(.02,.30,-1.02)],.020,6).rod([Vector3(-.36,-.28,-1.24),Vector3(-.42,.0,-1.12)],.018,6)
  t.tint("4a4f46").box(Vector3(.18,-.18,-.98),Vector3(.30,.16,.16),Vector3(.4,0.,0.),Vector2.ONE,.02)
  t.tint("23201e")
  Motors.hull(t,[[-.30,.17,.40,.54],[-.02,.27,.36,.67],[.50,.27,.34,.66],[.98,.13,.28,.46]],.6)
  t.tint(STEEL).tube(Vector3(0.,.72,0.),.055,.045,.28,Vector3.ZERO,10).tube(Vector3(0.,.84,0.),.11,.08,.07,Vector3.ZERO,12)
  blade(t,Vector3(.05,.86,0.),2.3,Vector3(0.,.5,-.10),.52)
  blade(t,Vector3(-.05,.86,0.),1.1,Vector3(0.,2.9,.25),-.35))
 # Tail boom snapped off behind it.
 at(t,Vector3(.35,.30,1.30),Vector3(-.10,.34,.3),func():
  t.tint(tone).limb([Vector3(0.,0.,-.30),Vector3(0.,.02,.4),Vector3(.02,.03,1.1),Vector3(.03,.03,1.75)],[.19,.13,.105,.085],12,Vector3.RIGHT,false)
  t.cloth("171513").tube(Vector3(0.,0.,-.30),.18,.18,.02,Vector3(PI*.5,0.,0.),12)
  t.tint("c9563a")
  fin(t,Vector3(0.,.02,1.64),[[-.20,.1,.26,.04],[0.,0.,.42,.06],[.46,.20,.32,.04],[.66,.30,.22,.03]])
  wing(t,[[-.50,.03,1.24,.22,.03],[0.,.03,1.20,.30,.05],[.28,.06,1.20,.28,.04]])
  blade(t,Vector3(.10,.30,1.74),.46,Vector3(0.,0.,1.2),.2)
  blade(t,Vector3(.10,.30,1.74),.40,Vector3(0.,0.,-1.7),-.4))
 # A skid, a blade, a door and bits of skin round about.
 t.tint(DARK).rod([Vector3(-1.30,.16,-1.1),Vector3(-1.26,.06,-.9),Vector3(-1.12,.05,.9)],.036,8).rod([Vector3(-1.20,.06,0.),Vector3(-.90,.30,.02)],.030,6)
 blade(t,Vector3(-2.2,.06,-1.5),1.9,Vector3(0.,.8,.03),.04)
 t.tint(tone).box(Vector3(1.20,.07,-.90),Vector3(.60,.04,.72),Vector3(.06,.5,-.08),Vector2(.9,.9),.012)
 t.tint(GLASS).box(Vector3(1.20,.095,-1.02),Vector3(.38,.03,.30),Vector3(.06,.5,-.08),Vector2.ONE,.01)
 for p in [Vector3(.9,.05,1.0),Vector3(-.8,.05,1.5),Vector3(1.5,.05,.4),Vector3(-1.6,.05,.9)]: t.tint("3a3f3c").box(p,Vector3(.34,.03,.24),Vector3(.12,p.x*3.,.10),Vector2(.7,.8),.008)

static func wreck_plane(t:Trim):
 var tone="b9b09a"
 at(t,Vector3(0.,.52,-.35),Vector3(.10,0.,-.14),func():
  t.tint(tone)
  Motors.hull(t,[[-1.35,.38,-.38,.34],[-.7,.44,-.42,.42],[.3,.42,-.40,.42],[1.20,.32,-.30,.36]],.52)
  t.cloth("171513").box(Vector3(0.,.02,1.21),Vector3(.50,.52,.02),Vector3.ZERO,Vector2.ONE,0.)
  t.tint(GLASS)
  Motors.hull(t,[[-.92,.18,.30,.44],[-.66,.33,.26,.74],[.16,.34,.28,.78],[.62,.22,.28,.52]],.45)
  t.tint(tone).rod([Vector3(-.34,.40,-.30),Vector3(-.26,.74,-.30),Vector3(.26,.74,-.30),Vector3(.34,.40,-.30)],.022,5)
  # Crumpled nose with the engine showing, and a bent propeller.
  t.tint("a8452e").tube(Vector3(-.02,-.06,-1.62),.36,.28,.50,Vector3(-PI*.5+.14,.10,0.),16)
  t.tint(DARK).tube(Vector3(-.05,-.12,-1.90),.24,.20,.20,Vector3(-PI*.5+.2,.10,0.),14)
  for i in 5: t.tint(STEEL).box(Vector3(-.05+cos(i*1.26)*.20,-.10+sin(i*1.26)*.20,-1.80),Vector3(.09,.12,.16),Vector3(0.,0.,i*1.26),Vector2.ONE,.012)
  t.tint(DARK).tube(Vector3(-.06,-.15,-2.04),.08,.03,.14,Vector3(-PI*.5+.2,.10,0.),10)
  blade(t,Vector3(-.06,-.13,-2.00),.72,Vector3(0.,0.,1.0),.9)
  blade(t,Vector3(-.06,-.13,-2.00),.60,Vector3(.2,0.,2.9),-1.1)
  # One wing still holds.
  t.tint(tone)
  wing(t,[[-3.5,-.08,.02,.66,.06],[-2.0,-.16,-.04,.88,.11],[-.34,-.22,-.08,1.06,.16]])
  t.tint("a8452e")
  wing(t,[[-3.62,-.07,.03,.60,.05],[-3.1,-.10,.02,.72,.085]]))
 at(t,Vector3(2.35,.14,.62),Vector3(.06,-.42,.03),func():
  t.tint(tone)
  wing(t,[[-1.25,0.,0.,1.02,.16],[.3,.02,.02,.86,.11],[1.15,.04,.06,.66,.06]])
  t.tint("a8452e")
  wing(t,[[.78,.032,.045,.745,.088],[1.22,.045,.06,.62,.05]])
  t.cloth("171513").box(Vector3(-1.26,0.,0.),Vector3(.02,.13,.80),Vector3.ZERO,Vector2.ONE,0.)
  for z in [-.28,.20]: t.tint(STEEL).beam(Vector3(-1.5,-.02,z),Vector3(-1.2,0.,z),.05))
 # Tail twisted to one side.
 at(t,Vector3(.26,.36,1.78),Vector3(.10,-.24,-.14),func():
  t.tint(tone)
  Motors.hull(t,[[-.80,.27,-.26,.28],[.1,.19,-.14,.24],[1.1,.07,.02,.18]],.52)
  t.cloth("171513").box(Vector3(0.,.01,-.81),Vector3(.42,.44,.02),Vector3.ZERO,Vector2.ONE,0.)
  t.tint("a8452e")
  fin(t,Vector3(0.,.14,.80),[[0.,0.,.66,.07],[.40,.14,.50,.05],[.76,.26,.34,.03]])
  t.tint(tone)
  wing(t,[[-.92,.14,.84,.36,.03],[0.,.10,.78,.56,.06],[.84,.02,.88,.36,.03]]))
 # A wheel, a door and scraps.
 tyre(t,Vector3(-.62,.17,.55),.17,.11)
 at(t,Vector3(1.32,.08,-.75),Vector3(0.,0.,PI*.5-.1),func(): tyre(t,Vector3.ZERO,.17,.11))
 t.tint(tone).box(Vector3(-1.1,.06,1.3),Vector3(.50,.035,.62),Vector3(.05,.7,.06),Vector2(.9,.9),.01)
 for p in [Vector3(.9,.05,-1.5),Vector3(-1.3,.05,-1.6),Vector3(1.4,.05,1.9)]: t.tint("8f876f").box(p,Vector3(.32,.03,.20),Vector3(.10,p.x*2.,.12),Vector2(.7,.8),.006)

static func wreck_cargo(t:Trim):
 var tone="6f7a78"
 var round=func(stations:Array):
  Motors.hull(t,stations,.86)
 # Front half, nose dug in.
 at(t,Vector3(0.,.86,-1.30),Vector3(-.06,0.,.10),func():
  t.tint(tone)
  round.call([[-2.55,.18,-.52,-.10],[-2.30,.54,-.80,.20],[-1.75,.88,-.96,.62],[-1.0,1.06,-1.06,.98],[.6,1.08,-1.08,1.06],[1.60,1.06,-1.06,1.06]])
  t.cloth("151413").tube(Vector3(0.,0.,1.60),1.0,1.0,.04,Vector3(PI*.5,0.,0.),20)
  # Stepped windscreen with its frames.
  t.tint(GLASS)
  Motors.hull(t,[[-2.10,.16,.16,.34],[-1.94,.46,.20,.66],[-1.55,.66,.36,.95],[-1.05,.62,.52,1.03]],.42)
  t.tint(tone)
  for x in [-.40,-.14,.14,.40]: t.rod([Vector3(x*.75,.34,-2.06+absf(x)*.10),Vector3(x,.665-absf(x)*.06,-1.945),Vector3(x*1.3,.95-absf(x)*.10,-1.55),Vector3(x*1.3,1.03,-1.05)],.022,5)
  for s in [-1.,1.]: t.rod([Vector3(s*.40,.34,-1.96),Vector3(s*.645,.50,-1.56),Vector3(s*.63,.66,-1.05)],.022,5)
  for s in [-1.,1.]:
   for z in [-.6,.1,.8]: t.tint(GLASS).tube(Vector3(s*1.045,.24,z),.12,.12,.06,Vector3(0.,0.,PI*.5),12)
  t.tint("d08a35").box(Vector3(0.,.0,.30),Vector3(2.18,.22,.01),Vector3.ZERO,Vector2.ONE,0.)
  # Ribs stand out where the skin is torn away.
  for k in 3:
   var hoop=[]
   for i in 13:
    var a=lerpf(-.6,PI+.6-k*.5,i/12.)
    hoop.append(Vector3(cos(a)*1.04,sin(a)*1.04,1.78+k*.30))
   t.tint("8a938f").limb(hoop,range(13).map(func(_i): return .035),6,Vector3.BACK,false)
  for a in [.3,1.2,2.2]: t.beam(Vector3(cos(a)*1.0,sin(a)*1.0,1.6),Vector3(cos(a)*1.0,sin(a)*1.0,2.36),.05))
 # Tail half, slewed round.
 at(t,Vector3(1.05,.72,3.10),Vector3(.05,-.36,.14),func():
  t.tint(tone)
  round.call([[-1.35,1.0,-.98,.98],[-.4,.86,-.72,.96],[.6,.60,-.28,.90],[1.6,.20,.30,.78]])
  t.cloth("151413").tube(Vector3(0.,0.,-1.36),.93,.93,.04,Vector3(PI*.5,0.,0.),20)
  t.tint("d08a35")
  fin(t,Vector3(0.,.70,1.05),[[0.,0.,1.20,.14],[.80,.26,.90,.10],[1.55,.50,.62,.06]])
  t.tint(tone)
  wing(t,[[-1.55,.66,1.36,.50,.05],[0.,.62,1.20,.84,.11],[1.40,.50,1.36,.52,.05]]))
 # Wings: one broken off short, one thrown clear.
 at(t,Vector3(-2.75,.42,-1.0),Vector3(0.,.10,.10),func():
  t.tint(tone)
  wing(t,[[-2.0,.06,.1,.86,.09],[.0,0.,.02,1.20,.18],[1.85,0.,0.,1.44,.26]])
  t.tint("59625f").tube(Vector3(.15,-.02,-.72),.30,.34,1.10,Vector3(-PI*.5,0.,0.),16).tint(BLACK).tube(Vector3(.15,-.02,-1.28),.22,.22,.02,Vector3(PI*.5,0.,0.),14)
  t.tint(DARK).tube(Vector3(.15,-.02,-1.36),.11,.03,.18,Vector3(-PI*.5,0.,0.),10)
  for i in 4: blade(t,Vector3(.15,-.02,-1.32),.74,Vector3(0.,0.,i*PI*.5+.3),.7 if i%2 else .2))
 at(t,Vector3(2.85,.20,-.10),Vector3(.06,-.50,.02),func():
  t.tint(tone)
  wing(t,[[-1.6,0.,0.,1.36,.24],[.2,.02,.04,1.10,.16],[1.7,.05,.10,.80,.08]])
  t.cloth("151413").box(Vector3(-1.61,0.,0.),Vector3(.02,.20,1.05),Vector3.ZERO,Vector2.ONE,0.)
  for z in [-.4,.0,.4]: t.tint(STEEL).beam(Vector3(-1.9,-.03,z),Vector3(-1.55,0.,z),.06))
 # Spilled cargo.
 Stores.at(t,Vector3(-.70,0.,1.45),.5,func(): Stores.planks(t,Vector3(.78,.62,.70),"8a6a3c"))
 Stores.at(t,Vector3(.30,0.,1.80),-.3,func(): Stores.planks(t,Vector3(.60,.50,.58),"94744a"))
 Stores.at(t,Vector3(-1.35,0.,2.35),1.1,func(): Stores.case(t,Vector3(.80,.46,.52),"5a5940","d9d2bb"))
 at(t,Vector3(-.35,.25,2.75),Vector3(0.,.4,PI*.5),func(): Stores.drum(t,"7d4030"))
 tyre(t,Vector3(-.95,.26,-2.9),.26,.18)
 for p in [Vector3(1.9,.05,1.5),Vector3(-2.1,.05,.9),Vector3(-1.5,.05,-3.4),Vector3(2.4,.05,2.2)]: t.tint(tone).box(p,Vector3(.60,.035,.42),Vector3(.10,p.x*2.,.08),Vector2(.7,.8),.010)
