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

const Crowns=preload("res://flora/crowns.gd")
const SPANS=[17.8,12.5,16.,15.,14.,18.]
const TREE_COUNT=6
var improved=false
const PALM=1
var alternate=[]

# Preserve both survey variants so a zoom comparison changes only rendering.
func swap_variant():
 for entry in alternate:
  var node=entry[0]
  var mesh=node.multimesh.mesh
  var material=node.material_override
  node.multimesh.mesh=entry[1]
  node.material_override=entry[2]
  entry[1]=mesh
  entry[2]=material
 improved=not improved

var render_nodes=[]
# Adjacent meshes share the same transition. Outside both ends the tier is opaque.
const TREES=[Vector4(-2,-1,20,33),Vector4(20,33,49,69),Vector4(49,69,135,173),Vector4(135,173,5000,5100)]
const SHRUBS=[Vector4(-2,-1,17,25),Vector4(17,25,33,43),Vector4(33,43,55,71)]
const STEP=3.

var tree_nodes=[]
var pinned=Vector3.INF

var distant=[]
var shade=SurfaceTool.new()
var shade_index=0
var patches=FastNoiseLite.new()

func setup_renderer(legacy=false):
 improved=false
 patches.frequency=.014
 shade.begin(Mesh.PRIMITIVE_TRIANGLES)
 rng.seed=4235
 add_child(colliders)
 var leaves=ShaderMaterial.new()
 leaves.shader=preload("res://flora/leaf.gdshader")
 for species in TREE_COUNT+3:
  var tree=species<TREE_COUNT
  distant.append([])
  for tier in (4 if tree else 3):
   var node=MultiMeshInstance3D.new()
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   var m=MultiMesh.new()
   m.transform_format=MultiMesh.TRANSFORM_3D
   m.use_colors=true
   m.use_custom_data=true
   if tree and tier<2:
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://flora/sprays.gdshader")
    mat.set_shader_parameter("spray",load("res://flora/spray%d.res"%species))
    mat.set_shader_parameter("leaf_tint",[Vector3(.94,1.,.87),Vector3(.9,.95,.95),Vector3(.79,.91,1.),Vector3.ONE,Vector3(.68,.84,.93),Vector3(.92,1.,.88)][species])
    mat.set_shader_parameter("pigment",preload("res://materials/botany/BaseColor.png"))
    mat.set_shader_parameter("relief",preload("res://materials/botany/Normal.png"))
    mat.set_shader_parameter("orm",preload("res://materials/botany/ORM.png"))
    m.mesh=load("res://flora/branch%d_%d.res"%[species,tier])
    mat.set_shader_parameter("height",m.mesh.get_aabb().size.y)
    node.material_override=mat
   elif tree:
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://flora/crown.gdshader")
    mat.set_shader_parameter("atlas",load("res://flora/crown%d.png"%species))
    mat.set_shader_parameter("billboard",tier==3)
    mat.set_shader_parameter("span",SPANS[species])
    node.material_override=mat
    m.mesh=Crowns.mesh(species,1 if tier==2 else tier,SPANS[species])
   else:
    m.mesh=load("res://flora/plant%d_%d.res"%[species-TREE_COUNT+2,tier])
    node.material_override=leaves.duplicate()
   node.material_override.set_shader_parameter("lod_band",TREES[tier] if tree else SHRUBS[tier])
   if species==PALM and tier<3:
    var palm=tree_nodes[PALM*2].material_override.duplicate() if tier>0 else node.material_override.duplicate()
    var mesh=m.mesh if tier==0 else (preload("res://flora/palm_mid.res") if tier==1 else preload("res://flora/palm_far.res"))
    palm.set_shader_parameter("leaf_tint",Vector3(.60,.76,.88))
    palm.set_shader_parameter("height",11.65655)
    palm.set_shader_parameter("lod_band",TREES[tier])
    if tier>0: palm.set_shader_parameter("spray",preload("res://flora/palm_rank.res"))
    else: palm.set_shader_parameter("palm_blade",true)
    alternate.append([node,mesh,palm])
   elif tree and tier==2:
    var crown=node.material_override.duplicate()
    crown.set_shader_parameter("cap_start",.22)
    alternate.append([node,m.mesh,crown])
   render_nodes.append(node)
   if tree and tier<2: tree_nodes.append(node)
   node.multimesh=m
   add_child(node)
   batches.append(m)
 if not legacy: swap_variant()

func setup(world,center:Vector2,legacy=false):
 setup_renderer(legacy)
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
     # Preserve the build 36 random stream so both runs have identical trees.
     if y>=38.: rng.randf()
     var range_m=p.distance_to(center)
     for skip in 3: rng.randf()
     var species=choose(p,y,rng.randf())
     var factor=rng.randf_range(.63,1.13)
     var item=plant(p,y,species,factor)
     var warmth=rng.randf_range(.76,1.18)
     var brightness=rng.randf_range(.65,1.02)
     item[1]=Color(warmth*brightness,brightness,(1.78-warmth)*brightness)
     item[0].basis.y*=rng.randf_range(.82,1.19)
     if range_m<145.: contact(world,p,[4.8,2.5,2.3,3.1,4.6,4.4][species]*factor)
     if range_m>300: distant[species].append(item)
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
   active.append(plant(p,world.height_at(p),rng.randi_range(TREE_COUNT,TREE_COUNT+2),rng.randf_range(.7,1.3)))
 grid.clear()
 if shade_index:
  var shadows=MeshInstance3D.new()
  shadows.mesh=shade.commit()
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.cull_mode=BaseMaterial3D.CULL_DISABLED
  shadows.material_override=mat
  shadows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(shadows)

func choose(p:Vector2,y:float,roll:float) -> int:
 var patch=patches.get_noise_2dv(p)
 if y<38.: return 1 if roll<.68 else 0 if roll<.86 else 5
 if roll<.045: return 1
 if patch>.21: return 2 if roll<.74 else 3
 if patch<-.2: return 4 if roll<.64 else 0
 if roll<.29: return 0
 if roll<.48: return 3
 if roll<.63: return 4
 if roll<.79: return 2
 return 5

# Soft terrain-conforming canopy shade. No additional shadow-map pass.
func contact(world,p:Vector2,r:float):
 for ring in [0.,.3,.72,1.]:
  for i in 10:
   var offset=Vector2.from_angle(TAU*i/10.)*r*ring
   var q=p+offset+Vector2(.42,-.30)*r*ring
   shade.set_color(Color(.009,.017,.012,.55*pow(1.-ring,1.15)))
   shade.add_vertex(Vector3(q.x,world.height_at(q)+.075,q.y))
 for ring in 3:
  for i in 10:
   var a=shade_index+ring*10+i
   var b=shade_index+ring*10+(i+1)%10
   for j in [a,b,b+10,a,b+10,a+10]: shade.add_index(j)
 shade_index+=40

func plant(p,y,s,scale_factor):
 var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale_factor)
 var tint=rng.randf_range(.72,1.16)
 return [Transform3D(basis,Vector3(p.x,y-.08,p.y)),Color(tint,tint,.84*tint),s,-1]

static func lod(previous:int,d:float,small:bool,mesh_tree=false) -> int:
 var edges=[21.,38.,63.] if small else ([27.27,59.09,154.] if mesh_tree else [36.,78.,154.])
 var tier=maxi(0,previous)
 var margin=0. if previous<0 else (3. if small else 6.)
 while tier<3 and d>edges[tier]+(margin/1.32 if mesh_tree and tier<2 else margin): tier+=1
 while tier>0 and d<edges[tier-1]-(margin/1.32 if mesh_tree and tier<3 else margin): tier-=1
 return tier

# Submit the next tier early. Camera travel inside STEP cannot expose an
# unsubmitted mesh. The vertex shader updates coverage every rendered frame.
static func resident(band:Vector4,d:float) -> bool:
 return d>=band.x-STEP and d<=band.w+STEP

func refresh(eye:Vector3,force=false,streaming=false):
 if not force and last.distance_squared_to(eye)<STEP*STEP: return
 last=eye
 var buckets=[]
 for m in batches: buckets.append([])
 for item in active:
  var s=item[2]
  var distance=eye.distance_to(item[0].origin)+lod_offset(item)
  var small=s>=TREE_COUNT
  var base=4*TREE_COUNT+(s-TREE_COUNT)*3 if small else s*4
  if item[0].origin==pinned:
   buckets[base].append(item)
  else:
   var bands=SHRUBS if small else TREES
   for tier in (3 if streaming else bands.size()):
    if resident(bands[tier],distance): buckets[base+tier].append(item)
 for i in batches.size():
  if streaming and i<TREE_COUNT*4 and i%4==3: continue
  var m=batches[i]
  var fixed=distant[i/4] if i<TREE_COUNT*4 and i%4==3 else []
  var n=fixed.size()+buckets[i].size()
  if m.instance_count<n:
   m.instance_count=n+32
   for j in fixed.size(): write(m,j,fixed[j])
  m.visible_instance_count=n
  for j in buckets[i].size(): write(m,fixed.size()+j,buckets[i][j])

# A rooted tidal crown is only a fraction of the survey tree's height.
# Its 30 m bias keeps branch meshes close and preserves the transition widths.
static func lod_offset(item) -> float:
 return 30. if item[2]==0 and item[0].basis.y.length()<.3 else 0.

func write(m,j,item):
 m.set_instance_transform(j,item[0])
 m.set_instance_color(j,item[1])
 m.set_instance_custom_data(j,Color(float(item[0].origin==pinned),lod_offset(item)/30.,0.))
