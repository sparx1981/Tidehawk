extends Node3D

# All plants of the island. Trees stand in grove.dat, planted once by tools/flora/plant.gd.
# Close by each 40 m square draws real models. Their leaf cards fold together with distance,
# so nothing swaps in view. Further out one picture stands for each tree, and the two fade
# into each other over a long band. Bushes, ferns and tall grass grow around the player.
const Garden=preload("res://flora/garden.gd")
const Ecology=preload("res://flora/ecology.gd")
const Zones=preload("res://world_zones.gd")
const Soil=preload("res://land/soil.gd")
enum { COAST, DELTA, FARM, DRY, RAINFOREST, RIDGE, TOWN }
const PALM=Garden.COCONUT
const TREE_COUNT=Garden.TREES
const SPANS=Garden.SPANS
const SIDE=40.
const BLOCK=2               # Squares along each side of a far block.
const RECORD=10             # Bytes for one tree in grove.dat.
const BAND=Vector2(64.,94.)
# By quality level: distance of full detail, scale of every other near distance, and the far limit.
const LEVELS=[[13.,.60,360.],[18.,.80,540.],[25.,1.,800.],[46.,1.4,1050.]]
const SHADE=256             # Metres and pixels of the canopy shade map.

var anchors={}              # Plants placed by other code, by square.
var sectors={}              # Plants close enough to touch, by square: [pose, tint, species, 0].
var near={}                 # Nodes of each square.
var blocks={}               # Far pictures, by block.
var grove={}                # Where each square starts in the list of trees, and how many.
var trees=PackedByteArray()
var regions=PackedByteArray()
var region_at=Vector2.ZERO
var region_cell=1.
var region_size=Vector2i.ONE
var pending=[]
var waiting=[]
var growing=[]              # Squares that still need bushes (0) or grass (1).
var turn=0
# Planting a square takes several milliseconds, so it is spread over frames.
const SHARE=1500            # Microseconds of a frame for planting.
signal more
var deadline=0              # When the work of this frame ends. 0 is never.
var digging=null            # The square whose bushes or grass are on their way.
var focus=Vector2i(-9999,-9999)
var watched=Vector3.INF
var searched=Vector2.INF
var parted=0.
var level=2
var full=30.
var spread_scale=1.
var limit=800.
var materials=[]
var afar:ShaderMaterial
var card:QuadMesh
var mirrored:ShaderMaterial  # Far pictures at any distance, for reflections in the water.
var shading:ShaderMaterial   # The same pictures held up to the sun, for shadows.
var spare=[]
var patches=FastNoiseLite.new()
var slow=FastNoiseLite.new()    # Which kind of wood stands where, see ecology.gd.
var ground_materials=[]
var shadow_map=Image.create(SHADE,SHADE,false,Image.FORMAT_RGBA8)
var shadow_texture=ImageTexture.create_from_image(shadow_map)
var shade_dirty=true
var shade_job={}
var stamps=[]
var scars=[]               # Burnt ground, shared with meadow.gd.
var downed={}              # Trees knocked over this session, by position.
var falling=[]
var chips={}               # Rounds that trunks have taken, by position.
var rng=RandomNumberGenerator.new()

func prepare():
 patches.frequency=.014
 slow.seed=41
 slow.frequency=.0036
 slow.fractal_octaves=2
 var packed=FileAccess.open_compressed("res://flora/grove.dat",FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
 if packed!=null:
  for i in packed.get_32():
   var key=Vector2i(packed.get_16(),packed.get_16())-Vector2i(1000,1000)
   grove[key]=Vector2i(packed.get_32(),packed.get_16())
  trees=packed.get_buffer(packed.get_32())
 for r in range(1,11):
  var img=Image.create(2*r+1,2*r+1,false,Image.FORMAT_RGBA8)
  for j in img.get_height():
   for i in img.get_width():
    img.set_pixel(i,j,Color(0.,0.,0.,.50*(1.-smoothstep(r*.25,r+.5,Vector2(i-r,j-r).length()))))
  stamps.append(img)
 for s in Garden.NAMES.size():
  var mat=ShaderMaterial.new()
  if s>=Garden.ROCKS:
   mat.shader=preload("res://flora/boulder.gdshader")
   mat.set_shader_parameter("soil_color",preload("res://land/soil_color.webp"))
   mat.set_shader_parameter("soil_bump",preload("res://land/soil_bump.webp"))
  else:
   mat.shader=preload("res://flora/leafy.gdshader")
   mat.set_shader_parameter("leaf",load("res://flora/plants/%s_leaf.webp"%Garden.NAMES[s]))
   if s<Garden.BARK.size():
    mat.set_shader_parameter("bark",load("res://flora/plants/%s_bark.webp"%Garden.BARK[s]))
    mat.set_shader_parameter("bark_gain",Garden.BARK_GAIN[s])
   mat.set_shader_parameter("swell",Garden.SWELL[s])
   mat.set_shader_parameter("tall",SPANS[s])
   if s<TREE_COUNT: mat.set_shader_parameter("band",BAND)
  mat.set_shader_parameter("wear",preload("res://wear.png"))
  materials.append(mat)
 afar=ShaderMaterial.new()
 afar.shader=preload("res://flora/afar.gdshader")
 afar.set_shader_parameter("wear",preload("res://wear.png"))
 afar.set_shader_parameter("color_views",preload("res://flora/plants/far_color.webp"))
 afar.set_shader_parameter("facing_views",preload("res://flora/plants/far_normal.webp"))
 afar.set_shader_parameter("frames",PackedVector2Array(Garden.FRAMES))
 mirrored=afar.duplicate()
 mirrored.set_shader_parameter("band",Vector2(-2.,-1.))
 mirrored.set_shader_parameter("limit",420.)
 shading=ShaderMaterial.new()
 shading.shader=preload("res://flora/cast.gdshader")
 shading.set_shader_parameter("color_views",preload("res://flora/plants/far_color.webp"))
 shading.set_shader_parameter("frames",PackedVector2Array(Garden.FRAMES))
 card=QuadMesh.new()
 card.size=Vector2.ONE*2.
 set_level(level)

# Low, medium, high or ultra. See flight_settings.gd.
func set_level(value:int):
 level=value
 full=LEVELS[value][0]
 spread_scale=LEVELS[value][1]
 limit=LEVELS[value][2]
 for s in materials.size():
  var m=materials[s]
  if s<TREE_COUNT:
   m.set_shader_parameter("full",full)
   m.set_shader_parameter("band",BAND*spread_scale)
  elif s>=Garden.ROCKS: m.set_shader_parameter("edge",Vector2(120.,170.)*spread_scale)
  else:
   m.set_shader_parameter("full",full*.62)
   m.set_shader_parameter("edge",reach_of(s))
 if afar!=null:
  afar.set_shader_parameter("band",BAND*spread_scale)
  afar.set_shader_parameter("limit",limit)
 for m in ground_materials: m.set_shader_parameter("forest_limit",Vector2(limit*.84,limit*.98))
 watched=Vector3.INF
 focus=Vector2i(-9999,-9999)
 searched=Vector2.INF

# Part the leaves between the camera and the player. A size of 0 closes them.
func part(p:Vector3,size:float):
 if size<=0. and parted<=0.: return
 parted=size
 for s in Garden.ROCKS: materials[s].set_shader_parameter("watched",Vector4(p.x,p.y,p.z,size))

# Where a low plant shrinks into the ground.
func reach_of(s:int) -> Vector2:
 if s==Garden.TUFT: return Vector2(74.,112.)*spread_scale
 return Vector2(48.,80.)*spread_scale*(1.2 if SPANS[s]>1.6 else 1.)

func bind_ground(material):
 material.set_shader_parameter("canopy_shade",shadow_texture)
 material.set_shader_parameter("canopy_span",float(SHADE))
 ground_materials.append(material)

# ---- Landscapes ----

func survey(w):
 regions=FileAccess.get_file_as_bytes("res://regions.u8")
 region_at=w.ORIGIN
 region_cell=w.CELL
 region_size=w.SIZE

func biome(p:Vector2,y:float,moisture:float) -> int:
 if p.y>-218. and p.x< -30.:
  if p.y< -65. and y<2.: return DELTA
  return COAST if y<1.45 else FARM
 # The noise frays the borders, as the ground does.
 var c=Vector2i(((p-region_at)/region_cell+Vector2(moisture,-moisture)*1.6).round())
 if not Rect2i(Vector2i.ZERO,region_size).has_point(c): return COAST
 var k=regions[c.y*region_size.x+c.x]
 return COAST if y<3. and not k in [DELTA,TOWN,RAINFOREST] else k

# ---- Reading the trees ----

func tag(item) -> Vector2i: return Vector2i((Vector2(item[0].origin.x,item[0].origin.z)*4.).round())

func decode(key:Vector2i) -> Array:
 var items=anchors.get(key,[]).duplicate()
 var place=grove.get(key)
 if place!=null:
  var corner=Vector2(key)*SIDE
  # Whole slopes lean to a warmer or a deeper green, and some groups of trees are in flower.
  var mood:float=patches.get_noise_2dv(corner*.31+Vector2(77.,-40.))
  var wash=Color(1.+mood*.42,1.+mood*.10,1.-mood*.30)
  var blooms=.20 if patches.get_noise_2dv(corner*.55-Vector2(310.,90.))>.20 else .022
  for n in place.y:
   var i=(place.x+n)*RECORD
   var s=trees[i+6]
   var size=.3+trees[i+7]*.01
   var turn=trees[i+8]*TAU/256.
   var dye=trees[i+9]
   var at=Vector3(corner.x+trees.decode_u16(i)*SIDE/65535.,trees.decode_u16(i+4)*.0075-8.,corner.y+trees.decode_u16(i+2)*SIDE/65535.)
   var region=dye>>5
   var tint:Color=Ecology.leaf_tint(region,(dye&31)/31.,fposmod(turn*7.3,1.))
   tint.a=0.
   if region in [RAINFOREST,RIDGE,DELTA]: tint*=wash
   if region==RAINFOREST and s!=Garden.JACARANDA and not s in [Garden.COCONUT,Garden.ROYAL] and fposmod(turn*5.7,1.)<blooms: tint.a=.60
   if s>=Garden.ROCKS: tint=Color(Soil.ROCKS[region][0]).srgb_to_linear()*lerpf(.82,1.2,(dye&31)/31.)
   if s==Garden.JACARANDA: tint.a=[0.,0.,.5,0.,.05,0.,.94][region] if dye&31>11 else .03
   var tall=size*(.9+.2*fposmod(turn*3.1,1.))
   items.append([Transform3D(Basis(Vector3.UP,turn).scaled_local(Vector3(size,tall,size)),at),tint,s,0])
 if not downed.is_empty(): items=items.filter(func(item): return item[2]>=TREE_COUNT or not downed.has(tag(item)))
 return items

# Hand placed palms and tidal roots.
func anchor(base:Vector3,s:int,size:Vector3,yaw:float):
 var k=Vector2i((Vector2(base.x,base.z)/SIDE).floor())
 if not anchors.has(k): anchors[k]=[]
 var tint=Ecology.leaf_tint(DELTA if s==Garden.GNARLED else COAST,fposmod(yaw*1.7,1.),fposmod(yaw*2.9,1.))
 tint.a=0.
 anchors[k].append([Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),base),tint,s,0])

# Trunk radius and height above the ground, for blasts and collisions.
static func trunk(item) -> Vector2:
 var s:int=item[2]
 var wide:float=item[0].basis.x.length()
 var high:float=SPANS[s]*item[0].basis.y.length()
 if s>=Garden.ROCKS: return Vector2(1.05*wide,high*.9)
 return Vector2(Garden.TRUNKS[s]*wide,high*.93)

# Trees around a point. Boulders too, if wanted.
func trees_near(p:Vector2,reach:float,stones=false) -> Array:
 var found=[]
 var from=Vector2i(((p-Vector2.ONE*reach)/SIDE).floor())
 var to=Vector2i(((p+Vector2.ONE*reach)/SIDE).floor())
 for z in range(from.y,to.y+1):
  for x in range(from.x,to.x+1):
   for item in sectors.get(Vector2i(x,z),[]):
    if (item[2]<TREE_COUNT or stones and item[2]>=Garden.ROCKS) and Vector2(item[0].origin.x,item[0].origin.z).distance_squared_to(p)<reach*reach: found.append(item)
 return found

# ---- Where plants may stand ----

func clear_site(g,p:Vector2) -> bool:
 return clear_of(g,p,marks_near(g,Rect2(p,Vector2.ZERO))) and g.roof_at(p,4.).size.y==0.

# Roads, pads and other ground that stays open, close to an area. Each is a point and a squared distance.
func marks_near(g,area:Rect2) -> PackedVector3Array:
 var marks=PackedVector3Array()
 for pad in Zones.POSITIONS:
  # Mountain sites have a lookout, a gatehouse or a station beside the pad.
  var margin=11. if pad.z> -200. and pad.x< -30. else 24. if pad.z< -1400. and pad.x<3000. else 15.
  if area.grow(margin).has_point(Vector2(pad.x,pad.z)): marks.append(Vector3(pad.x,pad.z,margin*margin))
 for spot in [[g.MISTFALL_PICKUP,15.],[g.IRONCLAD_STAGING,13.],[g.citadel.center,170.],[g.FullWorld.PORT,120.]]:
  if area.grow(spot[1]).has_point(spot[0]): marks.append(Vector3(spot[0].x,spot[0].y,spot[1]*spot[1]))
 # A poster is no use behind a tree.
 for board in g.sway.boards:
  for m in board.clearing: if area.grow(8.).has_point(Vector2(m.x,m.y)): marks.append(m)
 var from=Vector2i(((area.position-Vector2.ONE*8.)/4.).floor())
 var to=Vector2i(((area.end+Vector2.ONE*8.)/4.).floor())
 for z in range(from.y,to.y+1):
  for x in range(from.x,to.x+1):
   for mark in g.meadow.roads.get(Vector2i(x,z),[]): marks.append(Vector3(mark.x,mark.y,mark.z+(8. if mark.z<4. else 20.)))
 return marks

func clear_of(g,p:Vector2,marks:PackedVector3Array,spare_room=0.) -> bool:
 if Rect2(-224,15,16,19).has_point(p) or Rect2(1050,-3356,194,164).has_point(p): return false
 for mark in marks:
  var dx=p.x-mark.x
  var dy=p.y-mark.y
  if dx*dx+dy*dy<mark.z-spare_room: return false
 return g.full_world.beaches.sand(p)<=.12 and not g.full_world.gorge.wet(p)

# Bushes and ferns (0) or tall grass (1) of one square. The same seed gives the same plants each time.
func undergrowth(g,key:Vector2i,kind:int) -> Array:
 var items=[]
 var w=g.full_world
 var corner=Vector2(key)*SIDE
 if not Zones.FOOTPRINT.intersects(Rect2(corner,Vector2.ONE*SIDE)): return items
 var middle=corner+Vector2.ONE*SIDE*.5
 if w.contains_detail(middle) and middle.x>=-30.: return items
 rng.seed=hash(Vector3i(key.x,key.y,kind))
 var region=biome(middle,g.atmosphere.ground_at(middle),patches.get_noise_2dv(middle))
 var marks=marks_near(g,Rect2(corner,Vector2.ONE*SIDE))
 var roofs={}
 for z in 4:
  for x in 4:
   if g.roof_at(corner+Vector2(x+.5,z+.5)*10.,7.).size.y>0.: roofs[Vector2i(x,z)]=true
 var list=[]
 for i in 3: list.append(Ecology.BUSHES[region][1][rng.randi()%Ecology.BUSHES[region][1].size()])
 var fresh=Color(Ecology.FRESH[region]).srgb_to_linear()
 var faded=Color(Ecology.FADED[region]).srgb_to_linear()
 var wood:Array=Ecology.stand(region,slow.get_noise_2dv(middle)*1.6)
 var pitch=3.2 if kind==0 else 2.5
 var chance:float=Ecology.BUSHES[region][0] if kind==0 else Ecology.TUFTS[region]*[.35,.7,1.,1.][level]
 var n=int(SIDE/pitch)
 for j in n:
  if deadline and Time.get_ticks_usec()>deadline:
   await more
   if digging!=key: return []
  for i in n:
   var roll=rng.randf()
   var p=corner+(Vector2(i,j)+Vector2(rng.randf(),rng.randf()))*SIDE/n
   var size=rng.randf()
   var turn=rng.randf()*TAU
   var pick=rng.randi()
   var swell=patches.get_noise_2dv(p*(1. if kind==0 else 2.3)+Vector2(311.,97.))
   # Clearings are full of tall grass, and bushes crowd round their edge.
   var open=Ecology.glade(p,region)
   var odds=chance*(wood[4]*(1.-.85*open)+1.6*open*(1.-open)) if kind==0 else lerpf(chance,.95,open)
   if roll>odds*clampf(1.+swell*2.2,.15,1.9): continue
   if roofs.has(Vector2i(((p-corner)/10.).floor()).min(Vector2i.ONE*3)) and g.roof_at(p,2.2).size.y>0.: continue
   if not clear_of(g,p,marks,10. if kind else 6.): continue
   var y=g.atmosphere.ground_at(p)
   if y<.75 or y>340.: continue
   if region==FARM:
    # Crops keep clear of weeds. Bushes grow along the hedges.
    var field=Soil.field_at(p)
    if field.x>.1 and field.y>4.4 and y>6.: continue
   var slope=Vector2(g.atmosphere.ground_at(p+Vector2(1.5,0.))-y,g.atmosphere.ground_at(p+Vector2(0.,1.5))-y)/1.5
   if slope.length_squared()>1.1: continue
   var s:int=list[pick%3] if kind==0 else Garden.TUFT
   var big=lerpf(.72,1.28,size) if kind==0 else lerpf(.7,1.25,size)*Ecology.TUFT_SIZE[region]
   var tint=Ecology.leaf_tint(region,fposmod(turn*5.1,1.),size) if kind==0 else fresh.lerp(faded,clampf(.5+swell*1.3+(size-.5)*.5,0.,1.))*2.5
   for scar in scars:
    var gap=p.distance_to(Vector2(scar.x,scar.y))/scar.z
    if gap<.95: big=0.
   if big==0.: continue
   tint.a=0.
   var basis=Basis(Vector3.UP,turn).scaled_local(Vector3(big,big,big) if kind==0 else Vector3(big*1.55,big,big*1.55))
   if kind==1:
    # Grass follows the slope a little.
    basis=Basis(Quaternion(Vector3.UP,Vector3(-slope.x*.6,1.,-slope.y*.6).normalized()))*basis
   items.append([Transform3D(basis,Vector3(p.x,y-.06,p.y)),tint,s,0])
 return items

# ---- Drawing ----

func node_for() -> MultiMeshInstance3D:
 if not spare.is_empty():
  var old=spare.pop_back()
  old.visible=true
  return old
 var node=MultiMeshInstance3D.new()
 node.multimesh=MultiMesh.new()
 node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
 node.multimesh.use_custom_data=true
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 node.layers=2              # Not in the water. See mirrored.
 add_child(node)
 return node

func write(node,items:Array,mesh:Mesh,margin:float):
 var buffer=PackedFloat32Array()
 buffer.resize(items.size()*16)
 var box=AABB(items[0][0].origin,Vector3.ZERO)
 var i=0
 for item in items:
  var t:Transform3D=item[0]
  var b=t.basis
  buffer[i]=b.x.x; buffer[i+1]=b.y.x; buffer[i+2]=b.z.x; buffer[i+3]=t.origin.x
  buffer[i+4]=b.x.y; buffer[i+5]=b.y.y; buffer[i+6]=b.z.y; buffer[i+7]=t.origin.y
  buffer[i+8]=b.x.z; buffer[i+9]=b.y.z; buffer[i+10]=b.z.z; buffer[i+11]=t.origin.z
  var c:Color=item[1]
  buffer[i+12]=c.r; buffer[i+13]=c.g; buffer[i+14]=c.b; buffer[i+15]=c.a
  i+=16
  box=box.expand(t.origin)
 node.set_meta("places",buffer)
 node.multimesh.custom_aabb=box.grow(margin)
 fill(node.multimesh,mesh,buffer)

# A batch that holds places must be emptied before its model changes. Otherwise the engine reads
# the places back from the graphics chip, and the game stands still until the picture is done.
static func fill(m:MultiMesh,mesh:Mesh,buffer:PackedFloat32Array):
 m.instance_count=0
 m.mesh=mesh
 m.instance_count=buffer.size()/16
 m.buffer=buffer

# Draw these plants of a square. The kinds in the list must be new to the square.
func dress(key:Vector2i,items:Array):
 if items.is_empty(): return
 var groups={}
 for item in items:
  if not groups.has(item[2]): groups[item[2]]=[]
  groups[item[2]].append(item)
 if not near.has(key): near[key]={"nodes":{},"box":AABB()}
 var square=near[key]
 for s in groups:
  var node=node_for()
  node.material_override=materials[s]
  # Trees cast the shadow of their picture instead. See load_block.
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if s>=Garden.ROCKS else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  write(node,groups[s],Garden.mesh(s,0),SPANS[s]*1.9+1.)
  node.set_meta("tier",0)
  square.nodes[s]=node
 measure(square)

# One kind of plant changed, when a tree falls.
func redress(key:Vector2i,s:int):
 var square=near[key]
 if square.nodes.has(s):
  retire(square.nodes[s])
  square.nodes.erase(s)
 dress(key,sectors[key].filter(func(item): return item[2]==s))
 measure(square)

func measure(square):
 var all=null
 for s in square.nodes:
  var box:AABB=square.nodes[s].multimesh.custom_aabb.grow(-SPANS[s]*1.9-1.)
  all=box if all==null else all.merge(box)
 if all==null: return
 square.box=all
 if watched!=Vector3.INF: tier(square,watched)

func retire(node):
 node.visible=false
 node.multimesh.instance_count=0
 if spare.size()<400: spare.append(node)
 else: node.queue_free()

# Share of the leaf cards drawn at a distance, as in leafy.gdshader.
static func share_at(d:float,start:float) -> float: return clampf(pow(start/maxf(d,1.),1.5),.28,1.34)

# The camera may move 4 m before the squares are measured again.
static func tier_at(d:float,start:float) -> int:
 if d>start*2.36+4.: return 2
 return 1 if d>start*1.52+4. else 0

# Choose the shortest list of leaf cards that still holds every card the shader shows from here.
func tier(square,eye:Vector3):
 var d:float=eye.distance_to(eye.clamp(square.box.position,square.box.end))
 for s in square.nodes:
  var node=square.nodes[s]
  var start=full if s<TREE_COUNT else (full*.62 if s<Garden.ROCKS else full)
  var far=BAND.y*spread_scale if s<TREE_COUNT else (reach_of(s).y if s<Garden.ROCKS else 170.*spread_scale)
  var seen=d<far+4.
  if node.visible!=seen: node.visible=seen
  if not seen: continue
  var want=tier_at(d,start)
  if node.get_meta("tier")!=want:
   node.set_meta("tier",want)
   fill(node.multimesh,Garden.mesh(s,want),node.get_meta("places"))

# The trees of a square come first. Its bushes and its grass follow in later frames.
func load_square(key:Vector2i):
 sectors[key]=decode(key)
 dress(key,sectors[key])
 growing.append(Vector3i(key.x,key.y,0))
 growing.append(Vector3i(key.x,key.y,1))

func grow(g,job:Vector3i):
 var key=Vector2i(job.x,job.y)
 if not sectors.has(key): return
 digging=key
 var items=await undergrowth(g,key,job.z)
 # The square may have gone out of reach, and even come back, in the meantime.
 var lost=digging!=key
 digging=null
 if lost: return
 sectors[key].append_array(items)
 dress(key,items)

func drop_square(key:Vector2i):
 if near.has(key):
  for s in near[key].nodes: retire(near[key].nodes[s])
  near.erase(key)
 sectors.erase(key)
 if digging==key: digging=Vector2i(1<<20,0)

func load_far():
 for n in mini(3,waiting.size()): load_block(waiting.pop_back())

# One picture for each tree of a block of squares.
func load_block(key:Vector2i):
 var items=[]
 for z in BLOCK:
  for x in BLOCK:
   for item in decode(key*BLOCK+Vector2i(x,z)): if item[2]<TREE_COUNT: items.append(item)
 var node=blocks.get(key)
 if items.is_empty():
  if node!=null: node.queue_free()
  blocks[key]=null
  return
 if node==null:
  node=MultiMeshInstance3D.new()
  node.multimesh=MultiMesh.new()
  node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  node.multimesh.use_colors=true
  node.multimesh.use_custom_data=true
  node.multimesh.mesh=card
  node.material_override=afar
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
  add_child(node)
  var image=node.duplicate()
  image.multimesh=node.multimesh
  image.material_override=mirrored
  image.layers=4
  node.layers=2
  node.add_child(image)
  var cast=MultiMeshInstance3D.new()
  cast.multimesh=node.multimesh
  cast.material_override=shading
  cast.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
  cast.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
  node.add_child(cast)
  blocks[key]=node
 var buffer=PackedFloat32Array()
 buffer.resize(items.size()*20)
 var box=AABB(items[0][0].origin,Vector3.ZERO)
 var i=0
 for item in items:
  var t:Transform3D=item[0]
  var b=t.basis
  buffer[i]=b.x.x; buffer[i+1]=b.y.x; buffer[i+2]=b.z.x; buffer[i+3]=t.origin.x
  buffer[i+4]=b.x.y; buffer[i+5]=b.y.y; buffer[i+6]=b.z.y; buffer[i+7]=t.origin.y
  buffer[i+8]=b.x.z; buffer[i+9]=b.y.z; buffer[i+10]=b.z.z; buffer[i+11]=t.origin.z
  var c:Color=item[1]
  buffer[i+12]=c.r; buffer[i+13]=c.g; buffer[i+14]=c.b; buffer[i+15]=1.
  buffer[i+16]=item[2]; buffer[i+17]=c.a
  i+=20
  box=box.expand(t.origin)
 var m:MultiMesh=node.multimesh
 m.instance_count=0
 m.instance_count=items.size()
 m.buffer=buffer
 m.custom_aabb=box.grow(24.)

func stream(g,eye:Vector3,budget:int):
 var flat=Vector2(eye.x,eye.z)
 var center=Vector2i((flat/SIDE).floor())
 var reach=BAND.y*spread_scale+SIDE*.25
 # Trees come into reach while the player crosses a square, so look again every few metres.
 if searched.distance_squared_to(flat)>100.:
  searched=flat
  pending.clear()
  for key in sectors.keys():
   if gap(key,1,flat)>reach+SIDE*.6: drop_square(key)
  var rings=ceili(reach/SIDE)+1
  for z in range(-rings,rings+1):
   for x in range(-rings,rings+1):
    var key=center+Vector2i(x,z)
    if not sectors.has(key) and gap(key,1,flat)<=reach: pending.append(key)
  pending.sort_custom(func(a,b): return gap(a,1,flat)>gap(b,1,flat))
 if center!=focus:
  focus=center
  shade_dirty=true
  waiting.clear()
  var side=SIDE*BLOCK
  for key in blocks.keys():
   if gap(key,BLOCK,flat)>limit+side*1.5:
    if blocks[key]!=null: blocks[key].queue_free()
    blocks.erase(key)
  var home=Vector2i((flat/side).floor())
  var far=ceili(limit/side)+1
  for z in range(-far,far+1):
   for x in range(-far,far+1):
    var key=home+Vector2i(x,z)
    if not blocks.has(key) and gap(key,BLOCK,flat)<=limit: waiting.append(key)
  waiting.sort_custom(func(a,b): return gap(a,BLOCK,flat)>gap(b,BLOCK,flat))
 # A small share of each frame keeps the flight smooth. After a jump, fill the view at once.
 var hurry=budget>50 or not sectors.has(center)
 deadline=0 if hurry else Time.get_ticks_usec()+SHARE
 if digging!=null: more.emit()
 while digging==null and not (pending.is_empty() and growing.is_empty() and waiting.is_empty()) and (hurry or Time.get_ticks_usec()<deadline):
  turn+=1
  if not waiting.is_empty() and turn%3==0: load_far()
  elif not pending.is_empty(): load_square(pending.pop_back())
  elif not growing.is_empty(): grow(g,growing.pop_front())
  else: load_far()
 if watched==Vector3.INF or watched.distance_squared_to(eye)>12.:
  watched=eye
  for key in near: tier(near[key],eye)
  var band=BAND.x*spread_scale
  for key in blocks:
   var node=blocks[key]
   if node==null: continue
   # A block wholly inside the near band shows no pictures.
   var box:AABB=node.multimesh.custom_aabb
   var corner=Vector3(maxf(absf(eye.x-box.position.x),absf(eye.x-box.end.x)),0.,maxf(absf(eye.z-box.position.z),absf(eye.z-box.end.z)))
   # Its copy in the water stays.
   node.layers=2 if corner.length()>band-24. else 0
 if shade_dirty or not shade_job.is_empty(): update_shade(6 if budget<50 else 10000)

static func gap(key:Vector2i,size:int,p:Vector2) -> float:
 var a=Vector2(key)*SIDE*size
 return p.distance_to(p.clamp(a,a+Vector2.ONE*SIDE*size))

# ---- Shade on the ground ----

# Soft shade under each crown, drawn a few squares at a time into a picture the ground reads.
func update_shade(squares=10):
 if shade_dirty and (shade_job.is_empty() or squares>100):
  shade_dirty=false
  shadow_map.fill(Color.TRANSPARENT)
  shade_job={"origin":Vector2(focus)*SIDE+Vector2.ONE*(SIDE*.5-SHADE*.5),"keys":[]}
  for z in range(-4,5): for x in range(-4,5): shade_job.keys.append(focus+Vector2i(x,z))
 if shade_job.is_empty(): return
 for n in mini(squares,shade_job.keys.size()):
  for item in sectors.get(shade_job.keys.pop_back(),[]):
   var s:int=item[2]
   if s>=TREE_COUNT: continue
   var t:Transform3D=item[0]
   var radius=clampi(roundi(Garden.CROWNS[s]*t.basis.x.length()),1,10)
   stamp(Vector2(t.origin.x,t.origin.z),radius)
 if not shade_job.keys.is_empty(): return
 for scar in scars:
  for i in 3: stamp(Vector2(scar.x,scar.y),clampi(roundi(scar.z*1.25),1,10))
 shadow_texture.update(shadow_map)
 for mat in ground_materials: mat.set_shader_parameter("canopy_origin",shade_job.origin)
 shade_job={}

func stamp(p:Vector2,radius:int):
 var image:Image=stamps[radius-1]
 var pixel=Vector2i((p-shade_job.origin).round())-Vector2i.ONE*radius
 var all=Rect2i(Vector2i.ZERO,image.get_size())
 if Rect2i(0,0,SHADE,SHADE).intersects(Rect2i(pixel,all.size)): shadow_map.blend_rect(image,all,pixel)

# ---- Falling trees ----

# Knock over every tree within reach of a point. Returns where the crowns land.
func fell(g,point:Vector3,reach:float) -> Array:
 var spots=[]
 for item in trees_near(Vector2(point.x,point.z),reach):
  if point.y>item[0].origin.y+trunk(item).y+reach: continue
  var away:Vector3=(item[0].origin-point).slide(Vector3.UP)
  spots.append(drop(g,item,away))
 return spots

# The first tree or rock on a straight line, as its share of the line and the plant, or nothing.
# Rockets go off in the branches. Rounds pass between the leaves and only meet trunks.
func along(g,from:Vector3,to:Vector3,heavy:bool) -> Array:
 var span=to-from
 var length=span.length()
 if length<.5: return []
 var seen={}
 var best=1.
 var found=null
 var steps=ceili(length/14.)
 for i in steps+1:
  var p=from+span*(float(i)/steps)
  if p.y>g.atmosphere.ground_at(Vector2(p.x,p.z))+34.: continue
  for dz in [-10.,10.]:
   for dx in [-10.,10.]:
    var key=Vector2i(floori((p.x+dx)/SIDE),floori((p.z+dz)/SIDE))
    if seen.has(key): continue
    seen[key]=true
    for item in (sectors[key] if sectors.has(key) else decode(key) if heavy else []):
     var s:int=item[2]
     if s>=TREE_COUNT and s<Garden.ROCKS: continue
     var size=trunk(item)
     var base:Vector3=item[0].origin
     var t=pierce(from-base,span,size.x*.9,0.,size.y) if s>=Garden.ROCKS else pierce(from-base,span,size.x+(.25 if heavy else .10),0.,size.y*.7)
     if heavy and s<TREE_COUNT: t=minf(t,pierce(from-base,span,Garden.CROWNS[s]*item[0].basis.x.length()*.6,size.y*.5,size.y*1.02))
     # Nothing goes off right at the muzzle.
     if t<best and t*length>(9. if heavy else 1.5):
      best=t
      found=item
 return [best,found] if found!=null else []

# Share of a line at which it enters an upright cylinder, or INF.
static func pierce(from:Vector3,span:Vector3,r:float,low:float,high:float) -> float:
 var a=span.x*span.x+span.z*span.z
 var c=from.x*from.x+from.z*from.z-r*r
 var enter=0.
 var leave=1.
 if a<.0001:
  if c>0.: return INF
 else:
  var b=from.x*span.x+from.z*span.z
  var root=b*b-a*c
  if root<0.: return INF
  root=sqrt(root)
  enter=maxf(0.,(-b-root)/a)
  leave=minf(1.,(-b+root)/a)
 if absf(span.y)<.0001: return enter if enter<leave and from.y>low and from.y<high else INF
 var t0=(low-from.y)/span.y
 var t1=(high-from.y)/span.y
 enter=maxf(enter,minf(t0,t1))
 leave=minf(leave,maxf(t0,t1))
 return enter if enter<leave else INF

# Rounds eat through a trunk until the tree comes down.
func chip(g,item,power:float,way:Vector3):
 if item[2]>=Garden.ROCKS: return
 var key=tag(item)
 if downed.has(key): return
 chips[key]=chips.get(key,0.)+power
 if chips[key]>=3.+34.*trunk(item).x: drop(g,item,way.slide(Vector3.UP))

# A tree in flames. It stands for a while, then goes over and carries the fire with it.
func torch(g,item,way:Vector3,hold:float) -> Dictionary:
 if item[2]>=Garden.ROCKS or downed.has(tag(item)): return {}
 drop(g,item,way)
 var tree=falling[-1]
 tree.hold=hold
 tree.lit=true
 return tree

func burning() -> int: return falling.filter(func(tree): return tree.lit and not tree.landed).size()

func drop(g,item,away:Vector3) -> Vector3:
 var base:Vector3=item[0].origin
 if item[2]>=Garden.ROCKS: return base
 var key=Vector2i((Vector2(base.x,base.z)/SIDE).floor())
 downed[tag(item)]=true
 if sectors.has(key):
  sectors[key].erase(item)
  if near.has(key): redress(key,item[2])
 var block=Vector2i((Vector2(key)/BLOCK).floor())
 if blocks.has(block): load_block(block)
 shade_dirty=true
 if away.length()<.05: away=Vector3.RIGHT
 away=away.normalized()
 var span=trunk(item).y
 if falling.size()>=12: falling.pop_front().node.queue_free()
 var node=MultiMeshInstance3D.new()
 node.multimesh=MultiMesh.new()
 node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
 node.multimesh.use_custom_data=true
 # Alpha of 2 pins the model: no folding and no far picture.
 var tint:Color=item[1]
 tint.a+=2.
 write(node,[[Transform3D(item[0].basis,Vector3.ZERO),tint]],Garden.mesh(item[2],0),span*2.)
 node.material_override=materials[item[2]]
 node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 add_child(node)
 node.position=base
 var far=base+away*span*.72
 var slope=atan2(g.atmosphere.ground_at(Vector2(far.x,far.z))-base.y,span*.72)
 # lit trees char from the leaves in. hold keeps one on its feet.
 falling.append({"lit":false,"hold":0.,"scorch":0.,"dye":tint,"embers":null,"node":node,"axis":Vector3.UP.cross(away).normalized(),"rest":PI*.5-slope-.10,"angle":0.,"rate":.5,"age":0.,"landed":false,"base":base,"far":far,"span":span})
 for i in 9: g.weapons.puff(base+Vector3.UP*span*g.weapons.random.randf_range(.45,.9),g.weapons.scatter(1.,2.6),Color(.16,.26,.09,.7),1.2,.10,.06,3.)
 return base+away*span*.42

func settle(g,dt:float):
 for tree in falling.duplicate():
  if tree.lit and tree.scorch<1.:
   var before=int(tree.scorch*20.)
   tree.scorch=minf(1.,tree.scorch+dt/9.)
   if int(tree.scorch*20.)!=before:
    var dye:Color=tree.dye*(1.-.90*tree.scorch)
    # The whole part of alpha counts the leaves that have burnt away.
    dye.a=tree.dye.a+floorf(tree.scorch*9.9)
    var places:PackedFloat32Array=tree.node.get_meta("places")
    places[12]=dye.r; places[13]=dye.g; places[14]=dye.b; places[15]=dye.a
    tree.node.multimesh.buffer=places
  if tree.hold>0.:
   tree.hold-=dt
   continue
  tree.age+=dt
  if not tree.landed:
   tree.rate+=dt*(.5+2.6*sin(tree.angle))
   tree.angle+=tree.rate*dt
   if tree.angle>=tree.rest:
    tree.angle=tree.rest
    tree.landed=true
    if tree.embers!=null: g.blaze.scatter_embers(g,tree)
    for i in 12: g.weapons.puff(tree.base.lerp(tree.far,i/11.)+Vector3.UP*.3,g.weapons.scatter(1.2,2.2),Color(.42,.33,.22,.45),1.1,.5,1.5,.4)
   tree.node.basis=Basis(tree.axis,tree.angle)
  elif tree.age>16.:
   tree.node.position.y-=dt*.9
   if tree.age>21.:
    tree.node.queue_free()
    falling.erase(tree)
