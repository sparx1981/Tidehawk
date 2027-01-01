extends RefCounted
# What an enemy base is built from: gun pits, launchers, huts, towers, fuel and concrete.
# Everything stands on y=0 and faces -Z. hostile_kit.gd names the models and hostiles.gd knows
# where each gun sits and where its shots leave, so those points must stay.
const Trim=preload("res://walls/trim.gd")
const Stores=preload("res://stores.gd")
const RED="96412d"
const DARK="2c2a28"
const BLACK="171918"
const STEEL="565a58"
const OLIVE="5a5940"
const CONCRETE="a19d90"
const TIMBER="7a6040"
const CREAM="d8cfba"
const LAMP="ff4a22"
const YELLOW="c69a3d"
const BAGS=["857550","75673f","8f7f58","6c6142"]

# ---- Small things ----

static func sack(t:Trim,p:Vector3,turn:float,tone:String,size=Vector3(.33,.115,.20)):
 var b=Basis(Vector3.UP,turn)
 var rows=[]
 for s in [[-1.,.72],[-.55,1.],[.45,1.],[1.,.66]]:
  var row=PackedVector3Array()
  for i in 11:
   var a=TAU*(i%10)/10.
   var c=cos(a)
   var d=sin(a)
   row.append(p+b*Vector3(signf(c)*pow(absf(c),.7)*size.x*s[1],size.y*s[0],signf(d)*pow(absf(d),.7)*size.z*s[1]))
  rows.append(row)
 var top=PackedVector3Array()
 var low=PackedVector3Array()
 for i in 11:
  top.append(p+Vector3.UP*size.y*1.06)
  low.append(p-Vector3.UP*size.y)
 rows.push_front(low)
 rows.append(top)
 t.cloth(tone).skin(rows)

# A round wall of sandbags, open toward +Z by `gap` bags.
static func wall_of_bags(t:Trim,radius:float,count:int,gap:int,layers:int,foot=0.):
 for k in layers:
  for i in count-(gap if k<layers-1 else gap+1):
   var a=TAU*(i+gap*.5+.5+(k%2)*.5)/count
   var r=radius-k*.035
   sack(t,Vector3(sin(a)*r,foot+.10+k*.195,cos(a)*r),a+sin(i*7.+k)*.07,BAGS[(i*3+k*5+i/4)%4],Vector3(PI*radius/count*1.09,.112,.19))

static func row_of_bags(t:Trim,from:Vector3,to:Vector3,layers:int):
 var along=to-from
 var n=maxi(1,roundi(along.length()/.60))
 var turn=atan2(-along.z,along.x)
 for k in layers:
  for i in n-k%2: sack(t,from.lerp(to,(i+.5+(k%2)*.5)/n)+Vector3.UP*(.10+k*.195),turn+sin(i*5.+k)*.06,BAGS[(i*3+k*2)%4])

static func lamp(t:Trim,p:Vector3,r=.075):
 t.tint(DARK).tube(p-Vector3.UP*r*.7,r*1.25,r*1.15,r*.9,Vector3.ZERO,10)
 t.tint(LAMP,true).ball(p+Vector3.UP*r*.1,Vector3(r,r*1.15,r),Vector3.ZERO,8,0.)

static func ammo(t:Trim,p:Vector3,turn:float,tone=OLIVE):
 Stores.at(t,p,turn,func():
  t.tint(tone).box(Vector3(0.,.13,0.),Vector3(.52,.26,.28),Vector3.ZERO,Vector2.ONE,.02)
  t.tint(DARK).box(Vector3(0.,.20,0.),Vector3(.535,.025,.295),Vector3.ZERO,Vector2.ONE,.004).box(Vector3(0.,.16,.15),Vector3(.10,.07,.02),Vector3.ZERO,Vector2.ONE,.005)
  t.tint(YELLOW).box(Vector3(-.14,.09,.142),Vector3(.12,.05,.006),Vector3.ZERO,Vector2.ONE,0.))

static func stripes(t:Trim,a:Vector3,b:Vector3,deep:float,count:int):
 for i in count:
  var p=a.lerp(b,(i+.5)/count)
  t.cloth(YELLOW if i%2 else BLACK).box(p,(b-a).abs()/count+Vector3(0.,.006,0.)+(Vector3(0.,0.,deep) if absf(b.x-a.x)>absf(b.z-a.z) else Vector3(deep,0.,0.)),Vector3.ZERO,Vector2.ONE,0.)

# Bolts in a ring, seen from above.
static func bolts(t:Trim,y:float,r:float,count:int,size=.03):
 t.tint(DARK)
 for i in count: t.tube(Vector3(cos(TAU*i/count)*r,y,sin(TAU*i/count)*r),size,size*.8,size,Vector3.ZERO,6)

# ---- Guns and launchers ----

static func flak(t:Trim):
 t.clad("8f8a7c",Trim.CONCRETE).tube(Vector3(0.,-.42,0.),1.18,1.12,1.30,Vector3.ZERO,20)
 wall_of_bags(t,1.38,14,3,3)
 t.tint(STEEL).tube(Vector3(0.,.30,0.),.52,.46,.14,Vector3.ZERO,16).tube(Vector3(0.,.48,0.),.34,.26,.34,Vector3.ZERO,14)
 bolts(t,.385,.44,8)
 ammo(t,Vector3(.74,.23,.52),.7)
 ammo(t,Vector3(.78,.49,.50),.55)
 ammo(t,Vector3(-.80,.23,.44),-.6,"6b5a3a")
 # Spent cases.
 t.tint("b08a3c")
 for i in 7: t.tube(Vector3(sin(i*2.4)*.62,.25,.30+cos(i*1.9)*.42),.028,.024,.15,Vector3(PI*.5,i*1.3,0.),6)
 t.solid_box(Vector3(-1.5,-.5,-1.5),Vector3(1.5,.60,.9))

static func flak_gun(t:Trim):
 # Cradle with trunnions, two barrels with cooling jackets and cone muzzles.
 t.tint(RED).tube(Vector3(0.,-.06,0.),.40,.36,.14,Vector3.ZERO,16)
 for s in [-1.,1.]:
  t.solid([Vector3(s*.40,.0,-.36),Vector3(s*.47,.0,-.36),Vector3(s*.47,.0,.36),Vector3(s*.40,.0,.36),Vector3(s*.40,.56,-.14),Vector3(s*.47,.56,-.14),Vector3(s*.47,.50,.20),Vector3(s*.40,.50,.20)],
   [[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]],.015)
  t.tint(DARK).tube(Vector3(s*.50,.34,.02),.11,.11,.07,Vector3(0.,0.,PI*.5),12).tint(RED)
 t.box(Vector3(0.,.30,.06),Vector3(.66,.34,.82),Vector3.ZERO,Vector2(.86,.90),.03)
 t.tint("7a3324").box(Vector3(0.,.50,.02),Vector3(.40,.10,.56),Vector3.ZERO,Vector2(.8,.9),.02)
 for s in [-.22,.22]:
  t.tint(DARK).tube(Vector3(s,.34,-.98),.046,.038,1.42,Vector3(-PI*.5,0.,0.),10)
  t.tint("3a3d3c").tube(Vector3(s,.34,-.62),.080,.072,.66,Vector3(-PI*.5,0.,0.),12)
  for k in 5: t.tint(DARK).tube(Vector3(s,.34,-.40-k*.11),.086,.086,.022,Vector3(-PI*.5,0.,0.),12)
  t.tint(DARK).tube(Vector3(s,.34,-1.80),.050,.088,.22,Vector3(-PI*.5,0.,0.),12)
  # Curved magazine above each breech.
  t.tint(OLIVE).limb([Vector3(s*1.05,.46,.10),Vector3(s*1.15,.66,.13),Vector3(s*1.4,.84,.20)],[Vector2(.055,.13),Vector2(.055,.13),Vector2(.05,.12)],8)
 # Gunner's seat, hand wheels, ring sight and two leaves of shield.
 t.tint(DARK).box(Vector3(0.,.10,.66),Vector3(.34,.06,.30),Vector3.ZERO,Vector2.ONE,.02).box(Vector3(0.,.28,.82),Vector3(.34,.34,.05),Vector3(.18,0.,0.),Vector2.ONE,.02)
 t.rod([Vector3(0.,-.04,.34),Vector3(0.,.06,.62)],.035,6)
 for s in [-1.,1.]: t.tube(Vector3(s*.34,.30,.52),.09,.09,.02,Vector3(PI*.5,0.,0.),12)
 t.rod([Vector3(0.,.55,-.10),Vector3(0.,.72,-.24)],.014,5)
 t.tint(STEEL).tube(Vector3(0.,.78,-.26),.085,.085,.012,Vector3(PI*.5,0.,0.),14)
 t.tint(RED)
 for s in [-1.,1.]: t.box(Vector3(s*.50,.36,-.44),Vector3(.44,.66,.035),Vector3(-.16,s*-.32,0.),Vector2(.82,1.),.010)
 lamp(t,Vector3(0.,.62,.24),.06)

static func sam(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-1.45,-1.0,-1.45),Vector3(1.45,.25,1.45),.05)
 for s in [-1.,1.]:
  stripes(t,Vector3(s*1.34,.252,-1.3),Vector3(s*1.34,.252,1.3),.12,13)
  stripes(t,Vector3(-1.28,.252,s*1.34),Vector3(1.28,.252,s*1.34),.12,13)
 # Turning ring, control cabinet and its cable, a jack at each corner.
 t.tint(STEEL).tube(Vector3(0.,.31,0.),.66,.60,.12,Vector3.ZERO,20).tube(Vector3(0.,.52,0.),.44,.34,.34,Vector3.ZERO,16)
 bolts(t,.38,.57,10)
 t.clad("5d5c44",Trim.SHUTTER).slab(Vector3(-1.30,.25,.72),Vector3(-.74,1.02,1.28))
 t.tint(OLIVE).slab(Vector3(-1.34,1.02,.68),Vector3(-.70,1.08,1.32),.02).slab(Vector3(-1.27,.32,.69),Vector3(-.77,.96,.73))
 t.tint(DARK).box(Vector3(-.84,.66,.68),Vector3(.04,.16,.03)).box(Vector3(-1.10,.80,.683),Vector3(.20,.10,.012))
 t.tint("7be08a",true).box(Vector3(-1.10,.80,.676),Vector3(.16,.07,.006),Vector3.ZERO,Vector2.ONE,0.)
 lamp(t,Vector3(-1.02,1.14,1.0),.08)
 t.cloth(BLACK).rod([Vector3(-.95,.30,.70),Vector3(-.72,.275,.42),Vector3(-.50,.275,.40),Vector3(-.42,.34,.20)],.035,6).rod([Vector3(-1.1,.30,.70),Vector3(-.95,.275,.30),Vector3(-.60,.275,.16)],.028,6)
 for x in [-1.,1.]:
  for z in [-1.,1.]: t.tint(STEEL).tube(Vector3(x*1.08,.28,z*-1.08),.16,.14,.05,Vector3.ZERO,10)
 ammo(t,Vector3(1.05,.25,.95),.3)
 # A spare round on its trolley.
 t.tint(DARK)
 for z in [.35,.95]: t.box(Vector3(.58,.33,z+.15),Vector3(.34,.10,.07))
 t.tint(CREAM).tube(Vector3(.58,.47,.72),.10,.10,1.05,Vector3(PI*.5,0.,0.),12).tube(Vector3(.58,.47,.12),.02,.10,.20,Vector3(PI*.5,0.,0.),12)
 t.solid_box(Vector3(-1.45,-1.,-1.45),Vector3(1.45,.25,1.45)).solid_box(Vector3(-1.3,.2,.7),Vector3(-.72,1.1,1.3)).solid_box(Vector3(-.45,.2,-.45),Vector3(.45,.7,.45))

# Four canisters on a cradle, raised by .30 radians.
static func sam_gun(t:Trim):
 t.tint(OLIVE).box(Vector3(0.,.06,.06),Vector3(.72,.14,.86),Vector3.ZERO,Vector2(.94,.94),.02)
 for s in [-1.,1.]:
  t.solid([Vector3(s*.20,.10,-.20),Vector3(s*.27,.10,-.20),Vector3(s*.27,.10,.46),Vector3(s*.20,.10,.46),Vector3(s*.20,.66,.04),Vector3(s*.27,.66,.04),Vector3(s*.27,.66,.34),Vector3(s*.20,.66,.34)],
   [[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]],.015)
  t.tint(STEEL).rod([Vector3(s*.14,.14,-.18),Vector3(s*.14,.40,-.42)],.045,8).tint(OLIVE)
 var before=t.frame
 t.frame=before*Transform3D(Basis(Vector3.RIGHT,.30),Vector3(0.,.46,.06))
 for x in [-.44,.44]:
  for y in [-.20,.20]:
   t.tint("62614a").box(Vector3(x,y,-.06),Vector3(.38,.37,1.70),Vector3.ZERO,Vector2.ONE,.03)
   t.tint("4d4c38")
   for z in [-.84,-.42,.08,.58]: t.box(Vector3(x,y,z),Vector3(.405,.395,.06),Vector3.ZERO,Vector2.ONE,.012)
   t.tint(BLACK).tube(Vector3(x,y,-.915),.155,.155,.02,Vector3(PI*.5,0.,0.),16).tube(Vector3(x,y,.795),.13,.13,.02,Vector3(PI*.5,0.,0.),12)
   t.tint("efe6d3").tube(Vector3(x,y,-1.00),.105,.03,.20,Vector3(-PI*.5,0.,0.),12)
   t.tint(RED).tube(Vector3(x,y,-.90),.112,.112,.03,Vector3(-PI*.5,0.,0.),12)
   t.tint(YELLOW).box(Vector3(x+signf(x)*.192,y,-.20),Vector3(.006,.10,.34),Vector3.ZERO,Vector2.ONE,0.)
 t.tint(STEEL).box(Vector3(0.,0.,-.30),Vector3(.50,.10,.10)).box(Vector3(0.,0.,.40),Vector3(.50,.10,.10))
 # Seeker between the canisters.
 t.tint(RED).box(Vector3(0.,.36,-.10),Vector3(.34,.26,.44),Vector3.ZERO,Vector2.ONE,.03)
 t.tint("18323d").tube(Vector3(0.,.37,-.335),.085,.085,.03,Vector3(PI*.5,0.,0.),14)
 t.frame=before

# Concrete gun house. The slit faces negative Z, so its back is blind.
static func bunker(t:Trim):
 var low=[Vector2(-1.72,1.62),Vector2(1.72,1.62),Vector2(1.72,-.62),Vector2(1.06,-1.48),Vector2(-1.06,-1.48),Vector2(-1.72,-.62)]
 var ring=func(y:float,k:float) -> Array: return low.map(func(p): return Vector3(p.x*k,y,p.y*k))
 var band=func(y0:float,k0:float,y1:float,k1:float,front=true):
  var a=ring.call(y0,k0)
  var b=ring.call(y1,k1)
  for i in 6:
   if i==3 and not front: continue
   var j=(i+1)%6
   var out:Vector3=(a[i]+a[j])*.5
   t.face([a[i],a[j],b[j],b[i]],Vector3(out.x,.2,out.z))
 t.clad(CONCRETE,Trim.CONCRETE)
 band.call(-1.6,1.03,.70,.985)
 band.call(.70,.985,1.02,.97,false)
 band.call(1.02,.97,1.20,.965)
 # The slit narrows toward the gun.
 for s in [-1.,1.]: t.slab(Vector3(s*.94,.70,-1.44),Vector3(s*1.04,1.02,-1.05))
 t.tint("0f1010").slab(Vector3(-.95,.70,-1.08),Vector3(.95,1.02,-1.04))
 t.clad("8b877b",Trim.CONCRETE).slab(Vector3(-.95,.66,-1.44),Vector3(.95,.70,-1.04)).slab(Vector3(-.95,1.02,-1.44),Vector3(.95,1.06,-1.04))
 # Roof with a lip over the slit.
 t.clad("94907f",Trim.CONCRETE)
 band.call(1.18,1.08,1.42,1.06)
 band.call(1.42,1.06,1.50,.98)
 t.face(ring.call(1.50,.98),Vector3.UP)
 t.face(ring.call(1.18,1.08),Vector3.DOWN)
 # Hatch, vents, periscope and the painted square pilots aim for.
 t.cloth(RED).slab(Vector3(-.55,1.50,-.30),Vector3(.55,1.506,.80))
 t.tint(STEEL).tube(Vector3(0.,1.54,.25),.36,.34,.09,Vector3.ZERO,18).tint(DARK).tube(Vector3(0.,1.60,.25),.25,.23,.05,Vector3.ZERO,16).rod([Vector3(-.10,1.63,.25),Vector3(0.,1.67,.25),Vector3(.10,1.63,.25)],.016,5)
 for s in [-1.,1.]: t.tint(STEEL).tube(Vector3(s*1.1,1.62,.95),.09,.09,.26,Vector3.ZERO,10).tube(Vector3(s*1.1,1.77,.95),.15,.06,.08,Vector3.ZERO,10)
 t.tint(DARK).box(Vector3(.72,1.62,-.70),Vector3(.14,.26,.16),Vector3.ZERO,Vector2.ONE,.02).tint("18323d").box(Vector3(.72,1.67,-.785),Vector3(.10,.08,.01),Vector3.ZERO,Vector2.ONE,0.)
 lamp(t,Vector3(0.,1.56,-.95),.10)
 # Twin guns in a mantlet.
 t.tint("3a3d3c").tube(Vector3(0.,.88,-1.22),.24,.24,1.10,Vector3(0.,0.,PI*.5),14)
 for s in [-.32,.32]:
  t.tint(DARK).tube(Vector3(s,.88,-1.66),.060,.046,.94,Vector3(-PI*.5,0.,0.),10).tube(Vector3(s,.88,-2.09),.07,.085,.16,Vector3(-PI*.5,0.,0.),10)
  t.tint("3a3d3c").tube(Vector3(s,.88,-1.44),.095,.085,.34,Vector3(-PI*.5,0.,0.),12)
 # Steel door at the back, wing walls of sandbags, steps and a lamp.
 t.door(Vector3(0.,.0,1.60),Vector3.BACK,.86,1.10,RED,Trim.RUST,"3b3d3a")
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-.72,-.6,1.62),Vector3(-.54,1.06,2.02)).slab(Vector3(.54,-.6,1.62),Vector3(.72,1.06,2.02))
 for s in [-1.,1.]: row_of_bags(t,Vector3(s*1.22,0.,-1.66),Vector3(s*2.06,0.,-.52),3)
 ammo(t,Vector3(1.2,.0,1.86),.1)
 t.solid_box(Vector3(-1.75,-1.,-1.5),Vector3(1.75,1.5,1.65)).solid_box(Vector3(-2.1,0.,-1.7),Vector3(2.1,.55,-.5))

static func radar(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-1.35,-1.,-1.35),Vector3(1.35,.28,1.35),.05)
 # Equipment cabin: ribbed walls, doors, a cooler and a cable tray.
 t.clad("6b6a50",Trim.SHUTTER).slab(Vector3(-.78,.36,-.34),Vector3(.78,1.16,1.02))
 t.tint(OLIVE)
 for x in [-.78,.78]:
  for z in [-.34,1.02]: t.slab(Vector3(x-.05,.28,z-.05),Vector3(x+.05,1.2,z+.05))
 t.slab(Vector3(-.84,1.16,-.40),Vector3(.84,1.25,1.08),.02)
 t.tint("4d4c38")
 for s in [-1.,1.]: t.slab(Vector3(s*.37-.33,.42,1.02),Vector3(s*.37+.33,1.10,1.05)).tint(DARK).slab(Vector3(s*.10-.02,.66,1.05),Vector3(s*.10+.02,.86,1.09)).tint("4d4c38")
 t.tint(STEEL).slab(Vector3(.78,.56,-.14),Vector3(1.04,1.02,.34),.03).tint(DARK).tube(Vector3(1.05,.79,.10),.17,.17,.02,Vector3(0.,0.,PI*.5),14)
 t.cloth(BLACK).rod([Vector3(-.78,.60,.20),Vector3(-.98,.52,.20),Vector3(-1.02,.31,.05),Vector3(-1.02,.31,-.90)],.04,6)
 t.clad("8a5a2e",Trim.RUST).slab(Vector3(-1.26,.28,-1.24),Vector3(-.60,.72,-.78)).tint(DARK).tube(Vector3(-.74,.86,-1.0),.035,.035,.30,Vector3.ZERO,8)
 for s in [-1.,1.]: lamp(t,Vector3(s*1.2,.36,1.2),.08)
 lamp(t,Vector3(1.12,.36,-1.16),.08)
 t.tint(YELLOW).railing(Vector3(-1.28,.28,1.28),Vector3(-.5,.28,1.28),.7,.5).railing(Vector3(.5,.28,1.28),Vector3(1.28,.28,1.28),.7,.5)
 t.solid_box(Vector3(-1.35,-1.,-1.35),Vector3(1.35,.28,1.35)).solid_box(Vector3(-.8,.2,-.4),Vector3(1.04,1.25,1.05))

# A bowl of mesh that turns on the cabin, with its horn held out in front.
static func radar_gun(t:Trim):
 t.tint(STEEL).tube(Vector3(0.,.06,0.),.30,.28,.12,Vector3.ZERO,16).tube(Vector3(0.,.38,0.),.15,.11,.62,Vector3.ZERO,12)
 t.box(Vector3(0.,.72,.02),Vector3(.44,.20,.34),Vector3.ZERO,Vector2(.9,.9),.02)
 var at=func(i:int,j:int) -> Vector3:
  var u=(i/8.-.5)*2.
  var v=(j/4.-.5)*2.
  return Vector3(u*1.42,1.18+v*.66*(1.-.22*u*u),-.44+.0+.40-.62*(u*u)-.16*v*v)
 # Ribs behind, slats before.
 t.tint(RED)
 for i in 9: t.rod(range(5).map(func(j): return at.call(i,j)+Vector3(0.,0.,.05)),.022,5)
 for j in [0,2,4]: t.rod(range(9).map(func(i): return at.call(i,j)+Vector3(0.,0.,.06)),.028,5)
 t.tint(CREAM)
 for k in 11:
  var v=(k/10.)*4.
  for i in 8:
   var a=at.call(i,int(v)).lerp(at.call(i,mini(4,int(v)+1)),v-int(v))
   var b=at.call(i+1,int(v)).lerp(at.call(i+1,mini(4,int(v)+1)),v-int(v))
   t.beam(a,b,.018,.085)
 t.tint(STEEL)
 for s in [-1.,1.]: t.beam(Vector3(s*.16,.78,.06),Vector3(s*.72,1.20,-.22),.05).beam(Vector3(s*.10,.72,.0),Vector3(s*.06,.98,-1.30),.045)
 t.tint(DARK).box(Vector3(0.,1.02,-1.36),Vector3(.34,.20,.20),Vector3.ZERO,Vector2.ONE,.02).tube(Vector3(0.,1.02,-1.20),.08,.13,.16,Vector3(PI*.5,0.,0.),10)
 t.box(Vector3(0.,.86,.46),Vector3(.50,.26,.30),Vector3.ZERO,Vector2.ONE,.03)
 lamp(t,Vector3(0.,1.18,-1.36),.07)

# ---- Huts, towers and stores ----

static func checkpoint(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-2.0,-1.,-.78),Vector3(-.60,.10,.80))
 # Hut: boards below, glass above, an iron roof.
 t.clad(TIMBER,Trim.PLANKS).slab(Vector3(-1.88,.10,-.62),Vector3(-.72,.86,.62)).slab(Vector3(-1.88,1.32,-.62),Vector3(-.72,1.62,.62))
 t.tint("4f4430")
 for x in [-1.88,-.72]:
  for z in [-.62,.62]: t.slab(Vector3(x-.05,.10,z-.05),Vector3(x+.05,1.64,z+.05))
 t.tint("18323d").slab(Vector3(-1.84,.86,-.58),Vector3(-.76,1.32,.58))
 t.tint("4f4430").slab(Vector3(-1.92,.82,-.70),Vector3(-.68,.88,-.58))
 for p in [Vector3(-1.30,1.09,-.60),Vector3(-.74,1.09,0.),Vector3(-1.86,1.09,0.)]: t.slab(p-Vector3(.025,.24,.025),p+Vector3(.025,.24,.025))
 t.door(Vector3(-1.30,.10,.62),Vector3.BACK,.62,1.46,"5d3a28",Trim.PLANKS,"4f4430")
 t.clad(RED,Trim.IRON).plate([Vector3(-2.08,1.60,.88),Vector3(-.50,1.60,.88),Vector3(-.50,1.84,-.92),Vector3(-2.08,1.84,-.92)],.05,Vector3(0.,.99,.13).normalized())
 t.tint("4f4430").beam(Vector3(-2.02,1.56,.84),Vector3(-2.02,1.79,-.88),.06).beam(Vector3(-.56,1.56,.84),Vector3(-.56,1.79,-.88),.06)
 t.tint(DARK).tube(Vector3(-1.72,1.98,.32),.05,.05,.40,Vector3.ZERO,8).rod([Vector3(-.80,1.80,.50),Vector3(-.80,2.9,.50)],.014,5)
 t.tint(STEEL).box(Vector3(-1.30,1.90,-.46),Vector3(.10,.14,.10)).tube(Vector3(-1.30,2.0,-.56),.13,.15,.18,Vector3(-PI*.5-.2,0.,0.),12)
 t.tint(LAMP,true).tube(Vector3(-1.30,1.98,-.66),.13,.13,.02,Vector3(-PI*.5-.2,0.,0.),12)
 # The barrier, with its weight and a rest for the far end.
 t.tint(DARK).slab(Vector3(-.50,-.4,-1.0),Vector3(-.28,.96,-.80),.015).box(Vector3(-.60,.92,-.9),Vector3(.24,.30,.20),Vector3.ZERO,Vector2.ONE,.02)
 for i in 9: t.tint("e8dfca" if i%2 else "b5362a").tube(Vector3(-.20+(i+.5)*.25,.92,-.9),.05,.05,.25,Vector3(0.,0.,PI*.5),8)
 t.tint(DARK).slab(Vector3(1.96,-.4,-.95),Vector3(2.04,.86,-.85)).box(Vector3(2.0,.90,-.9),Vector3(.06,.08,.20))
 t.tint("b5362a").tube(Vector3(.90,.72,-.92),.19,.19,.02,Vector3(PI*.5,0.,0.),8).tint("e8dfca").box(Vector3(.90,.72,-.935),Vector3(.26,.06,.008),Vector3.ZERO,Vector2.ONE,0.)
 row_of_bags(t,Vector3(-.30,0.,.42),Vector3(2.0,0.,.42),4)
 Stores.at(t,Vector3(1.62,0.,1.0),0.,func(): Stores.drum(t,"7d4030"))
 ammo(t,Vector3(.5,0.,.86),.2)
 t.solid_box(Vector3(-1.95,-1.,-.7),Vector3(-.66,1.75,.7)).solid_box(Vector3(-.3,0.,.2),Vector3(2.,.78,.64)).solid_box(Vector3(-.6,.4,-1.),Vector3(2.,.98,-.8))

static func tower(t:Trim):
 t.clad(TIMBER,Trim.PLANKS)
 for x in [-1.,1.]:
  for z in [-1.,1.]:
   t.hold(.6,func(): t.beam(Vector3(x*1.10,-.5,z*1.10),Vector3(x*.88,5.16,z*.88),.15))
  # Crossed braces, three to a side.
  for k in 2:
   var y0=.25+k*1.68
   var y1=y0+1.60
   var w0=lerpf(1.09,.94,k*.5)
   var w1=lerpf(1.09,.94,(k+1.)*.5)
   t.beam(Vector3(x*w0,y0,-w0),Vector3(x*w1,y1,w1),.05,.11).beam(Vector3(x*w0,y0,w0),Vector3(x*w1,y1,-w1),.05,.11)
   t.beam(Vector3(-w0,y0,x*w0),Vector3(w1,y1,x*w1),.11,.05).beam(Vector3(w0,y0,x*w0),Vector3(-w1,y1,x*w1),.11,.05)
  t.beam(Vector3(x*1.02,1.90,-1.02),Vector3(x*1.02,1.90,1.02),.09).beam(Vector3(-1.02,1.90,x*1.02),Vector3(1.02,1.90,x*1.02),.09)
  t.beam(Vector3(x*.93,3.60,-1.18),Vector3(x*.93,3.60,1.18),.11,.15)
 for i in 9: t.clad(["86683f","7a5c38","917147"][i%3],Trim.PLANKS,true).slab(Vector3(-1.16,3.70,-1.16+i*.2583),Vector3(1.16,3.80,-1.16+i*.2583+.24))
 # Boarded rail with a gap for the ladder, and bags on the side that is watched.
 t.clad("7a5c38",Trim.PLANKS)
 for y in [3.98,4.20]:
  for s in [-1.,1.]: t.slab(Vector3(s*1.08-.025,y-.09,-1.12),Vector3(s*1.08+.025,y+.09,1.12))
  t.slab(Vector3(-1.10,y-.09,-1.105),Vector3(1.10,y+.09,-1.055)).slab(Vector3(-1.10,y-.09,1.055),Vector3(.25,y+.09,1.105))
 row_of_bags(t,Vector3(-1.0,4.28,-1.02),Vector3(1.0,4.28,-1.02),1)
 t.clad("8f3f2b",Trim.IRON)
 t.hip(2.30,2.30,5.14,.58,.22,.05)
 t.clad(TIMBER,Trim.PLANKS)
 for s in [-1.,1.]: t.beam(Vector3(-1.05,5.10,s*.88),Vector3(1.05,5.10,s*.88),.09).beam(Vector3(s*.88,5.10,-1.05),Vector3(s*.88,5.10,1.05),.09)
 # Ladder, searchlight, field telephone.
 t.beam(Vector3(.42,-.2,1.62),Vector3(.42,4.5,1.12),.05).beam(Vector3(.86,-.2,1.62),Vector3(.86,4.5,1.12),.05)
 for i in 13: t.beam(Vector3(.42,.20+i*.30,1.578-i*.0319),Vector3(.86,.20+i*.30,1.578-i*.0319),.035)
 t.tint(DARK).rod([Vector3(-.80,4.28,-.96),Vector3(-.80,4.52,-.96)],.03,6).tube(Vector3(-.80,4.64,-1.0),.14,.17,.22,Vector3(-PI*.5-.25,0.,0.),14)
 t.tint("ffe3ac",true).tube(Vector3(-.80,4.61,-1.12),.15,.15,.02,Vector3(-PI*.5-.25,0.,0.),14)
 lamp(t,Vector3(0.,5.80,0.),.10)
 t.tint(OLIVE).box(Vector3(.84,3.98,.60),Vector3(.26,.34,.34),Vector3.ZERO,Vector2.ONE,.02)
 t.solid_box(Vector3(-1.1,3.6,-1.12),Vector3(1.1,4.3,1.12)).solid_box(Vector3(-1.2,5.1,-1.2),Vector3(1.2,5.7,1.2))
 for x in [-1.,1.]:
  for z in [-1.,1.]: t.solid_box(Vector3(x*1.-.12,-.3,z*1.-.12),Vector3(x*1.+.12,3.7,z*1.+.12))

static func mast(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-1.15,-1.,-1.15),Vector3(1.15,.34,1.15),.04)
 t.tint(RED).lattice(Vector3(0.,.3,0.),Vector3(0.,2.6,0.),.92,3,.07,.82)
 t.tint(CREAM).lattice(Vector3(0.,2.6,0.),Vector3(0.,4.8,0.),.754,3,.065,.78)
 t.tint(RED).lattice(Vector3(0.,4.8,0.),Vector3(0.,6.95,0.),.588,4,.06,.70)
 t.tint(DARK).tube(Vector3(0.,7.0,0.),.27,.27,.05,Vector3.ZERO,12).tube(Vector3(0.,7.45,0.),.04,.02,.95,Vector3.ZERO,6)
 lamp(t,Vector3(0.,7.98,0.),.12)
 # Dishes with their feed horns, and aerials on spars.
 for d in [[Vector3(0.,5.30,-.44),0.,.66],[Vector3(.46,4.20,0.),-PI*.5,.46],[Vector3(-.36,6.1,.20),2.4,.38]]:
  var before=t.frame
  t.frame=before*Transform3D(Basis(Vector3.UP,d[1]),d[0])
  var r:float=d[2]
  var bowl=[]
  for q in [[.0,.12],[.45,.06],[.8,-.06],[1.,-.20],[.97,-.22],[.78,-.02],[.4,.11],[.0,.17]]: bowl.append(Trim.ring(Vector3(0.,0.,q[1]*r),Vector3.RIGHT,Vector3.UP,Vector2.ONE*maxf(.002,r*q[0]),18))
  t.tint(CREAM).skin(bowl)
  t.tint(DARK).tube(Vector3(0.,0.,-r*.52),.045,.06,.10,Vector3(PI*.5,0.,0.),8)
  for a in 3: t.rod([Vector3(cos(a*2.09)*r*.82,sin(a*2.09)*r*.82,-.10*r),Vector3(0.,0.,-r*.50)],.010,4)
  t.tint(STEEL).tube(Vector3(0.,0.,r*.30),.09,.12,.20,Vector3(PI*.5,0.,0.),8)
  t.frame=before
 t.tint(STEEL)
 for s in [-1.,1.]: t.beam(Vector3(0.,6.5,0.),Vector3(s*.86,6.5,0.),.04).rod([Vector3(s*.86,6.0,0.),Vector3(s*.86,7.2,0.)],.022,6)
 # Generator hut, cable and ladder, and the stays.
 t.clad("6b6a50",Trim.SHUTTER).slab(Vector3(.34,.34,.34),Vector3(1.04,1.18,1.04)).tint(OLIVE).slab(Vector3(.30,1.18,.30),Vector3(1.08,1.25,1.08),.02)
 t.tint(DARK).tube(Vector3(.90,1.42,.90),.04,.04,.34,Vector3.ZERO,8).slab(Vector3(.46,.60,.30),Vector3(.70,.90,.335))
 t.cloth(BLACK).rod([Vector3(.34,.60,.5),Vector3(.12,.46,.3),Vector3(.10,1.2,.20),Vector3(.08,5.2,.14)],.028,6)
 t.tint(STEEL)
 for k in 20: t.beam(Vector3(-.14,.6+k*.31,.46-k*.0145),Vector3(.14,.6+k*.31,.46-k*.0145),.022)
 for x in [-1.,1.]:
  for z in [-1.,1.]: t.beam(Vector3(x*1.06,.34,z*1.06),Vector3(x*.20,5.6,z*.20),.014)
 t.solid_box(Vector3(-1.15,-1.,-1.15),Vector3(1.15,.34,1.15)).solid_box(Vector3(-.40,.3,-.40),Vector3(.40,7.,.40)).solid_box(Vector3(.3,.3,.3),Vector3(1.08,1.25,1.08))

static func depot(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-2.15,-1.,-1.5),Vector3(2.15,.22,1.5),.03)
 # A low wall keeps spills in.
 for s in [-1.,1.]: t.slab(Vector3(s*2.06-.07,.2,-1.44),Vector3(s*2.06+.07,.46,1.44),.015).slab(Vector3(-2.0,.2,s*1.40-.07),Vector3(2.0,.46,s*1.40+.07),.015)
 for x in [-1.06,1.06]:
  t.clad("a3452c",Trim.RUST).tube(Vector3(x,1.06,-.28),.86,.86,1.66,Vector3.ZERO,24)
  t.clad("b5523a",Trim.RUST).tube(Vector3(x,1.96,-.28),.87,.30,.18,Vector3.ZERO,24)
  t.tint("7c3422")
  for y in [.28,1.05,1.84]: t.tube(Vector3(x,y,-.28),.885,.885,.05,Vector3.ZERO,24)
  t.cloth("e6b244").tube(Vector3(x,1.42,-.28),.868,.868,.20,Vector3.ZERO,24)
  t.tint(DARK).tube(Vector3(x,2.10,-.28),.16,.14,.10,Vector3.ZERO,12).tube(Vector3(x+.34,2.06,-.28),.04,.04,.20,Vector3.ZERO,8)
  t.tint("e8dfca").box(Vector3(x,.94,-1.165),Vector3(.42,.42,.02),Vector3(0.,0.,PI*.25),Vector2.ONE,0.).tint("b5362a").box(Vector3(x,.94,-1.178),Vector3(.30,.30,.02),Vector3(0.,0.,PI*.25),Vector2.ONE,0.)
 # Ladder and a walkway between the tanks.
 t.tint(STEEL).beam(Vector3(-.18,.2,.66),Vector3(-.18,2.7,.66),.045).beam(Vector3(.18,.2,.66),Vector3(.18,2.7,.66),.045)
 for i in 8: t.beam(Vector3(-.18,.42+i*.25,.66),Vector3(.18,.42+i*.25,.66),.03)
 t.slab(Vector3(-.60,2.04,-.60),Vector3(.60,2.09,.62)).railing(Vector3(-.6,2.09,-.6),Vector3(.6,2.09,-.6),.7,.4)
 # Pipes, valves, the pump and its hose.
 for x in [-1.06,1.06]:
  t.tint("8a8f8a").rod([Vector3(x,.44,.50),Vector3(x,.44,.98),Vector3(x*.3,.44,.98)],.065,10)
  t.tint("b5362a").tube(Vector3(x,.66,.80),.12,.12,.025,Vector3.ZERO,12).tint(DARK).tube(Vector3(x,.55,.80),.03,.03,.18,Vector3.ZERO,6)
 t.clad("5d6a6c",Trim.SHUTTER).slab(Vector3(-.30,.22,.84),Vector3(.30,1.16,1.24)).tint(DARK).slab(Vector3(-.34,1.16,.80),Vector3(.34,1.22,1.28),.02)
 t.tint("e8dfca").box(Vector3(0.,.94,1.25),Vector3(.34,.22,.02),Vector3.ZERO,Vector2.ONE,0.)
 t.cloth(BLACK).rod([Vector3(.30,.90,1.04),Vector3(.50,.86,1.08),Vector3(.60,.34,1.10),Vector3(.94,.25,1.12),Vector3(1.16,.25,.92)],.035,8)
 lamp(t,Vector3(0.,1.30,1.04),.09)
 Stores.at(t,Vector3(1.72,.22,1.02),0.,func(): Stores.drum(t,"a3452c",.22,.60))
 Stores.at(t,Vector3(-1.70,.22,1.0),.5,func(): Stores.drum(t,"8a8f8a",.22,.60))
 t.solid_box(Vector3(-2.15,-1.,-1.5),Vector3(2.15,.45,1.5)).solid_box(Vector3(-1.9,.3,-1.1),Vector3(1.9,2.05,.55)).solid_box(Vector3(-.3,.2,.8),Vector3(.3,1.2,1.3))

# A power transformer: a tank of oil between its cooling fins, with the lines coming in on top.
static func transformer(t:Trim):
 t.clad("56605c",Trim.IRON)
 for s in [-1.,1.]: t.slab(Vector3(-1.9,0.,s*.75-.12),Vector3(1.9,.26,s*.75+.12),.02)
 t.clad("7d8a85",Trim.SHUTTER).slab(Vector3(-1.55,.26,-.95),Vector3(1.55,2.5,.95),.04)
 t.clad("8b9792",Trim.IRON).slab(Vector3(-1.68,2.5,-1.06),Vector3(1.68,2.66,1.06),.02)
 t.tint("66716d")
 for x in [-1.,0.,1.]: for s in [-1.,1.]: t.slab(Vector3(x-.05,.3,s*.95-.07),Vector3(x+.05,2.5,s*.95+.07))
 for side in [-1.,1.]:
  t.clad("707c78",Trim.IRON)
  for i in 8: t.slab(Vector3(side*1.62,.55,-.86+i*.235),Vector3(side*2.20,2.25,-.82+i*.235))
  t.tint("66716d").tube(Vector3(side*1.92,2.30,0.),.07,.07,1.8,Vector3(PI*.5,0.,0.),8).tube(Vector3(side*1.92,.50,0.),.07,.07,1.8,Vector3(PI*.5,0.,0.),8)
  t.tint(DARK).tube(Vector3(side*1.9,.95,1.0),.34,.34,.10,Vector3(PI*.5,0.,0.),14)
 # Three tall insulators and the tank that holds spare oil.
 for x in [-1.05,0.,1.05]:
  t.tint("6a3c2e")
  t.rod([Vector3(x,2.6,-.42),Vector3(x*1.26,4.2,-.65)],.075,8)
  for k in 7: t.tube(Vector3(x*(1.+k*.035),2.76+k*.20,-.42-k*.03),.20-.012*k,.12-.008*k,.13,Vector3(-.15,0.,-x*.13),12)
  t.tint("b9a878").tube(Vector3(x*1.27,4.22,-.66),.05,.05,.28,Vector3(-.15,0.,-x*.13),8)
  t.tint("6a3c2e")
  t.rod([Vector3(x*.8,2.6,.55),Vector3(x*.8,3.22,.55)],.05,8)
  for k in 4: t.tube(Vector3(x*.8,2.74+k*.13,.55),.11,.07,.09,Vector3.ZERO,10)
 t.clad("8b9792",Trim.IRON).tube(Vector3(0.,3.46,.42),.32,.32,2.3,Vector3(0.,0.,PI*.5),18)
 t.tint("66716d")
 for x in [-.8,.8]: t.beam(Vector3(x,2.6,.42),Vector3(x,3.2,.42),.09)
 t.rod([Vector3(.95,3.2,.42),Vector3(1.3,3.,.42),Vector3(1.3,2.6,.42)],.05,8)
 # Its cabinet, a warning sign and a lamp.
 t.clad("8a8f78",Trim.SHUTTER).slab(Vector3(-.5,.35,.95),Vector3(.3,1.75,1.28),.02)
 t.tint("e6b244").box(Vector3(.85,1.5,.965),Vector3(.56,.56,.02),Vector3(0.,0.,PI*.25),Vector2.ONE,0.).tint(DARK)
 t.box(Vector3(.90,1.58,.98),Vector3(.07,.24,.02),Vector3(0.,0.,-.5),Vector2.ONE,0.).box(Vector3(.80,1.42,.98),Vector3(.07,.24,.02),Vector3(0.,0.,-.5),Vector2.ONE,0.)
 lamp(t,Vector3(-.1,1.86,1.1),.08)
 t.solid_box(Vector3(-2.2,0.,-1.1),Vector3(2.2,2.7,1.3))

# Forward pad for a liberated farm or marsh site. The survey beacon stays lit
# in the middle as the approach light.
static func pad(t:Trim):
 t.clad("8f8b80",Trim.CONCRETE).tube(Vector3(0.,-.44,0.),3.05,2.96,1.1,Vector3.ZERO,32)
 t.clad("6f6d66",Trim.CONCRETE).tube(Vector3(0.,.09,0.),2.92,2.92,.08,Vector3.ZERO,32)
 for i in 28:
  if i%2: continue
  var a=TAU*(i+.5)/28.
  t.cloth("e7dfbf").box(Vector3(cos(a)*2.55,.132,sin(a)*2.55),Vector3(.13,.012,.50),Vector3(0.,-a,0.),Vector2.ONE,0.)
 for side in [-1.,1.]: t.box(Vector3(side*1.40,.132,0.),Vector3(.18,.012,1.50),Vector3.ZERO,Vector2.ONE,0.)
 for i in 6:
  var a=TAU*i/6.
  t.tint(DARK).tube(Vector3(cos(a)*2.78,.15,sin(a)*2.78),.11,.10,.06,Vector3.ZERO,10)
  t.tint("4ff0c0",true).ball(Vector3(cos(a)*2.78,.18,sin(a)*2.78),Vector3(.075,.07,.075),Vector3.ZERO,8,0.)
 t.solid_box(Vector3(-2.15,-.9,-2.15),Vector3(2.15,.13,2.15)).solid_box(Vector3(-2.95,-.9,-1.0),Vector3(2.95,.13,1.0)).solid_box(Vector3(-1.,-.9,-2.95),Vector3(1.,.13,2.95))

# A friendly landing point outside a frontier perimeter.
static func camp(t:Trim):
 pad(t)
 Stores.at(t,Vector3(-2.35,.13,1.55),.5,func(): Stores.case(t,Vector3(.86,.62,.66),"3f6b4b","d9d2bb"))
 Stores.at(t,Vector3(-2.78,.10,.70),.2,func(): Stores.case(t,Vector3(.66,.50,.56),"4b7656","d9d2bb"))
 Stores.at(t,Vector3(2.12,.12,1.72),0.,func(): Stores.drum(t,"2f6f7a",.25,.72))
 Stores.at(t,Vector3(2.64,.10,1.34),0.,func(): Stores.drum(t,"2f6f7a",.25,.72))
 sack(t,Vector3(-1.72,.24,2.20),.9,"8a7a57")
 sack(t,Vector3(-1.95,.24,2.32),.2,"9a8863")
 t.tint("c9ccc6").tube(Vector3(2.55,1.75,-1.35),.045,.03,3.5,Vector3.ZERO,8).tube(Vector3(2.55,.10,-1.35),.16,.12,.14,Vector3.ZERO,10)
 # The flag hangs in folds.
 var rows=[]
 for k in 2:
  var row=[]
  for i in 8: row.append(Vector3(2.58+i*.125,3.42-k*.56-.016*i,-1.35+sin(i*1.15+k*.5)*.055*minf(1.,i*.4)))
  rows.append(row)
 for i in 7:
  for k in 3:
   var a=rows[0][i].lerp(rows[1][i],k/3.)
   var b=rows[0][i+1].lerp(rows[1][i+1],k/3.)
   var c=rows[0][i+1].lerp(rows[1][i+1],(k+1)/3.)
   var d=rows[0][i].lerp(rows[1][i],(k+1)/3.)
   t.cloth("eef4ea" if k==1 else "37c6c0").face([a,b,c,d],Vector3.BACK)
   t.face([a,b,c,d],Vector3.FORWARD)
 t.tint(DARK).tube(Vector3(2.55,3.50,-1.35),.07,.06,.06,Vector3.ZERO,8).tint("4ff0c0",true).ball(Vector3(2.55,3.54,-1.35),Vector3(.07,.09,.07),Vector3.ZERO,8,0.)

# A round iron shed with an aircraft's nose in the door.
static func hangar(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-2.6,-1.,-2.9),Vector3(2.6,.21,2.7),.03)
 var r=2.25
 var n=16
 var arc=func(i:int,q:float,z:float) -> Vector3: return Vector3(-cos(PI*i/n)*q,.21+sin(PI*i/n)*q,z)
 for i in n:
  var middle=PI*(i+.5)/n
  var out=Vector3(-cos(middle),sin(middle),0.)
  t.clad(["a24a33","96412d","a85138"][(i*7)%3],Trim.IRON,true)
  t.face([arc.call(i,r,-2.05),arc.call(i+1,r,-2.05),arc.call(i+1,r,2.45),arc.call(i,r,2.45)],out)
  t.cloth("2a211c").face([arc.call(i,r-.05,-2.05),arc.call(i+1,r-.05,-2.05),arc.call(i+1,r-.05,2.45),arc.call(i,r-.05,2.45)],-out)
 t.tint("6f3022")
 for z in [-2.05,-1.15,-.25,.65,1.55,2.45]:
  for i in n: t.beam(arc.call(i,r+.02,z),arc.call(i+1,r+.02,z),.09,.07)
 # Back wall, and a front wall round a wide door.
 var back=[]
 for i in n+1: back.append(arc.call(i,r-.02,2.42))
 t.clad("7c3826",Trim.IRON).face(back,Vector3.BACK)
 for i in n:
  var a=arc.call(i,r-.02,-2.0)
  var b=arc.call(i+1,r-.02,-2.0)
  var c=Vector3(clampf(b.x,-1.62,1.62),clampf(b.y,.21,1.78),-2.0)
  var d=Vector3(clampf(a.x,-1.62,1.62),clampf(a.y,.21,1.78),-2.0)
  t.clad("8a3e2a",Trim.IRON)
  if a.distance_to(d)>.02 or b.distance_to(c)>.02: t.face([a,b,c,d] if d.distance_to(c)>.01 else [a,b,c],Vector3.FORWARD)
 # Doors slid to the sides, and the rail they hang from.
 t.tint(DARK).slab(Vector3(-2.5,1.80,-2.16),Vector3(2.5,1.90,-2.06))
 for s in [-1.,1.]: t.clad("75756a",Trim.SHUTTER).slab(Vector3(s*1.50-.48,.24,-2.13),Vector3(s*1.50+.48,1.80,-2.07))
 # Aircraft inside.
 t.tint("6d5a3f").tube(Vector3(0.,.98,-1.30),.50,.44,1.7,Vector3(-PI*.5,0.,0.),16).tint(DARK).tube(Vector3(0.,.98,-2.24),.43,.30,.20,Vector3(-PI*.5,0.,0.),16)
 t.tint(BLACK).tube(Vector3(0.,.98,-2.42),.10,.03,.20,Vector3(-PI*.5,0.,0.),10).box(Vector3(0.,.98,-2.38),Vector3(.10,1.34,.03),Vector3(0.,.2,.5))
 t.tint("6d5a3f").box(Vector3(0.,1.34,-.95),Vector3(3.7,.09,.90)).tint(STEEL).rod([Vector3(-.5,.25,-1.2),Vector3(0.,.8,-1.2),Vector3(.5,.25,-1.2)],.04,6)
 # The white cross pilots aim for.
 var plank=func(x0:float,x1:float,z0:float,z1:float):
  for i in 4:
   var a=lerpf(x0,x1,i/4.)
   var b=lerpf(x0,x1,(i+1)/4.)
   var y=func(x): return .21+sqrt((r+.05)*(r+.05)-x*x)
   t.cloth(CREAM).face([Vector3(a,y.call(a),z0),Vector3(b,y.call(b),z0),Vector3(b,y.call(b),z1),Vector3(a,y.call(a),z1)],Vector3.UP)
 plank.call(-.25,.25,-.65,1.05)
 plank.call(-.75,.75,-.60,-.20)
 # Vents along the ridge, a lamp over the door, drums and a workbench outside.
 for z in [-1.5,1.3,2.0]: t.tint(STEEL).tube(Vector3(0.,2.56,z),.14,.14,.20,Vector3.ZERO,10).tube(Vector3(0.,2.70,z),.22,.08,.10,Vector3.ZERO,10)
 t.tint(DARK).rod([Vector3(0.,2.1,-2.02),Vector3(0.,2.18,-2.26)],.025,5)
 lamp(t,Vector3(0.,2.16,-2.30),.12)
 Stores.at(t,Vector3(2.24,.21,-2.5),0.,func(): Stores.drum(t,"7d4030"))
 Stores.at(t,Vector3(1.72,.21,-2.62),.4,func(): Stores.drum(t,"5a5940"))
 t.clad(TIMBER,Trim.PLANKS).slab(Vector3(-2.5,.72,-2.72),Vector3(-1.66,.78,-2.34))
 for x in [-2.44,-1.72]:
  for z in [-2.66,-2.40]: t.slab(Vector3(x-.03,.21,z-.03),Vector3(x+.03,.72,z+.03))
 t.tint("b5362a").box(Vector3(-2.2,.86,-2.52),Vector3(.34,.16,.18),Vector3.ZERO,Vector2.ONE,.015)
 t.solid_box(Vector3(-2.6,-1.,-2.9),Vector3(2.6,.21,2.7)).solid_box(Vector3(-2.25,.2,-2.1),Vector3(2.25,1.35,2.5)).solid_box(Vector3(-1.7,1.3,-2.1),Vector3(1.7,2.45,2.5))
