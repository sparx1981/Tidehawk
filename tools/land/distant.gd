extends SceneTree

# Saves the whole island as a light mesh that stays in view when the player is far away.
#   godot --headless --path . -s tools/land/distant.gd
const World=preload("res://world_scale.gd")
const Soil=preload("res://land/soil.gd")
const STEP=2                # Keep every second height.
const GROUP=4               # Tiles along one side of a mesh.

func _initialize(): call_deferred("go")

func go():
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.preferences.path=""
 g.camera_settings_path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 var w=g.full_world
 var scene=Node3D.new()
 scene.name="Distant"
 var n=World.TILE/STEP
 var size=World.SIZE
 var total=0
 for gz in range(0,ceili((size.y-1.)/World.TILE),GROUP):
  for gx in range(0,ceili((size.x-1.)/World.TILE),GROUP):
   var vertices=PackedVector3Array()
   var normals=PackedVector3Array()
   var tangents=PackedFloat32Array()
   var colors=PackedColorArray()
   var marks=PackedVector2Array()
   var indices=PackedInt32Array()
   for key_z in range(gz,gz+GROUP):
    for key_x in range(gx,gx+GROUP):
     var start=Vector2i(key_x,key_z)*World.TILE
     if start.x>=size.x-1 or start.y>=size.y-1: continue
     var base=vertices.size()
     for j in n+1:
      for i in n+1:
       var c=(start+Vector2i(i,j)*STEP).min(size-Vector2i.ONE)
       var at=func(x,z): return w.elevations[clampi(z,0,size.y-1)*size.x+clampi(x,0,size.x-1)]
       vertices.append(Vector3(World.ORIGIN.x+c.x*World.CELL,at.call(c.x,c.y),World.ORIGIN.y+c.y*World.CELL))
       var dx:float=at.call(c.x+1,c.y)-at.call(c.x-1,c.y)
       var dz:float=at.call(c.x,c.y+1)-at.call(c.x,c.y-1)
       normals.append(Vector3(-dx,2.*World.CELL,-dz).normalized())
       var t=Vector3(2.*World.CELL,dx,0.).normalized()
       tangents.append_array([t.x,t.y,0.,-1.])
       colors.append(Color.WHITE)
       marks.append(Vector2(key_x,key_z))
     var before=indices.size()
     for j in n:
      for i in n:
       var a=base+j*(n+1)+i
       var corners=[a,a+1,a+n+2,a+n+1]
       if corners.all(func(k): return vertices[k].y<-3.): continue
       var cell=start+Vector2i(i,j)*STEP
       # The detailed islands at the start always stand.
       if World.DETAIL_CELLS.encloses(Rect2i(cell,Vector2i.ONE*STEP)): continue
       if w.beaches.covers.any(func(r): return r.encloses(Rect2i(cell,Vector2i.ONE*STEP))): continue
       indices.append_array([a,a+1,a+n+2,a,a+n+2,a+n+1])
     if indices.size()==before:
      vertices.resize(base); normals.resize(base); tangents.resize(base*4); colors.resize(base); marks.resize(base)
   if indices.is_empty(): continue
   var arrays=[]
   arrays.resize(Mesh.ARRAY_MAX)
   arrays[Mesh.ARRAY_VERTEX]=vertices
   arrays[Mesh.ARRAY_NORMAL]=normals
   arrays[Mesh.ARRAY_TANGENT]=tangents
   arrays[Mesh.ARRAY_COLOR]=colors
   arrays[Mesh.ARRAY_TEX_UV2]=marks
   arrays[Mesh.ARRAY_INDEX]=indices
   var mesh=ArrayMesh.new()
   mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
   var node=MeshInstance3D.new()
   node.name="Land%d_%d"%[gx,gz]
   node.mesh=mesh
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   scene.add_child(node)
   node.owner=scene
   total+=indices.size()/3
 total+=shelf(g,scene)
 var packed=PackedScene.new()
 packed.pack(scene)
 ResourceSaver.save(packed,"res://land/distant.scn",ResourceSaver.FLAG_COMPRESS)
 print("PASS ",scene.get_child_count()," meshes, ",total," triangles, ",FileAccess.get_file_as_bytes("res://land/distant.scn").size()/1024," KB")
 g.queue_free()
 scene.free()
 await process_frame
 await process_frame
 quit()

# The islands and the cape at the start, at 5 m.
func shelf(g,scene) -> int:
 var origin=World.ORIGIN+Vector2(World.DETAIL_CELLS.position)*World.CELL
 var span=Vector2(World.DETAIL_CELLS.size)*World.CELL
 var n=Vector2i((span/5.).round())
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for z in n.y+1:
  for x in n.x+1:
   var p=origin+Vector2(x,z)/Vector2(n)*span
   var h=func(q): return g.height(clampf(q.x,World.DETAIL_MIN.x,World.DETAIL_MAX.x),clampf(q.y,World.DETAIL_MIN.y,World.DETAIL_MAX.y))
   st.set_uv2(Vector2(31,31))
   st.set_color(Color.WHITE)
   st.set_normal(Vector3(h.call(p-Vector2(3,0))-h.call(p+Vector2(3,0)),6.,h.call(p-Vector2(0,3))-h.call(p+Vector2(0,3))).normalized())
   st.set_tangent(Plane(1,0,0,-1))
   st.add_vertex(Vector3(p.x,h.call(p),p.y))
 var count=0
 for z in n.y:
  for x in n.x:
   var a=z*(n.x+1)+x
   for k in [a,a+1,a+n.x+2,a,a+n.x+2,a+n.x+1]: st.add_index(k)
   count+=2
 var node=MeshInstance3D.new()
 node.name="Shelf"
 node.mesh=st.commit()
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 scene.add_child(node)
 node.owner=scene
 return count
