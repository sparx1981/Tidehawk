extends Node

const FLIGHT="res://main.tscn"
const Artwork=preload("res://title_art.gd")
@onready var panel:Control=$Overlay/Loading
var artwork=Artwork.new()
var progress=0.
var phase="LOADING FLIGHT RESOURCES"
var requesting=false
var failed=false

func _ready():
 panel.draw.connect(draw_loading)
 # Paint the first frame before requesting the larger scene.
 await get_tree().process_frame
 if DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
 request_flight()

func request_flight():
 failed=false
 progress=0.
 phase="LOADING FLIGHT RESOURCES"
 requesting=ResourceLoader.load_threaded_request(FLIGHT)==OK
 if not requesting: show_error()
 panel.queue_redraw()

func _process(_dt):
 if not requesting: return
 var fraction:Array=[]
 match ResourceLoader.load_threaded_get_status(FLIGHT,fraction):
  ResourceLoader.THREAD_LOAD_IN_PROGRESS:
   progress=maxf(progress,float(fraction[0])*.24)
   panel.queue_redraw()
  ResourceLoader.THREAD_LOAD_LOADED:
   requesting=false
   var scene:PackedScene=ResourceLoader.load_threaded_get(FLIGHT)
   var flight=scene.instantiate()
   flight.startup=self
   progress=.24
   add_child(flight)
  ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, ResourceLoader.THREAD_LOAD_FAILED:
   show_error()

func show_error():
 requesting=false
 failed=true
 phase="COULD NOT LOAD   /   TAP OR PRESS A TO RETRY"
 panel.queue_redraw()

func _input(event):
 if not failed: return
 if (event is InputEventScreenTouch and event.pressed) or event.is_action_pressed("ui_accept"):
  get_viewport().set_input_as_handled()
  request_flight()

func stage(value:float,message:String):
 progress=value
 phase=message
 panel.queue_redraw()
 await get_tree().process_frame
 if DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw

func finish():
 panel.get_parent().queue_free()

func draw_loading():
 artwork.backdrop(panel)
 var width=minf(panel.size.x-48.,1232.)
 var left=(panel.size.x-width)*.5
 var top=panel.size.y-114.
 artwork.paper(panel,Rect2(left,top,width,94.))
 artwork.caption(panel,Vector2(left+23.,top+41.),"LOADING  %d%%"%floori(progress*100.),23)
 var bar=Rect2(left+235.,top+20.,width-526.,34.)
 panel.draw_rect(bar,Artwork.INK)
 panel.draw_rect(Rect2(bar.position+Vector2(4,4),Vector2((bar.size.x-8.)*progress,26.)),Artwork.GOLD)
 artwork.caption(panel,Vector2(bar.position.x,bar.end.y+23.),phase,16,bar.size.x)
 var tip=Rect2(left+width-256.,top+14.,240.,65.)
 panel.draw_rect(tip,Color("f0d9b4"))
 artwork.caption(panel,tip.position+Vector2(14,24),"FLIGHT TIP",15)
 artwork.caption(panel,tip.position+Vector2(14,48),"Flight recorders earn credits.",15)
