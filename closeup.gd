extends Node
# The people nearest to the view get a second head over their light one: smooth, with pores, wet eyes,
# lashes and real hair. Made by tools/cast/heads.py, one file each, and read in the background.
const Cast=preload("res://cast.gd")
const MOST=[0,2,4]           # Heads at once, by quality level.
const REACH=[0.,4.5,7.5]     # Metres, at an ordinary width of view. A scope brings people closer.
const SHEETS=["skin.webp","relief.webp","growth.webp","brows.webp","pores.webp","iris.webp","strands.webp","face.gdshader","eye.gdshader","strands.gdshader","fringe.gdshader"]
var level=2
var shown:Dictionary={}      # Person -> {head, who}
var asked:Dictionary={}      # Files on their way.
var wait=0.

func view(cam:Camera3D,dt:float):
 wait-=dt
 if wait<=0.:
  wait=.15
  choose(cam)
 for node in shown.keys():
  if not is_instance_valid(node):
   shown.erase(node)
   continue
  for key in ["gait","act"]:
   var value=node.get_instance_shader_parameter(key)
   if value!=null: shown[node].head.set_instance_shader_parameter(key,value)

# How far someone's eyes are, as they look through this lens.
static func distance(cam:Camera3D,node:MeshInstance3D) -> float:
 return cam.global_position.distance_to(node.global_transform*Vector3(0.,Cast.card(node).tall*.93,0.))*tan(deg_to_rad(cam.fov*.5))/.7673

func choose(cam:Camera3D):
 var near=[]
 if level>0:
  for node in get_tree().get_nodes_in_group("people"):
   if not node.is_visible_in_tree() or not Cast.card(node).has("face"): continue
   var far=distance(cam,node)
   if shown.has(node): far-=.5                                # Nobody flickers at the edge.
   var eyes=node.global_transform*Vector3(0.,Cast.card(node).tall*.93,0.)
   if cam.is_position_in_frustum(eyes):
    if far<REACH[level]: near.append([far,node])
   elif cam.global_position.distance_to(eyes)<2.5: near.append([99.+far,node])      # Just beside the view, if there is a head to spare.
  near.sort_custom(func(a,b): return a[0]<b[0])
 var chosen=near.slice(0,MOST[level]).map(func(x): return x[1])
 for node in shown.keys():
  if not is_instance_valid(node): shown.erase(node)
  elif not chosen.has(node) or shown[node].who!=Cast.card(node): drop(node)
 for node in chosen:
  if not shown.has(node) and ready_for(Cast.card(node)): give(node)
 # Heads of people who are long gone make room.
 if asked.size()>SHEETS.size()+24:
  var used=shown.values().map(func(x): return Cast.face_path(x.who))
  for path in asked.keys():
   if path.ends_with(".res") and asked[path]!=null and not used.has(path):
    asked.erase(path)
    break

# Asks for what this head needs. True once all of it is here.
func ready_for(who:Dictionary) -> bool:
 var need=SHEETS.map(func(name): return "res://cast/near/"+name)
 if who.face.style!="": need.append("res://cast/near/hair_%s.webp"%who.face.style)
 need.append(Cast.face_path(who))
 var all=true
 for path in need:
  if not asked.has(path):
   if ResourceLoader.load_threaded_request(path)!=OK: return false
   asked[path]=null
  if asked[path]==null:
   if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_LOADED: asked[path]=ResourceLoader.load_threaded_get(path)
   else: all=false
 return all

func give(node:MeshInstance3D):
 var who=Cast.card(node)
 shown[node]={"head":Cast.finer(node,asked[Cast.face_path(who)]),"who":who}

func drop(node:MeshInstance3D):
 shown[node].head.queue_free()
 node.set_instance_shader_parameter("close_up",0.)
 shown.erase(node)
