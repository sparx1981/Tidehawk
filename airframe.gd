extends RefCounted

# The player's aircraft as a painted object. Patterns are in livery.gdshaderinc.
const Armory=preload("res://armory.gd")
var hull:ShaderMaterial
var factory:Material        # Scanned metal on wings and fins in factory green.
var panels:ShaderMaterial
var trim:Array[MeshInstance3D]=[]
var coat=""

func fit(g,skin:ShaderMaterial,metal:Material):
 hull=skin
 factory=metal
 panels=g.shader(preload("res://panel.gdshader"))
 for part in g.craft.get_children():
  if part is MeshInstance3D and part.material_override==metal: trim.append(part)

func paint(id:String):
 if id==coat: return
 coat=id
 var pattern:int=Armory.ITEMS[id].value[0] if id!="" else 0
 hull.set_shader_parameter("livery",pattern)
 panels.set_shader_parameter("livery",pattern)
 for part in trim: part.material_override=panels if pattern>0 else factory
