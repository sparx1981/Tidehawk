# Takes the painted rotors out of the title picture, and makes the sheet the game turns in their place.
# Run: python tools/title/rotors.py   (needs numpy, Pillow and opencv)
import os
import cv2, numpy as np
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__))
OUT=os.path.join(HERE,'..','..','branding')
art=np.array(Image.open(os.path.join(HERE,'painted.webp')).convert('RGB'))
H,W=art.shape[:2]
SS=4
mask=np.zeros((H*SS,W*SS),np.uint8)
def at(frame,p): return (frame[0]+p[0]/frame[2],frame[1]+p[1]/frame[2])
def poly(frame,points,m=mask,tone=255):
 cv2.fillPoly(m,[np.round(np.array([at(frame,p) for p in points])*SS).astype(np.int32)],tone)
# Strokes with their own thickness at every point.
def stroke(frame,points,m=mask,tone=255):
 for a,b in zip(points,points[1:]):
  n=max(2,int(np.hypot(b[0]-a[0],b[1]-a[1])/2))
  for t in np.linspace(0,1,n):
   x,y=at(frame,(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t))
   r=(a[2]+(b[2]-a[2])*t)/frame[2]/2
   cv2.circle(m,(int(round(x*SS)),int(round(y*SS))),max(1,int(round(r*SS))),tone,-1)
L=(455,310,5)     # Close-ups the points were read from: left, top and scale.
R=(735,325,4)
M=(740,375,12)
F=(1180,300,5)
I=(0,0,1)
# The four big blades and their grips.
poly(I,[(496,504),(560,478),(655,449),(766,414),(767,441),(655,477),(530,516),(497,516)])
poly(I,[(551,431),(575,423),(746,409),(746,427),(640,435),(575,440),(551,439)])
poly(I,[(844,389),(950,347),(1022,328),(1046,329),(1043,340),(1000,353),(850,404)])
poly(I,[(843,398),(870,400),(1095,377),(1114,382),(1101,400),(875,417),(843,416)])
poly(M,[(-20,440),(540,355),(560,440),(560,620),(260,740),(100,745),(-20,800)])
poly(M,[(790,350),(1020,225),(1460,120),(1460,470),(1290,500),(1160,535),(880,560),(890,430),(800,415)])
# The painted wind.
stroke(L,[(1470,330,8),(1330,362,14),(1000,450,34),(700,545,44),(400,680,62),(200,775,84),(120,850,108),(140,905,112),(230,955,80),(500,978,62),(900,955,50),(1200,912,40),(1440,868,26)])
stroke(L,[(1375,402,8),(1000,487,26),(700,585,34),(500,665,40),(350,752,56),(312,820,70),(340,862,66),(450,892,44),(700,905,36),(1100,875,30),(1510,815,22)])
stroke(L,[(485,718,10),(600,655,22),(720,600,28),(880,570,22)])
stroke(L,[(330,700,20),(215,790,28),(205,825,30)])
stroke(L,[(790,615,20),(640,672,50),(585,745,92),(640,770,66),(700,780,40),(830,792,20)])
stroke(R,[(480,148,8),(600,120,12),(800,64,22),(1000,38,30),(1200,32,34),(1380,50,48),(1510,90,80),(1560,140,92),(1530,205,92),(1440,275,70),(1250,360,50),(1050,435,32),(820,497,12)])
stroke(R,[(620,118,8),(800,74,14),(1000,66,18),(1180,66,20),(1310,90,28),(1385,135,40),(1390,185,40),(1330,250,40),(1230,310,32),(1100,365,24),(970,414,10)])
stroke(R,[(720,116,8),(880,104,14),(1030,108,24),(1120,125,40),(1180,160,62),(1180,210,56),(1110,275,40),(980,340,28),(840,390,18),(700,436,8)])
stroke(R,[(1120,130,30),(1145,170,34),(1120,225,18)])
stroke(R,[(1400,60,20),(1480,110,40),(1480,170,40),(1430,220,20)])
stroke(R,[(1500,215,50),(1420,290,40),(1300,345,30)])
# Tail rotor.
stroke(L,[(1066,372,52),(1118,590,48)])
stroke(L,[(1150,690,48),(1226,866,52)])
poly(L,[(1030,600),(1120,585),(1195,590),(1195,700),(1120,810),(1080,800),(1075,730),(1020,700)])
# The rods under the grips.
stroke(M,[(430,640,95),(455,800,80)])
stroke(M,[(1005,530,95),(1020,690,80)])
# The flight behind it.
SMALL=[((240,412),[(400,368),(58,400),(33,456),(420,407)],(466,408),42),((760,264),[(857,232),(643,243),(626,277),(864,258)],(896,263),29),
 ((1045,412),[(1170,376),(906,392),(886,431),(1172,407)],(1207,417),29),((725,531),[(792,511),(630,518),(626,540),(797,540)],(826,545),24)]
for hub,tips,tail,r in SMALL:
 for t in tips:
  k=14./max(1.,np.hypot(t[0]-hub[0],t[1]-hub[1]))
  stroke(F,[(hub[0]+(t[0]-hub[0])*k,hub[1]+(t[1]-hub[1])*k-4,18),(t[0],t[1],18)])
 cv2.circle(mask,tuple(int(v*SS) for v in at(F,tail)),int((r+5)/5*SS),255,-1)
hole=cv2.dilate((cv2.resize(mask,(W,H),interpolation=cv2.INTER_AREA)>30).astype(np.uint8),np.ones((5,5),np.uint8))>0
# What stays in front: the cap of the mast and the block under it.
def piece(points):
 m=np.zeros_like(mask)
 poly(M,points,m)
 return cv2.resize(m,(W,H),interpolation=cv2.INTER_AREA)
cap=piece([(312,322),(560,200),(612,176),(948,226),(946,248),(765,304),(778,400),(700,430),(600,425),(535,380),(318,378)])
block=piece([(535,340),(775,310),(800,430),(895,440),(895,530),(815,570),(850,735),(1100,690),(1100,770),(900,830),(900,930),(700,1000),(660,985),(660,880),(440,890),(410,850),(640,790),(625,650),(560,600),(555,470)])
kept=(cap>90)|(block>90)
# Every part of the scene is mended from its own colors only: paper from paper, sea from sea.
def part(*shapes):
 m=np.zeros_like(mask)
 for frame,points in shapes: poly(frame,points,m)
 return cv2.resize(m,(W,H),interpolation=cv2.INTER_AREA).astype(np.float32)/255.
torn=[(1700,10),(1660,22),(1600,26),(1540,36),(1512,54),(1470,62),(1440,78),(1412,76),(1390,86),(1350,78),(1330,80),(1290,68),(1260,70),(1200,58),(1160,62),(1110,44),(1080,44),(1040,32),(1000,36),(960,34),(930,44),(890,46),(860,56),(800,72),(755,88),(690,112)]
card=part((R,[(-2000,-1400),(2000,-1400),(2000,-60)]+torn+[(660,108),(600,88),(520,86),(430,80),(360,66),(300,74),(180,110),(80,128),(0,136),(-400,60),(-1400,120)]))
fin=part((L,[(888,568),(935,548),(1012,640),(1052,705),(1090,850),(1158,965),(1168,1060),(1060,1060),(978,830),(918,690),(900,600)]))
hill=part((L,[(-60,690),(20,652),(60,668),(190,748),(300,792),(440,828),(478,842),(-60,842)]))
sand=part((L,[(-60,842),(478,840),(478,848),(-60,862)]))
hull=part((L,[(1420,905),(1480,765),(1560,735),(1700,700),(1700,1060),(1130,1060),(1150,985),(1260,925)]),(M,[(150,1080),(280,1000),(560,980),(1050,850),(1330,835),(1440,900),(1440,1080)]))
solid=np.maximum.reduce([card,fin,hill,sand,hull])
below=np.zeros((H,W),bool)
below[471:]=True
shade=cv2.cvtColor(art,cv2.COLOR_RGB2GRAY)
birds=np.zeros((H,W),bool)
birds[330:425,1175:1465]=True
bodies=birds&(cv2.dilate((shade<158).astype(np.uint8),np.ones((3,3),np.uint8))>0)
mast=cv2.dilate(kept.astype(np.uint8),np.ones((7,7),np.uint8))>0
def wide(m,n): return cv2.dilate(m.astype(np.uint8),np.ones((n,n),np.uint8))>0
def mend(image,own,gaps,soften):
 if not gaps.any(): return image
 ys,xs=np.where(gaps)
 box=slice(max(0,ys.min()-40),min(H,ys.max()+40)),slice(max(0,xs.min()-40),min(W,xs.max()+40))
 blocked=(hole|mast|~own)[box].astype(np.uint8)*255
 out=image.astype(np.float32).copy()
 filled=cv2.inpaint(art[box],blocked,7,cv2.INPAINT_TELEA).astype(np.float32)
 if soften: filled=cv2.GaussianBlur(filled,(0,0),soften)
 cut=gaps[box]
 out[box][cut]=filled[cut]
 return out
open_air=~wide(solid>.02,5)
clean=art.astype(np.float32)
clean=mend(clean,~below&open_air&~bodies,hole&~below,2.6)
clean=mend(clean,below&open_air,hole&below,1.)
for cover,soften in [(hill,0.),(sand,0.),(fin,0.),(hull,0.),(card,0.)]:
 over=mend(clean,wide(cover>.98,1)&(cv2.erode((cover>.98).astype(np.uint8),np.ones((3,3),np.uint8))>0),hole&(cover>0),soften)
 blend=(cover*hole)[...,None]
 clean=clean*(1-blend)+over*blend
# The torn edge of the card: a pale lip, and its shadow on the sky.
lip=np.zeros((H*SS,W*SS),np.uint8)
line=np.round(np.array([at(R,p) for p in torn])*SS).astype(np.int32)
cv2.polylines(lip,[line],False,255,5)
lip=cv2.resize(lip,(W,H),interpolation=cv2.INTER_AREA).astype(np.float32)/255.
fade=(hole*lip)[...,None]
clean=clean*(1-fade*.8)+np.array([226,182,128],np.float32)*fade*.8
drop=cv2.GaussianBlur(np.roll(card,5,0),(0,0),4.)*(1-card)*wide(hole,3)*(np.arange(H)[:,None]<352)
clean*=1-.20*drop[...,None]
ring=wide(hole,3)&~(cv2.erode(hole.astype(np.uint8),np.ones((3,3),np.uint8))>0)&(solid<.02)
clean[ring]=cv2.GaussianBlur(clean,(0,0),1.)[ring]
rng=np.random.default_rng(7)
grain=cv2.GaussianBlur(rng.normal(0,1,(H,W)).astype(np.float32),(0,0),.8)*3.2
clean=np.where(hole[...,None],clean+grain[...,None],clean)
front=np.maximum(cap,block).astype(np.float32)[...,None]/255.
clean=(clean*(1-front)+art*front).clip(0,255).round().astype(np.uint8)
Image.fromarray(clean).save(os.path.join(OUT,'title-art.webp'),quality=93,method=6)
# ---- The sheet: blade, grip, wind, cap and block ----
sheet=np.zeros((256,512,4),np.float32)
yy,xx=np.mgrid[0:64,0:512].astype(np.float32)
u=xx/511.; v=(yy-31.5)/31.5
edge=np.where(u<.10,.34+.5*(u/.10),.84)                     # Narrow at the root.
edge=np.where(u>.985,.84-(u-.985)*14.,edge)
cover=np.clip((edge-np.abs(v))*16.,0,1)*np.clip((.996-u)*200.,0,1)*np.clip(u*200.,0,1)
paper=cv2.GaussianBlur(rng.normal(0,1,(64,512)).astype(np.float32),(0,0),2.2)*9.+cv2.GaussianBlur(rng.normal(0,1,(64,512)).astype(np.float32),(0,0),14,sigmaY=2.)*16.
tone=62.+paper+np.where(v<-.34,30.*(1.+v*.2),0.)+np.where(v>.55,-16.,0.)+np.where(np.abs(v+.34)<.05,24.,0.)+np.where(u>.93,-12.,0.)
sheet[0:64]=np.dstack([tone*1.02,tone*.985,tone*.99,cover*255.])
yy,xx=np.mgrid[0:32,0:512].astype(np.float32)
v=(yy-15.5)/15.5; u=xx/511.
bolt=np.exp(-(((u-.78)*16.)**2+(v*2.4)**2)*2.)
tone=84.+rng.normal(0,3,(32,512))+np.where(v<-.3,34.,0.)+np.where(v>.5,-28.,0.)-bolt*46.
tone=np.where((u>.60)&(u<.64),40.,tone)
size=np.where(u>.64,.92,.56)
cover=np.clip((size-np.abs(v))*9.,0,1)*np.clip((.99-u)*140.,0,1)
sheet[64:96]=np.dstack([tone*1.03,tone*.99,tone*.99,cover*255.])
strand=.72+.28*np.sin(v*9.+1.2)*np.cos(v*21.)
sheet[96:128]=np.dstack([np.full((32,512),255.),np.full((32,512),244.),np.full((32,512),226.),255.*np.clip((1.-np.abs(v))*3.,0,1)*strand])
x0,y0,w,h=740,380,128,96
for k,part in enumerate([cap,block]):
 sheet[144:144+h,8+k*160:8+k*160+w]=np.dstack([art[y0:y0+h,x0:x0+w],part[y0:y0+h,x0:x0+w]])
Image.fromarray(sheet.clip(0,255).astype(np.uint8)).save(os.path.join(OUT,'title-rotor.png'),optimize=True)
print('holes',hole.mean())
