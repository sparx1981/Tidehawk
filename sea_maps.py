"""Bake a tileable capillary wave normal field and seabed light concentration.
The game offsets two scales of the map independently and adds simulated waves.
"""
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(202)
y, x = np.mgrid[:N, :N]
kx, ky = np.meshgrid(np.fft.fftfreq(N)*N, np.fft.fftfreq(N)*N)
k = np.hypot(kx, ky).clip(1)
direction = (kx*.42 + ky*.907) / k
# Truncated, directional Phillips spectrum. Omit swell handled by the mesh.
spectrum = (.12 + direction**4) * np.exp(-(6/k)**2-(k/103)**2) / k**4
coeff = np.fft.fft2(rng.normal(size=(N,N))) * np.sqrt(spectrum)
def gradient(cutoff):
    filtered = coeff * np.exp(-(k/cutoff)**2)
    slopes = np.stack([np.fft.ifft2(filtered * 1j * f).real for f in (kx,ky)])
    return slopes/slopes.std()

# Forward splat a regular lattice of refracted rays onto a flat receiver.
# Two pixels of blur approximate the sun's finite angular size.
gx, gy = gradient(18.)
u, v = x + 6.7*gx, y + 6.7*gy
iu, iv = np.floor(u).astype(int), np.floor(v).astype(int)
light = np.zeros((N,N))
for a in (0,1):
    for b in (0,1):
        weight = (1-abs(u-iu-a))*(1-abs(v-iv-b))
        np.add.at(light, ((iv+b)%N,(iu+a)%N), weight)
light = np.fft.ifft2(np.fft.fft2(light)*np.exp(-.5*(k*2*np.pi*1.25/N)**2)).real
sx, sy = gradient(144.)
packed = np.stack([.5+.15*sx, .5+.15*sy, light*.24],axis=-1)
Image.fromarray(np.uint8(np.clip(packed*255,0,255))).save('swell.png')
