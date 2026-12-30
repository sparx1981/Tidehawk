import bpy,math
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
bpy.ops.mesh.primitive_grid_add(x_subdivisions=96,y_subdivisions=96)
o=bpy.context.object
o.name="Basalt"
o.data.materials.append(bpy.data.materials.new("Basalt"))
for v in o.data.vertices:
    x,y,z=v.co
    v.co.z=.07*math.sin(6.283*x+math.sin(9.42478*y))+.03*math.sin(15.70796*y+math.sin(12.56637*x))+.012*math.sin(37.699*x+math.cos(47.124*y))
bpy.ops.object.shade_smooth()
bpy.ops.export_scene.gltf(filepath='/tmp/Basalt.glb')
