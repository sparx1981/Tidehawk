extends RefCounted

# Plot front faces positive Z. Leave a drive in the front rail.
const PLOTS=[
 Rect2(-68,-42,13,10),
 Rect2(-120,-2,15,10),
 Rect2(-201,-90,14,9)]
var trucks=[]
var panels=0
var paddocks=0

func fence(g,r,a:Vector2,b:Vector2,scale:float):
 var count=ceili(a.distance_to(b)/(3.92*scale))
 var delta=(b-a)/count
 var dir=delta.normalized()
 var across=Vector3(dir.x,0,dir.y)
 for i in count:
  var q=a+delta*i
  var start=g.height(q.x,q.y)
  var end=g.height(q.x+delta.x,q.y+delta.y)
  var mid=q+delta*.5
  var p=Vector3(mid.x,(start+end)*.5-.027,mid.y)
  # A shear follows the grade with vertical posts at the shared corners.
  var x=(across*delta.length()+Vector3.UP*(end-start))/3.92
  r.place("Fence",p,Basis(x,Vector3.UP*scale,across.cross(Vector3.UP)*scale))
  g.contact.stamp(p,Vector2.ONE*.13,.55,.34)
  panels+=1

func field(g,r,lot:Rect2,scale:float):
 var a=lot.position
 var c=lot.end
 var b=Vector2(c.x,a.y)
 var d=Vector2(a.x,c.y)
 var left=c.lerp(d,.64)
 var right=c.lerp(d,.36)
 fence(g,r,left,d,scale)
 fence(g,r,d,a,scale)
 fence(g,r,a,b,scale)
 fence(g,r,b,c,scale)
 fence(g,r,c,right,scale)
 paddocks+=1
 # Share the road exclusion hash for tree spacing.
 var marks=PackedVector2Array()
 for x in range(0,int(lot.size.x)+1,3):
  for y in range(0,int(lot.size.y)+1,3):
   marks.append(a+Vector2(x,y))
 g.meadow.reserve(marks,1.78)

func vehicle(g,r,kind:String,q:Vector2,dir:Vector2,scale:float):
 var forward=Vector3(dir.x,0,dir.y)
 var pos=Vector3(q.x,g.height(q.x,q.y),q.y)
 var rise=g.height(q.x+dir.x*1.4*scale,q.y+dir.y*1.4*scale)-g.height(q.x-dir.x*1.4*scale,q.y-dir.y*1.4*scale)
 var x=(forward+Vector3.UP*rise/(2.8*scale)).normalized()
 var z=forward.cross(Vector3.UP)
 var basis=Basis(x,z.cross(x),z).scaled(Vector3.ONE*scale)
 r.place(kind,pos,basis)
 trucks.append(Transform3D(basis,pos))
 g.contact.stamp(pos,Vector2(1.85,.85)*scale,.61,.77,false)

func build(g,r):
 for plot in PLOTS: field(g,r,plot,.76)
 var rng=RandomNumberGenerator.new()
 rng.seed=4701
 for row in 15:
  for j in 12:
   var q=Vector2(-67.2+row*.79,-41.1+j*.696)+Vector2(rng.randf(),rng.randf())*.09
   var pos=Vector3(q.x,g.height(q.x,q.y),q.y)
   r.props("Cane",pos,Vector2.from_angle(rng.randf()*TAU),Vector3.ONE*rng.randf_range(.62,1.08))
   g.contact.stamp(pos,Vector2.ONE*.19,.31,.43)
 for q in [Vector2(-118,3),Vector2(-116.23,3),Vector2(-117,4.05),Vector2(-108,5),Vector2(-108,3.9)]:
  var pos=Vector3(q.x,g.height(q.x,q.y),q.y)
  r.props("Bale",pos,Vector2.from_angle(rng.randf_range(-.08,.08)),Vector3.ONE*.91)
  g.contact.stamp(pos,Vector2(.68,.43),.34,.61,false)
 vehicle(g,r,"Pickup",Vector2(-111,5.6),Vector2.RIGHT,.81)
 vehicle(g,r,"Freight",Vector2(-193,-86),Vector2.RIGHT,.84)
 vehicle(g,r,"Pickup",Vector2(-206,16),Vector2.LEFT,.8)
 # A handful of off-road freight lay-bys along the long paved routes.
 for i in 4:
  var line=r.paths[i]
  for j in range(85,line.size()-4,220):
   var p=line[j]
   var dir=p.direction_to(line[j+1])
   var q=p+dir.orthogonal()*5.95
   var y=g.height(q.x,q.y)
   if y<2. or g.roof_at(q,4.).size.y>0. or r.deck(q)>0.: continue
   var flat=true
   for corner in [Vector2(2,1),Vector2(-2,1),Vector2(2,-1),Vector2(-2,-1)]:
    if absf(g.height(q.x+corner.x,q.y+corner.y)-y)>.16: flat=false
   if not flat or not r.clear_lot(q,2.): continue
   vehicle(g,r,"Freight" if i==3 else "Pickup",q,dir,1.)
   g.meadow.reserve([q],2.2)
