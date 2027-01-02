# A quick look at a shape, without paint:  preview(craft, "out.png", views, people)
import math,os
import numpy as np
import bpy
from mathutils import Matrix,Vector
TONES={"skin":(.16,.19,.12),"frame":(.05,.055,.05),"inside":(.10,.105,.10),"cloth":(.09,.10,.07),"steel":(.16,.17,.18),"black":(.03,.032,.035),"barrel":(.06,.065,.07),"bright":(.5,.5,.5),"olive":(.14,.15,.08),"yellow":(.6,.42,.05),"rubber":(.03,.03,.03),"lens":(.01,.02,.05),"glass":(.01,.02,.05),"screen":(.1,.7,.5),"blade":(.05,.055,.06),"strap":(.22,.20,.14),"brass":(.5,.35,.1),"red":(.5,.04,.02),"accent":(.4,.05,.03),"white":(.7,.7,.66),"lamp_red":(1.,.05,.02),"lamp_green":(.05,1.,.3),"lamp_white":(1,1,1),"burnt":(.14,.10,.07)}
def shader(tone,clear=False,metal=.0,rough=.5):
    m=bpy.data.materials.new("m");m.use_nodes=True;b=m.node_tree.nodes["Principled BSDF"];b.inputs["Base Color"].default_value=(*tone,1);b.inputs["Roughness"].default_value=rough;b.inputs["Metallic"].default_value=metal
    if clear: b.inputs["Alpha"].default_value=.30;b.inputs["Roughness"].default_value=.05
    return m
def solid(name,v,t,n=None,material=None):
    mesh=bpy.data.meshes.new(name);mesh.from_pydata([tuple(x) for x in v],[],[tuple(int(i) for i in x) for x in t])
    if n is not None: mesh.polygons.foreach_set("use_smooth",[True]*len(mesh.polygons));mesh.normals_split_custom_set_from_vertices([tuple(x) for x in n])
    o=bpy.data.objects.new(name,mesh);bpy.context.scene.collection.objects.link(o)
    if material: mesh.materials.append(material)
    return o
def preview(c,path,views,people=(),size=(900,560),samples=10):
    """views: [(eye, target, lens), ...]; people: [(obj file, matrix), ...]"""
    made={}
    for p in c.parts:
        k=p["stuff"];made.setdefault(k,shader(TONES.get(k,(.5,0,.5)),metal=.8 if k in("bright","barrel") else 0.))
        move=c.facts.get("pivot",{}).get(p["group"],(0,0,0))
        for m in p["places"]:
            t=p["t"][:,::-1] if np.linalg.det(m[:3,:3])<0 else p["t"];solid(k,p["v"]@m[:3,:3].T+m[:3,3]+move,t,p["n"]@np.linalg.inv(m[:3,:3]),made[k])
    g=shader((.02,.05,.07),True)
    for _,d,m in c.glass: solid("glass",d["v"]@m[:3,:3].T+m[:3,3],d["t"][:,::-1] if np.linalg.det(m[:3,:3])<0 else d["t"],d["n"]@np.linalg.inv(m[:3,:3]),g)
    skin=shader((.25,.27,.16))
    for file,m in people:
        v=[];t=[]
        for line in open(file):
            q=line.split();(v if q[0]=="v" else t).append([float(x) for x in q[1:]] if q[0]=="v" else [int(x)-1 for x in q[1:]])
        v=np.array(v)@np.asarray(m)[:3,:3].T+np.asarray(m)[:3,3];solid("person",v,t,None,skin)
    scene=bpy.context.scene;scene.render.engine="CYCLES";scene.cycles.samples=samples;scene.cycles.use_denoising=True;scene.cycles.max_bounces=4;scene.render.threads_mode="FIXED";scene.render.threads=3;scene.render.resolution_x,scene.render.resolution_y=size;scene.view_settings.view_transform="AgX"
    w=bpy.data.worlds.new("w");w.use_nodes=True;w.node_tree.nodes["Background"].inputs[0].default_value=(.55,.66,.80,1);w.node_tree.nodes["Background"].inputs[1].default_value=.9;scene.world=w
    sun=bpy.data.objects.new("sun",bpy.data.lights.new("sun","SUN"));sun.data.energy=4.;sun.data.angle=.03;sun.matrix_world=look(Vector((-4,9,-6)),Vector((0,0,0)));scene.collection.objects.link(sun)
    cam=bpy.data.objects.new("cam",bpy.data.cameras.new("cam"));scene.collection.objects.link(cam);scene.camera=cam;out=[]
    for i,(eye,to,lens) in enumerate(views):
        cam.data.lens=lens;cam.matrix_world=look(Vector(eye),Vector(to));f=f"{path}_{i}.png";scene.render.filepath=f;bpy.ops.render.render(write_still=True);out.append(f)
    from PIL import Image
    im=[Image.open(f).convert("RGB") for f in out];cols=2;rows=(len(im)+1)//2;sheet=Image.new("RGB",(size[0]*cols,size[1]*rows))
    for i,x in enumerate(im): sheet.paste(x,(i%2*size[0],i//2*size[1]));os.remove(out[i])
    sheet.save(path+".jpg",quality=90)
def look(eye,to):
    z=(eye-to).normalized();x=Vector((0,1,0)).cross(z).normalized();y=z.cross(x);m=Matrix((x,y,z)).transposed().to_4x4();m.translation=eye;return m
