# Builds everything the pilot holds and wears in first person, into gear/.
#   python tools/gear/make.py path/to/subcraft-mcp scratch_folder guns [rifle pistol shotgun longshot]
#   python tools/gear/make.py path/to/subcraft-mcp scratch_folder arms path/to/mpfb2/src/mpfb/data path/to/handcraft/library
#   python tools/gear/make.py - - holds path/to/mpfb2/src/mpfb/data path/to/handcraft/library      (after the other two)
# Needs: pip install bpy numpy pillow
import os,shutil,sys
HERE=os.path.dirname(os.path.abspath(__file__))
sys.path[:0]=[HERE,os.path.join(HERE,"..")]
import numpy as np
from PIL import Image
import layout,paint,smith
from glb import Glb,weld

OUT=os.path.join(HERE,"..","..","gear")
SIZE=2048
# Fine surface for the shader: weave, leather, grain.
TOUCH={"black":(0,0,1),"steel":(0,0,.5),"barrel":(0,0,.5),"poly":(0,0,1),"tan":(0,0,1),"rubber":(0,0,1),"glove":(0,1,0),"sleeve":(1,0,0),"band":(1,0,0),"tab":(1,0,0),"strap":(.6,0,0)}

def pictures(folder,name,size=SIZE,small=None):
    """Three pictures: color; normal; and shade, roughness, metal."""
    found={}
    for f in os.listdir(folder):
        for key in ("BaseColor","Normal","Roughness","Metallic","AO"):
            if f.endswith(key+".png"): found[key]=Image.open(os.path.join(folder,f))
    shrink=lambda im,s:im if im.size[0]==s else im.resize((s,s),Image.LANCZOS)
    shade=np.asarray(found["AO"].convert("L"),np.float32)/255.
    color=np.asarray(found["BaseColor"].convert("RGB"),np.float32)
    color*=(.62+.38*shade)[...,None]             # Shade that survives in direct sun.
    shrink(Image.fromarray(color.clip(0,255).astype(np.uint8)),size).save(os.path.join(OUT,name+"_color.webp"),quality=93,method=6)
    shrink(found["Normal"].convert("RGB"),size).save(os.path.join(OUT,name+"_normal.webp"),quality=95,method=6)
    orm=Image.merge("RGB",[found[k].convert("L") for k in ("AO","Roughness","Metallic")])
    shrink(orm,small or size).save(os.path.join(OUT,name+"_surface.webp"),quality=92,method=6)

def touch(stuff): return np.repeat(np.array([TOUCH.get(k,(0,0,0)) for k in stuff],np.float32),3,0)

def guns(program,scratch,names):
    import guns as shop
    for name in names:
        folder=os.path.join(scratch,name)
        shutil.rmtree(folder,ignore_errors=True);os.makedirs(os.path.join(folder,"tex"))
        smith.clean()
        g=shop.ALL[name]()
        lens=[p for p in g.parts if p[2]=="glass"]
        s=layout.unwrap([p for p in g.parts if p[2]!="glass"])
        model=os.path.join(folder,"model.obj")
        layout.write_obj(model,s,list(paint.STUFF)+["wood"])
        p=paint.Painter(program,folder,model,SIZE)
        paint.gun(p,seed=list(shop.ALL).index(name)*20+1)
        p.finish(os.path.join(folder,"tex"))
        p.close()
        pictures(os.path.join(folder,"tex"),name,SIZE,SIZE//2)
        file=Glb()
        count=0
        for group in dict.fromkeys(s["group"]):
            pick=s["group"]==group
            three=np.repeat(pick,3)
            a,b,c,d=s["spots"][three],s["normals"][three],s["uvs"][three].copy(),touch(s["stuff"][pick])
            c[:,1]=1-c[:,1]
            keep,index=weld(a,b,c)
            file.node(str(group),mesh=file.mesh(str(group),a[keep],b[keep],c[keep],index,colors=d[keep]))
            count+=len(index)//3
        if lens:
            for part in lens: smith.finish(part[0])
            soup=[layout.soup(part[0],np.array(["glass"]*len(part[0].data.polygons)),np.array(["glass"]*len(part[0].data.polygons)),flat=True) for part in lens]
            a=np.concatenate([x["spots"] for x in soup]);b=np.concatenate([x["normals"] for x in soup]);c=np.concatenate([x["uvs"] for x in soup])
            keep,index=weld(a,b,c)
            file.node("glass",mesh=file.mesh("glass",a[keep],b[keep],c[keep],index))
        file.save(os.path.join(OUT,name+".glb"))
        print(name,count,"triangles",flush=True)

if __name__=="__main__":
    os.makedirs(OUT,exist_ok=True)
    program,scratch,what=sys.argv[1:4]
    if what=="guns":
        import guns as shop
        guns(program,os.path.abspath(scratch),sys.argv[4:] or list(shop.ALL))
    elif what=="holds":
        import holds
        holds.write(os.path.join(OUT,"..","holds.gd"),*holds.solve(sys.argv[4],sys.argv[5],OUT))
    else:
        import dress
        dress.make(program,os.path.abspath(scratch),*sys.argv[4:6])
