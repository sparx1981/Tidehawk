"""Bake crossed volume slices and whole-tree distant views from the full recipe."""
import sys
import numpy as np
from PIL import Image, ImageDraw
species=int(sys.argv[1])
parts=[]
with open('/tmp/crown.bin','rb') as f:
    for layer in range(2):
        n,count=np.fromfile(f,'<u4',2)
        v,norm,c=[np.fromfile(f,'<f4',3*n).reshape(-1,3) for _ in range(3)]
        faces=np.fromfile(f,'<u4',count).reshape(-1,3)
        parts.append((v,norm,c,faces))
height=max(p[0][:,1].max() for p in parts)
radius=max(abs(p[0][:,[0,2]]).max() for p in parts)
span=max(height,2*radius)*1.05
print('span / height',span/height,flush=True)
rng=np.random.default_rng(71+species)
atlas=Image.new('RGBA',(1024,1024))
for axis in range(3):
    images=[Image.new('RGBA',(256,256)) for i in range(5)]
    draws=[ImageDraw.Draw(image) for image in images]
    for layer,(v,norm,c,faces) in enumerate(parts):
        u,y,z=[(0,1,2),(2,1,0),(0,2,1)][axis]
        xy=v[:,[u,y]]*[250/span,-250/span]+[128,128 if axis==2 else 252]
        xy=np.rint(xy).astype(int).tolist()
        depth=v[:,z][faces].mean(1)
        slab=np.clip(((depth/span+(.0 if axis==2 else .5))*4).astype(int),0,3)
        tint=[[56,83,38],[92,110,47],[38,66,49],[61,87,63],[101,106,48],[66,90,39]][species] if layer else [96,74,52]
        light=(.59+.53*v[:,1]/height+.13*norm[:,1]+.13*norm[:,u])*rng.uniform(.86,1.12,len(v))
        rgb=np.clip(light[:,None]*tint,0,255).astype('uint8').tolist()
        for j in depth.argsort():
            a,b,d=faces[j]
            poly=[tuple(xy[k]) for k in (a,b,d)]
            color=tuple(rgb[a])
            draws[4].polygon(poly,color)
            if axis!=2: draws[slab[j]].polygon(poly,color)
    if axis<2:
        for i in range(4): atlas.paste(images[i],(i*256,axis*256))
    atlas.paste(images[4],(axis*256,512))
atlas.save(f'flora/crown{species}.png')
