extends Node3D
# Spray paint on a few walls and bridge piers: one or two pieces in a town at most, worn by the weather of the place.
# tools/graffiti/find.gd picks the walls and writes graffiti_sites.gd, tools/graffiti/paint.py paints the sheet.
const Sites=preload("res://graffiti_sites.gd")
const FAR=190.
static var idle=false
var pieces=[]
var due=0.

func build(_g):
 if idle: return
 var coat=ShaderMaterial.new()
 coat.shader=preload("res://graffiti.gdshader")
 coat.set_shader_parameter("sheet",preload("res://graffiti.webp"))
 coat.set_shader_parameter("wear",preload("res://wear.png"))
 var quad=QuadMesh.new()
 quad.size=Vector2(1.,.5)
 for i in Sites.LIST.size():
  var s:Array=Sites.LIST[i]
  var node=MeshInstance3D.new()
  node.mesh=quad
  node.material_override=coat
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.visibility_range_end=FAR
  add_child(node)
  # The wall looks along +z of the picture.
  node.transform=Transform3D(Basis(Vector3.UP,s[3]).scaled(Vector3.ONE*s[4]),Vector3(s[0],s[1],s[2]))
  node.set_instance_shader_parameter("which",Vector4(int(s[5])%4,int(s[5])/4,.14+.04*(i%5),s[6]))
  pieces.append(node)

# A wall that comes down takes its picture along.
func advance(g,dt:float):
 due-=dt
 if due>0.: return
 due=.4
 for node in pieces:
  if node.visible and node.position.distance_squared_to(g.player.position)<FAR*FAR and not g.demolition.sites.is_empty():
   var back:Vector3=node.position-node.global_basis.z.normalized()*2.
   if g.demolition.fallen(Vector2(back.x,back.z)): node.hide()

func reset(): for node in pieces: node.show()
