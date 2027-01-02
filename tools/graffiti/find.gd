extends SceneTree
# Finds blank walls in the towns and piers under the bridges, and writes graffiti_sites.gd.
# Run it again when towns or bridges change:  godot --headless --path . -s tools/graffiti/find.gd
const Mason=preload("res://walls/mason.gd")
const Graffiti=preload("res://graffiti.gd")
# Which pictures of paint.py suit a place. Shop signs belong on country walls, cameras in the capital.
const SETS={
 "pier":[15,5,9,0,4,10],
 "country":[11,2,12,1,14,7,0,9],
 "capital":[13,3,5,1,6,13,14,7],
 "town":[3,0,8,1,6,14,10,5,2,7,4]}
const TONE=[.5,.15,.83,.5,.12,.32,.5,.12,.27,.18,.28,.5,.25,.12,.83,.30] # How light the paint is. Half is paint with a ground of its own.
const SMALL=[4,9,1]                       # These stay small: a tag, a count, a stencil.
var g
var list=[]
var shells={}
var parts={}
var tones={}                              # The color of every face of a kind of house.
var random=RandomNumberGenerator.new()
var used={}

func _initialize(): call_deferred("go")

func go():
 Graffiti.idle=true
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.preferences.path=""
 g.camera_settings_path=""
 root.add_child(g)
 await process_frame
 g.set_process(false)
 g.set_physics_process(false)
 random.seed=404
 var houses=[]
 gather(g,houses)
 for n in g.full_world.network.towns.size():
  var center:Vector2=g.full_world.network.towns[n].center
  var near=houses.filter(func(h): return Vector2(h.global_position.x,h.global_position.z).distance_to(center)<100.)
  near.sort_custom(func(a,b): return hash(a.global_position.snapped(Vector3.ONE))<hash(b.global_position.snapped(Vector3.ONE)))
  var got=[]
  for h in near:
   if got.size()>=(2 if n%2==0 else 1): break
   var spot=wall(h)
   if spot.is_empty() or got.any(func(s): return Vector2(s[0]-spot[0].x,s[2]-spot[0].z).length()<34.): continue
   got.append(entry.callv(spot))
  list.append_array(got)
 var walls=list.size()
 # Under the bridges, just above the water or the ground.
 var last=Vector3.INF
 for group in [g.roads.piers]:
  for pose in group:
   var thick:float=pose.basis.x.length()
   var wide:float=pose.basis.z.length()
   var high:float=pose.basis.y.length()
   if high<3.4 or pose.origin.distance_to(last)<45.: continue
   last=pose.origin
   var out:Vector3=pose.basis.x.normalized()*(1. if random.randf()<.5 else -1.)
   var foot=maxf(pose.origin.y-high*.5,maxf(0.,g.height(pose.origin.x+out.x*2.,pose.origin.z+out.z*2.)))
   var room=pose.origin.y+high*.5-foot-.5
   var size=minf(wide*.92,room*1.7)
   if size<1.2: continue
   put(pose.origin+out*(thick*.5+.03),foot+minf(room*.5+.3,.35+size*.25+random.randf()*.5),out,size)
 # Two on the tall piers of the freight bridge.
 for s in [[Vector3(1135.97,0.,-3330.),1.],[Vector3(1154.03,0.,-3330.),-1.]]:
  var out=Vector3(s[1],0.,0.)
  var y=0.
  for z in [-3.,0.,3.]: y=maxf(y,g.height(s[0].x+s[1]*.5,s[0].z+z))
  put(s[0]+out*.06,y+2.3,out,6.2)
 var file=FileAccess.open("res://graffiti_sites.gd",FileAccess.WRITE)
 file.store_string("extends RefCounted\n# Written by tools/graffiti/find.gd: x, y, z, turn, width, the number of the picture and how wet the place is.\nconst LIST=[\n")
 file.store_string(",\n".join(list.map(func(p): return " "+JSON.stringify(p))))
 file.store_string("]\n")
 file.close()
 print("PASS ",walls," walls and ",list.size()-walls," bridge piers out of ",houses.size()," buildings")
 g.queue_free()
 await process_frame
 quit()

func gather(node:Node,into:Array):
 for child in node.get_children():
  if child is MeshInstance3D and child.has_meta("piece") and str(child.get_meta("piece")).contains(" "): into.append(child)
  gather(child,into)

func put(p:Vector3,y:float,out:Vector3,size:float): list.append(entry(Vector3(p.x,y,p.z),out,size,"pier"))

# The next picture of a set, so that no two neighbors share one. The last number is how wet the place is.
func entry(p:Vector3,out:Vector3,size:float,kind="",tone=.7) -> Array:
 var q=Vector2(p.x,p.z)
 var f=g.forest
 var land:int=f.biome(q,p.y,0.)
 if kind=="": kind="capital" if q.x>2600. and q.y< -2400. else ("town" if land==f.TOWN or q.y< -4000. else "country")
 # One that shows up on a wall of this color, and has been used least so far.
 var which=-1
 for it in SETS[kind]:
  if TONE[it]!=.5 and (tone<.64 if TONE[it]<.5 else tone>.72): continue
  if which<0 or used.get(it,0)<used.get(which,0): which=it
 used[which]=used.get(which,0)+1
 if which in SMALL: size=minf(size,3.4)*.86
 var wet=1. if land in [f.RAINFOREST,f.DELTA] or kind=="pier" else (.55 if land in [f.RIDGE,f.COAST] else .15)
 return [snappedf(p.x,.01),snappedf(p.y,.01),snappedf(p.z,.01),snappedf(atan2(out.x,out.z),.001),snappedf(size,.01),which,wet]

# A flat piece of ground floor wall without a door or window, with room in front of it.
func wall(node:MeshInstance3D) -> Array:
 var key:String=node.get_meta("piece")
 if key.begins_with("office"): return []
 var mesh:Mesh=node.mesh
 if not shells.has(key):
  shells[key]=mesh.generate_triangle_mesh()
  parts[key]=Mason.shape(key).openings
  tones[key]=[]
  for k in mesh.get_surface_count():
   var data=mesh.surface_get_arrays(k)
   for i in range(0,data[Mesh.ARRAY_INDEX].size(),3): tones[key].append(data[Mesh.ARRAY_COLOR][data[Mesh.ARRAY_INDEX][i]].get_luminance())
 var box:=mesh.get_aabb()
 var into:Transform3D=node.global_transform.affine_inverse()
 var sides=[Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]
 var start=random.randi()%4
 for turn in 4:
  var out:Vector3=sides[(start+turn)%4]
  var right=Vector3.UP.cross(out)
  var span=box.size.z if absf(out.x)>.5 else box.size.x
  for size in [4.6,3.6,2.8]:
   var x=-span*.5+size*.5+.4
   while x<=span*.5-size*.5-.4:
    var foot:Vector3=node.global_transform*(right*x+out*(8.+maxf(box.size.x,box.size.z)*.5))
    var ground:float=g.atmosphere.ground_at(Vector2(foot.x,foot.z))
    var found=probe(key,right*x,right,out,size,box)
    if not found.is_empty():
     var at:Vector3=node.global_transform*found[0]
     var way:Vector3=(node.global_basis*out).normalized()
     var level:float=g.atmosphere.ground_at(Vector2(at.x+way.x,at.z+way.z))
     var y=level+size*.25+.45
     var open=true
     for dx in [-.45,0.,.45]:
      var side=way.cross(Vector3.UP)*size*dx
      if g.impacts.solids.cast(Vector3(at.x,y,at.z)+side+way*.9,Vector3(at.x,y,at.z)+side+way*6.)<1.: open=false
      if absf(g.atmosphere.ground_at(Vector2(at.x+way.x+side.x,at.z+way.z+side.z))-level)>.5: open=false
     var low:float=(into*Vector3(at.x,level,at.z)).y
     if open and low>-1.2 and low<.9 and probe(key,right*x,right,out,size,box,low+.45).size()>0: 
      # The paint of the house lies over the color of its parts.
      var coat=node.get_instance_shader_parameter("cladding")
      var tone:float=found[1]*((coat if coat is Color else Color(coat.x,coat.y,coat.z)).get_luminance() if coat!=null else .57)
      return [Vector3(at.x,y,at.z)+way*.035,way,size,"",tone]
    x+=.7
 return []

func probe(key:String,along:Vector3,right:Vector3,out:Vector3,size:float,box:AABB,low=.45) -> Array:
 var far=maxf(box.size.x,box.size.z)
 var depth=INF
 for o in parts[key]:
  if o.out.dot(out)<.9: continue
  var off=absf(o.c.dot(right)-along.dot(right))
  if off<size*.5+o.hw+.05 and o.c.y-o.hh<low+size*.5 and o.c.y+o.hh>low: return []
 var hit=Vector3.ZERO
 var tone=.7
 # A strip above the picture counts as well: an awning there would hide it. Rows are close enough to meet the thin edge of one.
 var rows=ceili((size*.5+.5)/.17)
 for j in rows+1:
  for i in 7:
   var from=along+right*size*(i/6.-.5)+Vector3.UP*(low+(size*.5+.5)*j/rows)+out*far
   var met=shells[key].intersect_segment(from,from-out*far*1.5)
   if met.is_empty() or met.normal.dot(out)<.98 and met.normal.dot(out)>-.98: return []
   var d=met.position.dot(out)
   if depth==INF: depth=d
   elif absf(d-depth)>.02: return []
   hit=met.position
   if j==1 and i==3: tone=tones[key][met.face_index]
 return [along+out*depth,tone]
