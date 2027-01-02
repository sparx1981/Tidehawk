extends RefCounted
# Shapes for the large places at sea: the oil platform, the prison island and the cargo ship.
# 0 is the surface of the sea. After a change, bake again: see foundry.gd. Fronts look along +z.
const Trim=preload("res://walls/trim.gd")
const Mason=preload("res://walls/mason.gd")
const Foundry=preload("res://foundry.gd")
const Forts=preload("res://forts.gd")
const Sites=preload("res://sites.gd")
const Raiders=preload("res://raiders.gd")
const Landmarks=preload("res://landmarks.gd")
const SOURCES=["res://forge.gd","res://walls/trim.gd","res://forts.gd","res://raiders.gd","res://landmarks.gd","res://sites.gd","res://offshore.gd"]
const KEYS=["rig","flare_flame","prison","searchlamp","powerbox","freighter","ship_wheel","berth","boat_shed","shed_gate"]
const DARK="2c2a28"
const STEEL="6a6f6c"
const WOOD="6f5a3e"
const OLD_WOOD="5b4a37"
const CONCRETE="97938a"
const YELLOW="c99a2e"
const RUSTY="8a4a30"
const LAMP="ffd890"
# The rig, for oilrig.gd: how high each floor lies, and where a helicopter lands.
const STAGE=1.1
const LOWER=9.1
const MAIN=14.1
const TOP=21.1
const HELIDECK=Vector3(11.,TOP,-11.)
# The ship: how high its deck and its bridge lie.
const DECK=3.4
const BRIDGE=9.4
# The prison yard.
const YARD=5.
static var stock={}

static func catalogue() -> Dictionary: return {"name":"offshore","keys":KEYS,"shape":shape,"sources":SOURCES}

static func shape(key:String) -> RefCounted:
 var t=Trim.new()
 load("res://offshore.gd").new().call(key,t)
 return t

static func mesh(key:String) -> ArrayMesh:
 if stock.is_empty(): stock=Foundry.supply("offshore",SOURCES,KEYS,shape)
 return stock[key]

static func piece(parent:Node3D,key:String,p:Vector3,yaw=0.,far=900.) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh(key)
 node.material_override=Mason.coats()[1]
 node.visibility_range_end=far
 parent.add_child(node)
 node.position=p
 node.rotation.y=yaw
 node.set_meta("piece",key)
 return node

static func wall(t:Trim,a:Vector3,b:Vector3): Sites.wall(t,a,b)

# A rail you can lean on and shoot over.
static func rail(t:Trim,a:Vector3,b:Vector3,gap=1.1):
 t.tint(YELLOW).railing(a,b,1.,gap,.03)
 t.solid_box(a.min(b)-Vector3(.05,0.,.05),a.max(b)+Vector3(.05,.9,.05))

static func container(t:Trim,a:Vector3,long:float,code:String,along_x=false):
 var size=Vector3(long,2.55,2.35) if along_x else Vector3(2.35,2.55,long)
 t.clad(code,Trim.IRON).slab(a,a+size,.03)
 t.clad(Color(code).darkened(.3).to_html(false),Trim.RUST)
 for y in [0.,2.43]: t.slab(a+Vector3(-.03,y,-.03),a+Vector3(size.x+.03,y+.12,size.z+.03))
 t.solid_box(a,a+size)

# ---- The oil platform ----

func rig(t:Trim):
 var deck="7d7a70"
 # Legs, thick below and braced above the waves.
 for x in [-14.,14.]:
  for z in [-9.5,9.5]:
   t.clad(YELLOW,Trim.RUST).tube(Vector3(x,-7.,z),1.5,1.35,32.,Vector3.ZERO,20)
   t.clad(RUSTY,Trim.RUST).tube(Vector3(x,.3,z),1.47,1.45,2.6,Vector3.ZERO,20).tube(Vector3(x,8.4,z),1.7,1.7,.5,Vector3.ZERO,20)
   t.solid_box(Vector3(x-1.25,-20.,z-1.25),Vector3(x+1.25,9.,z+1.25))
 t.clad("b0852c",Trim.RUST)
 for s in [-1.,1.]:
  t.beam(Vector3(-14.,-1.5,s*9.5),Vector3(14.,8.,s*9.5),.5).beam(Vector3(14.,-1.5,s*9.5),Vector3(-14.,8.,s*9.5),.5)
  t.beam(Vector3(s*14.,-1.5,-9.5),Vector3(s*14.,8.,9.5),.45).beam(Vector3(s*14.,-1.5,9.5),Vector3(s*14.,8.,-9.5),.45)
 # Risers and the drill string down the middle.
 for p in [[-9.,-5.,.5],[-6.,-2.,.28],[-5.2,-2.,.28],[4.,3.,.3]]: t.clad(RUSTY,Trim.RUST).tube(Vector3(p[0],-5.,p[1]),p[2],p[2],28.,Vector3.ZERO,12)
 # Where boats come in.
 t.clad(deck,Trim.RUST,true).slab(Vector3(-9.,STAGE-.3,12.6),Vector3(8.,STAGE,17.6)).solid_box(Vector3(-9.,STAGE-.5,12.6),Vector3(8.,STAGE,17.6))
 t.clad("b0852c",Trim.RUST)
 for x in [-8.4,-2.,7.4]:
  t.tube(Vector3(x,-3.,17.),.35,.35,7.8,Vector3.ZERO,12).tube(Vector3(x,3.9,13.2),.3,.3,10.4,Vector3.ZERO,12)
  t.beam(Vector3(x,.6,13.),Vector3(x,.6,10.),.35)
 for i in 7: t.cloth("1b1a19").tube(Vector3(-8.+i*2.6,.55,17.75),.42,.42,.28,Vector3(PI*.5,0.,0.),14)
 rail(t,Vector3(-9.,STAGE,12.7),Vector3(-9.,STAGE,17.5))
 rail(t,Vector3(8.,STAGE,12.7),Vector3(8.,STAGE,17.5))
 # Steps out of the water, for whoever had to swim.
 Sites.flight(t,Vector3(6.6,-.9,20.4),Vector3.FORWARD,1.5,2.,1.2)
 # Two flights up to the lower floor.
 t.clad(deck,Trim.RUST)
 Sites.flight(t,Vector3(-5.6,STAGE,14.9),Vector3.RIGHT,1.4,4.)
 wall(t,Vector3(-.05,STAGE+3.8,12.3),Vector3(2.2,STAGE+4.,15.7))
 Sites.flight(t,Vector3(0.,STAGE+4.,13.1),Vector3.LEFT,1.4,4.)
 wall(t,Vector3(-7.7,LOWER-.2,11.9),Vector3(-5.5,LOWER,13.9))
 t.tint(YELLOW)
 for z in [14.15,15.65]: t.beam(Vector3(-5.6,STAGE+1.,z),Vector3(0.,STAGE+5.,z),.06)
 for z in [12.35,13.85]: t.beam(Vector3(0.,STAGE+5.,z),Vector3(-5.6,STAGE+9.,z),.06)
 rail(t,Vector3(2.2,STAGE+4.,12.3),Vector3(2.2,STAGE+4.,15.7))
 rail(t,Vector3(-7.7,LOWER,12.),Vector3(-7.7,LOWER,13.9))
 rail(t,Vector3(-7.7,LOWER,13.9),Vector3(-5.6,LOWER,13.9))
 # The two floors, with beams under them.
 for y in [LOWER,MAIN]:
  t.clad(deck,Trim.RUST,true).slab(Vector3(-19.,y-.35,-13.),Vector3(19.,y,12.))
  t.solid_box(Vector3(-19.,y-.45,-13.),Vector3(19.,y,12.))
  t.clad("a07a2c",Trim.RUST)
  for s in [-1.,1.]: t.slab(Vector3(-19.15,y-.95,s*12.5-.5-.15),Vector3(19.15,y-.2,s*12.5-.5+.15)).slab(Vector3(s*19.-.15,y-.95,-13.),Vector3(s*19.+.15,y-.2,12.))
  for i in 6: t.slab(Vector3(-15.+i*6.-.12,y-.9,-12.9),Vector3(-15.+i*6.+.12,y-.3,11.9))
 for x in [-18.3,-6.,6.,18.3]: for z in [-12.3,11.3]: t.clad("a07a2c",Trim.RUST).slab(Vector3(x-.2,LOWER,z-.2),Vector3(x+.2,MAIN-.3,z+.2)).solid_box(Vector3(x-.2,LOWER,z-.2),Vector3(x+.2,MAIN-.3,z+.2))
 # Rails, with a gap at every stair.
 for y in [LOWER,MAIN]:
  rail(t,Vector3(-18.9,y,-12.9),Vector3(-18.9,y,11.9))
  rail(t,Vector3(18.9,y,-12.9),Vector3(18.9,y,11.9))
 rail(t,Vector3(-18.9,LOWER,11.9),Vector3(-7.7,LOWER,11.9))
 rail(t,Vector3(-5.5,LOWER,11.9),Vector3(18.9,LOWER,11.9))
 rail(t,Vector3(-18.9,LOWER,-12.9),Vector3(4.,LOWER,-12.9))
 rail(t,Vector3(6.1,LOWER,-12.9),Vector3(18.9,LOWER,-12.9))
 rail(t,Vector3(-18.9,MAIN,11.9),Vector3(18.9,MAIN,11.9))
 rail(t,Vector3(-18.9,MAIN,-12.9),Vector3(12.9,MAIN,-12.9))
 rail(t,Vector3(15.,MAIN,-12.9),Vector3(18.9,MAIN,-12.9))
 # Stairs on the far side, from the lower floor to the main one.
 t.clad(deck,Trim.RUST)
 wall(t,Vector3(3.9,LOWER-.2,-14.7),Vector3(6.1,LOWER,-12.9))
 Sites.flight(t,Vector3(6.,LOWER,-13.9),Vector3.RIGHT,1.4,5.)
 wall(t,Vector3(12.9,MAIN-.2,-14.7),Vector3(15.1,MAIN,-12.9))
 rail(t,Vector3(3.9,LOWER,-14.7),Vector3(3.9,LOWER,-13.))
 rail(t,Vector3(15.1,MAIN,-14.7),Vector3(15.1,MAIN,-13.))
 t.tint(YELLOW).beam(Vector3(6.,LOWER+1.,-14.65),Vector3(13.,MAIN+1.,-14.65),.06)
 # Lower floor: pumps, tanks, pipes and a control hut.
 for i in 3:
  var x=-14.+i*4.4
  t.clad(["4f6a72","7c6b57","4f6a72"][i],Trim.RUST).tube(Vector3(x,LOWER+1.15,-8.8),1.05,1.05,3.6,Vector3(PI*.5,0.,0.),18)
  t.solid_box(Vector3(x-1.,LOWER,-10.6),Vector3(x+1.,LOWER+2.2,-7.))
  t.tint(DARK).slab(Vector3(x-.9,LOWER,-10.),Vector3(x+.9,LOWER+.3,-9.6)).slab(Vector3(x-.9,LOWER,-8.),Vector3(x+.9,LOWER+.3,-7.6))
 for k in 3: t.clad(["8a4a30","7f8b86","b0852c"][k],Trim.RUST).rod([Vector3(-16.,LOWER+.5+k*.45,4.),Vector3(-4.,LOWER+.5+k*.45,4.),Vector3(-3.6,LOWER+.5+k*.45,3.6),Vector3(-3.6,LOWER+.5+k*.45,-4.)],.18,10)
 t.solid_box(Vector3(-16.,LOWER,3.7),Vector3(-3.4,LOWER+1.6,4.3)).solid_box(Vector3(-3.9,LOWER,-4.),Vector3(-3.3,LOWER+1.6,4.))
 t.clad("b9b2a0",Trim.IRON)
 wall(t,Vector3(8.,LOWER,-4.),Vector3(14.,LOWER+2.9,1.6))
 t.window(Vector3(9.8,LOWER+1.6,1.6),Vector3.BACK,1.6,.9).door(Vector3(12.6,LOWER,1.6),Vector3.BACK,.95,2.,"4c5f58",Trim.RUST).window(Vector3(8.,LOWER+1.6,-1.2),Vector3.LEFT,1.8,.9)
 for p in [[2.4,7.8],[3.1,8.2],[2.5,8.7],[13.5,7.5],[-12.,8.6]]: t.clad("7d4030" if p[0]<3. else "4f5a40",Trim.RUST).tube(Vector3(p[0],LOWER+.46,p[1]),.3,.3,.92,Vector3.ZERO,14).solid_box(Vector3(p[0]-.3,LOWER,p[1]-.3),Vector3(p[0]+.3,LOWER+.92,p[1]+.3))
 for x in [-12.,-2.,12.]: for z in [-5.,6.]: t.tint(DARK).slab(Vector3(x-.7,MAIN-.52,z-.1),Vector3(x+.7,MAIN-.42,z+.1)).tint("fff0cf",true).slab(Vector3(x-.6,MAIN-.56,z-.06),Vector3(x+.6,MAIN-.51,z+.06))
 # Main floor: the derrick over its drill floor.
 t.clad("8a867a",Trim.RUST).slab(Vector3(-12.,MAIN,-8.),Vector3(-6.,MAIN+.3,-2.)).solid_box(Vector3(-12.,MAIN,-8.),Vector3(-6.,MAIN+.3,-2.))
 t.clad("b8452f",Trim.RUST)
 t.lattice(Vector3(-9.,MAIN+.3,-5.),Vector3(-9.,MAIN+19.,-5.),5.2,7,.24,.42)
 t.tint(DARK).slab(Vector3(-10.2,MAIN+18.9,-6.2),Vector3(-7.8,MAIN+19.2,-3.8)).tube(Vector3(-9.,MAIN+9.,-5.),.1,.1,17.,Vector3.ZERO,8).box(Vector3(-9.,MAIN+6.5,-5.),Vector3(.8,1.6,.6))
 t.tint("ff5a34",true).ball(Vector3(-9.,MAIN+19.6,-5.),Vector3.ONE*.2,Vector3.ZERO,8)
 for x in [-11.5,-6.5]: for z in [-7.5,-2.5]: t.solid_box(Vector3(x-.25,MAIN,z-.25),Vector3(x+.25,MAIN+3.,z+.25))
 t.solid_box(Vector3(-11.2,MAIN+3.2,-7.2),Vector3(-6.8,MAIN+11.,-2.8)).solid_box(Vector3(-10.4,MAIN+11.,-6.4),Vector3(-7.6,MAIN+19.,-3.6))
 # Racks of drill pipe, containers for cover.
 for i in 9: t.clad("7a5340",Trim.RUST).tube(Vector3(-15.8+.3*(i%5),MAIN+.35+.28*(i/5),-3.),.14,.14,9.,Vector3(PI*.5,0.,0.),8)
 t.solid_box(Vector3(-16.,MAIN,-7.5),Vector3(-14.4,MAIN+.9,1.5))
 container(t,Vector3(-15.,MAIN,5.),5.8,"8f3b2c",true)
 container(t,Vector3(-7.,MAIN,5.6),5.8,"44687d",true)
 container(t,Vector3(1.6,MAIN,1.4),4.4,"6b7065")
 for p in [[-2.8,-1.],[-2.2,-.5],[6.8,2.8],[7.4,3.3]]: t.clad("7d4030",Trim.RUST).tube(Vector3(p[0],MAIN+.46,p[1]),.3,.3,.92,Vector3.ZERO,14).solid_box(Vector3(p[0]-.3,MAIN,p[1]-.3),Vector3(p[0]+.3,MAIN+.92,p[1]+.3))
 # The crane.
 t.clad(YELLOW,Trim.RUST).tube(Vector3(15.,MAIN+2.6,7.5),.9,.8,5.2,Vector3.ZERO,16).slab(Vector3(13.7,MAIN+5.2,6.2),Vector3(16.3,MAIN+7.2,9.2),.05)
 t.tint("18323d").slab(Vector3(13.65,MAIN+5.7,6.15),Vector3(14.6,MAIN+6.9,7.4))
 t.clad("b0852c",Trim.RUST).lattice(Vector3(15.,MAIN+6.4,6.4),Vector3(5.5,MAIN+13.5,-1.5),.9,9,.1,.6)
 t.tint(DARK).rod([Vector3(5.6,MAIN+13.4,-1.4),Vector3(5.6,MAIN+8.,-1.4)],.04,5).ball(Vector3(5.6,MAIN+7.8,-1.4),Vector3(.22,.3,.22),Vector3.ZERO,8)
 t.solid_box(Vector3(14.1,MAIN,6.6),Vector3(15.9,MAIN+5.2,8.4)).solid_box(Vector3(13.7,MAIN+5.2,6.2),Vector3(16.3,MAIN+7.2,9.2))
 # Cabins for the crew, and the landing deck above them.
 t.clad("d3ccb9",Trim.IRON)
 wall(t,Vector3(2.,MAIN,-11.5),Vector3(17.,MAIN+6.3,-4.))
 t.clad("b8452f",Trim.IRON).slab(Vector3(1.95,MAIN+2.9,-11.55),Vector3(17.05,MAIN+3.3,-3.95))
 for floor in 2:
  for i in 4: if floor==1 or i!=1: t.window(Vector3(4.+i*3.6,MAIN+1.7+floor*3.1,-4.),Vector3.BACK,1.1,.8,"5b5f5a",1).window(Vector3(4.+i*3.6,MAIN+1.7+floor*3.1,-11.5),Vector3.FORWARD,1.1,.8,"5b5f5a",1)
 t.door(Vector3(2.,MAIN,-8.),Vector3.LEFT,1.,2.05,"4c5f58",Trim.RUST)
 t.clad(deck,Trim.RUST)
 Sites.flight(t,Vector3(2.4,MAIN,-3.2),Vector3.RIGHT,1.35,7.)
 wall(t,Vector3(12.1,TOP-.2,-4.3),Vector3(13.9,TOP,-2.5))
 t.tint(YELLOW).beam(Vector3(2.4,MAIN+1.,-2.52),Vector3(12.2,TOP+1.,-2.52),.06)
 rail(t,Vector3(12.1,TOP,-2.5),Vector3(13.9,TOP,-2.5))
 rail(t,Vector3(13.9,TOP,-3.9),Vector3(13.9,TOP,-2.5))
 var rim=[]
 for i in 8: rim.append(HELIDECK+Vector3(cos(TAU*(i+.5)/8.),0.,sin(TAU*(i+.5)/8.))*7.58)
 t.clad("56605c",Trim.CONCRETE).plate(rim,.35,Vector3.UP)
 t.clad("a07a2c",Trim.RUST)
 for i in 8:
  var p:Vector3=rim[i]
  var q:Vector3=rim[(i+1)%8]
  t.beam(p-Vector3.UP*.35,q-Vector3.UP*.35,.2,.35)
  # A net around it, in place of a rail.
  var out=((p+q)*.5-HELIDECK).normalized()*1.3
  if i!=1: t.tint(STEEL).plate([p-Vector3.UP*.1,q-Vector3.UP*.1,q+out+Vector3.UP*.15,p+out+Vector3.UP*.15],.03,Vector3.UP).clad("a07a2c",Trim.RUST)
 for x in [6.,11.,16.]: t.beam(Vector3(x,TOP-.3,-16.6),Vector3(x,MAIN-.5,-12.9),.3)
 var at=t.frame
 t.frame=Transform3D(Basis.IDENTITY,Vector3(HELIDECK.x,0.,HELIDECK.z))
 var mark=Landmarks.new()
 mark.circle(t,TOP+.012,5.3,.24,44,"d8cda4")
 mark.markings(t,TOP+.010,3.6,"e6ddba")
 t.frame=at
 t.solid_box(HELIDECK+Vector3(-7.,-.35,-2.9),HELIDECK+Vector3(7.,0.,2.9)).solid_box(HELIDECK+Vector3(-2.9,-.35,-7.),HELIDECK+Vector3(2.9,0.,7.)).solid_box(HELIDECK+Vector3(-5.1,-.35,-5.1),HELIDECK+Vector3(5.1,0.,5.1))
 for i in 8: t.tint("7df0a0",true).ball(HELIDECK+Vector3(cos(TAU*i/8.),0.,sin(TAU*i/8.))*6.7+Vector3.UP*.05,Vector3(.1,.07,.1),Vector3.ZERO,8)
 # The boom that burns off the gas.
 t.clad("b8452f",Trim.RUST).lattice(Vector3(-18.6,MAIN-.4,8.),Vector3(-33.,MAIN+8.,13.),1.3,10,.12,.55)
 t.tint(DARK).rod([Vector3(-18.6,MAIN+.4,8.),Vector3(-33.,MAIN+8.6,13.),Vector3(-33.2,MAIN+9.8,13.)],.12,8)

func flare_flame(t:Trim):
 t.tint("ffb04a",true).limb([Vector3(0.,0.,0.),Vector3(.1,.8,0.),Vector3(.35,1.9,.1),Vector3(.8,3.2,.2)],[.16,.5,.42,.06],10)
 t.tint("ffe9a8",true).limb([Vector3(0.,0.,0.),Vector3(.1,.7,0.),Vector3(.25,1.5,.05)],[.12,.3,.08],8)

# ---- The prison island ----

static func bars(t:Trim,a:Vector3,b:Vector3,foot:float):
 for y in [.16,1.12,2.06]: t.beam(a+Vector3.UP*(foot+y),b+Vector3.UP*(foot+y),.05)
 var n=maxi(1,roundi(a.distance_to(b)/.17))
 for i in range(1,n): t.beam(a.lerp(b,i/float(n))+Vector3.UP*(foot+.16),a.lerp(b,i/float(n))+Vector3.UP*(foot+2.06),.026)

func prison(t:Trim):
 var rng=RandomNumberGenerator.new()
 rng.seed=77
 var stone="857c6a"
 # The rock: rings that grow outward under water.
 var rings=[]
 var n=40
 var bump=[]
 for i in n: bump.append(rng.randf_range(-1.,1.))
 for level in [[-16.,1.34],[-6.,1.24],[-1.,1.16],[1.2,1.10],[3.4,1.045],[4.7,1.01],[YARD,.985]]:
  var row=PackedVector3Array()
  for i in n+1:
   var k=i%n
   var a=TAU*k/n
   var out=Vector3(signf(cos(a))*pow(absf(cos(a)),.62)*27.5,0.,signf(sin(a))*pow(absf(sin(a)),.62)*21.5)
   var rough=(level[1]-.985)*(1.+bump[k]*.55)
   row.append(out*(.985+rough)+Vector3.UP*(level[0]+(bump[(k*7+int(level[0])+16)%n]*.35 if level[0]<YARD else 0.)))
  rings.append(row)
 for j in rings.size()-1:
  for i in n:
   var shade=.86+.28*absf(bump[(i*3+j*11)%n])
   t.clad(Color(stone).darkened(maxf(0.,1.-shade)).lightened(maxf(0.,shade-1.)).to_html(false) if j>2 else Color("5b5a4c").lightened(.1*absf(bump[i])).to_html(false),Trim.STONE)
   var c=[rings[j][i],rings[j][i+1],rings[j+1][i+1],rings[j+1][i]]
   var out=(c[0]*Vector3(1.,0.,1.)).normalized()+Vector3.UP*.3
   t.face([c[0],c[1],c[2]],out)
   t.face([c[0],c[2],c[3]],out)
 var cap=[]
 for i in n: cap.append(rings[-1][i])
 t.clad("8d836c",Trim.GRAVEL).face(cap,Vector3.UP)
 t.solid_box(Vector3(-27.,-10.,-13.),Vector3(27.,YARD,13.)).solid_box(Vector3(-23.,-10.,-18.),Vector3(23.,YARD,18.)).solid_box(Vector3(-16.,-10.,-20.8),Vector3(16.,YARD,20.8))
 for i in 15:
  var a=i*2.399
  var p=Vector3(cos(a)*rng.randf_range(31.,35.),rng.randf_range(-1.2,.2),sin(a)*rng.randf_range(25.,29.))
  if absf(p.x)<7. and p.z>0. or p.x<-20. and p.z>0.: continue
  t.clad("6b6555",Trim.STONE).ball(p,Vector3(rng.randf_range(1.,2.2),rng.randf_range(.9,1.8),rng.randf_range(1.,2.)),Vector3(rng.randf(),a,0.),9)
  t.solid_box(p-Vector3(1.,1.,1.),p+Vector3(1.,.8,1.))
 # The jetty and the stairs up to the gate.
 t.clad(WOOD,Trim.PLANKS,true)
 wall(t,Vector3(-1.7,.75,24.),Vector3(1.7,1.,36.))
 t.clad(OLD_WOOD,Trim.PLANKS)
 for z in [26.,30.5,35.6]: for s in [-1.,1.]: t.tube(Vector3(s*1.6,-2.4,z),.17,.15,7.6,Vector3.ZERO,8)
 for i in 5: t.cloth("1b1a19").tube(Vector3(1.8 if i%2 else -1.8,.6,27.+i*2.),.36,.36,.2,Vector3(0.,0.,PI*.5),12)
 Sites.flight(t,Vector3(0.,-1.,38.8),Vector3.FORWARD,1.6,2.,1.2)
 t.clad("8a8476",Trim.STONE)
 Sites.flight(t,Vector3(0.,1.,26.4),Vector3.FORWARD,3.,4.,2.5)
 # The way smugglers used: a small float and a stair cut into the west side.
 t.clad(OLD_WOOD,Trim.PLANKS,true)
 wall(t,Vector3(-36.,.35,3.2),Vector3(-31.6,.6,6.4))
 Sites.flight(t,Vector3(-38.1,-.9,5.8),Vector3.RIGHT,1.1,1.5,1.2)
 t.clad("6b6555",Trim.STONE)
 Sites.flight(t,Vector3(-33.3,.6,4.8),Vector3.RIGHT,1.6,4.4,2.5)
 # Walls with a gate, and a gap by that stair.
 t.clad("8f8673",Trim.STONE)
 for s in [-1.,1.]: wall(t,Vector3(minf(s*2.,s*22.),YARD-.3,14.6),Vector3(maxf(s*2.,s*22.),YARD+4.2,15.5))
 wall(t,Vector3(-22.,YARD-.3,-16.5),Vector3(22.,YARD+4.2,-15.6))
 wall(t,Vector3(21.1,YARD-.3,-16.),Vector3(22.,YARD+4.2,15.))
 wall(t,Vector3(-22.,YARD-.3,-16.),Vector3(-21.1,YARD+4.2,4.))
 wall(t,Vector3(-22.,YARD-.3,5.6),Vector3(-21.1,YARD+4.2,15.))
 wall(t,Vector3(-22.,YARD+1.9,4.),Vector3(-21.1,YARD+4.2,5.6))
 for i in 5: t.clad("776f5e",Trim.STONE).box(Vector3(-22.3-.3*(i%3),YARD+.12,3.2+.75*i+(1.6 if i>1 else 0.)),Vector3(.6,.4,.5),Vector3(0.,i,.1*i))
 t.tint(STEEL)
 for s in [[Vector3(-22.,0.,15.05),Vector3(22.,0.,15.05)],[Vector3(-22.,0.,-16.05),Vector3(22.,0.,-16.05)],[Vector3(21.55,0.,-16.),Vector3(21.55,0.,15.)],[Vector3(-21.55,0.,-16.),Vector3(-21.55,0.,15.)]]:
  var parts=roundi(s[0].distance_to(s[1])/3.5)
  for i in parts+1: t.beam(s[0].lerp(s[1],float(i)/parts)+Vector3.UP*(YARD+4.1),s[0].lerp(s[1],float(i)/parts)+Vector3.UP*(YARD+4.9),.06)
  for y in [4.4,4.65,4.9]: t.beam(s[0]+Vector3.UP*(YARD+y),s[1]+Vector3.UP*(YARD+y),.025)
 # Gatehouse.
 t.clad("7d7563",Trim.STONE)
 for s in [-1.,1.]: wall(t,Vector3(minf(s*1.7,s*3.4),YARD-.4,13.6),Vector3(maxf(s*1.7,s*3.4),YARD+5.4,16.4))
 wall(t,Vector3(-3.4,YARD+3.1,13.6),Vector3(3.4,YARD+6.2,16.4))
 for i in 6: t.slab(Vector3(-3.3+i*1.2,YARD+6.2,16.),Vector3(-2.6+i*1.2,YARD+6.8,16.4))
 t.cloth("a3281f").slab(Vector3(-.8,YARD+3.3,16.41),Vector3(.8,YARD+5.8,16.44)).cloth("d8d2c4").slab(Vector3(-.35,YARD+4.2,16.44),Vector3(.35,YARD+4.9,16.455))
 for s in [-1.,1.]: t.tint("ffd890",true).ball(Vector3(s*2.5,YARD+2.9,16.5),Vector3(.15,.2,.12),Vector3.ZERO,8)
 # Towers at the corners.
 for p in TOWERS:
  t.clad("857c6a",Trim.STONE)
  wall(t,Vector3(p[0]-1.9,YARD-.5,p[1]-1.9),Vector3(p[0]+1.9,YARD+7.5,p[1]+1.9))
  t.clad("6f6857",Trim.STONE).slab(Vector3(p[0]-2.2,YARD+7.2,p[1]-2.2),Vector3(p[0]+2.2,YARD+7.5,p[1]+2.2))
  for s in [-1.,1.]: t.slab(Vector3(p[0]-2.2,YARD+7.5,p[1]+s*2.05-.15),Vector3(p[0]+2.2,YARD+8.3,p[1]+s*2.05+.15)).slab(Vector3(p[0]+s*2.05-.15,YARD+7.5,p[1]-2.2),Vector3(p[0]+s*2.05+.15,YARD+8.3,p[1]+2.2))
  t.clad(OLD_WOOD,Trim.PLANKS)
  for x in [-1.9,1.9]: for z in [-1.9,1.9]: t.slab(Vector3(p[0]+x-.08,YARD+7.5,p[1]+z-.08),Vector3(p[0]+x+.08,YARD+10.2,p[1]+z+.08))
  t.frame=Transform3D(Basis.IDENTITY,Vector3(p[0],0.,p[1]))
  t.clad("6b4232",Trim.IRON).hip(4.,4.,YARD+10.1,1.2,.4,.08)
  t.frame=Transform3D.IDENTITY
  for s in [-1.,1.]: t.tint(DARK).slab(Vector3(p[0]-.2,YARD+4.,p[1]+s*1.9-.04),Vector3(p[0]+.2,YARD+5.2,p[1]+s*1.9+.04))
 # The cells, open to the yard behind bars.
 t.clad("8f8673",Trim.STONE)
 wall(t,Vector3(-13.,YARD-.2,-15.6),Vector3(13.,YARD+.12,-9.6))
 for i in 5: wall(t,Vector3(-12.2+i*6.-.2,YARD,-15.6),Vector3(-12.2+i*6.+.2,YARD+2.6,-10.))
 t.clad("7d7563",Trim.STONE)
 wall(t,Vector3(-13.2,YARD+2.6,-15.7),Vector3(12.8,YARD+3.1,-9.2))
 for x in CELLS:
  t.tint(DARK)
  bars(t,Vector3(x-2.8,0.,-10.2),Vector3(x-.6,0.,-10.2),YARD)
  bars(t,Vector3(x+.6,0.,-10.2),Vector3(x+2.8,0.,-10.2),YARD)
  for s in [-1.,1.]:
   t.slab(Vector3(x+s*.6-.05,YARD,-10.25),Vector3(x+s*.6+.05,YARD+2.3,-10.15))
   t.solid_box(Vector3(x+minf(s*.6,s*2.8),YARD,-10.28),Vector3(x+maxf(s*.6,s*2.8),YARD+2.2,-10.12))
  t.clad(OLD_WOOD,Trim.PLANKS,true).slab(Vector3(x-2.5,YARD+.5,-15.4),Vector3(x+.6,YARD+.58,-14.6))
  t.tint(STEEL).tube(Vector3(x+2.1,YARD+.3,-15.),.16,.13,.34,Vector3.ZERO,10)
 # A hut for the guards, and the one where the power comes in.
 t.frame=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(-16.5,YARD,-4.))
 t.hut(6.,4.,0.,2.5,"a39a82",Trim.PLASTER,"6b4232",Trim.IRON,.9,.35)
 t.door(Vector3(.9,0.,2.),Vector3.BACK,.95,2.,"4a3b2c").window(Vector3(-1.3,1.4,2.),Vector3.BACK,1.2,.8).window(Vector3(3.,1.4,0.),Vector3.RIGHT,1.,.8)
 t.solid_box(Vector3(-3.,-.2,-2.),Vector3(3.,2.9,2.))
 t.frame=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(17.6,YARD,-2.))
 t.hut(4.,3.,0.,2.3,"8d8a80",Trim.CONCRETE,"6b4232",Trim.IRON,.6,.3)
 t.solid_box(Vector3(-2.,-.2,-1.5),Vector3(2.,2.6,1.5))
 t.cloth("171918").rod([Vector3(0.,2.5,-1.),Vector3(0.,4.6,-3.4)],.04,5)
 t.frame=Transform3D.IDENTITY
 for p in [[-7.,8.5,.2],[8.,7.,-.3],[14.,10.5,1.4],[-13.,10.,.1]]:
  t.frame=Transform3D(Basis(Vector3.UP,p[2]),Vector3(p[0],YARD,p[1]))
  Forts.row_of_bags(t,Vector3(-1.4,-.05,0.),Vector3(1.4,-.05,0.),5)
  t.solid_box(Vector3(-1.5,-.3,-.2),Vector3(1.5,.95,.2))
  t.frame=Transform3D.IDENTITY

const TOWERS=[[-21.5,-16.],[21.5,-16.],[21.5,15.],[-21.5,15.]]
const CELLS=[-9.2,-3.2,2.8,8.8]

# Hangs in a tower and turns. The lens looks along +z.
func searchlamp(t:Trim):
 t.tint(DARK).tube(Vector3(0.,-.5,0.),.08,.08,.7,Vector3.ZERO,8).tube(Vector3(0.,0.,0.),.24,.42,.55,Vector3(PI*.5,0.,0.),18)
 t.tint("fff6dc",true).tube(Vector3(0.,0.,.285),.37,.37,.03,Vector3(PI*.5,0.,0.),18)

func powerbox(t:Trim):
 t.tint("4f5a56").slab(Vector3(-.5,.35,-.18),Vector3(.5,1.75,.16),.03).tint("5f6b66").slab(Vector3(-.44,.42,.15),Vector3(.44,1.68,.19),.02)
 t.cloth(YELLOW).plate([Vector3(-.17,1.15,.2),Vector3(.17,1.15,.2),Vector3(0.,1.46,.2)],.02,Vector3.BACK)
 t.tint("b8322a").slab(Vector3(.28,.75,.18),Vector3(.36,1.05,.3),.01).tint("7df0a0",true).ball(Vector3(-.3,.62,.2),Vector3(.04,.04,.03),Vector3.ZERO,8)
 t.cloth("171918")
 for x in [-.3,0.,.3]: t.rod([Vector3(x,1.7,0.),Vector3(x,2.4,-.05)],.035,6)
 t.solid_box(Vector3(-.5,0.,-.18),Vector3(.5,1.75,.18))

# ---- The cargo ship ----

func freighter(t:Trim):
 Raiders.ship(t,-30.,28.,5.4,DECK,-2.6,.74,Vector2(1.3,.0),"2f4450","6b2e22","6d6a5e",22)
 t.solid_box(Vector3(-4.9,-2.4,-19.),Vector3(4.9,DECK,27.8)).solid_box(Vector3(-4.,-2.4,-23.),Vector3(4.,DECK,-19.)).solid_box(Vector3(-2.3,-2.4,-27.),Vector3(2.3,DECK,-23.))
 t.cloth("d8d2c4")
 for s in [-1.,1.]: for z in 3: t.slab(Vector3(s*5.36-.03,1.2,-3.+z*2.),Vector3(s*5.36+.03,2.1,-1.8+z*2.))
 # A rail along both sides.
 for s in [-1.,1.]:
  rail(t,Vector3(s*5.,DECK,-16.),Vector3(s*5.,DECK,10.),1.3)
  rail(t,Vector3(s*4.9,DECK,10.),Vector3(s*4.75,DECK,27.4),1.3)
  t.tint(DARK).rod([Vector3(s*3.4,DECK+.3,-25.),Vector3(s*3.8,DECK+.3,-23.)],.1,6)
  # A rope ladder down to the water.
  t.clad(WOOD,Trim.PLANKS)
  for i in 9: t.slab(Vector3(s*5.44-.05,.25+i*.36,7.75),Vector3(s*5.44+.05,.31+i*.36,8.25))
  t.cloth("c9b184").rod([Vector3(s*5.44,DECK+.9,7.78),Vector3(s*5.44,.1,7.78)],.02,4).rod([Vector3(s*5.44,DECK+.9,8.22),Vector3(s*5.44,.1,8.22)],.02,4)
 rail(t,Vector3(-4.7,DECK,27.5),Vector3(4.7,DECK,27.5),1.3)
 # Bow: capstans, an anchor chain and a mast with a lamp.
 for s in [-1.,1.]: t.tint(DARK).tube(Vector3(s*.9,DECK+.35,-23.5),.3,.24,.7,Vector3.ZERO,12).tube(Vector3(s*.9,DECK+.72,-23.5),.36,.36,.1,Vector3.ZERO,12)
 t.tint("c9ccc6").hold(.5,func(): t.rod([Vector3(0.,DECK,-26.),Vector3(0.,DECK+5.5,-26.)],.09,8))
 t.tint("fff0cf",true).ball(Vector3(0.,DECK+5.6,-26.),Vector3.ONE*.14,Vector3.ZERO,8)
 t.solid_box(Vector3(-1.3,DECK,-23.9),Vector3(1.3,DECK+.8,-23.1)).solid_box(Vector3(-.1,DECK,-26.1),Vector3(.1,DECK+5.5,-25.9))
 # The hatch in front is wide enough to land on.
 t.clad("5f6a62",Trim.RUST,true).slab(Vector3(-4.2,DECK,-20.),Vector3(4.2,DECK+.1,-8.)).solid_box(Vector3(-4.2,DECK,-20.),Vector3(4.2,DECK+.1,-8.))
 var at=t.frame
 t.frame=Transform3D(Basis.IDENTITY,Vector3(0.,0.,-14.))
 var mark=Landmarks.new()
 mark.circle(t,DECK+.112,3.5,.2,36,"d8cda4")
 mark.markings(t,DECK+.110,2.5,"e6ddba")
 t.frame=at
 # Cargo: what the papers call farm machines.
 container(t,Vector3(-2.5,DECK,-5.),6.,"8f3b2c")
 container(t,Vector3(.15,DECK,-5.),6.,"44687d")
 container(t,Vector3(-1.2,DECK+2.55,-4.6),6.,"7c6b57")
 container(t,Vector3(-2.5,DECK,3.4),6.,"5f6a4a")
 container(t,Vector3(.15,DECK,3.4),6.,"8f3b2c")
 for i in 3: t.tint("5a5940").tube(Vector3(-1.1+i*1.1,DECK+2.9,6.3),.3,.3,4.6,Vector3(PI*.5,0.,0.),14).tint("8f2f22").tube(Vector3(-1.1+i*1.1,DECK+2.9,3.7),.3,.04,.7,Vector3(-PI*.5,0.,0.),14)
 t.clad(OLD_WOOD,Trim.PLANKS)
 for z in [4.6,7.8]: t.slab(Vector3(-1.7,DECK+2.55,z-.12),Vector3(1.7,DECK+2.7,z+.12))
 t.solid_box(Vector3(-1.5,DECK+2.5,3.6),Vector3(1.5,DECK+3.2,8.7))
 # The house at the stern.
 t.clad("d3ccb9",Trim.RUST)
 wall(t,Vector3(-3.6,DECK,12.),Vector3(3.6,DECK+3.,21.))
 wall(t,Vector3(-3.6,DECK+3.,12.3),Vector3(3.6,BRIDGE-.2,20.))
 t.clad("8f3b2c",Trim.RUST).slab(Vector3(-3.64,DECK+2.7,11.96),Vector3(3.64,DECK+2.95,21.04))
 for s in [-1.,1.]: for i in 3: t.tint(DARK).tube(Vector3(s*3.62,DECK+1.8,13.5+i*2.8),.26,.26,.08,Vector3(0.,0.,PI*.5),14).tint("18323d").tube(Vector3(s*3.65,DECK+1.8,13.5+i*2.8),.19,.19,.08,Vector3(0.,0.,PI*.5),14)
 for x in [-2.1,0.,2.1]: t.window(Vector3(x,DECK+4.5,12.3),Vector3.FORWARD,1.1,.8,"5b5f5a",1)
 t.door(Vector3(0.,DECK,12.),Vector3.FORWARD,1.,2.05,"4c5f58",Trim.RUST)
 var floor_code="6d6a5e"
 t.clad(floor_code,Trim.RUST)
 Sites.flight(t,Vector3(4.35,DECK,12.4),Vector3.BACK,1.3,3.)
 wall(t,Vector3(3.6,DECK+2.85,16.55),Vector3(5.1,DECK+3.,23.))
 wall(t,Vector3(-5.1,DECK+2.85,20.55),Vector3(3.6,DECK+3.,23.))
 Sites.flight(t,Vector3(-4.35,DECK+3.,20.6),Vector3.FORWARD,1.3,3.)
 wall(t,Vector3(-5.1,BRIDGE-.15,12.),Vector3(-3.6,BRIDGE,16.45))
 rail(t,Vector3(5.1,DECK+3.,16.7),Vector3(5.1,DECK+3.,23.))
 rail(t,Vector3(-5.1,DECK+3.,23.),Vector3(5.1,DECK+3.,23.))
 rail(t,Vector3(-5.1,BRIDGE,12.),Vector3(-5.1,BRIDGE,16.3))
 rail(t,Vector3(-5.1,BRIDGE,12.),Vector3(-3.7,BRIDGE,12.))
 t.tint(YELLOW).beam(Vector3(5.02,DECK+1.,12.4),Vector3(5.02,DECK+4.,16.6),.06).beam(Vector3(-5.02,DECK+4.,20.6),Vector3(-5.02,BRIDGE+1.,16.4),.06)
 # Posts under the walkways.
 t.tint("c9c3b0")
 for p in [[5.,17.],[5.,22.8],[-5.,22.8],[-5.,20.8]]: t.beam(Vector3(p[0],DECK,p[1]),Vector3(p[0],DECK+2.9,p[1]),.12)
 for z in [12.2,16.2]: t.beam(Vector3(-5.,BRIDGE-.1,z),Vector3(-3.6,BRIDGE-1.5,z),.1)
 # The bridge: open doorway to the left, glass all around.
 t.clad("d3ccb9",Trim.RUST)
 wall(t,Vector3(-3.6,BRIDGE-.2,11.8),Vector3(3.6,BRIDGE+.05,17.))
 wall(t,Vector3(-3.6,BRIDGE,16.75),Vector3(3.6,BRIDGE+2.5,17.))
 wall(t,Vector3(-3.6,BRIDGE,11.8),Vector3(3.6,BRIDGE+.95,11.95))
 wall(t,Vector3(3.45,BRIDGE,11.8),Vector3(3.6,BRIDGE+.95,17.))
 wall(t,Vector3(-3.6,BRIDGE,11.8),Vector3(-3.45,BRIDGE+.95,13.4))
 wall(t,Vector3(-3.6,BRIDGE,14.7),Vector3(-3.45,BRIDGE+2.5,17.))
 wall(t,Vector3(-3.9,BRIDGE+2.5,11.4),Vector3(3.9,BRIDGE+2.72,17.2))
 t.tint("5b5f5a")
 for x in [-3.52,-1.76,0.,1.76,3.52]: t.slab(Vector3(x-.06,BRIDGE+.95,11.82),Vector3(x+.06,BRIDGE+2.5,11.92))
 for z in [13.4,15.]: t.slab(Vector3(3.47,BRIDGE+.95,z-.06),Vector3(3.57,BRIDGE+2.5,z+.06))
 t.slab(Vector3(-3.57,BRIDGE+.95,13.32),Vector3(-3.47,BRIDGE+2.5,13.44))
 t.tint("59645f").slab(Vector3(-2.8,BRIDGE+.05,12.),Vector3(2.8,BRIDGE+.95,12.6),.03)
 for i in 5: t.tint("2f8f8a" if i%2 else "12242b",i%2==1).box(Vector3(-2.2+i*1.1,BRIDGE+1.0,12.38),Vector3(.7,.04,.34),Vector3(.25,0.,0.))
 t.solid_box(Vector3(-2.8,BRIDGE,12.),Vector3(2.8,BRIDGE+.95,12.6))
 t.tint("fff0cf",true).slab(Vector3(-.6,BRIDGE+2.44,14.6),Vector3(.6,BRIDGE+2.5,14.8))
 # Radar, aerials and the funnel.
 t.tint(STEEL).lattice(Vector3(0.,BRIDGE+2.7,14.5),Vector3(0.,BRIDGE+6.5,14.5),.6,4,.06,.5)
 t.tint("d8cfba").box(Vector3(0.,BRIDGE+6.7,14.5),Vector3(2.4,.22,.2),Vector3(0.,.5,0.),Vector2.ONE,.03).tint("ff5a34",true).ball(Vector3(0.,BRIDGE+7.1,14.5),Vector3.ONE*.13,Vector3.ZERO,8)
 t.clad("2f4450",Trim.RUST).slab(Vector3(-1.4,BRIDGE-.2,17.4),Vector3(1.4,BRIDGE+3.6,19.8),.08).clad("8f3b2c",Trim.RUST).slab(Vector3(-1.45,BRIDGE+2.3,17.35),Vector3(1.45,BRIDGE+3.,19.85)).tint("171918").slab(Vector3(-1.2,BRIDGE+3.6,17.6),Vector3(1.2,BRIDGE+3.9,19.6))
 t.solid_box(Vector3(-1.4,BRIDGE-.2,17.4),Vector3(1.4,BRIDGE+3.9,19.8)).solid_box(Vector3(-.3,BRIDGE+2.7,14.2),Vector3(.3,BRIDGE+6.5,14.8))
 # Lifeboat on the stern deck.
 t.cloth("d8612c").limb([Vector3(0.,DECK+1.1,24.),Vector3(0.,DECK+1.1,24.6),Vector3(0.,DECK+1.1,26.3),Vector3(0.,DECK+1.1,27.)],[.2,.75,.75,.25],12)
 t.solid_box(Vector3(-.75,DECK,24.),Vector3(.75,DECK+1.8,26.9))

func ship_wheel(t:Trim):
 t.tint("46504c").slab(Vector3(-.16,0.,-.16),Vector3(.16,.95,.16),.03)
 var ring=[]
 for i in 19: ring.append(Vector3(cos(TAU*i/18.)*.34,1.05+sin(TAU*i/18.)*.34,.2))
 t.clad(WOOD,Trim.PLANKS).limb(ring,range(19).map(func(_i): return .03),6,Vector3.BACK,false)
 for i in 8: t.beam(Vector3(0.,1.05,.2),Vector3(cos(TAU*i/8.)*.46,1.05+sin(TAU*i/8.)*.46,.2),.035)
 t.tint("c69a3d").tube(Vector3(0.,1.05,.2),.07,.07,.1,Vector3(PI*.5,0.,0.),12)

# ---- The harbor and the boathouse ----

# A quay of planks with a slip on either side. The land lies toward -z.
func berth(t:Trim):
 t.clad(WOOD,Trim.PLANKS,true)
 wall(t,Vector3(-1.5,.75,-14.),Vector3(1.5,1.,10.))
 wall(t,Vector3(-7.5,.75,8.),Vector3(7.5,1.,10.6))
 Sites.flight(t,Vector3(10.3,-1.,9.9),Vector3.LEFT,1.1,2.,1.2)
 t.clad(OLD_WOOD,Trim.PLANKS)
 for z in range(-12,11,4): for s in [-1.,1.]: t.tube(Vector3(s*1.45,-2.,z),.15,.13,6.4,Vector3.ZERO,8)
 for x in [-7.,-4.2,4.2,7.]: for z in [8.2,10.4]: t.tube(Vector3(x,-2.,z),.15,.13,6.4,Vector3.ZERO,8)
 for i in 4: t.cloth("1b1a19").tube(Vector3(1.6 if i%2 else -1.6,.55,-4.+i*3.),.36,.36,.2,Vector3(0.,0.,PI*.5),12)
 for p in [[6.6,9.8],[6.,9.1],[-6.7,9.6]]: t.clad("7d4030",Trim.RUST).tube(Vector3(p[0],1.44,p[1]),.28,.28,.86,Vector3.ZERO,14)
 t.solid_box(Vector3(5.7,1.,8.8),Vector3(6.9,1.9,10.1)).solid_box(Vector3(-7.,1.,9.3),Vector3(-6.4,1.9,9.9))
 t.clad("7d6244",Trim.PLANKS).slab(Vector3(-5.6,1.,8.9),Vector3(-4.4,1.8,9.9),.02).solid_box(Vector3(-5.6,1.,8.9),Vector3(-4.4,1.8,9.9))
 for s in [-1.,1.]: t.clad(OLD_WOOD,Trim.PLANKS).slab(Vector3(s*1.35-.07,1.,-.07),Vector3(s*1.35+.07,3.6,.07)).tint(LAMP,true).ball(Vector3(s*1.35,3.68,0.),Vector3(.13,.17,.13),Vector3.ZERO,8)

# Two long floors of planks with water between them, under one roof. Open toward +z.
func boat_shed(t:Trim):
 t.clad(OLD_WOOD,Trim.PLANKS)
 for s in [-1.,1.]:
  for z in [-6.,-2.,2.,6.]: t.tube(Vector3(s*4.1,-.6,z),.17,.15,7.4,Vector3.ZERO,8)
 for s in [-1.,1.]:
  t.clad(WOOD,Trim.PLANKS,true)
  wall(t,Vector3(minf(s*2.4,s*4.3),.6,-6.4),Vector3(maxf(s*2.4,s*4.3),.85,6.4))
  t.clad("5f6f62",Trim.PLANKS)
  wall(t,Vector3(minf(s*4.15,s*4.35),.2,-6.4),Vector3(maxf(s*4.15,s*4.35),4.,6.4))
  t.plate([Vector3(-4.35,4.,s*6.4),Vector3(4.35,4.,s*6.4),Vector3(0.,6.2,s*6.4)],.16,Vector3(0.,0.,s))
  t.window(Vector3(s*4.35,2.3,0.),Vector3(s,0.,0.),1.5,.9,"d8cfba",1)
 t.clad(WOOD,Trim.PLANKS,true)
 wall(t,Vector3(-4.3,.6,-6.6),Vector3(4.3,.85,-4.4))
 t.clad("5f6f62",Trim.PLANKS)
 wall(t,Vector3(-4.35,.2,-6.5),Vector3(-.7,4.,-6.3))
 wall(t,Vector3(.7,.2,-6.5),Vector3(4.35,4.,-6.3))
 wall(t,Vector3(-.7,2.9,-6.5),Vector3(.7,4.,-6.3))
 wall(t,Vector3(-4.35,3.4,6.3),Vector3(4.35,4.,6.5))
 for s in [-1.,1.]: wall(t,Vector3(minf(s*2.5,s*4.35),.2,6.3),Vector3(maxf(s*2.5,s*4.35),4.,6.5))
 t.clad("7a4a38",Trim.IRON).gable(8.7,12.8,4.,2.2,.5,1,.07)
 t.solid_box(Vector3(-4.8,3.9,-6.9),Vector3(4.8,5.1,6.9)).solid_box(Vector3(-2.2,5.1,-6.9),Vector3(2.2,6.2,6.9))
 # The plank to the shore, lamps, ropes and nets.
 t.clad(WOOD,Trim.PLANKS,true)
 wall(t,Vector3(-.9,.6,-13.),Vector3(.9,.85,-6.5))
 for z in [-3.5,2.5]: t.tint(DARK).rod([Vector3(0.,5.6,z),Vector3(0.,3.7,z)],.02,5).tint(LAMP,true).ball(Vector3(0.,3.6,z),Vector3(.17,.13,.17),Vector3.ZERO,10)
 for s in [-1.,1.]: t.cloth("c9b184").tube(Vector3(s*3.4,.93,-3.+s*2.),.3,.26,.14,Vector3.ZERO,14)
 for i in 3: t.cloth("1b1a19").tube(Vector3(-2.35,.6,-2.+i*2.4),.34,.34,.18,Vector3(0.,0.,PI*.5),12).tube(Vector3(2.35,.6,-2.+i*2.4),.34,.34,.18,Vector3(0.,0.,PI*.5),12)

func shed_gate(t:Trim):
 for i in 10: t.clad(["5f6f62","566558","687868"][i%3],Trim.PLANKS).slab(Vector3(-2.5+i*.5,-3.4,-.05),Vector3(-2.03+i*.5,0.,.05))
 t.clad(OLD_WOOD,Trim.PLANKS).slab(Vector3(-2.48,-.5,.05),Vector3(2.48,-.3,.11)).slab(Vector3(-2.48,-2.9,.05),Vector3(2.48,-2.7,.11))
 t.solid_box(Vector3(-2.5,-3.5,-.1),Vector3(2.5,0.,.1))
