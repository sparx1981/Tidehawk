extends Node3D
# What rockets, rounds and fire do to buildings. A hit leaves a hole with the room behind it,
# broken windows, soot, cracks and sometimes a fire. Sheds, huts and small houses come down after
# enough of them. Large blocks stay up and look wrecked. Like felled trees, none of it is saved.
const Mason=preload("res://walls/mason.gd")
const Landmarks=preload("res://landmarks.gd")
const Trim=preload("res://walls/trim.gd")
const WOUNDS=12             # As in walls/wounds.gdshaderinc.
const SMALL=1400.           # Cubic metres. Anything larger stays up.
const NICK=.12              # Harm of one cannon round. A rocket does about six to ten.
const FALL=1.5              # Seconds a building takes to come down.
const SPILLS=14             # Heaps of broken wall lying under holes.
# Landmarks that may come down. The others carry a mission or belong to the home base.
const FALLS=["barn","silo","shed","fieldhut","stilthut","lockhouse","lookout","ranger","gatehouse","boathouse","fence","fence_b","fence_torn","board","banner",
 "warung","bale_hut","joglo","rice_barn","casita","casita_blue","casita_rose","taqueria","tiendita","palapa","fruit_stand","coop","dryshed"]

class Site:
 var node:MeshInstance3D
 var ids:=PackedInt32Array()
 var box:=AABB()          # In its own metres.
 var mats:Array[ShaderMaterial]=[]
 var wounds:Array[Vector4]=[]
 var harm=0.
 var tough=1.
 var small=false
 var heat=0.              # Strength of the fires on it.
 var glow=0.
 var clock=-1.            # Above zero while it comes down.
 var down=false
 var from:=Transform3D.IDENTITY
 var axis:=Vector3.RIGHT
 var lean=.1
 var heap:MeshInstance3D
 var dust=0.

var sites={}                # By node. Only buildings that were hit.
var shells={}
var spills=[]
var charred:ShaderMaterial
var random=RandomNumberGenerator.new()

func _init(): random.seed=6151

# ---- What a round meets ----

# The first thing on a straight line. p is the place, site the building, tree the tree or rock.
func stop(g,from:Vector3,to:Vector3,heavy:bool) -> Dictionary:
 var met={"p":to,"out":Vector3.UP,"site":null,"tree":null}
 var way=from.direction_to(to)
 # Sights rest on the boxes round a building. The model itself may lie a little further in.
 var far=to+way*7.
 var reach=from.distance_to(to)
 var start=from
 var solids=g.impacts.solids
 for i in 5:
  var share=solids.cast(start,far)
  if share>=1.: break
  var p=start.lerp(far,share)
  var node=solids.owner[solids.struck] if solids.struck>=0 else null
  var site=site_of(g,node)
  var out=-way
  if site!=null:
   var into:Transform3D=node.global_transform.affine_inverse()
   var exact=shell(node.mesh).intersect_segment(into*start,into*far)
   if exact.is_empty():
    start=p+way*.05
    continue
   p=node.global_transform*exact.position
   out=(node.global_basis*exact.normal).normalized()
   if out.dot(way)>0.: out=-out
  if from.distance_to(p)>reach+.1 and p.y<g.atmosphere.ground_at(Vector2(p.x,p.z))+.25: break
  met.p=p
  met.out=out
  met.site=site
  met.thing=node
  met.hard=true
  break
 var car:Dictionary=g.townsfolk.along(from,met.p)
 if not car.is_empty():
  met.p=car.p
  met.out=-way
  met.site=null
  met.erase("thing")
  met.car=car.car
  met.hard=true
 var tree=g.forest.along(g,from,met.p,heavy)
 if not tree.is_empty():
  met.p=from.lerp(met.p,tree[0])
  met.out=-way
  met.site=null
  met.erase("car")
  met.hard=true
  met.tree=tree[1]
 return met

func shell(mesh:Mesh) -> TriangleMesh:
 if not shells.has(mesh): shells[mesh]=mesh.generate_triangle_mesh()
 return shells[mesh]

# Learn every building while the game loads. Asking for the shape of a model later makes the
# game wait for the graphics chip.
func learn(g):
 for node in g.impacts.solids.owner:
  if node is MeshInstance3D and node.mesh!=null: shell(node.mesh)

# One cannon or rifle round.
func nick(g,met:Dictionary,way:Vector3,power=1.):
 if met.tree!=null:
  g.forest.chip(g,met.tree,power,way)
  for i in 4: g.weapons.puff(met.p-way*.1,-way*random.randf_range(.5,2.)+g.weapons.scatter(1.2,1.4),Color(.36,.27,.17,.8),.5,.05,.12,6.)
  return
 if met.get("car")!=null:
  # The driver does not wait for a second round.
  if met.car in g.townsfolk.cars: g.rides.pierce(g,g.rides.forsake(g,met.car),met.p,power)
  for i in 2: g.weapons.puff(met.p-way*.05,-way*random.randf_range(1.,3.)+g.weapons.scatter(1.5,1.5),Color(6.,3.4,1.,.9),.14,.045,0.,7.)
  return
 if met.site==null and met.get("thing")!=null:
  var ride=g.rides.of_node(met.thing)
  if ride!=null:
   g.rides.pierce(g,ride,met.p,power)
   for i in 2: g.weapons.puff(met.p-way*.05,-way*random.randf_range(1.,3.)+g.weapons.scatter(1.5,1.5),Color(6.,3.4,1.,.9),.14,.045,0.,7.)
  return
 if met.site==null or met.site.down or met.site.clock>=0.: return
 var site:Site=met.site
 mark(site,site.node.global_transform.affine_inverse()*met.p,-.6)
 site.harm+=NICK*power
 show_wounds(site)
 for i in 4: g.weapons.puff(met.p+met.out*.08,met.out*random.randf_range(.8,2.6)+g.weapons.scatter(1.1,.9),Color(.62,.56,.48,.6),.55,.07,.55,3.)
 if site.small and site.harm>=site.tough: collapse(g,site)

# Every building within reach of an explosion.
func blast(g,point:Vector3,radius:float,damage:float):
 var reach=radius*.8
 var solids=g.impacts.solids
 var found={}
 for id in solids.close_to(point,reach):
  var node=solids.owner[id]
  if node==null: continue
  var local:Vector3=solids.into[id]*point
  var h:Vector3=solids.half[id]
  var near=local.clamp(-h,h)
  var gap=local.distance_to(near)
  if gap<reach and (not found.has(node) or gap<found[node][0]): found[node]=[gap,solids.into[id].affine_inverse()*near]
 for node in found:
  var site=site_of(g,node)
  if site==null: continue
  var amount:float=damage*g.hostiles.force(found[node][0]/reach)
  if found[node][0]>1.2 and str(node.get_meta("piece")).begins_with("fence"): amount*=.35
  hurt(g,site,found[node][1],radius*.66*lerpf(1.,.55,found[node][0]/reach),amount,found[node][0]<reach*.45)

# ---- Buildings ----

func site_of(g,node) -> Site:
 if node==null or not is_instance_valid(node) or not node.has_meta("piece"): return null
 if sites.has(node): return sites[node]
 var solids=g.impacts.solids
 var site=Site.new()
 site.node=node
 var high=-INF
 for id in solids.owner.size():
  if solids.owner[id]!=node: continue
  site.ids.append(id)
  high=maxf(high,solids.rise[id])
 if site.ids.is_empty(): return null
 for box in node.mesh.get_meta("blocks") if node.mesh.has_meta("blocks") else [node.mesh.get_aabb()]: site.box=site.box.merge(box) if site.box.has_volume() else box
 var key:String=node.get_meta("piece")
 var middle:Vector3=node.global_transform*site.box.get_center()
 var volume=site.box.size.x*site.box.size.z*maxf(1.,high-g.atmosphere.ground_at(Vector2(middle.x,middle.z)))
 site.small=volume<SMALL and (key.contains(" ") or key in FALLS)
 if site.small:
  # Nothing may be left hanging in the air.
  for id in solids.close_to(middle,maxf(site.box.size.x,site.box.size.z)*.45):
   if solids.owner[id]!=node and solids.base[id]>high-1.5 and solids.middle[id].y>high-1.: site.small=false
 site.tough=clampf(volume/30.,6.,40.) if site.small else maxf(30.,volume/28.)
 if key.begins_with("fence"):
  # Sheets on poles. One rocket opens a gap, and nothing rests on them.
  site.small=true
  site.tough=2.5
 elif key in ["board","banner"]:
  site.small=true
  site.tough=3.
 sites[node]=site
 return site

func hurt(g,site:Site,at:Vector3,reach:float,amount:float,direct:bool):
 if site.down or site.clock>=0.: return
 mark(site,site.node.global_transform.affine_inverse()*at,reach)
 site.harm+=amount
 show_wounds(site)
 if site.small and site.harm>=site.tough:
  collapse(g,site)
  return
 if not direct: return
 burn(g,site,at)
 spill(g,site,at)

# Hits close together make one larger wound.
func mark(site:Site,at:Vector3,reach:float):
 var nearest=-1
 var least=INF
 for i in site.wounds.size():
  var w=site.wounds[i]
  if w.w*reach<0.: continue
  var gap=Vector3(w.x,w.y,w.z).distance_to(at)
  if gap<least:
   least=gap
   nearest=i
 if nearest<0 or least>maxf(absf(reach),absf(site.wounds[nearest].w))*.5:
  if site.wounds.size()<WOUNDS:
   site.wounds.append(Vector4(at.x,at.y,at.z,reach))
   return
  # Bullet marks make room for holes.
  for i in site.wounds.size():
   if site.wounds[i].w<0. and reach>0.:
    site.wounds[i]=Vector4(at.x,at.y,at.z,reach)
    return
  if nearest<0: return
 var w=site.wounds[nearest]
 var large=minf(3.9 if reach>0. else 2.4,sqrt(w.w*w.w+reach*reach*(.35 if reach>0. else .12)))
 var p=Vector3(w.x,w.y,w.z).lerp(at,.25 if least<absf(w.w) else 0.)
 site.wounds[nearest]=Vector4(p.x,p.y,p.z,large*signf(reach))

func show_wounds(site:Site):
 if site.mats.is_empty():
  # Materials of its own, with the same shaders and pictures.
  if site.node.material_override:
   site.mats.append(site.node.material_override.duplicate())
   site.node.material_override=site.mats[0]
   # The sheet pasted on a board is torn with it.
   for part in site.node.get_children():
    if not part.has_meta("sheet"): continue
    part.material_override=part.material_override.duplicate()
    site.mats.append(part.material_override)
  else:
   for i in site.node.mesh.get_surface_count():
    site.mats.append(site.node.get_surface_override_material(i).duplicate())
    site.node.set_surface_override_material(i,site.mats[i])
 var list=PackedVector4Array(site.wounds)
 list.resize(WOUNDS)
 for mat in site.mats:
  mat.set_shader_parameter("wounds",list)
  mat.set_shader_parameter("wound_count",site.wounds.size())
  mat.set_shader_parameter("wrecked",clampf(site.harm/site.tough*1.1-.15,0.,1.))

func burn(g,site:Site,at:Vector3):
 if random.randf()>.6*(1.-g.weather.intensity*.8): return
 var out:Vector3=(at-site.node.global_position).slide(Vector3.UP).normalized()
 var fire=g.blaze.kindle(g,at+out*.35-Vector3.UP*.4,random.randf_range(.9,1.4),random.randf_range(13.,24.),g.blaze.LASTING)
 if fire==null: return
 fire.site=site
 # Held off the wall, or it would bleach the soot.
 if fire.light: fire.light.position=at+out*2.6+Vector3.UP*.5

# Fire in the grass reaches the foot of a wall.
func singe(g,p:Vector3):
 if random.randf()>.35: return
 var solids=g.impacts.solids
 for id in solids.close_to(p,1.6):
  var site=site_of(g,solids.owner[id])
  if site==null or site.down or site.heat>0.: continue
  hurt(g,site,p,1.4,1.5,false)
  burn(g,site,p)
  return

# A heap of what was blown out lies at the foot of the wall.
func spill(g,site:Site,at:Vector3):
 var out:Vector3=(at-site.node.global_position).slide(Vector3.UP).normalized()
 var p=at+out*.5
 var floor:float=g.atmosphere.ground_at(Vector2(p.x,p.z))
 if floor<.4 or at.y-floor<.8: return
 for other in spills: if Vector2(other.position.x-p.x,other.position.z-p.z).length()<1.7: return
 var heap=Landmarks.piece(self,"spill",Vector3(p.x,floor,p.z),random.randf()*TAU,Vector3.ONE*random.randf_range(.75,1.15))
 heap.set_instance_shader_parameter("cladding",tone(site))
 spills.append(heap)
 if spills.size()>SPILLS: spills.pop_front().queue_free()

func tone(site:Site) -> Color:
 var own=site.node.get_instance_shader_parameter("cladding")
 return own if own is Color else Color("8a8375",Trim.PLANKS/16.)

# ---- Coming down ----

func collapse(g,site:Site):
 var node=site.node
 site.clock=0.
 site.from=node.transform
 var middle:Vector3=node.global_transform*site.box.get_center()
 var flat=Vector2(middle.x,middle.z)
 var reach=Vector2(site.box.size.x,site.box.size.z).length()*.5
 var floor:float=g.atmosphere.ground_at(flat)
 for id in site.ids: g.impacts.solids.remove(id)
 # A banner only hangs on its wall. The wall stays.
 if node.get_meta("piece")!="banner": for town in [g.citadel,g.full_world.district]+g.full_world.network.towns: if town.center.distance_to(flat)<170.: town.clear(flat)
 # Tall things go over, the rest sinks into itself.
 var key:String=node.get_meta("piece")
 var slender=site.box.size.y>1.5*maxf(site.box.size.x,site.box.size.z) or key=="board"
 var way=Vector3.ZERO
 for w in site.wounds: if w.w>0.: way-=(node.global_basis*Vector3(w.x,0.,w.z)).normalized()
 if way.length()<.1: way=Vector3.RIGHT.rotated(Vector3.UP,random.randf()*TAU)
 if key=="board": way=node.global_basis.z*(1. if way.dot(node.global_basis.z)>0. else -1.)
 site.axis=(node.get_parent().global_basis.inverse()*Vector3.UP.cross(way.normalized())).normalized()
 site.lean=1.35 if slender else random.randf_range(.08,.16)
 g.weapons.sound("blast",-7.)
 g.weapons.front(Vector3(middle.x,floor+.2,middle.z))
 g.weapons.bang.emit(middle,95.)
 g.weapons.debris(middle,26,floor)
 g.haptics.pulse(g,clampf(1.-g.player.position.distance_to(middle)/60.,0.,.8),.4)
 g.townsfolk.evacuate(g,flat,reach)
 if g.impacts.landed and Vector2(g.craft.position.x,g.craft.position.z).distance_to(flat)<reach and g.craft.position.y>middle.y: g.impacts.take_off(g)
 if floor<.3:
  g.atmosphere.waves.splash(Vector3(middle.x,0.,middle.z),1.)
  return
 if key in ["board","banner"]:
  g.sway.fallen(g,node)
  return
 var light=key in FALLS and not key in ["lockhouse","ranger","gatehouse","joglo","casita","casita_blue","casita_rose","taqueria","tiendita"] or key.begins_with("hall")
 site.heap=Landmarks.piece(self,"rubble_light" if light else ["rubble","rubble_b"][sites.size()%2],Vector3(middle.x,floor,middle.z),node.global_rotation.y)
 site.heap.set_instance_shader_parameter("cladding",tone(site))
 site.heap.material_override=ashes()
 site.heap.hide()
 var size=Vector3(site.box.size.x/10.,clampf((site.box.size.x+site.box.size.z)*site.box.size.y/110.,.45,1.25),maxf(.14,site.box.size.z/10.))
 var tall:AABB=site.heap.mesh.get_aabb()
 g.impacts.solids.add(Transform3D(Basis(Vector3.UP,node.global_rotation.y),site.heap.position),AABB(Vector3(-4.2*size.x,-1.,-4.2*size.z),Vector3(8.4*size.x,1.+minf(.9,tall.end.y*.35)*size.y,8.4*size.z)),false,null)
 site.heap.set_meta("size",size)
 # What is left of the timber goes on burning.
 if site.glow>.1 or random.randf()<.5*(1.-g.weather.intensity):
  for i in 2:
   var p=middle+Vector3(random.randf_range(-.3,.3)*site.box.size.x,0.,random.randf_range(-.3,.3)*site.box.size.z)
   g.blaze.kindle(g,Vector3(p.x,floor+.5,p.z),random.randf_range(.9,1.5),random.randf_range(14.,24.),g.blaze.LASTING)
 for fire in g.blaze.fires: if fire.site==site: fire.life=minf(fire.life,fire.age+.4)

func ashes() -> ShaderMaterial:
 if charred==null:
  charred=Mason.coats()[1].duplicate()
  charred.set_shader_parameter("wrecked",1.)
 return charred

func fallen(p:Vector2) -> bool:
 for site in sites.values():
  if site.clock<0. and not site.down: continue
  var middle:Vector3=site.node.global_position
  if Vector2(middle.x,middle.z).distance_to(p)<maxf(site.box.size.x,site.box.size.z)*.5: return true
 return false

func advance(g,dt:float):
 for site:Site in sites.values():
  if site.down or site.mats.is_empty(): continue
  if site.clock>=0.:
   topple(g,site,dt)
   continue
  if site.heat>0. and site.small:
   site.harm+=dt*.30*site.heat
   if site.harm>=site.tough: collapse(g,site)
  if absf(site.glow-site.heat)>.05 or (site.heat==0. and site.glow>0.):
   site.glow=site.heat
   for mat in site.mats: mat.set_shader_parameter("burning",site.glow)
  site.heat=0.

func topple(g,site:Site,dt:float):
 site.clock+=dt
 var k=minf(1.,site.clock/FALL)
 var size=site.box.size
 var drop:float=(size.y+.6)*(k*k)*(.55 if site.lean>1. else 1.)
 var turn=Basis(site.axis,site.lean*k*k)
 site.node.transform=Transform3D(turn*site.from.basis,site.from.origin-Vector3.UP*drop)
 for mat in site.mats: mat.set_shader_parameter("crumple",smoothstep(.05,.9,k))
 var middle:Vector3=site.node.get_parent().global_transform*(site.from*site.box.get_center())
 var floor:float=g.atmosphere.ground_at(Vector2(middle.x,middle.z))
 site.dust+=dt*lerpf(95.,40.,k)
 while site.dust>=1.:
  site.dust-=1.
  var edge=Vector3(random.randf_range(-.5,.5)*size.x,0.,random.randf_range(-.5,.5)*size.z)
  if random.randf()<.5: edge.x=signf(edge.x)*size.x*.5
  else: edge.z=signf(edge.z)*size.z*.5
  edge=site.node.get_parent().global_basis*(site.from.basis*edge)
  g.weapons.puff(Vector3(middle.x,floor+random.randf_range(.3,1.5),middle.z)+edge,edge.normalized()*random.randf_range(1.,4.5)+Vector3.UP*random.randf_range(.5,2.6),Color(.43,.38,.32,1.)*random.randf_range(.8,1.1)*Color(1.,1.,1.,.36),random.randf_range(1.6,3.4),1.6,random.randf_range(1.8,3.2),.1)
 if site.heap!=null:
  var grown=smoothstep(.30,.95,k)
  site.heap.visible=grown>0.
  site.heap.scale=site.heap.get_meta("size")*Vector3(.8+.2*grown,maxf(.05,grown),.8+.2*grown)
 if k>=1.:
  site.down=true
  site.node.hide()
  site.node.transform=site.from
