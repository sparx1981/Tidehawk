extends RefCounted

# Where roads meet. Every road stops short of the crossing and one flat piece
# of road fills the middle, with rounded corners that carry the edge line on.
const VERGE=1.36
const INNER=.6
# How a mouth is painted, held in the alpha of the vertex colour in fifths.
const ZEBRA=0
const STOP=2
const PLAIN=5
const REACH=12. # Metres of paint ahead of a mouth.

class Strip:
 var points:PackedVector2Array
 var along:PackedFloat32Array
 var levels:PackedFloat32Array
 var heights:PackedFloat32Array
 var banks:PackedFloat32Array
 var wide:PackedFloat32Array
 var seal:PackedFloat32Array
 var mark:PackedFloat32Array
 var kind:PackedFloat32Array
 var made=PackedColorArray() # Setts, wear, stones and red earth, from road_wear.gd.
 var slant=PackedFloat32Array() # How much higher the right edge is than the middle.
 var pits=[]
 var bins={} # The same by 8 metre stretch.
 var wet=[]
 var width=2.6
 var paving=.56
 var large=true
 var index=0
 var needs=[] # Distances along the road that must have a station.
 var gaps=[] # Stretches filled by a junction.
 var ways=[] # The direction of the road at each mouth.
 func length() -> float: return along[-1]
 func at(s:float) -> Vector2:
  var i=clampi(along.bsearch(s),1,along.size()-1)
  return points[i-1].lerp(points[i],clampf((s-along[i-1])/maxf(along[i]-along[i-1],.0001),0.,1.))
 func way(s:float) -> Vector2: return (at(minf(s+.8,length()))-at(maxf(s-.8,0.))).normalized()
 func filled(s:float) -> bool:
  for q in gaps: if s>q.x and s<q.y: return true
  return false
 # Across the road at a station. Mouths match the piece that fills the junction.
 func facing(i:int) -> Vector2:
  for q in ways: if absf(q[0]-along[i])<.01: return q[1].orthogonal()
  return (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized().orthogonal()
 func measure():
  along=PackedFloat32Array([0.])
  for i in range(1,points.size()): along.append(along[-1]+points[i].distance_to(points[i-1]))
 # Distance along the road of the point nearest to p, and how far off it is.
 func nearest(p:Vector2) -> Vector2:
  var best=Vector2(0.,INF)
  for i in range(1,points.size()):
   var q=Geometry2D.get_closest_point_to_segment(p,points[i-1],points[i])
   var d=p.distance_to(q)
   if d<best.y: best=Vector2(along[i-1]+points[i-1].distance_to(q),d)
  return best

class Arm:
 var strip:Strip
 var at=0. # Distance along the strip of the middle of the junction.
 var way=1. # Whether the arm runs with the strip or against it.
 var cut=0.
 var dir:Vector2
 var mouth:Vector2
 var angle=0.
 func settle():
  mouth=strip.at(at+way*cut)
  dir=strip.way(at+way*cut)*way
 func edge(u:float) -> Vector2: return mouth+Vector2(-dir.y,dir.x)*u*strip.width

class Joint:
 var pos:Vector2
 var arms:Array[Arm]=[]
 var height=-INF
 var town=false
 var large=true
 var through=[] # The two arms of the road that carries straight on.
 var rings=[] # One set of curves for each corner.
 var outline:PackedVector2Array
 var radius=0.

var strips:Array[Strip]=[]
var nodes:Array[Joint]=[]
var ends:Array[Arm]=[] # Roads that stop without meeting another.

func add(points:PackedVector2Array,levels:PackedFloat32Array,width:float,index:int,large:bool,paving:float):
 var s=Strip.new()
 s.points=points
 s.levels=levels
 s.width=width
 s.index=index
 s.large=large
 s.paving=paving
 s.measure()
 strips.append(s)

# ---- Plan ----

func plan(towns:Array):
 var loose:Array[Arm]=[]
 for s in strips:
  for side in 2:
   var arm=Arm.new()
   arm.strip=s
   arm.at=s.length()*side
   arm.way=1.-side*2.
   loose.append(arm)
 var bounds=[]
 for s in strips:
  var box=Rect2(s.points[0],Vector2.ZERO)
  for p in s.points: box=box.expand(p)
  bounds.append(box.grow(3.))
 while not loose.is_empty():
  var first:Arm=loose.pop_back()
  var p=first.strip.at(first.at)
  var group:Array[Arm]=[first]
  for i in range(loose.size()-1,-1,-1):
   if loose[i].strip.at(loose[i].at).distance_to(p)<2.5: group.append(loose.pop_at(i))
  var hosts=[]
  for i in strips.size():
   if not bounds[i].has_point(p) or group.any(func(a): return a.strip==strips[i]): continue
   var near=strips[i].nearest(p)
   if near.y<2.4: hosts.append([strips[i],near.x])
  if group.size()+hosts.size()<2:
   ends.append(first)
   continue
  var n=Joint.new()
  n.pos=hosts[0][0].at(hosts[0][1]) if not hosts.is_empty() else p
  for arm in group:
   arm.strip.points[0 if arm.at==0. else -1]=n.pos
   n.arms.append(arm)
  for host in hosts:
   for way in [-1.,1.]:
    var arm=Arm.new()
    arm.strip=host[0]
    arm.at=host[1]
    arm.way=way
    n.arms.append(arm)
  nodes.append(n)
  for town in towns: if town.distance_to(n.pos)<2.: n.town=true
  for arm in n.arms: if not arm.strip.large: n.large=false
 for s in strips:
  var last=s.length()
  s.measure()
  for n in nodes: for arm in n.arms: if arm.strip==s and arm.at==last: arm.at=s.length()
 for n in nodes: shape(n)
 for s in strips: lay_out(s)

# How far back each road stops, so every corner has room for a curve.
func shape(n:Joint):
 if n.arms.size()==2:
  for arm in n.arms: arm.strip.needs.append(arm.at)
  return
 var sweep=6. if n.large else 2.6
 for arm in n.arms:
  arm.cut=8. if n.large else 3.5
  arm.settle()
  arm.angle=arm.dir.angle()
 n.arms.sort_custom(func(a,b): return a.angle<b.angle)
 var count=n.arms.size()
 for step in 3:
  var cuts=[]
  for arm in n.arms: cuts.append(arm.strip.width*1.5)
  for i in count:
   var a=n.arms[i]
   var b=n.arms[(i+1)%count]
   var turn=fposmod(b.dir.angle()-a.dir.angle(),TAU)
   if turn>2.9: continue
   var wa=a.strip.width*VERGE
   var wb=b.strip.width*VERGE
   var room=sweep/tan(turn*.5)
   cuts[i]=maxf(cuts[i],(wb+wa*cos(turn))/sin(turn)+room)
   cuts[(i+1)%count]=maxf(cuts[(i+1)%count],(wa+wb*cos(turn))/sin(turn)+room)
  for i in count:
   n.arms[i].cut=minf(cuts[i],26.)
   n.arms[i].settle()
 var widest=2.3
 for i in count:
  for j in i:
   var turn=absf(angle_difference(n.arms[i].dir.angle(),n.arms[j].dir.angle()))
   if n.arms[i].strip==n.arms[j].strip: turn+=1.
   if count==3 and turn>widest:
    widest=turn
    n.through=[n.arms[j],n.arms[i]]
 if not n.through.is_empty() and n.through[0].way>n.through[1].way: n.through.reverse()
 for i in count:
  var a=n.arms[i]
  var b=n.arms[(i+1)%count]
  var rings=[]
  for u in [VERGE,1.,INNER]: rings.append(curve(a.edge(u),a.dir,b.edge(-u),b.dir,10))
  n.rings.append(rings)
  n.outline.append_array(rings[1])
 for p in n.outline: n.radius=maxf(n.radius,p.distance_to(n.pos))
 for arm in n.arms:
  arm.strip.needs.append_array([arm.at,arm.at+arm.way*arm.cut])
  arm.strip.ways.append([arm.at+arm.way*arm.cut,arm.dir*arm.way])
  arm.strip.gaps.append(Vector2(minf(arm.at,arm.at+arm.way*arm.cut),maxf(arm.at,arm.at+arm.way*arm.cut)))

# A curve that leaves the first mouth against its road and joins the second along it.
static func curve(a:Vector2,out_a:Vector2,b:Vector2,out_b:Vector2,steps:int) -> PackedVector2Array:
 var span=a.distance_to(b)/3.
 var ha=span
 var hb=span
 var cross=out_a.cross(out_b)
 if absf(cross)>.3:
  var corner=Geometry2D.line_intersects_line(a,out_a,b,out_b)
  if corner!=null and (corner-a).dot(out_a)<0. and (corner-b).dot(out_b)<0.:
   ha=corner.distance_to(a)*.58
   hb=corner.distance_to(b)*.58
 var line=PackedVector2Array()
 for i in steps+1: line.append(a.bezier_interpolate(a-out_a*ha,b-out_b*hb,b,float(i)/steps))
 return line

# Put stations at every mouth and work out width, paving and paint along the road.
func lay_out(s:Strip):
 s.needs.sort()
 var points=PackedVector2Array()
 var along=PackedFloat32Array()
 var levels=PackedFloat32Array()
 var k=0
 for i in s.points.size():
  while k<s.needs.size() and s.needs[k]<=s.along[i]:
   if along.is_empty() or s.needs[k]-along[-1]>.05:
    points.append(s.at(s.needs[k]))
    along.append(s.needs[k])
    if not s.levels.is_empty():
     var t=clampf((s.needs[k]-s.along[maxi(i-1,0)])/maxf(s.along[i]-s.along[maxi(i-1,0)],.0001),0.,1.)
     levels.append(lerpf(s.levels[maxi(i-1,0)],s.levels[i],t))
   k+=1
  if i>0 and i<s.points.size()-1 and s.needs.any(func(at): return absf(at-s.along[i])<.7): continue
  if not along.is_empty() and s.along[i]-along[-1]<.05: continue
  points.append(s.points[i])
  along.append(s.along[i])
  if not s.levels.is_empty(): levels.append(s.levels[i])
 s.points=points
 s.along=along
 s.levels=levels
 for list in [s.wide,s.seal,s.mark,s.kind]: list.resize(points.size())
 s.wide.fill(s.width)
 s.seal.fill(s.paving)
 s.mark.fill(REACH)
 s.kind.fill(PLAIN)
 for n in nodes:
  for arm in n.arms:
   if arm.strip!=s: continue
   var narrow=s.width
   if n.arms.size()==2: for other in n.arms: narrow=minf(narrow,other.strip.width)
   var style=PLAIN
   if n.town: style=ZEBRA
   elif n.large and not n.through.is_empty() and arm not in n.through and s.width>2.4: style=STOP
   var flat=[64.,120.] if n.town else [arm.cut+6.,arm.cut+30.]
   for i in points.size():
    var d=(along[i]-arm.at)*arm.way
    if d<-.01: continue
    if narrow<s.width: s.wide[i]=minf(s.wide[i],lerpf(narrow,s.width,smoothstep(2.,20.,d)))
    if n.large: s.seal[i]=maxf(s.seal[i],1.-smoothstep(flat[0],flat[1],d))
    if style!=PLAIN and d-arm.cut>-.01 and d-arm.cut<s.mark[i]:
     s.mark[i]=d-arm.cut
     s.kind[i]=style+(0 if arm.way>0. else 1)

# ---- Levels ----

# The lowest heights that clear the ground, respect the steepest grade of each
# road and give all the roads of a junction the same level.
func level(g):
 for n in nodes:
  for rings in n.rings:
   for ring in rings.slice(1):
    for p in ring: n.height=maxf(n.height,g.height(p.x,p.y)+(.315 if n.large else .11))
 for s in strips: relax(s,true)
 for step in 60:
  var dirty={}
  for n in nodes:
   var top=n.height
   for arm in n.arms:
    for i in held(arm): top=maxf(top,arm.strip.heights[i])
   n.height=top
   for arm in n.arms:
    for i in held(arm):
     if top-arm.strip.heights[i]>.0005: dirty[arm.strip]=true
     arm.strip.heights[i]=top
  if dirty.is_empty(): break
  for s in dirty: relax(s,false)

# The stations of an arm inside its junction, both ends included.
func held(arm:Arm) -> Array:
 var list=[]
 var i=clampi(arm.strip.along.bsearch(arm.at-.02),0,arm.strip.along.size()-1)
 while i>=0 and i<arm.strip.along.size() and absf(arm.strip.along[i]-arm.at)<arm.cut+.02:
  list.append(i)
  i+=int(arm.way)
 return list

func relax(s:Strip,smooth:bool):
 var h=s.heights
 var limit=.105 if s.large else .085
 var count=h.size()
 for step in (2 if smooth else 1):
  for i in range(1,count): h[i]=maxf(h[i],h[i-1]-limit*(s.along[i]-s.along[i-1]))
  for i in range(count-2,-1,-1): h[i]=maxf(h[i],h[i+1]-limit*(s.along[i+1]-s.along[i]))
  if smooth and step==0:
   var old=h.duplicate()
   for i in range(2,count-2): h[i]=maxf(old[i],(old[i-2]+old[i-1]+old[i]+old[i+1]+old[i+2])*.2)
 s.heights=h

# ---- Mesh ----

var st:SurfaceTool
var tone:Color
var wear # road_wear.gd
var wide=0. # Half the width of the road that carries on through, or 0.
var tangent=Plane(1.,0.,0.,1.)
var ground:Callable

func begin(seal:float,large:bool,height:Callable):
 st=fresh()
 wide=0.
 tone=Color(seal,0.,float(large),1.)
 ground=height

static func fresh() -> SurfaceTool:
 var s=SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 s.set_custom_format(0,SurfaceTool.CUSTOM_RGBA8_UNORM)
 s.set_custom_format(1,SurfaceTool.CUSTOM_RGBA8_UNORM)
 return s

# One corner: [position, lane position, height, crossing, distance along].
func put(v:Array):
 st.set_color(tone)
 st.set_uv(Vector2(v[1],v[4]))
 st.set_uv2(Vector2(v[3],REACH))
 st.set_tangent(tangent)
 st.set_custom(0,wear.kind(v[0],v[2]))
 st.set_custom(1,Color(0.,wear.fans(v[0]),wide/8.,0.))
 st.add_vertex(Vector3(v[0].x,v[2],v[0].y))

func tri(a:Array,b:Array,c:Array):
 var area:float=(b[0]-a[0]).cross(c[0]-a[0])
 if absf(area)<.0001: return
 for v in ([a,b,c] if area>0. else [a,c,b]): put(v)

func spot(p:Vector2,u:float,y:float,crossing:float,v=0.) -> Array:
 var h=y+.018*(1.-minf(1.,absf(u)))
 if absf(u)>1.: h=minf(y-.042,ground.call(p.x,p.y)-.08)
 return [p,u,h,crossing,v]

func rows(a:PackedVector2Array,ua:float,b:PackedVector2Array,ub:float,y:float,crossing:float):
 for i in a.size()-1:
  var q=[spot(a[i],ua,y,crossing),spot(a[i+1],ua,y,crossing),spot(b[i],ub,y,crossing),spot(b[i+1],ub,y,crossing)]
  tri(q[0],q[1],q[2])
  tri(q[1],q[3],q[2])

func finish() -> ArrayMesh:
 st.generate_normals()
 return st.commit()

func patch(n:Joint,height:Callable) -> ArrayMesh:
 begin(1. if n.large else .07,n.large,height)
 var y=n.height
 var count=n.arms.size()
 for rings in n.rings:
  rows(rings[0],VERGE,rings[1],1.,y,1.)
  rows(rings[1],1.,rings[2],INNER,y,1.)
 if n.through.is_empty():
  var middle=spot(n.pos,0.,y,1.)
  for i in count:
   fan(middle,n.rings[i][2],y)
   # Across the mouth of the next road.
   mouth(middle,n.arms[(i+1)%count],y)
  return finish()
 # The main road carries its centre line on. The side road opens into it.
 var a:Arm=n.through[0]
 var b:Arm=n.through[1]
 var va=(a.at+a.way*a.cut)/a.strip.width
 var vb=(b.at+b.way*b.cut)/b.strip.width if a.strip==b.strip else va+a.mouth.distance_to(b.mouth)/a.strip.width
 var side:Arm
 for arm in n.arms: if arm not in n.through: side=arm
 var lines=[]
 for u in [-INNER,0.,INNER]:
  # Mouths face opposite ways, so the same side has opposite signs.
  lines.append(curve(a.edge(u),a.dir,b.edge(-u),b.dir,10))
 var run=(b.mouth-a.mouth).normalized()
 var across=run.orthogonal()
 tangent=Plane(across.x,0.,across.y,1.)
 var sign_u=signf((lines[2][5]-lines[1][5]).dot(across))
 wide=a.strip.width
 for k in 2:
  for i in 10:
   var q=[]
   for j in [0,1]:
    for m in [0,1]:
     q.append(spot(lines[k+m][i+j],(k+m-1)*INNER*sign_u,y,0.,lerpf(va,vb,(i+j)/10.)))
   tri(q[0],q[1],q[2])
   tri(q[1],q[3],q[2])
 tangent=Plane(1.,0.,0.,1.)
 wide=0.
 var near=lines[0] if lines[0][5].distance_to(side.mouth)<lines[2][5].distance_to(side.mouth) else lines[2]
 var hub=spot(near[5],INNER,y,1.)
 for i in count:
  var first=n.arms[i]
  var second=n.arms[(i+1)%count]
  if first==side or second==side: fan(hub,n.rings[i][2],y)
 mouth(hub,side,y)
 return finish()

func fan(hub:Array,line:PackedVector2Array,y:float):
 for i in line.size()-1: tri(hub,spot(line[i],INNER,y,1.),spot(line[i+1],INNER,y,1.))

func mouth(hub:Array,arm:Arm,y:float):
 var middle=spot(arm.mouth,0.,y,1.)
 tri(hub,spot(arm.edge(-INNER),INNER,y,1.),middle)
 tri(hub,middle,spot(arm.edge(INNER),INNER,y,1.))

# A rounded end for a street that leads nowhere.
func cap(arm:Arm,height:Callable) -> ArrayMesh:
 var s=arm.strip
 var i=0 if arm.at==0. else s.points.size()-1
 var forward=-s.way(arm.at)*arm.way
 begin(s.seal[i],s.large,height)
 var lines=[]
 for u in [VERGE,1.,INNER,0.]:
  var line=PackedVector2Array()
  for k in 13: line.append(s.points[i]+forward.rotated(PI*(k/12.-.5))*u*s.width)
  lines.append(line)
 rows(lines[0],VERGE,lines[1],1.,s.heights[i],1.)
 rows(lines[1],1.,lines[2],INNER,s.heights[i],1.)
 rows(lines[2],INNER,lines[3],0.,s.heights[i],1.)
 return finish()
