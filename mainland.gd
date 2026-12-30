extends RefCounted

const CELL=0.57
const TILE=56
const ROAD=[
 Vector2(-59,-29),Vector2(-67,-21),Vector2(-77,-6),Vector2(-88,5),
 Vector2(-99,12),Vector2(-110,14),Vector2(-125,9),Vector2(-137,-3),
 Vector2(-149,-18),Vector2(-165,-25),Vector2(-180,-22),Vector2(-193,-15),
 Vector2(-204,-2),Vector2(-211,13),Vector2(-216,24),Vector2(-229,40)
]

const WETLAND_ROAD=[
 Vector2(-149,-18),Vector2(-133,-27),Vector2(-124,-42),
 Vector2(-115,-57),Vector2(-102,-70),Vector2(-91,-84),Vector2(-78,-96)
]

static func river_z(x:float) -> float:
 return -117.+sin((x+184.)*.041)*12.+(x+151.)*.12

static func wetland_height(p:Vector2,noise:FastNoiseLite,coast:float) -> float:
 var shelf=coast_distance(p,Vector2(-143,-103),Vector2(102,77))
 shelf=maxf(shelf,coast_distance(p,Vector2(-185,-148),Vector2(65,40)))
 shelf+=coast*.51+3.2*noise.get_noise_2dv(p*.32)
 var marsh=-6.+7.55*smoothstep(-13.,7.5,shelf)
 var channel=absf(p.y-river_z(p.x))
 var width=5.2+2.3*sin(p.x*.059)+.52*coast
 var outlet=smoothstep(-230.,-206.,p.x)
 var bed=lerpf(-2.65,2.1,smoothstep(width*.48,width+4.,channel))
 marsh=lerpf(marsh,minf(marsh,bed),outlet)
 var basin=((p-Vector2(-154,-157))/Vector2(23.,14.)).length()
 marsh=minf(marsh,lerpf(-1.18,2.1,smoothstep(.78,1.2,basin)))
 return marsh

static func coast_distance(p:Vector2,center:Vector2,radii:Vector2) -> float:
 return (1.-((p-center)/radii).length())*minf(radii.x,radii.y)

static func height_at(p:Vector2,noise:FastNoiseLite,coast:float) -> float:
 # Overlapping peninsulas form two capes on one mainland. Open bays cut into
 # the shelf from offshore, leaving the road and agricultural interior dry.
 var land=coast_distance(p,Vector2(-154,1),Vector2(102,68))
 land=maxf(land,coast_distance(p,Vector2(-89,-29),Vector2(52,34)))
 land=maxf(land,coast_distance(p,Vector2(-201,35),Vector2(47,39)))
 land=minf(land,-coast_distance(p,Vector2(-79,56),Vector2(48,29)))
 land=minf(land,-coast_distance(p,Vector2(-190,-73),Vector2(33,32)))
 land=minf(land,-coast_distance(p,Vector2(-251,-24),Vector2(29,26)))
 land+=coast*.63+3.4*noise.get_noise_2d(p.x*.29,p.y*.29)
 var inland=smoothstep(5.,21.,land)
 var ridge=11.*(1.-smoothstep(.2,1.,((p-Vector2(-155,-39))/Vector2(43,18)).length()))
 ridge+=9.*(1.-smoothstep(.18,1.,((p-Vector2(-206,-2))/Vector2(23,16)).length()))
 ridge+=6.6*(1.-smoothstep(.15,1.,((p-Vector2(-144,39))/Vector2(34,17)).length()))
 var upland=-6.+8.25*smoothstep(-13.,8.,land)+inland*(ridge+1.55+2.4*noise.get_noise_2d(p.x*.56,p.y*.56))
 if p.y < -24.: return maxf(upland,wetland_height(p,noise,coast))
 return upland

static func chart(values:PackedFloat32Array,size:Vector2i) -> Image:
 var map_size=Vector2i((size.x+1)>>1,(size.y+1)>>1)
 var map=Image.create(map_size.x,map_size.y,false,Image.FORMAT_RGB8)
 for row in map_size.y:
  for col in map_size.x:
   var index=(row*2)*size.x+col*2
   var y=values[index]
   var color=Color("102a36").lerp(Color("27616a"),smoothstep(-5.,0.,y))
   if y>=0.:
    color=Color("afab78").lerp(Color("42694c"),smoothstep(0.,3.5,y))
    color=color.lerp(Color("8c8b70"),smoothstep(4.,15.,y))
    var west=values[maxi(0,index-2)]
    color*=clampf(1.+(west-y)*.18,.68,1.18)
   map.set_pixel(col,row,color)
 return map

static func build_meshes(parent:Node3D,material:Material,values:PackedFloat32Array,size:Vector2i,origin:Vector2i):
 # Chunk bounds let the camera cull distant land. Gradients use the full
 # height grid so duplicated vertices at tile edges share the same normal.
 for start_z in range(0,size.y-1,TILE):
  for start_x in range(0,size.x-1,TILE):
   var tile=make_tile(material,values,size,-Vector2(origin)*CELL,Vector2i(start_x,start_z),TILE,CELL)
   parent.add_child(tile)

static func make_tile(material:Material,values:PackedFloat32Array,size:Vector2i,world_origin:Vector2,start:Vector2i,segments:int,cell:float,covered:Rect2i=Rect2i()) -> MeshInstance3D:
 var start_x=start.x
 var start_z=start.y
 var cols=mini(size.x-start_x,segments+1)
 var rows=mini(size.y-start_z,segments+1)
 var vertices=PackedVector3Array()
 var normals=PackedVector3Array()
 var tangents=PackedFloat32Array()
 var colors=PackedColorArray()
 var indices=PackedInt32Array()
 vertices.resize(cols*rows)
 normals.resize(vertices.size())
 colors.resize(vertices.size())
 tangents.resize(vertices.size()*4)
 indices.resize((cols-1)*(rows-1)*6)
 var out_index=0
 for row in rows:
  var z=start_z+row
  var north=maxi(0,z-1)*size.x
  var south=mini(size.y-1,z+1)*size.x
  for col in cols:
   var x=start_x+col
   var i=z*size.x+x
   var height=values[i]
   var west=values[z*size.x+maxi(0,x-1)]
   var east=values[z*size.x+mini(size.x-1,x+1)]
   var dz=values[south+x]-values[north+x]
   var j=row*cols+col
   vertices[j]=Vector3(world_origin.x+x*cell,height,world_origin.y+z*cell)
   normals[j]=Vector3(west-east,2.*cell,-dz).normalized()
   var tangent=Vector3(2.*cell,east-west,0.).normalized()
   var t=j*4
   tangents[t]=tangent.x
   tangents[t+1]=tangent.y
   tangents[t+2]=0.
   tangents[t+3]=-1.
   var curvature=west+east+values[north+x]+values[south+x]-4.*height
   var ao=clampf(1.-curvature*.48,.42,1.)
   colors[j]=Color(ao,ao,ao)
   if row>0 and col>0 and not covered.has_point(Vector2i(x-1,z-1)):
    for corner in [j-cols-1,j-cols,j,j-cols-1,j,j-1]:
     indices[out_index]=corner
     out_index+=1
 if out_index==0: return null
 indices.resize(out_index)
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_TANGENT]=tangents
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var instance=MeshInstance3D.new()
 instance.mesh=mesh
 instance.material_override=material
 return instance

static func surface_y(image:Image,origin:Vector2i,p:Vector2) -> float:
 var sample=p/CELL+Vector2(origin)
 var i=Vector2i(sample.floor())
 var fraction=sample-Vector2(i)
 var north=lerpf(image.get_pixelv(i).r,image.get_pixelv(i+Vector2i.RIGHT).r,fraction.x)
 var south=lerpf(image.get_pixelv(i+Vector2i.DOWN).r,image.get_pixelv(i+Vector2i.ONE).r,fraction.x)
 return lerpf(north,south,fraction.y)

static func build_road(parent:Node3D,surface:Image,origin:Vector2i,route:Array,meadow=null):
 var track=Curve2D.new()
 for i in route.size():
  var before:Vector2=route[maxi(0,i-1)]
  var after:Vector2=route[mini(route.size()-1,i+1)]
  var tangent=(after-before)/6.
  track.add_point(route[i],-tangent,tangent)
 track.bake_interval=.65
 var points=track.get_baked_points()
 if meadow: meadow.reserve(points,1.78)
 var tool=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in points.size():
  var p=points[i]
  var direction=points[mini(points.size()-1,i+1)]-points[maxi(0,i-1)]
  var side=direction.normalized().orthogonal()
  for sign_x in [-1.,1.]:
   var edge=p+side*sign_x*(1.12+.16*sin(float(i)*.29))
   tool.add_vertex(Vector3(edge.x,surface_y(surface,origin,edge)+.09,edge.y))
  if i>0:
   var j=i*2
   for index in [j-2,j,j+1,j-2,j+1,j-1]:
    tool.add_index(index)
 tool.generate_normals()
 var road=MeshInstance3D.new()
 road.mesh=tool.commit()
 var gravel=StandardMaterial3D.new()
 gravel.albedo_color=Color("8e7955")
 gravel.roughness=.96
 gravel.cull_mode=BaseMaterial3D.CULL_DISABLED
 road.material_override=gravel
 road.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(road)

static func build_woodland(parent:Node3D,surface:Image,origin:Vector2i,contact):
 var rng=RandomNumberGenerator.new()
 rng.seed=19831
 var leaf=FastNoiseLite.new()
 leaf.seed=568
 leaf.frequency=.071
 var crown=SphereMesh.new()
 crown.radial_segments=8
 crown.rings=4
 var canopy=StandardMaterial3D.new()
 canopy.albedo_color=Color("445b37")
 canopy.roughness=.93
 var trunk=CylinderMesh.new()
 trunk.radial_segments=6
 trunk.height=1.
 trunk.top_radius=.32
 trunk.bottom_radius=.5
 var bark=StandardMaterial3D.new()
 bark.albedo_color=Color("614a36")
 bark.roughness=.96
 for z in range(-66,67,30):
  for x in range(-246,-40,30):
   var crowns:Array[Transform3D]=[]
   var stems:Array[Transform3D]=[]
   for row in 8:
    for col in 8:
     var p=Vector2(x+col*3.75,z+row*3.75)+Vector2(rng.randf_range(-1.6,1.6),rng.randf_range(-1.6,1.6))
     var terrain=surface_y(surface,origin,p)
     if terrain<1.35 or leaf.get_noise_2dv(p)<-.13: continue
     var clear=true
     for i in range(1,ROAD.size()):
      if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,ROAD[i-1],ROAD[i]))<13.:
       clear=false
       break
     if not clear: continue
     var t=ROAD[0]
     if p.distance_squared_to(t)<145. or p.distance_squared_to(Vector2(-110,14))<121. or p.distance_squared_to(Vector2(-216,24))<196.: continue
     var tree=Vector3(p.x,terrain,p.y)
     var stem=rng.randf_range(1.3,3.2)
     var spread=rng.randf_range(.94,1.85)
     stems.append(Transform3D(Basis.from_scale(Vector3(.16,stem,.16)),tree+Vector3.UP*stem*.5))
     contact.stamp(tree,Vector2.ONE*spread*.22,.36,.44)
     for lobe in 3:
      var angle=float(lobe)*TAU/3.+float(row)
      var offset=Vector3(cos(angle),.23*sin(angle),sin(angle))*spread*.47
      crowns.append(Transform3D(Basis.from_scale(Vector3(spread*1.12,spread*.86,spread*1.12)),tree+Vector3.UP*stem+offset))
   if crowns.is_empty(): continue
   draw_woodland_batch(parent,trunk,bark,stems)
   draw_woodland_batch(parent,crown,canopy,crowns)

static func draw_woodland_batch(parent:Node3D,mesh:Mesh,material:Material,transforms:Array[Transform3D]):
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.mesh=mesh
 batch.instance_count=transforms.size()
 for i in transforms.size():
  batch.set_instance_transform(i,transforms[i])
 var node=MultiMeshInstance3D.new()
 node.multimesh=batch
 if mesh is SphereMesh:
  var wind=ShaderMaterial.new()
  wind.shader=preload("res://flora/woodland.gdshader")
  wind.set_shader_parameter("pigment",material.albedo_color)
  node.material_override=wind
 else:
  node.material_override=material
 parent.add_child(node)

static func build_mangroves(parent:Node3D,surface:Image,origin:Vector2i,contact):
 var rng=RandomNumberGenerator.new()
 rng.seed=34018
 var crown=SphereMesh.new()
 crown.radial_segments=8
 crown.rings=4
 var leaf=StandardMaterial3D.new()
 leaf.albedo_color=Color("355745")
 leaf.roughness=.94
 var root_mesh=CylinderMesh.new()
 root_mesh.height=1.
 root_mesh.radial_segments=5
 root_mesh.top_radius=.33
 root_mesh.bottom_radius=.5
 var bark=StandardMaterial3D.new()
 bark.albedo_color=Color("544b35")
 bark.roughness=.98
 for start_x in range(-225,-62,28):
  var crowns:Array[Transform3D]=[]
  var roots:Array[Transform3D]=[]
  for i in 42:
   var x=float(start_x)+rng.randf()*28.
   var side=-1. if i%2==0 else 1.
   var p=Vector2(x,river_z(x)+side*rng.randf_range(6.,17.))
   var y=surface_y(surface,origin,p)
   if y<-.16 or y>1.05: continue
   if p.distance_squared_to(Vector2(-78,-103))<88. or p.distance_squared_to(Vector2(-205,-130))<82.: continue
   var base=Vector3(p.x,y,p.y)
   var h=rng.randf_range(.88,1.57)
   var width=rng.randf_range(1.15,1.87)
   var top=base+Vector3.UP*h
   for j in 3:
    var angle=float(j)*TAU/3.+i
    var direction=Vector3(cos(angle),0.,sin(angle))
    var foot=base+direction*width*.37
    var branch=top-foot
    var axis=Quaternion(Vector3.UP,branch.normalized())
    roots.append(Transform3D(Basis(axis).scaled_local(Vector3(.115,branch.length(),.115)),foot+branch*.5))
    var foliage=top+Vector3.UP*.17+direction*width*.19
    crowns.append(Transform3D(Basis.from_scale(Vector3(width,width*.65,width)),foliage))
   contact.stamp(base,Vector2.ONE*width*.32,.28,.48)
  if crowns.is_empty(): continue
  draw_woodland_batch(parent,root_mesh,bark,roots)
  draw_woodland_batch(parent,crown,leaf,crowns)
