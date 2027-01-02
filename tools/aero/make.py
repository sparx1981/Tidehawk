# Builds the helicopters into craft/: shapes as .glb, three pictures each, and a table of places for the game.
#   python tools/aero/make.py path/to/subcraft-mcp scratch_folder [names]
# Needs: pip install bpy numpy scipy pillow contourpy
import json,os,sys
sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[HERE,os.path.join(HERE,"..","gear"),os.path.join(HERE,"..")]
import numpy as np
from PIL import Image
import smith,coat,crafts
from glb import Glb
OUT=os.path.join(HERE,"..","..","craft")

def write(c,path):
    """One mesh for each group. Colour: painted with the paint job, glowing, blinking."""
    file=Glb();count={}
    for group in dict.fromkeys(g for p in c.parts for g in p["to"]):
        v=[];n=[];u=[];k=[];t=[];at=0;home=np.array(c.facts.get("pivot",{}).get(group,(0,0,0)),float)
        for p in c.parts:
            if group not in p["to"]: continue
            i=p["t"].reshape(-1);mark=(float(p["stuff"] in coat.PAINTED),coat.GLOWS.get(p["stuff"],0.),float(p["stuff"]=="lamp_red"))
            key=np.c_[i,np.round(p["flat"].reshape(-1,2)*1e6)].astype(np.int64);_,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True);j=i[first];uv=p["flat"].reshape(-1,2)[first];tri=inv.reshape(-1,3)
            for m,g in zip(p["places"],p["to"]):
                if g!=group: continue
                v.append(p["v"][j]@m[:3,:3].T+m[:3,3]-(home if c.facts.get("placed",{}).get(group) else 0));w=p["n"][j]@np.linalg.inv(m[:3,:3]);n.append(w/np.maximum(np.linalg.norm(w,axis=1,keepdims=True),1e-9));u.append(np.c_[uv[:,0],1-uv[:,1]]);k.append(np.tile(mark,(len(j),1)));t.append((tri[:,::-1] if np.linalg.det(m[:3,:3])<0 else tri)+at);at+=len(j)
        t=np.concatenate(t);count[group]=len(t);file.node(group,mesh=file.mesh(group,np.concatenate(v),np.concatenate(n),np.concatenate(u),t,colors=np.concatenate(k)),translation=home.tolist())
    for group in dict.fromkeys(g for g,_,_ in c.glass):
        v=[];n=[];u=[];t=[];at=0;home=np.array(c.facts.get("pivot",{}).get(group,(0,0,0)),float)
        for g,d,m in c.glass:
            if g!=group: continue
            v.append(d["v"]@m[:3,:3].T+m[:3,3]-home);n.append(d["n"]@np.linalg.inv(m[:3,:3]));u.append(d["uv"]);t.append((d["t"][:,::-1] if np.linalg.det(m[:3,:3])<0 else d["t"])+at);at+=len(d["v"])
        t=np.concatenate(t);count[group]=len(t);file.node(group,mesh=file.mesh(group,np.concatenate(v),np.concatenate(n),np.concatenate(u),t),translation=home.tolist())
    file.save(path);return count

PICTURE="""[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=2
compress/normal_map=%d
mipmaps/generate=true
detect_3d/compress_to=0
"""
MODEL="""[remap]

importer="scene"
type="PackedScene"

[params]

meshes/ensure_tangents=true
meshes/generate_lods=true
meshes/create_shadow_meshes=true
animation/import=false
"""
def note(path,text):
    """How Godot should read a new file."""
    if not os.path.exists(path+".import"): open(path+".import","w").write(text)

def places(name,facts):
    """Seats, guns and hubs for airframe.gd."""
    path=os.path.join(OUT,"places.gd");have={}
    if os.path.exists(path): have=json.loads(open(path).read().split("const ALL=",1)[1])
    have[name]={k:facts[k] for k in KEEP if k in facts}
    clean=lambda x:round(float(x),4) if isinstance(x,(float,np.floating)) else {k:clean(v) for k,v in x.items()} if isinstance(x,dict) else [clean(v) for v in x] if isinstance(x,(list,tuple)) else x
    rows=",\n".join(' "%s":%s'%(k,json.dumps(clean(have[k]))) for k in crafts.ALL if k in have);open(path,"w").write("extends RefCounted\n# Written by tools/aero/make.py: where the crew sits, where weapons and hubs are.\nconst ALL={\n"+rows+"\n}\n")
KEEP=("crew","riders","mates","gun","pod","nose","mouth","discs","first","second","belly","pattern","tint","finish","hinge","light")

def picture(a,path,size,quality):
    im=Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8));(im if im.size[0]==size else im.resize((size,size),Image.LANCZOS)).save(path,quality=quality,method=5);note(path,PICTURE%("_normal" in path))

if __name__=="__main__":
    os.makedirs(OUT,exist_ok=True);program,scratch=sys.argv[1:3]
    for name in sys.argv[3:] or list(crafts.ALL):
        smith.clean();c=crafts.ALL[name]();size=c.facts.get("size",2048);color,normal,surface=coat.coat(c,program,os.path.join(os.path.abspath(scratch),name),2048,seed=list(crafts.ALL).index(name)*20+1)
        picture(color,os.path.join(OUT,name+"_color.webp"),size,92);picture(normal,os.path.join(OUT,name+"_normal.webp"),size,93);picture(surface,os.path.join(OUT,name+"_surface.webp"),size//2,90)
        count=write(c,os.path.join(OUT,name+".glb"));note(os.path.join(OUT,name+".glb"),MODEL);places(name,c.facts);print(name,count,sum(count.values()),"triangles",flush=True)
