#!/usr/bin/env python3
"""Pack the road surfaces: python3 surfaces.py SCANS OUT

SCANS holds one folder for each Poly Haven scan (CC0, 1K JPG: Diffuse, nor_gl, arm, Displacement).
Writes skins.webp (colour and height) and bumps.webp (normal x, y, roughness, occlusion), one
square below the other, and cracks.webp: long cracks, crazed asphalt, tar seams and worn spots.
"""
import glob,sys
import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

SIZE=1024
# Scan, mean colour in sRGB, how much of the scan's own colour stays, contrast.
LAYERS=[
 ("road_damaged",(92,91,88),.30,1.25),      # Asphalt that breaks up.
 ("cobblestone_floor_08",(128,121,110),.75,1.0), # Setts in rows.
 ("patterned_cobblestone",(116,111,103),.8,1.15), # Small setts laid in fans.
 ("rocky_trail",(150,132,108),.9,1.1),      # Stones pressed into earth.
 ("cracked_concrete_02",(146,142,133),.4,1.3), # Bridge decks.
]

def load(folder,name,mode="RGB"):
 f=glob.glob(f"{folder}/{name}.*")[0]
 im=Image.open(f)
 if name=="Displacement" and im.mode.startswith("I"):
  a=np.asarray(im).astype(np.float32); a/=max(a.max(),1.)
  return np.asarray(Image.fromarray(a).resize((SIZE,SIZE),Image.LANCZOS))
 return np.asarray(im.convert(mode).resize((SIZE,SIZE),Image.LANCZOS)).astype(np.float32)/255.

def level(h):
 """Heights from 0 to 1, without the slow waves of the scanned ground."""
 h=h-ndimage.gaussian_filter(h,SIZE*.16,mode="wrap")*.8
 lo,hi=np.percentile(h,[1.,99.])
 return np.clip((h-lo)/(hi-lo),0.,1.)

def layers(src):
 skins=[];bumps=[]
 for name,mean,keep,contrast in LAYERS:
  d=f"{src}/{name}"
  color=load(d,"Diffuse")
  grey=color@np.array([.3,.59,.11],np.float32)
  tone=color/np.maximum(grey[...,None],.02)
  tone=1.+(tone/tone.mean((0,1))-1.)*keep
  light=(grey/grey.mean())
  light=1.+(light-1.)*contrast
  out=np.clip(light[...,None]*tone*np.array(mean)/255.,0.,1.)
  out*=np.array(mean)/255./out.mean((0,1))
  skins.append(np.dstack([np.clip(out,0.,1.),level(load(d,"Displacement","L"))]))
  n=load(d,"nor_gl"); arm=load(d,"arm")
  bumps.append(np.dstack([n[...,0],n[...,1],arm[...,1],arm[...,0]]))
 return np.vstack(skins),np.vstack(bumps)

def near(points,reach=6.):
 """1 on a line of points, falling to 0 a few pixels away. Wraps round."""
 scale=2
 mask=np.ones((SIZE*scale,SIZE*scale),bool)
 q=(np.mod(points,SIZE)*scale).astype(int)%(SIZE*scale)
 mask[q[:,1],q[:,0]]=False
 pad=int(reach*scale)+2
 d=ndimage.distance_transform_edt(np.pad(mask,pad,mode="wrap"))[pad:-pad,pad:-pad]/scale
 d=d.reshape(SIZE,scale,SIZE,scale).mean((1,3))
 return np.clip(1.-d/reach,0.,1.)

def walk(rng,at,angle,length,wander,branch=0.,out=None,depth=0):
 """A line that keeps its course but jitters, as a crack does."""
 if out is None: out=[]
 p=np.array(at,float); turn=0.
 for i in range(int(length)):
  turn=turn*.90+rng.normal()*wander
  if rng.random()<.035: angle+=rng.normal()*.34
  p=p+np.array([np.cos(angle+turn),np.sin(angle+turn)])
  out.extend([p.copy(),p-.5*np.array([np.cos(angle+turn),np.sin(angle+turn)])])
  if depth<2 and rng.random()<branch:
   walk(rng,p,angle+rng.choice([-1,1])*rng.uniform(.5,1.2),length*rng.uniform(.12,.4),wander,branch,out,depth+1)
 return out

def cracks():
 rng=np.random.default_rng(87)
 lines=[]
 for i in range(11):
  walk(rng,rng.uniform(0,SIZE,2),rng.choice([0.,np.pi/2])+rng.normal()*.2,rng.uniform(260,900),.115,.0065,lines)
 long=near(np.array(lines))
 # Crazed asphalt: the borders of small cells, bent a little.
 cells=rng.uniform(0,SIZE,(1500,2))
 tree=cKDTree(cells,boxsize=SIZE)
 yy,xx=np.mgrid[0:SIZE,0:SIZE].astype(float)
 wave=[ndimage.gaussian_filter(rng.normal(size=(SIZE,SIZE)),s,mode="wrap") for s in (5,5,16,16)]
 wave=[w/w.std() for w in wave]
 q=np.stack([np.mod(xx+wave[0]*1.6+wave[2]*3.,SIZE).ravel(),np.mod(yy+wave[1]*1.6+wave[3]*3.,SIZE).ravel()],1)
 q=np.minimum(q,SIZE-1e-6)
 d,_=tree.query(q,k=2,workers=2)
 craze=np.clip(1.-(d[:,1]-d[:,0])/7.,0.,1.).reshape(SIZE,SIZE)
 seams=[]
 for i in range(5): walk(rng,rng.uniform(0,SIZE,2),rng.choice([0.,np.pi/2])+rng.normal()*.25,rng.uniform(200,620),.06,.0022,seams)
 tar=near(np.array(seams),9.)
 spots=sum(ndimage.gaussian_filter(rng.normal(size=(SIZE,SIZE)),s,mode="wrap")*s for s in (3,8,22))
 spots=np.clip(.5+spots/spots.std()*.2,0.,1.)
 return np.dstack([long,craze,tar,spots])

def save(a,path,quality):
 Image.fromarray((np.clip(a,0.,1.)*255.+.5).astype(np.uint8),"RGBA").save(path,quality=quality,method=4,exact=True)
 print(path,a.shape)

if __name__=="__main__":
 src,out=sys.argv[1:3]
 skins,bumps=layers(src)
 save(skins,out+"/skins.webp",88)
 save(bumps,out+"/bumps.webp",88)
 save(cracks(),out+"/cracks.webp",90)
