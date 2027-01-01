# Makes walls/age.webp: how things grow old. One sheet that tiles, six metres across.
#   red    where paint and plaster come off first (the shader picks how much)
#   green  rust and damp that run down
#   blue   cracks, in patches
#   alpha  grime, in clouds and streaks
# The patterns are layered in SubCraft (https://github.com/sparx1981/subcraft), without its window:
#   python tools/walls/age.py path/to/subcraft-mcp scratch_folder walls/age.webp     (needs Pillow and NumPy)
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),".."))
import numpy as np
from PIL import Image
from subcraft import SubCraft,fill,noise,sieve

SIZE=1024
program,scratch,out=sys.argv[1:4]
scratch=os.path.abspath(scratch)
os.makedirs(scratch,exist_ok=True)

# Each layer: effects from the bottom up, with how they blend.
LAYERS={
 # Flakes: big patches, broken up by smaller ones, with ragged edges.
 "peel":[("normal",1.,fill(noise("grunge",4,11,.5,.5))),
  ("normal",.42,fill(noise("dirt",7,23,.5,.5))),
  ("normal",.20,fill(noise("grunge",22,29,.5,.4))),
  ("normal",.10,fill(noise("cells",34,31)))],
 # Rust spots that bleed downwards.
 "runs":[("normal",1.,{"type":"generator","kind":"dripping_rust","level":.67,"softness":.16,"noise_amount":.6,"organic_breakup":True,
   "noise":noise("clouds",14,721),"drip":{"intensity":1.,"length":.20,"smoothness":.7,"contrast":.25}})],
 "cracks":[("normal",1.,fill(noise("cracks",4,312,.5,.5))),
  ("lighten",.6,fill(noise("cracks",10,307,.5,.5))),
  ("multiply",1.,fill(noise("grunge",3,41,.50,.22)))],
 "grime":[("normal",1.,fill(noise("streaks",13,711,.5,.5),2,1)),
  ("normal",1.,sieve("blur",radius=4.)),
  ("normal",.62,fill(noise("clouds",5,61,.5,.28))),
  ("overlay",.6,fill(noise("grunge",6,67,.5,.45)))]}

wall=os.path.join(scratch,"wall.obj")
with open(wall,"w") as f:
    f.write("o Wall\nv 0 0 0\nv 1 0 0\nv 1 1 0\nv 0 1 0\nvt 0 0\nvt 1 0\nvt 1 1\nvt 0 1\nvn 0 0 1\nf 1/1/1 2/2/1 3/3/1 4/4/1\n")
craft=SubCraft(program,scratch)
craft("project_new",model_path=wall,resolution=SIZE)
sheets=[]
for name,effects in LAYERS.items():
    craft("layer_add",type="fill",name=name,fill={"base_color":1.})
    for blend,opacity,effect in effects: craft("mask_add_effect",layer=name,effect=effect,blend=blend,opacity=opacity)
    picture=os.path.join(scratch,name+".png")
    craft("render_texture",layer=name,mask=True,max_size=SIZE,save_path=picture)
    sheets.append(np.asarray(Image.open(picture).convert("L"),np.float32)/255.)
craft.run.stdin.close()
craft.run.wait(20)

# Anything that does not meet itself at the edges takes them from a copy moved by half.
def seam(a): return max(np.abs(a[0]-a[-1]).mean(),np.abs(a[:,0]-a[:,-1]).mean())/max(np.abs(np.diff(a,axis=0)).mean(),np.abs(np.diff(a,axis=1)).mean(),1e-4)
def close(a):
    for axis in (0,1):
        a=np.moveaxis(a,axis,0)
        edge=np.minimum(np.arange(SIZE),np.arange(SIZE)[::-1])/(SIZE*.16)
        own=np.clip(edge,0.,1.)[:,None].astype(np.float32)
        own=own*own*(3.-2.*own)
        a=np.maximum(a*own,np.roll(a,SIZE//2,0)*(1.-own))
        a=np.moveaxis(a,0,axis)
    return a
# Every sheet spreads evenly from 0 to 1, so that an amount of .3 means three tenths of the wall.
def even(a):
    order=np.argsort(np.argsort(a.ravel(),kind="stable"),kind="stable")
    return (order/(a.size-1)).reshape(a.shape).astype(np.float32)
done=[]
for name,a in zip(LAYERS,sheets):
    before=seam(a)
    if before>1.4: a=close(a)
    print(f"{name}: mean {a.mean():.3f} spread {a.std():.3f} seam {before:.2f} -> {seam(a):.2f}")
    if name in ("peel","grime"): a=even(a)
    done.append(a)
image=Image.fromarray((np.stack(done,-1)*255.+.5).astype(np.uint8),"RGBA")
image.save(out,lossless=True,quality=100,method=6,exact=True)   # Lossy pictures change most at their edges, which would show as a grid.
print(out,os.path.getsize(out)//1024,"kB")
