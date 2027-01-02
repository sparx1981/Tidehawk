extends RefCounted
# Machines that missions ask the player to destroy. hostiles.gd says how much each one takes.
const Trim=preload("res://walls/trim.gd")
const Stores=preload("res://stores.gd")
const DARK="2c2a28"
const STEEL="6a6f6c"
const CONCRETE="97938a"

# The top of an air shaft: thick walls, louvres that take a hit, and a lamp that shows it works.
static func vent(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-1.35,-1.1,-1.35),Vector3(1.35,.22,1.35),.03)
 t.clad("8d8a80",Trim.CONCRETE)
 for x in [-1.,1.]: for z in [-1.,1.]: t.slab(Vector3(x-.2,.2,z-.2),Vector3(x+.2,1.75,z+.2),.02)
 t.cloth("0d0e0e").slab(Vector3(-.95,.2,-.95),Vector3(.95,1.7,.95))
 for side in 4:
  Stores.at(t,Vector3.ZERO,side*PI*.5,func():
   for i in 6: t.clad("7c6b57" if i%3 else "84503a",Trim.RUST).box(Vector3(0.,.42+i*.22,1.0),Vector3(1.62,.05,.24),Vector3(.55,0.,0.),Vector2.ONE,0.))
 t.clad(CONCRETE,Trim.CONCRETE).box(Vector3(0.,1.9,0.),Vector3(2.7,.34,2.7),Vector3.ZERO,Vector2(.86,.86),.04)
 t.tint(DARK).tube(Vector3(0.,2.15,0.),.14,.12,.2,Vector3.ZERO,10).tint("ff3a1e",true).ball(Vector3(0.,2.32,0.),Vector3(.11,.13,.11),Vector3.ZERO,10)
 t.cloth("c99a2e").slab(Vector3(-1.2,1.76,1.17),Vector3(1.2,1.86,1.30))

static func generator(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-2.1,-1.,-1.3),Vector3(2.1,.14,1.3),.03)
 t.tint("4f5a40").slab(Vector3(-1.8,.2,-.85),Vector3(1.,1.9,.85),.06).tint("47523a").slab(Vector3(-1.86,1.86,-.92),Vector3(1.06,2.02,.92),.03)
 t.tint(DARK)
 for s in [-1.,1.]: for i in 10: t.box(Vector3(-1.1,.6+i*.11,s*.86),Vector3(1.1,.05,.03),Vector3(.5*s,0.,0.),Vector2.ONE,0.)
 for s in [-1.,1.]: t.cloth("c99a2e").plate([Vector3(.15,1.1,s*.865),Vector3(.65,1.1,s*.865),Vector3(.4,1.54,s*.865)],.02,Vector3(0.,0.,s)).tint(DARK)
 t.clad("7c5a44",Trim.RUST).rod([Vector3(-.9,2.,0.),Vector3(-.9,2.9,0.),Vector3(-1.1,3.1,0.)],.13,10)
 t.tint("8f3b2c").tube(Vector3(1.55,.85,0.),.55,.55,1.7,Vector3(PI*.5,0.,0.),18).tint(DARK).slab(Vector3(1.1,.14,-.7),Vector3(2.,.4,-.5)).slab(Vector3(1.1,.14,.5),Vector3(2.,.4,.7))
 t.tint("7df0a0",true).ball(Vector3(.85,1.65,.87),Vector3(.05,.05,.03),Vector3.ZERO,8)
 t.cloth("171918").rod([Vector3(-1.8,.9,.3),Vector3(-2.3,.2,.5),Vector3(-3.2,.04,.8)],.06,6)

# The plant that breaks the rock: a hopper on legs, a drum, a walkway and a chute.
static func crusher(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-3.6,-1.6,-3.),Vector3(3.6,.25,3.),.03)
 t.clad("7c5a44",Trim.RUST)
 for x in [-2.8,2.8]: for z in [-2.2,2.2]: t.beam(Vector3(x,.2,z),Vector3(x,4.4,z),.3)
 for z in [-2.2,2.2]: t.beam(Vector3(-2.8,.3,z),Vector3(2.8,4.2,z),.15).beam(Vector3(2.8,.3,z),Vector3(-2.8,4.2,z),.15)
 t.clad("b0852c",Trim.RUST).slab(Vector3(-3.2,4.3,-2.6),Vector3(3.2,4.55,2.6))
 # Hopper: wide above, narrow below.
 t.clad("84503a",Trim.IRON).solid([Vector3(-1.2,4.5,-1.1),Vector3(1.2,4.5,-1.1),Vector3(1.2,4.5,1.1),Vector3(-1.2,4.5,1.1),Vector3(-2.9,7.,-2.3),Vector3(2.9,7.,-2.3),Vector3(2.9,7.,2.3),Vector3(-2.9,7.,2.3)],[[0,1,2,3],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7],[4,5,6,7]],.05)
 for i in 12: t.clad("8a7a62" if i%3 else "a8893f",Trim.STONE).ball(Vector3(-2.+(i%4)*1.3,7.,-1.5+(i/4)*1.5),Vector3(.75,.5,.8),Vector3(0.,i,0.),8)
 t.tint("4f6a72").tube(Vector3(0.,2.5,0.),1.35,1.35,3.9,Vector3(0.,0.,PI*.5),24).tint(DARK)
 for x in [-1.9,1.9]: t.tube(Vector3(x,2.5,0.),1.5,1.5,.22,Vector3(0.,0.,PI*.5),24)
 t.tint(STEEL).tube(Vector3(2.5,2.5,0.),.3,.3,.9,Vector3(0.,0.,PI*.5),14).tint("8f3b2c").slab(Vector3(2.9,1.2,-.7),Vector3(3.5,2.4,.7),.05)
 t.clad("7c6b57",Trim.RUST).plate([Vector3(-1.,.9,1.3),Vector3(1.,.9,1.3),Vector3(.8,.4,3.4),Vector3(-.8,.4,3.4)],.08,Vector3(0.,.97,.2).normalized())
 t.tint("c99a2e").railing(Vector3(-3.15,4.55,2.55),Vector3(3.15,4.55,2.55),.9,.9).railing(Vector3(-3.15,4.55,-2.55),Vector3(3.15,4.55,-2.55),.9,.9)
 t.tint("ffcf5e",true).ball(Vector3(-3.1,5.7,2.5),Vector3(.1,.12,.1),Vector3.ZERO,8)

# Nine metres of belt that climbs along -z.
static func conveyor(t:Trim):
 var low=Vector3(0.,.9,4.2)
 var high=Vector3(0.,3.9,-4.2)
 t.clad("7c5a44",Trim.RUST)
 for s in [-.55,.55]: t.beam(low+Vector3.RIGHT*s,high+Vector3.RIGHT*s,.12,.34)
 for z in [3.,0.,-3.]:
  var y=lerpf(.9,3.9,(4.2-z)/8.4)
  for s in [-1.,1.]: t.beam(Vector3(s*.95,-.9,z),Vector3(s*.5,y-.1,z),.14)
  t.beam(Vector3(-.8,y*.45,z),Vector3(.8,y*.45,z),.1)
 t.cloth("1d1c1b").beam(low+Vector3.UP*.16,high+Vector3.UP*.16,.92,.06)
 for i in 15: t.clad("8a7a62" if i%4 else "a8893f",Trim.STONE).ball(low.lerp(high,(i+.5)/15.)+Vector3(.22*sin(i*2.3),.27,0.),Vector3(.2,.15,.2),Vector3(0.,i,0.),7)
 for p in [low,high]: t.tint(DARK).tube(p+Vector3.UP*.05,.24,.24,1.1,Vector3(0.,0.,PI*.5),14)
 t.tint("8f3b2c").slab(Vector3(.6,3.5,-4.2),Vector3(1.2,4.1,-3.4),.04)
