extends Node3D

const ROOF_NAMES=["South Annex","Civic Tower","North Observatory"]
const ROOF_OFFSETS=[Vector2(-35.,37.),Vector2(26.,-23.),Vector2(-26.,-54.)]
const ROOF_HEIGHTS=[12.,21.,30.]
const ROOF_SIZES=[Vector2(17.,16.),Vector2(19.,17.),Vector2(19.,18.)]
const Mason=preload("res://walls/mason.gd")
const Trim=preload("res://walls/trim.gd")
const Landmarks=preload("res://landmarks.gd")
const Monuments=preload("res://monuments.gd")
const Strongholds=preload("res://strongholds.gd")
# What stands on the roofs to be surveyed: storeys of a round height under a roof left open.
const TOWERS=["office 17 16 4 3 1 a o","office 19 17 7 3 0 a o","office 19 18 10 3 2 a o"]
const COLORS=[Color("cdbf9f"),Color("a9a89e"),Color("8f9a9c"),Color("b98f74"),Color("c8c6bb"),Color("9a9385")]
const Streets=preload("res://citadel_streets.gd")
const CHART_EXTENT=Rect2(-110.,-98.,220.,196.)
const HOVER_SECONDS=1.65
const ROTOR_MARGIN=4.7

var center:=Vector2.ZERO
var plaza:=Vector3.ZERO
var rooftops:Array[Vector3]=[]
var buildings:Array[AABB]=[]   # Footprint and height of each, for the map and for flying over.
var pieces:Array=[]            # The solid parts of each: walls, balconies, tanks.
var heights:Array[float]=[]    # Highest part of each.
var beacons:Array[MeshInstance3D]=[]
var streetlights=[]         # Where the heads of the street lamps hang.
var planting:Array[Vector3]=[] # Where shrubs go, for the forest.
var streets=Streets.new()
var cathedral:MeshInstance3D   # At the head of the middle street, facing the square.

func build(pad:Vector3,height_at:Callable,part:Callable):
 center=Vector2(pad.x,pad.z)
 plaza=pad+Vector3.UP*.63
 add_child(streets)
 streets.build(center,height_at)
 for index in ROOF_NAMES.size():
  rooftops.append(raise(TOWERS[index],ROOF_OFFSETS[index],0,COLORS[[0,4,2][index]],[Trim.PLASTER,Trim.CONCRETE,Trim.CONCRETE][index],height_at))
  mark_roof(rooftops[-1],part)

 var blocks_x=[-79.,-43.,-22.,23.,42.,79.]
 var blocks_z=[-61.,-21.,1.,40.,58.,81.]
 for row in blocks_z.size():
  for column in blocks_x.size():
   var offset=Vector2(blocks_x[column],blocks_z[row])
   var overlaps_scan_roof=false
   for point in ROOF_OFFSETS:
    if offset.distance_to(point)<23.: overlaps_scan_roof=true
   if overlaps_scan_roof: continue
   var size=Vector2(12+(row*7+column*3)%6,11+(row*3+column*5)%7)
   if streets.reserves(Rect2(center+offset-size*.5,size).grow(.4)): continue
   var turn=facing(offset,size)
   if turn%2==1 and size.y<12.: turn=0
   var w:float=size.x if turn%2==0 else size.y
   var d:float=size.y if turn%2==0 else size.x
   var plan="%d %d"%[15 if w>=15. else 12,14 if d>=14. else 11]
   var tall=7+(row*11+column*7)%16
   var manned=Strongholds.ZONES[15].posts.any(func(post): return post[-1] is Dictionary and post[-1].has("roof") and Vector2(post[1],post[2]).distance_to(offset)<8.)
   var style=(row*2+column)%3
   var key="office %s %d 3.2 %d a"%[plan,roundi(tall/3.2),style]
   if tall<13: key="flats %s 4 a"%plan if manned or style==0 else "shops %s 3 a"%plan
   if manned: key+=" o"
   var wall=[Trim.CONCRETE,Trim.PLASTER,Trim.CONCRETE][style]
   if tall<13: wall=Trim.PLASTER if (row+column)%3 else Trim.BRICK
   raise(key,offset,turn,COLORS[(row*5+column)%COLORS.size()],wall,height_at)
 build_plaza(height_at,part)
 raise_cathedral(height_at)

# Which way the nearest street lies: 0 is +Z, and each step turns a quarter to the left.
func facing(offset:Vector2,size:Vector2) -> int:
 var best=0
 var nearest=INF
 for turn in 4:
  var way=Vector2(sin(turn*PI*.5),cos(turn*PI*.5)).round()
  var p=center+offset+way*(size*.5+Vector2.ONE*3.)
  for street:Rect2 in streets.roadways:
   var gap=p.distance_to(p.clamp(street.position,street.end))+turn*.01
   if gap<nearest:
    nearest=gap
    best=turn
 return best

# Puts up a building and returns the middle of its roof.
func raise(key:String,offset:Vector2,turn:int,paint:Color,layer:int,height_at:Callable) -> Vector3:
 var node=Mason.raise(key,paint,layer)
 var middle=center+offset
 var ground:float=height_at.call(middle.x,middle.y)
 add_child(node)
 node.position=Vector3(middle.x,ground,middle.y)
 node.rotation.y=turn*PI*.5
 var words=key.split(" ")
 var half=Vector2(float(words[1]),float(words[2]))*.5
 if turn%2==1: half=Vector2(half.y,half.x)
 var roof=Vector3(middle.x,ground+node.mesh.get_meta("top"),middle.y)
 buildings.append(AABB(Vector3(middle.x-half.x,ground-.9,middle.y-half.y),Vector3(half.x*2.,roof.y-ground+.9,half.y*2.)))
 # Each part counts from the street up.
 var solid:Array=node.mesh.get_meta("blocks").map(func(box):
  var out:AABB=node.transform*box
  return AABB(Vector3(out.position.x,ground-.9,out.position.z),Vector3(out.size.x,out.end.y-ground+.9,out.size.z)))
 pieces.append(solid)
 heights.append(solid.reduce(func(high,box): return maxf(high,box.end.y),roof.y))
 return roof

const CATHEDRAL=-117.
func raise_cathedral(height_at:Callable):
 var front:float=height_at.call(center.x,center.y+CATHEDRAL+28.)
 cathedral=Monuments.piece(self,"cathedral",Vector3(center.x,front+.95,center.y+CATHEDRAL))
 cathedral.set_instance_shader_parameter("history",Vector4(.12,.3,.6,0.))
 # One building of many parts. Its height is what stands in the middle.
 var parts=cathedral.mesh.get_meta("blocks").map(func(box): return cathedral.transform*box)
 var volume:AABB=parts.reduce(func(sum,box): return sum.merge(box))
 var middle=volume.get_center()
 var high=-INF
 for box:AABB in parts: if Rect2(box.position.x,box.position.z,box.size.x,box.size.z).has_point(Vector2(middle.x,middle.z)): high=maxf(high,box.end.y)
 heights.append(volume.end.y)
 volume.size.y=high-volume.position.y
 buildings.append(volume)
 pieces.append(parts)

# Something that is no building but is in the way, such as a container.
func add_solid(box:AABB):
 buildings.append(box)
 pieces.append([box])
 heights.append(box.end.y)

func mark_roof(roof:Vector3,part:Callable):
 Landmarks.piece(self,"roofpad",roof).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 part.call(self,roof+Vector3(5.9,.32,4.8),Vector3(1.14,.64,1.34),"555c5a")
 beacons.append(part.call(self,roof+Vector3(5.9,.73,4.8),Vector3(.56,.22,.56),"e0a955",1,true))

func build_plaza(height_at:Callable,part:Callable):
 for side in [-1.,1.]:
  for z in [-11.,10.]:
   var point=center+Vector2(side*14.6,z)
   var ground:float=height_at.call(point.x,point.y)
   var footing=Vector3(point.x,ground+.14,point.y)
   Landmarks.piece(self,"planter",footing-Vector3.UP*.14)
   for shrub in [-1.,1.]: planting.append(footing+Vector3(shrub*.92,.42,0.))
   Landmarks.piece(self,"bench",footing+Vector3(-side*2.5,-.14,0.),0. if side<0. else PI)
  for z in [-11.,-7.,7.,11.]:
   var point=center+Vector2(side*9.7,z)
   var ground:float=height_at.call(point.x,point.y)
   var foot=Vector3(point.x,ground+.14,point.y)
   Landmarks.piece(self,"bollard",foot-Vector3.UP*.14)
  for z in [-57.,-18.,4.,41.,56.]:
   var point=center+Vector2(side*55.1,z)
   var foot=Vector3(point.x,height_at.call(point.x,point.y)+.14,point.y)
   Landmarks.piece(self,"streetlamp",foot-Vector3.UP*.14,0. if side>0. else PI)
   streetlights.append(foot+Vector3(side*.92,3.5,0.))
 beacons.append(part.call(self,plaza+Vector3(4.6,.19,-3.2),Vector3(.47,.24,.47),"e0a955",1,true))

# The building over this point has come down.
func clear(point:Vector2):
 for i in buildings.size():
  var volume=buildings[i]
  if not Rect2(Vector2(volume.position.x,volume.position.z),Vector2(volume.size.x,volume.size.z)).has_point(point): continue
  pieces[i]=[]
  heights[i]=-INF

func roof_at(point:Vector2,margin:float=0.) -> AABB:
 var nearest=AABB()
 if (point-center).abs().length_squared()>165.*165.: return nearest
 for i in buildings.size():
  var volume=buildings[i]
  if heights[i]<=nearest.end.y or not Rect2(Vector2(volume.position.x,volume.position.z),Vector2(volume.size.x,volume.size.z)).grow(margin+.5).has_point(point): continue
  for box:AABB in pieces[i]:
   if box.end.y>nearest.end.y and point.x>box.position.x-margin and point.x<box.end.x+margin and point.y>box.position.z-margin and point.y<box.end.z+margin: nearest=box
 return nearest

func surface_y(point:Vector2,margin:float=0.) -> float:
 return roof_at(point,margin).end.y
