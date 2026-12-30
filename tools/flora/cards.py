"""Orthographic impostors from the full resolution TreeGen mesh stream."""
import numpy as np
from PIL import Image, ImageDraw
for species, span in enumerate([18,12]):
    image = Image.new("RGBA",(256,256))
    draw = ImageDraw.Draw(image)
    with open(f"/tmp/plant{species}","rb") as f:
        for layer in range(2):
            n,k = np.fromfile(f,"<u4",2)
            v = np.fromfile(f,"<f4",3*n).reshape(-1,3)
            normals = np.fromfile(f,"<f4",3*n).reshape(-1,3)
            c = np.fromfile(f,"<f4",3*n).reshape(-1,3)
            f.seek(12*int(n),1)
            ix = np.fromfile(f,"<u4",k).reshape(-1,3)
            xy = (v[:,:2]*[255/span,-255/span]+[128,255]).astype(int).tolist()
            rgb = np.uint8(255*np.clip(c*(.8+.32*normals[:,1:2]),0,1)**(1/2.2)).tolist()
            for a,b,d in ix[v[:,2][ix].mean(1).argsort()]:
                draw.polygon([tuple(xy[j]) for j in (a,b,d)],tuple(rgb[a]))
    image.save(f"flora/card{species}.png")
