extends RefCounted
# Welds shapes into one vertex-coloured mesh. Boxes have softened edges, tubes and
# limbs are round, and every mesh gets simpler versions for the distance.
# The alpha of a colour tells paintwork.gdshaderinc what it covers.
const LIT=0.             # A lens that glows.
const PANE=.25           # Glass.
const CLEAR=.3           # Glass to look through. It becomes a surface of its own.
const CLOTH=.5           # Cloth, skin, leather and rubber.
const PRINT=.6           # The lettered band of a tyre.
const METAL=1.
const PANES=["18323d","1b2d36"]
const SOFT=.046          # Widest rounding of an edge, in metres.
var glazed=false         # Has glass to look through.
var points=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var uvs=PackedVector2Array()
var joints=PackedVector2Array()
var indices=PackedInt32Array()
var ink=Color.WHITE
var joint=Vector2.ZERO   # Which moving part of a vehicle this belongs to. See machine.gdshader.
var rigged=false
# Places everything added next.
var frame=Transform3D.IDENTITY

func tint(code:String,lit=false) -> RefCounted:
 ink=Color(code).srgb_to_linear()
 ink.a=LIT if lit else PANE if code in PANES else METAL
 return self

func pane(code="18323d") -> RefCounted:
 ink=Color(code).srgb_to_linear()
 ink.a=CLEAR
 glazed=true
 return self

func cloth(code:String) -> RefCounted:
 ink=Color(code).srgb_to_linear()
 ink.a=CLOTH
 return self

# The lettering on the side of a tyre: a flat ring round the x axis at c, which looks to side.
# edge is the radius inside and outside, each with its place along x.
func lettering(c:Vector3,side:float,inner:Vector2,outer:Vector2,code:String,parts=36):
 cloth(code)
 ink.a=PRINT
 var first=points.size()
 for i in parts+1:
  var a=TAU*i/parts
  for k in 2:
   var q:Vector2=inner if k==0 else outer
   put(c+Vector3(q.y,cos(a)*q.x,sin(a)*q.x),Vector3(side,0.,0.),Vector2(-side*a/PI,1.-k))
 for i in parts:
  var n=first+i*2
  tri(n,n+1,n+3)
  tri(n,n+3,n+2)

func put(p:Vector3,normal:Vector3,uv:Vector2) -> int:
 points.append(frame*p)
 normals.append((frame.basis*normal).normalized())
 colors.append(ink)
 uvs.append(uv)
 joints.append(joint)
 return points.size()-1

static func flat_uv(p:Vector3,normal:Vector3) -> Vector2:
 var n=normal.abs()
 if n.x>maxf(n.y,n.z): return Vector2(p.z,p.y)
 return Vector2(p.x,p.z) if n.y>=n.z else Vector2(p.x,p.y)

# Adds a triangle that faces the way its corners' normals point.
func tri(a:int,b:int,c:int):
 var turn=(points[c]-points[a]).cross(points[b]-points[a])
 if turn.dot(normals[a]+normals[b]+normals[c])<0.: indices.append_array([a,c,b])
 else: indices.append_array([a,b,c])

# ---- Flat pieces ----

# Corners may arrive in either order. The outward hint fixes the winding.
func face(corners:Array,outward:Vector3):
 var normal:Vector3=(corners[2]-corners[0]).cross(corners[1]-corners[0]).normalized()
 if normal.dot(outward)<0.:
  corners.reverse()
  normal=-normal
 var first=points.size()
 for p:Vector3 in corners: put(p,normal,flat_uv(p,normal))
 for i in range(1,corners.size()-1): indices.append_array([first,first+i,first+i+1])

# ---- Boxes ----

const SIDES=[[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]]
static var pattern=PackedInt32Array()

# A box whose top can narrow, for hulls, turrets, helmets and sandbags.
func box(p:Vector3,s:Vector3,turn=Vector3.ZERO,top=Vector2.ONE,soft=SOFT) -> RefCounted:
 var basis=Basis.from_euler(turn)
 var c=[]
 for y in [-.5,.5]:
  var shrink=top if y>0. else Vector2.ONE
  for corner in [Vector2(-.5,-.5),Vector2(.5,-.5),Vector2(.5,.5),Vector2(-.5,.5)]:
   c.append(p+basis*Vector3(corner.x*s.x*shrink.x,y*s.y,corner.y*s.z*shrink.y))
 var thin=minf(s.y,minf(s.x*minf(1.,top.x),s.z*minf(1.,top.y)))
 var bevel=minf(soft,thin*.24)
 if bevel<.0022:
  for side in SIDES:
   var middle=(c[side[0]]+c[side[1]]+c[side[2]]+c[side[3]])*.25
   face([c[side[0]],c[side[1]],c[side[2]],c[side[3]]],middle-p)
  return self
 var first=points.size()
 for side in SIDES:
  var normal:Vector3=(c[side[2]]-c[side[0]]).cross(c[side[1]]-c[side[0]]).normalized()
  if normal.dot(c[side[0]]+c[side[2]]-p*2.)<0.: normal=-normal
  for i in 4:
   var q:Vector3=c[side[i]]
   var a=q.direction_to(c[side[(i+1)%4]])
   var b=q.direction_to(c[side[(i+3)%4]])
   q+=(a+b)*bevel/maxf(.35,a.cross(b).length())
   put(q,normal,flat_uv(q,normal))
 if pattern.is_empty(): pattern=weave(first)
 for i in pattern: indices.append(first+i)
 return self

# The triangles between the 24 corner points, the same for every box.
func weave(first:int) -> PackedInt32Array:
 var start=indices.size()
 for k in 6: for t in [[0,1,2],[0,2,3]]: tri(first+k*4+t[0],first+k*4+t[1],first+k*4+t[2])
 var at=func(k,corner): return first+k*4+SIDES[k].find(corner)
 for a in 6:
  for b in range(a+1,6):
   var shared=SIDES[a].filter(func(q): return q in SIDES[b])
   if shared.size()<2: continue
   var ring=[at.call(a,shared[0]),at.call(a,shared[1]),at.call(b,shared[1]),at.call(b,shared[0])]
   tri(ring[0],ring[1],ring[2])
   tri(ring[0],ring[2],ring[3])
 for corner in 8:
  var three=range(6).filter(func(k): return corner in SIDES[k]).map(func(k): return at.call(k,corner))
  tri(three[0],three[1],three[2])
 var found=PackedInt32Array()
 for i in range(start,indices.size()): found.append(indices[i]-first)
 indices.resize(start)
 return found

# Any convex solid from its corners and the loops of its faces, with softened edges.
func solid(corners:Array,faces:Array,soft=.03):
 var middle=Vector3.ZERO
 for p:Vector3 in corners: middle+=p/corners.size()
 var at={}
 var edges={}
 var around={}
 for k in faces.size():
  var loop:Array=faces[k]
  var n=loop.size()
  var normal=Vector3.ZERO
  var center=Vector3.ZERO
  for i in n:
   normal+=(corners[loop[(i+1)%n]]-middle).cross(corners[loop[i]]-middle)
   center+=corners[loop[i]]/n
  normal=normal.normalized()
  if normal.dot(center-middle)<0.: normal=-normal
  var short=INF
  for i in n: short=minf(short,corners[loop[i]].distance_to(corners[loop[(i+1)%n]]))
  var ring=[]
  for i in n:
   var q:Vector3=corners[loop[i]]
   var a=q.direction_to(corners[loop[(i+1)%n]])
   var b=q.direction_to(corners[loop[(i+n-1)%n]])
   var open=a.cross(b).length()
   var inward=(a+b)/open if open>.05 else normal.cross(a)*signf(normal.cross(a).dot(center-q))
   q+=inward.limit_length(2.)*soft
   ring.append(put(q,normal,flat_uv(q,normal)))
   at[k*256+loop[i]]=ring[-1]
   var key=mini(loop[i],loop[(i+1)%n])*256+maxi(loop[i],loop[(i+1)%n])
   if not edges.has(key): edges[key]=[]
   edges[key].append(k)
   if not around.has(loop[i]): around[loop[i]]=[]
   around[loop[i]].append(k)
  for i in range(1,n-1): tri(ring[0],ring[i],ring[i+1])
 for key in edges:
  if edges[key].size()<2: continue
  var p:int=key/256
  var q:int=key%256
  var f:int=edges[key][0]*256
  var g:int=edges[key][1]*256
  tri(at[f+p],at[f+q],at[g+q])
  tri(at[f+p],at[g+q],at[g+p])
 for corner in around:
  var ring=around[corner].map(func(k): return at[k*256+corner])
  if ring.size()<3: continue
  var axis=Vector3.ZERO
  for i in ring: axis+=normals[i]
  axis=axis.normalized()
  var side=axis.cross(Vector3.UP if absf(axis.y)<.8 else Vector3.RIGHT).normalized()
  var up=axis.cross(side)
  ring.sort_custom(func(a,b): return atan2(normals[a].dot(up),normals[a].dot(side))<atan2(normals[b].dot(up),normals[b].dot(side)))
  for i in range(1,ring.size()-1): tri(ring[0],ring[i],ring[i+1])

# A convex side outline of (z,y) points, as wide as low at the bottom and high at the top.
func prism(outline:Array,low:float,high:float,soft=.03):
 var bottom=INF
 var top=-INF
 for p in outline:
  bottom=minf(bottom,p.y)
  top=maxf(top,p.y)
 var n=outline.size()
 var corners=[]
 for side in [-.5,.5]:
  for p in outline: corners.append(Vector3(side*lerpf(low,high,(p.y-bottom)/maxf(top-bottom,.001)),p.y,p.x))
 var faces=[range(n),range(n,n*2)]
 for i in n: faces.append([i,(i+1)%n,n+(i+1)%n,n+i])
 solid(corners,faces,soft)

# ---- Round pieces ----

# A capped cylinder or cone along the turned Y axis.
func tube(p:Vector3,low:float,high:float,length:float,turn=Vector3.ZERO,sides=10) -> RefCounted:
 var basis=Basis.from_euler(turn)
 var wide=maxf(low,high)
 # Bolts and nuts need no rounded rim.
 var tiny=wide<.05 and length<.08
 if tiny: sides=mini(sides,6)
 elif sides>5: sides=maxi(sides,clampi(roundi(7.+wide*26.),8,30))
 var soft=0. if tiny else minf(.03,minf(wide*.16,length*.22))
 var lean=Vector2(length,low-high).normalized()
 var rows=[]
 for end in [-1.,1.]:
  var r=low if end<0. else high
  var row=PackedInt32Array()
  for i in sides+1:
   var a=TAU*i/sides
   var out=Vector3(cos(a),0.,sin(a))
   var q=out*lerpf(low,high,.5+end*(.5-soft/length))+Vector3.UP*end*(length*.5-soft) if r>.001 else Vector3.UP*end*length*.5
   row.append(put(p+basis*q,basis*(out*lean.x+Vector3.UP*lean.y),Vector2(a*wide,q.y)))
  rows.append(row)
 for i in sides:
  tri(rows[0][i],rows[0][i+1],rows[1][i+1])
  tri(rows[0][i],rows[1][i+1],rows[1][i])
 for end in 2:
  var r=low if end==0 else high
  if r<=.001: continue
  var way=-1. if end==0 else 1.
  var ring=PackedInt32Array()
  for i in sides:
   var a=TAU*i/sides
   var q=Vector3(cos(a)*(r-soft),way*length*.5,sin(a)*(r-soft))
   ring.append(put(p+basis*q,basis*Vector3.UP*way,Vector2(q.x,q.z)))
  for i in range(1,sides-1): tri(ring[0],ring[i],ring[i+1])
  if tiny: continue
  for i in sides:
   tri(ring[i],ring[(i+1)%sides],rows[end][i+1])
   tri(ring[i],rows[end][i+1],rows[end][i])
 return self

# Skins closed rows of points, each with its last point on its first. Normals follow the surface.
func skin(rows:Array):
 var n:int=rows[0].size()
 var start=points.size()
 var far=0.
 var middles=[]
 for row in rows:
  var m=Vector3.ZERO
  for i in n-1: m+=row[i]/(n-1)
  middles.append(m)
 for j in rows.size():
  var before=maxi(j-1,0)
  var after=mini(j+1,rows.size()-1)
  if j: far+=middles[j].distance_to(middles[j-1])
  var along:Vector3=middles[after]-middles[before]
  for i in n:
   var p:Vector3=rows[j][i]
   var across:Vector3=rows[j][(i+1)%n if i<n-1 else 1]-rows[j][i-1 if i>0 else n-2]
   var normal=across.cross(rows[after][i]-rows[before][i])
   var out:Vector3=p-middles[j]
   if across.length_squared()<1e-9 or normal.length_squared()<1e-16: normal=along*(1. if j>rows.size()/2 else -1.)
   elif out.length_squared()>1e-9 and normal.dot(out)<0.: normal=-normal
   put(p,normal.normalized(),Vector2(float(i)/(n-1)*out.length()*TAU,far))
 for j in rows.size()-1:
  for i in n-1:
   var a=start+j*n+i
   if rows[j][i].distance_squared_to(rows[j][i+1])>1e-10: tri(a,a+1,a+n+1)
   if rows[j+1][i].distance_squared_to(rows[j+1][i+1])>1e-10: tri(a,a+n+1,a+n)

# An arm, a trunk or a boot: oval rings along a path, rounded off at closed ends.
# Each radius is a number, or a Vector2 of the half width along x and across it.
func limb(path:Array,radii:Array,sides=8,x=Vector3.RIGHT,closed=true) -> RefCounted:
 var rows=[]
 var n=path.size()
 for j in n:
  var along:Vector3=(path[mini(j+1,n-1)]-path[maxi(j-1,0)]).normalized()
  var side=(x-along*x.dot(along)).normalized()
  var up=side.cross(along)
  var r:Vector2=radii[j] if radii[j] is Vector2 else Vector2.ONE*radii[j]
  if closed and j==0:
   var tip=minf(r.x,r.y)*.5
   rows.append(ring(path[0]-along*tip,side,up,Vector2.ZERO,sides))
   rows.append(ring(path[0]-along*tip*.72,side,up,r*.66,sides))
  rows.append(ring(path[j],side,up,r,sides))
  if closed and j==n-1:
   var tip=minf(r.x,r.y)*.5
   rows.append(ring(path[j]+along*tip*.72,side,up,r*.66,sides))
   rows.append(ring(path[j]+along*tip,side,up,Vector2.ZERO,sides))
 skin(rows)
 return self

static func ring(c:Vector3,side:Vector3,up:Vector3,r:Vector2,sides:int) -> PackedVector3Array:
 var row=PackedVector3Array()
 for i in sides+1:
  var a=TAU*(i%sides)/sides
  row.append(c+side*cos(a)*r.x+up*sin(a)*r.y)
 return row

func ball(p:Vector3,size:Vector3,turn=Vector3.ZERO,sides=10,from=-1.,to=1.) -> RefCounted:
 var basis=Basis.from_euler(turn)
 var rows=[]
 var steps=maxi(3,sides/2)
 for j in steps+1:
  var a=lerpf(from,to,j/float(steps))*PI*.5
  var row=PackedVector3Array()
  for i in sides+1:
   var b=TAU*(i%sides)/sides
   row.append(p+basis*(Vector3(cos(b)*cos(a),sin(a),sin(b)*cos(a))*size))
  rows.append(row)
 skin(rows)
 return self

func commit() -> ArrayMesh: return draft().get_mesh()

# The triangles of the body, then those of glass to look through.
func sorted_out(list:PackedInt32Array) -> Array:
 if not glazed: return [list,PackedInt32Array()]
 var body=PackedInt32Array()
 var clear=PackedInt32Array()
 for i in range(0,list.size(),3): (clear if is_equal_approx(colors[list[i]].a,CLEAR) else body).append_array(list.slice(i,i+3))
 return [body,clear]

# A surface with just the corners that these triangles use.
static func only(arrays:Array,list:PackedInt32Array) -> Array:
 var place={}
 var kept=PackedInt32Array()
 var turned_list=PackedInt32Array()
 for i in list:
  if not place.has(i):
   place[i]=kept.size()
   kept.append(i)
  turned_list.append(place[i])
 var part=[]
 part.resize(Mesh.ARRAY_MAX)
 for k in Mesh.ARRAY_MAX:
  if arrays[k]==null or k==Mesh.ARRAY_INDEX: continue
  var row=arrays[k].duplicate()
  row.resize(kept.size())
  for n in kept.size(): row[n]=arrays[k][kept[n]]
  part[k]=row
 part[Mesh.ARRAY_INDEX]=turned_list
 return part

# Everything but the upload, so it can run on any thread.
func draft() -> ImporterMesh:
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_TEX_UV]=uvs
 if rigged: arrays[Mesh.ARRAY_TEX_UV2]=joints
 var parts=sorted_out(indices)
 arrays[Mesh.ARRAY_INDEX]=parts[0]
 var rough=ImporterMesh.new()
 rough.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays if parts[1].is_empty() else only(arrays,parts[0]))
 if not parts[1].is_empty(): rough.add_surface(Mesh.PRIMITIVE_TRIANGLES,only(arrays,parts[1]))
 if indices.size()>600: rough.generate_lods(60.,0.,[])
 return rough
