"""A small island band made of sums: nylon and electric guitar, bass, hand drums, kit and brass.

Everything is worked out with numpy and scipy. No recordings are used.
"""
import functools
import subprocess
import numpy as np
from scipy.signal import butter, lfilter, sosfilt, fftconvolve

SR = 44100
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(name):
    """A2, G#3, Bb4 -> number of the key."""
    step = NAMES[name[0]] + name.count("#") - name.count("b")
    return 12 * (int(name[-1]) + 1) + step


def hertz(key):
    return 440. * 2 ** ((key - 69) / 12)


def cut(x, low=None, high=None, order=2):
    if low and high:
        return sosfilt(butter(order, [low, high], "band", fs=SR, output="sos"), x)
    if low:
        return sosfilt(butter(order, low, "high", fs=SR, output="sos"), x)
    return sosfilt(butter(order, high, "low", fs=SR, output="sos"), x)


def bell(x, freq, gain, q):
    """One resonance: lifts a narrow band by gain dB."""
    a, w = 10 ** (gain / 40), 2 * np.pi * freq / SR
    alpha = np.sin(w) / (2 * q)
    b = np.array([1 + alpha * a, -2 * np.cos(w), 1 - alpha * a])
    d = np.array([1 + alpha / a, -2 * np.cos(w), 1 - alpha / a])
    return lfilter(b / d[0], d / d[0], x)


@functools.lru_cache(maxsize=None)
def string(key, hard=.7, ring=2.4, dull=.5, pick=.17, seconds=2.6):
    """A plucked string: a burst that runs round a loop and loses its top on every pass."""
    freq = hertz(key)
    size = int(seconds * SR)
    rng = np.random.default_rng(key * 7 + int(hard * 10))
    period = SR / freq
    burst = rng.uniform(-1, 1, int(period) + 1)
    burst = cut(burst, high=min(1400 + 7500 * hard, 15000), order=1)
    burst -= burst.mean()
    x = np.zeros(size)
    x[:len(burst)] = burst
    # Where the finger pulls the string takes out some of its overtones.
    gap = max(1, int(period * pick))
    x[gap:] -= .85 * x[:-gap].copy()
    blend = dull * .5
    whole = period - blend
    n = int(whole)
    part = whole - n
    loss = 10 ** (-3 * period / SR / ring)
    taps = np.convolve([1 - blend, blend], [1 - part, part]) * loss
    a = np.zeros(n + 3)
    a[0] = 1
    a[n:n + 3] -= taps
    y = lfilter([1.], a, x)
    y /= np.abs(y).max() + 1e-9
    return y


def fade(y, hold, release=.05):
    """Stops a note after hold seconds."""
    y = y[:int((hold + release * 5) * SR)].copy()
    n = int(hold * SR)
    if n < len(y):
        y[n:] *= np.exp(-np.arange(len(y) - n) / (release * SR))
    tail = min(300, len(y))
    y[-tail:] *= np.linspace(1, 0, tail)
    return y


def nylon(key, hold=1., hard=.6):
    hard = round(hard * 5) / 5
    y = fade(string(key, hard, 2.1 if key < 60 else 1.5, .62, .2), hold)
    tap = np.random.default_rng(key).standard_normal(900) * np.exp(-np.arange(900) / 160)
    y[:900] += cut(tap, 900, 4200) * .09 * hard  # The nail on the string.
    y = bell(bell(bell(y, 108, 2, 2.2), 205, 3, 2.5), 420, 3, 2.)
    y = bell(bell(y, 1000, 4, .7), 3200, 3, .8)  # The wood and the nail.
    return cut(y, 95) * (.35 + .65 * hard)


def electric(key, hold=1., hard=.8, drive=2.2):
    y = fade(string(key, 1., 3., .3, .09), hold, .03)
    y = np.tanh(y * drive) / np.tanh(drive)
    return cut(bell(y, 1900, 2, 1.), 110, 4200) * hard


def bass(key, hold=.4, hard=.8):
    y = fade(string(key, .6, 1.7, .75, .28), hold, .04)
    t = np.arange(len(y)) / SR
    body = np.sin(2 * np.pi * hertz(key) * t) * np.exp(-t * 2.6) * np.minimum(1, t * 220)
    body = fade(body, hold, .04)[:len(y)]
    # A little overdrive, so a phone speaker still shows the note.
    return np.tanh((y * .8 + body * .9) * 1.7) * .62 * hard


def brass(key, hold=.3, hard=.9):
    """Three trumpets and a trombone, slightly apart."""
    size = int((hold + .22) * SR)
    t = np.arange(size) / SR
    rise = np.clip(t / .028, 0, 1)
    shape = rise * np.where(t < hold, 1, np.exp(-(t - hold) / .045)) * (.78 + .22 * np.exp(-t * 7))
    y = np.zeros(size)
    for off, late in ((-.06, 0), (.045, .006), (.09, .011)):
        drop = .5 * np.exp(-np.maximum(t - late, 0) * 42)  # A lip slides up to the note.
        phase = 2 * np.pi * np.cumsum(hertz(key + off - drop) * (1 + .0035 * np.sin(2 * np.pi * 5.3 * t) * np.clip(t * 3 - .5, 0, 1))) / SR
        for h in range(1, 15):
            freq = hertz(key) * h
            if freq > 9000:
                break
            bright = np.clip(shape, 0, 1) ** (1 + h * .16)  # Louder means brighter.
            y += np.sin(phase * h) * bright * (h ** -.85) * np.exp(-(h - 3) ** 2 / 60)
    return np.tanh(cut(y, 160, 7000) * .22) * hard


def skin(freq, size, decay, bend=.25, snap=.5, high=3000, seed=1):
    """A drum skin: uneven overtones, a falling pitch and the slap of the hand."""
    n = int(size * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(seed)
    y = np.zeros(n)
    for ratio, gain, quick in ((1, 1, 1), (1.59, .42, 1.7), (2.14, .25, 2.3), (2.65, .16, 2.9), (3.6, .08, 3.6)):
        f = freq * ratio * (1 + bend * np.exp(-t * 55))
        y += np.sin(2 * np.pi * np.cumsum(f) / SR) * gain * np.exp(-t * quick / decay)
    hit = cut(rng.standard_normal(n), 300, high) * np.exp(-t / .008)
    return (y * np.minimum(1, t * 1500) + hit * snap) * .6


@functools.lru_cache(maxsize=None)
def drum(name, take=0):
    """Each drum has four takes, so no two hits in a row are the same."""
    rng = np.random.default_rng(sum(map(ord, name)) * 31 + take)
    off = 1 + rng.uniform(-.012, .012)
    n = lambda s: int(s * SR)
    noise = lambda s: rng.standard_normal(n(s))
    t = lambda s: np.arange(n(s)) / SR
    if name == "tumba": return skin(147 * off, .55, .2, .12, .3, 2400, take)
    if name == "conga": return skin(220 * off, .42, .14, .1, .35, 3200, take + 9)
    if name == "mute": return skin(226 * off, .14, .03, .05, .45, 2600, take + 20) * .7
    if name == "slap": return skin(330 * off, .2, .05, .3, 1.5, 7000, take + 30) * .8
    if name == "bongo": return skin(440 * off, .24, .07, .1, .5, 5500, take + 40)
    if name == "bongo_low": return skin(330 * off, .28, .09, .1, .45, 4500, take + 50)
    if name == "surdo": return np.tanh(skin(82.4 * off, .75, .26, .55, .5, 1500, take + 60) * 1.9) * .8
    if name == "tom": return np.tanh(skin(110 * off, .6, .2, .4, .6, 2600, take + 70) * 1.5) * .8
    if name == "box_low":  # The middle of a box drum.
        return np.tanh(skin(92 * off, .34, .085, .7, .7, 1800, take + 80) * 1.7) * .8
    if name == "box_high":  # Its corner, with the wires buzzing.
        y = skin(245 * off, .2, .04, .2, .8, 6000, take + 90) * .6
        return y + cut(noise(.2), 1800, 9500) * np.exp(-t(.2) / .035) * .42
    if name == "shake":
        s = t(.09)
        return cut(noise(.09), 4200, 13000) * np.sin(np.clip(s / .05, 0, 1) * np.pi) ** 1.4 * .36
    if name == "shake_hard":
        s = t(.1)
        return cut(noise(.1), 3600, 14000) * np.minimum(1, s / .006) * np.exp(-s / .026) * .55
    if name == "clap":  # Four hands, never together.
        y = np.zeros(n(.22))
        for i in range(4):
            at = n(.0045 * i + rng.uniform(0, .004))
            s = np.arange(len(y) - at) / SR
            y[at:] += cut(rng.standard_normal(len(s)), 900 + 130 * i, 4300) * np.exp(-s / .011) * .5
        return y * .75
    if name == "stick":
        s = t(.09)
        return (np.sin(2 * np.pi * 2480 * off * s) + .5 * np.sin(2 * np.pi * 3710 * s)) * np.exp(-s / .013) * .45
    if name == "kick":
        s = t(.32)
        return np.tanh(np.sin(2 * np.pi * np.cumsum(52 + 120 * np.exp(-s * 48)) / SR) * np.exp(-s / .11) * 1.8 + cut(noise(.32), 1500, 6000) * np.exp(-s / .004) * .3) * .9
    if name == "snare":
        y = skin(188 * off, .24, .06, .25, .5, 5000, take) * .8
        return y + cut(noise(.24), 1400, 11000) * np.exp(-t(.24) / .07) * .5
    if name == "hat":
        return cut(noise(.07), 7000, 16000) * np.exp(-t(.07) / .016) * .45
    if name == "ride":
        s = t(.5)
        ring = sum(np.sin(2 * np.pi * f * off * s) for f in (3120, 4187, 5233, 6710, 7919)) * .05
        return (cut(noise(.5), 5200, 15000) * .16 + ring) * np.exp(-s / .16)
    if name == "crash":
        s = t(1.9)
        return cut(noise(1.9), 2600, 15000) * np.exp(-s / .5) * np.minimum(1, s * 900) * .5
    raise KeyError(name)


def room(seconds=1.3, dark=4200, seed=5):
    """The echo of a place: noise that dies away and loses its top as it goes."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    out = []
    for side in range(2):
        rng = np.random.default_rng(seed + side)
        y = cut(rng.standard_normal(n), 180, dark) * np.exp(-t * 6.9 / seconds)
        y[:int(.012 * SR)] = 0
        for at in (.017, .027, .039, .053):
            y[int((at + side * .003) * SR)] += 2.4 * (1 - at * 8)
        out.append(y / np.sqrt(np.sum(y ** 2)))
    return np.array(out)


class Tape:
    """Two tracks of a fixed length. A looping tape carries the end of a note back to the start."""

    def __init__(self, samples, loop=True):
        self.data = np.zeros((2, samples))
        self.wet = np.zeros((2, samples))
        self.loop = loop

    def put(self, at, y, gain=1., pan=0., wet=.2):
        """at in samples, pan from -1 (left) to 1, wet is the share sent to the room."""
        n = self.data.shape[1]
        at = int(at)
        if self.loop:
            at %= n
        elif at < 0:
            y, at = y[-at:], 0
        angle = (pan + 1) * np.pi / 4
        pair = (np.cos(angle) * 1.414 * gain, np.sin(angle) * 1.414 * gain)
        while len(y):
            part = y[:n - at]
            for side in range(2):
                self.data[side, at:at + len(part)] += part * pair[side]
                self.wet[side, at:at + len(part)] += part * pair[side] * wet
            y, at = y[len(part):], 0
            if not self.loop:
                break

    def mix(self, place, gain=1.):
        n = self.data.shape[1]
        out = self.data.copy()
        for side in range(2):
            y = fftconvolve(self.wet[side], place[side])
            if self.loop:
                for start in range(0, len(y), n):
                    part = y[start:start + n]
                    out[side, :len(part)] += part * gain
            else:
                out[side] += y[:n] * gain
        return out


def press(x, drive=1.2, peak=.84, low=-7., top=1.5):
    """Less deep bass and more middle, so a phone speaker plays all of it. Then rounds off the peaks, as tape does."""
    x = np.array([cut(bell(bell(bell(side, 70, low, .5), 700, 3.5, .5), 2800, top, .6), 42) for side in x])
    x = x / (np.sqrt(np.mean(x ** 2)) + 1e-9) * .16 * drive
    x = np.tanh(x * 1.15) / 1.15
    return x / np.abs(x).max() * peak


def save(x, path, quality=3, rate=44100):
    data = (np.clip(x, -1, 1).T * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", "-ar", str(rate),
                    "-c:a", "libvorbis", "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact",
                    "-flags:a", "+bitexact", str(path)], input=data, check=True)
