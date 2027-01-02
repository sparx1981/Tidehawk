extends RefCounted
# Small places people live and work in beside the road: cottages, food stalls, shrines and yards.
# The wet side of the island builds with bamboo, thatch and carved stone, the dry side with painted plaster.
# After a change, bake again: see foundry.gd. Fronts look along +z.
const Trim=preload("res://walls/trim.gd")
const Mason=preload("res://walls/mason.gd")
const Foundry=preload("res://foundry.gd")
const SOURCES=["res://forge.gd","res://walls/trim.gd","res://roadside.gd"]
const KEYS=["warung","bale_hut","joglo","shrine","penjor","split_gate","yard_wall","rice_barn","casita","casita_blue","casita_rose","taqueria","palapa","tiendita",
 "clothesline","woodpile","well","coop","water_tank","fruit_stand","garden","banner_line"]
const BAMBOO="a98d55"
const OLD_BAMBOO="8a7448"
const THATCH="8b7546"
const STONE="7d776c"
const CLAY="a4532f"
const WOOD="6b523a"
const DARK="33281f"
static var stock={}

static func catalogue() -> Dictionary: return {"name":"roadside","keys":KEYS,"shape":shape,"sources":SOURCES}

static func shape(key:String) -> RefCounted:
 var t=Trim.new()
 load("res://roadside.gd").new().call(key,t)
 return t

static func mesh(key:String) -> ArrayMesh:
 if stock.is_empty(): stock=Foundry.supply("roadside",SOURCES,KEYS,shape)
 return stock[key]

static func piece(parent:Node3D,key:String,p:Vector3,yaw=0.,far=330.) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh(key)
 node.material_override=Mason.coats()[1]
 node.visibility_range_end=far
 parent.add_child(node)
 node.position=p
 node.rotation.y=yaw
 node.set_meta("piece",key)
 return node

# ---- Parts ----

# Round posts on stone feet.
func poles(t:Trim,w:float,d:float,tall:float,nx:int,code:String,r=.07):
 for i in nx+1:
  for s in [-1.,1.]:
   var x=lerpf(-w,w,i/float(nx))
   t.clad(STONE,Trim.STONE).tube(Vector3(x,-.45,s*d),r*2.3,r*1.9,1.3,Vector3.ZERO,7)
   t.clad(code,Trim.PLANKS).tube(Vector3(x,tall*.5+.1,s*d),r,r*.9,tall-.2,Vector3.ZERO,7)

# Bundles of grass along the eaves make a thick, ragged edge.
func thatched(t:Trim,w:float,d:float,eaves:float,rise:float,over:float,code=THATCH):
 t.clad(code,Trim.THATCH).hip(w,d,eaves,rise,over,.24)
 t.clad("6d5a36",Trim.THATCH)
 var ridge=maxf(.3,(w-d)*.5)
 t.beam(Vector3(-ridge,eaves+rise+.05,0.),Vector3(ridge,eaves+rise+.05,0.),.34,.24,.05)

func jar(t:Trim,p:Vector3,code:String,s=1.):
 t.cloth(code).tube(p+Vector3.UP*.13*s,.065*s,.065*s,.26*s,Vector3.ZERO,7)
 t.tint("d8d4c4").tube(p+Vector3.UP*.28*s,.05*s,.05*s,.04*s,Vector3.ZERO,7)

func awn(t:Trim,a:Vector3,b:Vector3,drop:float,out:float,codes:Array):
 var n=6
 for i in n:
  var x0=lerpf(a.x,b.x,i/float(n))
  var x1=lerpf(a.x,b.x,(i+1)/float(n))
  t.cloth(codes[i%codes.size()]).plate([Vector3(x0,a.y,a.z),Vector3(x1,a.y,a.z),Vector3(x1,a.y-drop,a.z+out),Vector3(x0,a.y-drop,a.z+out)],.03,Vector3(0.,out,drop).normalized())
  t.plate([Vector3(x0,a.y-drop,a.z+out),Vector3(x1,a.y-drop,a.z+out),Vector3(x1-.03,a.y-drop-.20,a.z+out),Vector3((x0+x1)*.5,a.y-drop-.27,a.z+out),Vector3(x0+.03,a.y-drop-.20,a.z+out)],.02,Vector3.BACK)

# ---- The wet side: bamboo, thatch and carved stone ----

# A food stall: counter, jars and snacks on the shelf, and a bench in front.
func warung(t:Trim):
 t.clad(STONE,Trim.CONCRETE).slab(Vector3(-2.3,-1.1,-1.7),Vector3(2.3,.14,1.9),.03)
 poles(t,2.1,1.5,2.5,2,BAMBOO)
 t.clad("9c8452",Trim.PLANKS).slab(Vector3(-2.1,.14,-1.55),Vector3(2.1,2.45,-1.45))
 for s in [-1.,1.]: t.slab(Vector3(s*2.1-.05,.14,-1.5),Vector3(s*2.1+.05,1.25,.5))
 t.clad("8d6a42",Trim.PLANKS,true).slab(Vector3(-1.9,.92,.50),Vector3(1.9,1.,1.10),.02)
 t.clad("7b9a72",Trim.PLANKS).slab(Vector3(-1.85,.14,.62),Vector3(1.85,.92,.70))
 t.clad(WOOD,Trim.PLANKS,true).slab(Vector3(-1.9,1.55,-1.44),Vector3(1.9,1.60,-1.1)).slab(Vector3(-1.9,1.98,-1.44),Vector3(1.9,2.03,-1.1))
 for i in 9:
  jar(t,Vector3(-1.6+i*.4,1.60,-1.26),["c9572e","e0b13c","5f8f4a","b8452f","d8cfae"][i%5])
  if i%2==0: t.tint(["3f7d8c","c7423a","e3c34e"][i%3]).box(Vector3(-1.5+i*.38,2.14,-1.26),Vector3(.26,.22,.18))
 for i in 5: t.cloth(["d99a2b","7aa542","c9482f","e0c04a","8f6c3a"][i]).ball(Vector3(-1.45+i*.30,1.08,.78),Vector3.ONE*.085,Vector3.ZERO,7)
 t.tint("5d6a70").tube(Vector3(1.05,1.14,.8),.24,.19,.24,Vector3.ZERO,11)
 for i in 4: t.cloth(["c94f2c","e7c548","4f8a5d","d7d3c5"][i]).slab(Vector3(-1.5+i*.5,2.02,1.50),Vector3(-1.14+i*.5,2.42,1.52))
 t.clad("a14a34",Trim.IRON).gable(4.2,3.,2.5,.95,.55,0,.06)
 t.clad(WOOD,Trim.PLANKS,true).slab(Vector3(-1.5,.52,1.55),Vector3(1.5,.58,1.84),.01)
 for x in [-1.3,1.3]: t.slab(Vector3(x-.04,.14,1.6),Vector3(x+.04,.52,1.8))
 t.tint("ffd890",true).ball(Vector3(0.,2.28,.2),Vector3.ONE*.08)
 t.solid_box(Vector3(-2.2,0.,-1.6),Vector3(2.2,2.4,-1.4)).solid_box(Vector3(-1.9,0.,.5),Vector3(1.9,1.,1.1)).solid_box(Vector3(-2.3,2.4,-1.9),Vector3(2.3,3.3,1.9))
 for x in [-2.1,2.1]: t.solid_box(Vector3(x-.1,0.,-1.5),Vector3(x+.1,1.25,1.6))

# An open pavilion to rest in.
func bale_hut(t:Trim):
 poles(t,1.5,1.3,2.5,1,WOOD,.09)
 t.clad("8d6a42",Trim.PLANKS,true).slab(Vector3(-1.75,.62,-1.5),Vector3(1.75,.76,1.5),.02)
 for s in [-1.,1.]: t.clad(WOOD,Trim.PLANKS).beam(Vector3(-1.7,2.42,s*1.3),Vector3(1.7,2.42,s*1.3),.13)
 t.cloth("c9a13f").slab(Vector3(-1.4,.76,-1.2),Vector3(-.5,.84,1.1)).cloth("b0432f").slab(Vector3(-.4,.76,-1.2),Vector3(.5,.84,1.1))
 thatched(t,3.4,3.,2.5,1.45,.55)
 t.solid_box(Vector3(-1.75,0.,-1.5),Vector3(1.75,.76,1.5)).solid_box(Vector3(-1.9,2.5,-1.7),Vector3(1.9,3.9,1.7))

# A family house: carved doors under a stepped tile roof on a stone terrace.
func joglo(t:Trim):
 t.clad(STONE,Trim.STONE).slab(Vector3(-4.,-1.3,-3.1),Vector3(4.,.42,3.3),.04)
 t.steps(Vector3(0.,0.,4.2),Vector3.FORWARD,1.8,3,.14,.30)
 t.clad("c8ad84",Trim.PLASTER).slab(Vector3(-3.4,.42,-2.7),Vector3(3.4,2.95,1.3))
 t.clad(STONE,Trim.STONE).slab(Vector3(-3.46,.42,-2.76),Vector3(3.46,.95,1.36),.02)
 for x in [-3.5,-1.25,1.25,3.5]: t.clad(WOOD,Trim.PLANKS).slab(Vector3(x-.10,.42,2.75),Vector3(x+.10,2.95,2.95)).clad(STONE,Trim.STONE).slab(Vector3(x-.18,.42,2.67),Vector3(x+.18,.66,3.03))
 t.clad(WOOD,Trim.PLANKS).beam(Vector3(-3.7,2.9,2.85),Vector3(3.7,2.9,2.85),.18)
 t.door(Vector3(0.,.42,1.3),Vector3.BACK,1.5,2.05,"7a3b22",Trim.PLANKS,"b08a3c")
 for x in [-2.3,2.3]: t.window(Vector3(x,1.75,1.3),Vector3.BACK,1.05,1.15,"5a3a22",3)
 for s in [-1.,1.]: t.window(Vector3(s*3.4,1.75,-.8),Vector3(s,0.,0.),1.1,1.1,"5a3a22",3)
 t.clad(CLAY,Trim.TILES).hip(7.2,6.2,2.95,1.25,.75,.10)
 t.clad(CLAY,Trim.TILES).hip(3.6,2.9,3.95,1.5,.35,.10)
 t.clad("8f4427",Trim.TILES).caps(7.2,6.2,2.95,1.25,.75)
 for s in [-1.,1.]: t.tint("b08a3c").ball(Vector3(s*.5,5.62,0.),Vector3(.14,.22,.14))
 for x in [-2.6,2.6]: t.cloth("7c3f2b").tube(Vector3(x,.62,3.05),.15,.21,.4,Vector3.ZERO,9).cloth("4f7d3a").ball(Vector3(x,.98,3.05),Vector3(.28,.26,.28),Vector3.ZERO,7)
 t.solid_box(Vector3(-4.,-.5,-3.1),Vector3(4.,.42,3.3)).solid_box(Vector3(-3.4,.42,-2.7),Vector3(3.4,2.95,1.3)).solid_box(Vector3(-3.9,2.95,-3.3),Vector3(3.9,4.2,3.5)).solid_box(Vector3(-1.9,4.2,-1.6),Vector3(1.9,5.4,1.6))

# A house for the spirits: a stone pillar, a small seat and a parasol.
func shrine(t:Trim):
 t.clad(STONE,Trim.STONE).slab(Vector3(-.62,-.6,-.62),Vector3(.62,.24,.62),.03).slab(Vector3(-.44,.24,-.44),Vector3(.44,.50,.44),.03)
 t.slab(Vector3(-.28,.50,-.28),Vector3(.28,1.30,.28),.03).slab(Vector3(-.42,1.30,-.42),Vector3(.42,1.46,.42),.03)
 for s in [-1.,1.]: t.slab(Vector3(s*.34-.07,1.46,-.40),Vector3(s*.34+.07,1.86,.20))
 t.slab(Vector3(-.40,1.46,-.42),Vector3(.40,2.06,-.28))
 t.clad("5d584f",Trim.STONE).slab(Vector3(-.52,2.06,-.50),Vector3(.52,2.18,.10),.03).slab(Vector3(-.34,2.18,-.42),Vector3(.34,2.30,.02),.03)
 t.cloth("e8d9a0").tube(Vector3(0.,.90,0.),.315,.315,.36,Vector3.ZERO,4)
 t.cloth("2b2b2b").slab(Vector3(-.30,.74,-.30),Vector3(.30,.80,.30))
 t.cloth("e7d9b5").slab(Vector3(-.18,1.46,-.06),Vector3(.18,1.50,.24))
 for i in 5: t.cloth(["e9c33a","d9532f","f1ede0","e48a3c","c83f63"][i]).ball(Vector3(-.12+.06*i,1.53,.06+.03*(i%2)),Vector3.ONE*.045,Vector3.ZERO,6)
 t.clad(WOOD,Trim.PLANKS).tube(Vector3(.58,1.45,-.40),.025,.025,2.9,Vector3.ZERO,6)
 t.cloth("e2b23b").tube(Vector3(.58,2.78,-.40),.72,.03,.30,Vector3.ZERO,14)
 t.cloth("f0ead8").tube(Vector3(.58,2.60,-.40),.72,.72,.09,Vector3.ZERO,14)
 t.solid_box(Vector3(-.6,-.3,-.6),Vector3(.6,2.2,.6))

# A tall bamboo pole that bends over the road, with palm-leaf fringes.
func penjor(t:Trim):
 var path=[]
 for i in 13:
  var s=i/12.
  path.append(Vector3(0.,7.4*sin(s*1.45)/sin(1.45),2.6*pow(s,2.6)))
 path[0].y=-.5
 t.clad(BAMBOO,Trim.PLANKS).hold(.3,func(): t.rod(path,.055,6))
 for i in range(3,13):
  var p:Vector3=path[i]
  t.cloth("e3cf74" if i%2 else "c9b251")
  for k in 2: t.face([p+Vector3(0.,-.02,0.),p+Vector3(.16-.32*k,-.18,.05),p+Vector3(.05-.1*k,-.62-.1*(i%3),.02)],Vector3(0.,0.,1.))
 var tip:Vector3=path[12]
 t.cloth("e3cf74").beam(tip,tip+Vector3.DOWN*.9,.03)
 t.cloth("d94f2e").ball(tip+Vector3.DOWN*1.02,Vector3(.16,.20,.16),Vector3.ZERO,8)
 t.cloth("e3cf74").tube(tip+Vector3.DOWN*1.35,.02,.16,.45,Vector3.ZERO,8)
 t.clad(BAMBOO,Trim.PLANKS).slab(Vector3(-.16,.95,-.12),Vector3(.16,1.30,.14)).cloth("e9c33a").slab(Vector3(-.12,1.30,-.06),Vector3(.12,1.34,.10))
 t.solid_box(Vector3(-.1,0.,-.1),Vector3(.1,4.,.1))

# Two halves of one carved tower, with the path between.
func split_gate(t:Trim):
 for s in [-1.,1.]:
  for i in 7:
   var y=i*.52
   var wide=1.25-i*.15
   t.clad("8d5a41" if i%2 else STONE,Trim.BRICK if i%2 else Trim.STONE).slab(Vector3(minf(s*.75,s*(.75+wide)),y-(1. if i==0 else 0.),-.55+i*.06),Vector3(maxf(s*.75,s*(.75+wide)),y+.52,.55-i*.06),.02)
   if i>0: t.clad("5d584f",Trim.STONE).slab(Vector3(s*(.75+wide)-.10,y+.34,-.60+i*.06),Vector3(s*(.75+wide)+.10,y+.60,.60-i*.06),.03)
  t.clad("5d584f",Trim.STONE).tube(Vector3(s*.95,3.95,0.),.17,.03,.65,Vector3.ZERO,5)
  t.cloth("efe9d8").slab(Vector3(s*1.3-.38,1.58,.47),Vector3(s*1.3+.38,2.06,.53)).cloth("2b2b2b").slab(Vector3(s*1.3-.38,1.58,.53),Vector3(s*1.3+.38,1.70,.545))
  t.solid_box(Vector3(minf(s*.75,s*2.),-.5,-.55),Vector3(maxf(s*.75,s*2.),3.6,.55))

func yard_wall(t:Trim):
 t.clad("8d5a41",Trim.BRICK).slab(Vector3(-2.,-1.2,-.16),Vector3(2.,1.05,.16))
 t.clad(STONE,Trim.STONE).slab(Vector3(-2.05,1.05,-.25),Vector3(2.05,1.20,.25),.03).slab(Vector3(-2.,-1.2,-.21),Vector3(2.,.28,.21),.02)
 t.slab(Vector3(1.72,-1.2,-.27),Vector3(2.12,1.48,.27),.03).clad("5d584f",Trim.STONE).tube(Vector3(1.92,1.62,0.),.20,.06,.30,Vector3.ZERO,4)
 t.solid_box(Vector3(-2.05,-.6,-.22),Vector3(2.1,1.25,.22))

# On legs, with a roof like a hull, out of reach of damp and mice.
func rice_barn(t:Trim):
 for x in [-1.,1.]:
  for z in [-1.1,1.1]:
   t.clad(STONE,Trim.STONE).slab(Vector3(x-.18,-.9,z-.18),Vector3(x+.18,.2,z+.18),.02).clad(WOOD,Trim.PLANKS).tube(Vector3(x,1.,z),.10,.09,1.7,Vector3.ZERO,7).tube(Vector3(x,1.82,z),.27,.27,.05,Vector3.ZERO,10)
 t.clad("7d6138",Trim.PLANKS,true).slab(Vector3(-1.3,1.86,-1.5),Vector3(1.3,2.0,1.5))
 t.clad("9c8452",Trim.PLANKS)
 var curve=[]
 for i in 7:
  var a=PI*i/6.
  curve.append(Vector2(-cos(a)*1.55,2.25+sin(a)*1.75))
 for s in [-1.,1.]:
  var face=[Vector3(-1.15,2.,s*1.35),Vector3(1.15,2.,s*1.35)]
  for i in range(6,-1,-1): face.append(Vector3(curve[i].x*.86,curve[i].y-.1,s*1.45))
  t.plate(face,.05,Vector3(0.,0.,s))
 t.clad(WOOD,Trim.PLANKS).slab(Vector3(-.35,2.3,1.44),Vector3(.35,3.1,1.52))
 t.clad(THATCH,Trim.THATCH)
 for i in 6:
  var a:Vector2=curve[i]
  var b:Vector2=curve[i+1]
  var out=Vector2(b.y-a.y,a.x-b.x)*-1.
  t.plate([Vector3(a.x,a.y,-1.9),Vector3(b.x,b.y,-1.9),Vector3(b.x,b.y,1.9),Vector3(a.x,a.y,1.9)],.18,Vector3(out.x,out.y,0.).normalized())
 t.solid_box(Vector3(-1.5,1.86,-1.7),Vector3(1.5,3.9,1.7))
 for x in [-1.,1.]: for z in [-1.1,1.1]: t.solid_box(Vector3(x-.2,-.5,z-.2),Vector3(x+.2,1.86,z+.2))

# ---- The dry side: painted plaster, flat roofs and palm shade ----

func cottage(t:Trim,paint:String,band:String,frame_code:String):
 t.clad("8c8578",Trim.STONE).slab(Vector3(-3.5,-1.2,-2.7),Vector3(3.5,.22,2.7),.03)
 t.clad(paint,Trim.PLASTER).slab(Vector3(-3.3,.22,-2.5),Vector3(3.3,3.25,2.5))
 t.clad(band,Trim.PLASTER).slab(Vector3(-3.33,.22,-2.53),Vector3(3.33,1.0,2.53)).slab(Vector3(-3.38,3.05,-2.58),Vector3(3.38,3.45,2.58),.03)
 for i in 5: t.clad(WOOD,Trim.PLANKS).tube(Vector3(-2.6+i*1.3,2.82,2.72),.08,.08,.5,Vector3(PI*.5,0.,0.),7)
 t.door(Vector3(.3,.22,2.5),Vector3.BACK,1.,2.1,frame_code,Trim.PLANKS,"e8dfc8")
 t.window(Vector3(-1.75,1.75,2.5),Vector3.BACK,1.05,1.1,frame_code,2)
 t.window(Vector3(2.1,1.75,2.5),Vector3.BACK,1.05,1.1,frame_code,2)
 for s in [-1.,1.]: t.window(Vector3(s*3.3,1.8,-.3),Vector3(s,0.,0.),1.,1.1,frame_code,2)
 t.clad(CLAY,Trim.TILES).plate([Vector3(-.6,2.72,2.5),Vector3(1.2,2.72,2.5),Vector3(1.3,2.45,3.35),Vector3(-.7,2.45,3.35)],.08,Vector3(0.,1.,.3).normalized())
 t.clad("d8d2c0",Trim.PLASTER).slab(Vector3(1.9,3.45,-2.1),Vector3(3.,3.95,-1.))
 t.cloth("23272b").tube(Vector3(2.45,4.45,-1.55),.50,.50,1.,Vector3.ZERO,12).tube(Vector3(2.45,5.02,-1.55),.50,.18,.16,Vector3.ZERO,12)
 for i in 3: t.cloth(CLAY).tube(Vector3(-2.6+i*.55,.42,2.95),.13,.19,.36,Vector3.ZERO,9).cloth("5d8a3f" if i%2 else "7b9a48").ball(Vector3(-2.6+i*.55,.76,2.95),Vector3(.20,.24,.20),Vector3.ZERO,7)
 t.cloth("c83f63").ball(Vector3(-2.05,.92,3.),Vector3(.10,.08,.10),Vector3.ZERO,6)
 t.solid_box(Vector3(-3.5,-.5,-2.7),Vector3(3.5,.22,2.7)).solid_box(Vector3(-3.35,.22,-2.55),Vector3(3.35,3.45,2.55)).solid_box(Vector3(1.9,3.45,-2.1),Vector3(3.,5.,-1.))

func casita(t:Trim): cottage(t,"d9a441","a94f33","2f6f78")
func casita_blue(t:Trim): cottage(t,"5b9db5","ece4d2","8a3b2c")
func casita_rose(t:Trim): cottage(t,"d98a7a","7c3f4f","3f6b4a")

# A taco stand: a painted box with a hatch, a grill, stools and bunting.
func taqueria(t:Trim):
 t.clad("8c8578",Trim.CONCRETE).slab(Vector3(-2.6,-1.1,-1.6),Vector3(2.6,.16,2.3),.03)
 t.clad("e3c04a",Trim.PLASTER).slab(Vector3(-2.1,.16,-1.4),Vector3(2.1,2.7,.5))
 t.clad("b8432f",Trim.PLASTER).slab(Vector3(-2.14,.16,-1.44),Vector3(2.14,.85,.54)).slab(Vector3(-2.2,2.6,-1.5),Vector3(2.2,2.95,.6),.03)
 t.tint("241d18").slab(Vector3(-1.45,1.15,.44),Vector3(1.45,2.05,.56))
 t.tint("ffcf80",true).slab(Vector3(-1.35,1.90,.47),Vector3(1.35,1.98,.575))
 t.clad("8d6a42",Trim.PLANKS,true).slab(Vector3(-1.6,1.05,.5),Vector3(1.6,1.13,1.),.02)
 for i in 4: jar(t,Vector3(-1.3+i*.28,1.13,.78),["b8352a","6c9a3c","e0b13c","8f3a24"][i],.8)
 for i in 3: t.cloth("f0ead8").tube(Vector3(.2+i*.42,1.16,.78),.15,.15,.025,Vector3.ZERO,11).cloth("c9913f").ball(Vector3(.2+i*.42,1.20,.78),Vector3(.10,.045,.07),Vector3.ZERO,7)
 awn(t,Vector3(-2.1,2.62,.6),Vector3(2.1,2.62,.6),.45,1.35,["c7402e","f0e6cf"])
 for x in [-2.,2.]: t.clad(DARK,Trim.BARE).tube(Vector3(x,1.1,1.88),.03,.03,2.,Vector3.ZERO,6)
 for i in 3:
  t.tint("3a4a4f").tube(Vector3(-1.1+i*1.1,.42,1.5),.03,.03,.55,Vector3.ZERO,6).cloth(["c7402e","3f8a8c","e0b13c"][i]).tube(Vector3(-1.1+i*1.1,.72,1.5),.17,.17,.07,Vector3.ZERO,11)
 t.clad("3a3a3a",Trim.RUST).tube(Vector3(2.32,.62,.1),.28,.28,.95,Vector3(0.,0.,PI*.5),10)
 for i in 7: t.tint(["f2e6c4","f2e6c4","e3c04a"][i%3]).box(Vector3(-1.2+i*.4,2.78,.63),Vector3(.24,.20,.04))
 t.solid_box(Vector3(-2.2,0.,-1.5),Vector3(2.2,2.95,.6)).solid_box(Vector3(-1.6,.9,.5),Vector3(1.6,1.13,1.))

# Shade of dry palm over a table.
func palapa(t:Trim):
 t.clad(WOOD,Trim.PLANKS).tube(Vector3(0.,1.1,0.),.09,.08,3.2,Vector3.ZERO,7)
 t.clad("9c8048",Trim.THATCH).tube(Vector3(0.,2.72,0.),1.75,.10,.95,Vector3.ZERO,12)
 t.clad("7c6336",Trim.THATCH).tube(Vector3(0.,2.24,0.),1.68,1.78,.12,Vector3.ZERO,12)
 t.clad("8d6a42",Trim.PLANKS,true).tube(Vector3(0.,.74,0.),.62,.62,.06,Vector3.ZERO,12)
 for i in 3:
  var p=Vector3(cos(i*2.1),0.,sin(i*2.1))*1.05
  t.cloth(["c7402e","3f8a8c","e0b13c"][i]).slab(p+Vector3(-.2,.40,-.2),p+Vector3(.2,.45,.2)).slab(p*1.17+Vector3(-.03,.0,-.03),p*1.17+Vector3(.03,.9,.03))
 t.solid_box(Vector3(-.12,-.3,-.12),Vector3(.12,3.,.12)).solid_box(Vector3(-.6,0.,-.6),Vector3(.6,.77,.6))

# The corner shop: crates of fruit, a cool box and a painted sign.
func tiendita(t:Trim):
 t.clad("8c8578",Trim.CONCRETE).slab(Vector3(-3.,-1.2,-2.4),Vector3(3.,.18,2.9),.03)
 t.clad("8fb5a0",Trim.PLASTER).slab(Vector3(-2.8,.18,-2.2),Vector3(2.8,3.3,1.5))
 t.clad("e6dcc4",Trim.PLASTER).slab(Vector3(-2.83,.18,-2.23),Vector3(2.83,.9,1.53)).slab(Vector3(-2.9,3.1,-2.3),Vector3(2.9,3.75,1.6),.03)
 t.tint("c7402e").slab(Vector3(-2.2,3.2,1.6),Vector3(2.2,3.66,1.66))
 for i in 8: t.tint("f2e6c4").box(Vector3(-1.75+i*.5,3.43,1.68),Vector3(.30,.26,.03))
 t.tint("241d18").slab(Vector3(-.55,.18,1.44),Vector3(.75,2.35,1.56))
 for i in 5: t.cloth(["c7402e","e0b13c","3f8a8c"][i%3]).slab(Vector3(-.5+i*.25,.45,1.58),Vector3(-.32+i*.25,2.3,1.60))
 t.window(Vector3(-1.8,1.75,1.5),Vector3.BACK,1.2,1.1,"2f6f78",3)
 t.window(Vector3(1.9,1.75,1.5),Vector3.BACK,1.1,1.1,"2f6f78",3)
 awn(t,Vector3(-2.8,2.85,1.6),Vector3(2.8,2.85,1.6),.4,1.2,["3f8a6c","f0e6cf"])
 for i in 3:
  var x=-2.3+i*.72
  t.clad("9a7a4c",Trim.PLANKS).slab(Vector3(x-.31,.18,1.8),Vector3(x+.31,.62,2.3))
  for k in 8: t.cloth(["e08a2c","7aa542","c9482f"][i]).ball(Vector3(x-.2+.13*(k%4),.67,1.93+.2*(k/4)),Vector3.ONE*.075,Vector3.ZERO,6)
 t.cloth("c7402e").slab(Vector3(1.5,.18,1.75),Vector3(2.55,1.05,2.35),.04).tint("e9e4d6").slab(Vector3(1.48,1.05,1.73),Vector3(2.57,1.13,2.37),.02)
 t.solid_box(Vector3(-2.85,0.,-2.25),Vector3(2.85,3.75,1.6)).solid_box(Vector3(-2.65,0.,1.8),Vector3(-.5,.7,2.3)).solid_box(Vector3(1.5,0.,1.75),Vector3(2.55,1.1,2.35))

# ---- Yards ----

func clothesline(t:Trim):
 for x in [-2.2,2.2]: t.clad(WOOD,Trim.PLANKS).slab(Vector3(x-.05,-.6,-.05),Vector3(x+.05,2.05,.05)).slab(Vector3(x-.04,1.95,-.4),Vector3(x+.04,2.03,.4))
 for z in [-.32,.32]: t.tint("d8d4c8").hold(.3,func(): t.rod([Vector3(-2.2,2.,z),Vector3(0.,1.86,z),Vector3(2.2,2.,z)],.012,4))
 var codes=["d9d2c0","3f6f8c","b8432f","e0c069","6c8f5a","efe9dc"]
 for i in 6:
  var x=-1.8+i*.64
  var z=-.32 if i%2 else .32
  var tall=.55+.35*((i*7)%3)/2.
  t.cloth(codes[i]).plate([Vector3(x-.24,1.9,z),Vector3(x+.24,1.9,z),Vector3(x+.26,1.9-tall,z+.06),Vector3(x-.22,1.9-tall,z+.10)],.02,Vector3.BACK)
 t.solid_box(Vector3(-2.3,0.,-.1),Vector3(-2.1,2.,.1)).solid_box(Vector3(2.1,0.,-.1),Vector3(2.3,2.,.1))

func woodpile(t:Trim):
 for i in 15:
  var row_of=0 if i<6 else (1 if i<11 else 2)
  var n=i-[0,6,11][row_of]
  t.clad(["7a5c3c","6b5036","876a48"][i%3],Trim.PLANKS).tube(Vector3(-.68+n*.27+row_of*.14,.13+row_of*.23,.04*sin(i*3.)),.13,.12,1.1+.1*sin(i*2.),Vector3(PI*.5,0.,0.),7)
 for x in [-.95,.95]: t.clad(OLD_BAMBOO,Trim.PLANKS).slab(Vector3(x-.04,-.5,-.04),Vector3(x+.04,.9,.04))
 t.solid_box(Vector3(-1.,0.,-.6),Vector3(1.,.8,.6))

func well(t:Trim):
 for i in 10:
  var a=TAU*i/10.
  t.clad(STONE if i%2 else "8a8375",Trim.STONE).box(Vector3(cos(a)*.78,.15,sin(a)*.78),Vector3(.30,1.5,.54),Vector3(0.,-a,0.),Vector2.ONE,.03)
 t.tint("0f1a1c").tube(Vector3(0.,.5,0.),.70,.70,.04,Vector3.ZERO,12)
 for s in [-1.,1.]: t.clad(WOOD,Trim.PLANKS).slab(Vector3(s*.95-.06,-.3,-.06),Vector3(s*.95+.06,2.2,.06))
 t.tube(Vector3(0.,1.85,0.),.08,.08,1.9,Vector3(0.,0.,PI*.5),8).tint("c9bb94").rod([Vector3(.1,1.85,0.),Vector3(.1,1.2,0.)],.015,5)
 t.clad("7d6138",Trim.PLANKS).tube(Vector3(.1,1.06,0.),.11,.14,.26,Vector3.ZERO,9)
 t.clad(CLAY,Trim.TILES).gable(1.9,1.1,2.15,.45,.22,0,.07)
 t.solid_box(Vector3(-.9,-.3,-.9),Vector3(.9,.95,.9)).solid_box(Vector3(-1.1,2.15,-.7),Vector3(1.1,2.6,.7))

func coop(t:Trim):
 for x in [-.8,.8]: for z in [-.5,.5]: t.clad(OLD_BAMBOO,Trim.PLANKS).slab(Vector3(x-.04,-.5,z-.04),Vector3(x+.04,1.15,z+.04))
 t.slab(Vector3(-.85,.45,-.55),Vector3(.85,.50,.55)).slab(Vector3(-.85,.45,-.55),Vector3(.85,1.15,-.50)).slab(Vector3(-.85,.45,-.55),Vector3(-.80,1.15,.55))
 for i in 9: t.slab(Vector3(-.8+i*.2-.015,.5,.50),Vector3(-.8+i*.2+.015,1.1,.53))
 t.clad("8a8f8c",Trim.IRON).plate([Vector3(-1.,1.32,-.7),Vector3(1.,1.32,-.7),Vector3(1.,1.12,.75),Vector3(-1.,1.12,.75)],.04,Vector3(0.,1.,.14).normalized())
 for i in 3:
  var p=[Vector3(-.3,.62,0.),Vector3(.35,.62,.1),Vector3(1.35,.16,.5)][i]
  t.cloth(["e8e0cf","a4572f","3a2c26"][i]).ball(p,Vector3(.13,.11,.17),Vector3.ZERO,8).ball(p+Vector3(0.,.15,.13),Vector3(.055,.07,.06),Vector3.ZERO,6).cloth("c7402e").ball(p+Vector3(0.,.22,.14),Vector3(.02,.04,.05),Vector3.ZERO,5).cloth("e0a03a").tube(p+Vector3(0.,.15,.21),.018,.002,.05,Vector3(PI*.5,0.,0.),4)
  t.cloth(["d8cfb8","5c2f1f","1f1a18"][i]).ball(p+Vector3(0.,.07,-.17),Vector3(.05,.11,.08),Vector3(.5,0.,0.),6)
 t.solid_box(Vector3(-.9,0.,-.6),Vector3(.9,1.3,.6))

func water_tank(t:Trim):
 for x in [-.55,.55]: for z in [-.55,.55]: t.clad("6a6f6c",Trim.IRON).beam(Vector3(x*1.2,-.8,z*1.2),Vector3(x,2.3,z),.07)
 for s in [-1.,1.]: t.beam(Vector3(-.62,.9,s*.62),Vector3(.62,.9,s*.62),.05).beam(Vector3(s*.62,.9,-.62),Vector3(s*.62,.9,.62),.05)
 t.slab(Vector3(-.75,2.3,-.75),Vector3(.75,2.38,.75)).cloth("3f6f8c").tube(Vector3(0.,2.98,0.),.68,.68,1.2,Vector3.ZERO,14).tube(Vector3(0.,3.66,0.),.68,.22,.18,Vector3.ZERO,14)
 t.tint("6a6f6c").rod([Vector3(.6,2.5,.2),Vector3(.72,1.2,.2),Vector3(.72,.1,.2)],.025,6)
 t.solid_box(Vector3(-.7,-.5,-.7),Vector3(.7,3.6,.7))

func fruit_stand(t:Trim):
 poles(t,1.3,.8,2.1,1,OLD_BAMBOO,.05)
 t.clad("8d6a42",Trim.PLANKS).plate([Vector3(-1.4,.95,-.5),Vector3(1.4,.95,-.5),Vector3(1.4,.62,.75),Vector3(-1.4,.62,.75)],.05,Vector3(0.,1.,.26).normalized())
 for i in 32:
  var x=-1.25+(i%8)*.35
  var z=-.35+.3*(i/8)
  t.cloth(["e08a2c","7aa542","e3c34e","c9482f"][(i%8)/2]).ball(Vector3(x,.93-.26*(z+.5),z),Vector3(.11,.10,.11),Vector3.ZERO,6)
 for i in 3: t.cloth("dcc23e").ball(Vector3(-.9+i*.8,1.72,-.2),Vector3(.13,.24,.13),Vector3.ZERO,7)
 t.cloth("3f7f9a").plate([Vector3(-1.6,2.45,-1.),Vector3(1.6,2.45,-1.),Vector3(1.7,2.05,1.2),Vector3(-1.7,2.05,1.2)],.03,Vector3(0.,1.,.18).normalized())
 t.solid_box(Vector3(-1.4,0.,-.6),Vector3(1.4,.95,.75))

# Rows of vegetables behind low sticks.
func garden(t:Trim):
 for r in 3:
  t.clad("4d3a28",Trim.GRAVEL).slab(Vector3(-2.1,-.3,-1.2+r*1.05),Vector3(2.1,.13,-.66+r*1.05),.06)
  for i in 7:
   var p=Vector3(-1.8+i*.6,.13,-.93+r*1.05)
   if r==1:
    t.clad(OLD_BAMBOO,Trim.PLANKS).beam(p,p+Vector3(.05,1.1,0.),.025)
    for k in 3: t.cloth("5f8f3a").ball(p+Vector3(.05*(k%2),.3+k*.3,.03),Vector3(.15,.14,.13),Vector3.ZERO,6)
    t.cloth("c9382a").ball(p+Vector3(.1,.45,.10),Vector3.ONE*.045,Vector3.ZERO,6)
   else: t.cloth(["6a9a42","4f7f3a"][i%2]).ball(p+Vector3.UP*.10,Vector3(.19,.15,.19),Vector3.ZERO,7)
 for i in 8: t.clad(OLD_BAMBOO,Trim.PLANKS).slab(Vector3(-2.35+i*.67-.02,-.4,1.48),Vector3(-2.35+i*.67+.02,.6,1.52))
 t.beam(Vector3(-2.35,.45,1.5),Vector3(2.35,.45,1.5),.03)
 t.solid_box(Vector3(-2.1,-.3,-1.3),Vector3(2.1,.12,1.4))

# Paper flags on a string between two poles.
func banner_line(t:Trim):
 for x in [-3.6,3.6]: t.clad(WOOD,Trim.PLANKS).slab(Vector3(x-.05,-.6,-.05),Vector3(x+.05,3.9,.05))
 var path=[]
 for i in 13: path.append(Vector3(-3.6+i*.6,3.8-.55*(1.-pow((i-6)/6.,2.)),0.))
 t.tint("d8d4c8").hold(.3,func(): t.rod(path,.010,4))
 for i in 12:
  var p:Vector3=(path[i]+path[i+1])*.5
  t.cloth(["c7402e","e0b13c","3f8a8c","c84f8a","6c9a3c"][i%5]).plate([p+Vector3(-.22,0.,0.),p+Vector3(.22,0.,0.),p+Vector3(.22,-.38,.02),p+Vector3(.11,-.30,.02),p+Vector3(0.,-.38,.02),p+Vector3(-.11,-.30,.02),p+Vector3(-.22,-.38,.02)],.012,Vector3.BACK)
 t.solid_box(Vector3(-3.7,0.,-.1),Vector3(-3.5,3.9,.1)).solid_box(Vector3(3.5,0.,-.1),Vector3(3.7,3.9,.1))
