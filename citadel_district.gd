extends Node3D

const ROOF_NAMES=["South Annex","Civic Tower","North Observatory"]
const ROOF_OFFSETS=[Vector2(-35.,37.),Vector2(26.,-23.),Vector2(-26.,-54.)]
const ROOF_HEIGHTS=[12.,21.,30.]
const ROOF_SIZES=[Vector2(17.,16.),Vector2(19.,17.),Vector2(19.,18.)]
const COLORS=[Color("969083"),Color("657075"),Color("aaa391"),Color("7a7970")]
const Streets=preload("res://citadel_streets.gd")
const CHART_EXTENT=Rect2(-110.,-98.,220.,196.)
const HOVER_SECONDS=1.65
const ROTOR_MARGIN=4.7

var center:=Vector2.ZERO
var plaza:=Vector3.ZERO
var rooftops:Array[Vector3]=[]
var buildings:Array[AABB]=[]
var beacons:Array[MeshInstance3D]=[]
var streets=Streets.new()

func build(pad:Vector3,height_at:Callable,part:Callable,facade:ShaderMaterial):
 center=Vector2(pad.x,pad.z)
 plaza=pad+Vector3.UP*.63
 add_child(streets)
 streets.build(center,height_at)
 for index in ROOF_NAMES.size():
  var roof=build_block(ROOF_OFFSETS[index],ROOF_SIZES[index],ROOF_HEIGHTS[index],COLORS[index],height_at,part,facade)
  rooftops.append(roof)
  mark_roof(roof,part)

 var blocks_x=[-79.,-43.,-22.,23.,42.,79.]
 var blocks_z=[-61.,-21.,1.,40.,58.,81.]
 for row in blocks_z.size():
  for column in blocks_x.size():
   var offset=Vector2(blocks_x[column],blocks_z[row])
   var overlaps_scan_roof=false
   for point in ROOF_OFFSETS:
    if offset.distance_to(point)<23.: overlaps_scan_roof=true
   if overlaps_scan_roof: continue
   var width=12.+float((row*7+column*3)%6)
   var length=11.+float((row*3+column*5)%7)
   var size=Vector2(width,length)
   if streets.reserves(Rect2(center+offset-size*.5,size).grow(.4)): continue
   var top=7.+float((row*11+column*7)%16)
   build_block(offset,size,top,COLORS[(row+column)%COLORS.size()],height_at,part,facade)
 build_plaza(height_at,part)

func build_block(offset:Vector2,size:Vector2,levels:float,tint:Color,height_at:Callable,part:Callable,facade:ShaderMaterial) -> Vector3:
 var middle=center+offset
 var ground:float=height_at.call(middle.x,middle.y)
 var foundation=ground
 for direction in [Vector2(-1.,-1.),Vector2(-1.,1.),Vector2(1.,-1.),Vector2(1.,1.)]:
  var corner=middle+size*.5*direction
  foundation=minf(foundation,height_at.call(corner.x,corner.y))
 foundation-=.9
 var top=ground+levels
 var block:MeshInstance3D=part.call(self,Vector3(middle.x,(top+foundation)*.5,middle.y),Vector3(size.x,top-foundation,size.y),"969083")
 block.material_override=facade
 block.set_instance_shader_parameter("cladding",tint)
 block.set_instance_shader_parameter("storeys",Vector2(ground,top))
 var roof=Vector3(middle.x,top+.31,middle.y)
 part.call(self,roof-Vector3.UP*.17,Vector3(size.x+.44,.34,size.y+.44),"89887d")
 buildings.append(AABB(Vector3(middle.x-size.x*.5-.22,foundation,middle.y-size.y*.5-.22),Vector3(size.x+.44,roof.y-foundation,size.y+.44)))
 return roof

func mark_roof(roof:Vector3,part:Callable):
 var deck=roof+Vector3.UP*.018
 var plate:MeshInstance3D=part.call(self,deck,Vector3(8.1,.032,8.1),"424b4a")
 plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for side in [-1.,1.]:
  part.call(self,deck+Vector3(side*3.91,.027,0.),Vector3(.13,.021,7.8),"c9c1aa")
  part.call(self,deck+Vector3(0.,.027,side*3.91),Vector3(7.8,.021,.13),"c9c1aa")
  for edge in [-1.,1.]:
   part.call(self,deck+Vector3(side*4.35,.13,edge*4.35),Vector3(.30,.20,.30),"a7dad5",1,true)
 part.call(self,deck+Vector3(0.,.027,0.),Vector3(1.97,.021,.16),"dccead")
 part.call(self,deck+Vector3(0.,.027,0.),Vector3(.16,.021,1.97),"dccead")
 part.call(self,roof+Vector3(5.9,.32,4.8),Vector3(1.14,.64,1.34),"555c5a")
 beacons.append(part.call(self,roof+Vector3(5.9,.73,4.8),Vector3(.56,.22,.56),"e0a955",1,true))

func build_plaza(height_at:Callable,part:Callable):
 for side in [-1.,1.]:
  for z in [-11.,10.]:
   var point=center+Vector2(side*14.6,z)
   var ground:float=height_at.call(point.x,point.y)
   var footing=Vector3(point.x,ground+.14,point.y)
   part.call(self,footing+Vector3.UP*.29,Vector3(4.3,.58,2.68),"a6a193")
   part.call(self,footing+Vector3.UP*.58,Vector3(3.79,.16,2.19),"4f4640")
   for shrub in [-1.,1.]:
    part.call(self,footing+Vector3(shrub*.92,.99,0.),Vector3(1.69,1.02,1.64),"536649",1)
   part.call(self,footing+Vector3(-side*2.2,.36,0.),Vector3(.61,.14,2.13),"8c7154")
  for z in [-11.,-7.,7.,11.]:
   var point=center+Vector2(side*9.7,z)
   var ground:float=height_at.call(point.x,point.y)
   var foot=Vector3(point.x,ground+.14,point.y)
   part.call(self,foot+Vector3.UP*.42,Vector3(.35,.84,.35),"777c73",2)
   part.call(self,foot+Vector3.UP*.85,Vector3(.39,.12,.39),"e4d3ab",2)
  for z in [-57.,-18.,4.,41.,56.]:
   var point=center+Vector2(side*55.1,z)
   var foot=Vector3(point.x,height_at.call(point.x,point.y)+.14,point.y)
   part.call(self,foot+Vector3.UP*1.66,Vector3(.25,3.32,.25),"5c625d",2)
   part.call(self,foot+Vector3(side*.49,3.25,0.),Vector3(1.13,.14,.24),"707a75")
   part.call(self,foot+Vector3(side*.86,3.15,0.),Vector3(.46,.13,.34),"eedfbc",0,true)
 beacons.append(part.call(self,plaza+Vector3(4.6,.19,-3.2),Vector3(.47,.24,.47),"e0a955",1,true))

func roof_at(point:Vector2,margin:float=0.) -> AABB:
 var nearest=AABB()
 if (point-center).abs().length_squared()>165.*165.: return nearest
 for volume in buildings:
  var footprint=Rect2(Vector2(volume.position.x,volume.position.z),Vector2(volume.size.x,volume.size.z))
  if volume.end.y>nearest.end.y and footprint.grow(margin).has_point(point): nearest=volume
 return nearest

func surface_y(point:Vector2,margin:float=0.) -> float:
 return roof_at(point,margin).end.y
