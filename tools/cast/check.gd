extends SceneTree
# godot --headless --path . -s tools/cast/check.gd
# The people: who there is, how big they are, and where their feet, hands and weapons go in every pose.
const Cast=preload("res://cast.gd")
const Foe=preload("res://hostiles.gd")
# Who the game asks for, how many look different, and what else they can do.
const WANTED={"rifleman":[4],"skirmisher":[3],"rocketeer":[3],"gunner":[2],"incendiary":[2],"comms":[2],"medic":[2],"elite":[3],"berserker":[2],"spotter":[2],"warder":[2],
 "crewman":[2,"gunner"],"driver":[2,"steer","drive"],"rider":[1,"ride:trail","ride:ski"],"mate":[2,"kneel","gunner"],"castaway":[2,"wave"],"stray":[3,"bench","wave"],"ranger":[2,"wave"],
 "soldier":[4,"bench","bench_ready"],"pilot":[3,"pilot","drive"],"walker":[3,"wave"],"market":[3,"wave"],"man":[3,"wave"],"woman":[3,"wave"],"farmhand":[2,"wave","dig"],"fisher":[2,"wave"],"officer":[4,"surrender"],"chief":[5,"surrender"]}
var table:Image
var wide=0

func _initialize(): call_deferred("run")

# One bone of one person at a moment, as the shader reads it.
func bone(home:Vector2,which:int,row:int) -> Transform3D:
 var x=int(home.x)+which*3
 var y=int(home.y)+row
 var a=table.get_pixel(x,y)
 var b=table.get_pixel(x+1,y)
 var c=table.get_pixel(x+2,y)
 return Transform3D(Basis(Vector3(a.r,b.r,c.r),Vector3(a.g,b.g,c.g),Vector3(a.b,b.b,c.b)),Vector3(a.a,b.a,c.a))

# Every so many points of somebody, moved the way the shader moves them.
func posed(mesh:ArrayMesh,row:int,every=23) -> PackedVector3Array:
 var data=mesh.surface_get_arrays(0)
 var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var limbs:PackedByteArray=data[Mesh.ARRAY_CUSTOM0]
 var share:PackedByteArray=data[Mesh.ARRAY_CUSTOM1]
 var home:Vector2=(data[Mesh.ARRAY_TEX_UV2][0]*4096.).round()
 var bones={}
 var out=PackedVector3Array()
 for i in range(0,v.size(),every):
  var p=Vector3.ZERO
  for k in 3:
   var w=share[i*4+k]/255.
   if w<=0.: continue
   var n=limbs[i*4+k]
   if not bones.has(n): bones[n]=bone(home,n,row)
   p+=bones[n]*v[i]*w
  out.append(p)
 return out

func bounds(points:PackedVector3Array) -> AABB:
 var box=AABB(points[0],Vector3.ZERO)
 for p in points: box=box.expand(p)
 return box

func everyone():
 Cast.open()
 var looks={}
 var total=0
 for kind in WANTED:
  assert(Cast.has(kind),kind)
  assert(Cast.cards[kind].size()==WANTED[kind][0],"%s %d"%[kind,Cast.cards[kind].size()])
  for who in Cast.cards[kind]:
   var mesh:ArrayMesh=who.mesh
   var count=mesh.surface_get_array_index_len(0)/3
   total+=1
   assert(count>3500 and count<15000 and mesh.get_surface_count()<=2,"%s %d"%[who.name,count])
   assert(mesh.surface_get_material(0)==Cast.skin)
   assert(who.tall>1.25 and who.tall<1.68,"%s %.2f"%[who.name,who.tall])
   for act in WANTED[kind].slice(1): assert(who.acts.has(act) and who.holds.has(act),"%s %s"%[who.name,act])
   looks[mesh.surface_get_array_len(0)]=true
 assert(Cast.cards.size()==WANTED.size() and looks.size()>total*.9,str(looks.size()))
 # Every soldier that walks is one of them.
 for kind in Foe.KINDS: if Foe.KINDS[kind].has("foot"): assert(Cast.has(Foe.KINDS[kind].get("model",kind)),kind)
 # Asking again gives somebody else.
 var root=Node3D.new()
 var first=Cast.person(root,"man")
 assert(Cast.person(root,"man").mesh!=first.mesh)
 root.free()
 print("PASS %d people of %d kinds, no two alike"%[total,WANTED.size()])

func standing():
 for kind in WANTED:
  for who in Cast.cards[kind]:
   var low=bounds(posed(who.mesh,0))
   # A fishing line hangs down to the water.
   if kind=="fisher": assert(low.position.y<-.3 and low.position.y>-.7,who.name)
   else: assert(absf(low.position.y)<.055,"%s %s"%[who.name,low])
   assert(low.end.y>who.tall-.10,"%s %s"%[who.name,low])
   if kind=="fisher": continue
   # Both feet take turns on the ground, and no step goes under it.
   for start in ["walk","walk_ready","run"]:
    var least=9.
    var deepest=9.
    var count:int=33 if start!="run" else 25
    for k in range(0,count-1,8):
     var box=bounds(posed(who.mesh,Cast.rows[start]+k))
     least=minf(least,absf(box.position.y))
     deepest=minf(deepest,box.position.y)
    assert(deepest>-.06 and least<.05,"%s %s %.3f %.3f"%[who.name,start,deepest,least])
   assert(who.stride>.85 and who.stride<1.6 and who.leap>who.stride and who.leap<3.4,"%s %.2f %.2f"%[who.name,who.stride,who.leap])
 print("PASS feet meet the ground standing, walking and running")

# Nobody who is hit floats above the ground or sinks into it.
func falling():
 for kind in WANTED:
  for who in Cast.cards[kind]:
   for way in ["back","front"]:
    var end=bounds(posed(who.mesh,Cast.rows[way]+Cast.rows.fall-1))
    assert(end.position.y>-.16 and end.position.y<.05 and end.end.y<.85,"%s %s %s"%[who.name,way,end])
    assert(maxf(end.size.x,end.size.z)>.95,"%s %s %s"%[who.name,way,end])
 print("PASS everyone who falls comes to rest on the ground")

func aiming():
 for kind in ["rifleman","skirmisher","rocketeer","gunner","incendiary","elite","berserker","warder"]:
  for who in Cast.cards[kind]:
   var level:Vector3=Cast.tip(who,0.)
   var high:Vector3=Cast.tip(who,.9)
   assert(level.z<-.45 and level.y>.75 and level.y<1.65,"%s %s"%[who.name,level])
   assert(high.y>level.y+.30 and high.z>level.z,"%s %s"%[who.name,high])
   # The muzzle the shots leave from is where the weapon is drawn.
   var near=9.
   for p in posed(who.mesh,1,3): near=minf(near,p.distance_to(level))
   assert(near<.09,"%s %.3f"%[who.name,near])
 # Hands reach the same place for the size of the body, whoever it is.
 for pair in [["mate","kneel"],["mate","gunner"],["crewman","gunner"],["driver","steer"]]:
  for who in Cast.cards[pair[0]]: assert((who.holds[pair[1]]/who.tall).distance_to(Cast.cards[pair[0]][0].holds[pair[1]]/Cast.cards[pair[0]][0].tall)<.02,who.name)
 print("PASS weapons end where the shots begin, and hands reach what they hold")

func pace():
 assert(Cast.stride_at(0.)==0. and is_equal_approx(Cast.stride_at(1.2),1.) and is_equal_approx(Cast.stride_at(4.),2.))
 var who:Dictionary=Cast.cards.rifleman[0]
 assert(Cast.carry(who,2.,5.)>Cast.carry(who,1.,1.2)*1.3)
 print("PASS slow people walk and fast people run")

func run():
 Cast.open()
 table=Cast.skin.get_shader_parameter("moves").get_image()
 everyone()
 standing()
 falling()
 aiming()
 pace()
 quit()
