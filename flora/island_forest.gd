extends "res://flora/stand.gd"

# Independent of terrain tile lifetimes so a 399 m tile boundary never resets a grove.
const SIDE=80.
const RINGS=6
const Zones=preload("res://world_zones.gd")
enum { COAST, DELTA, FARM, DRY, RAINFOREST, RIDGE, TOWN }
const MIX=[
 [1,1,1,1,0,5], [0,0,5,5,0], [4,4,3,0], [4,4,4,3],
 [0,0,5,5,5,3], [2,2,2,3,3], [1,1,3,4]
]
var anchors={}
var sectors={}
var pending=[]
var focus=Vector2i(-999,-999)
var far_slots=[[],[],[],[],[],[]]
var near_dirty=true
var shade_dirty=true
var ground_materials=[]
var shadow_map=Image.create(400,400,false,Image.FORMAT_RGBA8)
var shadow_texture=ImageTexture.create_from_image(shadow_map)
var stamps=[]
var scars=[]               # Burnt ground, shared with meadow.gd.
var downed={}              # Trees knocked over this session, by position.
var falling=[]

func tag(item) -> Vector2i: return Vector2i((Vector2(item[0].origin.x,item[0].origin.z)*4.).round())

# Trunk radius and height above the ground, for blasts and collisions.
static func trunk(item) -> Vector2:
 var wide:float=item[0].basis.x.length()
 return Vector2([.95,.34,.42,.46,.38,.72][item[2]]*wide,SPANS[item[2]]*item[0].basis.y.length()*.93)

func trees_near(p:Vector2,reach:float) -> Array:
 var found=[]
 var from=Vector2i(((p-Vector2.ONE*reach)/SIDE).floor())
 var to=Vector2i(((p+Vector2.ONE*reach)/SIDE).floor())
 for z in range(from.y,to.y+1):
  for x in range(from.x,to.x+1):
   for item in sectors.get(Vector2i(x,z),[]):
    if item[2]<TREE_COUNT and Vector2(item[0].origin.x,item[0].origin.z).distance_squared_to(p)<reach*reach: found.append(item)
 return found

# Knock over every tree within reach of a point. Returns where the crowns land.
func fell(g,point:Vector3,reach:float) -> Array:
 var spots=[]
 for item in trees_near(Vector2(point.x,point.z),reach):
  var away:Vector3=(item[0].origin-point).slide(Vector3.UP)
  spots.append(drop(g,item,away))
 return spots

func drop(g,item,away:Vector3) -> Vector3:
 var base:Vector3=item[0].origin
 var key=Vector2i((Vector2(base.x,base.z)/SIDE).floor())
 downed[tag(item)]=true
 billboard(item,false)
 sectors[key].erase(item)
 active.erase(item)
 near_dirty=true
 shade_dirty=true
 if away.length()<.05: away=Vector3.RIGHT
 away=away.normalized()
 var span=trunk(item).y
 if falling.size()>=7: falling.pop_front().node.queue_free()
 var node=MultiMeshInstance3D.new()
 var m=MultiMesh.new()
 m.transform_format=MultiMesh.TRANSFORM_3D
 m.use_colors=true
 m.use_custom_data=true
 m.mesh=batches[item[2]*4].mesh
 m.instance_count=1
 m.set_instance_transform(0,Transform3D(item[0].basis,Vector3.ZERO))
 m.set_instance_color(0,item[1])
 # Pinned trees ignore the distance bands that would fade a close mesh.
 m.set_instance_custom_data(0,Color(1.,0.,0.))
 node.multimesh=m
 node.material_override=render_nodes[item[2]*4].material_override
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 node.extra_cull_margin=span
 add_child(node)
 node.position=base
 var far=base+away*span*.72
 var slope=atan2(g.atmosphere.ground_at(Vector2(far.x,far.z))-base.y,span*.72)
 falling.append({"node":node,"axis":Vector3.UP.cross(away).normalized(),"rest":PI*.5-slope-.10,"angle":0.,"rate":.5,"age":0.,"landed":false,"base":base,"far":far,"span":span})
 for i in 9: g.weapons.puff(base+Vector3.UP*span*g.weapons.random.randf_range(.45,.9),g.weapons.scatter(1.,2.6),Color(.16,.26,.09,.7),1.2,.10,.06,3.)
 return base+away*span*.42

func settle(g,dt:float):
 for tree in falling.duplicate():
  tree.age+=dt
  if not tree.landed:
   tree.rate+=dt*(.5+2.6*sin(tree.angle))
   tree.angle+=tree.rate*dt
   if tree.angle>=tree.rest:
    tree.angle=tree.rest
    tree.landed=true
    for i in 12: g.weapons.puff(tree.base.lerp(tree.far,i/11.)+Vector3.UP*.3,g.weapons.scatter(1.2,2.2),Color(.42,.33,.22,.45),1.1,.5,1.5,.4)
   tree.node.basis=Basis(tree.axis,tree.angle)
  elif tree.age>16.:
   tree.node.position.y-=dt*.9
   if tree.age>21.:
    tree.node.queue_free()
    falling.erase(tree)

func bind_ground(material):
 material.set_shader_parameter("canopy_shade",shadow_texture)
 ground_materials.append(material)

# Rasterise soft contact once per sector crossing. The terrain receives the
# shade directly so it conforms to cliffs and never floats over the road.
func update_shade():
 var origin=Vector2(focus-Vector2i(2,2))*SIDE
 shadow_map.fill(Color.TRANSPARENT)
 for z in range(focus.y-2,focus.y+3):
  for x in range(focus.x-2,focus.x+3):
   for item in sectors.get(Vector2i(x,z),[]):
    if item[2]>=TREE_COUNT: continue
    var t=item[0]
    var radius=clampi(roundi(t.basis.x.length()*[5.,3.,3.,4.,5.,5.][item[2]]),1,6)
    var stamp=stamps[radius-1]
    var pixel=Vector2(t.origin.x,t.origin.z)-origin+Vector2(.32,-.24)*radius
    shadow_map.blend_rect(stamp,Rect2i(Vector2i.ZERO,stamp.get_size()),Vector2i(pixel)-Vector2i.ONE*radius)
 for scar in scars:
  var radius=clampi(roundi(scar.z*1.25),1,6)
  var stamp=stamps[radius-1]
  var pixel=Vector2(scar.x,scar.y)-origin
  for i in 3: shadow_map.blend_rect(stamp,Rect2i(Vector2i.ZERO,stamp.get_size()),Vector2i(pixel)-Vector2i.ONE*radius)
 shadow_texture.update(shadow_map)
 for mat in ground_materials: mat.set_shader_parameter("canopy_origin",origin)
 shade_dirty=false

func prepare():
 setup_renderer()
 for r in range(1,7):
  var img=Image.create(2*r+1,2*r+1,false,Image.FORMAT_RGBA8)
  for j in img.get_height():
   for i in img.get_width():
    var a=.52*(1.-smoothstep(0.,r+.5,Vector2(i-r,j-r).length()))
    img.set_pixel(i,j,Color(0,0,0,a))
  stamps.append(img)
 for s in TREE_COUNT:
  var node=render_nodes[s*4+3]
  node.material_override.set_shader_parameter("lod_band",Vector4(135,173,335,440))
  node.extra_cull_margin=12.

# Hand placed atoll palms and tidal roots have much smaller crowns than forest trees.
func anchor(base:Vector3,s:int,size:Vector3,yaw:float):
 var k=Vector2i((Vector2(base.x,base.z)/SIDE).floor())
 if not anchors.has(k): anchors[k]=[]
 var axes=Basis(Vector3.UP,yaw).scaled_local(size)
 anchors[k].append([Transform3D(axes,base),Color(.82,.87,.74),s,-1])

func biome(p:Vector2,y:float,moisture:float) -> int:
 if p.distance_squared_to(Vector2(3700,-2420))<220.*220. or p.distance_squared_to(Vector2(4320,-3070))<240.*240.: return TOWN
 if p.y>-218. and p.x< -30.:
  if p.y< -65. and y<2.: return DELTA
  return COAST if y<1.45 else FARM
 if y>144. or p.distance_squared_to(Vector2(1150,-3320))<330.*330.: return RIDGE
 if p.distance_squared_to(Vector2(-1580,-1450))<240.*240.: return RAINFOREST
 if y<9.: return COAST
 return DRY if moisture<-.19 else RAINFOREST

func density_at(region:int,cover:float,y:float,moisture:float) -> float:
 match region:
  COAST: return .28+cover*.35
  DELTA: return .53
  FARM: return .57+moisture*.58
  TOWN: return .115
  RIDGE: return (.18+cover*.38)*(1.-smoothstep(190.,290.,y))
  DRY: return .07+cover*.39
 return .12+cover*.96+moisture*.22

func clear_site(g,p:Vector2) -> bool:
 for pad in Zones.POSITIONS:
  var margin=11. if pad.z> -200. and pad.x< -30. else 15.
  if p.distance_squared_to(Vector2(pad.x,pad.z))<margin*margin: return false
 if p.distance_squared_to(g.MISTFALL_PICKUP)<15.*15.: return false
 if Rect2(-224,15,16,19).has_point(p): return false
 if Rect2(1050,-3356,194,164).has_point(p): return false
 if p.distance_squared_to(g.citadel.center)<170.*170.: return false
 if p.distance_squared_to(g.FullWorld.PORT)<120.*120.: return false
 if g.roof_at(p,4.).size.y>0. or g.full_world.beaches.sand(p)>.12: return false
 var k=Vector2i((p/4.).floor())
 for z in range(k.y-2,k.y+3):
  for x in range(k.x-2,k.x+3):
   var cell=Vector2i(x,z)
   if not g.meadow.roads.has(cell): continue
   for mark in g.meadow.roads[cell]:
    if p.distance_squared_to(Vector2(mark.x,mark.y))<mark.z+(8. if mark.z<4. else 20.): return false
 return true

func grow(g,key:Vector2i):
 var w=g.full_world
 var items=anchors.get(key,[]).duplicate()
 var corner=Vector2(key)*SIDE
 rng.seed=hash(key)
 grid.clear()
 # Half the exclusion radius on each edge preserves spacing across sectors.
 var detail=Rect2(corner,Vector2.ONE*SIDE).intersects(Rect2(w.DETAIL_MIN,w.DETAIL_MAX-w.DETAIL_MIN))
 for j in (285 if detail else 100):
  var p=corner+Vector2(rng.randf(),rng.randf())*SIDE
  if not Zones.FOOTPRINT.has_point(p): continue
  if j>=100 and not w.contains_detail(p): continue
  if w.contains_detail(p) and p.x>=-30.: continue
  var cell=Vector2i(((p-w.ORIGIN)/w.CELL).floor())
  if not Rect2i(Vector2i.ZERO,w.SIZE).has_point(cell): continue
  var cover=w.network.density[cell.y*w.SIZE.x+cell.x]/255.
  var y=g.atmosphere.ground_at(p)
  if y<.72: continue
  var moisture=patches.get_noise_2dv(p)
  var region=biome(p,y,moisture)
  if rng.randf()>density_at(region,cover,y,moisture): continue
  var spacing=5.8 if region in [DELTA,RAINFOREST] else 8.
  if region==FARM: spacing=4.6
  var local=p-corner
  if minf(minf(local.x,local.y),SIDE-maxf(local.x,local.y))<spacing*.5: continue
  var slope=Vector2(g.atmosphere.ground_at(p+Vector2(2.,0.))-y,g.atmosphere.ground_at(p+Vector2(0.,2.))-y)
  if slope.length_squared()>1. or not clear_site(g,p) or not accept(p,spacing): continue
  var mix_table=MIX[region]
  var species=mix_table[rng.randi()%mix_table.size()]
  var size=rng.randf_range(.68,1.12)
  if region in [FARM,DELTA,TOWN] or w.contains_detail(p): size*=.57
  var item=plant(p,y,species,size)
  var warmth=rng.randf_range(.78,1.13)
  var light=rng.randf_range(.69,.98)
  item[1]=Color(warmth*light,light,(1.77-warmth)*light)
  item[0].basis.y*=rng.randf_range(.84,1.16)
  items.append(item)
  if region in [TOWN,DRY]: continue
  for n in (3 if region in [DELTA,RAINFOREST] else 1):
   var q=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.,3.3)
   var ground=g.atmosphere.ground_at(q)
   if ground>.47 and absf(ground-y)<1.1 and clear_site(g,q):
    items.append(plant(q,ground,rng.randi_range(6,8),rng.randf_range(.59,1.18)))
 return items

# Compact each billboard batch in place. Only arriving or departing sectors touch it.
func billboard(item,enter:bool):
 var s=item[2]
 if s>=TREE_COUNT: return
 var slots=far_slots[s]
 var m=batches[s*4+3]
 if enter:
  item[3]=slots.size()
  if m.instance_count<=slots.size():
   m.instance_count=maxi(96,slots.size()*2)
   for j in slots.size(): write(m,j,slots[j])
  slots.append(item)
  write(m,item[3],item)
 else:
  var moved=slots.pop_back()
  if item[3]<slots.size():
   slots[item[3]]=moved
   moved[3]=item[3]
   write(m,moved[3],moved)
 m.visible_instance_count=slots.size()

func stream(g,eye:Vector3,budget:int):
 var center=Vector2i((Vector2(eye.x,eye.z)/SIDE).floor())
 if center!=focus:
  # Populate the immediate view synchronously after a teleport.
  if not sectors.has(center): budget=maxi(9,budget)
  focus=center
  shade_dirty=true
  near_dirty=true
  pending.clear()
  for key in sectors.keys():
   var delta=(key-focus).abs()
   if maxi(delta.x,delta.y)>RINGS:
    for item in sectors[key]: billboard(item,false)
    sectors.erase(key)
  for radius in range(RINGS+1):
   for z in range(-radius,radius+1):
    for x in range(-radius,radius+1):
     if maxi(absi(x),absi(z))!=radius: continue
     var key=focus+Vector2i(x,z)
     if not sectors.has(key): pending.append(key)
 for n in mini(budget,pending.size()):
  var key=pending.pop_front()
  var items=grow(g,key)
  if not downed.is_empty(): items=items.filter(func(item): return item[2]>=TREE_COUNT or not downed.has(tag(item)))
  sectors[key]=items
  for item in items: billboard(item,true)
  var delta=(key-focus).abs()
  if maxi(delta.x,delta.y)<=3: near_dirty=true
 if shade_dirty and (pending.is_empty() or (pending[0]-focus).length_squared()>8):
  update_shade()
 if near_dirty or last.distance_squared_to(eye)>=STEP*STEP:
  active.clear()
  for z in range(focus.y-3,focus.y+4):
   for x in range(focus.x-3,focus.x+4):
    var key=Vector2i(x,z)
    if not sectors.has(key): continue
    var rect=Rect2(Vector2(key)*SIDE,Vector2.ONE*SIDE)
    var p=Vector2(eye.x,eye.z)
    if p.distance_squared_to(p.clamp(rect.position,rect.end))>180.*180.: continue
    for item in sectors[key]:
     if item[0].origin.distance_squared_to(eye)<(180.*180. if item[2]<TREE_COUNT else 76.*76.): active.append(item)
  refresh(eye,true,true)
  near_dirty=false
