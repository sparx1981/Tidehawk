extends RefCounted
# Houses, shops, flats, halls and offices. Walls are flat panels whose windows and doors are
# drawn by facade.gdshader. Everything that sticks out is shaped by trim.gd.
# The front faces +Z, y=0 is the street, and a block fills w by d metres with everything on it.
const Forge=preload("res://forge.gd")
const Trim=preload("res://walls/trim.gd")
const Foundry=preload("res://foundry.gd")
const STOREY=3.05
const DEEP=6.           # Foundations, for blocks on a slope.
# What a letter in the row of a wall stands for, and the middle and half size of its opening
# as facade.gdshader draws it: none, window, band, tall glass, door, shop, high window, balcony door.
const KINDS=".wbgdshf"
const OPENING=[[.5,.5,0.,0.],[.5,.56,.29,.28],[.5,.56,.455,.235],[.5,.53,.42,.40],[.5,.36,.24,.36],[.5,.44,.44,.37],[.5,.72,.38,.13],[.5,.41,.27,.38]]
const CREAM="d6cfbd"
const IRONWORK="23282a"
const STEEL="6f7674"
const GREY="a39e92"
const CLAY="b4603c"
const TIMBER=["6b4e33","7d6142","57432f"]
const LEAVES=["3f6f6a","5b7f9a","7a4a34","4f6b46","cfc5aa"]   # Shutters and doors.
const CANVAS=["a8452e","3f6f6a","c08a3a","4a6686"]

# One building in the making.
class Part extends RefCounted:
 var walls=Forge.new()
 var t=Trim.new()
 var openings:Array=[]
 var placed:Array=[]     # Circles on the roof that are taken: x, z, radius.
 var top=0.              # The roof to stand on, or the ridge.
 var rng=RandomNumberGenerator.new()

 func _init(key:String):
  walls.rigged=true
  rng.seed=key.hash()

 func pick(list:Array): return list[rng.randi()%list.size()]

 func solid(a:Vector3,b:Vector3): t.solid_box(a,b)

 func commit() -> ArrayMesh:
  var rough=ImporterMesh.new()
  Trim.weld(rough,walls,{})
  t.add_to(rough)
  var mesh=rough.get_mesh()
  mesh.set_meta("blocks",t.blocks)
  mesh.set_meta("top",top)
  return mesh

# ---- Ready-made ----

# Every building that stands somewhere. tools/walls/check.gd prints the list when it has changed.
const KEYS=["flats 11.5 9.6 3 a","flats 11.5 9.6 4 a","flats 12 11 4 a","flats 12 14 4 a o","flats 12.1 14.6 3 a","flats 12.1 14.6 3 b","flats 12.1 14.6 4 a",
 "flats 12.1 14.6 4 b","flats 14.6 12.1 3 a","flats 14.6 12.1 4 a","flats 15 11 4 a o","flats 15.0 18.0 3 a","flats 15.0 18.0 3 b",
 "flats 15.0 18.0 4 a","flats 15.0 18.0 4 b","flats 18.0 15.0 3 a","flats 18.0 15.0 4 a","flats 9.6 11.5 4 a","flats 9.6 11.5 4 b",
 "hall 12.0 10.8 5.22 a 2 f","hall 13 20 4.3 a 2","hall 14.6 12.1 4.4 a 2","hall 15.0 18.0 4.4 a 2","hall 16 17 4.8 a 2","hall 17 37 7.6 a 2",
 "hall 18 24 5.4 a 2","hall 18.0 15.0 4.4 a 2","hall 19 18 6.4 a 2","hall 19 35 7.3 a 2","hall 20 29 4.1 a 2","hall 23 28 8.6 a 2",
 "hall 34 18 6.4 a 3","house 11.5 9.6 2 a","house 12.1 14.6 2 a","house 12.1 14.6 2 b","house 14.6 12.1 2 a","house 15.0 18.0 2 a",
 "house 15.0 18.0 2 b","house 18.0 15.0 2 a","house 9.6 11.5 2 a","house 9.6 11.5 2 b","office 12 14 4 3.2 0 a o","office 12 14 4 3.2 1 a",
 "office 12 14 5 3.2 0 a o","office 12 14 6 3.2 1 a o","office 12 14 6 3.2 2 a o","office 15 11 7 3.2 1 a o","office 15 14 6 3.2 2 a o",
 "office 17 16 4 3 1 a o","office 19 17 7 3 0 a o","office 19 18 10 3 2 a o","office 8.3 7.7 2 3.745 1 a o","shops 11.5 9.6 2 a","shops 11.5 9.6 3 a",
 "shops 12 14 3 a","shops 12.1 14.6 2 a","shops 12.1 14.6 2 b","shops 12.1 14.6 3 a","shops 12.1 14.6 3 b","shops 12.1 14.6 4 a","shops 12.1 14.6 4 b",
 "shops 14.6 12.1 2 a","shops 14.6 12.1 3 a","shops 15 14 3 a","shops 15.0 18.0 2 a","shops 15.0 18.0 2 b","shops 15.0 18.0 3 a","shops 15.0 18.0 3 b",
 "shops 15.0 18.0 4 a","shops 15.0 18.0 4 b","shops 18.0 15.0 2 a","shops 18.0 15.0 3 a","shops 18.0 15.0 4 a","shops 9.6 11.5 2 a",
 "shops 9.6 11.5 2 b","shops 9.6 11.5 3 a","shops 9.6 11.5 3 b","shops 9.6 11.5 4 a"]
const SOURCES=["res://forge.gd","res://walls/trim.gd","res://walls/mason.gd"]
static var stock={}

static func catalogue() -> Dictionary: return {"name":"houses","keys":KEYS,"shape":shape,"sources":SOURCES}

# For example "shops 12.1 14.6 3 a": kind, width, depth, floors and a letter that changes the details.
static func shape(key:String) -> Part:
 var k=key.split(" ")
 var w=float(k[1])
 var d=float(k[2])
 match k[0]:
  "house": return house(w,d,int(k[3]),k[4])
  "shops": return shops(w,d,int(k[3]),k[4])
  "flats": return flats(w,d,int(k[3]),k[4],STOREY,k.size()>5)
  "hall": return hall(w,d,float(k[3]),k[4],int(k[5]),k.size()>6)
 return office(w,d,int(k[3]),float(k[4]),int(k[5]),k[6],k.size()>7)

static func mesh(key:String) -> ArrayMesh:
 if stock.is_empty(): stock=Foundry.supply("houses",SOURCES,KEYS,shape)
 if not stock.has(key): stock[key]=shape(key).commit()
 return stock[key]

# The two materials of every building: walls with windows, and everything else.
static var paints:Array[ShaderMaterial]=[]
static func coats() -> Array[ShaderMaterial]:
 if paints.is_empty():
  for path in ["res://walls/facade.gdshader","res://walls/structure.gdshader"]:
   var m=ShaderMaterial.new()
   m.shader=load(path)
   m.set_shader_parameter("wear",preload("res://wear.png"))
   m.set_shader_parameter("tyre_print",preload("res://materials/tyre.png"))
   m.set_shader_parameter("age",preload("res://walls/age.webp"))
   m.set_shader_parameter("skin",preload("res://walls/skin.webp"))
   m.set_shader_parameter("bump",preload("res://walls/bump.webp"))
   paints.append(m)
  paints[0].set_shader_parameter("rooms",preload("res://materials/rooms.png"))
 return paints

static func raise(key:String,paint:Color,layer:int) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh(key)
 for i in node.mesh.get_surface_count(): node.set_surface_override_material(i,coats()[i])
 node.set_instance_shader_parameter("cladding",Color(paint,layer/16.))
 node.set_meta("piece",key)
 return node

# ---- Walls ----

# A row of n openings, the same from both ends, with something else in the middle.
static func row(n:int,fill:String,middle="") -> String:
 var s=""
 for i in n: s+=fill[mini(i,n-1-i)%fill.length()]
 if middle!="": s[n/2]=middle
 return s

static func count(length:float,cell:float) -> int: return maxi(1,roundi(length/cell))

# A panel facing along Z, or along X, from the lowest row up.
static func wall(b:Part,across:bool,side:float,at:float,from:float,to:float,y:float,rows:Array,tall=STOREY,shade=1.,first=0):
 var f=b.walls
 var out=Vector3(0.,0.,side) if across else Vector3(side,0.,0.)
 var right=Vector3.RIGHT if across else Vector3.BACK
 var base=Vector3(0.,y,at) if across else Vector3(at,y,0.)
 for r in rows.size():
  var line:String=rows[r]
  var n=line.length()
  var cell=(to-from)/n
  f.joint=Vector2(cell,tall)
  var i=0
  while i<n:
   var j=i
   while j<n and line[j]==line[i]: j+=1
   var kind=KINDS.find(line[i])
   f.ink=Color(shade,shade,shade,kind/16.)
   var at_row=func(u,v): return f.put(base+right*(from+u*cell)+Vector3.UP*v*tall,out,Vector2(u,first+v))
   var a=at_row.call(i,r)
   var c=at_row.call(j,r)
   var d=at_row.call(j,r+1)
   var e=at_row.call(i,r+1)
   f.tri(a,c,d)
   f.tri(a,d,e)
   if kind>0:
    var o=OPENING[kind]
    for k in range(i,j): b.openings.append({"c":base+right*(from+(k+.5)*cell)+Vector3.UP*(r+o[1])*tall,"out":out,"right":right,"hw":o[2]*cell,"hh":o[3]*tall,"cell":cell,"kind":line[i],"row":first+r,"column":k,"of":n})
   i=j

# Four walls. sides holds the rows of the front, back, left and right.
static func shell(b:Part,x0:float,x1:float,z0:float,z1:float,y:float,sides:Array,tall=STOREY,shade=1.,first=0):
 wall(b,true,1.,z1,x0,x1,y,sides[0],tall,shade,first)
 wall(b,true,-1.,z0,x0,x1,y,sides[1],tall,shade,first)
 wall(b,false,-1.,x0,z0,z1,y,sides[2],tall,shade,first)
 wall(b,false,1.,x1,z0,z1,y,sides[3],tall,shade,first)
 b.solid(Vector3(x0,y-(DEEP if y<.5 else 0.),z0),Vector3(x1,y+tall*sides[0].size(),z1))

# A band round four walls.
static func belt(b:Part,x0:float,x1:float,z0:float,z1:float,y:float,tall:float,out:float,soft=0.):
 b.t.slab(Vector3(x0-out,y,z1),Vector3(x1+out,y+tall,z1+out),soft).slab(Vector3(x0-out,y,z0-out),Vector3(x1+out,y+tall,z0),soft)
 b.t.slab(Vector3(x0-out,y,z0),Vector3(x0,y+tall,z1),soft).slab(Vector3(x1,y,z0),Vector3(x1+out,y+tall,z1),soft)

static func plinth(b:Part,x0:float,x1:float,z0:float,z1:float,tall=.32,code=GREY,layer=Trim.CONCRETE):
 b.t.clad(code,layer)
 belt(b,x0,x1,z0,z1,-DEEP,DEEP+tall,.07)

static func corners(b:Part,x0:float,x1:float,z0:float,z1:float,y:float,tall:float,wide=.34,out=.05):
 for x in [x0,x1]:
  for z in [z0,z1]:
   var sx=signf(x-(x0+x1)*.5)
   var sz=signf(z-(z0+z1)*.5)
   b.t.slab(Vector3(x-sx*wide,y,z-sz*.02),Vector3(x+sx*out,y+tall,z+sz*out)).slab(Vector3(x-sx*.02,y,z-sz*wide),Vector3(x+sx*out,y+tall,z))

# ---- Round the windows ----

static func span(o:Dictionary,along:float,up:float,deep:float) -> Vector3: return Vector3(along,up,deep) if o.right.x>.5 else Vector3(deep,up,along)

static func shutters(b:Part,code:String,rows=[0,9]):
 b.t.clad(code,Trim.SHUTTER)
 for o in b.openings:
  if not o.kind in "wf" or o.row<rows[0] or o.row>rows[1]: continue
  var wide=minf(o.hw*.92,o.cell*.5-o.hw-.03)
  if wide<.2: continue
  for s in [-1.,1.]: b.t.box(o.c+o.right*s*(o.hw+wide*.5+.02)+o.out*.035,span(o,wide,o.hh*2.,.05),Vector3.ZERO,Vector2.ONE,0.)

# A moulding over each window, or a small roof.
static func lintels(b:Part,deep=.09,kinds="wfd"):
 for o in b.openings:
  if o.kind in kinds: b.t.box(o.c+Vector3.UP*(o.hh+.10)+o.out*deep*.5,span(o,o.hw*2.+.26,.13,deep),Vector3.ZERO,Vector2.ONE,0.)

static func grilles(b:Part):
 b.t.tint(IRONWORK)
 for o in b.openings:
  if o.kind!="w" or o.row>0: continue
  for k in 5: b.t.box(o.c+o.right*(k-2)*o.hw*.44+o.out*.12,span(o,.022,o.hh*2.06,.022),Vector3.ZERO,Vector2.ONE,0.)
  for y in [-1.,0.,1.]: b.t.box(o.c+Vector3.UP*y*o.hh+o.out*.11,span(o,o.hw*2.1,.03,.03),Vector3.ZERO,Vector2.ONE,0.)
  for s in [-1.,1.]: b.t.box(o.c+o.right*s*o.hw*1.02+o.out*.06,span(o,.03,o.hh*2.,.12),Vector3.ZERO,Vector2.ONE,0.)

# Cooling boxes under some windows.
static func coolers(b:Part,chance:float):
 for o in b.openings:
  if o.row==0 or o.kind!="w" or b.rng.randf()>chance: continue
  var p:Vector3=o.c-Vector3.UP*(o.hh+.36)+o.out*.19+o.right*b.rng.randf_range(-.2,.2)
  b.t.clad("cfccc2",Trim.RUST).box(p,span(o,.78,.52,.32),Vector3.ZERO,Vector2.ONE,.02)
  b.t.tint("3a3f40").box(p+o.out*.165-o.right*.10,span(o,.44,.42,.012),Vector3.ZERO,Vector2.ONE,0.)

static func awning(b:Part,c:Vector3,out:Vector3,right:Vector3,wide:float,deep:float,code:String):
 var n=maxi(3,roundi(wide/.42))
 for k in n:
  b.t.cloth(code if k%2 else CREAM)
  var a=c+right*(k-n*.5)*wide/n
  var z=c+right*(k+1-n*.5)*wide/n
  var drop=out*deep-Vector3.UP*deep*.42
  b.t.plate([a,z,z+drop,a+drop],.02,(Vector3.UP+out*.42).normalized())
  b.t.plate([a+drop,z+drop,z+drop-Vector3.UP*.2,a+drop-Vector3.UP*.2],.015,out)
 b.t.tint(IRONWORK)
 for s in [-.5,.5]: b.t.beam(c+right*wide*s-Vector3.UP*.75,c+right*wide*s+out*deep-Vector3.UP*deep*.42,.03)

# Roller doors, set into the front of a hall.
static func roller(b:Part,c:Vector3,out:Vector3,right:Vector3,wide:float,tall:float,code:String):
 var o={"right":right}
 b.t.clad(code,Trim.SHUTTER).box(c+Vector3.UP*tall*.5+out*.03,span(o,wide,tall,.06),Vector3.ZERO,Vector2.ONE,0.)
 b.t.clad(GREY,Trim.CONCRETE)
 for s in [-1.,1.]: b.t.box(c+right*s*(wide*.5+.11)+Vector3.UP*(tall*.5+.05)+out*.07,span(o,.22,tall+.1,.18),Vector3.ZERO,Vector2.ONE,.02)
 b.t.box(c+Vector3.UP*(tall+.2)+out*.09,span(o,wide+.5,.4,.24),Vector3.ZERO,Vector2.ONE,.02)

# ---- Balconies and arcades ----

static func balcony(b:Part,c:Vector3,out:Vector3,right:Vector3,wide:float,deep:float,style:String,code:String):
 var t=b.t
 var o={"right":right}
 t.clad(GREY,Trim.CONCRETE).box(c+out*deep*.5-Vector3.UP*.07,span(o,wide,.15,deep),Vector3.ZERO,Vector2.ONE,0.)
 var a=c-right*(wide*.5-.05)
 var z=c+right*(wide*.5-.05)
 var far=out*(deep-.05)
 if style=="solid":
  t.own().box(c+out*(deep-.05)+Vector3.UP*.46,span(o,wide,.92,.09),Vector3.ZERO,Vector2.ONE,0.)
  for p in [a,z]: t.box(p+out*deep*.5+Vector3.UP*.46,span(o,.09,.92,deep-.1),Vector3.ZERO,Vector2.ONE,0.)
  t.tint(code).box(c+out*(deep-.05)+Vector3.UP*.95,span(o,wide+.06,.06,.16),Vector3.ZERO,Vector2.ONE,0.)
 else:
  t.tint(code)
  t.railing(a+far,z+far,.95,.19)
  t.railing(a+out*.05,a+far,.95,.24)
  t.railing(z+out*.05,z+far,.95,.24)
 b.solid(c-right*wide*.5-Vector3.UP*.15,c+right*wide*.5+out*deep)

# Square pillars with arches between them, along X at the front line z.
static func arcade(b:Part,x0:float,x1:float,z:float,top:float,bays:int,thick=.38):
 var t=b.t
 var wide=(x1-x0-thick)/bays
 var spring=top-1.05
 for i in bays+1:
  var x=x0+thick*.5+i*wide
  t.own().slab(Vector3(x-thick*.5,-.1,z-thick),Vector3(x+thick*.5,spring,z))
  t.clad(CREAM,Trim.PLASTER).slab(Vector3(x-thick*.5-.05,-DEEP,z-thick-.05),Vector3(x+thick*.5+.05,.34,z+.05)).slab(Vector3(x-thick*.5-.05,spring-.13,z-thick-.05),Vector3(x+thick*.5+.05,spring,z+.05))
  b.solid(Vector3(x-thick*.5,-DEEP,z-thick),Vector3(x+thick*.5,top,z))
 t.own()
 for i in bays:
  var l=x0+thick+i*wide
  var half=(wide-thick)*.5
  var curve=[]
  for k in 11:
   var a=PI*k/10.
   curve.append(Vector2(l+half-cos(a)*half,spring+sin(a)*.72))
  for k in 10:
   var p:Vector2=curve[k]
   var q:Vector2=curve[k+1]
   for side in [[z,1.],[z-thick,-1.]]: t.face([Vector3(p.x,p.y,side[0]),Vector3(q.x,q.y,side[0]),Vector3(q.x,top,side[0]),Vector3(p.x,top,side[0])],Vector3(0.,0.,side[1]))
   t.face([Vector3(p.x,p.y,z),Vector3(q.x,q.y,z),Vector3(q.x,q.y,z-thick),Vector3(p.x,p.y,z-thick)],Vector3(l+half,spring-.6,z)-Vector3((p.x+q.x)*.5,(p.y+q.y)*.5,z))
  # Above the pillar to the left.
 for i in bays+1:
  var x=x0+i*wide
  for side in [[z,1.],[z-thick,-1.]]: t.face([Vector3(x,spring,side[0]),Vector3(x+thick,spring,side[0]),Vector3(x+thick,top,side[0]),Vector3(x,top,side[0])],Vector3(0.,0.,side[1]))
 for s in [[x0,-1.],[x1,1.]]: t.face([Vector3(s[0],spring,z-thick),Vector3(s[0],spring,z),Vector3(s[0],top,z),Vector3(s[0],top,z-thick)],Vector3(s[1],0.,0.))

# ---- Roofs ----

# A flat roof to stand on, with a wall round it.
static func deck(b:Part,x0:float,x1:float,z0:float,z1:float,y:float,tall:float,code=CREAM,thick=.2):
 var t=b.t
 t.clad("8d887c",Trim.GRAVEL).face([Vector3(x0,y,z0),Vector3(x1,y,z0),Vector3(x1,y,z1),Vector3(x0,y,z1)],Vector3.UP)
 b.top=maxf(b.top,y)
 b.solid(Vector3(x0,y-.4,z0),Vector3(x1,y,z1))
 if tall<=0.: return
 t.own(.97)
 for s in [[x0,x1,z0,z0+thick],[x0,x1,z1-thick,z1],[x0,x0+thick,z0+thick,z1-thick],[x1-thick,x1,z0+thick,z1-thick]]:
  t.slab(Vector3(s[0],y-.35,s[2]),Vector3(s[1],y+tall,s[3]))
  b.solid(Vector3(s[0],y,s[2]),Vector3(s[1],y+tall,s[3]))
 t.clad(code,Trim.PLASTER)
 belt(b,x0+thick,x1-thick,z0+thick,z1-thick,y+tall,.09,thick+.06)

# Things people put on a flat roof, wherever there is room.
static func furnish(b:Part,x0:float,x1:float,z0:float,z1:float,y:float,list:Array):
 for kind in list:
  var r={"tank":.95,"cooler":.8,"plant":1.75,"stairs":2.1,"mast":.5,"dish":.7,"washing":2.0,"solar":1.9,"window":1.5,"pipe":.5}[kind]
  for attempt in 40:
   var p=Vector2(b.rng.randf_range(x0+r,x1-r),b.rng.randf_range(z0+r,z1-r)) if x1-x0>r*2. and z1-z0>r*2. else Vector2((x0+x1)*.5,(z0+z1)*.5)
   # Stairs and plant keep to the back, out of the way.
   if kind in ["stairs","plant"] and attempt<30: p.y=z0+r+.1
   if b.placed.any(func(q): return Vector2(q.x,q.y).distance_to(p)<q.z+r): continue
   b.placed.append(Vector3(p.x,p.y,r))
   fixture(b,kind,Vector3(p.x,y,p.y))
   break

static func fixture(b:Part,kind:String,p:Vector3):
 var t=b.t
 var before=t.frame
 t.frame=before*Transform3D(Basis(Vector3.UP,(b.rng.randi()%4)*PI*.5 if kind in ["cooler","dish","washing"] else 0.),p)
 match kind:
  "tank":
   var code=b.pick(["2b4357","22282b","c9c4b4"])
   t.tint(STEEL)
   for x in [-.45,.45]:
    for z in [-.45,.45]: t.slab(Vector3(x-.04,0.,z-.04),Vector3(x+.04,.62,z+.04))
   t.clad("7d6142",Trim.PLANKS).slab(Vector3(-.62,.62,-.62),Vector3(.62,.70,.62))
   t.tint(code).tube(Vector3(0.,1.36,0.),.60,.60,1.3,Vector3.ZERO,16).tube(Vector3(0.,2.10,0.),.60,.20,.20,Vector3.ZERO,16).tube(Vector3(0.,2.23,0.),.19,.19,.08,Vector3.ZERO,10)
   for h in [.95,1.36,1.77]: t.tube(Vector3(0.,h,0.),.625,.625,.05,Vector3.ZERO,16)
   t.tint(STEEL).rod([Vector3(.55,.9,.3),Vector3(.75,.9,.3),Vector3(.75,.02,.3)],.03,5)
   b.solid(Vector3(-.62,0.,-.62),Vector3(.62,2.2,.62))
  "cooler":
   t.clad("c6c3b8",Trim.RUST).box(Vector3(0.,.52,0.),Vector3(1.05,.80,.62),Vector3.ZERO,Vector2.ONE,.03)
   t.tint("2f3435").tube(Vector3(0.,.52,.315),.31,.31,.02,Vector3(PI*.5,0.,0.),14)
   t.tint(STEEL).slab(Vector3(-.5,0.,-.25),Vector3(-.4,.12,.25)).slab(Vector3(.4,0.,-.25),Vector3(.5,.12,.25))
   b.solid(Vector3(-.5,0.,-.3),Vector3(.5,.92,.3))
  "plant":
   t.clad("9ba09b",Trim.SHUTTER).box(Vector3(0.,.85,0.),Vector3(2.5,1.5,1.7),Vector3.ZERO,Vector2.ONE,.03)
   t.tint("2f3435")
   for x in [-.6,.6]: t.tube(Vector3(x,1.63,0.),.46,.46,.10,Vector3.ZERO,16)
   t.clad("8f948f",Trim.IRON).slab(Vector3(1.25,.35,-.3),Vector3(1.75,.95,.3)).slab(Vector3(1.45,0.,-.3),Vector3(1.75,.4,.3))
   b.solid(Vector3(-1.25,0.,-.85),Vector3(1.25,1.65,.85))
  "stairs":
   t.own().slab(Vector3(-1.3,0.,-1.4),Vector3(1.3,2.45,1.4))
   t.clad(GREY,Trim.CONCRETE).slab(Vector3(-1.48,2.45,-1.58),Vector3(1.48,2.62,1.58))
   t.clad("54605c",Trim.PLANKS).slab(Vector3(-.45,0.,1.4),Vector3(.45,2.0,1.45))
   t.tint("ffdca8",true).slab(Vector3(-.12,2.12,1.4),Vector3(.12,2.24,1.5))
   b.solid(Vector3(-1.3,0.,-1.4),Vector3(1.3,2.62,1.4))
  "mast":
   t.tint(STEEL).rod([Vector3.ZERO,Vector3(0.,3.1,0.)],.03,5)
   for k in 4: t.beam(Vector3(-.5+k*.08,2.2+k*.25,0.),Vector3(.5-k*.08,2.2+k*.25,0.),.018)
   t.beam(Vector3(0.,2.55,-.5),Vector3(0.,2.55,.5),.018)
  "dish":
   t.tint(STEEL).rod([Vector3.ZERO,Vector3(0.,.62,0.)],.04,6)
   t.tint("cfccc2").tube(Vector3(0.,.85,.10),.12,.52,.16,Vector3(PI*.5-.6,0.,0.),16)
   t.tint(STEEL).rod([Vector3(0.,.75,.1),Vector3(0.,1.18,.55)],.014,4)
  "washing":
   t.tint(STEEL)
   for x in [-1.7,1.7]: t.rod([Vector3(x,0.,0.),Vector3(x,1.9,0.)],.03,5)
   t.beam(Vector3(-1.7,1.82,0.),Vector3(1.7,1.82,0.),.012)
   var x=-1.5
   while x<1.2:
    var wide=b.rng.randf_range(.35,.75)
    var long=b.rng.randf_range(.55,1.15)
    t.cloth(b.pick(["d8d2c2","b9503c","4a7a94","c9a24a","7a9a7a","e3dccb"]))
    t.plate([Vector3(x,1.82,0.),Vector3(x+wide,1.82,0.),Vector3(x+wide,1.82-long,.07),Vector3(x,1.82-long*.96,.05)],.012,Vector3.BACK)
    x+=wide+.12
  "solar":
   t.tint(STEEL)
   for x in [-1.1,1.1]: t.slab(Vector3(x-.03,0.,-.5),Vector3(x+.03,.75,-.44)).slab(Vector3(x-.03,0.,.5),Vector3(x+.03,.25,.56))
   for k in 3:
    t.tint("1b2d36").box(Vector3(-.85+k*.85,.52,.02),Vector3(.80,.04,1.35),Vector3(.45,0.,0.),Vector2.ONE,0.)
    t.tint("c3c6c1").box(Vector3(-.85+k*.85,.50,.02),Vector3(.84,.03,1.39),Vector3(.45,0.,0.),Vector2.ONE,0.)
  "window":
   t.clad(GREY,Trim.CONCRETE).slab(Vector3(-1.1,0.,-1.1),Vector3(1.1,.28,1.1))
   t.tint("18323d").box(Vector3(0.,.48,0.),Vector3(1.9,.42,1.9),Vector3.ZERO,Vector2(.25,.25),0.)
  "pipe":
   t.tint(STEEL).tube(Vector3(0.,.45,0.),.10,.10,.9,Vector3.ZERO,8).tube(Vector3(0.,.98,0.),.20,.06,.14,Vector3.ZERO,10)
 t.frame=before

# ---- Kinds of building ----

# An open roof leaves room for a landing, or for a gun in the middle and crew around it.
const CLEAR=[Vector3(0.,0.,3.7),Vector3(4.4,3.6,1.5),Vector3(-4.4,3.6,1.5),Vector3(4.4,-3.6,1.5),Vector3(-4.4,-3.6,1.5),
 Vector3(3.6,4.4,1.5),Vector3(-3.6,4.4,1.5),Vector3(3.6,-4.4,1.5),Vector3(-3.6,-4.4,1.5)]

# A plastered house under a hipped roof of clay tiles, with a gallery along the front.
static func house(w:float,d:float,floors:int,look:String) -> Part:
 var b=Part.new("house %s %s %d %s"%[w,d,floors,look])
 var t=b.t
 var x1=w*.5-.75
 var z0=-d*.5+.75
 var z1=d*.5-2.35
 var porch=d*.5-.62
 var n=count(x1*2.,2.35)
 var m=count(z1-z0,2.5)
 var wood:String=b.pick(TIMBER)
 var front=[row(n,"w","d")]
 var back=[row(n,"w")]
 var left=[row(m,"w.")]
 for i in range(1,floors):
  front.append(row(n,"f"))
  back.append(row(n,"w"))
  left.append(row(m,"w"))
 shell(b,-x1,x1,z0,z1,0.,[front,back,left,left])
 plinth(b,-x1,x1,z0,z1,.36,"8f8a7e",Trim.STONE)
 shutters(b,b.pick(LEAVES))
 t.clad(CREAM,Trim.PLASTER)
 lintels(b)
 corners(b,-x1,x1,z0,z1,.36,floors*STOREY-.36)
 var eaves=floors*STOREY
 # Gallery: posts through both floors, a boarded deck and a rail.
 t.clad("8f8a7e",Trim.STONE).slab(Vector3(-x1-.1,-DEEP,z1),Vector3(x1+.1,.24,porch+.1))
 b.solid(Vector3(-x1,-DEEP,z1),Vector3(x1,.24,porch+.1))
 t.steps(Vector3(0.,-.1,porch+.55),Vector3.FORWARD,2.2,2,.17,.28)
 var posts=maxi(2,roundi(x1*2./2.9))
 for i in posts+1:
  var x=lerpf(-x1+.05,x1-.05,i/float(posts))
  t.clad(wood,Trim.PLANKS).slab(Vector3(x-.09,.24,porch-.09),Vector3(x+.09,eaves-.02,porch+.09))
  for h in range(1,floors+1):
   for s in [-1.,1.]:
    if absf(x+s*.5)<x1: t.beam(Vector3(x+s*.06,h*STOREY-.72,porch),Vector3(x+s*.52,h*STOREY-.24,porch),.07)
 for h in range(1,floors):
  t.clad(wood,Trim.PLANKS,true).slab(Vector3(-x1,h*STOREY-.16,z1),Vector3(x1,h*STOREY-.02,porch+.14))
  t.clad(wood,Trim.PLANKS).slab(Vector3(-x1,h*STOREY-.34,porch-.07),Vector3(x1,h*STOREY-.16,porch+.07))
  t.tint(CREAM)
  for i in posts: t.railing(Vector3(lerpf(-x1+.05,x1-.05,i/float(posts))+.1,h*STOREY,porch),Vector3(lerpf(-x1+.05,x1-.05,(i+1)/float(posts))-.1,h*STOREY,porch),.95,.2)
  for s in [-1.,1.]: t.railing(Vector3(s*(x1-.05),h*STOREY,z1+.05),Vector3(s*(x1-.05),h*STOREY,porch-.1),.95,.24)
  b.solid(Vector3(-x1,h*STOREY-.3,z1),Vector3(x1,h*STOREY,porch+.14))
 t.clad(wood,Trim.PLANKS).slab(Vector3(-x1,eaves-.24,porch-.08),Vector3(x1,eaves-.02,porch+.08))
 # One roof over the walls and the gallery.
 var deep=porch-z0
 var middle=(porch+z0)*.5
 var rise=minf(x1*2.,deep)*.24
 t.frame.origin.z=middle
 t.clad("6d5540",Trim.PLANKS).face([Vector3(-x1-.6,eaves-.02,-deep*.5-.6),Vector3(x1+.6,eaves-.02,-deep*.5-.6),Vector3(x1+.6,eaves-.02,deep*.5+.6),Vector3(-x1-.6,eaves-.02,deep*.5+.6)],Vector3.DOWN)
 t.clad(CLAY,Trim.TILES)
 b.top=t.hip(x1*2.,deep,eaves+.30,rise,.62)
 t.caps(x1*2.,deep,eaves+.30,rise,.62)
 t.tint(CREAM)
 belt(b,-x1-.52,x1+.52,-deep*.5-.52,deep*.5+.52,eaves-.03,.16,.06)
 b.solid(Vector3(-x1-.5,eaves,-deep*.5-.5),Vector3(x1+.5,eaves+rise*.55,deep*.5+.5))
 # Chimney of the kitchen and an aerial.
 t.own().slab(Vector3(x1*.45,eaves+.6,-deep*.5+1.0),Vector3(x1*.45+.55,eaves+rise+.55,-deep*.5+1.55))
 t.clad(GREY,Trim.CONCRETE).slab(Vector3(x1*.45-.08,eaves+rise+.55,-deep*.5+.92),Vector3(x1*.45+.63,eaves+rise+.65,-deep*.5+1.63))
 t.frame.origin.z=0.
 return b

# Shops behind an arcade, homes above and a flat roof.
static func shops(w:float,d:float,floors:int,look:String) -> Part:
 var b=Part.new("shops %s %s %d %s"%[w,d,floors,look])
 var t=b.t
 var x1=w*.5-.35
 var z0=-d*.5+.45
 var z1=d*.5-1.15
 var inner=z1-2.5
 var n=count(x1*2.,2.3)
 var m=count(z1-z0,2.5)
 var tall=3.5
 shell(b,-x1,x1,z0,inner,0.,[[row(n,"s","d")],[row(n,"w.","d")],[row(count(inner-z0,2.5),"w")],[row(count(inner-z0,2.5),".w")]],tall,.92)
 var up=range(1,floors).map(func(i): return row(n,"f" if i==1 else "w"))
 var behind=range(1,floors).map(func(_i): return row(n,"w"))
 var flank=range(1,floors).map(func(_i): return row(m,".w"))
 shell(b,-x1,x1,z0,z1,tall,[up,behind,flank,flank],STOREY,1.,1)
 arcade(b,-x1,x1,z1,tall,maxi(3,roundi(x1*2./3.1)))
 t.clad(CREAM,Trim.PLASTER).face([Vector3(-x1,tall,inner),Vector3(x1,tall,inner),Vector3(x1,tall,z1),Vector3(-x1,tall,z1)],Vector3.DOWN)
 t.clad("a89a84",Trim.STONE).slab(Vector3(-x1-.05,-DEEP,inner),Vector3(x1+.05,.16,z1+.45))
 b.solid(Vector3(-x1,-DEEP,inner),Vector3(x1,.16,z1+.45))
 plinth(b,-x1,x1,z0,inner,.34)
 var eaves=tall+(floors-1)*STOREY
 t.clad(CREAM,Trim.PLASTER)
 belt(b,-x1,x1,z0,z1,tall-.12,.24,.09)
 belt(b,-x1,x1,z0,z1,eaves-.02,.16,.10)
 belt(b,-x1,x1,z0,z1,eaves+.14,.14,.22)
 for h in range(2,floors): belt(b,-x1,x1,z0,z1,tall+(h-1)*STOREY-.06,.12,.05)
 corners(b,-x1,x1,z0,z1,tall+.12,eaves-tall-.12)
 lintels(b,.10)
 var leaf:String=b.pick(LEAVES)
 shutters(b,leaf,[1,9])
 grilles(b)
 coolers(b,.22)
 # Small balconies over the arcade, one long one on narrow fronts.
 for o in b.openings.duplicate():
  if o.kind=="f" and o.row==1 and (o.column%2==0 or n<5): balcony(b,Vector3(o.c.x,tall+.14,z1),Vector3.BACK,Vector3.RIGHT,o.cell*.92,.85,"iron",IRONWORK)
 deck(b,-x1,x1,z0,z1,eaves+.28,.62)
 # Stepped front with a name board.
 var peak=eaves+.90
 t.own(.97).slab(Vector3(-x1*.55,peak,z1-.24),Vector3(x1*.55,peak+.55,z1)).slab(Vector3(-x1*.28,peak+.55,z1-.24),Vector3(x1*.28,peak+.95,z1))
 t.clad(CREAM,Trim.PLASTER).slab(Vector3(-x1*.58,peak+.55,z1-.28),Vector3(x1*.58,peak+.64,z1+.05)).slab(Vector3(-x1*.31,peak+.95,z1-.28),Vector3(x1*.31,peak+1.05,z1+.05))
 t.tint(leaf).slab(Vector3(-x1*.42,peak-.34,z1),Vector3(x1*.42,peak+.26,z1+.06))
 t.tint(CREAM).slab(Vector3(-x1*.36,peak-.10,z1+.06),Vector3(x1*.36,peak+.02,z1+.07))
 for k in 2:
  var z=lerpf(z0,inner,.3+k*.42)
  awning(b,Vector3(x1,2.72,z),Vector3.RIGHT,Vector3.BACK,2.1,1.0,b.pick(CANVAS))
 furnish(b,-x1+.3,x1-.3,z0+.3,z1-.3,eaves+.28,["stairs","tank","washing","mast","cooler","pipe","dish"])
 return b

# A block of flats with stacks of balconies.
static func flats(w:float,d:float,floors:int,look:String,tall=STOREY,open=false) -> Part:
 var b=Part.new("flats %s %s %d %s"%[w,d,floors,look])
 var t=b.t
 if open: b.placed.append_array(CLEAR)
 var x1=w*.5-.2
 var z0=-d*.5+1.15
 var z1=d*.5-1.35
 var n=count(x1*2.,2.35)
 var m=count(z1-z0,2.6)
 var front=[row(n,"s","d")]
 var back=[row(n,".w","d")]
 var flank=[row(m,".h")]
 for i in range(1,floors):
  front.append(row(n,"fw"))
  back.append(row(n,"wf"))
  flank.append(row(m,".w"))
 shell(b,-x1,x1,z0,z1,0.,[front,back,flank,flank],tall)
 plinth(b,-x1,x1,z0,z1,.34)
 var code:String=b.pick([IRONWORK,CREAM,"3f6f6a","7a4a34"])
 var style="solid" if b.rng.randf()<.5 else "iron"
 for o in b.openings.duplicate():
  if o.kind=="f": balcony(b,Vector3(o.c.x,o.row*tall+.08,o.c.z),o.out,Vector3.RIGHT,o.cell*1.12 if o.cell>2. else o.cell*.98,1.1,style,code)
 t.clad(GREY,Trim.CONCRETE)
 for h in range(1,floors): belt(b,-x1,x1,z0,z1,h*tall-.07,.14,.04)
 belt(b,-x1,x1,z0,z1,floors*tall-.05,.36,.12)
 # Canopy and a strip of stair windows over the door.
 t.slab(Vector3(-1.6,2.62,z1),Vector3(1.6,2.78,z1+1.3))
 t.tint(STEEL)
 for s in [-1.,1.]: t.rod([Vector3(s*1.45,0.,z1+1.15),Vector3(s*1.45,2.62,z1+1.15)],.04,6)
 coolers(b,.34)
 grilles(b)
 # Drain pipes at the corners.
 t.clad("8d8a80",Trim.RUST)
 for s in [-1.,1.]: t.rod([Vector3(s*(x1-.3),floors*tall,z0-.08),Vector3(s*(x1-.3),.2,z0-.08)],.055,6)
 deck(b,-x1,x1,z0,z1,floors*tall+.31,.72,GREY)
 furnish(b,-x1+.35,x1-.35,z0+.35,z1-.35,floors*tall+.31,["pipe","mast","dish","pipe"] if open else ["stairs","tank","tank","washing","mast","dish","cooler","pipe","mast"])
 return b

# A workshop or warehouse under a low roof of iron sheets. flat leaves a walkway along the ridge.
static func hall(w:float,d:float,tall:float,look:String,doors=2,flat=false) -> Part:
 var b=Part.new("hall %s %s %s %s"%[w,d,tall,look])
 var t=b.t
 var ridge=1 if d>w else 0
 var x1=w*.5-.45
 var z1=d*.5-.45
 var n=count(x1*2.,2.9)
 var m=count(z1*2.,2.9)
 var across=x1*2. if ridge==1 else z1*2.
 var rise=across*(.10 if flat else .17)
 var eaves=tall-rise-.15 if flat else tall
 var split=1.5
 shell(b,-x1,x1,-z1,z1,0.,[[row(n,".")],[row(n,"h")],[row(m,"h.")],[row(m,".h")]],eaves)
 plinth(b,-x1,x1,-z1,z1,.55)
 # Gable ends, in the same sheets.
 t.own()
 for s in [-1.,1.]:
  var at=z1 if ridge==1 else x1
  var half=across*.5
  var ends=[Vector3(-half,eaves,s*at),Vector3(half,eaves,s*at),Vector3(0.,eaves+rise,s*at)] if ridge==1 else [Vector3(s*at,eaves,-half),Vector3(s*at,eaves,half),Vector3(s*at,eaves+rise,0.)]
  t.face(ends,Vector3(0.,0.,s) if ridge==1 else Vector3(s,0.,0.))
 var roof:String=b.pick(["8c9290","9a5f46","7f8b86","a39a86"])
 t.clad(roof,Trim.IRON)
 b.top=t.gable(x1*2.,z1*2.,eaves,rise,.42,ridge,.07)
 # Ridge cap and turning vents, or a boarded walkway.
 var along=(z1 if ridge==1 else x1)+.42
 var line=func(k:float,h:float,side=0.): return Vector3(side,h,k*along) if ridge==1 else Vector3(k*along,h,side)
 if flat:
  t.clad("7f7a6e",Trim.PLANKS,ridge==0).slab(line.call(-.94,eaves+rise-.05,-.85),line.call(.94,tall+.02,.85))
  b.top=tall+.02
  b.solid(line.call(-.94,eaves+rise-.05,-.85),line.call(.94,tall+.02,.85))
 else:
  t.clad(roof,Trim.RUST).beam(line.call(-1.,b.top),line.call(1.,b.top),.34,.07)
  for k in [-.5,0.,.5]:
   var p:Vector3=line.call(k,b.top)
   t.tint("b9bdb8").tube(p+Vector3.UP*.14,.15,.15,.28,Vector3.ZERO,10).ball(p+Vector3.UP*.42,Vector3(.27,.24,.27),Vector3.ZERO,12)
 b.solid(Vector3(-x1-.3,eaves-.05,-z1-.3),Vector3(x1+.3,eaves+rise*.5,z1+.3))
 if ridge==1: b.solid(Vector3(-x1*.5,eaves,-z1),Vector3(x1*.5,eaves+rise,z1))
 else: b.solid(Vector3(-x1,eaves,-z1*.5),Vector3(x1,eaves+rise,z1*.5))
 # Gutters, frames of the hall showing on the long sides, doors.
 t.clad("8d8a80",Trim.RUST)
 var low=eaves-.42*rise/(across*.5)
 for s in [-1.,1.]: t.beam(line.call(-1.,low,s*(across*.5+.46)),line.call(1.,low,s*(across*.5+.46)),.14,.11)
 for s in [-1.,1.]:
  for k in range(1,m if ridge==1 else n):
   var q:Vector3=Vector3(s*x1,0.,-z1+k*z1*2./m) if ridge==1 else Vector3(-x1+k*x1*2./n,0.,s*z1)
   if ridge==0 and s>0.: continue
   var o=Vector3(s*.07,0.,0.) if ridge==1 else Vector3(0.,0.,s*.07)
   t.slab(q+o-Vector3(.07,0.,.07),q+o+Vector3(.07,eaves-.1,.07))
 var door:String=b.pick(["5b7f8c","8a8d86","9a5a3c","56684f"])
 var high=minf(eaves-.85,3.5)
 for k in doors:
  var x=lerpf(-x1,x1,(k+.5)/doors)
  roller(b,Vector3(x,0.,z1),Vector3.BACK,Vector3.RIGHT,minf(3.6,x1*2./doors-1.3),high,door)
  t.tint("ffdca8",true).slab(Vector3(x-.16,high+.55,z1+.02),Vector3(x+.16,high+.66,z1+.16))
 # A lean-to at the back of the smaller ones.
 if d<14. and not flat:
  t.clad(roof,Trim.IRON).plate([Vector3(-x1*.5,2.9,-z1),Vector3(x1*.3,2.9,-z1),Vector3(x1*.3,2.45,-z1-1.1),Vector3(-x1*.5,2.45,-z1-1.1)],.05,Vector3(0.,.93,-.37))
  t.clad(TIMBER[0],Trim.PLANKS)
  for x in [-x1*.48,x1*.28]: t.slab(Vector3(x-.07,-1.,-z1-1.05),Vector3(x+.07,2.45,-z1-.91))
 return b

# Offices of the city. style 0 has bands of windows, 1 pilasters and a heavy cornice, 2 tall glass.
static func office(w:float,d:float,floors:int,tall:float,style:int,look:String,open=false) -> Part:
 var b=Part.new("office %s %s %d %d %s"%[w,d,floors,style,look])
 var t=b.t
 if open: b.placed.append_array(CLEAR)
 var x1=w*.5-(.35 if style==1 else .55)
 var z1=d*.5-(.35 if style==1 else .55)
 var n=count(x1*2.,[2.3,2.2,2.6][style])
 var m=count(z1*2.,[2.3,2.2,2.6][style])
 var fill=["b","w","g"][style]
 var sides=[[row(n,"s","d")],[row(n,"s","d")],[row(m,"s")],[row(m,"s")]]
 for i in range(1,floors):
  for k in 4: sides[k].append(row(n if k<2 else m,("f" if style==1 and i%2 else fill)+("" if style!=1 else "w")))
 shell(b,-x1,x1,-z1,z1,0.,sides,tall)
 plinth(b,-x1,x1,-z1,z1,.30,"8f8a7e",Trim.STONE)
 var high=floors*tall
 match style:
  0:
   # Fins between the windows and a shelf of concrete at each floor.
   t.clad(CREAM,Trim.CONCRETE)
   for h in range(1,floors+1): belt(b,-x1,x1,-z1,z1,h*tall-.12,.24,.16)
   for s in [-1.,1.]:
    for k in n+1: t.slab(Vector3(-x1+k*x1*2./n-.07,tall,s*z1),Vector3(-x1+k*x1*2./n+.07,high,s*(z1+.34)))
    for k in m+1: t.slab(Vector3(s*x1,tall,-z1+k*z1*2./m-.07),Vector3(s*(x1+.34),high,-z1+k*z1*2./m+.07))
  1:
   t.clad(CREAM,Trim.PLASTER)
   for s in [-1.,1.]:
    for k in range(0,n+1,2): t.slab(Vector3(maxf(-x1+k*x1*2./n-.24,-x1-.1),tall,s*z1),Vector3(minf(-x1+k*x1*2./n+.24,x1+.1),high-.5,s*(z1+.12)))
    for k in range(0,m+1,2): t.slab(Vector3(s*x1,tall,maxf(-z1+k*z1*2./m-.24,-z1-.1)),Vector3(s*(x1+.12),high-.5,minf(-z1+k*z1*2./m+.24,z1+.1)))
   belt(b,-x1,x1,-z1,z1,tall-.18,.34,.16)
   belt(b,-x1,x1,-z1,z1,high-.5,.22,.14)
   belt(b,-x1,x1,-z1,z1,high-.28,.20,.30)
   belt(b,-x1,x1,-z1,z1,high-.08,.24,.42)
   lintels(b,.09)
   for o in b.openings.duplicate():
    if o.kind=="f" and o.column%4==1: balcony(b,Vector3(o.c.x,o.row*tall+.1,o.c.z),o.out,o.right,o.cell*.95,.32,"iron",IRONWORK)
  2:
   # Blades against the sun, and a solid corner that holds the stairs.
   t.tint("d9dcd6")
   for h in range(1,floors):
    belt(b,-x1,x1,-z1,z1,h*tall-.05,.10,.50)
    belt(b,-x1,x1,-z1,z1,h*tall+tall*.72,.06,.34)
   t.clad(GREY,Trim.CONCRETE)
   belt(b,-x1,x1,-z1,z1,high-.12,.30,.55)
   t.own().slab(Vector3(-x1-.25,-DEEP,-z1-.25),Vector3(-x1+3.0,high+.3,-z1+3.2))
   b.solid(Vector3(-x1-.25,-DEEP,-z1-.25),Vector3(-x1+3.0,high+.3,-z1+3.2))
 # Glass front with a canopy on the street side.
 t.clad(GREY,Trim.CONCRETE).slab(Vector3(-x1*.62,tall-.42,z1),Vector3(x1*.62,tall-.26,z1+1.15))
 b.solid(Vector3(-x1*.62,tall-.42,z1),Vector3(x1*.62,tall-.26,z1+1.15))
 t.tint(b.pick(CANVAS)).slab(Vector3(-x1*.62,tall-.46,z1+1.15),Vector3(x1*.62,tall-.18,z1+1.20))
 t.tint(STEEL)
 for s in [-.56,.56]: t.beam(Vector3(x1*s,tall-.3,z1+1.05),Vector3(x1*s,tall+.5,z1),.04)
 deck(b,-x1,x1,-z1,z1,high+.31,.72 if style==1 else .50,CREAM if style<2 else GREY)
 furnish(b,-x1+.35,x1-.35,-z1+.35,z1-.35,high+.31,["pipe","mast","pipe","dish"] if open else ["stairs","plant","cooler","cooler","pipe","pipe","window","mast"])
 return b
