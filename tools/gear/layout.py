# Joins the parts of a model, lays them out on one picture and writes them for SubCraft.
import math
import bpy,bmesh
import numpy as np
from smith import finish

def unwrap(parts,margin=.0028,angle=66.,favour={}):
    """One mesh from the parts of a Gun. Equal copies share one patch of the picture."""
    repeats={k:p[3] for k,p in enumerate(parts) if p[3]>1}
    bm=bmesh.new()
    group=[];stuff=[];part=[]
    for k,(o,g,s,_) in enumerate(parts):
        before=len(bm.faces)
        bm.from_mesh(o.data)
        new=len(bm.faces)-before
        group+=[g]*new;stuff+=[s]*new;part+=[k]*new
    mesh=bpy.data.meshes.new("all")
    bm.to_mesh(mesh);bm.free()
    for o,*_ in parts: bpy.data.objects.remove(o)
    whole=bpy.data.objects.new("all",mesh)
    bpy.context.scene.collection.objects.link(whole)
    finish(whole)
    mesh=whole.data
    bpy.context.view_layer.objects.active=whole
    whole.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle),island_margin=0.,area_weight=.3,correct_aspect=True,scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    mesh=whole.data
    part=np.array(part)
    uv=np.zeros(len(mesh.loops)*2,np.float32)
    layer=mesh.uv_layers.active.data
    layer.foreach_get("uv",uv)
    uv=uv.reshape(-1,2)
    start=np.array([p.loop_start for p in mesh.polygons]);size=np.array([p.loop_total for p in mesh.polygons])
    for k,count in repeats.items():
        faces=np.nonzero(part==k)[0]
        a=start[faces[0]];b=start[faces[-1]]+size[faces[-1]]
        each=(b-a)//count
        assert each*count==b-a,(k,count,b-a)
        for i in range(1,count): uv[a+i*each:a+(i+1)*each]=uv[a:a+each]
    for k,scale in favour.items():
        for f in np.nonzero(part==k)[0]: uv[start[f]:start[f]+size[f]]*=scale
    layer.foreach_set("uv",uv.reshape(-1))
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True,rotate_method="AXIS_ALIGNED",scale=True,merge_overlap=bool(repeats),margin_method="FRACTION",margin=margin,shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    return soup(whole,np.array(group),np.array(stuff),part)

def soup(o,group,stuff,part=None,flat=False):
    """Loose triangles as arrays."""
    mesh=o.data
    mesh.calc_loop_triangles()
    n=len(mesh.loop_triangles)
    loops=np.zeros(n*3,np.int32);mesh.loop_triangles.foreach_get("loops",loops)
    owner=np.zeros(n,np.int32);mesh.loop_triangles.foreach_get("polygon_index",owner)
    spots=np.zeros(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get("co",spots)
    vert=np.zeros(len(mesh.loops),np.int32);mesh.loops.foreach_get("vertex_index",vert)
    normals=np.zeros(len(mesh.loops)*3,np.float32);mesh.corner_normals.foreach_get("vector",normals)
    uv=np.zeros(len(mesh.loops)*2,np.float32)
    if not flat: mesh.uv_layers.active.data.foreach_get("uv",uv)
    return {"spots":spots.reshape(-1,3)[vert[loops]],"normals":normals.reshape(-1,3)[loops],"uvs":uv.reshape(-1,2)[loops],"group":group[owner],"stuff":stuff[owner],"vert":vert[loops],"part":None if part is None else part[owner]}

def write_obj(path,s,kinds):
    """One object for each material, in the order given."""
    with open(path,"w") as f:
        n=1
        for kind in kinds:
            pick=np.repeat(s["stuff"]==kind,3)
            a=s["spots"][pick];b=s["normals"][pick];c=s["uvs"][pick]
            if len(a)==0: continue
            f.write(f"o {kind}\n")
            f.write("".join("v %.6f %.6f %.6f\n"%tuple(x) for x in a))
            f.write("".join("vt %.6f %.6f\n"%tuple(x) for x in c))
            f.write("".join("vn %.5f %.5f %.5f\n"%tuple(x) for x in b))
            f.write("".join(f"f {i}/{i}/{i} {i+1}/{i+1}/{i+1} {i+2}/{i+2}/{i+2}\n" for i in range(n,n+len(a),3)))
            n+=len(a)
