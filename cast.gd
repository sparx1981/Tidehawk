extends RefCounted
# The people of the island, from tools/cast: real human bodies with their own faces, clothes and gear.
# A kind has two or more people to pick from. All share two materials and one table of movements,
# so a person costs one draw, and one more when their hair shows.
const BOOK="res://cast/people.res"
const LESS=.30            # Of the detail Godot would show: a phone draws thirty people at once.
const SHOULDERS=1.20      # Heights that an aim turns about, as in cast/moves.gdshaderinc.
const WAIST=.90
static var from=BOOK      # Another book, for tools.
static var cards={}       # Every person by kind: [{name, mesh, acts, tips, stride, leap, tall}]
static var turns={}
static var rows:Dictionary
static var skin:ShaderMaterial
static var close:Dictionary={}   # What the heads of cast/near share, once the first is needed.
static var hair:ShaderMaterial

static func open():
 if not cards.is_empty(): return
 var book=load(from)
 var facts:Dictionary=book.get_meta("facts")
 rows=facts.rows
 skin=ShaderMaterial.new()
 skin.shader=load("res://cast/person.gdshader")
 skin.set_shader_parameter("cloth",load("res://cast/cloth.webp"))
 skin.set_shader_parameter("folds",load("res://cast/folds.webp"))
 hair=ShaderMaterial.new()
 hair.shader=load("res://cast/hair.gdshader")
 hair.set_shader_parameter("strands",load("res://cast/hair.webp"))
 for material in [skin,hair]:
  material.set_shader_parameter("moves",book.get_meta("moves"))
  material.set_shader_parameter("room",Vector2(facts.width,facts.height))
  material.set_shader_parameter("loops",Vector3(rows.walk,rows.walk_ready,rows.run))
  material.set_shader_parameter("counts",Vector2(facts.walk,facts.run))
 for card in facts.people:
  card.mesh=book.get_meta("meshes")[card.name]
  card.mesh.surface_set_material(0,skin)
  if card.mesh.get_surface_count()>1: card.mesh.surface_set_material(1,hair)
  var kind:String=card.name.get_slice(":",0)
  if not cards.has(kind): cards[kind]=[]
  cards[kind].append(card)
 rows.fall=facts.fall

static func has(kind:String) -> bool:
 open()
 return cards.has(kind)

# Somebody of this kind, each time the next one.
static func someone(kind:String,which=-1) -> Dictionary:
 open()
 if which<0:
  which=turns.get(kind,0)
  turns[kind]=which+1
 return cards[kind][which%cards[kind].size()]

static func person(parent:Node3D,kind:String,which=-1,far=420.) -> MeshInstance3D:
 var card=someone(kind,which)
 var node=MeshInstance3D.new()
 node.mesh=card.mesh
 node.set_meta("card",card)
 node.visibility_range_end=far
 node.lod_bias=LESS
 node.add_to_group("people")
 parent.add_child(node)
 return node

# Gives the same node to somebody else.
static func dress(node:MeshInstance3D,kind:String,which=0):
 var who=someone(kind,which)
 node.mesh=who.mesh
 node.set_meta("card",who)
 node.lod_bias=LESS

# Someone at their post: both hands on what is at this point.
static func post(node:MeshInstance3D,act:String,grips:Vector3):
 perform(node,act)
 node.position=grips-node.basis*card(node).holds[act]

static func card(node:MeshInstance3D) -> Dictionary: return node.get_meta("card")

# From standing (0) to walking (1) and running (2).
static func stride_at(pace:float) -> float: return clampf(pace/.75,0.,1.)+smoothstep(1.7,3.,pace)

# How far both feet carry someone at this pace. Running stretches with speed.
static func carry(who:Dictionary,stride:float,pace:float) -> float:
 if stride<=1.: return who.stride*maxf(.4,stride)
 return lerpf(who.stride,who.leap*(1.+.5*clampf((pace-2.5)/2.5,0.,1.)),stride-1.)

static func step(node:MeshInstance3D,phase:float,stride:float,lift:float,ready:float):
 node.set_instance_shader_parameter("gait",Vector4(phase,stride,lift,ready))

# at runs from 0 to 1 through the movement. much fades it in, turn swings the upper body.
static func perform(node:MeshInstance3D,act:String,at=0.,much=1.,turn=0.):
 if act=="":
  node.set_instance_shader_parameter("act",Vector4.ZERO)
  return
 var a:Array=card(node).acts[act]
 node.set_instance_shader_parameter("act",Vector4(a[0],fposmod(at,1.)*a[1] if a[2] else clampf(at,0.,1.)*(a[1]-1),much,turn))

# Goes down, backward or forward. at runs from 0 to 1.
static func collapse(node:MeshInstance3D,at:float,forward:bool):
 node.set_instance_shader_parameter("act",Vector4(rows.front if forward else rows.back,clampf(at,0.,1.)*(rows.fall-1),clampf(at*8.,0.,1.),0.))

# Where the weapon ends, in the person's own frame, with the aim lifted.
static func tip(who:Dictionary,lift:float,pose="ready") -> Vector3:
 var p:Vector3=who.tips[pose]
 p=Vector3(0.,SHOULDERS,0.)+(p-Vector3(0.,SHOULDERS,0.)).rotated(Vector3.RIGHT,lift*.65)
 return Vector3(0.,WAIST,0.)+(p-Vector3(0.,WAIST,0.)).rotated(Vector3.RIGHT,lift*.35)

# ---- Heads for close up, see closeup.gd ----

static func face_path(who:Dictionary) -> String: return from.get_base_dir()+"/near/heads/"+who.name.replace(":","_")+".res"

# Puts the finer head over the light one.
static func finer(node:MeshInstance3D,mesh:ArrayMesh) -> MeshInstance3D:
 var head=MeshInstance3D.new()
 if mesh.surface_get_material(0)==null: paint_face(card(node),mesh)
 head.mesh=mesh
 head.layers=node.layers
 head.cast_shadow=node.cast_shadow
 node.add_child(head)
 node.set_instance_shader_parameter("close_up",1.)
 return head

# Gives a head its skin, eyes and hair.
static func paint_face(who:Dictionary,mesh:ArrayMesh):
 if close.is_empty():
  for key in ["face","eye","strands","fringe"]: close[key]=load("res://cast/near/%s.gdshader"%key)
  for key in ["skin","relief","growth","brows","pores","iris","strands"]: close["map_"+key]=load("res://cast/near/%s.webp"%key)
 var look:Dictionary=who.face
 var color=func(c): return Vector3(c[0],c[1],c[2])
 var face=dyed("face",{"skin":close.map_skin,"relief":close.map_relief,"growth":close.map_growth,"brows":close.map_brows,"pores":close.map_pores,
  "layers":color.call(look.layers),"tan":color.call(look.tan),"even":color.call(look.even),"hair":color.call(look.hair),"whiskers":color.call(look.whiskers),"grown":color.call(look.grown),"neck":color.call(look.neck),"under_hair":float(look.style!="")})
 mesh.surface_set_material(0,face)
 mesh.surface_set_material(1,dyed("eye",{"iris":close.map_iris,"which":look.eye}))
 for i in range(2,mesh.get_surface_count()):
  var sheet=close.map_strands if i==2 else load("res://cast/near/hair_%s.webp"%look.style)
  var hair_=dyed("strands",{"sheet":sheet})
  hair_.next_pass=dyed("fringe",{"sheet":sheet})
  mesh.surface_set_material(i,hair_)

static func dyed(shader:String,values:Dictionary) -> ShaderMaterial:
 var m=ShaderMaterial.new()
 m.shader=close[shader]
 for key in ["moves","room","loops","counts"]: m.set_shader_parameter(key,skin.get_shader_parameter(key))
 for key in values: m.set_shader_parameter(key,values[key])
 return m
