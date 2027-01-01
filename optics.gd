extends Node2D

# The glass of the telescope and the focus of the eye, drawn over the 3D picture and under the display.
# The "Scope and focus" row on the LIGHT tab sets how much of it there is: nothing (the telescope is then
# a plain black ring), the telescope alone, or both.
var copy:=BackBufferCopy.new()
var sheet:=ColorRect.new()
var paint:=ShaderMaterial.new()
var eye=Vector2.ZERO
var speed=Vector2.ZERO
var lit=0.                  # Sun on the front glass, eased.
var open=true               # Nothing stands between the glass and the sun.
var due=0.

func _ready():
 copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
 add_child(copy)
 sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
 paint.shader=preload("res://optics.gdshader")
 sheet.material=paint
 add_child(sheet)
 hide()

func view(g,dt:float):
 var w=g.walker
 var setting:int=g.preferences.of("focus")
 var playing:bool=w.active and g.state=="" and not g.hangar.opened and not g.garage.opened
 var through:bool=playing and setting>0 and w.scoped()
 var focus:float=smoothstep(.15,1.,w.aim) if playing and setting>1 and not w.scoped() and w.aim>.15 else 0.
 visible=through or focus>.05
 if not visible:
  eye=Vector2.ZERO
  lit=0.
  return
 sheet.size=get_viewport_rect().size
 # The eye lags behind the telescope, and a shot throws it back.
 var h=w.hands
 var wish=Vector2(-h.lag.x*.030,-h.lag.y*.030)+Vector2(h.push.z*.9,h.push.x*1.5) if not w.still else Vector2.ZERO
 speed+=((wish-eye)*190.-speed*20.)*minf(dt,.033)
 eye+=speed*minf(dt,.033)
 eye=eye.limit_length(.42)
 var tall=tan(deg_to_rad(g.cam.fov)*.5)
 var to:Vector3=g.cam.global_basis.inverse()*g.sky.heading(g.sky.hour)
 var aside=Vector2(to.x,-to.y)
 var angle=acos(clampf(-to.z,-1.,1.))
 due-=dt
 if due<=0.:
  due=.25
  open=angle<.9 and clear(g,w.eye(w.position),g.sky.heading(g.sky.hour))
 lit=lerpf(lit,(1.-smoothstep(.10,.80,angle))*g.radiance.clear*g.sky.day if open and g.sun.visible else 0.,1.-exp(-dt*5.))
 var sunny:Color=g.sun.light_color
 paint.set_shader_parameter("scope",1. if through else 0.)
 paint.set_shader_parameter("focus",focus)
 paint.set_shader_parameter("glass",ring(w))
 paint.set_shader_parameter("eye",eye)
 var place=aside.normalized()*minf(tan(minf(angle,1.4))/tall,1.5)
 paint.set_shader_parameter("sun",Vector3(place.x,place.y,lit))
 paint.set_shader_parameter("sun_tint",Vector3(sunny.r,sunny.g,sunny.b))
 paint.set_shader_parameter("wet",clampf(g.weather.intensity*1.2,0.,1.))
 paint.set_shader_parameter("clock",fmod(g.timer,600.))
 paint.set_shader_parameter("marked",1. if w.on_target else 0.)
 paint.set_shader_parameter("night",1.-g.sky.day)
 paint.set_shader_parameter("taps",10 if setting==1 else 16)

# How large the window of a round sight stands on screen, in half screen heights.
func ring(w) -> float:
 var s:Dictionary=w.spec()
 if not s.has("window"): return 0.
 return s.window/s.relief/tan(deg_to_rad(s.lens)*.5)*smoothstep(.8,1.,w.aim)

# No hill between here and the sun. Steps grow with the distance.
func clear(g,from:Vector3,way:Vector3) -> bool:
 var far=2.
 while far<900.:
  var p=from+way*far
  if g.height(p.x,p.z)>p.y: return false
  far*=1.22
 return true
