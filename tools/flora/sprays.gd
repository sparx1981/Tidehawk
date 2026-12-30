extends SceneTree
# Bake a spray on each folded TreeGen blade. Red encodes vein relief and
# lighting, green age, blue curl, alpha silhouette. No runtime generation.
const SIZE=256
var tex:Image
var rng=RandomNumberGenerator.new()

func blade(start:Vector2,end:Vector2,width:float,bend:float,shape=.7):
 var axis=end-start
 var normal=axis.normalized().orthogonal()
 var shade=rng.randf_range(.49,.72)
 var age=rng.randf()
 var pad=Vector2.ONE*(width+absf(bend))
 var lo=((start.min(end)-pad)*SIZE).floor().max(Vector2.ZERO)
 var hi=((start.max(end)+pad)*SIZE).ceil().min(Vector2.ONE*SIZE)
 for y in range(lo.y,hi.y):
  for x in range(lo.x,hi.x):
   var p=(Vector2(x,y)+Vector2(.5,.5))/SIZE-start
   var t=p.dot(axis)/axis.length_squared()
   if t<=0 or t>=1: continue
   var arc=sin(PI*t)
   var lateral=(p.dot(normal)-bend*arc)/(width*pow(arc,shape)*(1.12-.28*t))
   var u=absf(lateral)
   if u>1.: continue
   var spine=1.-smoothstep(.015,.10,u)
   var vein=pow(maxf(0.,cos((t-.075*u)*TAU*8.)),6.)*(1.-u)
   var light=shade+.16*t-.09*u+.24*spine+.065*vein+.09*lateral
   tex.set_pixel(x,y,Color(light,age,.5+.5*lateral,1.))

func spray(s):
 blade(Vector2(.5,-.04),Vector2(.5,.95),.018,0.,.23)
 match s:
  1: # Palm strips are already separated by TreeGen.
   blade(Vector2(.5,-.13),Vector2(.5,1.),.47,.02,.35)
  5: # Kapok, seven radiating leaflets.
   for i in range(-3,4):
    var a=i*.47
    blade(Vector2(.5,.24),Vector2(.5+.49*sin(a),.34+.66*cos(a)),.113,.022*sign(i))
  _:
   var count=[3,0,15,4,8,0][s]
   for i in count:
    for side in [-1,1]:
     var t=(i+.12+rng.randf_range(0.,.30))/count
     var reach=(.46-.17*t*t)*rng.randf_range(.88,1.)
     var rise=[.23,0,.21,.39,.105,0][s]*(1.-.28*t)
     var y=.035+t*(.94-rise)
     var width=[.164,0,.029,.084,.055,0][s]
     var bend=[.028,0,.035,.104,.014,0][s]
     blade(Vector2(.5,y),Vector2(.5+side*reach,y+rise),width,side*bend)
   blade(Vector2(.5,.69),Vector2(.52,1.),[.14,0,.042,.069,.065,0][s],.008)

func _initialize():
 for s in 6:
  rng.seed=719+s
  tex=Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
  tex.fill(Color(.6,.5,.5,0.))
  spray(s)
  tex.generate_mipmaps()
  var result=ResourceSaver.save(ImageTexture.create_from_image(tex),"res://flora/spray%d.res"%s,ResourceSaver.FLAG_COMPRESS)
  if result!=OK: quit(1); return
 quit()
