extends Node3D

# One fixed survey block. Only plants within reach of the camera path need LOD updates.
var active=[]
var batches=[]
var last=Vector3.INF
var grid={}
var rng=RandomNumberGenerator.new()
var colliders=StaticBody3D.new()

func accept(p:Vector2,r:float) -> bool:
 # Variable-radius Poisson rejection. Both biomes keep their exclusion distance.
 var key=Vector2i((p/10.).floor())
 for z in range(key.y-1,key.y+2):
  for x in range(key.x-1,key.x+2):
   for other in grid.get(Vector2i(x,z),[]):
    if p.distance_to(other[0])<maxf(r,other[1]): return false
 if not grid.has(key): grid[key]=[]
 grid[key].append([p,r])
 return true

func setup(world,center:Vector2):
 rng.seed=4235
 add_child(colliders)
 var leaves=ShaderMaterial.new()
 leaves.shader=preload("res://flora/leaf.gdshader")
 for species in 5:
  for tier in (4 if species<2 else 3):
   var node=MultiMeshInstance3D.new()
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   var m=MultiMesh.new()
   m.transform_format=MultiMesh.TRANSFORM_3D
   m.use_colors=true
   if tier==3:
    var card=QuadMesh.new()
    card.size=Vector2.ONE*[18.,12.][species]
    card.center_offset=Vector3.UP*card.size.y*.5
    m.mesh=card
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://flora/card.gdshader")
    mat.set_shader_parameter("crown",load("res://flora/card%d.png"%species))
    node.material_override=mat
   else:
    m.mesh=load("res://flora/plant%d_%d.res"%[species,tier])
    node.material_override=leaves
   node.multimesh=m
   add_child(node)
   batches.append(m)
 var fixed=[[],[]]
 var focus=Vector2i(((center-world.ORIGIN)/(world.CELL*world.TILE)).floor())
 for key in world.tiles:
  var delta=(key-focus).abs()
  if maxi(delta.x,delta.y)>1: continue
  for child in world.tiles[key].get_children():
   if child is MultiMeshInstance3D: child.hide()
  for j in world.TILE:
   for i in world.TILE:
    var cell=key*world.TILE+Vector2i(i,j)
    var cover=world.network.density[cell.y*world.SIZE.x+cell.x]
    if cover<22: continue
    for attempt in ceili(cover/25.):
     var p=world.ORIGIN+(Vector2(cell)+Vector2(rng.randf(),rng.randf()))*world.CELL
     var y=world.height_at(p)
     if y<3. or not accept(p,7.2 if y<65 else 9.): continue
     var species=int(y<38 or rng.randf()<.12)
     var range_m=p.distance_to(center)
     var item=plant(p,y,species,rng.randf_range(.66,1.04))
     if range_m>230: fixed[species].append(item)
     else: active.append(item)
     if range_m>108: continue
     var shape=CollisionShape3D.new()
     shape.shape=CapsuleShape3D.new()
     shape.shape.radius=.32
     shape.shape.height=5.
     shape.position=item[0].origin+Vector3.UP*2.5
     colliders.add_child(shape)
 # Understory uses a separate exclusion grid so it can grow below the canopy.
 grid.clear()
 for tree in active.duplicate():
  var base=tree[0].origin
  if Vector2(base.x,base.z).distance_to(center)>105: continue
  for i in 4:
   var p=Vector2(base.x,base.z)+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.,6.)
   var c=Vector2i(((p-world.ORIGIN)/world.CELL).floor())
   if world.network.density[c.y*world.SIZE.x+c.x]<30 or not accept(p,2.1): continue
   active.append(plant(p,world.height_at(p),rng.randi_range(2,4),rng.randf_range(.7,1.3)))
 grid.clear()
 distant=fixed

var distant=[[],[]]

func plant(p,y,s,scale_factor):
 var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale_factor)
 var tint=rng.randf_range(.72,1.16)
 return [Transform3D(basis,Vector3(p.x,y-.08,p.y)),Color(tint,tint,.84*tint),s,-1]

static func lod(previous:int,d:float,small:bool) -> int:
 var edges=[21.,38.,63.] if small else [36.,78.,154.]
 var tier=maxi(0,previous)
 var margin=0. if previous<0 else (3. if small else 6.)
 while tier<3 and d>edges[tier]+margin: tier+=1
 while tier>0 and d<edges[tier-1]-margin: tier-=1
 return tier

func refresh(eye:Vector3,force=false):
 if not force and last.distance_squared_to(eye)<9.: return
 last=eye
 var buckets=[]
 for m in batches: buckets.append([])
 for item in active:
  var s=item[2]
  var tier=lod(item[3],eye.distance_to(item[0].origin),s>=2)
  item[3]=tier
  if s>=2 and tier==3: continue
  buckets[s*4+tier if s<2 else 8+(s-2)*3+tier].append(item)
 for i in batches.size():
  var m=batches[i]
  var fixed=distant[i/4] if i==3 or i==7 else []
  var n=fixed.size()+buckets[i].size()
  if m.instance_count<n:
   m.instance_count=n+32
   for j in fixed.size(): write(m,j,fixed[j])
  m.visible_instance_count=n
  for j in buckets[i].size(): write(m,fixed.size()+j,buckets[i][j])

func write(m,j,item):
 m.set_instance_transform(j,item[0])
 m.set_instance_color(j,item[1])
