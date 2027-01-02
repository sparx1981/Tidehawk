extends SceneTree

# Shapes the ground of Mistfall Gorge from the rules in gorge.gd and saves it.
#   godot --headless --path . -s tools/land/gorge.gd
# Afterwards replant the trees (tools/flora/plant.gd) and redo the distant ground (distant.gd).
func _initialize():
 var w=load("res://world_scale.gd").new()
 w.elevations=FileAccess.get_file_as_bytes("res://island.f32").to_float32_array()
 w.gorge.layout(w)
 var made:PackedFloat32Array=w.gorge.sculpt(w)
 grade(w.gorge,made)
 var file=FileAccess.open("res://land/gorge.f32",FileAccess.WRITE)
 file.store_buffer(made.to_byte_array())
 file.close()
 var top=-INF
 for y in made: top=maxf(top,y)
 print("PASS gorge ",w.gorge.size," from ",w.gorge.origin," top ",snappedf(top,.1))
 w.gorge.free()
 w.beaches.free()
 w.network.free()
 w.district.free()
 w.free()
 quit()

# The roads along the rim, from both ends of the dam to the main road, lie in cuts and on banks.
# tools/roads/rim.json holds their points with a height for each.
const FLAT=5.5
const BANK=17.
func grade(gorge,made:PackedFloat32Array):
 for line in JSON.parse_string(FileAccess.get_file_as_string("res://tools/roads/rim.json")):
  var curve=Curve3D.new()
  for i in line.size():
   var tangent=(at(line[mini(i+1,line.size()-1)])-at(line[maxi(i-1,0)]))/6.
   curve.add_point(at(line[i]),-tangent,tangent)
  curve.bake_interval=2.
  var points=curve.get_baked_points()
  var near={}
  for p in points:
   var c=(Vector2(p.x,p.z)-gorge.origin)/gorge.step
   var n=ceili(BANK/gorge.step)
   for z in range(floori(c.y)-n,ceili(c.y)+n+1):
    for x in range(floori(c.x)-n,ceili(c.x)+n+1):
     if x<1 or z<1 or x>=gorge.size.x-1 or z>=gorge.size.y-1: continue
     var k=z*gorge.size.x+x
     var d=Vector2(p.x,p.z).distance_to(gorge.origin+Vector2(x,z)*gorge.step)
     if d<BANK and (not near.has(k) or d<near[k][0]): near[k]=[d,p.y]
  for k in near:
   var rim=minf(minf(k%gorge.size.x,gorge.size.x-1-k%gorge.size.x),minf(k/gorge.size.x,gorge.size.y-1-k/gorge.size.x))
   made[k]=lerpf(made[k],near[k][1],(1.-smoothstep(FLAT,BANK,near[k][0]))*smoothstep(0.,8.,rim))

static func at(p:Array) -> Vector3: return Vector3(p[0],p[2],p[1])
