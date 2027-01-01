extends Node3D

# Mistfall Gorge: cliffs on three sides of the lake, streams that fall from them, and the
# reservoir behind the dam. The ground is a finer patch, like a beach, saved in
# land/gorge.f32 by tools/land/gorge.gd. Water above sea level is for looks: under it the
# ground is a shallow floor, so nothing can sink there.
const Terrain=preload("res://mainland.gd")
const FINE=5                  # Squares of this patch along each side of a coarse one.
# A frame laid along the lake: x runs up it in metres, y runs across it to the east.
const AT=Vector2(-1395.,-1500.)
const ALONG=Vector2(.35097,-.93639)
const ACROSS=Vector2(.93639,.35097)
const REACH=Rect2(60.,-300.,650.,600.)
const WING=78.                # Half the length of the dam.
const HALF=62.                # From the middle of the lake to the foot of the cliffs.
const DAM=338.                # Upstream face of the dam.
const CREST=37.4
const LEVEL=34.               # Surface of the reservoir, and its floor.
const FLOOR=33.15
const HEAD=Vector2(430.,0.)   # The reservoir ends in half an ellipse.
const ROUND=Vector2(120.,92.)
# side: 1 east, -1 west. u: where it falls. lip: height of the edge. pool: how far back it rises.
# wide: half the width of the water. sheer: falls free, or from ledge to ledge.
const FALLS=[
 {"side":1.,"u":206.,"lip":44.,"pool":62.,"round":15.,"wide":5.6,"sheer":true},
 {"side":1.,"u":256.,"lip":41.5,"pool":50.,"round":9.,"wide":2.1,"sheer":true},
 {"side":-1.,"u":236.,"lip":37.,"pool":56.,"round":11.,"wide":3.4,"sheer":false}]
static var rough:FastNoiseLite
var square:Rect2i
var origin:Vector2
var values:PackedFloat32Array
var size:Vector2i
var field:Image
var step=4.

static func local(p:Vector2) -> Vector2: return Vector2((p-AT).dot(ALONG),(p-AT).dot(ACROSS))

static func world(q:Vector2) -> Vector2: return AT+ALONG*q.x+ACROSS*q.y

static func grain(p:Vector2) -> float:
 if rough==null:
  rough=FastNoiseLite.new()
  rough.seed=411
  rough.frequency=.02
 return rough.get_noise_2dv(p)

# Metres from the foot of the cliffs. Below zero is water.
static func inland(q:Vector2) -> float:
 if q.x>HEAD.x:
  var out=q-HEAD
  var r=(out/ROUND).length()
  return out.length()*(1.-1./maxf(r,.05)) if r>.05 else -ROUND.y
 return absf(q.y)-lerpf(HALF,ROUND.y,smoothstep(DAM,HEAD.x,q.x))

static func rim(q:Vector2) -> float:
 var n=grain(q*.55+Vector2(900.,0.))
 return lerpf(46. if q.y>0. else 40.,42.,smoothstep(DAM-50.,DAM+60.,q.x))+n*6.

# Height at a distance from the water, on a cliff with two ledges or on a sheer one.
static func cliff(d:float,top:float,ledges:float) -> float:
 var k=top/46.
 var steps=[[-7.,-5.],[-1.,-.6],[1.5,2.],[6.,14.*k],[13.,16.6*k],[18.,30.5*k],[26.,33.6*k],[31.,44.*k],[42.,46.*k]]
 var y=-5.
 for i in steps.size()-1:
  if d>=steps[i][0]: y=lerpf(steps[i][1],steps[i+1][1],clampf((d-steps[i][0])/(steps[i+1][0]-steps[i][0]),0.,1.))
 var wall=lerpf(-5.,top*.97,smoothstep(-5.,7.,d))+top*.03*smoothstep(7.,24.,d)
 return lerpf(wall,y,ledges)

# The course of a stream from the pool to the lip: x up the lake, y metres inland.
static func course(fall:Dictionary,s:float) -> Vector2: return Vector2(fall.u+7.*sin(s*.062)*smoothstep(2.,20.,s),s)

static func bed(fall:Dictionary,s:float) -> float: return fall.lip-.75+1.5*smoothstep(0.,fall.pool,s)

static func shape(p:Vector2,base:float) -> float:
 var q=local(p)
 if not REACH.has_point(q): return base
 var east=smoothstep(95.,182.,q.x)
 var west=smoothstep(135.,215.,q.x)
 var strong=lerpf(west,east,smoothstep(-18.,18.,q.y))
 strong*=1.-smoothstep(HEAD.x+ROUND.x+95.,REACH.end.x-4.,q.x)
 if strong<=0.: return base
 var calm=smoothstep(20.,52.,absf(q.x-DAM+10.))        # Flat walls where the dam meets them.
 var side=signf(q.y)
 var d=inland(q)
 for fall in FALLS: if side==fall.side: calm*=lerpf(1.,smoothstep(4.,20.,absf(q.x-fall.u)),.75)
 var edge=d+calm*(grain(p*1.1)*11.+grain(p*3.7)*4.)
 var top=rim(q)
 var ledges=calm
 var lake=cliff(edge,top,ledges) if edge>-7. else lerpf(-5.,-14.,smoothstep(-7.,-34.,edge))
 if edge<0.: lake=minf(lake,base)
 var still=FLOOR
 if d>0.: still=lerpf(FLOOR,35.4,smoothstep(0.,6.,d))+(top-35.4)*smoothstep(4.,34.,edge)
 var h=lerpf(lake,still,smoothstep(DAM-4.,DAM+4.,q.x))
 # Behind the edge the ground rises a little, then runs down to the country around.
 if d>20.:
  var spur=grain(q*.31+Vector2(0.,-700.))
  var hump=top+(5.+spur*9.)*smoothstep(38.,84.,d)
  h=lerpf(maxf(h,lerpf(h,hump,smoothstep(20.,46.,d))),base,smoothstep(84.,152.+42.*clampf(spur*1.8,-1.,1.),d))
 for fall in FALLS:
  if side!=fall.side or absf(q.x-fall.u)>40. or d<-6. or d>fall.pool+30.: continue
  # The pool first, so that the stream cuts through its bank.
  var pond=Vector2(q.x-course(fall,fall.pool).x,d-fall.pool).length()
  if pond<fall.round+13.: h=lerpf(bed(fall,fall.pool)-.35+3.4*smoothstep(fall.round-3.,fall.round+6.,pond),h,smoothstep(fall.round+3.,fall.round+13.,pond))
  var s=clampf(d,0.,fall.pool)
  var mid=course(fall,s)
  var gap=Vector2(q.x-mid.x,maxf(0.,d-s)).length()
  var wide:float=fall.wide
  var floor_here=bed(fall,s)
  # A notch in the edge, with a bank on each side.
  if d>=1.:
   var banked=floor_here+2.6*smoothstep(wide*.8,wide+6.,gap)
   h=minf(h,lerpf(banked,h,smoothstep(wide+4.,wide+15.,gap))) if s>fall.pool-fall.round else lerpf(banked,h,smoothstep(wide+4.,wide+15.,gap))
 return lerpf(base,h,strong)

# Does an area reach into the gorge?
func inside(area:Rect2) -> bool: return area.intersects(Rect2(origin,Vector2(size)*step))

# Under the reservoir, a pool or a stream. Nothing grows here.
static func wet(p:Vector2) -> bool:
 var q=local(p)
 if not REACH.has_point(q): return false
 var d=inland(q)
 if q.x>DAM and d<2.5: return true
 for fall in FALLS:
  if signf(q.y)!=fall.side or absf(q.x-fall.u)>34. or d<-9. or d>fall.pool+fall.round+3.: continue
  if Vector2(q.x-course(fall,fall.pool).x,d-fall.pool).length()<fall.round+2.5: return true
  if d<=fall.pool and absf(q.x-course(fall,maxf(d,0.)).x)<fall.wide+1.6: return true
 return false

# What is built here: the heights of the dam and the terraces at its foot. Zero is nothing.
static func top_at(p:Vector2,margin=0.) -> float:
 var q=local(p)
 if absf(q.y)>WING+margin or q.x>DAM+11.+margin or q.x<DAM-50.-margin: return 0.
 if q.x>DAM-5.5-margin: return CREST if q.x<DAM+5.+margin or absf(absf(q.y)-60.)<4.+margin else 0.
 var tall=Monuments.face_at_u(DAM-q.x) if q.x>DAM-30.-margin else 0.
 if absf(absf(q.y)-39.5)<18.5+margin and q.x>DAM-48.5-margin: tall=maxf(tall,2.2)
 if q.y>24.-margin and q.y<55.+margin and q.x>DAM-43.5-margin and q.x<DAM-31.+margin: tall=maxf(tall,14.3 if absf(q.y-39.5)<11.5+margin and absf(q.x-DAM+37.4)<2.8+margin else 12.)
 for tower in PYLONS: if q.distance_to(tower)<2.5+margin: tall=maxf(tall,1.)
 return tall

# ---- The ground ----

func layout(w):
 var box=Rect2(world(REACH.position),Vector2.ZERO)
 for corner in [Vector2(REACH.end.x,REACH.position.y),Vector2(REACH.position.x,REACH.end.y),REACH.end]: box=box.expand(world(corner))
 var from=Vector2i(((box.position-w.ORIGIN)/w.CELL).floor())
 square=Rect2i(from,Vector2i(((box.end-w.ORIGIN)/w.CELL).ceil())-from)
 origin=w.ORIGIN+Vector2(from)*w.CELL
 step=w.CELL/FINE
 size=square.size*FINE+Vector2i.ONE

# The rim keeps the old ground, so the patch meets its neighbours.
func sculpt(w) -> PackedFloat32Array:
 var made=PackedFloat32Array()
 made.resize(size.x*size.y)
 for z in size.y:
  for x in size.x:
   var base:float=w.grid_height(Vector2(square.position)+Vector2(x,z)/FINE)
   var rim_here=x==0 or z==0 or x==size.x-1 or z==size.y-1
   made[z*size.x+x]=base if rim_here else shape(origin+Vector2(x,z)*step,base)
 return made

func carve(w):
 layout(w)
 values=FileAccess.get_file_as_bytes("res://land/gorge.f32").to_float32_array()
 if values.size()!=size.x*size.y: values=sculpt(w)
 field=Image.create_from_data(size.x,size.y,false,Image.FORMAT_RF,values.to_byte_array())
 for z in square.size.y:
  for x in square.size.x:
   w.elevations[(square.position.y+z)*w.SIZE.x+square.position.x+x]=values[(z*size.x+x)*FINE]

func height(w,p:Vector2) -> float: return w.sample_height(field,(p-origin)/step)

func build_ground(material:Material):
 for z in range(0,size.y-1,37):
  for x in range(0,size.x-1,37):
   var tile=Terrain.make_tile(material,values,size,origin,Vector2i(x,z),37,step)
   if tile==null: continue
   tile.visibility_range_end=1900.
   ground_node.add_child(tile)
   tile.create_trimesh_collision()

# ---- Water ----

const Monuments=preload("res://monuments.gd")
const GRAVITY=9.81
var ground_node:=Node3D.new()
var places:=Node3D.new()       # The dam and what stands round it.
var plunges=[]                 # Where falling water lands: the place, its width and its strength.
var still:ShaderMaterial
var torrent:ShaderMaterial
var spume:ShaderMaterial

func ground(q:Vector2) -> float:
 var p=(world(q)-origin)/step
 var i=Vector2i(p.floor()).clamp(Vector2i.ZERO,size-Vector2i(2,2))
 var uv=p-Vector2(i)
 var k=i.y*size.x+i.x
 if uv.x>=uv.y: return values[k]+uv.x*(values[k+1]-values[k])+uv.y*(values[k+size.x+1]-values[k+1])
 return values[k]+uv.y*(values[k+size.x]-values[k])+uv.x*(values[k+size.x+1]-values[k+size.x])

static func spot(q:Vector2,y:float) -> Vector3:
 var p=world(q)
 return Vector3(p.x,y,p.y)

# A level surface over every square of the ground it covers. The color holds the depth.
func sheet(level:float,inside:Callable) -> MeshInstance3D:
 var vertices=PackedVector3Array()
 var colors=PackedColorArray()
 var indices=PackedInt32Array()
 var known={}
 for z in size.y-1:
  for x in size.x-1:
   var i=z*size.x+x
   if minf(minf(values[i],values[i+1]),minf(values[i+size.x],values[i+size.x+1]))>level: continue
   if not inside.call(local(origin+(Vector2(x,z)+Vector2.ONE*.5)*step)): continue
   var corner=[]
   for o in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
    var at=Vector2i(x,z)+o
    if not known.has(at):
     known[at]=vertices.size()
     var p=origin+Vector2(at)*step
     vertices.append(Vector3(p.x,level,p.y))
     colors.append(Color(clampf(level-values[at.y*size.x+at.x],0.,1.),0.,0.))
    corner.append(known[at])
   for n in [0,1,2,0,2,3]: indices.append(corner[n])
 var normals=PackedVector3Array()
 normals.resize(vertices.size())
 normals.fill(Vector3.UP)
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var node=MeshInstance3D.new()
 node.mesh=mesh
 node.material_override=still
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(node)
 return node

# One strand of a fall: from its pool along the bed, off the edge and down to the lake.
# Each point is a place, the seconds to get there and how white the water is.
func strand(fall:Dictionary,across:float,veil:float) -> Array:
 var line=[]
 var clock=0.
 var s:float=fall.pool-fall.round+3.
 var at=func(back:float) -> Vector2: return Vector2(course(fall,maxf(0.,back)).x+across,fall.side*(HALF+back))
 if veil<=0.:
  while s>1.:
   var q:Vector2=at.call(s)
   var y=minf(fall.lip+1.,maxf(bed(fall,s)+.5,ground(at.call(s)-Vector2(across,0.))+.28))
   line.append([spot(q,y),clock,smoothstep(8.,1.,s)*.35])
   s-=2.6
   clock+=2.6/1.9
 s=1.
 var y=maxf(bed(fall,1.)+.5,ground(at.call(1.)-Vector2(across,0.))+.28)
 var lag=1.+.16*sin(across*2.3+fall.u)+.10*sin(across*5.1)
 var fast:float=(3.0 if fall.sheer else 2.0)*lag+veil*1.3
 var drop=.4
 var white=.45
 var last=Vector2(s,y)
 var run=0.
 for n in 400:
  var dt=.035
  drop+=GRAVITY*dt
  y-=drop*dt
  s-=fast*dt
  clock+=dt
  var under=ground(at.call(s))+.34+veil*.55
  if s>-HALF*.3 and y<under:
   # It strikes a ledge, breaks up and runs on.
   y=under
   drop=minf(drop,1.6)
   white=1.
  white=minf(1.,white+dt*.9)
  run+=last.distance_to(Vector2(s,y))
  last=Vector2(s,y)
  if y<=.05:
   line.append([spot(at.call(s),.05),clock,1.])
   break
  if run>1.5:
   run=0.
   line.append([spot(at.call(s),y),clock,white])
 return line

func ribbon(strands:Array,wide:float,veil:float,st:SurfaceTool,first:int) -> int:
 var rows=0
 for line in strands: rows=maxi(rows,line.size())
 var n=strands.size()
 var at=func(line:Array,t:float) -> Array:
  var f=t*(line.size()-1)
  var i=mini(int(f),line.size()-2)
  var a=line[i]
  var b=line[i+1]
  return [a[0].lerp(b[0],f-i),lerpf(a[1],b[1],f-i),lerpf(a[2],b[2],f-i)]
 var grid=[]
 for r in rows:
  var row=[]
  for line in strands: row.append(at.call(line,float(r)/(rows-1)))
  grid.append(row)
 for r in rows:
  for c in n:
   var here=grid[r][c]
   var down:Vector3=grid[mini(r+1,rows-1)][c][0]-grid[maxi(r-1,0)][c][0]
   var over:Vector3=grid[r][mini(c+1,n-1)][0]-grid[r][maxi(c-1,0)][0]
   var normal=over.cross(down).normalized()
   if normal.y<0.: normal=-normal
   var t=c/float(n-1)
   st.set_normal(normal)
   st.set_uv(Vector2((t-.5)*wide*2.+veil*7.,here[1]))
   st.set_color(Color(here[2],minf(t,1.-t)*minf(5.,wide*1.6),veil))
   st.add_vertex(here[0])
   if r and c:
    var k=first+r*n+c
    for i in [k-n-1,k-1,k-n,k-n,k-1,k]: st.add_index(i)
 return first+rows*n

func pour(fall:Dictionary):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var n=clampi(int(fall.wide*1.6)+2,5,11)
 var main=[]
 var veil=[]
 for i in n:
  var x=lerpf(-1.,1.,i/float(n-1))*fall.wide
  main.append(strand(fall,x,0.))
  veil.append(strand(fall,x*1.12,1.))
 var next=ribbon(main,fall.wide,0.,st,0)
 ribbon(veil,fall.wide*1.12,1.,st,next)
 var node=MeshInstance3D.new()
 node.mesh=st.commit()
 node.material_override=torrent
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.visibility_range_end=2200.
 add_child(node)
 var end:Vector3=main[n/2][-1][0]
 plunges.append([end,fall.wide,1. if fall.sheer else .7])
 mist(end,Vector3(ACROSS.x,0.,ACROSS.y)*-fall.side,fall.wide,fall.wide*.55+3.2,1. if fall.sheer else .75)

# Water through an open gate and down the face of the dam.
func gate(x:float):
 var half=4.6
 var course_down=[[7.,LEVEL,0.],[2.,LEVEL,.1],[0.,LEVEL-.10,.25],[-3.,33.25,.5],[-7.,31.05,.8],[-11.,27.0,1.],[-17.,19.55,1.],[-23.,12.1,1.],[-28.,5.95,1.],[-31.,3.75,1.],[-34.,3.05,1.],[-37.,3.45,1.],[-40.,2.95,1.],[-43.,1.6,1.],[-45.,.1,1.]]
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var strands=[]
 for i in 9:
  var t=lerpf(-1.,1.,i/8.)
  var line=[]
  var clock=0.
  var speed=2.
  for k in course_down.size():
   var c=course_down[k]
   if k:
    var b=course_down[k-1]
    speed=maxf(speed,sqrt(maxf(4.,2.*GRAVITY*(LEVEL-c[1])*.55)))
    clock+=Vector2(c[0]-b[0],c[1]-b[1]).length()/speed
   var bump=.14*sin(t*9.+k*1.7+x)*c[2]
   line.append([spot(Vector2(DAM+c[0]-(.9*absf(t) if k>12 else 0.),x+t*half*(1. if k<11 else 1.05)),c[1]+bump),clock,c[2]])
  strands.append(line)
 ribbon(strands,half,0.,st,0)
 var node=MeshInstance3D.new()
 node.mesh=st.commit()
 node.material_override=torrent
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.visibility_range_end=2200.
 add_child(node)
 var end=spot(Vector2(DAM-46.,x),0.)
 plunges.append([end,5.,.9])
 mist(end,Vector3(-ALONG.x,0.,-ALONG.y),4.6,5.4,.85)

func mist(at:Vector3,out:Vector3,wide:float,tall:float,strength:float):
 var rng=RandomNumberGenerator.new()
 rng.seed=int(at.x*7.+at.z*13.)
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 var quad=QuadMesh.new()
 quad.size=Vector2.ONE*2.
 batch.mesh=quad
 batch.instance_count=clampi(int(wide*2.4)+5,8,18)
 var side=out.cross(Vector3.UP)
 for i in batch.instance_count:
  var from=side*rng.randf_range(-1.,1.)*wide+out*rng.randf_range(-.5,1.5)+Vector3.UP*.3
  var way=(out*rng.randf_range(.5,1.)+side*rng.randf_range(-.6,.6))*tall*1.15
  batch.set_instance_transform(i,Transform3D(Basis(side,Vector3.UP,way),from))
  batch.set_instance_custom_data(i,Color(tall*rng.randf_range(.55,1.),rng.randf_range(.13,.24),rng.randf(),strength*rng.randf_range(.22,.42)))
 var node=MultiMeshInstance3D.new()
 node.multimesh=batch
 node.material_override=spume
 node.position=at
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.custom_aabb=AABB(Vector3(-wide-tall*3.,-tall,-wide-tall*3.),Vector3((wide+tall*3.)*2.,tall*3.,(wide+tall*3.)*2.))
 node.visibility_range_end=900.
 add_child(node)

# ---- Everything that stands or flows here ----

func material(shader:Shader,g) -> ShaderMaterial:
 var m=ShaderMaterial.new()
 m.shader=shader
 m.set_shader_parameter("wear",g.WEAR)
 if shader!=preload("res://spume.gdshader"): m.set_shader_parameter("swell",preload("res://swell.png"))
 return m

static func heading() -> float: return atan2(-ALONG.x,-ALONG.y)

func build(g,ground_material:Material):
 add_child(ground_node)
 build_ground(ground_material)
 still=material(preload("res://still_water.gdshader"),g)
 torrent=material(preload("res://torrent.gdshader"),g)
 spume=material(preload("res://spume.gdshader"),g)
 sheet(LEVEL,func(q): return q.x>DAM-2. and inland(q)<8.)
 for fall in FALLS:
  sheet(fall.lip+1.,func(q): return signf(q.y)==fall.side and Vector2(q.x-course(fall,fall.pool).x,inland(q)-fall.pool).length()<fall.round+6.)
  pour(fall)
 for x in [-11.2,0.,11.2]: gate(x)
 add_child(places)
 Monuments.piece(places,"dam",spot(Vector2(DAM,0.),0.),heading())
 Monuments.piece(places,"powerhouse",spot(Vector2(DAM-39.5,39.5),0.),heading())
 Monuments.piece(places,"switchyard",spot(Vector2(DAM-39.5,-39.5),0.),heading())
 var towers=[]
 for q in PYLONS:
  var p=spot(q,ground(q)-.3)
  towers.append(p)
  Monuments.piece(places,"pylon",p,heading()+PI*.5)
 wires(towers)
 # White water on the lake under each fall. tide.gdshader has room for six.
 var marks=[]
 for p in plunges: marks.append(Vector4(p[0].x,p[0].z,p[1]+2.6,p[2]))
 g.sea_material.set_shader_parameter("plunge",marks)

# Fishing boats to borrow: at the low shore, and at the landing of the power house.
const SHORE=Vector2(-44.,-5.)
const LANDING=Vector2(DAM-52.6,49.)
const PYLONS=[Vector2(322.,-96.),Vector2(300.,-170.),Vector2(262.,-238.)]

# Cables sag from the gantry at the foot of the dam up to the pylons.
func wires(towers:Array):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var along=Vector3(ALONG.x,0.,ALONG.y)
 var hooks=[[]]
 for k in [-14.,-8.,-2.,2.,8.,14.]: hooks[0].append(spot(Vector2(DAM-32.8,-39.5+k),12.8))
 for p in towers:
  var row=[]
  for s in [-1.,1.]: for y in [15.5,19.,22.5]: row.append(p+along*s*(4.5-(y-15.5)*.18)+Vector3.UP*(y-1.5))
  hooks.append(row)
 var k=0
 for n in hooks.size()-1:
  for i in 6:
   var a:Vector3=hooks[n][i]
   var b:Vector3=hooks[n+1][i]
   var sag=a.distance_to(b)*.05
   for j in 15:
    var t=j/14.
    var p=a.lerp(b,t)-Vector3.UP*sag*4.*t*(1.-t)
    for w in [-1.,1.]:
     st.set_normal((b-a-Vector3.UP*sag*4.*(1.-2.*t)).normalized())
     st.set_uv(Vector2(w,t))
     st.add_vertex(p)
    if j: for c in [k-2,k-1,k,k,k-1,k+1]: st.add_index(c)
    k+=2
 var node=MeshInstance3D.new()
 node.mesh=st.commit()
 node.material_override=ShaderMaterial.new()
 node.material_override.shader=preload("res://wire.gdshader")
 node.visibility_range_end=900.
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(node)
