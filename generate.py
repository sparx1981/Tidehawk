"""Generate seamless weathering maps and original rotor/impact effects."""
import numpy as np
from PIL import Image, ImageDraw
import wave

rng = np.random.default_rng(14)
N = 512
def noise(n):
    grid = rng.normal(size=(n,n))
    grid = np.pad(grid,2,mode='wrap')
    step = N//n
    return np.asarray(Image.fromarray(grid.astype('f')).resize(((n+4)*step,)*2,Image.Resampling.BICUBIC))[2*step:2*step+N,2*step:2*step+N]
h=sum(noise(2**i)*.81**i for i in range(2,10))
scratches=Image.new('L',(N,N))
draw=ImageDraw.Draw(scratches)
for _ in range(450):
    x,y=rng.integers(36,476,2)
    draw.line((x,y,x+rng.integers(-32,33),y+rng.integers(-9,10)),int(rng.integers(60,255)))
cuts=np.asarray(scratches)/255.
h-=cuts
def save(name,*channels):
    Image.fromarray(np.uint8(np.clip(np.stack(channels,-1)*255,0,255))).save(name+'.png')
dx,dy=[np.roll(h,1,i)-np.roll(h,-1,i) for i in (1,0)]
length=np.sqrt(dx*dx+dy*dy+1)
save('relief',.5+.5*dx/length,.5-.5*dy/length,.5+.5/length)
save('wear',.88+h*.15,.68+h*.22,cuts+np.maximum(0,-h-1.35),.5+.17*h)
for name,duration in [('rotor',2),('gun',.14),('blast',1)]:
    t=np.arange(round(22050*duration))/22050
    hiss=rng.normal(size=len(t))
    rumble=np.convolve(hiss,np.ones(18)/5,'same')
    if name=='rotor':
        signal=(.4*np.sin(t*314.159)+.24*rumble+.08*hiss)*(.2+.8*np.cos(t*25*np.pi)**8)
    else:
        signal=(rumble+.28*hiss+np.sin(500*t-150*t*t))*np.exp(-6*t/duration)
    with wave.open(name+'.wav','wb') as f:
        f.setparams((1,2,22050,len(t),'NONE',''))
        f.writeframes(np.int16(signal*29000/np.max(abs(signal))).tobytes())
