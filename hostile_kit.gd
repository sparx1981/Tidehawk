extends RefCounted

# Hostile models are welded into one vertex-coloured mesh per moving part.
# A gun truck costs two draws. Every copy shares the mesh and one material.
const RUST="96412d"
const DARK="2c2a28"
const SAND="8f7e5c"
const OLIVE="5a5940"
const STEEL="565a58"
const CONCRETE="85837a"
const TIMBER="6f5438"
const GLASS="18323d"
const LAMP="ff4a22"
const SKIN="b98a63"
const PARTS=["rifleman","skirmisher","rocketeer","gunner","incendiary","comms","medic",
 "technical","technical_gun","truck","tanker","flak","flak_gun","checkpoint","tower","mast","depot",
 "boat","boat_gun","scout","seaplane","hangar","elite","berserker","spotter","tank","tank_gun","sam","sam_gun",
 "bunker","radar","radar_gun","gunship","juggernaut","juggernaut_gun",
 "frigate","deckgun","deckgun_gun","ciws","ciws_gun","jet","warden","camp","missile","crate","pad",
 "wreck_scout","wreck_plane","wreck_cargo","recorder","stash","raft"]
var meshes={}
var paint:ShaderMaterial
var charred:StandardMaterial3D

class Forge:
 var points=PackedVector3Array()
 var normals=PackedVector3Array()
 var colors=PackedColorArray()
 var uvs=PackedVector2Array()
 var indices=PackedInt32Array()
 var ink=Color.WHITE

 func tint(code:String,lit=false) -> Forge:
  ink=Color(code).srgb_to_linear()
  ink.a=0. if lit else 1.
  return self

 # Corners may arrive in either order. The outward hint fixes the winding.
 func face(corners:Array,outward:Vector3):
  var normal:Vector3=(corners[2]-corners[0]).cross(corners[1]-corners[0]).normalized()
  if normal.dot(outward)<0.:
   corners.reverse()
   normal=-normal
  var first=points.size()
  var flat_x=absf(normal.x)>maxf(absf(normal.y),absf(normal.z))
  var flat_y=absf(normal.y)>=absf(normal.z)
  for p:Vector3 in corners:
   points.append(p)
   normals.append(normal)
   colors.append(ink)
   uvs.append(Vector2(p.z,p.y) if flat_x else (Vector2(p.x,p.z) if flat_y else Vector2(p.x,p.y)))
  for i in range(1,corners.size()-1): indices.append_array([first,first+i,first+i+1])

 # A box whose top can narrow, for hulls, turrets, helmets and sandbags.
 func box(p:Vector3,s:Vector3,turn=Vector3.ZERO,top=Vector2.ONE) -> Forge:
  var basis=Basis.from_euler(turn)
  var c=[]
  for y in [-.5,.5]:
   var shrink=top if y>0. else Vector2.ONE
   for corner in [Vector2(-.5,-.5),Vector2(.5,-.5),Vector2(.5,.5),Vector2(-.5,.5)]:
    c.append(p+basis*Vector3(corner.x*s.x*shrink.x,y*s.y,corner.y*s.z*shrink.y))
  for side in [[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]]:
   var middle=Vector3.ZERO
   for i in side: middle+=c[i]*.25
   face([c[side[0]],c[side[1]],c[side[2]],c[side[3]]],middle-p)
  return self

 # A capped cylinder or cone along the turned Y axis.
 func tube(p:Vector3,low:float,high:float,length:float,turn=Vector3.ZERO,sides=10) -> Forge:
  var basis=Basis.from_euler(turn)
  var rings=[[],[]]
  for i in sides:
   var a=TAU*i/sides
   var out=Vector3(cos(a),0.,sin(a))
   rings[0].append(p+basis*(out*low-Vector3.UP*length*.5))
   rings[1].append(p+basis*(out*high+Vector3.UP*length*.5))
  for i in sides:
   var j=(i+1)%sides
   var corners=[rings[0][i],rings[0][j],rings[1][j],rings[1][i]]
   var out:Vector3=basis*Vector3(cos(TAU*(i+.5)/sides),0.,sin(TAU*(i+.5)/sides))
   if low<.001: corners.remove_at(1)
   elif high<.001: corners.remove_at(3)
   face(corners,out)
  if low>.001: face(rings[0],basis*Vector3.DOWN)
  if high>.001: face(rings[1],basis*Vector3.UP)
  return self

 func commit() -> ArrayMesh:
  var arrays=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=points
  arrays[Mesh.ARRAY_NORMAL]=normals
  arrays[Mesh.ARRAY_COLOR]=colors
  arrays[Mesh.ARRAY_TEX_UV]=uvs
  arrays[Mesh.ARRAY_INDEX]=indices
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  return mesh

func _init():
 paint=ShaderMaterial.new()
 paint.shader=preload("res://hostile.gdshader")
 paint.set_shader_parameter("wear",preload("res://wear.png"))
 charred=StandardMaterial3D.new()
 charred.albedo_color=Color("1f1c1a")
 charred.roughness=.96

func mesh(key:String) -> ArrayMesh:
 if not meshes.has(key):
  var f=Forge.new()
  call("make_"+key,f)
  meshes[key]=f.commit()
 return meshes[key]

func piece(parent:Node3D,key:String,p=Vector3.ZERO) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh(key)
 node.material_override=paint
 node.visibility_range_end=420.
 parent.add_child(node)
 node.position=p
 return node

# Infantry. Each role changes the silhouette seen from above, not only the paint.
func trooper(f:Forge,cloth:String,helmet:String,bulk=1.):
 f.tint(DARK).box(Vector3(-.12,.08,-.02),Vector3(.16,.16,.30)).box(Vector3(.12,.08,-.02),Vector3(.16,.16,.30))
 f.tint(cloth).box(Vector3(-.12,.36,0.),Vector3(.17,.46,.21)).box(Vector3(.12,.36,0.),Vector3(.17,.46,.21))
 f.box(Vector3(0.,.83,0.),Vector3(.44*bulk,.54,.30*bulk),Vector3.ZERO,Vector2(1.16,.9))
 f.tint(SKIN).box(Vector3(0.,1.22,-.02),Vector3(.22,.22,.22))
 f.tint(helmet).box(Vector3(0.,1.36,0.),Vector3(.34,.17,.36),Vector3.ZERO,Vector2(.66,.66))

func rifle(f:Forge,length=.72):
 f.tint(DARK).box(Vector3(.13,.92,-.30),Vector3(.065,.09,length))
 f.tint(SKIN).box(Vector3(.17,.90,-.18),Vector3(.11,.11,.30))

func make_rifleman(f:Forge):
 trooper(f,"5b4a3b",RUST)
 rifle(f)

func make_skirmisher(f:Forge):
 trooper(f,"8c7a56","5a4836",.86)
 rifle(f,.44)

func make_rocketeer(f:Forge):
 trooper(f,"4b4a3a",RUST,1.06)
 f.tint(OLIVE).tube(Vector3(.27,1.24,-.08),.085,.085,1.26,Vector3(PI*.5,0.,0.),8)
 f.tint("ff8a2a",true).tube(Vector3(.27,1.24,-.84),.13,.02,.30,Vector3(-PI*.5,0.,0.),8)

func make_gunner(f:Forge):
 trooper(f,"3d3c3a",DARK,1.36)
 f.tint(DARK).box(Vector3(.16,.80,-.44),Vector3(.11,.13,1.06))
 f.tint(RUST).tube(Vector3(.16,.64,-.30),.15,.15,.13,Vector3(0.,0.,PI*.5),8)
 f.tint(STEEL).box(Vector3(0.,.86,-.19),Vector3(.50,.42,.09))

func make_incendiary(f:Forge):
 trooper(f,"6d3a24","c8832f",1.08)
 for x in [-.13,.13]: f.tint("d9792a").tube(Vector3(x,.93,.28),.12,.12,.56,Vector3.ZERO,8)
 f.tint(DARK).box(Vector3(.16,.80,-.38),Vector3(.08,.10,.78))
 f.tint("ffb042",true).box(Vector3(.16,.80,-.80),Vector3(.09,.09,.09))

func make_comms(f:Forge):
 trooper(f,"55604c","d6c391")
 f.tint(OLIVE).box(Vector3(0.,.94,.29),Vector3(.42,.54,.26))
 f.tint(DARK).box(Vector3(.17,1.72,.31),Vector3(.045,1.24,.045))
 f.tint("ffd05a",true).box(Vector3(.17,2.36,.31),Vector3(.13,.13,.13))

func make_medic(f:Forge):
 trooper(f,"8d8e80","e6e4d6")
 f.tint("eceadd").box(Vector3(0.,.92,.27),Vector3(.44,.46,.22))
 f.tint("2f9d84").box(Vector3(0.,1.16,.27),Vector3(.32,.03,.10)).box(Vector3(0.,1.165,.27),Vector3(.10,.03,.20))
 f.box(Vector3(0.,1.452,0.),Vector3(.20,.02,.07)).box(Vector3(0.,1.455,0.),Vector3(.07,.02,.20))

func make_elite(f:Forge):
 trooper(f,"24272a","17191b",1.18)
 f.tint(LAMP,true).box(Vector3(0.,1.25,-.14),Vector3(.21,.06,.04))
 rifle(f,.92)
 f.tint("3a4044").box(Vector3(0.,.90,.22),Vector3(.38,.42,.16))

func make_berserker(f:Forge):
 trooper(f,"7c2b1e","1f1c1a",1.12)
 f.tint(TIMBER).box(Vector3(.33,1.03,-.22),Vector3(.06,.06,.86),Vector3(.75,0.,0.))
 f.tint(STEEL).box(Vector3(.33,1.36,-.52),Vector3(.05,.31,.25),Vector3(.75,0.,0.))

# Land vehicles face negative Z and rest on their wheels at y=0.
func wheels(f:Forge,x:float,rows:Array,r:float,wide=.2):
 f.tint("191817")
 for z in rows:
  for side in [-1.,1.]: f.tube(Vector3(x*side,r,z),r,r,wide,Vector3(0.,0.,PI*.5),10)

func make_jeep(f:Forge):
 wheels(f,.48,[-.68,.68],.25)
 f.tint(SAND).box(Vector3(0.,.44,0.),Vector3(1.,.30,2.15))
 f.box(Vector3(0.,.66,-.70),Vector3(.90,.17,.70),Vector3.ZERO,Vector2(.9,.9))
 f.tint(GLASS).box(Vector3(0.,.88,-.29),Vector3(.86,.32,.06),Vector3(.3,0.,0.))
 f.tint(RUST).box(Vector3(0.,.67,.72),Vector3(.86,.20,.62))
 f.tint(DARK).box(Vector3(-.22,.72,.05),Vector3(.32,.30,.34)).box(Vector3(.22,.72,.05),Vector3(.32,.30,.34))
 f.tint("ffd9a0",true).box(Vector3(-.34,.55,-1.09),Vector3(.15,.12,.04)).box(Vector3(.34,.55,-1.09),Vector3(.15,.12,.04))

func make_technical(f:Forge):
 wheels(f,.55,[-.82,.80],.29)
 f.tint("7d6b4b").box(Vector3(0.,.52,0.),Vector3(1.12,.34,2.60))
 f.box(Vector3(0.,.74,-.98),Vector3(1.02,.14,.60),Vector3.ZERO,Vector2(.92,.9))
 f.tint(RUST).box(Vector3(0.,.98,-.30),Vector3(1.02,.56,.86),Vector3.ZERO,Vector2(.84,.76))
 f.tint(GLASS).box(Vector3(0.,1.02,-.72),Vector3(.86,.31,.06),Vector3(.24,0.,0.))
 f.tint(DARK)
 for side in [-1.,1.]: f.box(Vector3(side*.52,.80,.74),Vector3(.08,.28,1.10))
 f.box(Vector3(0.,.80,1.28),Vector3(1.10,.28,.08)).box(Vector3(0.,.42,-1.34),Vector3(1.16,.26,.10))
 f.tint("ffd9a0",true).box(Vector3(-.40,.62,-1.31),Vector3(.18,.13,.05)).box(Vector3(.40,.62,-1.31),Vector3(.18,.13,.05))

func make_technical_gun(f:Forge):
 f.tint(STEEL).tube(Vector3(0.,.19,0.),.10,.07,.42,Vector3.ZERO,8)
 f.tint(DARK).box(Vector3(0.,.44,-.08),Vector3(.19,.22,.62)).tube(Vector3(0.,.47,-.79),.055,.045,.92,Vector3(PI*.5,0.,0.),8)
 f.tint(RUST).box(Vector3(-.27,.50,-.20),Vector3(.30,.44,.06)).box(Vector3(.27,.50,-.20),Vector3(.30,.44,.06))
 f.tint(LAMP,true).box(Vector3(0.,.60,.12),Vector3(.10,.07,.10))

func lorry(f:Forge):
 wheels(f,.62,[-1.32,.42,1.12],.33,.24)
 f.tint(DARK).box(Vector3(0.,.52,.08),Vector3(.86,.18,3.56))
 f.tint(OLIVE).box(Vector3(0.,1.02,-1.22),Vector3(1.28,1.02,1.02),Vector3.ZERO,Vector2(.94,.82))
 f.tint(GLASS).box(Vector3(0.,1.20,-1.71),Vector3(1.04,.38,.06),Vector3(.12,0.,0.))
 f.tint("ffd9a0",true).box(Vector3(-.45,.67,-1.75),Vector3(.18,.14,.05)).box(Vector3(.45,.67,-1.75),Vector3(.18,.14,.05))

func make_truck(f:Forge):
 lorry(f)
 f.tint(TIMBER).box(Vector3(0.,.74,.66),Vector3(1.32,.22,2.36))
 f.tint(RUST).box(Vector3(0.,1.28,.66),Vector3(1.28,.92,2.30),Vector3.ZERO,Vector2(.80,.97))
 f.tint("c9b277")
 for z in [-.16,.66,1.48]: f.box(Vector3(0.,1.30,z),Vector3(1.34,.96,.07),Vector3.ZERO,Vector2(.80,1.))

func make_tanker(f:Forge):
 lorry(f)
 f.tint("a3452c").tube(Vector3(0.,1.20,.68),.58,.58,2.24,Vector3(PI*.5,0.,0.),14)
 f.tint("e0a93e")
 for z in [-.20,.68,1.56]: f.tube(Vector3(0.,1.20,z),.60,.60,.10,Vector3(PI*.5,0.,0.),14)
 f.tint(DARK).box(Vector3(0.,1.80,.68),Vector3(.34,.12,1.56))

func make_tank(f:Forge):
 for side in [-1.,1.]:
  f.tint("1e1d1b").box(Vector3(side*.78,.36,0.),Vector3(.42,.58,3.12),Vector3.ZERO,Vector2(1.,1.10))
  f.tint(STEEL)
  for z in 5: f.tube(Vector3(side*.99,.27,-1.08+z*.54),.21,.21,.05,Vector3(0.,0.,PI*.5),8)
  f.tint(OLIVE).box(Vector3(side*.80,.71,.04),Vector3(.50,.08,3.20))
 f.tint(OLIVE).box(Vector3(0.,.60,0.),Vector3(1.20,.46,3.06)).box(Vector3(0.,.72,-1.38),Vector3(1.20,.08,.66),Vector3(.32,0.,0.))
 f.tint(DARK).box(Vector3(0.,.86,1.02),Vector3(1.02,.10,.80))
 f.tint(RUST).box(Vector3(-.80,.77,1.20),Vector3(.36,.14,.62)).box(Vector3(.80,.77,1.20),Vector3(.36,.14,.62))

func make_tank_gun(f:Forge):
 f.tint(OLIVE).box(Vector3(0.,.23,.08),Vector3(1.36,.48,1.62),Vector3.ZERO,Vector2(.72,.70))
 f.tint(RUST).box(Vector3(0.,.475,.18),Vector3(.86,.02,.36))
 f.tint(DARK).tube(Vector3(0.,.26,-1.52),.09,.075,1.94,Vector3(-PI*.5,0.,0.),10)
 f.tint(STEEL).tube(Vector3(0.,.26,-2.46),.13,.13,.26,Vector3(PI*.5,0.,0.),10)
 f.tint(DARK).tube(Vector3(.26,.54,.24),.21,.19,.13,Vector3.ZERO,10)
 f.tint(LAMP,true).box(Vector3(-.36,.50,-.30),Vector3(.13,.08,.13))

# Structures share a dark, sandbagged base so targets read clearly on grass.
func sandbags(f:Forge,radius:float,count:int,gap=0):
 for i in count:
  if i<gap: continue
  var a=TAU*i/count
  f.tint(SAND if i%2 else "7f7152").box(Vector3(sin(a)*radius,.19,cos(a)*radius),Vector3(TAU*radius/count*1.08,.38,.36),Vector3(0.,a,0.),Vector2(.94,.62))

func make_flak(f:Forge):
 f.tint(DARK).tube(Vector3(0.,.08,0.),1.15,1.08,.30,Vector3.ZERO,14)
 sandbags(f,1.34,12,2)
 f.tint(STEEL).tube(Vector3(0.,.44,0.),.42,.30,.48,Vector3.ZERO,10)

func make_flak_gun(f:Forge):
 f.tint(RUST).box(Vector3(0.,.18,.10),Vector3(.94,.56,.92),Vector3.ZERO,Vector2(.78,.74))
 f.tint(DARK)
 for x in [-.22,.22]:
  f.tube(Vector3(x,.34,-1.02),.075,.06,1.62,Vector3(-PI*.5,0.,0.),8)
  f.tube(Vector3(x,.34,-1.80),.10,.10,.18,Vector3(PI*.5,0.,0.),8)
 f.tint(LAMP,true).box(Vector3(0.,.55,.10),Vector3(.24,.15,.24))

func make_sam(f:Forge):
 f.tint(CONCRETE).box(Vector3(0.,.10,0.),Vector3(2.9,.34,2.9))
 f.tint("c69a3d")
 for side in [-1.,1.]: f.box(Vector3(side*1.34,.28,0.),Vector3(.12,.03,2.7))
 f.tint(DARK).box(Vector3(-1.02,.62,1.00),Vector3(.62,.72,.62))
 f.tint(LAMP,true).box(Vector3(-1.02,1.03,1.00),Vector3(.16,.11,.16))
 f.tint(STEEL).tube(Vector3(0.,.50,0.),.46,.34,.52,Vector3.ZERO,10)

func make_sam_gun(f:Forge):
 f.tint(OLIVE).box(Vector3(0.,.18,.10),Vector3(.60,.34,.86))
 for x in [-.50,.50]:
  for y in [.24,.64]:
   f.tint(OLIVE).box(Vector3(x,y,-.10),Vector3(.38,.36,1.74),Vector3(.30,0.,0.))
   f.tint("efe6d3").tube(Vector3(x,y+.27,-.98),.12,.03,.30,Vector3(-PI*.5+.30,0.,0.),8)
 f.tint(RUST).box(Vector3(0.,.62,.36),Vector3(.44,.44,.12),Vector3(-.2,0.,0.))

func make_checkpoint(f:Forge):
 f.tint(TIMBER).box(Vector3(-1.30,.80,.0),Vector3(1.16,1.60,1.24))
 f.tint(RUST).box(Vector3(-1.30,1.68,0.),Vector3(1.50,.16,1.60),Vector3(.07,0.,0.))
 f.tint(GLASS).box(Vector3(-1.30,1.04,-.63),Vector3(.76,.44,.05)).box(Vector3(-.71,1.04,0.),Vector3(.05,.44,.76))
 f.tint(DARK).box(Vector3(-.40,.46,-.9),Vector3(.20,.92,.20))
 for i in 5: f.tint("e8dfca" if i%2 else "b5362a").box(Vector3(.02+i*.44,.92,-.9),Vector3(.45,.13,.12))
 for i in 3:
  f.tint(SAND if i%2 else "7f7152").box(Vector3(.05+i*.72,.19,.42),Vector3(.76,.38,.42),Vector3.ZERO,Vector2(.94,.62))
 f.tint(SAND).box(Vector3(.40,.54,.42),Vector3(.76,.32,.38),Vector3.ZERO,Vector2(.94,.62)).box(Vector3(1.12,.54,.42),Vector3(.76,.32,.38),Vector3.ZERO,Vector2(.94,.62))
 f.tint(LAMP,true).box(Vector3(-1.30,1.83,-.46),Vector3(.17,.15,.17))

func make_tower(f:Forge):
 f.tint(TIMBER)
 for x in [-1.,1.]:
  for z in [-1.,1.]:
   f.box(Vector3(x*.86,1.90,z*.86),Vector3(.17,4.02,.17),Vector3(z*-.07,0.,x*.07))
  f.box(Vector3(x*.90,1.40,0.),Vector3(.10,.10,2.10),Vector3(.72,0.,0.)).box(Vector3(0.,1.40,x*.90),Vector3(2.10,.10,.10),Vector3(0.,0.,.72))
 f.tint("84663f").box(Vector3(0.,3.74,0.),Vector3(2.20,.15,2.20))
 for side in [-1.,1.]:
  f.tint("7a5c38").box(Vector3(side*1.05,4.07,0.),Vector3(.09,.56,2.20)).box(Vector3(0.,4.07,side*1.05),Vector3(2.20,.56,.09))
  f.tint(TIMBER)
  for z in [-1.,1.]: f.box(Vector3(side*.96,4.62,z*.96),Vector3(.11,1.20,.11))
 f.tint(RUST).box(Vector3(0.,5.36,0.),Vector3(2.66,.42,2.66),Vector3.ZERO,Vector2(.24,.24))
 f.tint(LAMP,true).box(Vector3(0.,5.66,0.),Vector3(.18,.20,.18))
 f.tint("463b33").box(Vector3(0.,4.24,.10),Vector3(.42,.74,.32))
 f.tint(RUST).box(Vector3(0.,4.72,.10),Vector3(.32,.20,.34))
 f.tint(DARK).box(Vector3(.12,4.44,-.55),Vector3(.07,.09,1.20))

func make_mast(f:Forge):
 f.tint(CONCRETE).box(Vector3(0.,.14,0.),Vector3(2.30,.40,2.30))
 f.tint(OLIVE).box(Vector3(.62,.78,.62),Vector3(.86,.90,.86))
 for x in [-1.,1.]:
  for z in [-1.,1.]: f.tint(RUST).box(Vector3(x*.36,3.60,z*.36),Vector3(.10,6.70,.10),Vector3(z*-.045,0.,x*.045))
 for y in 6:
  f.tint("d8cfba" if y%2 else RUST)
  var wide=.98-y*.10
  f.box(Vector3(0.,.95+y*1.04,0.),Vector3(wide,.07,wide))
 f.tint("d8d2c0").tube(Vector3(0.,5.30,-.50),.66,.20,.30,Vector3(PI*.5-.25,0.,0.),14).tube(Vector3(.50,4.20,0.),.44,.14,.24,Vector3(0.,0.,PI*.5),12)
 f.tint(DARK).box(Vector3(0.,7.40,0.),Vector3(.06,1.10,.06))
 f.tint(LAMP,true).box(Vector3(0.,7.98,0.),Vector3(.24,.24,.24))

func make_depot(f:Forge):
 f.tint(CONCRETE).box(Vector3(0.,.08,0.),Vector3(4.3,.30,3.0))
 for x in [-1.10,1.10]:
  f.tint("a3452c").tube(Vector3(x,1.04,0.),.84,.84,1.66,Vector3.ZERO,16)
  f.tint("c0573a").tube(Vector3(x,1.98,0.),.84,.30,.22,Vector3.ZERO,16)
  f.tint("e6b244").tube(Vector3(x,1.20,0.),.86,.86,.16,Vector3.ZERO,16)
 f.tint(STEEL).box(Vector3(0.,.86,0.),Vector3(.70,.12,.12)).box(Vector3(0.,.52,1.16),Vector3(2.60,.12,.12))
 f.tint(DARK).box(Vector3(0.,.58,1.24),Vector3(.46,.76,.34))
 f.tint(LAMP,true).box(Vector3(0.,1.02,1.24),Vector3(.18,.13,.18))

func make_missile(f:Forge):
 f.tint("d8d0bd").tube(Vector3.ZERO,.085,.085,.86,Vector3(PI*.5,0.,0.),8)
 f.tint(RUST).tube(Vector3(0.,0.,-.55),.085,.01,.26,Vector3(-PI*.5,0.,0.),8)
 f.tint(DARK).box(Vector3(0.,0.,.36),Vector3(.42,.03,.20)).box(Vector3(0.,0.,.36),Vector3(.03,.42,.20))
 f.tint("ffb347",true).tube(Vector3(0.,0.,.47),.08,.05,.12,Vector3(PI*.5,0.,0.),8)

func make_crate(f:Forge):
 f.tint("3f6b4b").box(Vector3(0.,.44,0.),Vector3(1.16,.78,.92))
 f.tint("d9d2bb").box(Vector3(0.,.44,0.),Vector3(1.20,.16,.96))
 f.tint("7dffa6",true).box(Vector3(0.,.86,0.),Vector3(.46,.08,.40))

# Forward pad for a liberated farm or marsh site. The survey beacon stays lit
# in the middle as the approach light.
func make_pad(f:Forge):
 f.tint("4d5250").tube(Vector3(0.,-.42,0.),3.05,2.94,1.1,Vector3.ZERO,28)
 f.tint("e7dfbf")
 for i in 28:
  if i%2: continue
  var a=TAU*(i+.5)/28.
  f.box(Vector3(cos(a)*2.55,.14,sin(a)*2.55),Vector3(.13,.03,.50),Vector3(0.,-a,0.))
 for side in [-1.,1.]: f.box(Vector3(side*1.40,.14,0.),Vector3(.18,.03,1.50))
 for i in 6:
  var a=TAU*i/6.
  f.tint("4ff0c0",true).box(Vector3(cos(a)*2.78,.20,sin(a)*2.78),Vector3(.16,.12,.16))

# A convex deck outline lofted from the waterline. Bow toward negative Z.
func hull(f:Forge,half:float,stern:float,bow:float,low:float,high:float,flare=.78):
 var length=stern-bow
 var outline=[Vector2(-half,stern),Vector2(half,stern),Vector2(half,bow+length*.34),Vector2(half*.68,bow+length*.13),
  Vector2(0.,bow),Vector2(-half*.68,bow+length*.13),Vector2(-half,bow+length*.34)]
 var middle=(stern+bow)*.5
 var deck=[]
 for i in outline.size():
  var a:Vector2=outline[i]
  var b:Vector2=outline[(i+1)%outline.size()]
  deck.append(Vector3(a.x,high,a.y))
  var out=(b-a).orthogonal()
  if out.dot((a+b)*.5-Vector2(0.,middle))<0.: out=-out
  f.face([Vector3(a.x*flare,low,middle+(a.y-middle)*.94),Vector3(b.x*flare,low,middle+(b.y-middle)*.94),Vector3(b.x,high,b.y),Vector3(a.x,high,a.y)],Vector3(out.x,0.,out.y))
 f.face(deck,Vector3.UP)

func make_boat(f:Forge):
 f.tint("47525a")
 hull(f,1.05,2.7,-3.1,-.5,.55)
 f.tint(RUST)
 for side in [-1.,1.]: f.box(Vector3(side*1.03,.42,1.05),Vector3(.10,.16,3.1))
 f.tint(DARK).box(Vector3(0.,.57,.5),Vector3(1.66,.05,3.9))
 f.tint("6b7478").box(Vector3(0.,1.02,.55),Vector3(1.24,.92,1.45),Vector3.ZERO,Vector2(.84,.78))
 f.tint(GLASS).box(Vector3(0.,1.18,-.16),Vector3(1.02,.32,.06),Vector3(.22,0.,0.))
 f.tint(RUST).box(Vector3(0.,1.52,.60),Vector3(1.20,.09,1.30))
 f.tint(STEEL).box(Vector3(0.,2.04,.86),Vector3(.07,1.02,.07)).box(Vector3(0.,2.20,.86),Vector3(.86,.07,.07))
 f.tint(LAMP,true).box(Vector3(0.,2.58,.86),Vector3(.15,.15,.15))
 f.tint(DARK).box(Vector3(-.34,.78,2.36),Vector3(.36,.52,.42)).box(Vector3(.34,.78,2.36),Vector3(.36,.52,.42))

func make_boat_gun(f:Forge):
 make_technical_gun(f)

# Aircraft are centred on the rotor or wing. hostiles.gd adds the spinning disks.
func make_scout(f:Forge):
 f.tint("3a4145").box(Vector3(0.,-.10,-.35),Vector3(1.06,1.02,1.62),Vector3.ZERO,Vector2(.62,.66))
 f.tint(GLASS).box(Vector3(0.,-.06,-1.06),Vector3(.88,.66,.62),Vector3(.12,0.,0.),Vector2(.56,.44))
 f.tint(RUST).box(Vector3(0.,.30,.30),Vector3(.62,.30,1.10),Vector3.ZERO,Vector2(.7,.7))
 f.tint("3a4145").tube(Vector3(0.,.10,1.75),.20,.09,2.5,Vector3(PI*.5,0.,0.),8)
 f.tint(RUST).box(Vector3(0.,.44,2.84),Vector3(.07,.92,.42),Vector3(-.3,0.,0.)).box(Vector3(0.,.12,2.46),Vector3(1.10,.05,.30))
 f.tint(STEEL).tube(Vector3(0.,.56,0.),.07,.07,.42,Vector3.ZERO,8)
 f.tint(DARK)
 for side in [-1.,1.]:
  f.box(Vector3(side*.62,-.92,-.20),Vector3(.07,.07,2.3))
  for z in [-.72,.40]: f.box(Vector3(side*.50,-.72,z),Vector3(.05,.44,.05),Vector3(0.,0.,side*.45))
 f.box(Vector3(.48,-.44,-1.05),Vector3(.12,.12,1.10))
 f.tint(LAMP,true).box(Vector3(0.,-.64,.10),Vector3(.13,.09,.13)).box(Vector3(0.,.94,3.02),Vector3(.09,.11,.09))

func make_seaplane(f:Forge):
 f.tint("6d5a3f").box(Vector3(0.,0.,-.30),Vector3(.86,.94,3.4),Vector3.ZERO,Vector2(.74,.92))
 f.box(Vector3(0.,.10,2.30),Vector3(.56,.60,2.2),Vector3.ZERO,Vector2(.6,.86))
 f.tint(DARK).tube(Vector3(0.,.0,-2.16),.50,.40,.46,Vector3(-PI*.5,0.,0.),12)
 f.tint(GLASS).box(Vector3(0.,.58,-.72),Vector3(.60,.36,1.10),Vector3.ZERO,Vector2(.66,.6))
 f.tint(RUST).box(Vector3(0.,.52,-.42),Vector3(8.4,.11,1.34),Vector3.ZERO,Vector2(.96,.8))
 f.tint("d8cfba")
 for side in [-1.,1.]: f.box(Vector3(side*3.2,.585,-.42),Vector3(.62,.02,1.10))
 f.tint(RUST).box(Vector3(0.,.34,3.12),Vector3(2.7,.08,.76)).box(Vector3(0.,.82,3.18),Vector3(.09,1.04,.82),Vector3(-.2,0.,0.))
 for side in [-1.,1.]:
  f.tint("8a8f8a").box(Vector3(side*1.04,-1.02,-.30),Vector3(.46,.40,3.5),Vector3.ZERO,Vector2(.8,.84))
  f.tint(DARK).box(Vector3(side*.82,-.52,-.95),Vector3(.07,.92,.07),Vector3(0.,0.,side*.32)).box(Vector3(side*.82,-.52,.50),Vector3(.07,.92,.07),Vector3(0.,0.,side*.32))
  f.box(Vector3(side*1.72,.44,-1.20),Vector3(.10,.10,.90))
 f.tint(LAMP,true).box(Vector3(-4.2,.52,-.42),Vector3(.10,.12,.20)).box(Vector3(4.2,.52,-.42),Vector3(.10,.12,.20))

func make_hangar(f:Forge):
 f.tint(CONCRETE).box(Vector3(0.,.06,0.),Vector3(5.2,.30,5.4))
 f.tint(RUST).tube(Vector3(0.,.30,.20),2.25,2.25,4.5,Vector3(PI*.5,0.,0.),18)
 f.tint("6f3022")
 for z in [-1.9,-.9,.2,1.3,2.35]: f.tube(Vector3(0.,.30,z),2.31,2.31,.10,Vector3(PI*.5,0.,0.),18)
 f.tint("1c1a19").box(Vector3(0.,1.02,-2.08),Vector3(3.1,1.70,.10),Vector3.ZERO,Vector2(.80,1.))
 f.tint("6d5a3f").box(Vector3(0.,.86,-2.42),Vector3(.62,.62,1.0))
 f.tint("d8cfba").box(Vector3(0.,2.57,.20),Vector3(.50,.03,1.70)).box(Vector3(0.,2.57,-.40),Vector3(1.50,.03,.40))
 f.tint(DARK).box(Vector3(2.05,.62,-2.3),Vector3(.54,.80,.54)).box(Vector3(-2.05,.50,-2.3),Vector3(.60,.60,.60))
 f.tint(LAMP,true).box(Vector3(0.,2.18,-2.12),Vector3(.30,.20,.16))

# Concrete gun house. The slit faces negative Z, so its back is blind.
func make_bunker(f:Forge):
 f.tint(CONCRETE).box(Vector3(0.,.52,.10),Vector3(3.5,1.36,3.1),Vector3.ZERO,Vector2(.86,.84))
 f.tint("767469").box(Vector3(0.,1.32,.06),Vector3(3.5,.30,3.2),Vector3.ZERO,Vector2(.94,.94))
 f.tint("121414").box(Vector3(0.,.86,-1.36),Vector3(2.2,.34,.22))
 f.tint(DARK).tube(Vector3(-.32,.88,-1.74),.075,.06,.86,Vector3(-PI*.5,0.,0.),8).tube(Vector3(.32,.88,-1.74),.075,.06,.86,Vector3(-PI*.5,0.,0.),8)
 f.tint(RUST).box(Vector3(0.,1.49,.30),Vector3(1.05,.06,1.05)).box(Vector3(0.,.55,1.52),Vector3(.86,1.10,.10))
 f.tint(LAMP,true).box(Vector3(0.,1.55,-.62),Vector3(.34,.10,.16))
 for side in [-1.,1.]:
  for i in 3: f.tint(SAND if i%2 else "7f7152").box(Vector3(side*(1.30+i*.36),.16+.02*i,-1.62+i*.42),Vector3(.72,.36,.42),Vector3(0.,side*-.62,0.),Vector2(.94,.62))

func make_radar(f:Forge):
 f.tint(CONCRETE).box(Vector3(0.,.10,0.),Vector3(2.7,.36,2.7))
 f.tint(OLIVE).box(Vector3(0.,.72,.34),Vector3(1.50,.92,1.30))
 f.tint(RUST).box(Vector3(0.,1.21,.34),Vector3(1.58,.08,1.38))
 f.tint(DARK).box(Vector3(0.,.72,1.01),Vector3(1.0,.50,.06))
 f.tint(LAMP,true).box(Vector3(-.95,.52,-.95),Vector3(.18,.24,.18)).box(Vector3(.95,.52,-.95),Vector3(.18,.24,.18))

func make_radar_gun(f:Forge):
 f.tint(STEEL).tube(Vector3(0.,.34,0.),.16,.11,.80,Vector3.ZERO,10)
 f.tint("d8cfba")
 for i in 5:
  var a=(i-2)*.24
  f.box(Vector3(sin(a)*2.3,1.18,1.55-cos(a)*2.05),Vector3(.60,1.20,.09),Vector3(-.16,-a,0.))
 f.tint(RUST).box(Vector3(0.,1.18,-.36),Vector3(2.5,.09,.10)).box(Vector3(0.,.86,-.98),Vector3(.09,.09,1.0),Vector3(.30,0.,0.))
 f.tint(LAMP,true).box(Vector3(0.,1.02,-1.44),Vector3(.20,.20,.20))

func make_spotter(f:Forge):
 trooper(f,"5c6138","4a4f2e",1.05)
 f.tint(STEEL)
 for a in [0.,2.1,4.2]: f.tube(Vector3(sin(a)*.18,.44,-.62+cos(a)*.18),.03,.02,.92,Vector3(cos(a)*-.38,0.,sin(a)*.38),6)
 f.tint(DARK).box(Vector3(0.,.98,-.62),Vector3(.24,.20,.44))
 f.tint("6fd6ff",true).box(Vector3(0.,.98,-.86),Vector3(.16,.13,.04))
 f.tint(OLIVE).box(Vector3(0.,.92,.26),Vector3(.44,.52,.24))

func make_gunship(f:Forge):
 f.tint("33383a").box(Vector3(0.,-.06,-.30),Vector3(1.12,1.06,3.0),Vector3.ZERO,Vector2(.70,.88))
 f.box(Vector3(0.,-.30,-2.05),Vector3(.78,.60,.90),Vector3.ZERO,Vector2(.72,.66))
 f.tint(GLASS).box(Vector3(0.,.38,-1.42),Vector3(.62,.46,.96),Vector3(.18,0.,0.),Vector2(.68,.60)).box(Vector3(0.,.62,-.60),Vector3(.64,.46,.90),Vector3(.10,0.,0.),Vector2(.68,.64))
 f.tint(RUST).box(Vector3(0.,.62,.52),Vector3(1.34,.50,1.40),Vector3.ZERO,Vector2(.76,.84))
 f.tint("33383a").tube(Vector3(0.,.14,2.62),.30,.13,3.2,Vector3(PI*.5,0.,0.),8)
 f.tint(RUST).box(Vector3(0.,.62,4.06),Vector3(.10,1.26,.60),Vector3(-.34,0.,0.)).box(Vector3(0.,.10,3.72),Vector3(1.70,.06,.42))
 f.tint(STEEL).tube(Vector3(0.,1.0,-.10),.11,.09,.46,Vector3.ZERO,8)
 f.tint("33383a").box(Vector3(0.,-.10,-.10),Vector3(3.5,.12,.72),Vector3.ZERO,Vector2(.98,.74))
 for side in [-1.,1.]:
  f.tint(DARK).tube(Vector3(side*1.06,-.36,-.20),.22,.22,1.22,Vector3(PI*.5,0.,0.),10)
  f.tint(RUST).tube(Vector3(side*1.66,-.30,-.20),.14,.12,1.40,Vector3(-PI*.5,0.,0.),8)
  f.tint(DARK).box(Vector3(side*.58,-.84,-.90),Vector3(.10,.52,.10)).tube(Vector3(side*.62,-1.08,-.90),.20,.20,.14,Vector3(0.,0.,PI*.5),8)
 f.tint(STEEL).tube(Vector3(0.,-.74,-2.06),.07,.055,1.10,Vector3(-PI*.5,0.,0.),8)
 f.tint(LAMP,true).box(Vector3(-1.78,-.08,-.10),Vector3(.10,.13,.26)).box(Vector3(1.78,-.08,-.10),Vector3(.10,.13,.26)).box(Vector3(0.,1.24,4.24),Vector3(.10,.12,.10))

func make_juggernaut(f:Forge):
 make_tank(f)
 for side in [-1.,1.]:
  f.tint(RUST).box(Vector3(side*1.05,.52,.05),Vector3(.10,.50,3.05))
  f.tint(DARK)
  for z in [-1.0,-.32,.36,1.04]: f.box(Vector3(side*1.11,.52,z),Vector3(.05,.42,.46))
  f.tint("ffd9a0",true).box(Vector3(side*.60,.74,-1.66),Vector3(.20,.14,.06))
 f.tint(DARK).box(Vector3(0.,.34,-1.70),Vector3(1.5,.34,.24),Vector3(.3,0.,0.))
 f.tint(LAMP,true).box(Vector3(0.,.93,1.42),Vector3(.80,.06,.10))

func make_juggernaut_gun(f:Forge):
 f.tint("3b3a33").box(Vector3(0.,.28,.10),Vector3(1.62,.62,1.86),Vector3.ZERO,Vector2(.74,.72))
 f.tint(RUST).box(Vector3(0.,.60,.22),Vector3(1.02,.03,.52))
 for x in [-.27,.27]:
  f.tint(DARK).tube(Vector3(x,.30,-1.60),.10,.08,2.0,Vector3(-PI*.5,0.,0.),10)
  f.tint(STEEL).tube(Vector3(x,.30,-2.56),.14,.14,.30,Vector3(PI*.5,0.,0.),10)
 for side in [-1.,1.]:
  f.tint(OLIVE).box(Vector3(side*1.02,.44,.26),Vector3(.40,.42,1.10),Vector3(.24,0.,0.))
  f.tint(LAMP,true).box(Vector3(side*1.02,.54,-.32),Vector3(.26,.20,.05))
 f.tint(LAMP,true).box(Vector3(0.,.66,-.44),Vector3(.44,.10,.13))

# A friendly landing point outside a frontier perimeter.
func make_camp(f:Forge):
 make_pad(f)
 f.tint("3f6b4b").box(Vector3(-2.35,.50,1.55),Vector3(.86,.70,.74),Vector3(0.,.5,0.)).box(Vector3(-2.75,.44,.70),Vector3(.66,.58,.60),Vector3(0.,.2,0.))
 f.tint("d9d2bb").box(Vector3(-2.35,.50,1.55),Vector3(.89,.14,.77),Vector3(0.,.5,0.))
 f.tint("2f6f7a")
 for x in [2.12,2.68]: f.tube(Vector3(x,.52,1.70-(x-2.12)*.7),.25,.25,.78,Vector3.ZERO,10)
 f.tint(STEEL).tube(Vector3(2.55,1.75,-1.35),.05,.04,3.4,Vector3.ZERO,6)
 f.tint("37c6c0").box(Vector3(2.98,3.10,-1.35),Vector3(.86,.52,.04))
 f.tint("eef4ea").box(Vector3(2.98,3.10,-1.35),Vector3(.86,.12,.05))
 f.tint("4ff0c0",true).box(Vector3(2.55,3.54,-1.35),Vector3(.18,.18,.18))

# The deck lies 1.7 m above the waterline. Guns mount on it as separate units.
func make_frigate(f:Forge):
 f.tint("4b555c")
 hull(f,2.5,11.6,-13.2,-1.3,1.7,.70)
 f.tint(RUST)
 for side in [-1.,1.]: f.box(Vector3(side*2.44,1.30,2.6),Vector3(.16,.42,17.6))
 f.tint("5e6663").box(Vector3(0.,1.74,1.2),Vector3(4.3,.08,19.6))
 f.tint("6f7a7e").box(Vector3(0.,2.85,-2.2),Vector3(3.5,2.3,5.4),Vector3.ZERO,Vector2(.86,.86))
 f.box(Vector3(0.,4.55,-2.9),Vector3(2.7,1.3,3.0),Vector3.ZERO,Vector2(.84,.82))
 f.tint(GLASS).box(Vector3(0.,4.66,-4.34),Vector3(2.3,.42,.10),Vector3(.24,0.,0.))
 f.tint(RUST).box(Vector3(0.,5.24,-2.8),Vector3(2.4,.12,2.6))
 f.tint(DARK).box(Vector3(0.,3.05,2.3),Vector3(1.7,2.7,1.9),Vector3.ZERO,Vector2(.78,.80))
 f.tint(RUST).box(Vector3(0.,4.10,2.3),Vector3(1.55,.34,1.72))
 f.tint(STEEL).box(Vector3(0.,6.9,-2.4),Vector3(.22,3.2,.22),Vector3.ZERO,Vector2(.5,.5)).box(Vector3(0.,7.1,-2.4),Vector3(2.6,.10,.10)).box(Vector3(0.,6.3,-2.4),Vector3(1.8,.10,.10))
 f.tint("d8cfba").box(Vector3(0.,5.86,-3.5),Vector3(2.0,.66,.10),Vector3(-.12,0.,0.))
 f.tint(LAMP,true).box(Vector3(0.,8.60,-2.4),Vector3(.26,.26,.26)).box(Vector3(-1.20,5.2,-1.5),Vector3(.16,.16,.16)).box(Vector3(1.20,5.2,-1.5),Vector3(.16,.16,.16))
 f.tint("d8cfba")
 for side in [-1.,1.]: f.box(Vector3(side*.80,1.80,9.2),Vector3(.16,.03,1.9))
 f.box(Vector3(0.,1.80,9.2),Vector3(1.5,.03,.16))
 f.tint(OLIVE)
 for side in [-1.,1.]: f.box(Vector3(side*1.72,2.10,4.4),Vector3(.62,.62,2.0),Vector3.ZERO,Vector2(.8,.9))

func make_deckgun(f:Forge):
 f.tint(STEEL).tube(Vector3(0.,.20,0.),.98,.86,.46,Vector3.ZERO,14)

func make_deckgun_gun(f:Forge):
 f.tint("6f7a7e").box(Vector3(0.,.42,.16),Vector3(1.50,.92,1.74),Vector3.ZERO,Vector2(.70,.66))
 f.tint(RUST).box(Vector3(0.,.90,.22),Vector3(.80,.04,.70))
 f.tint(DARK).tube(Vector3(0.,.44,-1.62),.11,.085,2.2,Vector3(-PI*.5,0.,0.),10)
 f.tint(LAMP,true).box(Vector3(0.,.98,.22),Vector3(.24,.14,.24))

func make_ciws(f:Forge):
 f.tint(STEEL).tube(Vector3(0.,.26,0.),.52,.44,.56,Vector3.ZERO,12)

func make_ciws_gun(f:Forge):
 f.tint("e4ded0").tube(Vector3(0.,.86,.12),.40,.40,.76,Vector3.ZERO,12).tube(Vector3(0.,1.34,.12),.40,.12,.24,Vector3.ZERO,12)
 f.tint(RUST).box(Vector3(0.,.36,.10),Vector3(1.0,.50,.80))
 f.tint(DARK)
 for x in [-.12,.12]: f.tube(Vector3(x,.40,-.86),.06,.05,1.30,Vector3(-PI*.5,0.,0.),8)
 f.tint(LAMP,true).box(Vector3(0.,.70,-.30),Vector3(.18,.12,.08))

func make_jet(f:Forge):
 f.tint("3d4347").box(Vector3(0.,0.,.2),Vector3(1.05,.78,5.4),Vector3.ZERO,Vector2(.72,.94))
 f.tube(Vector3(0.,.02,-3.55),.42,.03,2.2,Vector3(-PI*.5,0.,0.),10)
 f.tint(GLASS).box(Vector3(0.,.48,-1.70),Vector3(.52,.40,1.5),Vector3.ZERO,Vector2(.6,.66))
 for side in [-1.,1.]:
  f.tint(RUST).box(Vector3(side*1.72,.02,1.05),Vector3(2.7,.10,2.0),Vector3(0.,side*-.46,0.),Vector2(.94,.9))
  f.tint("d8cfba").box(Vector3(side*2.10,.09,1.18),Vector3(.50,.02,1.2),Vector3(0.,side*-.46,0.))
  f.tint("3d4347").box(Vector3(side*.62,.72,2.45),Vector3(.09,1.20,1.05),Vector3(-.34,0.,side*-.30))
  f.box(Vector3(side*1.02,.02,2.95),Vector3(1.4,.08,.86),Vector3(0.,side*-.34,0.))
  f.tint(DARK).box(Vector3(side*.66,-.10,-.70),Vector3(.44,.52,1.5))
  f.tint("ffb347",true).tube(Vector3(side*.26,.02,3.02),.24,.14,.30,Vector3(PI*.5,0.,0.),10)

func make_warden(f:Forge):
 make_gunship(f)
 f.tint(RUST).box(Vector3(0.,-.16,-1.34),Vector3(1.16,.20,1.5),Vector3.ZERO,Vector2(.9,.9))
 for side in [-1.,1.]:
  f.tint(DARK).tube(Vector3(side*1.66,.22,-.10),.24,.24,1.4,Vector3(PI*.5,0.,0.),10)
  f.tint("efe6d3").tube(Vector3(side*1.66,.22,-.94),.17,.02,.34,Vector3(-PI*.5,0.,0.),8)
  f.tint(LAMP,true).box(Vector3(side*.40,.30,-2.30),Vector3(.18,.08,.16))
 f.tint("d8cfba").box(Vector3(0.,.885,.52),Vector3(.24,.03,1.1))

# Crash sites. Each wreck lies nose toward -z, broken where it struck.
func make_wreck_scout(f:Forge):
 f.tint("58685c").box(Vector3(0.,.44,-.55),Vector3(1.16,.92,1.75),Vector3(.10,0.,.20),Vector2(.72,.80))
 f.tint(GLASS).box(Vector3(.06,.56,-1.36),Vector3(.86,.58,.44),Vector3(.42,0.,.20),Vector2(.7,.7))
 f.tint(DARK).box(Vector3(.20,.96,-.32),Vector3(.52,.34,.92),Vector3(0.,0.,.20))
 f.tint("4c5a50").box(Vector3(.16,.34,1.34),Vector3(.30,.34,1.55),Vector3(.10,-.16,.2),Vector2(.8,1.))
 f.box(Vector3(.78,.16,2.74),Vector3(.22,.24,1.30),Vector3(0.,-.62,.5),Vector2(.8,1.))
 f.tint("c9563a").box(Vector3(1.10,.40,3.22),Vector3(.07,.72,.42),Vector3(.3,-.62,.7))
 f.tint("3a3f3c").box(Vector3(-1.30,.12,-.30),Vector3(2.60,.05,.24),Vector3(0.,.36,.06)).box(Vector3(1.24,.66,-.72),Vector3(1.60,.05,.24),Vector3(0.,-.5,-.55))
 f.box(Vector3(.50,.10,-2.5),Vector3(1.5,.05,.22),Vector3(0.,.9,0.))
 f.tint(STEEL).tube(Vector3(-.66,.12,.1),.045,.045,1.9,Vector3(PI*.5,0.,0.),6).box(Vector3(-1.1,.10,1.5),Vector3(.60,.05,.44),Vector3(0.,.4,.1))

func make_wreck_plane(f:Forge):
 f.tint("b9b09a").box(Vector3(0.,.46,-.35),Vector3(.94,.84,2.60),Vector3(.10,0.,-.12),Vector2(.74,.94))
 f.tint(GLASS).box(Vector3(-.04,.94,-.62),Vector3(.70,.34,.92),Vector3(.10,0.,-.12),Vector2(.7,.6))
 f.tint("a8452e").box(Vector3(-.04,.40,-1.86),Vector3(.74,.66,.56),Vector3(.16,0.,-.12),Vector2(.8,.8))
 f.tint(DARK).tube(Vector3(-.06,.34,-2.24),.13,.02,.34,Vector3(-PI*.5,0.,0.),8).box(Vector3(.16,.50,-2.22),Vector3(.13,.92,.05),Vector3(0.,0.,.6))
 f.tint("b9b09a").box(Vector3(-2.1,.28,-.42),Vector3(3.10,.10,.96),Vector3(0.,.06,.05),Vector2(1.,.9))
 f.box(Vector3(2.42,.10,.62),Vector3(2.50,.10,.94),Vector3(.05,-.42,0.),Vector2(1.,.9))
 f.tint("a8452e").box(Vector3(-3.42,.35,-.47),Vector3(.44,.11,.98),Vector3(0.,.06,.05)).box(Vector3(3.36,.12,1.04),Vector3(.44,.11,.96),Vector3(.05,-.42,0.))
 f.tint("a59c86").box(Vector3(.22,.34,1.72),Vector3(.52,.50,1.46),Vector3(.14,-.22,-.12),Vector2(.7,1.))
 f.tint("a8452e").box(Vector3(.46,.74,2.52),Vector3(.08,.92,.56),Vector3(-.3,-.22,-.16),Vector2(1.,.62))
 f.tint("b9b09a").box(Vector3(.44,.36,2.46),Vector3(1.70,.07,.46),Vector3(0.,-.22,-.10))
 f.tint(DARK).tube(Vector3(-.52,.20,-.9),.20,.20,.13,Vector3(0.,.3,PI*.5),10)

func make_wreck_cargo(f:Forge):
 f.tint("6f7a78").tube(Vector3(0.,.82,-1.30),1.10,1.04,3.20,Vector3(PI*.5+.06,0.,0.),12)
 f.tint(DARK).tube(Vector3(0.,.84,.34),.96,.96,.10,Vector3(PI*.5+.06,0.,0.),12)
 f.tint("6f7a78").tube(Vector3(0.,.70,-3.20),.40,1.06,.94,Vector3(PI*.5,0.,0.),12)
 f.tint(GLASS).box(Vector3(0.,1.28,-3.02),Vector3(1.10,.34,.34),Vector3(.6,0.,0.))
 f.tint("6f7a78").tube(Vector3(1.05,.62,3.10),1.0,.46,2.70,Vector3(PI*.5,-.36,0.),12)
 f.tint("d08a35").box(Vector3(.52,1.72,4.10),Vector3(.12,1.90,.96),Vector3(-.28,-.36,.10),Vector2(1.,.6))
 f.tint("65706e").box(Vector3(.52,.92,4.20),Vector3(2.90,.10,.74),Vector3(0.,-.36,.10))
 f.box(Vector3(-2.80,.34,-1.00),Vector3(3.90,.16,1.30),Vector3(0.,.10,.09),Vector2(1.,.88))
 f.box(Vector3(2.75,.16,-.10),Vector3(3.30,.16,1.24),Vector3(.06,-.5,0.),Vector2(1.,.88))
 f.tint(DARK).tube(Vector3(-2.50,.40,-1.86),.34,.30,1.00,Vector3(PI*.5,.10,0.),10)
 f.tint("8a6a3c").box(Vector3(-.70,.30,1.34),Vector3(.72,.60,.72),Vector3(0.,.5,0.)).box(Vector3(.34,.26,1.70),Vector3(.60,.52,.60),Vector3(.2,.2,.3))

func make_recorder(f:Forge):
 f.tint("e0601f").box(Vector3(0.,.17,0.),Vector3(.52,.34,.34))
 f.tube(Vector3(.33,.17,0.),.15,.15,.20,Vector3(0.,0.,PI*.5),8)
 f.tint("efe8d2").box(Vector3(0.,.17,0.),Vector3(.54,.09,.36))
 f.tint("ffd35c",true).box(Vector3(-.10,.42,0.),Vector3(.13,.16,.13))

# A smuggler's load: crates under a net, with a marker lamp on a pole.
func make_stash(f:Forge):
 f.tint(TIMBER).box(Vector3(0.,.08,0.),Vector3(2.40,.14,1.90))
 f.tint("8a5a2b").box(Vector3(-.58,.58,-.24),Vector3(.98,.86,.98),Vector3(0.,.12,0.)).box(Vector3(.52,.50,.24),Vector3(.90,.70,.90),Vector3(0.,-.2,0.))
 f.tint("b98043").box(Vector3(-.58,.58,-.24),Vector3(1.01,.12,1.01),Vector3(0.,.12,0.)).box(Vector3(.52,.50,.24),Vector3(.93,.10,.93),Vector3(0.,-.2,0.))
 f.tint("a07a3a").box(Vector3(-.10,1.20,-.10),Vector3(.70,.44,.56),Vector3(0.,.5,0.))
 f.tint("3d4a3f").tube(Vector3(.86,.44,-.62),.24,.24,.62,Vector3.ZERO,10)
 f.tint(STEEL).tube(Vector3(-1.05,1.20,.78),.03,.03,2.20,Vector3.ZERO,6)
 f.tint("ffb02e",true).box(Vector3(-1.05,2.36,.78),Vector3(.17,.20,.17))

func make_raft(f:Forge):
 f.tint("3b4a4f")
 for x in [-1.15,1.15]: f.tube(Vector3(x,.10,0.),.34,.34,3.0,Vector3(PI*.5,0.,0.),10)
 f.tint(TIMBER).box(Vector3(0.,.42,0.),Vector3(2.90,.12,2.60))
