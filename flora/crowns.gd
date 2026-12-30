extends RefCounted

const Bounds=preload("res://flora/bounds.gd")
# Each vertical slice retains its original depth. The aerial cap fills overhead views.
static func mesh(species:int,tier:int,span:float) -> ArrayMesh:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var index=0
 for cell in ([0,1,2,3,4,5,6,7,10] if tier==0 else [8,9,10] if tier==1 else [8,9] if tier==2 else [8]):
  var rect=Bounds.RECTS[species][cell]
  if rect.is_empty(): continue
  var side=cell in [4,5,6,7,9]
  var top=cell==10
  var normal=Vector3.UP if top else Vector3.RIGHT if side else Vector3.BACK
  var depth=((cell%4+.5)/4.-.5) if cell<8 else 0.
  for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
   var x=lerpf(rect[0],rect[2],corner.x)
   var y=lerpf(rect[1],rect[3],corner.y)
   var u=(x-128.)/250.
   var v=(252.-y)/250.
   var pos=Vector3(u,v,depth)
   if side: pos=Vector3(depth,v,u)
   if top: pos=Vector3(u,Bounds.CAPS[species],(128.-y)/250.)
   st.set_normal(normal)
   st.set_uv((Vector2(cell%4,cell/4)+Vector2(x,y)/256.)*.25)
   st.add_vertex(span*pos)
  for i in [0,1,2,0,2,3]: st.add_index(index+i)
  index+=4
 return st.commit()
