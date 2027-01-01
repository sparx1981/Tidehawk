extends Node2D

# What speed does to the picture: the view opens up and its rim blurs.
# Both have a row on the LIGHT tab, and Reduced motion turns both off.
const KICK=[3.,8.,8.]       # Degrees by camera: tactical, chase, nose.
const STREAK=[0.,.030,.058] # Longest streak by setting.
var copy:=BackBufferCopy.new()
var sheet:=ColorRect.new()
var paint:=ShaderMaterial.new()
var pace=0.                 # Speed against top speed, eased.

func _ready():
 copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
 add_child(copy)
 sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
 paint.shader=preload("res://rush.gdshader")
 sheet.material=paint
 add_child(sheet)
 hide()

func quickness(g) -> float:
 if g.state!="" or g.hangar.opened or g.garage.opened: return 0.
 if g.rover.active: return clampf(g.rover.velocity.length()/34.,0.,1.)
 return clampf(g.speed.length()/g.Motion.TOP_SPEED,0.,1.) if g.flying() else 0.

func advance(g,dt:float):
 pace=lerpf(pace,quickness(g),1.-exp(-dt*2.6))

# Degrees to add to the view.
func kick(g,mode:int) -> float:
 if not g.preferences.on("wide") or g.preferences.calm(): return 0.
 return KICK[mode]*smoothstep(.35,1.,pace)

func view(g):
 var setting:int=g.preferences.of("blur")
 var strength=smoothstep(.45,1.,pace) if setting>0 and not g.preferences.calm() and g.state=="" else 0.
 visible=strength>.03
 if not visible: return
 sheet.size=get_viewport_rect().size
 var v:Vector3=g.rover.velocity if g.rover.active else g.speed
 v=g.cam.global_basis.inverse()*v.normalized()
 var tall=tan(deg_to_rad(g.cam.fov)*.5)
 paint.set_shader_parameter("course",Vector3(v.x,v.y,-v.z))
 paint.set_shader_parameter("spread",Vector2(tall*sheet.size.aspect(),tall))
 paint.set_shader_parameter("power",STREAK[setting]*strength)
 paint.set_shader_parameter("taps",6 if setting==1 else 10)
