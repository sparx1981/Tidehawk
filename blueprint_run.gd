extends RefCounted

# The tidal channel is generated from the same centreline in mainland.gd.
const Terrain=preload("res://mainland.gd")
const COUNT=8
const LIMIT=18.
const RADIUS=7.5
const GRACE=3.
const INK=Color("081e27")
const AQUA=Color("64ffe5")
var centers:Array[Vector3]=[]
var normals:Array[Vector3]=[]
var rings:Array[MeshInstance3D]=[]
var index=0
var elapsed=0.
var outside=0.
var notice=""
var until=0.

func _init():
 for i in COUNT:
  var x=-66.-20.*i
  centers.append(Vector3(x,9.,Terrain.river_z(x)))
  normals.append(Vector3(-2.,0.,Terrain.river_z(x-1.)-Terrain.river_z(x+1.)).normalized())

func build(g):
 # Two reused, shadowless hoops. The preview hoop never scores a gate.
 var mesh=TorusMesh.new()
 mesh.inner_radius=RADIUS
 mesh.outer_radius=RADIUS+.22
 mesh.rings=64
 mesh.ring_segments=6
 for i in 2:
  var hoop=MeshInstance3D.new()
  hoop.mesh=mesh
  hoop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var mat=StandardMaterial3D.new()
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.albedo_color=AQUA if i==0 else Color("ffa741")
  hoop.material_override=mat
  hoop.hide()
  g.add_child(hoop)
  rings.append(hoop)

func refresh(g):
 for i in rings.size():
  var n=index+i
  var hoop=rings[i]
  hoop.visible=n<COUNT and (index>0 or (i==0 and g.craft.position.distance_squared_to(centers[0])<90.*90.))
  if hoop.visible:
   hoop.position=centers[n]
   hoop.basis=Basis(Quaternion(Vector3.UP,normals[n]))

func reset():
 index=0
 elapsed=0.
 outside=0.
 notice=""
 until=0.

func stop_run(g,message):
 reset()
 notice=message
 until=g.timer+4.

func finish(g):
 var z=g.world_zones
 var ms=maxi(1,roundi(1000.*elapsed))
 var previous=z.run_best_ms
 var msg="FINISH   %.2f s"%[ms*.001]
 if previous==0 or ms<previous:
  z.run_best_ms=ms
  if g.save_checkpoint()!=OK:
   z.run_best_ms=previous
   msg+="   /   SAVE FAILED"
  elif previous==0: msg+="   /   HIGH GROUND UNLOCKED AT HQ"
  else: msg+="   /   NEW BEST"
 else: msg+="   /   BEST %.2f s"%[previous*.001]
 stop_run(g,msg)

# Intersect the swept flight segment with the gate plane, in course order.
# Credit only the time between the two actual crossing fractions.
func crossing(a:Vector3,b:Vector3) -> float:
 var center=centers[index]
 var normal=normals[index]
 var start=(a-center).dot(normal)
 var end=(b-center).dot(normal)
 if start>=0. or end<0.: return -1.
 var t=-start/(end-start)
 return t if a.lerp(b,t).distance_squared_to(center)<=RADIUS*RADIUS else -1.

func advance(g,from:Vector3,dt:float):
 var p=g.craft.position
 if index==0 and (p.distance_squared_to(centers[0])>30.*30. or g.supply.carrying or g.mistfall_carrying): return
 var fraction=crossing(from,p)
 if index==0:
  if fraction<0.: return
  index=1
  elapsed=dt*(1.-fraction)
  until=0.
  return
 var near_leg=Geometry3D.get_closest_point_to_segment(p,centers[index-1],centers[index])
 outside=outside+dt if p.distance_squared_to(near_leg)>32.*32. else 0.
 if outside>=GRACE:
  stop_run(g,"LEFT COURSE   /   RETRY AT HERON DELTA")
  return
 var finished=index==COUNT-1 and fraction>=0.
 elapsed+=dt*fraction if finished else dt
 if elapsed>LIMIT:
  stop_run(g,"TIME UP   /   RETRY AT HERON DELTA")
 elif finished: finish(g)
 elif fraction>=0.:
  index+=1
  outside=0.

func start() -> Vector2:
 return Vector2(centers[0].x,centers[0].z)

func button(g) -> Rect2:
 return Rect2(g.hud.size.x-810.,40.,200.,58.)

func focus(g):
 g.map_selection=-1
 g.chart_cursor=start()
 g.chart_zoom=2.5
 g.chart_pan=Vector2(-136,-117)-g.chart_bounds().get_center()
 g.bound_chart_pan()

func selected(g) -> bool:
 return g.regional_chart and g.map_selection<0 and g.chart_cursor.is_equal_approx(start())

func draw_chart(g):
 if not g.regional_chart: return
 var r=button(g)
 g.hud.draw_rect(r,Color("17404b"))
 g.label(r.get_center()+Vector2(0,6),"BLUEPRINT RUN  /  R3",16,AQUA,true)
 var bounds=g.map_chart_rect().grow(-10.)
 if selected(g) or index>0:
  var last=g.chart_screen(start())
  for i in COUNT:
   var p=g.chart_screen(Vector2(centers[i].x,centers[i].z))
   if bounds.has_point(p) and bounds.has_point(last):
    g.hud.draw_line(last,p,AQUA,2.,true)
   if bounds.has_point(p): g.hud.draw_circle(p,4.,g.GOLD if i==index else AQUA)
   last=p
 var marker=g.chart_screen(start())
 if bounds.has_point(marker): g.ring(marker,9.,AQUA)

func draw_hud(g,radar:Vector2):
 var p=g.craft.position
 var gate=centers[index]
 var delta=gate-p
 var active=index>0
 if not active and delta.length()>42. and g.timer>=until: return
 var origin=Vector2(g.hud.size.x*.5,128.)
 var msg="HERON RUN    /    FLY WEST THROUGH THE CYAN GATE"
 var hue=AQUA
 if active:
  msg="GATE %d / %d     •     %.1f s LEFT"%[index+1,COUNT,maxf(0.,LIMIT-elapsed)]
  if outside>0.:
   msg="OUT OF BOUNDS    /    RETURN IN %.1f s"%(GRACE-outside)
   hue=g.RED
  elif delta.dot(normals[index])<0.: msg+="    /    RE-ENTER FROM EAST"
  elif absf(delta.y)>RADIUS: msg+="    /    DESCEND" if delta.y<0 else "    /    CLIMB"
  var pos=g.guide_position(gate,Rect2(60.,176.,g.hud.size.x-120.,g.hud.size.y-292.))
  g.hud.draw_circle(pos,14.,INK)
  g.ring(pos,14.,AQUA)
  g.label(pos+Vector2(0,5),str(index+1),14,AQUA,true)
 elif g.timer<until: msg=notice
 elif delta.dot(normals[0])<0.: msg="HERON RUN    /    APPROACH FROM THE EAST"
 if active or delta.length()<42.: g.ring(radar+(Vector2(delta.x,delta.z)*1.65).limit_length(65.),7.,AQUA)
 g.hud.draw_rect(Rect2(origin-Vector2(265,20),Vector2(530,40)),INK)
 g.label(origin+Vector2(0,6),msg,16,hue,true)
 if active:
  g.hud.draw_rect(Rect2(origin+Vector2(-265,17),Vector2(530*(1.-elapsed/LIMIT),3)),hue)
