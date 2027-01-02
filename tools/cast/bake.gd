extends SceneTree
# Turns the working folder of tools/cast/make.py into cast/people.res:
# and the heads for close up, one file each in cast/near/heads:
# godot --headless --path . -s tools/cast/bake.gd -- FOLDER [another place than res://cast/]
func _initialize():
 var from:String=OS.get_cmdline_user_args()[0]
 var to="res://cast/" if OS.get_cmdline_user_args().size()<2 else OS.get_cmdline_user_args()[1]
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(to+"near/heads"))
 var facts:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(from+"/cast.json"))
 for key in ["width","height","span","walk","run","fall"]: facts[key]=int(facts[key])
 for key in facts.rows: facts.rows[key]=int(facts.rows[key])
 var table=PackedByteArray()
 table.resize(facts.width*facts.height*8)
 var parts=[]
 for k in 3: parts.append(FileAccess.open("%s/part%d.bin"%[from,k],FileAccess.READ))
 var meshes={}
 var total=0
 var light=0
 var heads=0
 var head_size=0
 for card in facts.people:
  var f:FileAccess=parts[int(card.part)]
  f.seek(int(card.at))
  var wide:int=facts.span*8
  for row in int(card.rows):
   var line=f.get_buffer(wide)
   var at=((int(card.block[1])+row)*facts.width+int(card.block[0]))*8
   for i in range(0,wide,8): table.encode_u64(at+i,line.decode_u64(i))
  var rough=ImporterMesh.new()
  for s in card.surfaces:
   rough.add_surface(Mesh.PRIMITIVE_TRIANGLES,read(f,s,card),[],{},null,"",Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
   total+=int(s[1])
  if card.has("face"):
   var face=ArrayMesh.new()
   for s in card.face.surfaces: face.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,read(f,s,card),[],{},Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
   face.custom_aabb=AABB(Vector3(-1.5,-.3,-2.2),Vector3(3.,2.5,4.))
   var place=to+"near/heads/"+card.name.replace(":","_")+".res"
   ResourceSaver.save(face,place,ResourceSaver.FLAG_COMPRESS)
   heads+=1
   head_size+=FileAccess.open(place,FileAccess.READ).get_length()
   card.face.erase("surfaces")
  rough.generate_lods(60.,0.,[])
  for s in rough.get_surface_count():
   var least=rough.get_surface_lod_count(s)
   light+=(rough.get_surface_lod_indices(s,least-1).size() if least>0 else rough.get_surface_arrays(s)[Mesh.ARRAY_INDEX].size())/3
  var mesh:ArrayMesh=rough.get_mesh()
  # They move out of the box that holds them at rest.
  mesh.custom_aabb=AABB(Vector3(-1.5,-.3,-2.2),Vector3(3.,2.5,4.))
  meshes[card.name]=mesh
  var acts={}
  for key in card.acts: acts[key]=[int(card.acts[key][0]),int(card.acts[key][1]),bool(card.acts[key][2])]
  card.acts=acts
  var tips={}
  for key in card.get("tips",{}): tips[key]=Vector3(card.tips[key][0],card.tips[key][1],card.tips[key][2])
  card.tips=tips
  for key in card.holds: card.holds[key]=Vector3(card.holds[key][0],card.holds[key][1],card.holds[key][2])
  for key in ["part","at","surfaces","rows","block"]: card.erase(key)
 var image=Image.create_from_data(facts.width,facts.height,false,Image.FORMAT_RGBAH,table)
 var book=Resource.new()
 book.set_meta("facts",facts)
 book.set_meta("meshes",meshes)
 book.set_meta("moves",ImageTexture.create_from_image(image))
 var failed=ResourceSaver.save(book,to+"people.res",ResourceSaver.FLAG_COMPRESS)
 print("people.res: ",failed,"  ",meshes.size()," people, ",total," triangles, ",light," in the lightest versions, ",FileAccess.open(to+"people.res",FileAccess.READ).get_length()/1048576," MB, ",heads," heads, ",head_size/1048576," MB")
 quit()

func read(f:FileAccess,s:Array,card:Dictionary) -> Array:
 var n=int(s[0])
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
 a[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
 a[Mesh.ARRAY_TANGENT]=f.get_buffer(n*16).to_float32_array()
 a[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
 var ink=f.get_buffer(n*4)
 var colors=PackedColorArray()
 colors.resize(n)
 for i in n: colors[i]=Color8(ink[i*4],ink[i*4+1],ink[i*4+2],ink[i*4+3])
 a[Mesh.ARRAY_COLOR]=colors
 a[Mesh.ARRAY_CUSTOM0]=f.get_buffer(n*4)
 a[Mesh.ARRAY_CUSTOM1]=f.get_buffer(n*4)
 var home=PackedVector2Array()
 home.resize(n)
 home.fill(Vector2(card.block[0],card.block[1])/4096.)
 a[Mesh.ARRAY_TEX_UV2]=home
 a[Mesh.ARRAY_INDEX]=f.get_buffer(int(s[1])*12).to_int32_array()
 return a
