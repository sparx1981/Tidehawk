"""Original procedural weapon reports, motor noise and spray. Requires NumPy."""
import wave
import numpy as np

rng = np.random.default_rng(404)
rate = 22050
for name, duration in [('cannon',.35), ('launch',.88), ('splash',1.24), ('impact',.49)]:
    t = np.arange(int(duration * rate)) / rate
    white = rng.normal(size=t.size)
    def low(n):
        return np.convolve(white, np.ones(n)/np.sqrt(n), 'same')
    bass = low(120)
    body = low(17)
    treble = white - .34*low(8)
    if name == 'cannon':
        signal = (treble*.94 + body*.7)*np.exp(-94*t)
        signal += (bass*.58 + np.sin(940*t*np.exp(-5*t)))*np.exp(-22*t)
        signal += .37*np.roll(signal, 980) + .15*np.roll(signal, 1720)
    elif name == 'launch':
        burn = (1 - np.exp(-16*t))*np.exp(-3.6*t)
        signal = (bass + .46*white)*np.exp(-32*t)
        signal += (body*1.6 + treble*.6 + .32*np.sin(t*(3200-1500*t)))*burn
    elif name == 'splash':
        signal = (bass + .48*body)*np.exp(-9*t)
        signal += (.78*body + .33*treble)*(1-np.exp(-12*t))*np.exp(-3.6*t)
        for _ in range(42):
            u = np.maximum(t-rng.uniform(.24,1.13),0)
            signal += .13*np.sin(u*rng.uniform(2800,13500)*(1+3*u))*np.exp(-115*u)
    else:
        signal = (body + .35*white)*np.exp(-54*t)
        for frequency in [311,1346,3903]:
            signal += .19*np.sin(t*frequency*2*np.pi)*np.exp(-18*t)
    signal *= np.minimum(1,(duration-t)*50)
    with wave.open(name+'.wav','wb') as audio:
        audio.setparams((1,2,rate,len(t),'NONE',''))
        audio.writeframes(np.int16(signal*28600/np.max(abs(signal))).tobytes())
