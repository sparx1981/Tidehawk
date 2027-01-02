extends "res://forge.gd"
# Shapes for everything that is built. Besides paint, a piece can wear a scanned surface:
#  t.clad("c9a27a",t.PLASTER).box(...)
# The layers are those of cladding.gdshaderinc.
enum { BARE, PLASTER, CONCRETE, IRON, PLANKS, TILES, STONE, RUST, THATCH, GRAVEL, SHUTTER, BRICK }

var blocks:Array=[]   # Boxes that stand in the way, for solids.gd. Empty means all of the model is one.

var holds:Array=[]    # Parts that must not go missing from afar: [first index, last, width to pass for].
var later:Array=[]    # Parts that are only drawn from afar: [indices, width].

func _init(): rigged=true

# Legs and masts are thin, but what they carry would float without them.
func hold(width:float,make:Callable) -> RefCounted:
 var first=indices.size()
 make.call()
 holds.append([first,indices.size(),width])
 return self

# A plain stand-in for something too fine to draw at a distance.
func afar(width:float,make:Callable) -> RefCounted:
 var first=indices.size()
 make.call()
 later.append([indices.slice(first),width])
 indices.resize(first)
 return self

func solid_box(a:Vector3,b:Vector3) -> RefCounted:
 blocks.append(AABB(frame*a,Vector3.ZERO).expand(frame*b))
 return self

func commit() -> ArrayMesh:
 var mesh=super()
 if not blocks.is_empty(): mesh.set_meta("blocks",blocks)
 return mesh

func tint(code:String,lit=false) -> RefCounted:
 joint=Vector2.ZERO
 return super(code,lit)

func cloth(code:String) -> RefCounted:
 joint=Vector2.ZERO
 return super(code)

# lying turns the scan a quarter, for roofs that slope along x and for planks that run level.
func clad(code:String,layer:int,lying=false) -> RefCounted:
 ink=Color(code).srgb_to_linear()
 ink.a=METAL
 joint=Vector2(layer,1. if lying else 0.)
 return self

# In the paint and on the walls of the building itself.
func own(shade=1.) -> RefCounted:
 ink=Color(shade,shade,shade,METAL)
 joint=Vector2(0.,2.)
 return self

# ---- Pieces that most buildings share ----

# A box given by two corners, with crisp edges unless soft is set.
func slab(a:Vector3,b:Vector3,soft=0.) -> RefCounted:
 box((a+b)*.5,(b-a).abs(),Vector3.ZERO,Vector2.ONE,soft)
 return self

# A post or beam between two points.
func beam(a:Vector3,b:Vector3,wide:float,tall=-1.,soft=0.) -> RefCounted:
 if tall<0.: tall=wide
 var along=(b-a).normalized()
 var side=along.cross(Vector3.UP if absf(along.y)<.95 else Vector3.BACK).normalized()
 var up=side.cross(along)
 var before=frame
 frame=before*Transform3D(Basis(side,up,-along),(a+b)*.5)
 box(Vector3.ZERO,Vector3(wide,tall,a.distance_to(b)),Vector3.ZERO,Vector2.ONE,soft)
 frame=before
 return self

func rod(path:Array,r:float,sides=6) -> RefCounted:
 var radii=[]
 for p in path: radii.append(r)
 limb(path,radii,sides,Vector3.RIGHT if absf((path[-1]-path[0]).normalized().x)<.9 else Vector3.UP)
 return self

# A flat plate of any convex outline, seen from both sides and with an edge of its own.
func plate(outline:Array,thick:float,outward:Vector3) -> RefCounted:
 var back=outline.map(func(p): return p-outward*thick)
 face(outline.duplicate(),outward)
 face(back.duplicate(),-outward)
 var middle=Vector3.ZERO
 for p in outline: middle+=p/outline.size()
 for i in outline.size():
  var j=(i+1)%outline.size()
  face([outline[i],outline[j],back[j],back[i]],(outline[i]+outline[j])*.5-middle)
 return self

# A frame of four bars with a cross in each bay, between two points.
func lattice(a:Vector3,b:Vector3,wide:float,bays:int,bar=.07,narrow=1.) -> RefCounted:
 var along=(b-a).normalized()
 var side=along.cross(Vector3.UP if absf(along.y)<.95 else Vector3.BACK).normalized()
 var up=side.cross(along)
 var corner=func(k:int,t:float): return a.lerp(b,t)+(side*[-1.,1.,1.,-1.][k%4]+up*[-1.,-1.,1.,1.][k%4])*wide*.5*lerpf(1.,narrow,t)
 for k in 4:
  beam(corner.call(k,0.),corner.call(k,1.),bar)
  for i in bays:
   var t=i/float(bays)
   var u=(i+1.)/bays
   beam(corner.call(k,t if i%2 else u),corner.call(k+1,u if i%2 else t),bar*.6)
   beam(corner.call(k,u),corner.call(k+1,u),bar*.6)
 return afar(.5,func():
  for k in 4:
   beam(corner.call(k,0.),corner.call(k,1.),maxf(bar*1.5,wide*.17))
   for i in range(0,bays,2): beam(corner.call(k,i/float(bays)),corner.call(k+1,(i+1.)/bays),wide*.09))

# A window in its frame, flat on a wall that looks along `out`.
func window(c:Vector3,out:Vector3,wide:float,tall:float,code="2f3835",bars=1) -> RefCounted:
 var right=Vector3.UP.cross(out).normalized()
 var size=func(w,h,d): return (right.abs()*w+Vector3.UP*h+out.abs()*d)
 tint("18323d").box(c+out*.02,size.call(wide,tall,.05),Vector3.ZERO,Vector2.ONE,0.)
 tint(code)
 for s in [-.5,.5]:
  box(c+right*s*(wide+.05)+out*.04,size.call(.07,tall+.12,.10),Vector3.ZERO,Vector2.ONE,0.)
  box(c+Vector3.UP*s*(tall+.05)+out*.04,size.call(wide+.12,.07,.10 if s>0. else .15),Vector3.ZERO,Vector2.ONE,0.)
 for i in bars: box(c+right*((i+1.)/(bars+1.)-.5)*wide+out*.045,size.call(.035,tall,.04),Vector3.ZERO,Vector2.ONE,0.)
 return self

# A boarded door with its frame and handle.
func door(foot:Vector3,out:Vector3,wide:float,tall:float,code:String,layer=PLANKS,frame_code="2f3835") -> RefCounted:
 var right=Vector3.UP.cross(out).normalized()
 var size=func(w,h,d): return (right.abs()*w+Vector3.UP*h+out.abs()*d)
 clad(code,layer).box(foot+Vector3.UP*tall*.5+out*.02,size.call(wide,tall,.06),Vector3.ZERO,Vector2.ONE,0.)
 tint(frame_code)
 for s in [-.5,.5]: box(foot+right*s*(wide+.08)+Vector3.UP*(tall*.5+.03)+out*.03,size.call(.09,tall+.06,.10),Vector3.ZERO,Vector2.ONE,0.)
 box(foot+Vector3.UP*(tall+.04)+out*.03,size.call(wide+.17,.09,.10),Vector3.ZERO,Vector2.ONE,0.)
 tint("b9a878").box(foot+right*wide*.36+Vector3.UP*tall*.47+out*.07,size.call(.05,.14,.05),Vector3.ZERO,Vector2.ONE,0.)
 return self

# Four walls, and a gable roof over them. Returns the height of the ridge.
func hut(w:float,d:float,foot:float,eaves:float,code:String,layer:int,roof:String,roof_layer:int,rise:float,over:float,ridge=0) -> float:
 clad(code,layer).slab(Vector3(-w*.5,foot,-d*.5),Vector3(w*.5,eaves,d*.5))
 for s in [-1.,1.]:
  if ridge==0: face([Vector3(s*w*.5,eaves,-d*.5),Vector3(s*w*.5,eaves,d*.5),Vector3(s*w*.5,eaves+rise,0.)],Vector3(s,0.,0.))
  else: face([Vector3(-w*.5,eaves,s*d*.5),Vector3(w*.5,eaves,s*d*.5),Vector3(0.,eaves+rise,s*d*.5)],Vector3(0.,0.,s))
 clad(roof,roof_layer)
 return gable(w,d,eaves,rise,over,ridge,.07)

# A railing along the floor between two points: a hand rail, a foot rail and bars.
func railing(a:Vector3,b:Vector3,tall=.95,gap=.17,wide=.028) -> RefCounted:
 var up=Vector3.UP*tall
 beam(a+up,b+up,.06,.045)
 beam(a+Vector3.UP*.10,b+Vector3.UP*.10,.035,.035)
 var n=maxi(1,roundi(a.distance_to(b)/gap))
 for i in n+1:
  var p=a.lerp(b,i/float(n))
  var post=i==0 or i==n
  slab(p+Vector3(-wide,0. if post else .1,-wide)*(.9 if post else .36),p+Vector3(wide,0.,wide)*(.9 if post else .36)+up)
 return self

# A flight of steps that climbs toward `way`.
func steps(foot:Vector3,way:Vector3,wide:float,count:int,rise=.17,tread=.30) -> RefCounted:
 var side=Vector3(way.z,0.,-way.x).abs()*wide*.5
 for i in count:
  var a=foot+way*tread*i-side
  var b=foot+way*tread*count+side+Vector3.UP*rise*(i+1)
  slab(Vector3(minf(a.x,b.x),a.y+rise*i-(.5 if i==0 else 0.),minf(a.z,b.z)),Vector3(maxf(a.x,b.x),b.y,maxf(a.z,b.z)))
 return self

# Roofs run from eaves that stand `over` beyond a w by d block. Both return the height of the ridge.
# ridge 0 runs along x, 1 along z.
func gable(w:float,d:float,eaves:float,rise:float,over:float,ridge=0,thick=.10) -> float:
 var before=frame
 if ridge==1:
  frame=before*Transform3D(Basis(Vector3.UP,PI*.5),Vector3.ZERO)
  var s=w
  w=d
  d=s
 var slope=rise/(d*.5)
 for side in [-1.,1.]:
  var low=Vector3(0.,eaves-over*slope,side*(d*.5+over))
  var x=Vector3.RIGHT*(w*.5+over)
  var top=Vector3(0.,eaves+rise,0.)
  var out=Vector3(0.,1.,side*slope).normalized()
  plate([low-x,low+x,top+x,top-x].map(func(p): return p+out*thick),thick,out)
 frame=before
 return eaves+rise+thick

func hip(w:float,d:float,eaves:float,rise:float,over:float,thick=.10) -> float:
 var long_z=d>w
 var short=minf(w,d)*.5
 var run=absf(d-w)*.5
 var slope=rise/short
 var drop=over*slope
 var a=w*.5+over
 var b=d*.5+over
 var r1=Vector3(0.,eaves+rise,-run) if long_z else Vector3(-run,eaves+rise,0.)
 var r2=-r1+Vector3.UP*(eaves+rise)*2.
 var c=[Vector3(-a,eaves-drop,-b),Vector3(a,eaves-drop,-b),Vector3(a,eaves-drop,b),Vector3(-a,eaves-drop,b)]
 var tilt=func(x,z): return Vector3(x*slope,1.,z*slope).normalized()
 var place=joint
 var sides=[[c[0],c[1],r1 if long_z else r2,r1],[c[1],c[2],r2,r1 if long_z else r2],[c[2],c[3],r1 if not long_z else r2,r2],[c[3],c[0],r1,r2 if long_z else r1]]
 var ways=[tilt.call(0.,-1.),tilt.call(1.,0.),tilt.call(0.,1.),tilt.call(-1.,0.)]
 for i in 4:
  var outline=[]
  for p in sides[i]: if outline.is_empty() or not outline[-1].is_equal_approx(p): outline.append(p)
  joint=Vector2(place.x,place.y+(1. if i%2 else 0.))
  plate(outline.map(func(p): return p+Vector3.UP*thick),thick,ways[i])
 joint=place
 return eaves+rise+thick

# Round tiles over the ridge and the corners of a hipped roof.
func caps(w:float,d:float,eaves:float,rise:float,over:float,r=.13,thick=.10):
 var long_z=d>w
 var run=absf(d-w)*.5
 var drop=over*rise/(minf(w,d)*.5)
 var top=eaves+rise+thick
 var ends=[Vector3(0.,top,-run),Vector3(0.,top,run)] if long_z else [Vector3(-run,top,0.),Vector3(run,top,0.)]
 if run>.1: rod(ends,r,8)
 for x in [-1.,1.]:
  for z in [-1.,1.]: rod([Vector3(x*(w*.5+over),eaves-drop+thick*.7,z*(d*.5+over)),ends[1 if (z if long_z else x)>0. else 0]],r*.85,7)

# ---- Simpler versions for the distance ----

# What is too thin to be seen from afar is left out there: bars, lamps, edges and sills.
const LEVELS=[.03,.06,.11,.2,.4,.8]

func levels() -> Dictionary:
 var all=indices.duplicate()
 for part in later: all.append_array(part[0])
 # Corners that share triangles make one piece.
 var root=range(points.size())
 var find=func(i:int) -> int:
  while root[i]!=i:
   root[i]=root[root[i]]
   i=root[i]
  return i
 for i in range(0,all.size(),3):
  var a=find.call(all[i])
  root[find.call(all[i+1])]=a
  root[find.call(all[i+2])]=a
 var area={}
 var box={}
 for i in range(0,all.size(),3):
  var k=find.call(all[i])
  var a=points[all[i]]
  area[k]=area.get(k,0.)+(points[all[i+1]]-a).cross(points[all[i+2]]-a).length()*.5
 for i in points.size():
  var k=find.call(i)
  box[k]=box[k].expand(points[i]) if box.has(k) else AABB(points[i],Vector3.ZERO)
 var wide={}
 for k in area:
  var size:Vector3=box[k].size
  var middling=size.x+size.y+size.z-size[size.max_axis_index()]-size[size.min_axis_index()]
  wide[k]=minf(maxf(middling,.001),area[k]/maxf(size.length(),.001))
 for part in holds:
  for i in range(part[0],part[1]): wide[find.call(indices[i])]=maxf(wide[find.call(indices[i])],part[2])
 var found={}
 var last=indices.size()
 for e in LEVELS:
  var rest=PackedInt32Array()
  for i in range(0,indices.size(),3):
   if wide[find.call(indices[i])]>=e: rest.append_array([indices[i],indices[i+1],indices[i+2]])
  if e>.05: for part in later: if part[1]>=e: rest.append_array(part[0])
  if rest.is_empty() or rest.size()>last*.9: continue
  found[e]=rest
  last=rest.size()
 return found

func add_to(rough:ImporterMesh): weld(rough,self,levels())

static func weld(rough:ImporterMesh,f,simpler:Dictionary):
 if f.indices.is_empty(): return
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=f.points
 arrays[Mesh.ARRAY_NORMAL]=f.normals
 arrays[Mesh.ARRAY_COLOR]=f.colors
 arrays[Mesh.ARRAY_TEX_UV]=f.uvs
 arrays[Mesh.ARRAY_TEX_UV2]=f.joints
 var parts:Array=f.sorted_out(f.indices)
 arrays[Mesh.ARRAY_INDEX]=parts[0]
 if parts[1].is_empty():
  rough.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays,[],simpler)
  return
 var far={}
 for e in simpler: far[e]=f.sorted_out(simpler[e])[0]
 rough.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays,[],far)
 rough.add_surface(Mesh.PRIMITIVE_TRIANGLES,f.only(arrays,parts[1]))

func draft() -> ImporterMesh:
 var rough=ImporterMesh.new()
 add_to(rough)
 return rough
