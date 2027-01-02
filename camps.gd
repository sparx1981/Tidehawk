extends RefCounted
# Shapes for the missions of operations.gd: crops, tents, flags, an airfield, the embassy and the palace.
# After a change, bake again: see foundry.gd. Fronts look along +z.
const Trim=preload("res://walls/trim.gd")
const Mason=preload("res://walls/mason.gd")
const Foundry=preload("res://foundry.gd")
const Forts=preload("res://forts.gd")
const SOURCES=["res://forge.gd","res://walls/trim.gd","res://forts.gd","res://camps.gd"]
const KEYS=["crop","stubble","dryshed","dryshed_burnt","flagpole","flag_foe","flag_own","tent","awning","boom","barrier","tower","terminal","carrier",
 "embassy","embassy_wall","embassy_gate","palace","rampart_wall","rampart_tower","rampart_gate","bedroll","hearth","table","ruin","gunrack","gate_bomb"]
const DARK="2c2a28"
const STEEL="6a6f6c"
const WOOD="6f5a3e"
const OLD_WOOD="5b4a37"
const CONCRETE="97938a"
const CANVAS="6b6a48"
const LAMP="ffd890"
static var stock={}

static func catalogue() -> Dictionary: return {"name":"camps","keys":KEYS,"shape":shape,"sources":SOURCES}

static func shape(key:String) -> RefCounted:
 var t=Trim.new()
 load("res://camps.gd").new().call(key,t)
 return t

static func mesh(key:String) -> ArrayMesh:
 if stock.is_empty(): stock=Foundry.supply("camps",SOURCES,KEYS,shape)
 return stock[key]

static func piece(parent:Node3D,key:String,p:Vector3,yaw=0.,far=380.) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh(key)
 node.material_override=Mason.coats()[1]
 node.visibility_range_end=far
 parent.add_child(node)
 node.position=p
 node.rotation.y=yaw
 node.set_meta("piece",key)
 return node

# ---- The harvest ----

# Two rows of duskleaf, 3.2 m square: woody stems, broad leaves and a purple crown.
func crop(t:Trim):
 for i in 8:
  var p=Vector3(-1.2+(i%4)*.8+.13*sin(i*5.),-.3,-.8+1.6*(i/4)+.16*cos(i*3.))
  var tall=1.35+.28*sin(i*2.7)
  var lean=Vector3(.10*sin(i*4.),0.,.10*cos(i*1.9))
  t.cloth("5f5a33").beam(p,p+Vector3.UP*(tall+.3)+lean,.035)
  for k in 9:
   var a=k*2.4+i
   var up=Vector3.UP*(.42+k*.115*tall)
   var out=Vector3(cos(a),0.,sin(a))*(.62-.045*k)
   var root=p+up+lean*.6
   var tip=root+out+Vector3.UP*(.10-.04*k)
   var wide=out.cross(Vector3.UP).normalized()*.19
   t.cloth("4d7a35" if (k+i)%3 else "6a8f3d")
   var middle=root.lerp(tip,.5)+Vector3.UP*.07
   t.face([root,middle+wide,tip,middle-wide],Vector3.UP+out*.3)
  t.cloth("7d4a86").ball(p+Vector3.UP*(tall+.34)+lean,Vector3(.11,.19,.11),Vector3.ZERO,6)
 t.solid_box(Vector3(-.05,-.3,-.05),Vector3(.05,-.2,.05))

func stubble(t:Trim):
 t.cloth("14110f")
 for i in 8:
  var p=Vector3(-1.2+(i%4)*.8+.13*sin(i*5.),-.3,-.8+1.6*(i/4)+.16*cos(i*3.))
  t.beam(p,p+Vector3(.12*sin(i*3.),.55+.18*sin(i*2.),.12*cos(i*3.)),.03)
 t.solid_box(Vector3(-.05,-.3,-.05),Vector3(.05,-.2,.05))

func posts(t:Trim,w:float,d:float,tall:float,nx:int,code:String):
 t.clad(code,Trim.PLANKS)
 for i in nx+1:
  for s in [-1.,1.]: t.slab(Vector3(lerpf(-w,w,i/float(nx))-.08,-1.2,s*d-.08),Vector3(lerpf(-w,w,i/float(nx))+.08,tall,s*d+.08))

# Open on both sides, with the harvest hung up under the roof.
func dryshed(t:Trim):
 posts(t,3.6,1.9,2.5,3,OLD_WOOD)
 t.clad(WOOD,Trim.PLANKS,true)
 for s in [-1.,1.]: t.beam(Vector3(-3.7,2.45,s*1.9),Vector3(3.7,2.45,s*1.9),.14)
 for x in [-3.6,-1.2,1.2,3.6]: t.beam(Vector3(x,2.45,-1.9),Vector3(x,2.45,1.9),.12)
 t.clad("84503a",Trim.IRON).gable(7.2,3.8,2.5,1.05,.5,0,.06)
 for s in [-1.,1.]: t.clad("8d7558",Trim.PLANKS).plate([Vector3(s*3.62,2.4,-1.9),Vector3(s*3.62,2.4,1.9),Vector3(s*3.62,3.5,0.)],.05,Vector3(s,0.,0.))
 for i in 9:
  for z in [-1.,0.,1.]:
   var x=-3.1+i*.78
   t.cloth("5c6b35" if (i+int(z))%3 else "79604a").tube(Vector3(x,1.95,z*1.15),.20,.07,.75,Vector3(PI,0.,0.),7)
 t.tint("c4a36a").slab(Vector3(-2.9,0.,-.5),Vector3(-1.3,.75,.5)).tint("7d4a86").slab(Vector3(-2.8,.75,-.4),Vector3(-1.4,.90,.4),.05)
 for k in 4: t.cloth("9a8a68").ball(Vector3(1.2+k*.62,.30,.3*(k%2)),Vector3(.34,.32,.30),Vector3(0.,k,0.),9)
 t.solid_box(Vector3(-3.8,2.3,-2.3),Vector3(3.8,3.4,2.3)).solid_box(Vector3(-2.9,0.,-.5),Vector3(-1.3,.9,.5)).solid_box(Vector3(.9,0.,-.4),Vector3(3.4,.6,.7))
 for x in [-3.6,-1.2,1.2,3.6]: for s in [-1.9,1.9]: t.solid_box(Vector3(x-.1,-1.,s-.1),Vector3(x+.1,2.5,s+.1))

func dryshed_burnt(t:Trim):
 t.clad("1d1a18",Trim.PLANKS)
 for i in 4:
  for s in [-1.,1.]:
   var x=-3.6+i*2.4
   var tall=.5+1.6*absf(sin(i*2.1+s))
   t.beam(Vector3(x,-1.,s*1.9),Vector3(x+.12*s,tall,s*1.9+.1*sin(i)),.14)
 for i in 5: t.beam(Vector3(-3.+i*1.3,.1,-1.6+.3*i),Vector3(-1.6+i*1.2,.35+.1*(i%2),1.2-.4*i),.12)
 t.clad("3a2a22",Trim.RUST).plate([Vector3(-3.,.1,-1.4),Vector3(.4,.2,-1.6),Vector3(.2,.9,1.),Vector3(-2.8,.35,1.2)],.05,Vector3(0.,1.,.2).normalized())
 t.solid_box(Vector3(-3.,0.,-1.5),Vector3(.3,.6,1.1))

# ---- Camp ----

func flagpole(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-.42,-.6,-.42),Vector3(.42,.22,.42),.03)
 t.tint("c9ccc6").hold(.5,func(): t.rod([Vector3(0.,.2,0.),Vector3(0.,6.6,0.)],.045,8))
 t.tint("c69a3d").ball(Vector3(0.,6.66,0.),Vector3.ONE*.10)
 t.tint(STEEL).box(Vector3(.06,1.2,0.),Vector3(.05,.16,.05))
 t.solid_box(Vector3(-.42,-.6,-.42),Vector3(.42,.22,.42)).solid_box(Vector3(-.06,.2,-.06),Vector3(.06,6.6,.06))

# A flag flies along +x from its rope at the origin. Waves are part of the cut.
const CLOTH=Vector2(2.1,1.3)

static func billow(u:float,v:float) -> Vector3: return Vector3(CLOTH.x*u,-CLOTH.y*v-.10*u*u,.15*sin(u*12.6+v*2.)*u)

# One color of a flag: a shape in shares of the cloth, cut into strips so that it follows the waves on both sides.
func dye(t:Trim,code:String,shape:PackedVector2Array,height:int):
 t.cloth(code)
 var n=14
 for i in n:
  var strip=PackedVector2Array([Vector2(i,-.1)/Vector2(n,1.),Vector2(i+1,-.1)/Vector2(n,1.),Vector2(i+1,1.1)/Vector2(n,1.),Vector2(i,1.1)/Vector2(n,1.)])
  for part in Geometry2D.intersect_polygons(shape,strip):
   var front=Array(part).map(func(p): return billow(p.x,p.y)+Vector3.BACK*.022*height)
   var back=Array(part).map(func(p): return billow(p.x,p.y)+Vector3.FORWARD*.022*height)
   back.reverse()
   t.face(front,Vector3.BACK)
   t.face(back,Vector3.FORWARD)

static func band(top:float,bottom:float) -> PackedVector2Array: return PackedVector2Array([Vector2(0.,top),Vector2(1.,top),Vector2(1.,bottom),Vector2(0.,bottom)])

# The occupiers: black, with a red band and two chevrons.
func flag_foe(t:Trim):
 dye(t,"1c1b1c",band(0.,1.),0)
 dye(t,"a3281f",band(.22,.78),1)
 for x in [.34,.60]:
  # Two halves each, as a chevron is not convex.
  dye(t,"d8d2c4",PackedVector2Array([Vector2(x-.17,0.),Vector2(x-.05,0.),Vector2(x+.12,.5),Vector2(x,.5)]),2)
  dye(t,"d8d2c4",PackedVector2Array([Vector2(x,.5),Vector2(x+.12,.5),Vector2(x-.05,1.),Vector2(x-.17,1.)]),2)

# The island: sea, sand and a rising sun.
func flag_own(t:Trim):
 dye(t,"f1e7cf",band(0.,.68),0)
 dye(t,"1f8a8f",band(.68,1.),0)
 var sun=PackedVector2Array()
 for i in 17: sun.append(Vector2(.5+.17*cos(PI+PI*i/16.),.68+.27*sin(PI+PI*i/16.)))
 dye(t,"f2b63f",sun,1)
 for i in 5:
  var a=PI+PI*(i+.5)/5.
  var far=Vector2(cos(a)*.25,sin(a)*.40)
  var side=Vector2(-sin(a)*.013,cos(a)*.021)
  dye(t,"f2b63f",PackedVector2Array([Vector2(.5,.68)+far*.80-side,Vector2(.5,.68)+far*1.15-side*.4,Vector2(.5,.68)+far*1.15+side*.4,Vector2(.5,.68)+far*.80+side]),1)

func tent(t:Trim):
 var x=1.7
 var z=2.1
 t.clad(CANVAS,Trim.PLASTER)
 for s in [-1.,1.]: t.plate([Vector3(s*x,-.02,-z),Vector3(s*x,-.02,z),Vector3(0.,2.15,z),Vector3(0.,2.15,-z)],.035,Vector3(s*2.15,x,0.).normalized())
 t.plate([Vector3(-x,0.,-z),Vector3(x,0.,-z),Vector3(0.,2.15,-z)],.03,Vector3.FORWARD)
 for s in [-1.,1.]: t.plate([Vector3(s*x,0.,z),Vector3(s*.72,0.,z+.35),Vector3(0.,2.12,z)],.03,Vector3(s*.3,0.,1.).normalized())
 t.clad(WOOD,Trim.PLANKS).slab(Vector3(-.045,0.,z-.1),Vector3(.045,2.3,z)).slab(Vector3(-.045,0.,-z),Vector3(.045,2.3,-z+.1))
 t.cloth("c8bd9a")
 for s in [-1.,1.]:
  for k in [-1.,0.,1.]: t.beam(Vector3(s*x*.55,1.45,k*z*.9),Vector3(s*(x+.9),-.05,k*z*.95),.018)
 # A cot and a box inside.
 t.cloth("4c5a46").slab(Vector3(-1.1,.28,-1.7),Vector3(-.35,.40,.3),.04)
 t.clad(WOOD,Trim.PLANKS).slab(Vector3(.45,0.,-1.6),Vector3(1.05,.42,-1.05))
 t.solid_box(Vector3(-1.3,0.,-2.),Vector3(-.3,1.1,1.9)).solid_box(Vector3(.3,0.,-2.),Vector3(1.3,1.1,1.9)).solid_box(Vector3(-.5,1.2,-2.),Vector3(.5,2.1,1.9))

# A tarpaulin over four crooked poles.
func awning(t:Trim):
 t.clad(WOOD,Trim.PLANKS)
 for p in [Vector3(-1.9,2.2,-1.5),Vector3(1.9,2.3,-1.5),Vector3(-1.9,1.75,1.5),Vector3(1.9,1.8,1.5)]: t.beam(Vector3(p.x,-.6,p.z),p,.07)
 var n=8
 for i in n:
  for j in 6:
   var at=func(a,b): return Vector3(lerpf(-2.2,2.2,a/float(n)),lerpf(2.30,1.72,b/6.)-.26*sin(PI*a/n)*sin(PI*b/6.),lerpf(-1.8,1.8,b/6.))
   var c=[at.call(i,j),at.call(i+1,j),at.call(i+1,j+1),at.call(i,j+1)]
   t.cloth("5d6a4a" if (i+j)%3 else "6d6f4e").face(c,Vector3.UP)
   t.cloth("474f39").face([c[3],c[2],c[1],c[0]],Vector3.DOWN)
 t.solid_box(Vector3(-2.1,1.7,-1.7),Vector3(2.1,2.3,1.7))

func bedroll(t:Trim):
 t.cloth("5a5342").slab(Vector3(-.38,0.,-.95),Vector3(.38,.07,.95),.03).cloth("7a6b4c").tube(Vector3(0.,.13,-.85),.13,.13,.72,Vector3(0.,0.,PI*.5),10)
 t.cloth("42505a").ball(Vector3(.62,.16,-.4),Vector3(.2,.18,.28),Vector3.ZERO,9)
 t.solid_box(Vector3(-.38,0.,-.95),Vector3(.38,.1,.95))

func hearth(t:Trim):
 for i in 9: t.clad("77736a",Trim.STONE).ball(Vector3(cos(i*.698)*.52,.04,sin(i*.698)*.52),Vector3(.15,.11,.13),Vector3(0.,i,0.),7)
 for i in 4: t.clad("241c16",Trim.PLANKS).beam(Vector3(cos(i*1.6)*.36,.02,sin(i*1.6)*.36),Vector3(cos(i*1.6+2.6)*.2,.20,sin(i*1.6+2.6)*.2),.085)
 t.tint("ff7a2e",true).ball(Vector3(0.,.07,0.),Vector3(.16,.05,.16),Vector3.ZERO,7)
 t.tint(DARK).rod([Vector3(-.6,0.,0.),Vector3(0.,1.05,0.),Vector3(.6,0.,0.)],.016,5).tube(Vector3(0.,.52,0.),.14,.17,.2,Vector3.ZERO,12)
 t.solid_box(Vector3(-.5,0.,-.5),Vector3(.5,.4,.5))

func table(t:Trim):
 t.clad(WOOD,Trim.PLANKS,true).slab(Vector3(-1.,.72,-.5),Vector3(1.,.78,.5))
 for x in [-.88,.88]: t.beam(Vector3(x,0.,-.42),Vector3(x,.72,.42),.06).beam(Vector3(x,0.,.42),Vector3(x,.72,-.42),.06)
 t.cloth("d9d0b4").slab(Vector3(-.7,.785,-.35),Vector3(.3,.792,.35)).tint("3c4a4e").slab(Vector3(.45,.78,-.3),Vector3(.85,1.02,.05),.02)
 t.tint(DARK).rod([Vector3(.8,1.,-.25),Vector3(.8,1.6,-.25)],.01,5).cloth("a33a2a").slab(Vector3(-.3,.793,-.1),Vector3(-.1,.797,.12))
 t.solid_box(Vector3(-1.,0.,-.5),Vector3(1.,1.,.5))

func gunrack(t:Trim):
 t.clad(WOOD,Trim.PLANKS).slab(Vector3(-.9,0.,-.15),Vector3(-.82,1.1,.15)).slab(Vector3(.82,0.,-.15),Vector3(.9,1.1,.15)).slab(Vector3(-.9,.95,-.05),Vector3(.9,1.05,.05)).slab(Vector3(-.9,.1,-.15),Vector3(.9,.18,.15))
 for i in 6:
  var x=-.66+i*.26
  t.tint("23262a").beam(Vector3(x,.2,.1),Vector3(x,1.2,-.02),.045).clad("5a4028",Trim.PLANKS).beam(Vector3(x,.19,.11),Vector3(x,.55,.07),.07)
 t.solid_box(Vector3(-.9,0.,-.15),Vector3(.9,1.15,.15))

# Sticks of explosive strapped to a gas bottle, with a clock. The lamp belongs to ops/dam.gd.
func gate_bomb(t:Trim):
 t.clad(WOOD,Trim.PLANKS).slab(Vector3(-.42,.06,-.24),Vector3(.42,.12,.24)).slab(Vector3(-.40,0.,-.22),Vector3(-.30,.06,.22)).slab(Vector3(.30,0.,-.22),Vector3(.40,.06,.22))
 for s in [-1.,1.]: t.tint("3d5a44").tube(Vector3(s*.29,.42,0.),.105,.105,.58,Vector3.ZERO,14).tint("2a3c30").tube(Vector3(s*.29,.74,0.),.06,.095,.07,Vector3.ZERO,14).tint("8a7a46").tube(Vector3(s*.29,.80,0.),.026,.026,.07,Vector3.ZERO,8)
 for k in 9: t.cloth("a8402c" if k%2 else "b5482f").tube(Vector3(-.14+(k%3)*.14,.34+(k/3)*0.,-.10+(k/3)*.10),.046,.046,.42,Vector3.ZERO,10)
 t.cloth("d9c98a")
 for y in [.22,.44]: t.slab(Vector3(-.21,y,-.155),Vector3(.21,y+.035,.155))
 t.tint(DARK).slab(Vector3(-.17,.50,.02),Vector3(.26,.66,.20),.015)
 t.tint("151a18").slab(Vector3(-.14,.545,.195),Vector3(.11,.635,.208))
 for i in 4: t.tint("ff5a30",true).slab(Vector3(-.125+i*.058,.562,.207),Vector3(-.085+i*.058,.618,.211))
 for w in [["b8231c",-.12,-.1],["d8b23a",.02,-.12],["2e6fb0",.14,-.09]]: t.tint(w[0]).beam(Vector3(w[1],.56,.03),Vector3(w[1]*.8,.57,w[2]),.014).beam(Vector3(w[1]*.8,.57,w[2]),Vector3(w[1]*.9,.5,w[2]-.03),.014)
 t.solid_box(Vector3(-.42,0.,-.24),Vector3(.42,.7,.24))

# ---- Checkpoint ----

# The arm stands open, so that traffic passes.
func boom(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-.28,-.6,-.28),Vector3(.28,.9,.28),.03)
 t.tint(DARK).box(Vector3(0.,1.02,0.),Vector3(.3,.32,.24))
 var a=Vector3(0.,1.05,0.)
 var b=Vector3(1.1,5.2,0.)
 for i in 8: t.cloth("b7322a" if i%2 else "e7e1d2").beam(a.lerp(b,i/8.),a.lerp(b,(i+1)/8.),.10)
 t.tint(STEEL).slab(Vector3(-.5,.75,-.16),Vector3(-.2,1.15,.16))
 t.solid_box(Vector3(-.3,-.6,-.3),Vector3(.3,1.3,.3))

func barrier(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE)
 t.slab(Vector3(-1.2,-.3,-.34),Vector3(1.2,.24,.34),.03).slab(Vector3(-1.2,.2,-.17),Vector3(1.2,.92,.17),.03)
 for i in 6: t.cloth("c69a3d" if i%2 else "1a1c1c").slab(Vector3(-1.19+i*.4,.62,-.178),Vector3(-.80+i*.4,.84,.178))
 t.solid_box(Vector3(-1.2,-.3,-.34),Vector3(1.2,.92,.34))

# ---- The airfield ----

func tower(t:Trim):
 t.clad("b9b2a0",Trim.PLASTER).slab(Vector3(-1.9,-2.,-1.9),Vector3(1.9,6.2,1.9))
 t.clad("8d6a50",Trim.PLASTER).slab(Vector3(-1.95,5.2,-1.95),Vector3(1.95,5.7,1.95))
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-2.7,6.2,-2.7),Vector3(2.7,6.5,2.7)).slab(Vector3(-2.5,8.9,-2.5),Vector3(2.5,9.15,2.5))
 for s in [-1.,1.]:
  t.tint("1c3a46").slab(Vector3(-2.05,7.2,s*2.02),Vector3(2.05,8.8,s*2.08)).slab(Vector3(s*2.02,7.2,-2.05),Vector3(s*2.08,8.8,2.05))
  t.clad("d5cdb8",Trim.PLASTER).slab(Vector3(-2.1,6.5,s*2.1-.06),Vector3(2.1,7.25,s*2.1+.06)).slab(Vector3(s*2.1-.06,6.5,-2.1),Vector3(s*2.1+.06,7.25,2.1))
  t.tint("dcd8cc")
  for k in [-2.05,-.7,.7,2.05]: t.slab(Vector3(k-.05,7.2,s*2.1-.05),Vector3(k+.05,8.9,s*2.1+.05)).slab(Vector3(s*2.1-.05,7.2,k-.05),Vector3(s*2.1+.05,8.9,k+.05))
  t.tint(STEEL).railing(Vector3(-2.65,6.5,s*2.65),Vector3(2.65,6.5,s*2.65),.85,.4).railing(Vector3(s*2.65,6.5,-2.65),Vector3(s*2.65,6.5,2.65),.85,.4)
 for y in [1.4,3.6]: for s in [-1.,1.]: t.window(Vector3(s*.9,y,1.9),Vector3.BACK,.8,1.).window(Vector3(1.9,y,s*.8),Vector3.RIGHT,.8,1.)
 t.door(Vector3(0.,0.,1.9),Vector3.BACK,.95,2.,"4c5f58")
 t.tint(DARK).rod([Vector3(1.6,9.1,1.6),Vector3(1.6,11.6,1.6)],.03,6).rod([Vector3(-1.5,9.1,-1.2),Vector3(-1.5,10.8,-1.2)],.03,6).tint("ff4a2e",true).ball(Vector3(1.6,11.65,1.6),Vector3.ONE*.08)
 t.tint("c7c3b5").box(Vector3(-.3,9.9,.2),Vector3(1.9,.5,.16),Vector3(0.,.5,0.)).tint(DARK).rod([Vector3(-.3,9.1,.2),Vector3(-.3,9.7,.2)],.07,8)
 t.solid_box(Vector3(-1.95,-2.,-1.95),Vector3(1.95,6.2,1.95)).solid_box(Vector3(-2.7,6.2,-2.7),Vector3(2.7,9.15,2.7))

func terminal(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-6.2,-1.5,-3.2),Vector3(6.2,.16,4.4))
 t.clad("c9bfa4",Trim.PLASTER).slab(Vector3(-5.8,.1,-2.9),Vector3(5.8,3.3,2.4))
 t.clad("7f9a94",Trim.PLASTER).slab(Vector3(-5.85,.1,-2.95),Vector3(5.85,.75,2.45))
 t.clad("8a8d88",Trim.IRON).slab(Vector3(-6.3,3.3,-3.3),Vector3(6.3,3.48,4.2))
 for i in 4: t.tint("d8d4c6").slab(Vector3(-5.7+i*3.8-.07,.1,3.9),Vector3(-5.7+i*3.8+.07,3.3,4.04))
 for i in 5: if i!=2: t.window(Vector3(-4.5+i*2.25,1.85,2.4),Vector3.BACK,1.5,1.2,"dcd8cc",2)
 t.door(Vector3(0.,.1,2.4),Vector3.BACK,1.5,2.2,"3c5f66")
 for s in [-1.,1.]: t.window(Vector3(s*5.8,1.85,0.),Vector3(s,0.,0.),1.6,1.,"dcd8cc",1)
 t.tint("28525c").slab(Vector3(-2.2,3.55,3.9),Vector3(2.2,4.25,4.)).tint("efe9d8")
 for i in 7: t.slab(Vector3(-1.8+i*.52,3.72,4.),Vector3(-1.46+i*.52,4.08,4.03))
 for s in [-3.6,3.6]: t.clad(WOOD,Trim.PLANKS,true).slab(Vector3(s-.8,.5,3.),Vector3(s+.8,.58,3.4)).tint(DARK).slab(Vector3(s-.7,.16,3.1),Vector3(s-.6,.5,3.3)).slab(Vector3(s+.6,.16,3.1),Vector3(s+.7,.5,3.3))
 t.solid_box(Vector3(-5.8,-1.,-2.9),Vector3(5.8,3.48,2.4)).solid_box(Vector3(-6.3,3.3,-3.3),Vector3(6.3,3.5,4.2))

# A tired twin-engined freighter on its own wheels. The nose looks along -z.
func carrier(t:Trim):
 var skin="a8aca2"
 var hull=[Vector3(0.,1.75,-6.2),Vector3(0.,1.85,-5.6),Vector3(0.,2.0,-4.4),Vector3(0.,2.05,-2.),Vector3(0.,2.05,1.6),Vector3(0.,2.45,4.4),Vector3(0.,2.95,6.4)]
 t.tint(skin).limb(hull,[.12,.62,1.05,1.2,1.2,.78,.22],16,Vector3.RIGHT)
 t.tint("4f5b3c").limb([Vector3(0.,1.98,-3.),Vector3(0.,1.99,-2.4)],[1.19,1.215],16,Vector3.RIGHT)
 t.tint("17272f").box(Vector3(0.,2.68,-4.75),Vector3(1.1,.42,.8),Vector3(.5,0.,0.),Vector2(.8,1.),.06)
 for s in [-1.,1.]:
  for i in 5: t.tint("17272f").ball(Vector3(s*1.14,2.35,-2.8+i*.95),Vector3(.07,.16,.16),Vector3.ZERO,8)
  # Wings on top, engines under them.
  t.tint(skin).plate([Vector3(0.,3.28,-1.5),Vector3(s*7.4,3.52,-.8),Vector3(s*7.4,3.52,.3),Vector3(0.,3.28,.9)],.20,Vector3.UP)
  t.tint("c2512f").plate([Vector3(s*6.6,3.54,-.88),Vector3(s*7.45,3.55,-.8),Vector3(s*7.45,3.55,.3),Vector3(s*6.6,3.54,.41)],.24,Vector3.UP)
  t.tint("8f948b").limb([Vector3(s*2.9,3.,-2.5),Vector3(s*2.9,3.05,-1.9),Vector3(s*2.9,3.1,.2),Vector3(s*2.9,3.2,1.3)],[.30,.44,.42,.12],12,Vector3.RIGHT)
  t.tint(DARK).tube(Vector3(s*2.9,3.,-2.62),.11,.05,.26,Vector3(-PI*.5,0.,0.),10)
  for k in 3: t.box(Vector3(s*2.9,3.,-2.66)+Vector3(sin(k*TAU/3.+.4),cos(k*TAU/3.+.4),0.)*.62,Vector3(.14,1.2,.04),Vector3(0.,0.,-(k*TAU/3.+.4)))
  t.tint(skin).plate([Vector3(0.,3.05,5.3),Vector3(s*2.6,3.12,5.9),Vector3(s*2.6,3.12,6.6),Vector3(0.,3.05,6.7)],.10,Vector3.UP)
  t.tint("3a3d3a").beam(Vector3(s*1.05,1.3,.1),Vector3(s*1.35,.5,.1),.14)
  t.cloth("191a1a").tube(Vector3(s*1.38,.42,.1),.42,.42,.28,Vector3(0.,0.,PI*.5),14)
 t.tint("c2512f").plate([Vector3(0.,2.9,4.9),Vector3(0.,5.2,6.3),Vector3(0.,5.2,7.1),Vector3(0.,2.95,6.8)],.12,Vector3.RIGHT)
 t.tint("3a3d3a").beam(Vector3(0.,1.1,-4.7),Vector3(0.,.4,-4.7),.11).cloth("191a1a").tube(Vector3(0.,.32,-4.7),.32,.32,.2,Vector3(0.,0.,PI*.5),12)
 t.solid_box(Vector3(-1.2,.8,-5.8),Vector3(1.2,3.2,5.)).solid_box(Vector3(-7.4,3.2,-1.5),Vector3(7.4,3.6,1.)).solid_box(Vector3(-.2,2.9,5.),Vector3(.2,5.,7.))

# ---- The embassy ----

func embassy(t:Trim):
 var wall="e4d9bd"
 t.clad("a59c88",Trim.STONE).slab(Vector3(-6.4,-2.,-4.4),Vector3(6.4,.62,4.4))
 t.clad(wall,Trim.PLASTER).slab(Vector3(-6.,.6,-4.),Vector3(6.,7.1,4.))
 t.clad("c9bb98",Trim.PLASTER).slab(Vector3(-6.14,3.75,-4.14),Vector3(6.14,3.98,4.14)).slab(Vector3(-6.3,7.,-4.3),Vector3(6.3,7.3,4.3))
 t.clad("9c5238",Trim.TILES).hip(12.,8.,7.3,1.9,.5)
 t.caps(12.,8.,7.3,1.9,.5)
 for y in [2.25,5.45]:
  for i in 5: if y>3. or i!=2: t.window(Vector3(-4.6+i*2.3,y,4.),Vector3.BACK,.95,1.55,"5d4632",1)
  for i in 4: t.window(Vector3(-4.2+i*2.8,y,-4.),Vector3.FORWARD,.95,1.5,"5d4632",1)
  for s in [-1.,1.]: for z in [-2.,0.,2.]: t.window(Vector3(s*6.,y,z),Vector3(s,0.,0.),.95,1.5,"5d4632",1)
 # The porch: six steps, four columns and a balcony.
 t.clad("b8ae97",Trim.STONE).slab(Vector3(-2.9,-2.,4.),Vector3(2.9,.62,6.1))
 t.steps(Vector3(0.,-.1,7.5),Vector3.FORWARD,3.4,4,.18,.35)
 for x in [-2.5,-1.1,1.1,2.5]:
  t.clad("efe7d2",Trim.PLASTER).tube(Vector3(x,2.18,5.7),.21,.17,2.8,Vector3.ZERO,14).slab(Vector3(x-.29,.62,5.41),Vector3(x+.29,.80,5.99)).slab(Vector3(x-.27,3.5,5.43),Vector3(x+.27,3.68,5.97))
 t.slab(Vector3(-2.95,3.66,4.),Vector3(2.95,3.95,6.15))
 t.tint(DARK).railing(Vector3(-2.85,3.95,6.05),Vector3(2.85,3.95,6.05),.9,.2)
 for s in [-1.,1.]: t.railing(Vector3(s*2.85,3.95,4.1),Vector3(s*2.85,3.95,6.05),.9,.2)
 t.door(Vector3(0.,.62,4.),Vector3.BACK,1.5,2.45,"5a3f2a").door(Vector3(0.,3.97,4.),Vector3.BACK,1.1,2.2,"5a3f2a")
 t.tint(LAMP,true).ball(Vector3(0.,3.42,5.),Vector3(.15,.18,.15),Vector3.ZERO,10)
 # A plaque with a sun, and a mast leaning over the door.
 t.tint("c69a3d").tube(Vector3(0.,6.55,4.03),.32,.32,.06,Vector3(PI*.5,0.,0.),18)
 t.tint("dcd8cc").rod([Vector3(0.,4.9,6.05),Vector3(0.,6.9,7.3)],.035,7)
 t.solid_box(Vector3(-6.3,-2.,-4.3),Vector3(6.3,9.1,4.3)).solid_box(Vector3(-2.95,-2.,4.),Vector3(2.95,.62,6.15)).solid_box(Vector3(-2.95,3.66,4.),Vector3(2.95,4.85,6.15)).solid_box(Vector3(-1.7,-1.,6.1),Vector3(1.7,.26,7.5))
 for x in [-2.5,-1.1,1.1,2.5]: t.solid_box(Vector3(x-.25,.6,5.45),Vector3(x+.25,3.7,5.95))

func embassy_wall(t:Trim):
 t.clad("d8ccae",Trim.PLASTER).slab(Vector3(-2.,-1.5,-.16),Vector3(2.,.95,.16)).clad("b8ae97",Trim.STONE).slab(Vector3(-2.02,.95,-.21),Vector3(2.02,1.05,.21))
 t.clad("d8ccae",Trim.PLASTER).slab(Vector3(-2.02,-1.5,-.24),Vector3(-1.62,2.25,.24)).clad("b8ae97",Trim.STONE).slab(Vector3(-2.08,2.25,-.3),Vector3(-1.56,2.38,.3))
 t.tint("24282a").railing(Vector3(-1.62,1.05,0.),Vector3(2.,1.05,0.),1.05,.2,.022)
 t.solid_box(Vector3(-2.,-1.5,-.2),Vector3(2.,2.1,.2))

func embassy_gate(t:Trim):
 for s in [-1.,1.]:
  t.clad("d8ccae",Trim.PLASTER).slab(Vector3(s*2.1-.3,-1.5,-.3),Vector3(s*2.1+.3,2.6,.3)).clad("b8ae97",Trim.STONE).slab(Vector3(s*2.1-.38,2.6,-.38),Vector3(s*2.1+.38,2.76,.38))
  t.tint(LAMP,true).ball(Vector3(s*2.1,2.98,0.),Vector3(.15,.18,.15),Vector3.ZERO,10)
  t.tint("24282a").railing(Vector3(s*1.75,.1,-.1),Vector3(s*1.55,.1,-1.75),2.1,.2,.025)
  t.solid_box(Vector3(s*2.1-.3,-1.5,-.3),Vector3(s*2.1+.3,2.7,.3))

# ---- The palace ----

func palace(t:Trim):
 var wall="d9c7a2"
 var band="a8402c"
 t.clad("8f887a",Trim.STONE).slab(Vector3(-9.6,-3.,-6.6),Vector3(9.6,.9,6.6))
 t.clad(wall,Trim.PLASTER).slab(Vector3(-9.,.8,-6.),Vector3(9.,6.6,5.))
 t.slab(Vector3(-4.,6.4,-5.),Vector3(4.,10.2,3.6))
 for s in [-1.,1.]:
  t.clad(wall,Trim.PLASTER).slab(Vector3(s*9.2-1.7,-3.,2.9),Vector3(s*9.2+1.7,9.6,6.3))
  t.clad(band,Trim.PLASTER).slab(Vector3(s*9.2-1.78,8.7,2.82),Vector3(s*9.2+1.78,9.,6.38))
  for k in 4:
   var q=Vector2(-1.35+k*.9,1.65)
   t.clad(wall,Trim.PLASTER).slab(Vector3(s*9.2+q.x-.25,9.6,6.02),Vector3(s*9.2+q.x+.25,10.15,6.3)).slab(Vector3(s*9.2+q.x-.25,9.6,2.9),Vector3(s*9.2+q.x+.25,10.15,3.18))
  for y in [2.6,5.4,7.6]: t.window(Vector3(s*9.2,y,6.3),Vector3.BACK,.7,1.3,"4c3a2b",1)
 t.clad(band,Trim.PLASTER).slab(Vector3(-9.1,5.9,-6.1),Vector3(9.1,6.15,5.1)).slab(Vector3(-4.1,9.5,-5.1),Vector3(4.1,9.75,3.7))
 t.clad("8f887a",Trim.STONE).slab(Vector3(-9.2,6.6,-6.2),Vector3(9.2,6.85,5.2))
 for i in 15: t.clad(wall,Trim.PLASTER).slab(Vector3(-8.6+i*1.22,6.85,4.85),Vector3(-8.1+i*1.22,7.35,5.15))
 t.clad("9c5238",Trim.TILES).hip(8.,8.6,10.2,1.8,.5)
 t.tint("c69a3d").ball(Vector3(0.,12.3,-.7),Vector3(.5,.55,.5),Vector3.ZERO,14)
 for x in [-6.,-4.2,4.2,6.]: for y in [2.4,4.7]: t.window(Vector3(x,y,5.),Vector3.BACK,.95,1.4,"4c3a2b",1)
 for x in [-2.6,0.,2.6]: t.window(Vector3(x,8.2,3.6),Vector3.BACK,1.1,1.6,"4c3a2b",1)
 for x in range(-7,8,3): for y in [2.4,4.7]: t.window(Vector3(x,y,-6.),Vector3.FORWARD,.95,1.4,"4c3a2b",1)
 for s in [-1.,1.]: for z in [-3.6,-.6]: for y in [2.4,4.7]: t.window(Vector3(s*9.,y,z),Vector3(s,0.,0.),.95,1.4,"4c3a2b",1)
 # Columns, a red carpet on wide steps, and a balcony to shout from.
 t.clad("b8ae97",Trim.STONE).slab(Vector3(-4.,-3.,5.),Vector3(4.,.9,7.6)).steps(Vector3(0.,-.2,9.9),Vector3.FORWARD,6.,6,.18,.38)
 t.cloth("8e2320").slab(Vector3(-1.,.9,5.),Vector3(1.,.915,7.6))
 for i in 6: t.slab(Vector3(-1.,-.2+.18*(i+1),9.9-.38*(i+1)),Vector3(1.,-.2+.18*(i+1)+.014,9.9-.38*i))
 for x in [-3.5,-1.6,1.6,3.5]: t.clad("efe3c8",Trim.PLASTER).tube(Vector3(x,2.85,7.1),.30,.24,3.9,Vector3.ZERO,14).slab(Vector3(x-.4,.9,6.7),Vector3(x+.4,1.12,7.5)).slab(Vector3(x-.38,4.7,6.72),Vector3(x+.38,4.9,7.48))
 t.slab(Vector3(-4.1,4.88,5.),Vector3(4.1,5.25,7.7))
 t.tint(DARK).railing(Vector3(-4.,5.25,7.6),Vector3(4.,5.25,7.6),.95,.22)
 t.door(Vector3(0.,.9,5.),Vector3.BACK,2.1,3.,"4a2f1f").door(Vector3(0.,5.27,5.),Vector3.BACK,1.3,2.4,"4a2f1f")
 for s in [-1.,1.]:
  t.cloth("a3281f").slab(Vector3(s*6.9-.55,2.,5.06),Vector3(s*6.9+.55,5.8,5.1)).cloth("1c1b1c").slab(Vector3(s*6.9-.55,3.3,5.07),Vector3(s*6.9+.55,4.5,5.115))
  t.tint(LAMP,true).ball(Vector3(s*1.25,3.1,5.15),Vector3(.14,.2,.14),Vector3.ZERO,10)
 t.solid_box(Vector3(-9.,-3.,-6.),Vector3(9.,7.,5.)).solid_box(Vector3(-4.,6.4,-5.),Vector3(4.,11.8,3.6)).solid_box(Vector3(-4.,-3.,5.),Vector3(4.,.9,7.6)).solid_box(Vector3(-4.1,4.88,5.),Vector3(4.1,6.1,7.7))
 for s in [-1.,1.]: t.solid_box(Vector3(s*9.2-1.7,-3.,2.9),Vector3(s*9.2+1.7,10.1,6.3))
 for k in 3: t.solid_box(Vector3(-3.,-1.,7.6),Vector3(3.,.9-(k+1)*.34,8.35+k*.76))
 for x in [-3.5,-1.6,1.6,3.5]: t.solid_box(Vector3(x-.32,.9,6.78),Vector3(x+.32,4.9,7.42))

func rampart_wall(t:Trim):
 t.clad("a89c84",Trim.STONE).slab(Vector3(-3.,-2.5,-.45),Vector3(3.,3.,.45)).slab(Vector3(-3.,2.9,-.62),Vector3(3.,3.15,.62))
 for i in 5: t.slab(Vector3(-2.85+i*1.25,3.15,.18),Vector3(-2.15+i*1.25,3.75,.55))
 t.solid_box(Vector3(-3.,-2.5,-.5),Vector3(3.,3.4,.5))

func rampart_tower(t:Trim):
 t.clad("9f937b",Trim.STONE).tube(Vector3(0.,1.25,0.),1.75,1.5,7.5,Vector3.ZERO,18)
 t.clad("b0a58c",Trim.STONE).tube(Vector3(0.,5.15,0.),1.7,1.85,.5,Vector3.ZERO,18)
 for i in 8: t.box(Vector3(cos(i*PI*.25)*1.6,5.7,sin(i*PI*.25)*1.6),Vector3(.32,.65,.62),Vector3(0.,-i*PI*.25,0.))
 t.tint(DARK).box(Vector3(0.,3.2,1.58),Vector3(.18,.8,.2)).box(Vector3(1.58,3.2,0.),Vector3(.2,.8,.18))
 t.solid_box(Vector3(-1.4,-2.5,-1.4),Vector3(1.4,5.4,1.4))

func rampart_gate(t:Trim):
 for s in [-1.,1.]: t.clad("a89c84",Trim.STONE).slab(Vector3(s*2.6-.7,-2.5,-.7),Vector3(s*2.6+.7,4.3,.7)).solid_box(Vector3(s*2.6-.7,-2.5,-.7),Vector3(s*2.6+.7,4.3,.7))
 t.slab(Vector3(-3.3,3.6,-.7),Vector3(3.3,4.6,.7)).solid_box(Vector3(-3.3,3.6,-.7),Vector3(3.3,4.6,.7))
 t.cloth("a3281f").slab(Vector3(-.7,2.2,.71),Vector3(.7,4.3,.74)).cloth("d8d2c4").slab(Vector3(-.3,2.9,.74),Vector3(.3,3.5,.755))
 for s in [-1.,1.]: t.clad(OLD_WOOD,Trim.PLANKS).slab(Vector3(s*1.9-.08,0.,-2.3),Vector3(s*1.9+.08,3.4,-.6)).solid_box(Vector3(s*1.9-.1,0.,-2.3),Vector3(s*1.9+.1,3.4,-.6))

# Broken walls of a house that burnt, for hideouts.
func ruin(t:Trim):
 t.clad("8b8069",Trim.PLASTER)
 for w in [[-2.6,-2.,-2.6,2.,2.1],[-2.6,-2.,1.,-2.,1.6],[2.4,-.6,2.4,2.,1.2]]:
  var a=Vector3(w[0],0.,w[1])
  var b=Vector3(w[2],0.,w[3])
  for i in 4:
   var p=a.lerp(b,i/4.)
   var q=a.lerp(b,(i+1)/4.)
   var top:float=w[4]*(1.-.22*(i%3))
   t.clad("8b8069" if i%2 else "9a7358",Trim.PLASTER if i%2 else Trim.BRICK).slab(Vector3(minf(p.x,q.x)-.12,-1.,minf(p.z,q.z)-.12),Vector3(maxf(p.x,q.x)+.12,top,maxf(p.z,q.z)+.12))
  t.solid_box(Vector3(minf(a.x,b.x)-.12,-1.,minf(a.z,b.z)-.12),Vector3(maxf(a.x,b.x)+.12,w[4]*.8,maxf(a.z,b.z)+.12))
 t.clad("2a221c",Trim.PLANKS).beam(Vector3(-2.4,1.9,-1.),Vector3(2.,.2,.9),.14).beam(Vector3(-2.4,1.5,.8),Vector3(1.2,.1,1.5),.12)
