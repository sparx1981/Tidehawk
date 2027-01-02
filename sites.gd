extends RefCounted
# Shapes for the large places on land: the missile silo, the lost temple, the gold mine and the beach hotel.
# After a change, bake again: see foundry.gd. Fronts look along +z.
const Trim=preload("res://walls/trim.gd")
const Mason=preload("res://walls/mason.gd")
const Foundry=preload("res://foundry.gd")
const Forts=preload("res://forts.gd")
const SOURCES=["res://forge.gd","res://walls/trim.gd","res://forts.gd","res://sites.gd"]
const KEYS=["silo_collar","silo_lid","silo_missile","silo_bunker","silo_door","console",
 "temple","temple_door","tablet","glyph_sun","glyph_moon","glyph_fish","glyph_bird","sign_stone","idol","idol_altar","old_column","stone_head",
 "headframe","mine_mouth","minecart","ore_heap","mine_rail",
 "hotel","bungalow","pool","lounger","beach_bar","hideaway","hideaway_door"]
const DARK="2c2a28"
const STEEL="6a6f6c"
const WOOD="6f5a3e"
const OLD_WOOD="5b4a37"
const CONCRETE="97938a"
const STONE="8f8a78"
const MOSS="6f7556"
const GOLD="e0a935"
const LAMP="ffd890"
static var stock={}

static func catalogue() -> Dictionary: return {"name":"sites","keys":KEYS,"shape":shape,"sources":SOURCES}

static func shape(key:String) -> RefCounted:
 var t=Trim.new()
 load("res://sites.gd").new().call(key,t)
 return t

static func mesh(key:String) -> ArrayMesh:
 if stock.is_empty(): stock=Foundry.supply("sites",SOURCES,KEYS,shape)
 return stock[key]

static func piece(parent:Node3D,key:String,p:Vector3,yaw=0.,far=460.) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh(key)
 node.material_override=Mason.coats()[1]
 node.visibility_range_end=far
 parent.add_child(node)
 node.position=p
 node.rotation.y=yaw
 node.set_meta("piece",key)
 return node

# ---- Shared ----

# A wall that is there to be seen and to stop you.
static func wall(t:Trim,a:Vector3,b:Vector3): t.slab(a,b).solid_box(a,b)

# Steps along x or z. They look finer than they are: a boot takes half a metre at once.
static func flight(t:Trim,foot:Vector3,way:Vector3,wide:float,rise:float,deep=-1.):
 var n=ceili(rise/.5)
 var up=rise/n
 var side=Vector3(way.z,0.,way.x).abs()*wide*.5
 for i in n*2:
  var a=foot+way*i*.35-side+Vector3.UP*(up*.5*i-.16 if deep<0. else -deep)
  var b=foot+way*(n*.7 if deep>0. else (i+1)*.35+.06)+side+Vector3.UP*up*.5*(i+1)
  t.slab(a.min(b),a.max(b))
 for i in n:
  var a=foot+way*i*.7-side+Vector3.UP*(up*i-.1 if deep<0. else -deep)
  var b=foot+way*(n*.7 if deep>0. else (i+1)*.7)+side+Vector3.UP*up*(i+1)
  t.solid_box(a.min(b),a.max(b))

# ---- The missile silo ----

func silo_collar(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).tube(Vector3(0.,-.75,0.),8.2,8.0,1.8,Vector3.ZERO,36)
 # Worn hazard stripes around the edge.
 for i in 36:
  var a=TAU*i/36.
  var b=TAU*(i+.55)/36.
  t.cloth("c99a2e").face([Vector3(cos(a)*7.1,.158,sin(a)*7.1),Vector3(cos(b)*7.1,.158,sin(b)*7.1),Vector3(cos(b)*7.7,.158,sin(b)*7.7),Vector3(cos(a)*7.7,.158,sin(a)*7.7)],Vector3.UP)
 # The collar: a thick ring with buttresses.
 for i in 24:
  var a=TAU*i/24.
  var b=TAU*(i+1)/24.
  var at=func(k,r,y): return Vector3(cos(k)*r,y,sin(k)*r)
  t.clad("8d8a80" if i%2 else "96938a",Trim.CONCRETE)
  t.face([at.call(a,4.5,.1),at.call(b,4.5,.1),at.call(b,4.2,1.1),at.call(a,4.2,1.1)],at.call((a+b)*.5,1.,.3))
  t.face([at.call(a,4.2,1.1),at.call(b,4.2,1.1),at.call(b,3.2,1.1),at.call(a,3.2,1.1)],Vector3.UP)
  t.clad("4b4944",Trim.CONCRETE).face([at.call(a,3.2,1.1),at.call(b,3.2,1.1),at.call(b,3.2,.16),at.call(a,3.2,.16)],-at.call((a+b)*.5,1.,0.))
  if i%4==0: t.clad(CONCRETE,Trim.CONCRETE).box(at.call(a,4.7,.5),Vector3(1.1,.9,.6),Vector3(0.,-a,0.),Vector2(.7,1.),.03).tint("ff5a34",true).ball(at.call(a,4.9,1.02),Vector3.ONE*.09,Vector3.ZERO,8)
 t.cloth("070808").tube(Vector3(0.,.15,0.),3.25,3.25,.06,Vector3.ZERO,30)
 # Rails for the lid, a winch at either end.
 for s in [-1.,1.]:
  t.tint(DARK).slab(Vector3(-7.4,.15,s*2.3-.11),Vector3(7.4,.33,s*2.3+.11))
  t.clad("7c6b57",Trim.RUST).slab(Vector3(s*7.1-.35,.15,-.6),Vector3(s*7.1+.35,.95,.6),.04).tint(STEEL).tube(Vector3(s*6.7,.6,0.),.26,.26,.8,Vector3(PI*.5,0.,0.),12)
  # Nose to nose with the pipes that feed it.
  t.clad("6b7065",Trim.RUST).rod([Vector3(s*2.,-.2,-7.9),Vector3(s*2.,.5,-7.6),Vector3(s*2.,.5,-4.8),Vector3(s*2.,-.1,-4.4)],.16,10)
 t.solid_box(Vector3(-5.8,-1.6,-5.8),Vector3(5.8,.15,5.8)).solid_box(Vector3(-7.9,-1.6,-2.6),Vector3(7.9,.15,2.6)).solid_box(Vector3(-2.6,-1.6,-7.9),Vector3(2.6,.15,7.9))
 t.solid_box(Vector3(-4.3,0.,-1.8),Vector3(4.3,1.5,1.8)).solid_box(Vector3(-1.8,0.,-4.3),Vector3(1.8,1.5,4.3)).solid_box(Vector3(-3.1,0.,-3.1),Vector3(3.1,1.5,3.1))

# One half of the lid, on the -x side.
func silo_lid(t:Trim):
 var rim=[]
 for i in 13:
  var a=PI*.5+PI*i/12.
  rim.append(Vector3(cos(a)*3.55,1.52,sin(a)*3.55))
 t.clad("6e716a",Trim.RUST).plate(rim,.40,Vector3.UP)
 for i in 3:
  var x=-.35-i*.95
  var z=sqrt(3.5*3.5-x*x)-.25
  t.tint("5a5d57").slab(Vector3(x-.09,1.5,-z),Vector3(x+.09,1.66,z),.02)
 for i in 12: t.cloth("c99a2e" if i%2 else "23211e").slab(Vector3(-.17,1.521,-3.3+i*.55),Vector3(-.01,1.535,-2.75+i*.55))
 for s in [-1.,1.]: t.tint(DARK).tube(Vector3(-1.9,1.2,s*2.3),.2,.2,.3,Vector3(PI*.5,0.,0.),12)

# The nose stands at 0. It waits under the ground until it is fired.
func silo_missile(t:Trim):
 t.tint("dcd9cf").tube(Vector3(0.,-7.,0.),1.05,1.05,9.4,Vector3.ZERO,24)
 t.tint("8f2f22").limb([Vector3(0.,-2.35,0.),Vector3(0.,-1.5,0.),Vector3(0.,-.7,0.),Vector3(0.,-.12,0.)],[1.05,.88,.52,.12],20)
 t.tint("23211e").tube(Vector3(0.,-3.1,0.),1.07,1.07,.35,Vector3.ZERO,24).tube(Vector3(0.,-9.,0.),1.07,1.07,.5,Vector3.ZERO,24).tube(Vector3(0.,-12.2,0.),.55,.85,1.,Vector3.ZERO,18)
 for i in 4:
  t.cloth("8f2f22").slab(Vector3(-.5,-5.2-i*.42,1.03),Vector3(.5,-5.-i*.42,1.07))
  var a=TAU*i/4.+.4
  t.tint("8f2f22").plate([Vector3(cos(a),0.,sin(a))*1.+Vector3.UP*-9.6,Vector3(cos(a),0.,sin(a))*2.1+Vector3.UP*-11.2,Vector3(cos(a),0.,sin(a))*2.1+Vector3.UP*-12.,Vector3(cos(a),0.,sin(a))*1.+Vector3.UP*-11.7],.09,Vector3(-sin(a),0.,cos(a)))

# Half buried. You walk in through the front, past a wall, to the room with the two keys.
func silo_bunker(t:Trim):
 var wide=6.6
 t.clad(CONCRETE,Trim.CONCRETE)
 wall(t,Vector3(-wide,-2.,-4.8),Vector3(wide,.14,4.8))
 wall(t,Vector3(-wide,.1,-4.8),Vector3(-wide+.5,3.1,4.8))
 wall(t,Vector3(wide-.5,.1,-4.8),Vector3(wide,3.1,4.8))
 wall(t,Vector3(-wide,.1,-4.8),Vector3(wide,3.1,-4.3))
 wall(t,Vector3(-wide,.1,4.2),Vector3(-1.15,3.1,4.8))
 wall(t,Vector3(1.15,.1,4.2),Vector3(wide,3.1,4.8))
 wall(t,Vector3(-1.15,2.55,4.2),Vector3(1.15,3.1,4.8))
 wall(t,Vector3(-wide-.3,3.1,-5.1),Vector3(wide+.3,3.72,5.1))
 # The wall in the middle leaves a way past at both ends.
 t.clad("8a877d",Trim.CONCRETE)
 wall(t,Vector3(-3.9,.1,.7),Vector3(3.9,3.1,1.))
 # Earth against the sides.
 for s in [-1.,1.]:
  t.clad("6f6346",Trim.GRAVEL).face([Vector3(s*wide,2.9,-5.),Vector3(s*wide,2.9,4.6),Vector3(s*(wide+4.2),-1.2,6.2),Vector3(s*(wide+4.2),-1.2,-7.)],Vector3(s*.6,1.,0.))
  t.face([Vector3(s*wide,2.9,4.6),Vector3(s*(wide+4.2),-1.2,6.2),Vector3(s*wide,-1.2,5.6)],Vector3(0.,.2,1.))
  t.face([Vector3(s*wide,2.9,-5.),Vector3(s*(wide+4.2),-1.2,-7.),Vector3(s*wide,-1.2,-7.)],Vector3(0.,.2,-1.))
  t.solid_box(Vector3(s*wide,-1.,-4.6),Vector3(s*(wide+1.4),1.7,4.4)).solid_box(Vector3(s*wide,-1.,-5.),Vector3(s*(wide+2.8),.6,4.8))
 t.clad("6f6346",Trim.GRAVEL).face([Vector3(-wide,2.9,-5.),Vector3(wide,2.9,-5.),Vector3(wide,-1.2,-7.2),Vector3(-wide,-1.2,-7.2)],Vector3(0.,1.,-1.))
 t.solid_box(Vector3(-wide,-1.,-5.9),Vector3(wide,1.7,-4.8))
 # Front: a canopy, a number, warning lights and bags.
 t.clad("7f7c72",Trim.CONCRETE).slab(Vector3(-2.3,2.95,4.7),Vector3(2.3,3.25,6.))
 for s in [-1.,1.]:
  t.tint("ff5a34",true).box(Vector3(s*1.5,2.5,4.87),Vector3(.22,.16,.14))
  t.cloth("c99a2e").slab(Vector3(s*1.25-.07,.14,4.79),Vector3(s*1.25+.07,2.5,4.815))
  Forts.row_of_bags(t,Vector3(s*2.6,.1,6.2),Vector3(s*5.2,.1,6.2),5)
  t.solid_box(Vector3(minf(s*2.5,s*5.3),0.,6.),Vector3(maxf(s*2.5,s*5.3),.95,6.4))
 t.cloth("d8d2c4").slab(Vector3(-3.4,1.3,4.8),Vector3(-3.1,2.3,4.815)).slab(Vector3(-2.8,1.3,4.8),Vector3(-2.5,2.3,4.815)).slab(Vector3(-2.8,2.05,4.8),Vector3(-2.1,2.3,4.814))
 # Inside: strip lights, pipes, lockers and the map of who is in range.
 for p in [[-3.,2.6],[3.,2.6],[-3.4,-1.8],[0.,-1.8],[3.4,-1.8]]: t.tint(DARK).slab(Vector3(p[0]-.9,3.0,p[1]-.14),Vector3(p[0]+.9,3.1,p[1]+.14)).tint("fff0cf",true).slab(Vector3(p[0]-.8,2.97,p[1]-.07),Vector3(p[0]+.8,3.005,p[1]+.07))
 t.clad("6b7065",Trim.RUST)
 for k in 3: t.rod([Vector3(-6.02+k*.02,2.75-k*.26,-4.2),Vector3(-6.02+k*.02,2.75-k*.26,4.1)],.08,8)
 t.tint("12242b").slab(Vector3(-2.6,.95,-4.30),Vector3(2.6,2.75,-4.22)).tint("2f8f8a",true)
 for s in [[-2.3,1.3,1.1,.5],[-.9,1.5,.9,.8],[.6,1.2,1.5,.7],[-1.9,2.1,1.2,.35]]: t.slab(Vector3(s[0],s[1],-4.22),Vector3(s[0]+s[2],s[1]+s[3],-4.205))
 t.tint("ff5a34",true)
 for p in [[-.4,1.9],[1.1,1.6],[-1.5,2.25]]: t.slab(Vector3(p[0]-.06,p[1]-.06,-4.2),Vector3(p[0]+.06,p[1]+.06,-4.195))
 for i in 3: t.tint("4f5a56" if i%2 else "5a655f").slab(Vector3(5.5,.14,-3.9+i*.72),Vector3(6.1,2.1,-3.25+i*.72),.02)
 t.solid_box(Vector3(5.45,.1,-3.95),Vector3(6.1,2.1,-1.75))

func silo_door(t:Trim):
 t.clad("5c5f58",Trim.RUST).slab(Vector3(-1.15,.1,-.13),Vector3(1.15,2.58,.13),.03)
 for y in [.55,1.35,2.15]: t.tint("4a4d47").slab(Vector3(-1.05,y-.09,.1),Vector3(1.05,y+.09,.2),.02)
 for i in 8: t.cloth("c99a2e" if i%2 else "23211e").slab(Vector3(-1.1+i*.275,.14,.131),Vector3(-.825+i*.275,.36,.145))
 t.tint(STEEL).tube(Vector3(0.,1.35,.24),.3,.3,.06,Vector3(PI*.5,0.,0.),16)
 t.solid_box(Vector3(-1.2,0.,-.18),Vector3(1.2,2.6,.18))

# A desk with a screen, a row of lamps and a key.
func console(t:Trim):
 t.tint("59645f").slab(Vector3(-.75,0.,-.35),Vector3(.75,.82,.3),.03)
 t.tint("46504c").box(Vector3(0.,.90,.05),Vector3(1.5,.08,.66),Vector3(.25,0.,0.),Vector2.ONE,.02)
 t.tint("46504c").slab(Vector3(-.7,.8,-.38),Vector3(.7,1.5,-.16),.03).tint("2f8f8a",true).slab(Vector3(-.6,.95,-.165),Vector3(.1,1.4,-.15))
 for i in 6: t.tint(["ff5a34","ffcf5e","7df0a0"][i%3],true).tube(Vector3(.25+(i%3)*.15,1.08+(i/3)*.18,-.15),.035,.035,.03,Vector3(PI*.5,0.,0.),8)
 t.tint("b8322a").tube(Vector3(.45,.97,.12),.09,.09,.07,Vector3(.25,0.,0.),14).tint("e7c253").box(Vector3(.45,1.05,.12),Vector3(.03,.12,.09))
 t.solid_box(Vector3(-.75,0.,-.38),Vector3(.75,1.3,.3))

# ---- The lost temple ----

# Blocks laid in courses, with a shade for each and moss on some.
static func masonry(t:Trim,a:Vector3,b:Vector3,seed:int,tall=.85):
 t.clad(STONE,Trim.STONE).slab(a,b)
 var n=maxi(1,roundi((b.y-a.y)/tall))
 var h=(b.y-a.y)/n
 for side in 4:
  var long:float=(b.x-a.x) if side<2 else (b.z-a.z)
  var parts=maxi(1,roundi(long/1.5))
  for j in n:
   for i in parts:
    var k=sin(seed*7.1+side*31.+j*17.3+i*5.7)
    if k<.18: continue
    var u0=float(i)/parts*long+.04+.3*(j%2)*(1. if i>0 else 0.)
    var u1=minf(long-.04,float(i+1)/parts*long+.3*(j%2)-.04)
    if u1-u0<.3: continue
    var y0=a.y+j*h+.04
    var y1=a.y+(j+1)*h-.04
    var out=.05+.05*absf(k)
    t.clad([STONE,"9a9480","7d7a68","87856a",MOSS][clampi(floori((k-.18)*6.),0,4)],Trim.STONE)
    match side:
     0: t.slab(Vector3(a.x+u0,y0,b.z-.02),Vector3(a.x+u1,y1,b.z+out))
     1: t.slab(Vector3(a.x+u0,y0,a.z-out),Vector3(a.x+u1,y1,a.z+.02))
     2: t.slab(Vector3(b.x-.02,y0,a.z+u0),Vector3(b.x+out,y1,a.z+u1))
     3: t.slab(Vector3(a.x-out,y0,a.z+u0),Vector3(a.x+.02,y1,a.z+u1))

# Vines that hang from an edge.
static func vine(t:Trim,top:Vector3,out:Vector3,long:float,seed:int):
 var path=[top-out*.35+Vector3.UP*.05]
 var n=maxi(2,ceili(long/.7))
 var side=Vector3(out.z,0.,-out.x)
 for i in n+1: path.append(top+out*.13+Vector3.DOWN*long*i/n+side*.16*sin(i*1.9+seed))
 t.cloth("4c5a2f").rod(path,.03,5)
 for i in n*2:
  var p=path[1+i/2].lerp(path[mini(2+i/2,path.size()-1)],.5*(i%2))
  var s=.16+.07*sin(i*2.3+seed)
  t.cloth(["5f7a38","4f6a31","70893f"][(i+seed)%3]).face([p+side*s+Vector3.UP*s*.4,p+out*.08+Vector3.UP*s,p-side*s+Vector3.UP*s*.2,p+out*.1+Vector3.DOWN*s],out+Vector3.UP*.3)

func temple(t:Trim):
 # Four tiers. The lowest holds a passage and a room.
 t.clad("7d7a68",Trim.STONE)
 wall(t,Vector3(-3.4,-2.,-4.5),Vector3(3.4,.14,2.1))
 wall(t,Vector3(-1.25,-2.,2.),Vector3(1.25,.14,10.9))
 for s in [-1.,1.]:
  var a=Vector3(minf(s*3.4,s*11.),-2.,-10.)
  var b=Vector3(maxf(s*3.4,s*11.),3.4,10.)
  masonry(t,a,b,3 if s<0. else 9)
  t.solid_box(a,b)
  t.clad(STONE,Trim.STONE)
  wall(t,Vector3(minf(s*1.25,s*3.5),-2.,2.),Vector3(maxf(s*1.25,s*3.5),3.4,10.02))
 t.clad(STONE,Trim.STONE)
 wall(t,Vector3(-3.5,-2.,-10.02),Vector3(3.5,3.4,-4.5))
 wall(t,Vector3(-1.3,2.55,2.),Vector3(1.3,3.4,10.02))
 wall(t,Vector3(-3.5,3.05,-4.6),Vector3(3.5,3.4,2.1))
 masonry(t,Vector3(-8.4,3.4,-7.4),Vector3(8.4,6.,7.4),5)
 masonry(t,Vector3(-5.8,6.,-4.8),Vector3(5.8,8.6,4.8),7)
 t.solid_box(Vector3(-8.4,3.3,-7.4),Vector3(8.4,6.,7.4)).solid_box(Vector3(-5.8,5.9,-4.8),Vector3(5.8,8.6,4.8))
 for tier in [[11.,10.,3.4],[8.4,7.4,6.],[5.8,4.8,8.6]]:
  t.clad("a29c86",Trim.STONE)
  for s in [-1.,1.]: t.slab(Vector3(-tier[0]-.18,tier[2]-.32,s*(tier[1]+.18)-.2),Vector3(tier[0]+.18,tier[2]+.03,s*(tier[1]+.18)+.02)).slab(Vector3(s*(tier[0]+.18)-.2,tier[2]-.32,-tier[1]-.18),Vector3(s*(tier[0]+.18)+.02,tier[2]+.03,tier[1]+.18))
 # The house of the sun on top, with its comb half fallen.
 masonry(t,Vector3(-3.,8.6,-2.6),Vector3(-1.,11.4,2.4),11)
 masonry(t,Vector3(1.,8.6,-2.6),Vector3(3.,11.4,2.4),13)
 masonry(t,Vector3(-1.1,8.6,-2.6),Vector3(1.1,11.4,-1.2),15)
 masonry(t,Vector3(-3.3,11.4,-2.9),Vector3(3.3,12.1,2.7),17)
 for i in 6: t.clad("87856a" if i%2 else STONE,Trim.STONE).slab(Vector3(-2.7+i*.9,12.1,-.5),Vector3(-2.05+i*.9,13.1+.9*absf(sin(i*1.7)),.4))
 t.solid_box(Vector3(-3.,8.5,-2.6),Vector3(-1.,12.1,2.4)).solid_box(Vector3(1.,8.5,-2.6),Vector3(3.,12.1,2.4)).solid_box(Vector3(-1.1,8.5,-2.6),Vector3(1.1,12.1,-1.2)).solid_box(Vector3(-3.3,11.3,-2.9),Vector3(3.3,12.3,2.7))
 t.cloth(GOLD).tube(Vector3(0.,10.2,-1.16),.62,.62,.1,Vector3(PI*.5,0.,0.),20)
 # Stairs up either side, with stone cheeks.
 for s in [-1.,1.]:
  t.clad("959079",Trim.STONE)
  var foot=Vector3(s*(5.8+17*.5),0.,0.)
  # Wide stones to start from, since the ground falls away on one side.
  for i in 4:
   var a=Vector3(minf(s*14.,s*(15.1+i*.6)),-2.4,-1.9)
   var b=Vector3(maxf(s*14.,s*(15.1+i*.6)),.08-i*.45,1.9)
   t.slab(a,b).solid_box(a,b)
  for i in 34:
   var x=5.8+17*.5-i*.25
   t.slab(Vector3(minf(s*5.6,s*x),-1. if i==0 else .25*i-.4,-1.7),Vector3(maxf(s*5.6,s*x),.25*(i+1),1.7))
  for i in 17:
   var x=foot.x*s-i*.5
   t.solid_box(Vector3(minf(s*5.6,s*x),-1. if i<2 else .5*i-.6,-1.7),Vector3(maxf(s*5.6,s*x),.5*(i+1),1.7))
  t.clad("7d7a68",Trim.STONE)
  for z in [-2.,2.]: t.beam(Vector3(s*14.5,.3,z),Vector3(s*5.8,9.,z),.62,.8)
  for z in [-2.,2.]: t.solid_box(Vector3(minf(s*11.,s*14.6),-1.,z-.3),Vector3(maxf(s*11.,s*14.6),1.6,z+.3))
 # The mouth: two carved posts, a lintel with a face that looks down.
 for s in [-1.,1.]:
  t.clad("a29c86",Trim.STONE)
  wall(t,Vector3(minf(s*1.25,s*2.35),-1.,10.),Vector3(maxf(s*1.25,s*2.35),3.1,10.9))
  for k in 5: t.clad(MOSS if k==3 else "7d7a68",Trim.STONE).slab(Vector3(s*1.8-.38,.35+k*.54,10.88),Vector3(s*1.8+.38,.70+k*.54,10.99),.04)
 t.clad("a29c86",Trim.STONE)
 wall(t,Vector3(-2.7,2.6,9.9),Vector3(2.7,3.75,11.))
 t.clad("8f8a78",Trim.STONE).ball(Vector3(0.,3.45,10.95),Vector3(.72,.66,.32),Vector3.ZERO,14)
 for s in [-1.,1.]: t.clad("5f5d50",Trim.STONE).ball(Vector3(s*.27,3.55,11.24),Vector3(.15,.1,.07),Vector3.ZERO,10)
 t.cloth("23211e").slab(Vector3(-.3,3.10,11.2),Vector3(.3,3.2,11.26))
 for v in [[-9.6,3.4,10.1,2.6,1],[-6.2,3.4,10.1,1.7,2],[5.4,3.4,10.1,2.9,3],[9.,3.4,10.1,1.9,4],[-3.9,6.,7.5,2.2,5],[3.2,6.,7.5,1.5,6],[1.7,2.6,10.95,1.1,7],[-4.4,8.6,4.9,1.8,8]]: vine(t,Vector3(v[0],v[1],v[2]),Vector3.BACK,v[3],v[4])
 for v in [[-7.,3.4,-10.1,2.4,9],[2.,3.4,-10.1,2.9,10],[6.5,6.,-7.5,1.9,11]]: vine(t,Vector3(v[0],v[1],v[2]),Vector3.FORWARD,v[3],v[4])
 # Two small flames that nobody has seen for a long time, and a beam of daylight from a crack.
 for s in [-1.,1.]: t.clad("7d7a68",Trim.STONE).tube(Vector3(s*2.7,.5,-3.8),.22,.34,.8,Vector3.ZERO,10).tint("ffb04a",true).ball(Vector3(s*2.7,1.02,-3.8),Vector3(.13,.22,.13),Vector3.ZERO,8)
 t.tint("fff3d0",true).slab(Vector3(-.5,3.03,-1.9),Vector3(.5,3.055,-1.5))

# The slab that closes the passage. It sinks into the floor.
func temple_door(t:Trim):
 t.clad("a29c86",Trim.STONE).slab(Vector3(-1.3,0.,-.2),Vector3(1.3,2.62,.2),.03)
 t.clad("7d7a68",Trim.STONE).tube(Vector3(0.,1.45,.2),.78,.78,.12,Vector3(PI*.5,0.,0.),24).clad("b9b296",Trim.STONE).tube(Vector3(0.,1.45,.24),.56,.56,.12,Vector3(PI*.5,0.,0.),24)
 for i in 8: t.box(Vector3(cos(TAU*i/8.)*.92,1.45+sin(TAU*i/8.)*.92,.21),Vector3(.2,.1,.08),Vector3(0.,0.,TAU*i/8.))
 t.solid_box(Vector3(-1.3,0.,-.24),Vector3(1.3,2.62,.24))

# Four places in a row for the four signs. temple.gd puts them in the order that opens the door.
func tablet(t:Trim):
 t.clad("7d7a68",Trim.STONE).slab(Vector3(-1.5,-.8,-.6),Vector3(1.5,.22,.6),.04)
 t.clad("a29c86",Trim.STONE).box(Vector3(0.,1.05,-.08),Vector3(2.5,1.75,.34),Vector3(-.12,0.,0.),Vector2(.94,.94),.06)
 for i in 4: t.clad("6f6c5b",Trim.STONE).box(Vector3(-.87+i*.58,1.1,.085),Vector3(.48,.54,.05),Vector3(-.12,0.,0.),Vector2.ONE,.02)
 for i in 3: t.clad("6f6c5b",Trim.STONE).box(Vector3(-.58+i*.58,.62,.14),Vector3(.2,.05,.05),Vector3(-.12,0.,0.),Vector2.ONE,.01)
 t.solid_box(Vector3(-1.3,-.8,-.35),Vector3(1.3,1.9,.3))

# The signs lie in the xy plane, half a metre across at most, and look along +z.
func glyph_sun(t:Trim):
 t.cloth(GOLD).tube(Vector3.ZERO,.12,.12,.05,Vector3(PI*.5,0.,0.),18)
 for i in 8: t.box(Vector3(cos(TAU*i/8.),sin(TAU*i/8.),0.)*.185,Vector3(.085,.036,.04),Vector3(0.,0.,TAU*i/8.),Vector2.ONE,0.)

func glyph_moon(t:Trim):
 t.cloth("dfe6ea")
 for i in 9:
  var a=.95+i*(TAU-1.9)/8.
  var b=.95+(i+1)*(TAU-1.9)/8.
  if i==8: break
  var r=func(k): return Vector3(cos(k)*.2,sin(k)*.2,.02)
  var q=func(k): return Vector3(.075+cos(k)*.155,sin(k)*.155,.02) if absf(cos(k))<1.1 else Vector3.ZERO
  t.plate([r.call(a),r.call(b),q.call(b),q.call(a)],.04,Vector3.BACK)

func glyph_fish(t:Trim):
 t.cloth("5fb7d8").ball(Vector3(-.03,0.,0.),Vector3(.155,.085,.03),Vector3.ZERO,14)
 t.plate([Vector3(.09,0.,.015),Vector3(.22,.1,.015),Vector3(.18,0.,.015)],.03,Vector3.BACK).plate([Vector3(.09,0.,.015),Vector3(.18,0.,.015),Vector3(.22,-.1,.015)],.03,Vector3.BACK)
 t.cloth("14232a").ball(Vector3(-.12,.02,.03),Vector3(.014,.014,.01),Vector3.ZERO,6)

func glyph_bird(t:Trim):
 t.cloth("c8512f").ball(Vector3(0.,-.01,0.),Vector3(.045,.11,.035),Vector3.ZERO,10).ball(Vector3(0.,.12,0.),Vector3(.036,.036,.03),Vector3.ZERO,8)
 for s in [-1.,1.]: t.plate([Vector3(s*.02,.06,.015),Vector3(s*.13,.13,.015),Vector3(s*.235,.03,.015),Vector3(s*.12,.02,.015),Vector3(s*.02,-.05,.015)],.03,Vector3.BACK)
 t.plate([Vector3(-.02,-.1,.015),Vector3(.02,-.1,.015),Vector3(.06,-.21,.015),Vector3(-.06,-.21,.015)],.03,Vector3.BACK)

# A short pillar with a round plate to press.
func sign_stone(t:Trim):
 t.clad("7d7a68",Trim.STONE).slab(Vector3(-.62,-.8,-.52),Vector3(.62,.2,.52),.04)
 t.clad("959079",Trim.STONE).slab(Vector3(-.5,.2,-.4),Vector3(.5,1.62,.3),.05)
 t.clad("a29c86",Trim.STONE).slab(Vector3(-.58,1.6,-.46),Vector3(.58,1.84,.38),.05)
 t.clad("5f5d50",Trim.STONE).tube(Vector3(0.,1.05,.3),.38,.38,.05,Vector3(PI*.5,0.,0.),20)
 t.solid_box(Vector3(-.58,-.8,-.46),Vector3(.58,1.84,.38))

# A sun with a face, as large as a chest.
func idol(t:Trim):
 t.cloth(GOLD).tube(Vector3(0.,.36,0.),.27,.27,.1,Vector3(PI*.5,0.,0.),24)
 for i in 12: t.box(Vector3(cos(TAU*i/12.)*.34,.36+sin(TAU*i/12.)*.34,0.),Vector3(.13,.06,.06),Vector3(0.,0.,TAU*i/12.),Vector2.ONE,.01)
 t.cloth("f2cf6a").ball(Vector3(0.,.36,.05),Vector3(.17,.19,.06),Vector3.ZERO,14)
 for s in [-1.,1.]: t.cloth("2f8f8a").ball(Vector3(s*.065,.41,.105),Vector3(.028,.02,.015),Vector3.ZERO,8)
 t.cloth("a8741f").slab(Vector3(-.055,.265,.095),Vector3(.055,.285,.112)).slab(Vector3(-.16,0.,-.1),Vector3(.16,.07,.1),.02)

func idol_altar(t:Trim):
 t.clad("7d7a68",Trim.STONE).slab(Vector3(-.8,-.2,-.5),Vector3(.8,.2,.5),.03).clad("a29c86",Trim.STONE).slab(Vector3(-.55,.2,-.35),Vector3(.55,.85,.35),.03).slab(Vector3(-.7,.85,-.45),Vector3(.7,1.,.45),.03)
 t.solid_box(Vector3(-.75,-.2,-.48),Vector3(.75,1.,.48))

func old_column(t:Trim):
 t.clad("7d7a68",Trim.STONE).slab(Vector3(-.65,-.9,-.65),Vector3(.65,.2,.65),.04)
 for i in 4: t.clad(["959079","87856a","a29c86",MOSS][i],Trim.STONE).tube(Vector3(.03*sin(i*2.),.55+i*.66,.03*cos(i*3.)),.44,.42,.64,Vector3(0.,i*.7,.01*i),14)
 t.clad("a29c86",Trim.STONE).tube(Vector3(1.5,.3,.9),.42,.42,.9,Vector3(PI*.5,.7,0.),14)
 vine(t,Vector3(.2,2.8,.4),Vector3.BACK,1.7,3)
 t.solid_box(Vector3(-.5,-.9,-.5),Vector3(.5,2.85,.5)).solid_box(Vector3(1.05,-.3,.45),Vector3(1.95,.7,1.35))

# As tall as a man, sunk to the chin and leaning.
func stone_head(t:Trim):
 t.frame=Transform3D(Basis.from_euler(Vector3(-.1,.15,.14)),Vector3(0.,.2,0.))
 t.clad(STONE,Trim.STONE).limb([Vector3(0.,-.7,0.),Vector3(0.,.2,0.),Vector3(0.,1.1,-.04),Vector3(0.,1.75,-.08),Vector3(0.,2.05,-.1)],[Vector2(.78,.72),Vector2(.95,.86),Vector2(.98,.9),Vector2(.88,.82),Vector2(.6,.55)],16)
 t.clad("a29c86",Trim.STONE).limb([Vector3(0.,1.62,-.07),Vector3(0.,1.95,-.09)],[Vector2(1.06,.98),Vector2(.98,.9)],16)
 t.clad("7d7a68",Trim.STONE)
 for s in [-1.,1.]: t.ball(Vector3(s*.38,1.22,.74),Vector3(.22,.13,.12),Vector3(0.,s*.35,0.),12).slab(Vector3(s*.98-.1,.55,-.25),Vector3(s*.98+.1,1.35,.2),.05)
 t.box(Vector3(0.,.95,.92),Vector3(.3,.6,.22),Vector3.ZERO,Vector2(.6,.8),.05).ball(Vector3(0.,.42,.84),Vector3(.38,.09,.12),Vector3.ZERO,12).ball(Vector3(0.,.24,.82),Vector3(.33,.08,.12),Vector3.ZERO,12)
 t.clad(MOSS,Trim.STONE).ball(Vector3(-.3,2.0,-.3),Vector3(.6,.16,.5),Vector3.ZERO,10)
 t.frame=Transform3D.IDENTITY
 t.solid_box(Vector3(-.95,-.8,-.85),Vector3(.95,2.2,.85))

# ---- The gold mine ----

func headframe(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-2.4,-1.4,-2.4),Vector3(2.4,.25,2.4),.03)
 t.cloth("0b0c0c").slab(Vector3(-1.1,.25,-1.1),Vector3(1.1,.27,1.1))
 t.clad("7c5a44",Trim.RUST)
 for s in [-1.,1.]:
  for k in [-1.,1.]: t.beam(Vector3(s*1.9,.2,k*1.9),Vector3(s*.9,10.6,k*.9),.24)
  t.beam(Vector3(s*1.2,.2,-6.6),Vector3(s*.75,10.2,-.8),.24)
 for i in 4:
  var y=1.9+i*2.3
  var w=lerpf(1.9,.9,y/10.6)
  var y2=y+2.3
  var w2=lerpf(1.9,.9,y2/10.6)
  for s in [-1.,1.]:
   t.beam(Vector3(-w,y,s*w),Vector3(w,y,s*w),.12).beam(Vector3(s*w,y,-w),Vector3(s*w,y,w),.12)
   if i<3: t.beam(Vector3(-w*s,y,w),Vector3(w2*s,y2,w2),.09).beam(Vector3(w,y,-w*s),Vector3(w2,y2,w2*s),.09)
 t.clad("84503a",Trim.IRON).slab(Vector3(-1.5,10.5,-1.6),Vector3(1.5,10.7,1.6))
 for s in [-1.,1.]:
  for i in 20:
   var a=TAU*i/20.
   t.tint(DARK).box(Vector3(s*.42,11.7+sin(a)*1.1,cos(a)*1.1),Vector3(.12,.16,.37),Vector3(-a+PI*.5,0.,0.) if false else Vector3(PI*.5-a,0.,0.),Vector2.ONE,0.)
  for i in 4: t.beam(Vector3(s*.42,11.7-sin(i*PI*.25)*1.1,-cos(i*PI*.25)*1.1),Vector3(s*.42,11.7+sin(i*PI*.25)*1.1,cos(i*PI*.25)*1.1),.06)
  t.tint(STEEL).rod([Vector3(s*.42,11.7,1.14),Vector3(s*.42,.3,.3)],.025,5).rod([Vector3(s*.42,12.3,-.9),Vector3(s*.42,1.8,-8.6)],.025,5)
  t.clad("7c5a44",Trim.RUST).beam(Vector3(s*.8,10.6,0.),Vector3(s*.6,11.7,0.),.16)
 # The winding house behind it.
 t.frame=Transform3D(Basis.IDENTITY,Vector3(0.,0.,-9.6))
 t.clad(CONCRETE,Trim.CONCRETE).slab(Vector3(-2.3,-1.4,-1.9),Vector3(2.3,.15,1.9))
 t.hut(4.2,3.4,.15,2.6,"7c6b57",Trim.IRON,"84503a",Trim.IRON,.7,.3)
 t.door(Vector3(-1.2,.15,1.7),Vector3.BACK,.9,1.9,"4a3b2c").window(Vector3(.9,1.5,1.7),Vector3.BACK,1.1,.8)
 t.solid_box(Vector3(-2.3,-1.4,-1.9),Vector3(2.3,2.8,1.9))
 t.frame=Transform3D.IDENTITY
 t.tint("ff5a34",true).ball(Vector3(0.,13.,0.),Vector3.ONE*.11)
 t.solid_box(Vector3(-2.4,-1.4,-2.4),Vector3(2.4,.25,2.4)).solid_box(Vector3(-1.2,2.,-1.2),Vector3(1.2,12.7,1.2))
 for s in [-1.,1.]: for k in [-1.,1.]: t.solid_box(Vector3(s*1.85-.18,0.,k*1.85-.18),Vector3(s*1.85+.18,2.2,k*1.85+.18))

# A heap of spoil with timbered mouth. The dark inside goes back a few steps.
func mine_mouth(t:Trim):
 var rng=RandomNumberGenerator.new()
 rng.seed=41
 # Rock over and around the way in.
 for p in [[-3.4,1.1,-1.4,2.3,1.9,2.4],[3.5,1.2,-1.6,2.4,2.1,2.5],[0.,3.5,-2.4,3.2,1.5,2.9],[-2.,2.7,-4.4,2.9,2.2,2.3],[2.2,2.5,-4.6,2.8,2.,2.2],[-5.3,.4,-2.6,1.7,1.2,1.9],[5.4,.5,-2.9,1.7,1.3,2.]]:
  for k in 3:
   var size=Vector3(p[3],p[4],p[5])*rng.randf_range(.62,1.)
   t.clad(["8a7a62","7a6a54","94846a"][k],Trim.STONE).box(Vector3(p[0],p[1],p[2])+Vector3(rng.randf_range(-.5,.5),rng.randf_range(-.3,.3),rng.randf_range(-.4,.2)),size*1.7,Vector3(rng.randf_range(-.4,.4),rng.randf()*3.,rng.randf_range(-.4,.4)),Vector2(.7,.7),.12)
 t.clad("5b5040",Trim.STONE)
 wall(t,Vector3(-1.9,-.5,-5.),Vector3(-1.45,2.9,.3))
 wall(t,Vector3(1.45,-.5,-5.),Vector3(1.9,2.9,.3))
 wall(t,Vector3(-1.9,2.55,-5.),Vector3(1.9,3.,.3))
 t.cloth("070707").slab(Vector3(-1.5,-.3,-4.9),Vector3(1.5,2.6,-4.6))
 t.solid_box(Vector3(-1.5,-.3,-4.9),Vector3(1.5,2.6,-4.6))
 t.clad(WOOD,Trim.PLANKS)
 for z in [.35,-1.6,-3.4]:
  for s in [-1.,1.]: t.slab(Vector3(s*1.32-.13,-.5,z-.13),Vector3(s*1.32+.13,2.4,z+.13))
  t.slab(Vector3(-1.65,2.32,z-.15),Vector3(1.65,2.6,z+.15))
 t.tint(LAMP,true).ball(Vector3(0.,2.2,-1.6),Vector3(.1,.12,.1),Vector3.ZERO,8)
 t.solid_box(Vector3(-5.9,-.5,-5.4),Vector3(-1.5,2.7,-.2)).solid_box(Vector3(1.5,-.5,-5.4),Vector3(5.9,2.9,-.2)).solid_box(Vector3(-3.6,2.6,-5.4),Vector3(3.6,4.6,-.6))

func minecart(t:Trim):
 t.clad("6a5548",Trim.RUST).solid([Vector3(-.45,.42,-.6),Vector3(.45,.42,-.6),Vector3(.45,.42,.6),Vector3(-.45,.42,.6),Vector3(-.62,1.12,-.85),Vector3(.62,1.12,-.85),Vector3(.62,1.12,.85),Vector3(-.62,1.12,.85)],[[0,1,2,3],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7],[4,5,6,7]],.03)
 for i in 9: t.clad("8a7a62" if i%3 else "a8893f",Trim.STONE).ball(Vector3(-.35+(i%3)*.35,1.13,-.5+(i/3)*.5),Vector3(.24,.19,.27),Vector3(0.,i,0.),7)
 t.tint(DARK)
 for s in [-1.,1.]: for z in [-.42,.42]: t.tube(Vector3(s*.38,.27,z),.19,.19,.08,Vector3(0.,0.,PI*.5),12)
 t.solid_box(Vector3(-.6,0.,-.85),Vector3(.6,1.25,.85))

func ore_heap(t:Trim):
 var rng=RandomNumberGenerator.new()
 rng.seed=12
 for i in 46:
  var r=sqrt(rng.randf())*2.6
  var a=rng.randf()*TAU
  var s=rng.randf_range(.26,.6)
  t.clad(["8a7a62","7a6a54","94846a","a8893f"][i%4],Trim.STONE).ball(Vector3(cos(a)*r,(1.-r/2.8)*1.5+.05,sin(a)*r),Vector3(s,s*.75,s*.9),Vector3(rng.randf(),rng.randf()*3.,0.),7)
 t.solid_box(Vector3(-1.9,-.4,-1.9),Vector3(1.9,.5,1.9)).solid_box(Vector3(-1.,0.,-1.),Vector3(1.,1.2,1.))

# Four metres of narrow track along z.
func mine_rail(t:Trim):
 for i in 6: t.clad(OLD_WOOD,Trim.PLANKS).slab(Vector3(-.62,-.15,-1.84+i*.7),Vector3(.62,.05,-1.66+i*.7))
 for s in [-1.,1.]: t.clad("7a5340",Trim.RUST).slab(Vector3(s*.38-.03,.04,-2.),Vector3(s*.38+.03,.13,2.))
 t.solid_box(Vector3(-.01,-.3,-.01),Vector3(.01,-.29,.01))

# ---- The beach hotel ----

func hotel(t:Trim):
 var cream="ece0c6"
 var coral="d9785a"
 var w=12.
 var d=4.6
 # Ground floor, which you can walk through: a hall with a desk, and a room on each side.
 t.clad("b9a988",Trim.STONE)
 wall(t,Vector3(-w-.3,-2.,-d-.3),Vector3(w+.3,.2,d+.3))
 t.clad("c9b48c",Trim.TILES,true).slab(Vector3(-w+.3,.19,-d+.3),Vector3(w-.3,.215,d-.3))
 t.clad(cream,Trim.PLASTER)
 wall(t,Vector3(-w,.2,-d),Vector3(-w+.35,3.4,d))
 wall(t,Vector3(w-.35,.2,-d),Vector3(w,3.4,d))
 wall(t,Vector3(-w,.2,-d),Vector3(-1.1,3.4,-d+.35))
 wall(t,Vector3(1.1,.2,-d),Vector3(w,3.4,-d+.35))
 wall(t,Vector3(-1.1,2.5,-d),Vector3(1.1,3.4,-d+.35))
 for s in [-1.,1.]:
  wall(t,Vector3(minf(s*10.,s*w),.2,d-.35),Vector3(maxf(s*10.,s*w),3.4,d))
  wall(t,Vector3(minf(s*5.2,s*7.4),.2,d-.35),Vector3(maxf(s*5.2,s*7.4),3.4,d))
  wall(t,Vector3(minf(s*2.1,s*2.9),.2,d-.35),Vector3(maxf(s*2.1,s*2.9),3.4,d))
  # Windows with sills: one sees in and shoots through.
  for x in [[2.9,5.2],[7.4,10.]]:
   wall(t,Vector3(minf(s*x[0],s*x[1]),.2,d-.35),Vector3(maxf(s*x[0],s*x[1]),.95,d))
   wall(t,Vector3(minf(s*x[0],s*x[1]),2.6,d-.35),Vector3(maxf(s*x[0],s*x[1]),3.4,d))
   t.clad("e9e3d2",Trim.PLANKS).slab(Vector3(minf(s*x[0],s*x[1]),.95,d-.1),Vector3(maxf(s*x[0],s*x[1]),1.02,d+.14)).slab(Vector3(s*(x[0]+x[1])*.5-.05,1.,d-.25),Vector3(s*(x[0]+x[1])*.5+.05,2.6,d-.1))
   t.clad(cream,Trim.PLASTER)
  # Inner walls with a doorway each.
  wall(t,Vector3(s*5.-.15,.2,-d+.3),Vector3(s*5.+.15,3.4,-.9))
  wall(t,Vector3(s*5.-.15,.2,.7),Vector3(s*5.+.15,3.4,d-.3))
  wall(t,Vector3(s*5.-.15,2.5,-.9),Vector3(s*5.+.15,3.4,.7))
 wall(t,Vector3(-2.2,2.8,d-.35),Vector3(2.2,3.4,d))
 t.clad("d8ccb0",Trim.PLASTER)
 wall(t,Vector3(-w-.15,3.4,-d-.15),Vector3(w+.15,3.75,d+.15))
 # Two floors above, set with balconies and blue shutters. Nobody goes up there any more.
 t.clad(cream,Trim.PLASTER)
 wall(t,Vector3(-w,3.7,-d),Vector3(w,9.9,d))
 t.clad(coral,Trim.PLASTER).slab(Vector3(-w-.05,9.3,-d-.05),Vector3(w+.05,9.9,d+.05))
 for floor in 2:
  var y=3.75+floor*3.05
  for i in 6:
   var x=-10.+i*4.
   t.door(Vector3(x,y+.05,d),Vector3.BACK,1.3,2.15,"2f7f8a",Trim.SHUTTER,"f2ead6")
   t.clad("d8ccb0",Trim.PLASTER).slab(Vector3(x-1.45,y-.12,d),Vector3(x+1.45,y+.06,d+1.25))
   t.tint("f2ead6").railing(Vector3(x-1.4,y+.06,d+1.2),Vector3(x+1.4,y+.06,d+1.2),.9,.24)
   for s in [-1.,1.]: t.railing(Vector3(x+s*1.4,y+.06,d),Vector3(x+s*1.4,y+.06,d+1.2),.9,.24)
   t.window(Vector3(x,y+1.45,-d),Vector3.FORWARD,1.2,1.2,"f2ead6",1)
   if (i+floor)%3==0: t.cloth(["d9785a","f0c65a","5fb7d8"][i%3]).slab(Vector3(x-.5,y+.35,d+1.24),Vector3(x+.15,y+.98,d+1.29))
  for s in [-1.,1.]: for z in [-2.2,1.6]: t.window(Vector3(s*w,y+1.45,z),Vector3(s,0.,0.),1.2,1.2,"f2ead6",1)
 # Roof: a low wall, tanks and a broken neon sign.
 t.clad("d8ccb0",Trim.PLASTER)
 for s in [-1.,1.]: t.slab(Vector3(-w-.15,9.9,s*d-.15),Vector3(w+.15,10.5,s*d+.15)).slab(Vector3(s*w-.15,9.9,-d),Vector3(s*w+.15,10.5,d))
 for x in [-9.,-6.6]: t.tint("2f3a3c").tube(Vector3(x,10.9,-2.4),.95,.95,1.7,Vector3.ZERO,16)
 t.clad(cream,Trim.PLASTER).slab(Vector3(6.,9.9,-3.4),Vector3(9.,12.2,-.6))
 t.tint(DARK)
 for x in [-4.8,-1.6,1.6,4.8]: t.beam(Vector3(x,9.9,d-.3),Vector3(x,12.1,d-.3),.09).beam(Vector3(x,11.8,d-.35),Vector3(x,10.,d-1.9),.07)
 t.beam(Vector3(-5.2,10.8,d-.3),Vector3(5.2,10.8,d-.3),.07)
 letters(t,"CORAL BAY",Vector3(-4.75,10.95,d-.2),1.15,"ff8f6a")
 # The way in: a porch on round posts, palms in pots, a desk, sofas and a fan.
 t.clad("d8ccb0",Trim.PLASTER).slab(Vector3(-3.6,2.95,d),Vector3(3.6,3.3,d+2.8))
 for s in [-1.,1.]:
  t.clad(cream,Trim.PLASTER).tube(Vector3(s*3.2,1.5,d+2.4),.2,.18,3.,Vector3.ZERO,14)
  t.solid_box(Vector3(s*3.2-.2,0.,d+2.2),Vector3(s*3.2+.2,3.,d+2.6))
  t.clad("a5573c",Trim.PLASTER).tube(Vector3(s*2.5,.5,d+.7),.24,.36,.6,Vector3.ZERO,12)
  for i in 7:
   var a=i*.9+s
   t.cloth("4f7a38" if i%2 else "66903f").face([Vector3(s*2.5,.8,d+.7),Vector3(s*2.5+cos(a)*.35-sin(a)*.1,1.6,d+.7+sin(a)*.35+cos(a)*.1),Vector3(s*2.5+cos(a)*.95,1.5+.1*(i%3),d+.7+sin(a)*.95),Vector3(s*2.5+cos(a)*.35+sin(a)*.1,1.6,d+.7+sin(a)*.35-cos(a)*.1)],Vector3.UP)
 t.solid_box(Vector3(-3.6,2.9,d),Vector3(3.6,3.3,d+2.8)).solid_box(Vector3(-3.6,-2.,d),Vector3(3.6,.2,d+2.8))
 t.clad("b9a988",Trim.STONE).slab(Vector3(-3.6,-2.,d),Vector3(3.6,.18,d+2.8))
 # The beach falls away in front, so there are steps, and the sand covers what it does not need.
 flight(t,Vector3(0.,-1.8,d+5.6),Vector3.FORWARD,4.6,2.)
 t.clad(WOOD,Trim.PLANKS).slab(Vector3(-2.,.2,-2.9),Vector3(2.,1.25,-2.3),.02).clad("d9cfb8",Trim.STONE,true).slab(Vector3(-2.15,1.25,-3.),Vector3(2.15,1.33,-2.15),.02)
 t.solid_box(Vector3(-2.15,.2,-3.),Vector3(2.15,1.33,-2.15))
 for s in [-1.,1.]:
  t.cloth("2f7f8a").slab(Vector3(s*8.4-1.1,.2,-3.9),Vector3(s*8.4+1.1,.62,-3.1),.06).slab(Vector3(s*8.4-1.1,.6,-4.1),Vector3(s*8.4+1.1,1.1,-3.8),.06)
  t.solid_box(Vector3(s*8.4-1.1,.2,-4.2),Vector3(s*8.4+1.1,.95,-3.1))
  t.tint(DARK).rod([Vector3(s*8.4,3.4,0.),Vector3(s*8.4,2.95,0.)],.03,5).tint(LAMP,true).ball(Vector3(s*8.4,2.88,0.),Vector3(.16,.12,.16),Vector3.ZERO,10)
 t.tint(LAMP,true).ball(Vector3(0.,2.9,.5),Vector3(.2,.15,.2),Vector3.ZERO,10)

# Sign letters built from straight strokes, one unit tall. Only those a name here needs.
const STROKES={"A":[[0,0,.3,1],[.3,1,.6,0],[.12,.38,.48,.38]],"B":[[0,0,0,1],[0,1,.42,.95],[.42,.95,.45,.56],[.45,.56,0,.5],[.45,.5,.5,.08],[.5,.08,0,0]],"C":[[.52,.85,.3,1],[.3,1,.05,.8],[.05,.8,.05,.2],[.05,.2,.3,0],[.3,0,.52,.15]],
 "L":[[0,1,0,0],[0,0,.45,0]],"O":[[.3,1,.05,.75],[.05,.75,.05,.25],[.05,.25,.3,0],[.3,0,.55,.25],[.55,.25,.55,.75],[.55,.75,.3,1]],"R":[[0,0,0,1],[0,1,.45,.9],[.45,.9,.45,.58],[.45,.58,0,.48],[.2,.48,.5,0]],"Y":[[0,1,.28,.5],[.56,1,.28,.5],[.28,.5,.28,0]]}

static func letters(t:Trim,text:String,at:Vector3,tall:float,code:String):
 var x=0.
 for i in text.length():
  # Two of them went out years ago.
  t.tint(code if not i in [3,7] else "6b4a40",not i in [3,7])
  for s in STROKES.get(text[i],[]): t.beam(at+Vector3((x+s[0])*tall,s[1]*tall,0.),at+Vector3((x+s[2])*tall,s[3]*tall,0.),.12*tall,.07)
  x+=.92 if text[i]!=" " else .5

func bungalow(t:Trim):
 t.clad("8c7251",Trim.PLANKS,true).slab(Vector3(-2.9,.35,-2.3),Vector3(2.9,.5,3.6))
 t.clad(OLD_WOOD,Trim.PLANKS)
 for x in [-2.7,0.,2.7]: for z in [-2.1,.8,3.4]: t.slab(Vector3(x-.1,-1.5,z-.1),Vector3(x+.1,.36,z+.1))
 t.clad("d9c79a",Trim.PLASTER).slab(Vector3(-2.5,.5,-2.),Vector3(2.5,2.75,1.7))
 t.clad(WOOD,Trim.PLANKS)
 for x in [-2.7,2.7]: t.slab(Vector3(x-.07,.5,3.3),Vector3(x+.07,2.5,3.44))
 t.door(Vector3(-.9,.5,1.7),Vector3.BACK,.95,1.95,"2f7f8a",Trim.SHUTTER,"f2ead6").window(Vector3(1.1,1.65,1.7),Vector3.BACK,1.2,1.,"f2ead6",1)
 for s in [-1.,1.]: t.window(Vector3(s*2.5,1.65,-.2),Vector3(s,0.,0.),1.1,.95,"f2ead6",1)
 t.frame=Transform3D(Basis.IDENTITY,Vector3(0.,0.,.65))
 t.clad("b0904f",Trim.THATCH).hip(5.4,5.6,2.6,2.,.45,.22)
 t.frame=Transform3D.IDENTITY
 t.clad("b9a988",Trim.STONE).steps(Vector3(0.,0.,4.5),Vector3.FORWARD,1.4,3,.165,.3)
 t.cloth("e7d9b0").limb([Vector3(-2.4,1.6,3.2),Vector3(-1.5,1.05,3.),Vector3(-.5,1.0,2.9),Vector3(.3,1.5,2.7)],[Vector2(.05,.03),Vector2(.1,.34),Vector2(.1,.34),Vector2(.05,.03)],8,Vector3.UP)
 t.solid_box(Vector3(-2.9,-1.,-2.3),Vector3(2.9,.5,3.6)).solid_box(Vector3(-2.5,.4,-2.),Vector3(2.5,2.75,1.7)).solid_box(Vector3(-2.7,2.6,-2.),Vector3(2.7,4.2,3.)).solid_box(Vector3(-.7,-.5,3.6),Vector3(.7,.33,4.5))

# Raised, since nobody digs into this ground. Still full, and green by now.
func pool(t:Trim):
 t.clad("cbbd9d",Trim.STONE)
 for s in [-1.,1.]:
  t.slab(Vector3(-5.,-1.2,s*2.9-.45),Vector3(5.,.62,s*2.9+.45),.03).solid_box(Vector3(-5.,-1.2,s*2.9-.45),Vector3(5.,.62,s*2.9+.45))
  t.slab(Vector3(s*4.6-.45,-1.2,-3.3),Vector3(s*4.6+.45,.62,3.3),.03).solid_box(Vector3(s*4.6-.45,-1.2,-3.3),Vector3(s*4.6+.45,.62,3.3))
 t.clad("3f9aa0",Trim.TILES,true).slab(Vector3(-4.3,-.1,-2.6),Vector3(4.3,.12,2.6))
 t.tint("2f8f86").slab(Vector3(-4.3,.3,-2.6),Vector3(4.3,.42,2.6))
 for i in 9: t.cloth("6a8f3d" if i%2 else "a8743f").slab(Vector3(-3.8+i*.9,.421,-1.8+1.7*sin(i*2.1)),Vector3(-3.55+i*.9,.43,-1.6+1.7*sin(i*2.1)))
 t.tint("c9ccc6")
 for s in [-1.,1.]: t.rod([Vector3(3.2+s*.25,.3,-2.4),Vector3(3.2+s*.25,1.35,-2.5),Vector3(3.2+s*.25,1.35,-3.1),Vector3(3.2+s*.25,.6,-3.15)],.025,6)
 t.solid_box(Vector3(-4.3,-1.,-2.6),Vector3(4.3,.3,2.6))

func lounger(t:Trim):
 t.clad("8c7251",Trim.PLANKS,true).slab(Vector3(-.34,.28,-.9),Vector3(.34,.34,.45)).box(Vector3(0.,.5,.75),Vector3(.68,.06,.75),Vector3(-.6,0.,0.))
 t.cloth("f0ead8").slab(Vector3(-.3,.34,-.88),Vector3(.3,.41,.45),.02).cloth("2f7f8a").slab(Vector3(-.305,.345,-.3),Vector3(.305,.415,.0))
 t.clad(WOOD,Trim.PLANKS)
 for s in [-1.,1.]: for z in [-.75,.4]: t.slab(Vector3(s*.3-.03,-.2,z-.03),Vector3(s*.3+.03,.3,z+.03))
 # A faded parasol, one panel torn off.
 t.tint("d8d4c4").rod([Vector3(.8,-.3,.1),Vector3(.8,2.3,.1)],.03,6)
 for i in 7:
  var a=TAU*i/8.
  var b=TAU*(i+1)/8.
  var m=Vector3(.8,2.38,.1)
  t.cloth("d9785a" if i%2 else "f0ead8")
  t.face([m,m+Vector3(cos(a)*1.25,-.42,sin(a)*1.25),m+Vector3(cos(b)*1.25,-.42,sin(b)*1.25)],Vector3.UP)
  t.face([m-Vector3.UP*.01,m+Vector3(cos(a)*1.25,-.43,sin(a)*1.25),m+Vector3(cos(b)*1.25,-.43,sin(b)*1.25)],Vector3.DOWN)
 t.solid_box(Vector3(-.34,-.2,-.9),Vector3(.34,.45,1.))

func beach_bar(t:Trim):
 t.clad("8c7251",Trim.PLANKS,true).slab(Vector3(-2.2,-.6,-1.8),Vector3(2.2,.12,1.8))
 t.clad(OLD_WOOD,Trim.PLANKS)
 for x in [-2.,2.]: for z in [-1.6,1.6]: t.tube(Vector3(x,1.,z),.09,.08,3.1,Vector3.ZERO,8)
 t.clad("b0904f",Trim.THATCH).hip(4.4,3.6,2.45,1.5,.6,.2)
 t.clad("2f7f8a",Trim.PLANKS).slab(Vector3(-1.8,.12,.9),Vector3(1.8,1.1,1.1)).clad(WOOD,Trim.PLANKS,true).slab(Vector3(-2.,1.1,.7),Vector3(2.,1.18,1.4))
 t.clad(WOOD,Trim.PLANKS).slab(Vector3(-1.7,.12,-1.5),Vector3(1.7,1.9,-1.2))
 for i in 9: t.tint(["5f8f5a","a8743f","d8d4c4"][i%3]).tube(Vector3(-1.4+i*.34,1.35,-1.12),.05,.045,.28,Vector3.ZERO,8)
 for i in 3: t.clad(WOOD,Trim.PLANKS).tube(Vector3(-1.2+i*1.2,.72,2.1),.2,.2,.06,Vector3.ZERO,12).tube(Vector3(-1.2+i*1.2,.3,2.1),.05,.07,.8,Vector3.ZERO,6)
 t.solid_box(Vector3(-2.2,-.6,-1.8),Vector3(2.2,.12,1.8)).solid_box(Vector3(-2.,.1,.7),Vector3(2.,1.18,1.4)).solid_box(Vector3(-1.7,.1,-1.5),Vector3(1.7,1.9,-1.15)).solid_box(Vector3(-2.3,2.4,-1.9),Vector3(2.3,3.5,1.9))

# ---- Where stolen trucks go ----

# An old barn from outside, and a workshop behind its door. Wide enough for the truck.
func hideaway(t:Trim):
 t.clad(CONCRETE,Trim.CONCRETE)
 wall(t,Vector3(-3.7,-1.6,-5.4),Vector3(3.7,.06,5.4))
 t.slab(Vector3(-2.5,-1.4,5.3),Vector3(2.5,.03,8.)).solid_box(Vector3(-2.5,-1.4,5.3),Vector3(2.5,.03,8.))
 var tone="7a5a42"
 t.clad(tone,Trim.PLANKS)
 wall(t,Vector3(-3.6,0.,-5.2),Vector3(-3.35,3.9,5.2))
 wall(t,Vector3(3.35,0.,-5.2),Vector3(3.6,3.9,5.2))
 wall(t,Vector3(-3.6,0.,-5.2),Vector3(3.6,3.9,-4.95))
 for s in [-1.,1.]: wall(t,Vector3(minf(s*2.3,s*3.6),0.,4.95),Vector3(maxf(s*2.3,s*3.6),3.9,5.2))
 wall(t,Vector3(-2.4,3.5,4.95),Vector3(2.4,3.9,5.2))
 for s in [-1.,1.]: t.plate([Vector3(-3.6,3.9,s*5.2),Vector3(3.6,3.9,s*5.2),Vector3(0.,6.,s*5.2)],.2,Vector3(0.,0.,s))
 t.clad("6b4232",Trim.IRON).gable(7.2,10.4,3.9,2.1,.5,1,.08)
 t.solid_box(Vector3(-4.,3.8,-5.7),Vector3(4.,5.,5.7)).solid_box(Vector3(-1.9,5.,-5.7),Vector3(1.9,6.,5.7))
 t.clad(OLD_WOOD,Trim.PLANKS)
 for i in 5: for s in [-1.,1.]: t.slab(Vector3(s*3.6-.09,-.6,-5.2+i*2.6-.09),Vector3(s*3.6+.13*s+.09,3.9,-5.2+i*2.6+.09))
 for i in 3: vine(t,Vector3(-3.1+i*3.,4.1-.1*i,5.3),Vector3.BACK,1.2+.5*i,i+21)
 # The workshop: lights, a bench, tools, tyres, a can.
 for z in [-3.,1.]: t.tint(DARK).slab(Vector3(-1.,3.55,z-.12),Vector3(1.,3.65,z+.12)).tint("fff0cf",true).slab(Vector3(-.9,3.52,z-.06),Vector3(.9,3.555,z+.06))
 t.clad(WOOD,Trim.PLANKS,true).slab(Vector3(-3.3,.85,-4.9),Vector3(-.4,.93,-4.1)).solid_box(Vector3(-3.3,0.,-4.9),Vector3(-.4,.93,-4.1))
 t.clad(OLD_WOOD,Trim.PLANKS)
 for x in [-3.2,-.55]: t.slab(Vector3(x-.05,0.,-4.8),Vector3(x+.05,.86,-4.2))
 for i in 7: t.tint("a7aaa4" if i%2 else "b8322a").slab(Vector3(-3.+i*.36,1.5,-4.94),Vector3(-2.93+i*.36,1.9+.12*(i%3),-4.9))
 for i in 4: t.cloth("1b1a19").tube(Vector3(2.7,.16+i*.27,-4.2),.42,.42,.25,Vector3.ZERO,16)
 t.solid_box(Vector3(2.25,0.,-4.65),Vector3(3.15,1.1,-3.75))
 t.tint("8f3b2c").slab(Vector3(1.6,.06,-4.7),Vector3(1.95,.55,-4.45),.03)

# Hangs by its top edge at 0 and swings up.
func hideaway_door(t:Trim):
 for i in 10: t.clad(["6f5039","7a5a42","644732"][i%3],Trim.PLANKS).slab(Vector3(-2.3+i*.46,-3.46,-.05),Vector3(-1.86+i*.46,0.,.05))
 t.clad(OLD_WOOD,Trim.PLANKS).slab(Vector3(-2.28,-.5,.05),Vector3(2.28,-.3,.11)).slab(Vector3(-2.28,-3.1,.05),Vector3(2.28,-2.9,.11)).beam(Vector3(-2.1,-2.9,.09),Vector3(2.1,-.5,.09),.2,.05)
 t.solid_box(Vector3(-2.35,-3.5,-.1),Vector3(2.35,0.,.1))
