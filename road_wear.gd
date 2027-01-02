extends RefCounted

# What each stretch of road is made of and how worn it is: setts in old towns and on steep
# climbs, stones in the hills, red earth in the rainforest, and holes, dips and sunken edges
# that wheels feel. The numbers go to road.gdshader with every corner of the road.
const ROWS=.36             # Metres between rows of corners where the road is not flat.
const HOLE=0               # Broken through to the earth below.
const DIP=1                # Sunken, but whole.
class Pit:
 var at=0.                 # Along the road, and metres from its middle.
 var off=0.
 var radius=.6
 var depth=.06
 var turn=0.
 var kind=HOLE
 # How far down the road is at a point, and how much of it is broken.
 func down(along:float,across:float) -> float:
  var d=Vector2(along-at,across-off)
  var far=d.length()
  if far>radius*1.3: return 0.
  var a=d.angle()+turn
  var edge=radius*(1.+.14*sin(a*3.)+.09*sin(a*5.+turn))
  return 1.-smoothstep(.3 if kind==HOLE else .1,1.,far/edge)

var field=FastNoiseLite.new()
var old=[]                 # Town centres with setts: place, radius, laid in fans.
var land:Callable          # The landscape at a point, from forest.gd.
var counts=[0,0,0.,0.,0.]  # Holes, dips, metres of setts, of road, and of road without asphalt.
var paved=0                # The first roads on the list are main roads.

func setup(g,towns:Array):
 field.seed=870
 field.frequency=.0042
 field.fractal_octaves=3
 land=func(p:Vector2,y:float) -> int: return g.forest.biome(p,y,0.)
 var k=0
 for t in towns:
  # Every third town is newer and keeps its asphalt.
  if k%3<2: old.append([t,46.+fposmod(t.x*.37+t.y*.21,26.),k%3==1])
  k+=1

# Setts, wear, stones and red earth at a point, each from 0 to 1. The same for every road
# that passes it, so pieces that meet always match.
func kind(p:Vector2,y:float) -> Color:
 var wear=smoothstep(-.10,.34,field.get_noise_2dv(p))
 var setts=0.
 for t in old:
  var d:float=p.distance_to(t[0])
  if d<t[1]+24.: setts=maxf(setts,1.-smoothstep(t[1]-4.,t[1]+4.,d+field.get_noise_2dv(p*9.)*9.))
 var biome:int=land.call(p,y)
 var stony=clampf(smoothstep(34.,110.,y)+field.get_noise_2dv(p*1.7+Vector2(900.,0.))*1.3,0.,1.)
 if biome==5: stony=maxf(stony,.8)
 return Color(setts,wear,stony,.9 if biome==4 else .35 if biome==3 else 0.)

func fans(p:Vector2) -> float:
 for t in old: if p.distance_to(t[0])<t[1]+40.: return float(t[2])
 return 0.

# Work out every station of a road before it is drawn.
func lay(s):
 var count:int=s.points.size()
 s.made.resize(count)
 s.slant.resize(count)
 s.slant.fill(0.)
 s.pits.clear()
 s.bins.clear()
 if not s.large:
  for i in count: s.made[i]=kind(s.points[i],s.heights[i])
  return
 var free=PackedFloat32Array() # 0 at a junction or on a bridge, 1 well away from them.
 free.resize(count)
 var seed_at:float=s.index*37.7
 var near=INF
 for pass_by in 2:
  near=40.
  for n in count:
   var i=n if pass_by==0 else count-1-n
   if n>0: near+=absf(s.along[i]-s.along[i-1 if pass_by==0 else i+1])
   if s.wet[i] or s.filled(s.along[i]) or s.ways.any(func(q): return absf(q[0]-s.along[i])<.05): near=0.
   var f=smoothstep(2.,16.,near)
   free[i]=f if pass_by==0 else minf(free[i],f)
 var level:PackedFloat32Array=s.heights.duplicate()
 for i in count:
  var k:Color=kind(s.points[i],level[i])
  var a=i
  var b=i
  while a>0 and s.along[i]-s.along[a]<9.: a-=1
  while b<count-1 and s.along[b]-s.along[i]<9.: b+=1
  # Steep climbs are laid with setts, so wheels keep their grip in the rain.
  var steep=absf(level[b]-level[a])/maxf(1.,s.along[b]-s.along[a])
  k.r=maxf(k.r,smoothstep(.072,.088,steep)*free[i])
  s.made[i]=k
  var along:float=s.along[i]
  var bad=lerpf(.25,1.,k.g)*free[i]*(1.-smoothstep(.035,.08,steep))
  s.heights[i]+=bad*(.055+.032*sin(along*.57+seed_at)+.023*sin(along*.383+seed_at*1.7))
  s.slant[i]=bad*.055*sin(along*.17+seed_at*2.3)
  counts[3]+=along-s.along[maxi(0,i-1)]
  # Country roads away from the towns lose their asphalt for a while.
  if s.index>=paved and s.seal[i]<.7: s.seal[i]=lerpf(s.seal[i],.04,smoothstep(.04,.16,field.get_noise_2dv(s.points[i]*.55+Vector2(0.,7000.)))*free[i])
  if s.seal[i]<.3: counts[4]+=along-s.along[maxi(0,i-1)]
  if k.r>.5: counts[2]+=along-s.along[maxi(0,i-1)]
 var rng=RandomNumberGenerator.new()
 rng.seed=8700+s.index
 var at=6.
 while at<s.length()-6.:
  var i=clampi(s.along.bsearch(at),0,count-1)
  var k:Color=s.made[i]
  var dirt:float=1.-s.seal[i]
  if free[i]>.97 and rng.randf()<(.05+.75*k.g*k.g)*(1.-.4*dirt):
   # Holes come in groups, mostly where the wheels run.
   for n in rng.randi_range(1,4 if k.g>.6 else 2):
    var q=Pit.new()
    q.kind=DIP if k.r>.3 or rng.randf()<.3 else HOLE
    q.radius=rng.randf_range(.42,.95) if q.kind==HOLE else rng.randf_range(.9,1.7)
    q.depth=rng.randf_range(.05,.11) if q.kind==HOLE else rng.randf_range(.05,.09)
    q.at=at+rng.randf_range(-3.,3.)
    var side=-1. if rng.randf()<.5 else 1.
    q.off=clampf(side*s.width*rng.randf_range(.26,.62),-s.width+q.radius*1.25,s.width-q.radius*1.25)
    q.turn=rng.randf()*TAU
    if s.pits.any(func(o): return absf(o.at-q.at)<(o.radius+q.radius)*1.05 and absf(o.off-q.off)<(o.radius+q.radius)*1.05): continue
    s.pits.append(q)
    counts[q.kind]+=1
  at+=rng.randf_range(7.,15.)
 s.pits.sort_custom(func(a,b): return a.at<b.at)
 s.bins.clear()
 for q in s.pits:
  for k in range(floori((q.at-q.radius*1.25)/8.),floori((q.at+q.radius*1.25)/8.)+1):
   if not s.bins.has(k): s.bins[k]=[]
   s.bins[k].append(q)

# The holes that touch a stretch of road.
func between(s,from:float,to:float) -> Array:
 var list=[]
 if s.bins.is_empty(): return list
 for k in range(floori(from/8.),floori(to/8.)+1):
  for q in s.bins.get(k,[]): if not q in list and q.at+q.radius*1.25>from and q.at-q.radius*1.25<to: list.append(q)
 return list

static func down(list:Array,along:float,across:float) -> Vector2:
 var y=0.
 var broken=0.
 for q in list:
  var f:float=q.down(along,across)
  if f<=0.: continue
  y=maxf(y,f*q.depth)
  if q.kind==HOLE: broken=maxf(broken,f)
 return Vector2(y,broken)

# A handful of loose stones, from a thumb to a fist across, lying within a metre or so.
static func stones() -> ArrayMesh:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rng=RandomNumberGenerator.new()
 rng.seed=41
 for n in 13:
  var size=rng.randf_range(.018,.05) if n>2 else rng.randf_range(.06,.095)
  var at=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*sqrt(rng.randf())*1.05
  var tint=Color("8b8378").lerp(Color("5d564d"),rng.randf()).lerp(Color("a98e6b"),rng.randf()*.5).srgb_to_linear()*1.25
  var ring=[]
  var turn=rng.randf()*TAU
  for i in 5:
   var a=turn+TAU*i/5.
   ring.append(at+Vector3(cos(a)*size*rng.randf_range(.8,1.2),size*rng.randf_range(.1,.35),sin(a)*size*rng.randf_range(.7,1.1)))
  var crown=[]
  for i in 5: crown.append(at+(ring[i]-at)*Vector3(.62,1.,.62)+Vector3.UP*size*rng.randf_range(.45,.62))
  var top=at+Vector3.UP*size*1.02+Vector3(rng.randf_range(-.2,.2),0.,rng.randf_range(-.2,.2))*size
  for i in 5:
   var j=(i+1)%5
   for t in [[ring[i],crown[i],ring[j]],[ring[j],crown[i],crown[j]],[crown[i],top,crown[j]]]:
    var normal:Vector3=(t[2]-t[0]).cross(t[1]-t[0]).normalized()
    if normal.dot((t[0]+t[1]+t[2])/3.-at)<0.:
     normal=-normal
     t=[t[0],t[2],t[1]]
    for v in t:
     st.set_color(tint)
     st.set_normal(normal.lerp((v-at).normalized(),.35).normalized())
     st.add_vertex(v)
 return st.commit()
