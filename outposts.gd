extends RefCounted
# Shapes for the small walled bases of missions.gd. After a change, bake again: see foundry.gd.
# The open side of every shelter looks along +z.
const Trim=preload("res://walls/trim.gd")
const Mason=preload("res://walls/mason.gd")
const Foundry=preload("res://foundry.gd")
const Stores=preload("res://stores.gd")
const Forts=preload("res://forts.gd")
const SOURCES=["res://forge.gd","res://walls/trim.gd","res://stores.gd","res://forts.gd","res://outposts.gd"]
const KEYS=["fence","fence_b","fence_torn","gate","genbay","genset","command","plans","cage","cage_door","guardhouse","floodlight","floodlight_off","crates","bags","barrels","charge"]
const DARK="2c2a28"
const STEEL="6a6f6c"
const WOOD="6f5a3e"
const CONCRETE="97938a"
const SHEETS=["7c6b57","84503a","6b7065","8d7558","74604c"]
const CANVAS="6d6a4a"
const AMBER="ffd890"
static var stock={}

static func catalogue() -> Dictionary: return {"name":"outposts","keys":KEYS,"shape":shape,"sources":SOURCES}

static func shape(key:String) -> RefCounted:
 var t=Trim.new()
 load("res://outposts.gd").new().call(key,t)
 return t

static func mesh(key:String) -> ArrayMesh:
 if stock.is_empty(): stock=Foundry.supply("outposts",SOURCES,KEYS,shape)
 return stock[key]

static func piece(parent:Node3D,key:String,p:Vector3,yaw=0.) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh(key)
 node.material_override=Mason.coats()[1]
 node.visibility_range_end=340.
 parent.add_child(node)
 node.position=p
 node.rotation.y=yaw
 node.set_meta("piece",key)
 return node

# ---- The wall ----

# Old roofing iron on a frame, with wire along the top. The outside looks along +z.
func sheets(t:Trim,from:float,to:float,seed:int):
 var n=maxi(1,roundi((to-from)/.8))
 var wide=(to-from)/n
 for i in n:
  var x=from+(i+.5)*wide
  var k=i*7+seed*3
  var tall=2.18+.07*sin(k*2.3)
  t.clad(SHEETS[k%SHEETS.size()],Trim.RUST if k%5==1 else Trim.IRON).box(Vector3(x,(tall-1.2)*.5,.012*(i%2)),Vector3(wide+.05,tall+1.2,.035),Vector3(0.,0.,.008*sin(k*1.7)),Vector2.ONE,0.)
 t.clad(WOOD,Trim.PLANKS,true)
 for y in [.42,1.72]: t.beam(Vector3(from,y,-.07),Vector3(to,y,-.07),.07,.10)

func post(t:Trim,x:float):
 t.clad(WOOD,Trim.PLANKS).slab(Vector3(x-.07,-1.2,-.19),Vector3(x+.07,2.30,-.05))
 t.tint(STEEL).beam(Vector3(x,2.20,-.08),Vector3(x,2.62,.26),.035)

func wire(t:Trim,from:float,to:float):
 t.tint("8d8f88")
 for k in [.25,.62,1.]:
  var p=Vector3(0.,2.20,-.08).lerp(Vector3(0.,2.62,.26),k)
  t.beam(Vector3(from,p.y,p.z),Vector3(to,p.y,p.z),.011)
  var n=int((to-from)/.5)
  for i in n: t.beam(Vector3(from+(i+.5)*(to-from)/n,p.y-.045,p.z-.03),Vector3(from+(i+.5)*(to-from)/n+.03,p.y+.045,p.z+.03),.010)

func fence(t:Trim):
 sheets(t,-2.,2.,0)
 for x in [-1.98,0.]: post(t,x)
 wire(t,-2.,2.)
 t.solid_box(Vector3(-2.,-1.2,-.15),Vector3(2.,2.5,.06))

func fence_b(t:Trim):
 sheets(t,-2.,2.,4)
 for x in [-1.98,0.]: post(t,x)
 wire(t,-2.,2.)
 # A tyre against the inside and a patch on the outside.
 t.clad("5c4335",Trim.RUST).box(Vector3(.7,1.05,.045),Vector3(1.1,.8,.02),Vector3(0.,0.,.06),Vector2.ONE,0.)
 t.cloth("1b1c1c").tube(Vector3(-.9,.36,-.30),.36,.36,.2,Vector3(PI*.5-.22,0.,0.),16)
 t.solid_box(Vector3(-2.,-1.2,-.15),Vector3(2.,2.5,.06))

# One sheet has come away. A person fits through, a vehicle does not.
func fence_torn(t:Trim):
 sheets(t,-2.,-.72,2)
 sheets(t,.72,2.,5)
 for x in [-1.98,-.72,.72]: post(t,x)
 wire(t,-2.,2.)
 t.clad(SHEETS[1],Trim.RUST).plate([Vector3(.62,.05,-.12),Vector3(.68,1.95,-.16),Vector3(.36,1.9,-.86),Vector3(.30,.12,-.80)],.03,Vector3(-.92,0.,-.38).normalized())
 t.tint("c69a3d").box(Vector3(-.98,1.5,.05),Vector3(.30,.22,.02),Vector3(0.,0.,.14),Vector2.ONE,0.)
 t.solid_box(Vector3(-2.,-1.2,-.15),Vector3(-.68,2.5,.06)).solid_box(Vector3(.68,-1.2,-.15),Vector3(2.,2.5,.06))

# Wide enough for a truck. Both leaves stand open toward the yard.
func gate(t:Trim):
 for s in [-1.,1.]:
  t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(s*2.14-.20,-1.2,-.22),Vector3(s*2.14+.20,2.55,.22),.03)
  for k in 6: t.cloth("c69a3d" if k%2 else "171918").slab(Vector3(s*2.14-.207,.35+k*.15,-.227),Vector3(s*2.14+.207,.50+k*.15,.227))
  t.tint(DARK)
  var q=Vector3(s*1.90,0.,-.1)
  var e=Vector3(s*1.72,0.,-1.95)
  for y in [.18,1.08,1.98]: t.beam(q+Vector3.UP*y,e+Vector3.UP*y,.05)
  for k in 3: t.beam(q.lerp(e,k*.5)+Vector3.UP*.18,q.lerp(e,k*.5)+Vector3.UP*1.98,.05)
  t.beam(q+Vector3.UP*.18,e+Vector3.UP*1.98,.035)
  t.clad(SHEETS[2 if s>0. else 0],Trim.IRON).plate([q+Vector3(-s*.02,.22,0.),q+Vector3(-s*.02,1.04,0.),e+Vector3(-s*.02,1.04,0.),e+Vector3(-s*.02,.22,0.)],.02,Vector3(-s,0.,0.))
  Forts.lamp(t,Vector3(s*2.14,2.62,0.),.08)
  t.solid_box(Vector3(s*2.14-.22,-1.2,-.24),Vector3(s*2.14+.22,2.6,.24)).solid_box(Vector3(s*1.80-.14,0.,-1.95),Vector3(s*1.80+.14,2.,-.1))
 # The sign nobody reads.
 t.clad("d8cfba",Trim.PLANKS).box(Vector3(2.14,1.78,.245),Vector3(.70,.50,.03),Vector3(0.,0.,-.03),Vector2.ONE,0.)
 t.tint("a33a2a").box(Vector3(2.14,1.90,.265),Vector3(.56,.11,.01),Vector3(0.,0.,-.03),Vector2.ONE,0.).tint(DARK)
 for k in 2: t.box(Vector3(2.12,1.74-k*.10,.265),Vector3(.50-k*.14,.035,.01),Vector3(0.,0.,-.03),Vector2.ONE,0.)

# ---- What the jobs are about ----

# A concrete shelter that shrugs off rockets. The generator stands inside.
func genbay(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-2.2,-1.2,-1.6),Vector3(2.2,.14,1.75),.02)
 t.slab(Vector3(-2.2,.1,-1.6),Vector3(-1.82,2.42,1.45),.02).slab(Vector3(1.82,.1,-1.6),Vector3(2.2,2.42,1.45),.02).slab(Vector3(-2.2,.1,-1.6),Vector3(2.2,2.42,-1.22),.02)
 t.slab(Vector3(-2.42,2.40,-1.82),Vector3(2.42,2.86,1.70),.05)
 for i in 9: t.clad("8c887f" if i%2 else "a29e94",Trim.CONCRETE).slab(Vector3(-2.3+i*.5+.02,2.50,1.68),Vector3(-2.3+i*.5+.46,2.78,1.74))
 # Bags on the roof, a stripe over the way in and a caged lamp.
 for s in [-1.,1.]: Forts.row_of_bags(t,Vector3(s*1.9,2.86,-1.5),Vector3(s*1.9,2.86,1.3),2)
 Forts.row_of_bags(t,Vector3(-1.5,2.86,1.45),Vector3(1.5,2.86,1.45),2)
 t.tint("c69a3d").slab(Vector3(-1.82,2.30,1.30),Vector3(1.82,2.42,1.46))
 t.tint(DARK)
 for i in 7: t.beam(Vector3(-1.62+i*.52,2.31,1.468),Vector3(-1.46+i*.52,2.41,1.468),.06,.012)
 t.tube(Vector3(0.,2.30,-.2),.10,.14,.10,Vector3.ZERO,12).tint(AMBER,true).ball(Vector3(0.,2.20,-.2),Vector3(.09,.08,.09),Vector3.ZERO,10)
 # Cable out through the wall to a pole.
 t.cloth("171918").rod([Vector3(-1.5,.5,-1.1),Vector3(-1.6,1.6,-1.2),Vector3(-1.6,2.1,-1.7),Vector3(-2.0,3.5,-1.95)],.03,6)
 t.clad(WOOD,Trim.PLANKS).slab(Vector3(-2.08,-.8,-2.05),Vector3(-1.94,4.1,-1.91)).slab(Vector3(-2.5,3.72,-2.02),Vector3(-1.5,3.82,-1.94))
 t.tint("7f8b86")
 for x in [-2.4,-2.01,-1.62]: t.tube(Vector3(x,3.90,-1.98),.045,.03,.14,Vector3.ZERO,8)
 t.solid_box(Vector3(-2.2,-1.2,-1.6),Vector3(2.2,.14,1.75)).solid_box(Vector3(-2.2,.1,-1.6),Vector3(-1.82,2.42,1.45)).solid_box(Vector3(1.82,.1,-1.6),Vector3(2.2,2.42,1.45))
 t.solid_box(Vector3(-2.2,.1,-1.6),Vector3(2.2,2.42,-1.22)).solid_box(Vector3(-2.42,2.40,-1.82),Vector3(2.42,3.2,1.70))

func genset(t:Trim):
 t.tint(DARK).slab(Vector3(-1.25,0.,-.50),Vector3(1.25,.16,.50),.02)
 t.tint("b98a2e").slab(Vector3(-1.18,.16,-.46),Vector3(.52,1.18,.46),.05)
 t.tint("a47a28").slab(Vector3(-1.22,1.16,-.49),Vector3(.56,1.26,.49),.04)
 # Louvres, doors and hinges.
 t.tint("2f2a1c")
 for s in [-1.,1.]:
  for k in 9: t.box(Vector3(-.80,.42+k*.075,s*.465),Vector3(.56,.034,.02),Vector3(.5*s,0.,0.),Vector2.ONE,0.)
  t.slab(Vector3(-.12,.26,s*.46),Vector3(-.10,1.10,s*.472)).slab(Vector3(.06,.62,s*.46),Vector3(.11,.78,s*.50))
  t.tint("c8472e").box(Vector3(.20,.90,s*.468),Vector3(.20,.20,.012),Vector3(0.,0.,PI*.25),Vector2.ONE,0.).tint("2f2a1c")
 # Radiator at one end.
 t.tint(DARK).slab(Vector3(-1.24,.24,-.40),Vector3(-1.19,1.10,.40))
 t.tint("565a58")
 for k in 9: t.slab(Vector3(-1.262,.28+k*.088,-.36),Vector3(-1.238,.31+k*.088,.36))
 # Alternator and the switchboard with its dials.
 t.tint(DARK).slab(Vector3(.58,.14,-.22),Vector3(1.0,.34,.22)).tint(STEEL).tube(Vector3(.78,.56,0.),.30,.30,.56,Vector3(0.,0.,PI*.5),20)
 t.tint("4f5a56").slab(Vector3(.60,.80,-.34),Vector3(1.12,1.52,.34),.03)
 t.tint("dcd8c8")
 for z in [-.17,.17]: t.tube(Vector3(1.125,1.32,z),.085,.085,.02,Vector3(0.,0.,PI*.5),14)
 t.tint("22c47a",true).tube(Vector3(1.13,1.10,-.2),.035,.035,.02,Vector3(0.,0.,PI*.5),10)
 t.tint("c8472e").tube(Vector3(1.14,1.10,0.),.05,.05,.05,Vector3(0.,0.,PI*.5),12).tint(DARK).slab(Vector3(1.12,.92,.1),Vector3(1.14,1.18,.28))
 # Exhaust and a fuel can.
 t.clad("5c4335",Trim.RUST).rod([Vector3(-.5,1.24,0.),Vector3(-.5,1.50,0.),Vector3(-.5,1.62,.10),Vector3(-.5,1.64,.30)],.055,10)
 Stores.at(t,Vector3(1.1,0.,.78),.4,func(): t.tint("8f3b2c").box(Vector3(0.,.20,0.),Vector3(.32,.40,.15),Vector3.ZERO,Vector2.ONE,.03).tint(DARK).box(Vector3(0.,.43,0.),Vector3(.18,.05,.04)))
 t.solid_box(Vector3(-1.25,0.,-.50),Vector3(1.25,1.35,.50))

# An open tent with the map table, the field radio and a board of photographs.
func command(t:Trim):
 for x in [-2.5,0.,2.5]:
  for z in [-1.75,1.75]:
   if x==0. and z>0.: continue
   t.clad(WOOD,Trim.PLANKS).slab(Vector3(x-.05,-1.,z-.05),Vector3(x+.05,2.25 if z>0. else 2.05,z+.05))
 # The roof sags between its poles.
 t.cloth(CANVAS)
 for i in 6:
  for k in 5:
   var at=func(a:int,b:int): return Vector3(-2.75+a*.9167,2.28-.34*(1.-b/5.)+(.34 if b in [2,3] else .17 if b in [1,4] else 0.)-.05*sin(a*PI/3.)*sin(a*PI/3.),-2.1+b*.88)
   var c=[at.call(i,k),at.call(i+1,k),at.call(i+1,k+1),at.call(i,k+1)]
   t.cloth(CANVAS if i%2 else "686546")
   t.face(c.duplicate(),Vector3.UP)
   t.cloth("55533a").face(c.map(func(p): return p-Vector3.UP*.012),Vector3.DOWN)
 # Cloth walls on three sides.
 var drop=func(a:Vector3,b:Vector3,out:Vector3):
  for i in 8:
   var p=a.lerp(b,i/8.)+out*(.05*(i%2))
   var q=a.lerp(b,(i+1)/8.)+out*(.05*((i+1)%2))
   t.cloth("625f43" if i%2 else CANVAS)
   t.face([p,q,q+Vector3.UP*2.1,p+Vector3.UP*2.1],out)
   t.cloth("4e4c35").face([p,q,q+Vector3.UP*2.1,p+Vector3.UP*2.1],-out)
 drop.call(Vector3(-2.55,-.1,-1.8),Vector3(2.55,-.1,-1.8),Vector3.FORWARD)
 drop.call(Vector3(-2.55,-.1,-1.8),Vector3(-2.55,-.1,1.3),Vector3.LEFT)
 drop.call(Vector3(2.55,-.1,-1.8),Vector3(2.55,-.1,1.3),Vector3.RIGHT)
 # Map table on trestles.
 t.clad("8a6d48",Trim.PLANKS,true).slab(Vector3(-1.15,.76,-1.15),Vector3(1.15,.82,-.20))
 t.clad(WOOD,Trim.PLANKS)
 for x in [-.9,.9]:
  for z in [-1.05,-.30]: t.beam(Vector3(x,0.,z),Vector3(x,.77,-.675),.05)
 t.cloth("d9cfae").box(Vector3(-.15,.825,-.68),Vector3(1.30,.008,.78),Vector3(0.,.06,0.),Vector2.ONE,0.)
 for m in [[-.45,-.80,.34,.20,"7fa06a"],[-.02,-.58,.42,.26,"9bb07a"],[.28,-.86,.20,.16,"7fa06a"]]: t.cloth(m[4]).box(Vector3(m[0],.831,m[1]),Vector3(m[2],.004,m[3]),Vector3(0.,.3,0.),Vector2.ONE,0.)
 for m in [[-.40,-.76],[.05,-.60],[.30,-.85]]: t.tint("c8472e").tube(Vector3(m[0],.86,m[1]),.012,.022,.07,Vector3.ZERO,8)
 t.tint("b9a878").tube(Vector3(.92,.845,-.35),.045,.045,.07,Vector3.ZERO,10)
 # Radio on a case, with its handset and aerial.
 Stores.at(t,Vector3(1.9,0.,-1.25),0.,func(): Stores.case(t,Vector3(.92,.62,.62),"5a5940","d9d2bb"))
 t.tint("3c4238").slab(Vector3(1.55,.64,-1.50),Vector3(2.22,1.06,-1.08),.03).tint("171918").slab(Vector3(1.60,.70,-1.085),Vector3(1.92,1.0,-1.070))
 for k in 3: t.tint("c9c4b0").tube(Vector3(2.02+k*.075,.80,-1.07),.026,.026,.03,Vector3(PI*.5,0.,0.),10)
 t.tint("ffb53c",true).slab(Vector3(1.98,.90,-1.082),Vector3(2.18,.99,-1.068))
 t.tint(DARK).rod([Vector3(2.15,1.06,-1.42),Vector3(2.15,2.9,-1.42)],.012,5)
 # A board of photographs, two stools and the lamp.
 t.clad("8a6d48",Trim.PLANKS).box(Vector3(-1.45,1.35,-1.70),Vector3(1.1,.76,.04),Vector3.ZERO,Vector2.ONE,0.)
 for k in 6: t.cloth(["e7e2d2","cfd6d2","e2d3b4"][k%3]).box(Vector3(-1.80+(k%3)*.34,1.52-(k/3)*.34,-1.675),Vector3(.24,.19,.01),Vector3(0.,0.,sin(k*3.)*.12),Vector2.ONE,0.)
 for p in [Vector3(-.55,0.,.25),Vector3(.75,0.,.35)]: t.clad(WOOD,Trim.PLANKS).tube(p+Vector3.UP*.43,.17,.17,.05,Vector3.ZERO,12).tube(p+Vector3.UP*.2,.05,.05,.42,Vector3.ZERO,6)
 t.tint(DARK).rod([Vector3(0.,2.42,-.6),Vector3(0.,2.0,-.6)],.008,4).tube(Vector3(0.,1.96,-.6),.17,.05,.10,Vector3.ZERO,12).tint(AMBER,true).ball(Vector3(0.,1.90,-.6),Vector3(.06,.05,.06),Vector3.ZERO,8)
 # Guy ropes.
 t.tint("b7ab8a")
 for x in [-2.6,2.6]: t.beam(Vector3(x,2.2,1.9),Vector3(x+signf(x)*.25,-.1,2.9),.014)
 t.solid_box(Vector3(-2.6,-.2,-1.88),Vector3(2.6,2.05,-1.72)).solid_box(Vector3(-2.63,-.2,-1.8),Vector3(-2.47,2.05,1.3)).solid_box(Vector3(2.47,-.2,-1.8),Vector3(2.63,2.05,1.3))
 t.solid_box(Vector3(-1.15,0.,-1.15),Vector3(1.15,.82,-.20)).solid_box(Vector3(1.43,0.,-1.56),Vector3(2.37,1.06,-.94)).solid_box(Vector3(-2.7,2.1,-2.05),Vector3(2.7,2.6,2.2))

func plans(t:Trim):
 t.cloth("3f5f7c").box(Vector3(0.,.03,0.),Vector3(.44,.05,.32),Vector3(0.,.2,0.),Vector2.ONE,.01)
 t.cloth("e9e4d3").box(Vector3(.01,.062,.0),Vector3(.38,.016,.27),Vector3(0.,.2,0.),Vector2.ONE,0.)
 t.cloth("c8472e").box(Vector3(.0,.072,.0),Vector3(.07,.006,.28),Vector3(0.,.2,0.),Vector2.ONE,0.)
 for k in 2: t.cloth("dfe6ea" if k else "7ea3c4").tube(Vector3(-.02+k*.05,.10+k*.055,-.06+k*.05),.030,.030,.62,Vector3(PI*.5,.9+k*.5,0.),10)

# Iron bars under a tin roof. The door is a piece of its own, hung at x -.55.
func bar_row(t:Trim,a:Vector3,b:Vector3,gap=.17):
 t.beam(a+Vector3.UP*.16,b+Vector3.UP*.16,.05).beam(a+Vector3.UP*1.12,b+Vector3.UP*1.12,.045).beam(a+Vector3.UP*2.06,b+Vector3.UP*2.06,.05)
 var n=maxi(1,roundi(a.distance_to(b)/gap))
 for i in range(1,n): t.beam(a.lerp(b,i/float(n))+Vector3.UP*.16,a.lerp(b,i/float(n))+Vector3.UP*2.06,.024)

func cage(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-1.95,-1.2,-1.55),Vector3(1.95,.12,1.65),.02)
 t.tint(DARK)
 for x in [-1.8,1.8]:
  for z in [-1.4,1.4]: t.slab(Vector3(x-.06,.1,z-.06),Vector3(x+.06,2.22,z+.06))
 for x in [-.60,.60]: t.slab(Vector3(x-.05,.1,1.35),Vector3(x+.05,2.2,1.45))
 bar_row(t,Vector3(-1.8,0.,1.4),Vector3(-.6,0.,1.4))
 bar_row(t,Vector3(.6,0.,1.4),Vector3(1.8,0.,1.4))
 for x in [-1.8,1.8]: bar_row(t,Vector3(x,0.,-1.4),Vector3(x,0.,1.4),.2)
 t.clad(SHEETS[2],Trim.IRON).slab(Vector3(-1.8,.1,-1.45),Vector3(1.8,2.15,-1.40))
 t.clad(SHEETS[1],Trim.IRON,true).plate([Vector3(-2.1,2.20,1.85),Vector3(2.1,2.20,1.85),Vector3(2.1,2.46,-1.75),Vector3(-2.1,2.46,-1.75)],.05,Vector3(0.,.997,.07).normalized())
 # A bench, a bucket and a bowl.
 t.clad(WOOD,Trim.PLANKS,true).slab(Vector3(-1.7,.46,-1.34),Vector3(1.0,.52,-.94))
 for x in [-1.5,-.3,.8]: t.slab(Vector3(x-.04,.1,-1.30),Vector3(x+.04,.47,-.98))
 t.tint(STEEL).tube(Vector3(1.48,.27,-1.08),.15,.12,.30,Vector3.ZERO,14).tube(Vector3(1.2,.15,1.05),.05,.11,.06,Vector3.ZERO,12)
 t.solid_box(Vector3(-1.95,-1.2,-1.55),Vector3(1.95,.12,1.65)).solid_box(Vector3(-1.86,.1,1.34),Vector3(-.6,2.1,1.46)).solid_box(Vector3(.6,.1,1.34),Vector3(1.86,2.1,1.46))
 for s in [-1.,1.]: t.solid_box(Vector3(s*1.8-.06,.1,-1.4),Vector3(s*1.8+.06,2.1,1.4))
 t.solid_box(Vector3(-1.86,.1,-1.48),Vector3(1.86,2.1,-1.36)).solid_box(Vector3(-2.1,2.15,-1.75),Vector3(2.1,2.45,1.85))

func cage_door(t:Trim):
 t.tint("3a3f3c")
 t.slab(Vector3(0.,.18,-.025),Vector3(.05,2.06,.025)).slab(Vector3(1.05,.18,-.025),Vector3(1.10,2.06,.025))
 for y in [.18,1.02,2.02]: t.slab(Vector3(0.,y,-.025),Vector3(1.10,y+.05,.025))
 for i in range(1,7): t.beam(Vector3(i*.157,.2,0.),Vector3(i*.157,2.04,0.),.024)
 t.tint("8a8f8a").slab(Vector3(.88,.98,-.05),Vector3(1.07,1.20,.05)).tint("d0a63e").box(Vector3(1.0,.90,.06),Vector3(.10,.11,.05),Vector3.ZERO,Vector2.ONE,.015)
 t.solid_box(Vector3(0.,.1,-.05),Vector3(1.1,2.1,.05))

# ---- The rest of the yard ----

func guardhouse(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-2.7,-1.4,-1.85),Vector3(2.7,.18,1.85),.02)
 var tone="8c8266"
 t.hut(5.0,3.3,.18,2.28,tone,Trim.PLANKS,"7a4a38",Trim.IRON,.62,.34)
 t.clad("5d5843",Trim.PLANKS)
 for x in [-2.5,2.5]:
  for z in [-1.65,1.65]: t.slab(Vector3(x-.07,.18,z-.07),Vector3(x+.07,2.28,z+.07))
 t.door(Vector3(-.9,.18,1.65),Vector3.BACK,.86,1.82,"4a3b2c",Trim.PLANKS,"5d5843")
 for x in [.55,1.7]: t.window(Vector3(x,1.35,1.65),Vector3.BACK,.72,.66,"5d5843")
 for x in [-1.3,1.3]: t.window(Vector3(x,1.35,-1.65),Vector3.FORWARD,.8,.62,"5d5843")
 for s in [-1.,1.]: t.window(Vector3(s*2.5,1.35,0.),Vector3(s,0.,0.),.9,.62,"5d5843")
 # A step, a lamp over the door, the stove pipe and a water butt.
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-1.4,-1.,1.85),Vector3(-.4,.02,2.25),.02)
 t.tint(DARK).rod([Vector3(-.9,2.16,1.68),Vector3(-.9,2.22,1.92)],.015,5).tint(AMBER,true).ball(Vector3(-.9,2.14,1.92),Vector3(.07,.07,.07),Vector3.ZERO,8)
 t.tint(DARK).tube(Vector3(1.5,3.0,-.7),.08,.08,1.1,Vector3.ZERO,10).tube(Vector3(1.5,3.60,-.7),.16,.03,.10,Vector3.ZERO,10)
 Stores.at(t,Vector3(2.95,-.1,1.1),0.,func(): Stores.drum(t,"4f6a72",.28,.84))
 Forts.row_of_bags(t,Vector3(.1,-.05,2.15),Vector3(2.4,-.05,2.15),4)
 t.solid_box(Vector3(-2.7,-1.4,-1.85),Vector3(2.7,.18,1.85)).solid_box(Vector3(-2.52,.1,-1.67),Vector3(2.52,2.5,1.67)).solid_box(Vector3(-2.52,2.4,-.9),Vector3(2.52,2.95,.9)).solid_box(Vector3(.1,-.2,1.98),Vector3(2.4,.75,2.34))

func lamps(t:Trim,on:bool):
 t.clad(WOOD,Trim.PLANKS).slab(Vector3(-.08,-1.2,-.08),Vector3(.08,4.9,.08))
 t.slab(Vector3(-.62,4.62,-.05),Vector3(.62,4.72,.05)).beam(Vector3(-.5,4.64,0.),Vector3(0.,4.1,0.),.05).beam(Vector3(.5,4.64,0.),Vector3(0.,4.1,0.),.05)
 for s in [-1.,1.]:
  t.tint(DARK).tube(Vector3(s*.46,4.66,.14),.13,.20,.24,Vector3(PI*.5+.5,0.,0.),14)
  t.tint(AMBER if on else "4a4c48",on).tube(Vector3(s*.46,4.605,.245),.175,.175,.02,Vector3(PI*.5+.5,0.,0.),14)
 t.cloth("171918").rod([Vector3(.10,4.5,0.),Vector3(.10,.2,0.),Vector3(.3,.02,0.)],.018,5)
 t.solid_box(Vector3(-.1,-1.2,-.1),Vector3(.1,4.9,.1))

func floodlight(t:Trim): lamps(t,true)
func floodlight_off(t:Trim): lamps(t,false)

# High enough to hide behind.
func crates(t:Trim):
 Stores.at(t,Vector3(-.62,-.05,0.),.04,func(): Stores.planks(t,Vector3(1.10,.86,.96),"7d6244"))
 Stores.at(t,Vector3(.56,-.05,.05),-.06,func(): Stores.planks(t,Vector3(1.06,.86,.90),"6f5438"))
 Stores.at(t,Vector3(-.34,.81,.0),.12,func(): Stores.planks(t,Vector3(1.0,.70,.84),"86683f"))
 Stores.at(t,Vector3(.66,.81,.02),-.2,func(): Stores.case(t,Vector3(.72,.46,.60),"5a5940","d9d2bb"))
 t.solid_box(Vector3(-1.18,-.6,-.50),Vector3(1.12,1.50,.54))

func bags(t:Trim):
 Forts.row_of_bags(t,Vector3(-1.4,-.12,0.),Vector3(1.4,-.12,0.),6)
 t.solid_box(Vector3(-1.5,-.5,-.20),Vector3(1.5,1.06,.20))

func barrels(t:Trim):
 for p in [[0.,0.,"7d4030"],[.56,.10,"4f5a40"],[.24,.54,"7d4030"],[-.42,.46,"3f5660"]]: Stores.at(t,Vector3(p[0],-.05,p[1]),p[0]*3.,func(): Stores.drum(t,p[2],.25,.76))
 Stores.at(t,Vector3(.95,.20,.75),.7,func(): t.tint("4f5a40").tube(Vector3.ZERO,.25,.25,.76,Vector3(PI*.5,0.,0.),18))
 t.solid_box(Vector3(-.68,-.4,-.25),Vector3(.82,.72,.80))

# Six sticks, a clock and a light that says it means it.
func charge(t:Trim):
 for k in 6: t.cloth("a8402c" if k%2 else "b5482f").tube(Vector3(0.,.05+(k/3)*.075,-.08+(k%3)*.08),.038,.038,.34,Vector3(0.,0.,PI*.5),10)
 t.tint(DARK).slab(Vector3(-.10,.155,-.09),Vector3(.10,.22,.09),.01).cloth("d9c98a")
 for x in [-.11,.11]: t.slab(Vector3(x-.012,-.0,-.125),Vector3(x+.012,.168,.125))
 t.tint("ff3a1e",true).tube(Vector3(.05,.232,0.),.022,.022,.02,Vector3.ZERO,10)
