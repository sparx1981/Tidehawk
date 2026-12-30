extends SceneTree

# TreeGen 2.31 Coconut Palm, seed 1066. Each side of a frond has 68
# folded blades. The nine central spear pairs remain in the close mesh.
const FRONDS=25
const PAIRS=68
const STRIDE=6
const RANK=STRIDE*2
var source=preload("res://flora/branch1_0.res").surface_get_arrays(0)
var medium=preload("res://flora/branch1_1.res").surface_get_arrays(0)
var st:SurfaceTool
var index=0

func first_blade(arrays):
 var i=0
 while arrays[Mesh.ARRAY_TEX_UV][i].y<0.: i+=1
 return i

func vertex(p,n,c,uv):
 st.set_color(c)
 st.set_normal(n)
 st.set_uv(uv)
 st.add_vertex(p)
 index+=1

func bake(steps,path):
 st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 index=0
 var stem=first_blade(medium)
 for i in stem:
  vertex(medium[0][i],medium[Mesh.ARRAY_NORMAL][i],medium[Mesh.ARRAY_COLOR][i],Vector2(0,-1))
 for id in medium[Mesh.ARRAY_INDEX]:
  if id>=stem: break
  st.add_index(id)
 var start=first_blade(source)
 assert(source[0].size()-start==(FRONDS*PAIRS+9)*RANK)
 var v=source[0]
 for f in FRONDS:
  var base=start+f*PAIRS*RANK
  for k in steps+1:
   var t=float(k)/steps
   var pair=roundi(t*(PAIRS-1))
   var j=base+pair*RANK
   var spine=(v[j+1]+v[j+7])*.5
   for side in 2:
    var outer=Vector3.ZERO
    var normal=Vector3.ZERO
    # Smooth local jitter without straightening the arch.
    for d in [-2,-1,0,1,2]:
     var sample=base+clampi(pair+d,0,PAIRS-1)*RANK+side*STRIDE
     outer+=(v[sample+4]-v[sample+1])*.2
     normal+=source[Mesh.ARRAY_NORMAL][sample+1]
    var color=Color(.107,.156,.035)*(.75+.4*f/FRONDS)
    color.a=1.
    var n=normal.normalized()
    var u=t*2.-1.
    vertex(spine,n,color*.86,Vector2(u,0))
    vertex(spine+outer,n,color*1.14,Vector2(u,1))
    if k>0:
     for offset in [-6,-5,-1,-6,-1,-2]: st.add_index(index+offset)
 var mesh=st.commit()
 print(path," triangles ",mesh.surface_get_array_index_len(0)/3)
 assert(ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)==OK)

func _initialize():
 feather()
 bake(14,"res://flora/palm_mid.res")
 bake(5,"res://flora/palm_far.res")
 quit()

# Each wing uses an independent mip chain to retain coverage at oblique angles.
func feather():
 var image=Image.create(1024,128,false,Image.FORMAT_RGBA8)
 var rng=RandomNumberGenerator.new()
 rng.seed=1066
 var tones=[]
 for i in PAIRS+8:
  tones.append(Vector3(rng.randf_range(.51,.72),rng.randf(),rng.randf_range(.77,1.)))
 for y in 128:
  var v=(y+.5)/128.
  for x in 1024:
   var t=(x+.5)/1024.
   var lane=t*PAIRS+5.-v*(1.2+3.7*t)+.32*sin(v*PI)
   var hue=tones[floori(lane)]
   var lateral=fposmod(lane,1.)*2.-1.
   var width=1.-.22*v-.045*sin(PI*lane*.63)
   var tip=hue.z-.15*absf(lateral)
   var opacity=1. if (absf(lateral)<width and v<tip) or v<.065 else 0.
   var ridge=.15*(1.-smoothstep(.02,.22,absf(lateral)))
   image.set_pixel(x,y,Color(hue.x+ridge+.081*lateral,hue.y,.5+.33*lateral,opacity))
 image.generate_mipmaps()
 assert(ResourceSaver.save(ImageTexture.create_from_image(image),"res://flora/palm_rank.res",ResourceSaver.FLAG_COMPRESS)==OK)
