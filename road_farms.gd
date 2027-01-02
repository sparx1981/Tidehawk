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
  r.props("Bale",pos,Vector2.from_angle(rng.randf_range(-.08,.08)),Vector3.ONE)
  g.contact.stamp(pos,Vector2(.68,.43),.34,.61,false)
 for spot in [["farmtruck",Vector2(-111,5.6),Vector2.RIGHT],["freight",Vector2(-193,-86),Vector2.RIGHT],["pickup",Vector2(-192.3,-33),Vector2.DOWN]]:
  trucks.append(r.parking.leave(g,r,spot[0],spot[1],spot[2]).pose)
