extends Node2D

const MAX_SOURCES:=4
const SHIMMER=preload("res://heat_haze.gdshader")
var copy:=BackBufferCopy.new()
var patch:=ColorRect.new()
var haze_material:=ShaderMaterial.new()
var starts:=PackedVector4Array()
var ends:=PackedVector4Array()
var bounds:=Rect2()
var count:=0

func _ready():
 starts.resize(MAX_SOURCES)
 ends.resize(MAX_SOURCES)
 copy.copy_mode=BackBufferCopy.COPY_MODE_RECT
 add_child(copy)
 patch.mouse_filter=Control.MOUSE_FILTER_IGNORE
 haze_material.shader=SHIMMER
 patch.material=haze_material
 add_child(patch)
 copy.hide()
 patch.hide()

func project_plume(camera:Camera3D,view:Rect2,source:Vector3,tip:Vector3,start_radius:float,end_radius:float,strength:float):
 if count>=MAX_SOURCES or camera.is_position_behind(source) or camera.is_position_behind(tip): return
 var right=camera.global_basis.x
 var start=camera.unproject_position(source)
 var finish=camera.unproject_position(tip)
 var radius_a=start.distance_to(camera.unproject_position(source+right*start_radius))
 var radius_b=finish.distance_to(camera.unproject_position(tip+right*end_radius))
 if maxf(radius_a,radius_b)<1. or start.distance_squared_to(finish)<.25: return
 var padding=maxf(radius_a,radius_b)+12.
 var coverage=Rect2(start,Vector2.ZERO).expand(finish).grow(padding)
 if not view.intersects(coverage): return
 bounds=coverage if count==0 else bounds.merge(coverage)
 # Air around a small, distant aircraft must not bend it out of shape.
 starts[count]=Vector4(start.x,start.y,radius_a,minf(strength,radius_b*.035))
 ends[count]=Vector4(finish.x,finish.y,radius_b,0.)
 count+=1

func update_effects(camera:Camera3D,craft:Node3D,motion:Vector3,plumes:Array,elapsed:float):
 var view=get_viewport_rect()
 count=0
 bounds=Rect2()
 var throttle=clampf(motion.length()/12.,0.,1.)
 for side in [-1.,1.]:
  var source=craft.to_global(Vector3(side*.64,.57,1.63))
  var tip=craft.to_global(Vector3(side*1.03,.79,3.8+throttle*.7))
  project_plume(camera,view,source,tip,.17,.58,2.45+throttle*1.3)
 for i in range(plumes.size()-1,-1,-1):
  if count>=MAX_SOURCES: break
  var plume=plumes[i]
  var strength=4.2*(1.-smoothstep(1.3,6.2,plume.age))
  if strength<.04: continue
  var source:Vector3=plume.source+Vector3.UP*.18
  var bend:Vector2=plume.bend
  var tip=source+Vector3(.38+bend.x*.58,1.8-plume.stir*.58,-.12+bend.y*.58)
  project_plume(camera,view,source,tip,.48,.90,strength)

 patch.visible=count>0
 copy.visible=patch.visible
 if count==0: return
 # The copy is measured in points of the screen, everything else in units of the canvas.
 copy.rect=get_viewport().get_final_transform()*bounds.grow(9.).intersection(view)
 var area=bounds.intersection(view)
 patch.position=area.position
 patch.size=area.size
 haze_material.set_shader_parameter("view_extent",view.size)
 haze_material.set_shader_parameter("source_count",count)
 haze_material.set_shader_parameter("sources",starts)
 haze_material.set_shader_parameter("tips",ends)
 haze_material.set_shader_parameter("phase",elapsed)
