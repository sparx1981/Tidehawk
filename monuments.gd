extends RefCounted
# The great landmarks of the mainland, and the boards along its roads. Each model stands on
# y=0 and its front faces +Z. The dam is the exception: y=0 is the water below it, and the
# middle of its upstream face is at z=0.
const Trim=preload("res://walls/trim.gd")
const Mason=preload("res://walls/mason.gd")
const Foundry=preload("res://foundry.gd")
const SOURCES=["res://forge.gd","res://walls/trim.gd","res://monuments.gd"]
const KEYS=["dam","powerhouse","switchyard","pylon","cathedral","board","board_wreck"]
const DARK="2b2f2e"
const STEEL="6f7674"
const CONCRETE="98948a"
const LAMP="ffdca8"
static var stock={}

static func catalogue() -> Dictionary: return {"name":"monuments","keys":KEYS,"shape":shape,"sources":SOURCES}

static func shape(key:String) -> RefCounted:
 var t=Trim.new()
 load("res://monuments.gd").new().call(key,t)
 return t

static func mesh(key:String) -> ArrayMesh:
 if stock.is_empty(): stock=Foundry.supply("monuments",SOURCES,KEYS,shape)
 return stock[key]

static func piece(parent:Node3D,key:String,p:Vector3,yaw=0.,size=Vector3.ONE) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh(key)
 node.material_override=Mason.coats()[1]
 parent.add_child(node)
 node.position=p
 node.rotation.y=yaw
 node.scale=size
 node.set_meta("piece",key)
 return node

func slice(t:Trim,outline:Array,from:float,to:float,soft=.05):
 var before=t.frame
 t.frame=before*Transform3D(Basis.IDENTITY,Vector3((from+to)*.5,0.,0.))
 t.prism(outline.map(func(p): return Vector2(p[0],p[1])),to-from,to-from,soft)
 t.frame=before

# ---- The dam: a wall of concrete with a road on top and three open gates in the middle ----

const HIGH=37.4
const WING=78.           # Half its length. The ends stand in the rock.
const GATES=17.          # Half the width of the gates and the water below them.

# How far the face reaches downstream at a height.
static func face_at(y:float) -> float: return 5. if y>33.6 else lerpf(5.,30.,clampf((33.6-y)/31.,0.,1.))

# The same, by how far downstream a point lies.
static func face_at_u(out:float) -> float: return lerpf(33.6,2.6,clampf((out-5.)/25.,0.,1.))

func dam(t:Trim):
 var shades=["98948a","8f8b81","9f9b91","8b877c","959187"]
 var wide=(WING-GATES)/6.
 for side in [-1.,1.]:
  for i in 6:
   var a=GATES+wide*i
   var span=[side*(a+.05),side*(a+wide-.05)]
   span.sort()
   t.clad(shades[(i*3+int(side)+1)%5],Trim.CONCRETE)
   slice(t,[[-4.,HIGH-.5],[5.,HIGH-.5],[5.,33.6],[30.,2.6],[30.,-16.],[-4.,-16.]],span[0],span[1],.09)
   # Casting lines across the face, and streaks where the joints leak.
   t.clad("7d796f",Trim.CONCRETE)
   for y in [8.,14.,20.,26.]:
    var z=face_at(y)
    t.beam(Vector3(span[0],y,z+.02),Vector3(span[1],y,z+.02),.10,.10)
  # A gallery along the face, with a rail and doors into the wall.
  t.clad("86827a",Trim.CONCRETE).slab(Vector3(side*GATES,17.1,10.),Vector3(side*70.,17.5,19.9),.03)
  t.tint("8f6a3a").railing(Vector3(side*(GATES+1.),17.5,19.75),Vector3(side*69.5,17.5,19.75),1.,.9,.05)
  for x in [27.,46.,64.]:
   t.clad("85817a",Trim.CONCRETE).slab(Vector3(side*x-1.3,17.4,13.),Vector3(side*x+1.3,20.6,18.4),.04)
   t.door(Vector3(side*x,17.5,18.4),Vector3.BACK,1.2,2.2,"5f6f6c",Trim.IRON)
 spillway(t)
 crown(t)
 # What is solid: steps that follow the slope of the face.
 for k in 3:
  for side in [-1.,1.]:
   var a=side*(GATES+k*20.34)
   var b=side*(GATES+(k+1)*20.34)
   for tier in [[-16.,6.,27.5],[6.,14.,21.],[14.,22.,15.],[22.,30.,8.6],[30.,HIGH,5.4]]:
    t.solid_box(Vector3(minf(a,b),tier[0],-4.6),Vector3(maxf(a,b),tier[1],tier[2]))
 for tier in [[-16.,3.5,37.],[3.5,12.,24.],[12.,20.,17.],[20.,28.,10.5],[28.,33.,5.]]: t.solid_box(Vector3(-GATES,tier[0],-4.),Vector3(GATES,tier[1],tier[2]))
 t.solid_box(Vector3(-GATES,36.4,-4.6),Vector3(GATES,HIGH,5.4))

func spillway(t:Trim):
 # The water runs over a rounded lip, down a smooth chute and off an upturned end.
 t.clad("8d9087",Trim.CONCRETE)
 slice(t,[[-4.,-16.],[-4.,32.2],[-1.,33.2],[3.,32.6],[7.,30.4],[11.,26.4],[29.,4.],[29.,-16.]],-GATES,GATES,.05)
 slice(t,[[29.,-16.],[29.,4.],[33.,2.6],[37.,2.9],[37.,-16.]],-GATES,GATES,.05)
 t.clad("84807a",Trim.CONCRETE)
 for s in [-1.,1.]:
  slice(t,[[5.,34.4],[11.,29.4],[29.,6.8],[33.6,5.4],[37.6,5.2],[37.6,-12.],[5.,-12.]],s*GATES-.55,s*GATES+.55,.05)
 t.clad("918d83",Trim.CONCRETE)
 for x in [-16.8,-5.6,5.6,16.8]:
  slice(t,[[-7.6,18.],[-7.6,HIGH-.6],[6.,HIGH-.6],[10.,29.2],[10.,26.],[2.,18.]],x-.8,x+.8,.12)
  # Pointed noses on the upstream side.
  t.tube(Vector3(x,27.4,-7.6),.8,.8,18.6,Vector3.ZERO,10)
 # Steel gates, drawn up out of the water, and the hoists that lift them.
 for x in [-11.2,0.,11.2]:
  t.clad("7c4a36",Trim.RUST)
  for k in 4:
   var a=-.30+k*.20
   t.box(Vector3(x,35.05+k*.50,-.9+sin(a)*.5),Vector3(9.5,.56,.14),Vector3(a,0.,0.),Vector2.ONE,.02)
  t.tint("6a4434")
  for s in [-3.6,0.,3.6]: t.beam(Vector3(x+s,34.9,-.6),Vector3(x+s,36.7,-.6),.20,.34)
  for s in [-4.5,4.5]: t.beam(Vector3(x+s,35.2,-.7),Vector3(x+s,33.9,4.6),.24,.32)
  t.clad("5f6f6c",Trim.IRON).box(Vector3(x,HIGH+.85,-3.3),Vector3(2.4,1.7,1.5),Vector3.ZERO,Vector2.ONE,.04)
  t.tint(DARK).tube(Vector3(x,HIGH+.9,-2.4),.30,.30,3.8,Vector3(0.,0.,PI*.5),12)
  t.tint("c9a23a").slab(Vector3(x-1.25,HIGH+.02,-2.52),Vector3(x+1.25,HIGH+.22,-2.48))

func crown(t:Trim):
 # The road along the top.
 t.clad("7f7c75",Trim.CONCRETE)
 for i in 12:
  var a=lerpf(-WING,WING,i/12.)
  var b=lerpf(-WING,WING,(i+1)/12.)
  t.slab(Vector3(a+.02,HIGH-.55,-4.7),Vector3(b-.02,HIGH,5.5),.04)
 t.cloth("57554f").slab(Vector3(-WING,HIGH-.01,-2.3),Vector3(WING,HIGH+.015,3.9))
 t.cloth("c9bd8d")
 for s in [-2.1,3.7]: t.slab(Vector3(-WING,HIGH,s-.06),Vector3(WING,HIGH+.024,s+.06))
 for i in 26:
  var x=-75.+i*6.
  if x>-52. and x<-22.: continue
  t.slab(Vector3(x-1.3,HIGH,.74),Vector3(x+1.3,HIGH+.024,.86))
 # A painted H: room for a helicopter.
 t.cloth("e6ddba")
 for s in [-1.,1.]: t.slab(Vector3(-37.+s*1.1-.2,HIGH,-.9),Vector3(-37.+s*1.1+.2,HIGH+.026,2.5))
 t.slab(Vector3(-38.,HIGH,.6),Vector3(-36.,HIGH+.026,1.))
 # Parapets with a coping, in lengths.
 for z in [-4.55,5.35]:
  for i in 26:
   var a=-WING+i*6.
   t.clad("949086",Trim.CONCRETE).slab(Vector3(a+.03,HIGH,z-.13),Vector3(a+5.97,HIGH+.86,z+.13),.02)
   t.clad("a39f95",Trim.CONCRETE).slab(Vector3(a+.01,HIGH+.86,z-.19),Vector3(a+5.99,HIGH+.97,z+.19),.02)
   t.clad("8b877d",Trim.CONCRETE).slab(Vector3(a-.22,HIGH,z-.20),Vector3(a+.22,HIGH+1.04,z+.20),.02)
 # Two towers over the intakes, on shafts that stand in the reservoir.
 for s in [-1.,1.]:
  var x=s*60.
  t.clad("918d83",Trim.CONCRETE).slab(Vector3(x-3.2,14.,-10.6),Vector3(x+3.2,HIGH,-4.),.08)
  t.own(.9).clad("b3ab97",Trim.PLASTER).slab(Vector3(x-2.9,HIGH,-10.3),Vector3(x+2.9,HIGH+5.2,-5.),.03)
  t.clad("a39f95",Trim.CONCRETE).slab(Vector3(x-3.3,HIGH+5.2,-10.7),Vector3(x+3.3,HIGH+5.55,-4.6),.03)
  t.clad("8a867c",Trim.CONCRETE)
  for c in [-2.75,2.75]: t.slab(Vector3(x+c-.3,HIGH,-10.45),Vector3(x+c+.3,HIGH+5.2,-4.86))
  for k in [-1.3,1.3]: t.window(Vector3(x+k,HIGH+2.9,-10.3),Vector3.FORWARD,1.1,2.4)
  for k in [-9.,-7.6,-6.2]:
   t.window(Vector3(x+2.9,HIGH+2.9,k),Vector3.RIGHT,.8,2.4)
   t.window(Vector3(x-2.9,HIGH+2.9,k),Vector3.LEFT,.8,2.4)
  t.door(Vector3(x,HIGH,-5.),Vector3.BACK,1.4,2.5,"5f6f6c",Trim.IRON)
  t.window(Vector3(x,HIGH+3.9,-5.),Vector3.BACK,1.4,.9)
  t.tint(STEEL).rod([Vector3(x+2.2,HIGH+5.5,-9.6),Vector3(x+2.2,HIGH+9.2,-9.6)],.05,6)
  t.solid_box(Vector3(x-3.2,14.,-10.6),Vector3(x+3.2,HIGH+5.55,-4.6))
 for x in [-70.,-49.,24.,45.,70.]: lamp(t,Vector3(x,HIGH,5.1),Vector3.FORWARD)

func lamp(t:Trim,foot:Vector3,way:Vector3,tall=4.6):
 var top=foot+Vector3.UP*tall
 t.tint("4b5553").tube(foot+Vector3.UP*.25,.14,.12,.5,Vector3.ZERO,8)
 t.rod([foot,top,top+way*.5+Vector3.UP*.25,top+way*1.5+Vector3.UP*.3],.055,6)
 t.box(top+way*1.6+Vector3.UP*.27,Vector3(.24,.12,.24)+way.abs()*.42,Vector3.ZERO,Vector2.ONE,.02)
 t.tint(LAMP,true).slab(top+way*1.6+Vector3(-.10,.18,-.10)-way.abs()*.15,top+way*1.6+Vector3(.10,.21,.10)+way.abs()*.15)

# ---- At the foot of the dam ----

# A terrace in the water. Steps lead down to a landing for boats.
func terrace(t:Trim,w:float,d:float,top:float):
 t.clad("8d897f",Trim.CONCRETE).slab(Vector3(-w*.5,-16.,-d*.5),Vector3(w*.5,top,d*.5),.06)
 t.clad("a09c92",Trim.CONCRETE).slab(Vector3(-w*.5-.15,top-.35,-d*.5),Vector3(w*.5+.15,top+.02,d*.5+.15),.04)
 t.clad("59574f",Trim.CONCRETE).slab(Vector3(-w*.5-.03,-1.,-d*.5),Vector3(w*.5+.03,.45,d*.5+.03))
 t.tint(DARK)
 for i in int(w/4.): t.tube(Vector3(-w*.5+2.+i*4.,.9,d*.5+.16),.17,.17,1.3,Vector3.ZERO,8)

func powerhouse(t:Trim):
 var top=2.2
 terrace(t,37.,18.,top)
 var w=30.
 var d=11.
 var z0=-7.6
 var z1=z0+d
 var eaves=top+9.4
 t.clad("b9b09a",Trim.PLASTER).slab(Vector3(-w*.5,top,z0),Vector3(w*.5,eaves,z1))
 t.clad("8a857a",Trim.STONE).slab(Vector3(-w*.5-.12,top,z0-.12),Vector3(w*.5+.12,top+1.1,z1+.12),.03)
 t.clad("a59c86",Trim.PLASTER)
 for i in 7:
  var x=-w*.5+i*w/6.
  t.slab(Vector3(x-.38,top,z1-.2),Vector3(x+.38,eaves+.1,z1+.28),.03)
 for z in [z0+.3,z0+d*.5,z1-.3]: for s in [-1.,1.]: t.slab(Vector3(s*w*.5-.24,top,z-.38),Vector3(s*w*.5+.24,eaves+.1,z+.38),.03)
 # Tall windows light the turbine hall.
 for i in 6:
  var x=-w*.5+(i+.5)*w/6.
  if i==4:
   t.clad("5f6f6c",Trim.SHUTTER).slab(Vector3(x-1.6,top,z1),Vector3(x+1.6,top+3.9,z1+.08))
   t.tint(DARK).slab(Vector3(x-1.75,top+3.9,z1),Vector3(x+1.75,top+4.15,z1+.2))
   t.window(Vector3(x,top+6.4,z1),Vector3.BACK,2.5,3.1,"3c4a48",3)
  else:
   t.window(Vector3(x,top+4.9,z1),Vector3.BACK,2.5,6.1,"3c4a48",3)
   t.tint("3c4a48")
   for k in 4: t.slab(Vector3(x-1.25,top+2.9+k*1.3,z1),Vector3(x+1.25,top+2.95+k*1.3,z1+.07))
   t.clad("a39f95",Trim.CONCRETE).slab(Vector3(x-1.45,top+1.65,z1),Vector3(x+1.45,top+1.84,z1+.26),.02)
 for s in [-1.,1.]: for z in [z0+d*.27,z0+d*.73]: t.window(Vector3(s*w*.5,top+4.9,z),Vector3(s,0.,0.),2.3,6.1,"3c4a48",3)
 # Cornice, parapet and a lantern roof over the cranes.
 t.clad("a39f95",Trim.CONCRETE).slab(Vector3(-w*.5-.5,eaves,z0-.5),Vector3(w*.5+.5,eaves+.4,z1+.5),.04)
 for z in [z0-.2,z1+.2]: t.slab(Vector3(-w*.5-.2,eaves+.4,z-.16),Vector3(w*.5+.2,eaves+1.15,z+.16),.03)
 for s in [-1.,1.]: t.slab(Vector3(s*(w*.5+.05)-.16,eaves+.4,z0-.2),Vector3(s*(w*.5+.05)+.16,eaves+1.15,z1+.2),.03)
 t.clad("b9b09a",Trim.PLASTER).slab(Vector3(-11.,eaves+.4,z0+3.2),Vector3(11.,eaves+2.5,z1-3.2))
 for i in 8:
  for s in [-1.,1.]: t.window(Vector3(-9.6+i*2.74,eaves+1.55,(z0+z1)*.5+s*(d*.5-3.2)),Vector3(0.,0.,s),2.1,1.2,"3c4a48",1)
 t.clad("6d7a76",Trim.IRON).slab(Vector3(-11.5,eaves+2.5,z0+2.7),Vector3(11.5,eaves+2.7,z1-2.7),.02)
 for x in [-7.,0.,7.]: t.tint(STEEL).tube(Vector3(x,eaves+3.1,z0+d*.5),.45,.45,.8,Vector3.ZERO,12).tube(Vector3(x,eaves+3.65,z0+d*.5),.75,.2,.35,Vector3.ZERO,12)
 # Where the water leaves the turbines.
 for i in 4:
  var x=-12.+i*8.
  t.tint("10191b").slab(Vector3(x-2.2,-1.,8.96),Vector3(x+2.2,1.25,9.06))
  t.clad("a39f95",Trim.CONCRETE).slab(Vector3(x-2.5,1.25,9.),Vector3(x+2.5,1.6,9.22),.02)
  for s in [-1.,1.]: t.slab(Vector3(x+s*2.35-.15,-1.,9.),Vector3(x+s*2.35+.15,1.3,9.2),.02)
 t.tint("8f6a3a")
 t.railing(Vector3(-18.2,top,8.8),Vector3(8.,top,8.8),1.,.9,.05).railing(Vector3(12.,top,8.8),Vector3(18.2,top,8.8),1.,.9,.05)
 t.clad("8d897f",Trim.CONCRETE).steps(Vector3(10.,.2,11.6),Vector3.FORWARD,3.4,8,.25,.32)
 for x in [-13.,13.]: lamp(t,Vector3(x,top,8.4),Vector3.FORWARD,4.2)
 t.solid_box(Vector3(-18.5,-16.,-9.),Vector3(18.5,top,9.)).solid_box(Vector3(-w*.5-.4,top,z0-.4),Vector3(w*.5+.4,eaves+.9,z1+.4)).solid_box(Vector3(-11.5,eaves,z0+2.7),Vector3(11.5,eaves+2.7,z1-2.7))
 t.solid_box(Vector3(8.3,-2.,9.),Vector3(11.7,1.2,10.4))

# Transformers stand here under a gantry. hostile_kit.gd has them, because they can be destroyed.
const PLINTHS=[-11.,0.,11.]
func switchyard(t:Trim):
 var top=2.2
 terrace(t,37.,18.,top)
 t.clad("8f8a7e",Trim.GRAVEL).slab(Vector3(-17.6,top,-8.4),Vector3(17.6,top+.05,8.2))
 for x in PLINTHS:
  t.clad("a09c92",Trim.CONCRETE).slab(Vector3(x-2.3,top,-3.1),Vector3(x+2.3,top+.35,2.1),.03)
 # Walls that keep a fire from the next one.
 for x in [-5.5,5.5]: t.clad("989489",Trim.CONCRETE).slab(Vector3(x-.18,top,-5.),Vector3(x+.18,top+4.2,3.4),.03)
 gantry(t,top)
 t.tint("8f6a3a").railing(Vector3(-18.2,top,8.8),Vector3(8.,top,8.8),1.,.9,.05).railing(Vector3(12.,top,8.8),Vector3(18.2,top,8.8),1.,.9,.05)
 t.clad("8d897f",Trim.CONCRETE).steps(Vector3(10.,.2,11.6),Vector3.FORWARD,3.4,8,.25,.32)
 for x in [-15.,15.]: lamp(t,Vector3(x,top,8.2),Vector3.FORWARD,4.2)
 t.solid_box(Vector3(-18.5,-16.,-9.),Vector3(18.5,top,9.)).solid_box(Vector3(8.3,-2.,9.),Vector3(11.7,1.2,10.4))
 for x in [-5.5,5.5]: t.solid_box(Vector3(x-.2,top,-5.),Vector3(x+.2,top+4.2,3.4))
 for x in [-16.5,16.5]: t.solid_box(Vector3(x-.5,top,-7.),Vector3(x+.5,top+12.,-6.))

func insulator(t:Trim,a:Vector3,b:Vector3,r=.11):
 var n=maxi(3,int(a.distance_to(b)/.16))
 t.tint("5a3f34")
 var way=(b-a).normalized()
 var turn=Basis(Quaternion(Vector3.UP,way)).get_euler()
 for i in n: t.tube(a.lerp(b,(i+.5)/n),r,r*.55,.07,turn,8)
 t.tint("8a8f8c").rod([a,b],.03,5)

func gantry(t:Trim,top:float):
 t.tint("7d8784")
 for x in [-16.5,0.,16.5]:
  if x!=0.: t.lattice(Vector3(x,top,-6.5),Vector3(x,top+12.,-6.5),.9,8,.09,.7)
 t.lattice(Vector3(-16.5,top+10.4,-6.5),Vector3(16.5,top+10.4,-6.5),.8,18,.08)
 for x in PLINTHS:
  for k in [-1.5,0.,1.5]:
   insulator(t,Vector3(x+k,top+10.,-6.5),Vector3(x+k,top+8.5,-6.3))
   t.tint(DARK).rod([Vector3(x+k,top+8.5,-6.3),Vector3(x+k,top+6.2,-3.6),Vector3(x+k*.7,top+4.5,-1.2)],.022,5)

func pylon(t:Trim):
 for x in [-1.9,1.9]: for z in [-1.9,1.9]: t.clad("8d897f",Trim.CONCRETE).slab(Vector3(x-.45,-4.,z-.45),Vector3(x+.45,.5,z+.45),.03)
 t.tint("848d8a")
 t.lattice(Vector3(0.,.4,0.),Vector3(0.,14.,0.),3.8,6,.13,.42)
 t.lattice(Vector3(0.,14.,0.),Vector3(0.,25.,0.),1.6,8,.10,.55)
 for y in [15.5,19.,22.5]:
  var reach=4.6-(y-15.5)*.18
  for s in [-1.,1.]:
   for z in [-.5,.5]:
    t.beam(Vector3(0.,y,z),Vector3(s*reach,y+.15,0.),.09)
   t.beam(Vector3(0.,y+1.5,0.),Vector3(s*reach,y+.15,0.),.08)
   insulator(t,Vector3(s*(reach-.1),y+.1,0.),Vector3(s*(reach-.1),y-1.5,0.),.13)
   t.tint("848d8a")
 t.solid_box(Vector3(-1.6,-1.,-1.6),Vector3(1.6,9.,1.6)).solid_box(Vector3(-.8,9.,-.8),Vector3(.8,25.,.8))

# ---- The cathedral of the old city ----

const STUCCO="d9c9a6"
const SHELL="bca788"      # Cut coral stone.
const CLAY="9c5638"
const HALL=12.5           # Top of the walls of the nave.

# A tall opening with a round head: glass or a door, in a stone frame.
func arch(t:Trim,foot:Vector3,out:Vector3,wide:float,tall:float,frame=SHELL,deep=.16,dark="18323d"):
 var right=Vector3.UP.cross(out).normalized()
 var spring=tall-wide*.5
 var curve=func(r:float,a:float): return foot+right*cos(a)*r+Vector3.UP*(spring+sin(a)*r)
 var outline=[foot-right*wide*.5,foot+right*wide*.5]
 for i in 9: outline.append(curve.call(wide*.5,PI*i/8.))
 t.tint(dark).plate(outline.map(func(p): return p+out*.03),.05,out)
 t.clad(frame,Trim.STONE)
 var size=func(w,h,d): return right.abs()*w+Vector3.UP*h+out.abs()*d
 for s in [-1.,1.]: t.box(foot+right*s*(wide*.5+.12)+Vector3.UP*spring*.5+out*deep*.5,size.call(.24,spring,deep),Vector3.ZERO,Vector2.ONE,.015)
 for i in 8:
  var a:Vector3=curve.call(wide*.5+.12,PI*i/8.)
  var b:Vector3=curve.call(wide*.5+.12,PI*(i+1)/8.)
  t.beam(a+out*deep*.5,b+out*deep*.5,.24 if out.z==0. else deep,deep if out.z==0. else .24)
 t.tint("3b352c")
 for k in int(wide/.55): t.box(foot+right*((k+1.)/(int(wide/.55)+1.)-.5)*wide+Vector3.UP*spring*.5+out*.05,size.call(.05,spring,.04),Vector3.ZERO,Vector2.ONE,0.)
 t.box(foot+Vector3.UP*spring+out*.05,size.call(wide,.06,.04),Vector3.ZERO,Vector2.ONE,0.)

# A moulding round a block: a thin step under a wider one.
func cornice(t:Trim,a:Vector3,b:Vector3,reach=.35):
 t.clad(SHELL,Trim.STONE)
 t.slab(a-Vector3(reach*.5,.30,reach*.5),b+Vector3(reach*.5,0.,reach*.5)-Vector3.UP*(b.y-a.y),.02)
 t.slab(a-Vector3(reach,0.,reach),b+Vector3(reach,0.,reach),.03)

func cross(t:Trim,foot:Vector3,tall=2.4):
 t.tint("b99a4a").slab(foot+Vector3(-.08,0.,-.08),foot+Vector3(.08,tall,.08),.02).slab(foot+Vector3(-tall*.30,tall*.62,-.07),foot+Vector3(tall*.30,tall*.62+.16,.07),.02)
 t.ball(foot,Vector3.ONE*.26,Vector3.ZERO,10)

# One of the two bell towers. The corners wear stone.
func belfry(t:Trim,x:float,z:float,top:float):
 var r=3.3
 var c=Vector3(x,0.,z)
 t.clad(STUCCO,Trim.PLASTER).slab(c+Vector3(-r,-.2,-r),c+Vector3(r,16.,r))
 t.clad(SHELL,Trim.STONE)
 for sx in [-1.,1.]: for sz in [-1.,1.]:
  for k in 10: t.slab(c+Vector3(sx*r-.34-.10*(k%2),k*1.6,sz*r-.34-.10*(k%2)),c+Vector3(sx*r+.34+.10*(k%2),k*1.6+1.56,sz*r+.34+.10*(k%2)),.02)
 t.slab(c+Vector3(-r-.3,-.2,-r-.3),c+Vector3(r+.3,1.2,r+.3),.04)
 cornice(t,c+Vector3(-r,16.,-r),c+Vector3(r,16.5,r),.55)
 cornice(t,c+Vector3(-r,8.1,-r),c+Vector3(r,8.35,r),.22)
 # The bell room: four piers, arches between them and a bell.
 var h=16.5
 t.clad(STUCCO,Trim.PLASTER)
 for sx in [-1.,1.]: for sz in [-1.,1.]: t.slab(c+Vector3(sx*2.95-.0,h,sz*2.95),c+Vector3(sx*1.35,h+5.6,sz*1.35),.03)
 t.slab(c+Vector3(-2.95,h+4.7,-2.95),c+Vector3(2.95,h+6.,2.95))
 t.slab(c+Vector3(-2.4,h-.2,-2.4),c+Vector3(2.4,h+.15,2.4))
 t.clad(SHELL,Trim.STONE)
 for a in 4:
  var out=Vector3.BACK.rotated(Vector3.UP,a*PI*.5).round()
  var right=Vector3.UP.cross(out)
  for i in 8:
   var p=PI*i/8.
   var q=PI*(i+1)/8.
   t.beam(c+out*2.95+right*cos(p)*1.45+Vector3.UP*(h+3.3+sin(p)*1.45),c+out*2.95+right*cos(q)*1.45+Vector3.UP*(h+3.3+sin(q)*1.45),.3)
  t.clad(SHELL,Trim.STONE)
  for s in [-1.,1.]:
   t.slab(c+out*2.98+right*s*2.15-Vector3(.22,-h,.22),c+out*2.98+right*s*2.15+Vector3(.22,h+4.7,.22),.03)
  t.railing(c+out*2.7-right*1.35+Vector3.UP*(h+.15),c+out*2.7+right*1.35+Vector3.UP*(h+.15),.9,.3,.05)
 t.tint("6d5a2c").tube(c+Vector3.UP*(h+2.5),.85,.42,1.3,Vector3.ZERO,16).tube(c+Vector3.UP*(h+1.82),.98,.85,.16,Vector3.ZERO,16).ball(c+Vector3.UP*(h+3.15),Vector3(.42,.28,.42),Vector3.ZERO,12)
 t.tint("4b3a28").beam(c+Vector3(-2.2,h+3.55,0.),c+Vector3(2.2,h+3.55,0.),.28)
 cornice(t,c+Vector3(-2.95,h+6.,-2.95),c+Vector3(2.95,h+6.4,2.95),.45)
 var y=h+6.4
 t.clad(STUCCO,Trim.PLASTER).tube(c+Vector3.UP*(y+(top-y)*.5),2.55,2.45,top-y,Vector3.ZERO,8)
 for a in 4:
  var out=Vector3.BACK.rotated(Vector3.UP,a*PI*.5).round()
  arch(t,c+out*2.44+Vector3.UP*(y+.5),out,1.1,minf(2.6,top-y-.5))
  t.clad(SHELL,Trim.STONE).tube(c+Vector3((a%2)*2.-1.,0.,(a/2)*2.-1.)*2.75+Vector3.UP*(y+.7),.28,.10,1.4,Vector3.ZERO,8).ball(c+Vector3((a%2)*2.-1.,0.,(a/2)*2.-1.)*2.75+Vector3.UP*(y+1.5),Vector3.ONE*.22)
 t.clad(SHELL,Trim.STONE).tube(c+Vector3.UP*(top+.12),2.85,2.85,.3,Vector3.ZERO,24)
 t.clad(CLAY,Trim.TILES).ball(c+Vector3.UP*(top+.2),Vector3(2.6,3.3,2.6),Vector3.ZERO,24,0.,1.)
 t.clad(SHELL,Trim.STONE).tube(c+Vector3.UP*(top+3.9),.42,.36,1.1,Vector3.ZERO,10)
 cross(t,c+Vector3.UP*(top+4.5))
 t.solid_box(c+Vector3(-r-.3,-.2,-r-.3),c+Vector3(r+.3,h,r+.3)).solid_box(c+Vector3(-2.95,h,-2.95),c+Vector3(2.95,h+6.4,2.95)).solid_box(c+Vector3(-2.3,h+6.4,-2.3),c+Vector3(2.3,top+2.4,2.3))

func cathedral(t:Trim):
 # A terrace levels the slope. Broad steps lead up from the square.
 t.clad("a39a86",Trim.STONE).slab(Vector3(-17.,-12.,-34.),Vector3(17.,-.02,24.6),.04)
 t.clad("b5ac97",Trim.STONE).slab(Vector3(-17.2,-.4,-34.2),Vector3(17.2,0.,24.8),.04)
 for i in 5: t.slab(Vector3(-11.,-4.,24.6),Vector3(11.,-.18-i*.17,25.2+i*.42),.02)
 t.clad("a39a86",Trim.STONE)
 for s in [-1.,1.]:
  t.slab(Vector3(s*11.2-.35,-4.,24.6),Vector3(s*11.2+.35,.35,27.4),.03)
  t.railing(Vector3(s*11.6,0.,24.4),Vector3(s*16.8,0.,24.4),1.,.42,.10).railing(Vector3(s*16.8,0.,24.4),Vector3(s*16.8,0.,-33.6),1.,.42,.10)
 t.railing(Vector3(-16.8,0.,-33.8),Vector3(16.8,0.,-33.8),1.,.42,.10)
 # Nave, crossing and choir.
 t.clad(STUCCO,Trim.PLASTER)
 t.slab(Vector3(-6.4,-.2,-20.),Vector3(6.4,HALL,15.))
 t.slab(Vector3(-13.,-.2,-12.5),Vector3(13.,HALL,-3.5))
 for s in [-1.,1.]: t.face([Vector3(-6.4,HALL,s*17.5-2.5),Vector3(6.4,HALL,s*17.5-2.5),Vector3(0.,HALL+5.2,s*17.5-2.5)],Vector3(0.,0.,s))
 for s in [-1.,1.]: t.face([Vector3(s*13.,HALL,-12.5),Vector3(s*13.,HALL,-3.5),Vector3(s*13.,HALL+3.6,-8.)],Vector3(s,0.,0.))
 var before=t.frame
 t.frame=before*Transform3D(Basis.IDENTITY,Vector3(0.,0.,-2.5))
 t.clad(CLAY,Trim.TILES).gable(12.8,35.,HALL,5.2,.55,1,.16)
 t.frame=before*Transform3D(Basis.IDENTITY,Vector3(0.,0.,-8.))
 t.gable(26.,9.,HALL,3.6,.5,0,.16)
 t.frame=before
 t.rod([Vector3(0.,HALL+5.45,-20.4),Vector3(0.,HALL+5.45,15.)],.20,8)
 # Side aisles under lean-to roofs, with buttresses between the windows.
 for s in [-1.,1.]:
  for part in [[-3.5,13.],[-19.,-12.5]]:
   t.clad(STUCCO,Trim.PLASTER).slab(Vector3(s*6.3,-.2,part[0]),Vector3(s*11.,6.4,part[1]))
   var out=Vector3(s*.42,1.,0.).normalized()
   t.clad(CLAY,Trim.TILES).plate([Vector3(s*11.5,6.35,part[0]),Vector3(s*11.5,6.35,part[1]),Vector3(s*6.3,8.6,part[1]),Vector3(s*6.3,8.6,part[0])],.16,out)
   for z in [part[0],part[1]]: t.clad(STUCCO,Trim.PLASTER).face([Vector3(s*6.3,6.4,z),Vector3(s*11.,6.4,z),Vector3(s*6.3,8.45,z)],Vector3(0.,0.,signf(z-(part[0]+part[1])*.5)))
   t.clad(SHELL,Trim.STONE).slab(Vector3(s*11.-.06,-.2,part[0]),Vector3(s*11.+.14,1.,part[1]),.02)
  for z in [-1.2,2.9,7.,11.1]:
   arch(t,Vector3(s*11.,1.9,z),Vector3(s,0.,0.),1.5,3.5)
   arch(t,Vector3(s*6.4,9.3,z),Vector3(s,0.,0.),1.3,2.6)
  for z in [.85,4.95,9.05,13.]:
   t.clad(SHELL,Trim.STONE).slab(Vector3(s*10.9,-.2,z-.42),Vector3(s*12.1,4.6,z+.42),.04)
   t.slab(Vector3(s*10.9,4.6,z-.36),Vector3(s*11.5,6.2,z+.36),.04)
   # A flying rib up to the wall of the nave.
   t.beam(Vector3(s*11.4,6.2,z),Vector3(s*6.5,11.2,z),.42,.55,.03)
  arch(t,Vector3(s*11.,1.9,-16.),Vector3(s,0.,0.),1.5,3.5)
  # The ends of the transept: a tall window, a round one and a side door.
  arch(t,Vector3(s*13.,5.,-8.),Vector3(s,0.,0.),2.6,6.)
  t.tint("18323d").tube(Vector3(s*13.03,HALL+.9,-8.),.75,.75,.08,Vector3(0.,0.,PI*.5),24)
  arch(t,Vector3(s*13.,0.,-8.),Vector3(s,0.,0.),1.9,3.6,SHELL,.2,"5a3f2a")
  t.clad(SHELL,Trim.STONE)
  for z in [-12.5,-3.5]: for k in 8: t.slab(Vector3(s*13.-.30-.08*(k%2),k*1.56,z-.30-.08*(k%2)),Vector3(s*13.+.30+.08*(k%2),k*1.56+1.52,z+.30+.08*(k%2)),.02)
  cornice(t,Vector3(s*6.4-.05,HALL-.35,-3.4),Vector3(s*6.4+.05,HALL,15.),.28)
 # A round choir closes the east end.
 t.clad(STUCCO,Trim.PLASTER).tube(Vector3(0.,4.8,-20.),5.6,5.6,10.,Vector3.ZERO,30)
 t.clad(SHELL,Trim.STONE).tube(Vector3(0.,9.9,-20.),5.95,5.95,.4,Vector3.ZERO,30).tube(Vector3(0.,.4,-20.),5.8,5.8,1.2,Vector3.ZERO,30)
 t.clad(CLAY,Trim.TILES).tube(Vector3(0.,11.3,-20.),5.9,.3,2.5,Vector3.ZERO,30)
 for a in [-.9,0.,.9]:
  var out=Vector3(sin(a),0.,-cos(a))
  t.frame=before*Transform3D(Basis(Vector3.UP,-a+PI),Vector3(0.,0.,-20.)+out*5.6)
  arch(t,Vector3(0.,3.,0.),Vector3.BACK,1.4,4.2)
  t.frame=before
 # The dome over the crossing, on a drum with eight windows.
 t.clad(SHELL,Trim.STONE).slab(Vector3(-5.,HALL+1.,-13.),Vector3(5.,HALL+4.6,-3.),.04)
 t.clad(STUCCO,Trim.PLASTER).tube(Vector3(0.,HALL+6.9,-8.),4.7,4.7,4.8,Vector3.ZERO,30)
 for i in 8:
  var a=TAU*i/8.
  var out=Vector3(sin(a),0.,cos(a))
  t.frame=before*Transform3D(Basis(Vector3.UP,a),Vector3(0.,0.,-8.)+out*4.66)
  arch(t,Vector3(0.,HALL+5.3,0.),Vector3.BACK,1.2,3.)
  t.frame=before*Transform3D(Basis(Vector3.UP,a+PI/8.),Vector3(0.,0.,-8.)+Vector3(sin(a+PI/8.),0.,cos(a+PI/8.))*4.7)
  t.clad(SHELL,Trim.STONE).slab(Vector3(-.26,HALL+4.6,-.2),Vector3(.26,HALL+9.3,.26),.03)
  t.frame=before
 t.clad(SHELL,Trim.STONE).tube(Vector3(0.,HALL+9.45,-8.),5.2,5.2,.45,Vector3.ZERO,30)
 t.clad(CLAY,Trim.TILES).ball(Vector3(0.,HALL+9.6,-8.),Vector3(4.85,5.3,4.85),Vector3.ZERO,32,0.,1.)
 t.clad(SHELL,Trim.STONE)
 for i in 8:
  var a=TAU*(i+.5)/8.
  var rib=[]
  for k in 7: rib.append(Vector3(sin(a)*cos(k*PI/13.)*4.9,HALL+9.6+sin(k*PI/13.)*5.35,-8.+cos(a)*cos(k*PI/13.)*4.9))
  t.rod(rib,.13,6)
 t.tube(Vector3(0.,HALL+15.7,-8.),.95,.85,2.2,Vector3.ZERO,12).tube(Vector3(0.,HALL+16.9,-8.),1.15,1.15,.2,Vector3.ZERO,12)
 t.clad(CLAY,Trim.TILES).ball(Vector3(0.,HALL+17.,-8.),Vector3(.9,1.,.9),Vector3.ZERO,14,0.,1.)
 cross(t,Vector3(0.,HALL+18.,-8.),2.2)
 front(t)
 belfry(t,-9.2,17.6,27.5)
 belfry(t,9.2,17.6,24.8)
 t.solid_box(Vector3(-17.2,-12.,-34.2),Vector3(17.2,0.,24.8)).solid_box(Vector3(-11.,-4.,24.6),Vector3(11.,-.5,26.5))
 t.solid_box(Vector3(-6.6,-.2,-20.),Vector3(6.6,HALL+1.4,17.)).solid_box(Vector3(-3.4,HALL,-20.3),Vector3(3.4,HALL+4.2,18.))
 t.solid_box(Vector3(-13.3,-.2,-12.8),Vector3(13.3,HALL+2.,-3.2)).solid_box(Vector3(-11.6,-.2,-19.),Vector3(11.6,7.2,13.2))
 t.solid_box(Vector3(-4.9,-.2,-25.3),Vector3(4.9,10.8,-20.)).solid_box(Vector3(-4.6,HALL,-12.6),Vector3(4.6,HALL+12.6,-3.4))

# The front between the towers: three doors, columns, a round window and a curled gable.
func front(t:Trim):
 var z=18.
 t.clad(STUCCO,Trim.PLASTER).slab(Vector3(-6.,-.2,14.),Vector3(6.,15.2,z))
 t.clad(SHELL,Trim.STONE).slab(Vector3(-6.,-.2,z),Vector3(6.,1.1,z+.18),.03)
 arch(t,Vector3(0.,0.,z+.1),Vector3.BACK,3.,5.6,SHELL,.5,"5a3f2a")
 for s in [-1.,1.]: arch(t,Vector3(s*4.1,0.,z+.1),Vector3.BACK,1.7,4.,SHELL,.4,"5a3f2a")
 t.clad(SHELL,Trim.STONE)
 for x in [-5.6,-2.55,2.55,5.6]:
  t.tube(Vector3(x,3.9,z+.62),.36,.31,5.6,Vector3.ZERO,16).slab(Vector3(x-.48,-.1,z+.1),Vector3(x+.48,1.15,z+1.1),.03).slab(Vector3(x-.46,6.65,z+.1),Vector3(x+.46,7.1,z+1.06),.03)
  t.tube(Vector3(x,10.5,z+.5),.28,.25,4.6,Vector3.ZERO,14).slab(Vector3(x-.38,7.9,z+.1),Vector3(x+.38,8.3,z+.9),.03).slab(Vector3(x-.38,12.7,z+.1),Vector3(x+.38,13.1,z+.9),.03)
 cornice(t,Vector3(-6.,7.2,z),Vector3(6.,7.75,z+.9),.25)
 cornice(t,Vector3(-6.,13.2,z),Vector3(6.,13.8,z+.7),.25)
 # A rose window.
 t.tube(Vector3(0.,10.5,z+.06),1.75,1.75,.34,Vector3(PI*.5,0.,0.),30)
 t.tint("18323d").tube(Vector3(0.,10.5,z+.14),1.42,1.42,.26,Vector3(PI*.5,0.,0.),30)
 t.clad(SHELL,Trim.STONE)
 for i in 8:
  var a=TAU*i/8.
  t.beam(Vector3(0.,10.5,z+.28),Vector3(cos(a)*1.45,10.5+sin(a)*1.45,z+.28),.10)
  var eye=Vector3(cos(a+PI/8.)*.98,10.5+sin(a+PI/8.)*.98,z+.28)
  t.clad(SHELL,Trim.STONE).tube(eye,.34,.34,.06,Vector3(PI*.5,0.,0.),16)
  t.tint(["7a2f2a","23506a","8a6a24","2f5f4a"][i%4]).tube(eye+Vector3.BACK*.02,.24,.24,.06,Vector3(PI*.5,0.,0.),14)
 t.clad(SHELL,Trim.STONE)
 t.tube(Vector3(0.,10.5,z+.29),.34,.34,.12,Vector3(PI*.5,0.,0.),14)
 for s in [-1.,1.]: arch(t,Vector3(s*4.1,8.7,z),Vector3.BACK,1.1,2.9)
 # The gable curls up to a niche and a cross.
 var outline=[Vector3(-6.,13.8,z)]
 var curl=[[-5.4,14.2],[-4.3,14.5],[-3.4,15.3],[-3.,16.6],[-2.5,17.9],[-1.5,18.9],[0.,19.3]]
 for p in curl: outline.append(Vector3(p[0],p[1],z))
 for i in range(curl.size()-2,-1,-1): outline.append(Vector3(-curl[i][0],curl[i][1],z))
 outline.append(Vector3(6.,13.8,z))
 t.clad(STUCCO,Trim.PLASTER)
 for i in outline.size()-1:
  var a:Vector3=outline[i]
  var b:Vector3=outline[i+1]
  if a.x<b.x: t.plate([Vector3(a.x,13.7,z),Vector3(b.x,13.7,z),b,a],1.1,Vector3.BACK)
 t.clad(SHELL,Trim.STONE)
 for i in outline.size()-1: t.beam(outline[i]-Vector3.BACK*.5,outline[i+1]-Vector3.BACK*.5,1.5,.28)
 arch(t,Vector3(0.,14.6,z),Vector3.BACK,1.3,2.8,SHELL,.25,"3a352c")
 cross(t,Vector3(0.,19.4,z-.5),2.)

# ---- Boards along the roads ----

const SHEET=Vector2(9.2,4.6)     # Size of a poster, and the height of its lower edge.
const SILL=3.1

func board(t:Trim):
 var w=SHEET.x*.5
 var top=SILL+SHEET.y
 t.clad("6f5b40",Trim.PLANKS,true)
 for i in 9: t.slab(Vector3(-w-.10,SILL-.05+i*.53,-.16),Vector3(w+.10,SILL+.485+i*.53,-.04),.01)
 t.tint("4d4031")
 for e in [[Vector3(-w-.22,SILL-.2,-.20),Vector3(w+.22,SILL-.05,.10)],[Vector3(-w-.22,top+.05,-.20),Vector3(w+.22,top+.2,.10)],[Vector3(-w-.22,SILL-.2,-.20),Vector3(-w-.06,top+.2,.10)],[Vector3(w+.06,SILL-.2,-.20),Vector3(w+.22,top+.2,.10)]]: t.slab(e[0],e[1],.015)
 t.clad("5f6660",Trim.RUST)
 for x in [-w*.62,w*.62]:
  t.slab(Vector3(x-.14,-3.,-.56),Vector3(x+.14,top-.3,-.28),.02)
  t.beam(Vector3(x,-.4,-3.1),Vector3(x,top-1.2,-.5),.16,.20)
  t.beam(Vector3(x,1.3,-2.3),Vector3(x,1.3,-.5),.09)
  t.clad("8d897f",Trim.CONCRETE).slab(Vector3(x-.45,-1.5,-3.5),Vector3(x+.45,.12,-2.7),.03).slab(Vector3(x-.45,-1.5,-.9),Vector3(x+.45,.16,0.),.03)
  t.clad("5f6660",Trim.RUST)
 for y in [SILL+.5,SILL+2.3,SILL+4.]: t.slab(Vector3(-w,y-.08,-.30),Vector3(w,y+.08,-.16))
 # A plank to stand on while pasting, and lamps on arms.
 t.clad("7a6244",Trim.PLANKS,true).slab(Vector3(-w,SILL-.72,.02),Vector3(w,SILL-.64,.72),.01)
 t.tint("4b5148")
 for x in [-w+.2,-w*.33,w*.33,w-.2]: t.beam(Vector3(x,SILL-.72,-.3),Vector3(x,SILL-.72,.72),.06)
 for x in [-3.,0.,3.]:
  t.rod([Vector3(x,top+.1,-.1),Vector3(x,top+.62,.35),Vector3(x,top+.60,1.05)],.03,6)
  t.tube(Vector3(x,top+.54,1.1),.19,.08,.20,Vector3(.5,0.,0.),10)
  t.tint(LAMP,true).tube(Vector3(x,top+.44,1.05),.13,.13,.03,Vector3(.5,0.,0.),10).tint("4b5148")
 t.solid_box(Vector3(-w-.2,SILL-.7,-.5),Vector3(w+.2,top+.2,.15))
 for x in [-w*.62,w*.62]: t.solid_box(Vector3(x-.2,-1.,-2.4),Vector3(x+.2,SILL,-.2))

# What stays standing: two bent posts and a few boards.
func board_wreck(t:Trim):
 var w=SHEET.x*.5
 for k in 2:
  var x=w*.62*(k*2.-1.)
  t.clad("8d897f",Trim.CONCRETE).slab(Vector3(x-.45,-1.5,-3.5),Vector3(x+.45,.12,-2.7),.03).slab(Vector3(x-.45,-1.5,-.9),Vector3(x+.45,.16,0.),.03)
  t.clad("4a3a30",Trim.RUST).beam(Vector3(x,-.6,-.42),Vector3(x+.1,1.9+k*.7,-.46),.28).beam(Vector3(x+.1,1.8+k*.7,-.46),Vector3(x+.7-k*1.6,2.6+k*1.1,-1.2),.24)
  t.beam(Vector3(x,-.4,-3.1),Vector3(x+.2,1.6,-2.1),.16,.20)
 t.clad("463a2c",Trim.PLANKS,true)
 for i in 7:
  var a=i*2.1
  t.box(Vector3(-3.6+i*1.2,.14+.07*(i%3),-1.4-sin(a)*1.3),Vector3(2.6+.5*sin(a*1.7),.10,.5),Vector3(.05*sin(a),a*.7,.08*cos(a)),Vector2.ONE,.01)
 t.tint("5d2a20").box(Vector3(-1.2,.34,-1.9),Vector3(2.9,.03,2.1),Vector3(.10,.5,-.07),Vector2.ONE,0.).tint("7e7156").box(Vector3(2.1,.30,-1.1),Vector3(1.9,.03,1.3),Vector3(-.08,-.7,.09),Vector2.ONE,0.)
