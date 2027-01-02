extends Node2D
# Water on the pilot's eyes after a stroke, a dive into the sea or a climb out of it.
# Drawn over the 3D picture and under the display.
var copy:=BackBufferCopy.new()
var sheet:=ColorRect.new()
var paint:=ShaderMaterial.new()
var amount=0.
var film=0.

func _ready():
 copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
 add_child(copy)
 sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
 paint.shader=preload("res://droplets.gdshader")
 sheet.material=paint
 add_child(sheet)
 hide()

# A splash in the face, from 0 to 1.
func splash(power:float):
 amount=minf(1.,amount+power)
 film=maxf(film,power)

func view(g,dt:float):
 amount=move_toward(amount,0.,dt*(.16 if g.walker.swimming else .28))
 film=move_toward(film,0.,dt*1.5)
 if not g.walker.active:
  amount=0.
  film=0.
 visible=amount>.02 and g.state=="" and not g.hangar.opened and not g.garage.opened
 if not visible: return
 sheet.size=get_viewport_rect().size
 paint.set_shader_parameter("amount",amount)
 paint.set_shader_parameter("film",0. if g.preferences.calm() else film)
 paint.set_shader_parameter("clock",fmod(g.timer,600.))
