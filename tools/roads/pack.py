"""Pack the Subcraft export into Godot data textures. Run from project root."""
from pathlib import Path
import shutil
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

source = Path(sys.argv[1])
target = Path('materials/road')
def read(kind):
    path = source / ('Aggregate_Aggregate_' + kind + '.png')
    if kind != 'Height':
        shutil.copyfile(path, target / (kind + '.png'))
    return np.array(Image.open(path))

height = read('Height')
orm = read('ORM')
normal = read('Normal')
rgb = read('BaseColor')
assert height.dtype == np.uint16 and np.ptp(height) > 100
assert np.max(orm[:,:,2]) == 0 and normal[:,:,2].mean() > 210
# Signed Subcraft height about 32768. Fit the useful range before quantizing.
lo, hi = np.percentile(height, [.2, 99.8])
h = np.clip((height-lo)/(hi-lo), 0., 1.)
tint = gaussian_filter(rgb[:,:,0].astype(float), 4, mode='wrap')
macro = np.dstack((h*255, orm[:,:,1], 128+(tint-tint.mean())*6))
lum = rgb.mean(axis=2)
fine = lum - gaussian_filter(lum, 1.3, mode='wrap')
detail = np.dstack((normal[:,:,:2], 127.5+fine*2.3))
for name, data in [('Macro',macro),('Detail',detail)]:
    a = np.clip(data.round(),0,255).astype('uint8')
    Image.fromarray(a).save(target/(name+'.png'))
    print(name, a.mean((0,1)), a.std((0,1)))
print('Height endpoints', lo, hi)
