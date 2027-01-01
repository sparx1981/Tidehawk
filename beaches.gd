extends Node3D

# Sandy bays cut into the rocky coast. Each one is a smooth profile from the
# shallows over dry sand to low dunes, blended into the land around it.
const Terrain=preload("res://mainland.gd")
const FINE=4                 # Beach squares along each side of a coarse one.
# Middle of the waterline, direction out to sea, half length, scale and metres
# of sand to leave off where a road or a pad stands close behind.
# Scale 1 has 26 m of open sand. The islands near the start use smaller ones.
const SITES=[
 [Vector2(330,-391),Vector2(0,1),105.,1.],
 [Vector2(-560,-390),Vector2(0,1),80.,.9],
 [Vector2(2461,-742),Vector2(.569,.822),105.,1.],
 [Vector2(3289,-1244),Vector2(.82,.572),80.,.95],
 [Vector2(4737,-2850),Vector2(1,0),110.,1.05],
 [Vector2(4274,-4197),Vector2(.928,-.372),85.,1.],
 [Vector2(2486,-5761),Vector2(.678,-.735),110.,1.],
 [Vector2(297,-6305),Vector2(-.115,-.993),90.,1.],
 [Vector2(-1893,-5988),Vector2(-.485,-.875),105.,1.],
 [Vector2(-2951,-5606),Vector2(-.046,-.999),100.,1.1],
 [Vector2(-4913,-3295),Vector2(-.999,.047),95.,1.],
 [Vector2(-2902,-754),Vector2(-.972,.233),75.,.9],
 [Vector2(-1699,-438),Vector2(.061,.998),95.,1.],
 [Vector2(-86,28),Vector2(.06,1),21.,.42,12.],
 [Vector2(-188,69),Vector2(.05,1),25.,.42],
 [Vector2(7,35.3),Vector2(.42,.907),11.,.3,17.]]
var bays=[]
var cells={}                 # Coarse terrain squares that belong to a bay.
var covers:Array[Rect2i]=[]
var ripple=FastNoiseLite.new()

class Bay:
 var at:Vector2
 var out:Vector2
 var half:float
 var size:float
 var cut:float
 var box:Rect2
 var square:Rect2i
 var field:Image
 var values:PackedFloat32Array
 var origin:Vector2
 var fine=false              # Lies on the detailed grid around the start.

func setup():
 ripple.seed=72
 ripple.frequency=.021
 for site in SITES:
  var b=Bay.new()
  b.at=site[0]
  b.out=site[1].normalized()
  b.half=site[2]
  b.size=site[3]
  b.cut=site[4] if site.size()>4 else 0.
  b.box=Rect2(b.at,Vector2.ZERO)
  for t in [-1.,1.]:
   for s in [-96.,104.]: b.box=b.box.expand(b.at+b.out.orthogonal()*t*b.half-b.out*s*b.size)
  bays.append(b)

# Where a point lies on a bay: x runs along it from -1 to 1, y inland from the
# waterline in metres of a full-size beach.
func place(b:Bay,p:Vector2) -> Vector2:
 var t=(p-b.at).dot(b.out.orthogonal())/b.half
 var s=-(p-b.at).dot(b.out)/b.size
 return Vector2(t,s-9.*(1.-1.7*t*t)+ripple.get_noise_2dv(p/b.size)*6.)

# The ground of a bay over the old ground. x is the height and y the share of sand.
func shape(b:Bay,p:Vector2,base:float) -> Vector2:
 if not b.box.has_point(p): return Vector2(base,0.)
 var q=place(b,p)
 var s=q.y
 var grain=ripple.get_noise_2dv(p/b.size*3.1)
 # The shelf narrows to a rounded tongue out at sea, and rocks break up its sides.
 var along=1.-smoothstep(.62,1.,Vector2(q.x+grain*.13,maxf(0.,-s-12.)/(78. if b.size>.35 else 34.)).length())
 if along<=0.: return Vector2(base,0.)
 var h:float
 if s<0.: h=.055*s-.00035*s*s
 else: h=.047*s-maxf(0.,s-26.)*.047+1.5*smoothstep(25.,45.,s+grain*7.)*maxf(0.,1.-b.cut/12.)*(1.+grain*.7)+maxf(0.,s-45.)*.07
 h*=pow(minf(1.,b.size),.3)
 var mix=along*(1.-smoothstep(47.-b.cut,100.-b.cut*3.,s))
 return Vector2(lerpf(base,h,mix),smoothstep(.30,.72,along)*(1.-smoothstep(30.-b.cut*.7,46.-b.cut*.9,s+grain*12.)))

func bay_at(p:Vector2) -> Bay:
 for b in bays: if b.box.has_point(p): return b
 return null

func sand(p:Vector2) -> float:
 var b=bay_at(p)
 return shape(b,p,0.).y if b else 0.

# ---- Mainland: a finer patch of ground replaces the coarse squares ----

func carve(w):
 for b in bays:
  b.fine=w.contains_detail(b.at)
  if b.fine: continue
  var from=Vector2i(((b.box.position-w.ORIGIN)/w.CELL).floor())
  var to=Vector2i(((b.box.end-w.ORIGIN)/w.CELL).ceil())
  b.square=Rect2i(from,to-from)
  b.origin=w.ORIGIN+Vector2(from)*w.CELL
  covers.append(b.square)
  var size=(to-from)*FINE+Vector2i.ONE
  b.values.resize(size.x*size.y)
  var step:float=w.CELL/FINE
  for z in size.y:
   for x in size.x:
    var p=b.origin+Vector2(x,z)*step
    var base=w.grid_height(Vector2(from)+Vector2(x,z)/FINE)
    # The rim keeps the old ground, so the patch meets its neighbours.
    b.values[z*size.x+x]=base if x==0 or z==0 or x==size.x-1 or z==size.y-1 else shape(b,p,base).x
  b.field=Image.create_from_data(size.x,size.y,false,Image.FORMAT_RF,b.values.to_byte_array())
 for b in bays:
  if b.fine: continue
  for z in b.square.size.y:
   for x in b.square.size.x:
    cells[b.square.position+Vector2i(x,z)]=b
    w.elevations[(b.square.position.y+z)*w.SIZE.x+b.square.position.x+x]=b.values[(z*(b.square.size.x*FINE+1)+x)*FINE]

func height(w,p:Vector2,cell:Vector2i) -> float:
 var b=cells[cell]
 return w.sample_height(b.field,(p-b.origin)/w.CELL*FINE)

func build(w,material:Material):
 for b in bays:
  if b.fine: continue
  var size=b.square.size*FINE+Vector2i.ONE
  for z in range(0,size.y-1,32):
   for x in range(0,size.x-1,32):
    var tile=Terrain.make_tile(material,b.values,size,b.origin,Vector2i(x,z),32,w.CELL/FINE,[],sand)
    add_child(tile)
    tile.create_trimesh_collision()

# ---- The detailed islands: reshape their grid before it becomes a mesh ----

func carve_detail(values:PackedFloat32Array,size:Vector2i,origin:Vector2i,cell:float):
 for b in bays:
  if not b.fine: continue
  var from=Vector2i((b.box.position/cell).floor())+origin
  var to=Vector2i((b.box.end/cell).ceil())+origin
  for z in range(maxi(1,from.y),mini(size.y-1,to.y)):
   for x in range(maxi(1,from.x),mini(size.x-1,to.x)):
    var i=z*size.x+x
    values[i]=shape(b,Vector2(Vector2i(x,z)-origin)*cell,values[i]).x

# ---- Palms along the dunes ----

func dress(g):
 var rng=RandomNumberGenerator.new()
 rng.seed=1972
 for b in bays:
  var wanted=int(b.half/8.) if not b.fine else int(b.half/3.)
  var placed=[]
  for attempt in wanted*14:
   if placed.size()>=wanted: break
   var t=rng.randf_range(-.95,.95)
   var p:Vector2=b.at+b.out.orthogonal()*t*b.half-b.out*b.size*rng.randf_range(30.,58.)
   var q=place(b,p)
   if q.y<27. or q.y>52.: continue
   var y:float=g.height(p.x,p.y)
   if y<.5 or g.roof_at(p,3.).size.y>0. or placed.any(func(o): return o.distance_to(p)<(5. if b.fine else 9.)): continue
   if near_pad(g,p): continue
   placed.append(p)
   var scale=rng.randf_range(.72,1.02)*(.52 if b.fine else 1.)
   g.forest.anchor(Vector3(p.x,y-.05,p.y),g.forest.PALM,Vector3(scale,scale*rng.randf_range(.85,1.15),scale),rng.randf()*TAU)

# ---- Rocks at the ends of a bay and driftwood along the tide line ----

# The point a given way along a bay (-1 to 1) and inland from the waterline.
func spot(b:Bay,t:float,s:float) -> Vector2:
 var p=b.at+b.out.orthogonal()*t*b.half-b.out*s*b.size
 for k in 4: p-=b.out*(s-place(b,p).y)*b.size
 return p

# A weathered trunk with a bend, a root end and the stump of a branch.
func driftwood(seed_value:int) -> ArrayMesh:
 var rng=RandomNumberGenerator.new()
 rng.seed=seed_value
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var total=0
 var bend=rng.randf_range(-.32,.32)
 for limb in 2:
  var root=Vector3(-.5,0,0) if limb==0 else Vector3(rng.randf_range(-.1,.2),.04,0)
  var way=Vector3.RIGHT if limb==0 else Vector3(.55,.45,rng.randf_range(-.8,.8)).normalized()
  var long=1. if limb==0 else rng.randf_range(.16,.3)
  for j in 9:
   var u=j/8.
   var core=root+way*u*long
   if limb==0: core+=Vector3(0,.02*sin(u*7.),bend*(u-.5)*(u-.5))
   var thick=(.085-.05*u+.05*exp(-u*13.)) if limb==0 else .034*(1.-.55*u)
   if j==8: thick*=.35
   for i in 8:
    var a=i*TAU/7.
    var knot=1.+.16*sin(a*3.+u*9.+seed_value)
    st.set_color(Color.WHITE*lerpf(.62,1.,.5+.5*sin(a*5.+seed_value+u*3.)))
    st.set_uv(Vector2(i/7.,u*3.))
    st.add_vertex(core+way.cross(Vector3.UP).normalized()*cos(a)*thick*knot+Vector3.UP*sin(a)*thick*knot)
    if i and j:
     var k=total+j*8+i
     for n in [k-9,k-1,k-8,k-8,k-1,k]: st.add_index(n)
  total+=72
 st.generate_normals()
 return st.commit()

func litter(g,stone:Material,boulders:Array):
 var rng=RandomNumberGenerator.new()
 rng.seed=88
 var wood=StandardMaterial3D.new()
 wood.albedo_color=Color("b3a48e")
 wood.vertex_color_use_as_albedo=true
 wood.roughness=.94
 var logs=[driftwood(3),driftwood(8)]
 for b in bays:
  var kinds={}
  var small=.5 if b.fine else 1.
  for i in (8 if b.fine else 26):
   # Two thirds stand in the water at the ends, in front of the rocky shore.
   var edge=i%3>0
   var t=rng.randf_range(.74,.97)*(1. if i%2 else -1.) if edge else rng.randf_range(-.7,.7)
   var p=spot(b,t,rng.randf_range(-16.,9.) if edge else rng.randf_range(24.,40.))
   var size=rng.randf_range(.7,2.3)*small*(1. if edge else .55)
   var ground:float=g.height(p.x,p.y)
   if ground<-size*.8 or g.roof_at(p,4.).size.y>0. or near_pad(g,p): continue
   var form=boulders[i%boulders.size()]
   var turned=Basis.from_euler(Vector3(rng.randf_range(-.3,.3),rng.randf()*TAU,rng.randf_range(-.3,.3))).scaled(Vector3(size*1.25,size,size*1.1))
   var where=Transform3D(turned,Vector3(p.x,ground-size*.10,p.y))
   add_to(kinds,form,where)
   g.roads.standing.append([form.get_aabb().grow(-.12),where])
  for i in (2 if b.fine else 9):
   var p=spot(b,rng.randf_range(-.72,.72),rng.randf_range(7.,21.))
   if g.roof_at(p,4.).size.y>0. or near_pad(g,p): continue
   var long=rng.randf_range(1.6,5.2)*small
   var yaw=atan2(-b.out.orthogonal().y,b.out.orthogonal().x)+rng.randf_range(-.7,.7)
   var slope=Vector3(g.height(p.x-1.,p.y)-g.height(p.x+1.,p.y),2.,g.height(p.x,p.y-1.)-g.height(p.x,p.y+1.)).normalized()
   var tilt=Basis(Quaternion(Vector3.UP,slope))
   add_to(kinds,logs[i%2],Transform3D(tilt*Basis(Vector3.UP,yaw).scaled(Vector3.ONE*long),Vector3(p.x,g.height(p.x,p.y)+long*.035,p.y)))
  for form in kinds:
   var node=MultiMeshInstance3D.new()
   var batch=MultiMesh.new()
   batch.transform_format=MultiMesh.TRANSFORM_3D
   batch.mesh=form
   batch.instance_count=kinds[form].size()
   for i in kinds[form].size():
    var where:Transform3D=kinds[form][i]
    where.origin-=Vector3(b.at.x,0.,b.at.y)
    batch.set_instance_transform(i,where)
   node.multimesh=batch
   node.material_override=wood if form in logs else stone
   node.position=Vector3(b.at.x,0.,b.at.y)
   node.visibility_range_end=620.
   add_child(node)

func add_to(kinds:Dictionary,form,where:Transform3D):
 var list:Array=kinds.get_or_add(form,[])
 list.append(where)

func near_pad(g,p:Vector2) -> bool: return g.WorldZones.POSITIONS.any(func(pad): return Vector2(pad.x,pad.z).distance_to(p)<9.)

# The sand as seen from above, for the world map.
func outline(b:Bay) -> PackedVector2Array:
 var ring=PackedVector2Array()
 for i in 15: ring.append(spot(b,lerpf(-.78,.78,i/14.),0.))
 for i in 15:
  var t=lerpf(.78,-.78,i/14.)
  ring.append(spot(b,t,(36.-b.cut*.8)*(1.-pow(absf(t)/.86,6.))))
 return ring
