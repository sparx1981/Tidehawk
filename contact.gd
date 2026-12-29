extends RefCounted

# Rasterize static contact shadows into one single-channel texture at map load.
# The footprint includes the starter islands and western mainland. Unmarked ground stays white.
const SIZE=Vector2i(3072,2048)
const ORIGIN=Vector2(2560,1024)
const SCALE=10.
var mask=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_R8)

func _init():
 mask.fill(Color.WHITE)

func stamp(p:Vector3,half_size:Vector2,falloff:float,darkness:float,round_shape=true):
 var center=Vector2(p.x,p.z)*SCALE+ORIGIN
 var radius=half_size*SCALE
 var bound=radius+Vector2.ONE*falloff*SCALE
 for y in range(maxi(0,floori(center.y-bound.y)),mini(SIZE.y,ceili(center.y+bound.y))):
  for x in range(maxi(0,floori(center.x-bound.x)),mini(SIZE.x,ceili(center.x+bound.x))):
   var q=(Vector2(x+.5,y+.5)-center).abs()
   var d=(q-radius).max(Vector2.ZERO).length()
   if round_shape: d=maxf(0.,q.length()-radius.x)
   var value=1.-darkness*(1.-smoothstep(0.,falloff*SCALE,d))
   if value<mask.get_pixel(x,y).r: mask.set_pixel(x,y,Color(value,0.,0.))
