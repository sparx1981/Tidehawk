"""Blender source for the two halves of the Subcraft botanical material."""
import bpy
from math import sin,cos,exp,pi
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
bpy.ops.mesh.primitive_grid_add(x_subdivisions=256,y_subdivisions=256)
o=bpy.context.object
o.name="Botany"
o.data.materials.append(bpy.data.materials.new("Botany"))
for v in o.data.vertices:
    x,y,_=v.co
    t=pi*y
    if x<0:
        p=2*pi*x+.049*sin(3*t+sin(2*pi*x))+.027*sin(5*t+4*pi*x)
        r=sin(8*p+sin(3*p))+.55*cos(17*p+sin(2*t))+.24*sin(38*p+3*t)
        z=.021*r-.033*exp(-4*(r+1)**2)+.005*sin(79*p+sin(11*t))
    else:
        d=abs(2*x-1)
        rib=sin(8*t-13*d+2*d*d+.35*sin(3*t))
        z=.04*exp(-480*d*d)+.012*exp(-22*rib*rib)*(1-d)+.005*sin(39*t+40*d)+.022*(1-d*d)
    v.co.z=z
bpy.ops.object.shade_smooth()
bpy.ops.export_scene.gltf(filepath='/tmp/patina38/Botany.glb')
