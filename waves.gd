extends RefCounted

# Fixed-step damped wave equation. The window moves in whole cells so waves
# remain in world space. One grid cell matches one terrain elevation sample.
const SIDE := 96
const CELL := .57
const STEP := 1.0 / 24.0
var terrain_origin := Vector2i.ZERO
var world_depths:Image
var world_origin:=Vector2.ZERO
var world_cell:=1.
var anchor := Vector2i.ZERO
var current := PackedFloat32Array()
var previous := PackedFloat32Array()
var wet := PackedByteArray()
# Nonzero row intervals for the last two time levels, including impulses.
var left := PackedInt32Array()
var right := PackedInt32Array()
var next_left := PackedInt32Array()
var next_right := PackedInt32Array()
var speed_squared := PackedFloat32Array()
var terrain: Image
var surface: ImageTexture
var material: ShaderMaterial
var clock := 0.
var partial := 0.
# Nothing moves. The window then stays where it is until something stirs the water.
var still := false
var near := Vector3.ZERO

func setup(ocean: ShaderMaterial, ground: Image, point: Vector3, origin: Vector2i):
 # Lookup by encoded elevation. The maximum coefficient stays below
 # the stability limit for this nine-point stencil.
 for byte in 256:
  speed_squared.append(.13+.165*clampf((204-byte)*.02,0.,1.))
 material=ocean
 terrain=ground
 terrain_origin=origin
 left.resize(SIDE)
 right.resize(SIDE)
 next_left.resize(SIDE)
 next_right.resize(SIDE)
 current.resize(SIDE*SIDE)
 previous.resize(SIDE*SIDE)
 anchor=grid(point)
 map_coast()
 surface=ImageTexture.create_from_image(as_texture())
 material.set_shader_parameter("field",surface)

func grid(p: Vector3) -> Vector2i:
 return Vector2i(roundi(p.x/CELL),roundi(p.z/CELL))

func index(p: Vector3) -> int:
 var q=grid(p)-anchor+Vector2i(48,48)
 if q.x<1 or q.x>=SIDE-1 or q.y<1 or q.y>=SIDE-1: return -1
 return q.y*SIDE+q.x

func map_coast():
 var origin=anchor-Vector2i(48,48)
 var section=terrain.get_region(Rect2i(terrain_origin+origin,Vector2i(SIDE,SIDE)))
 wet=section.get_data()
 if world_depths!=null and not Rect2i(Vector2i.ZERO,terrain.get_size()).encloses(Rect2i(terrain_origin+origin,Vector2i(SIDE,SIDE))):
  var map_size=world_depths.get_size()
  var zeros=terrain.get_size()
  var source=world_depths.get_data()
  for row in SIDE:
   var z=origin.y+row
   var macro_z=clampi(roundi((float(z)*CELL-world_origin.y)/world_cell),0,map_size.y-1)*map_size.x
   for col in SIDE:
    var x=origin.x+col
    var detail=Vector2i(x,z)+terrain_origin
    if detail.x>=0 and detail.y>=0 and detail.x<zeros.x and detail.y<zeros.y: continue
    var macro_x=clampi(roundi((float(x)*CELL-world_origin.x)/world_cell),0,map_size.x-1)
    wet[row*SIDE+col]=source[macro_z+macro_x]
 # Rebuild active intervals on the next step after a window shift.
 left.fill(1)
 right.fill(SIDE-2)
 material.set_shader_parameter("field_center",Vector2(anchor)*CELL)

func as_texture() -> Image:
 var image=Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RF,current.to_byte_array())
 image.convert(Image.FORMAT_RH)
 return image

func shift(data: PackedFloat32Array, offset: Vector2i) -> PackedFloat32Array:
 var image=Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RF,data.to_byte_array())
 var result=Image.create(SIDE,SIDE,false,Image.FORMAT_RF)
 var bounds=Rect2i(1,1,SIDE-2,SIDE-2)
 var source=bounds.intersection(Rect2i(bounds.position+offset,bounds.size))
 if source.has_area(): result.blit_rect(image,source,source.position-offset)
 return result.get_data().to_float32_array()

func recenter(p: Vector3):
 var offset=grid(p)-anchor
 if maxi(absi(offset.x),absi(offset.y))<9: return
 previous=shift(previous,offset)
 current=shift(current,offset)
 anchor+=offset
 map_coast()

func splash(p: Vector3, strength: float):
 if still: recenter(near)
 var center=index(p)
 if center<0 or wet[center]>=204: return
 still=false
 # An impact displaces water from the center into the surrounding rim.
 var col:int=center%SIDE
 var row=floori(float(center)/SIDE)
 for y in range(maxi(-3,1-row),mini(4,SIDE-1-row)):
  for x in range(maxi(-3,1-col),mini(4,SIDE-1-col)):
   var i=center+x+y*SIDE
   if wet[i]>=204: continue
   var r2=float(x*x+y*y)
   var impulse=strength*(r2*.65-1.)*exp(-r2*.65)
   current[i]=clampf(current[i]+impulse,-.88,.88)
   left[row+y]=mini(left[row+y],col+x)
   right[row+y]=maxi(right[row+y],col+x)

func solve(center: int, power: float, radius: float=3.45, flow: Vector2=Vector2.ZERO):
 # Disturb the surface under the downwash, propagating through the same grid
 # as projectile impacts. The surrounding land cells stay fixed at sea level.
 if center>=0 and power>.001:
  for i in 26:
   var a=i*TAU/26.+clock*.33
   var distance=radius/CELL+sin(a*3.+clock*2.3)*.73
   var offset=Vector2(cos(a),sin(a))*distance
   # Invert the stretch used by the shaders to put impulses in the same place.
   offset+=flow*offset.dot(flow)/.85
   var x=center%SIDE+roundi(offset.x)
   var y=floori(float(center)/SIDE)+roundi(offset.y)
   if x<1 or x>=SIDE-1 or y<1 or y>=SIDE-1: continue
   var k=y*SIDE+x
   if wet[k]<204:
    var gust=.28+.72*smoothstep(-.6,.85,sin(a*2.-clock*2.1)+.46*sin(a*5.+clock))
    current[k]+=power*.018*gust*sin(clock*10.+a*4.)
    left[y]=mini(left[y],x)
    right[y]=maxi(right[y],x)
 next_left.fill(SIDE)
 next_right.fill(-1)
 var moving:=-1
 for y:int in range(1,SIDE-1):
  var start:int=y*SIDE
  # One-cell halo is sufficient for all nine stencil samples.
  var lo:=maxi(1,mini(left[y],mini(left[y-1],left[y+1]))-1)
  var hi:=mini(SIDE-2,maxi(right[y],maxi(right[y-1],right[y+1]))+1)
  var first:=SIDE
  var last:=-1
  for i:int in range(start+lo,start+hi+1):
   var level:int=wet[i]
   if level>=204: continue
   var h:float=current[i]
   var sum_h:float=current[i-1]+current[i+1]+current[i-SIDE]+current[i+SIDE]
   var corners:float=current[i-SIDE-1]+current[i-SIDE+1]+current[i+SIDE-1]+current[i+SIDE+1]
   if sum_h==0. and corners==0. and h==0. and previous[i]==0.: continue
   # Diagonals reduce direction-dependent dispersion of the expanding ring.
   var lap:float=(4.*sum_h+corners-20.*h)/6.
   var c:float=speed_squared[level]
   var next:float=h+.944*(h-previous[i])+c*lap
   if y<5 or y>SIDE-6 or i-start<5 or i-start>SIDE-6: next*=.77
   if absf(next)<.00028: next=0.
   if h!=0. or next!=0.:
    first=mini(first,i-start)
    last=i-start
   previous[i]=clampf(next,-.94,.94)
  next_left[y]=first
  next_right[y]=last
  moving=maxi(moving,last)
 still=moving<0
 var tmp=left
 left=next_left
 next_left=tmp
 tmp=right
 right=next_right
 next_right=tmp
 var swap=previous
 previous=current
 current=swap

func advance(dt: float, point: Vector3, power: float, radius: float=3.45, flow: Vector2=Vector2.ZERO):
 if dt<=0.: return
 partial+=minf(dt,.125)
 near=point
 if partial<STEP: return
 if still and power<=.001:
  clock+=partial
  partial=0.
  return
 recenter(point)
 while partial>=STEP:
  clock+=STEP
  partial-=STEP
  solve(index(point),power,radius,flow)
 surface.update(as_texture())
