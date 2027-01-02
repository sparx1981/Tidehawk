"""Writes every nature sound in sounds/ from scratch. Run from the project root."""
import wave
import numpy as np

RATE = 22050
OUT = "sounds/"


def t(span):
    return np.arange(int(span * RATE)) / RATE


def save(name, x, peak=.8):
    x = np.asarray(x, float)
    x = x - x.mean()
    x *= peak / max(1e-9, np.abs(x).max())
    with wave.open(OUT + name + ".wav", "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())


def env(n, attack, release, hold=1.):
    """Rises over attack seconds and falls over release seconds."""
    x = np.ones(n)
    a, r = max(1, int(attack * RATE)), max(1, int(release * RATE))
    x[:a] = np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    x[-r:] *= np.cos(np.linspace(0, np.pi / 2, r)) ** 2
    return x * hold


def voice(freq, parts, rough=0., rng=None):
    """A tone that follows freq. parts are the strengths of its harmonics."""
    if rough:
        wobble = np.convolve(rng.standard_normal(len(freq)), np.ones(40) / 40, "same")
        freq = freq * (1 + rough * wobble)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    x = np.zeros(len(freq))
    for k, p in enumerate(parts, 1):
        x += p * np.sin(phase * k) * (freq * k < RATE * .45)
    return x


def band(x, low, high):
    """Keeps one range of pitches, with soft edges. Wraps round, so loops stay seamless."""
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    gate = 1 / (1 + (low / np.maximum(f, 1e-3)) ** 6) / (1 + (f / high) ** 6)
    return np.fft.irfft(np.fft.rfft(x) * gate, len(x))


def formants(x, peaks):
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    gate = sum(g * np.exp(-((f - c) / w) ** 2) for c, w, g in peaks) + .04
    return np.fft.irfft(np.fft.rfft(x) * gate, len(x))


def lay(track, x, at, gain=1.):
    """Adds x at a time in seconds. What runs past the end comes back in at the start."""
    i = (int(at * RATE) + np.arange(len(x))) % len(track)
    np.add.at(track, i, x * gain)


def far(x, distance, rng):
    """Softens a sound and adds a little echo, as if it came from across a valley."""
    n = int(.5 * RATE)
    tail = rng.standard_normal(n) * np.exp(-np.linspace(0, 7, n))
    tail[0] = 0
    wet = np.convolve(x, tail / np.sqrt((tail ** 2).sum()))
    dry = np.zeros(len(wet))
    dry[:len(x)] = x
    return band(dry + wet * .35 * distance, 300, 9000 - 5500 * distance)


# ---- Birds ----

def gull(rng, n=3, high=1.):
    out = np.zeros(int((.25 + n * .42) * RATE))
    for k in range(n):
        s = t(rng.uniform(.28, .38) * (1.35 if k == 0 else 1.))
        u = s / s[-1]
        f = high * (780 + 760 * np.sin(np.pi * np.clip(u * 1.1 + .08, 0, 1)) ** .8 - 240 * u)
        x = voice(f, [1, .8, .55, .35, .2, .1], .30, rng) * env(len(s), .03, .12)
        lay(out, x, k * .42, 1. - .16 * k)
    return band(out, 600, 7000)


def parrot(rng):
    out = np.zeros(int(1.15 * RATE))
    for k in range(rng.integers(2, 4)):
        s = t(rng.uniform(.16, .30))
        u = s / s[-1]
        f = rng.uniform(980, 1250) * (1 + .22 * np.sin(np.pi * u)) * (1 + .05 * np.sin(2 * np.pi * 62 * s))
        x = voice(f, [.6, 1, .9, .7, .5, .35, .2], .35, rng) * (1 + .5 * np.sin(2 * np.pi * 74 * s))
        lay(out, (x + .35 * band(rng.standard_normal(len(s)), 1800, 5200)) * env(len(s), .01, .07), k * .36)
    return band(out, 800, 8000)


def croak(rng):
    s = t(.42)
    f = 210 * (1 - .22 * s / s[-1])
    x = voice(f, [1, .9, .8, .7, .6, .5, .4, .3, .25, .2], 1.4, rng) * (1 + .7 * np.sin(2 * np.pi * 33 * s))
    return formants(x, [(900, 350, 1.), (1700, 400, .6), (2600, 500, .3)]) * env(len(s), .03, .16)


def kite(rng):
    s = t(1.5)
    u = s / s[-1]
    f = 3050 - 950 * u + 420 * np.exp(-u * 26) * -1 + 60 * np.sin(2 * np.pi * (9 + 7 * u) * s) * u
    return voice(f, [1, .16, .05], .12, rng) * env(len(s), .05, .7)


def songster(rng, kind):
    """One phrase. Each kind has its own pattern."""
    out = np.zeros(int(1.9 * RATE))
    if kind == 0:       # Clear whistles that step down.
        for k, f0 in enumerate([4300, 3800, 3300, 3350, 2900]):
            s = t(.16)
            u = s / s[-1]
            lay(out, voice(f0 * (1 + .03 * np.sin(np.pi * u)), [1, .08]) * env(len(s), .02, .07), .02 + k * .21, .9 - .1 * k)
    elif kind == 1:     # A rising trill.
        for k in range(15):
            s = t(.05)
            u = s / s[-1]
            lay(out, voice(3300 + 70 * k + 1100 * u, [1, .12]) * env(len(s), .008, .02), k * .072, .35 + .045 * k)
    elif kind == 2:     # Quick chatter with jumps.
        at = 0.
        for k in range(9):
            s = t(rng.uniform(.05, .11))
            u = s / s[-1]
            f = rng.uniform(3000, 5600) * (1 + rng.uniform(-.24, .24) * u)
            lay(out, voice(f, [1, .1]) * env(len(s), .01, .03), at, rng.uniform(.5, 1))
            at += len(s) / RATE + rng.uniform(.03, .10)
    elif kind == 3:     # A low cooing dove.
        for k, span in enumerate([.22, .48, .26, .26]):
            s = t(span)
            u = s / s[-1]
            lay(out, voice(510 + 55 * np.sin(np.pi * u), [1, .18, .04]) * env(len(s), .05, .1), [0, .30, .92, 1.26][k], [.7, 1, .7, .6][k])
    else:               # Two notes, over and over.
        for k in range(4):
            s = t(.13)
            lay(out, voice(np.full(len(s), 5000. if k % 2 == 0 else 3900.), [1, .1]) * env(len(s), .015, .05), k * .19)
    return out


# ---- Animals ----

def goat(rng):
    s = t(.85)
    u = s / s[-1]
    f = (430 - 90 * u + 40 * np.sin(np.pi * u)) * (1 + .055 * np.sin(2 * np.pi * 8.5 * s))
    x = voice(f, [1, .9, .8, .65, .5, .4, .3, .25, .2, .15], .5, rng) * (1 + .55 * np.sin(2 * np.pi * 8.5 * s))
    return formants(x, [(780, 260, 1.), (1750, 350, .8), (2800, 500, .35)]) * env(len(s), .04, .28)


def cow(rng):
    s = t(1.9)
    u = s / s[-1]
    f = 102 + 62 * np.sin(np.pi * np.clip(u * 1.15, 0, 1)) ** 1.4 - 14 * u
    x = voice(f, [1, .95, .85, .75, .62, .5, .42, .34, .26, .2, .16, .12, .1, .08], .7, rng)
    open_mouth = np.sin(np.pi * np.clip(u * 1.05, 0, 1)) ** .7
    low = formants(x, [(260, 130, 1.), (700, 180, .25)])
    full = formants(x, [(480, 180, 1.), (900, 220, .7), (2100, 400, .12)])
    return (low * (1 - open_mouth) + full * open_mouth) * env(len(s), .16, .5)


def deer(rng):
    s = t(.24)
    u = s / s[-1]
    x = voice(1150 - 520 * u, [1, .8, .6, .4, .3, .2], .8, rng) + .5 * rng.standard_normal(len(s))
    return band(x, 500, 4200) * env(len(s), .008, .16)


def monkey(rng):
    out = np.zeros(int(1.5 * RATE))
    at = 0.
    for k in range(8):
        s = t(rng.uniform(.06, .13))
        u = s / s[-1]
        f = rng.uniform(620, 820) * (1 + k * .05) * (1 + .5 * np.sin(np.pi * u))
        lay(out, voice(f, [1, .7, .5, .3, .2], .5, rng) * env(len(s), .01, .04), at, .6 + .05 * k)
        at += len(s) / RATE + rng.uniform(.03, .09)
    return band(out, 450, 5200)


def dolphin(rng):
    """A breath at the surface, then a whistle."""
    out = np.zeros(int(1.25 * RATE))
    s = t(.42)
    lay(out, band(rng.standard_normal(len(s)), 500, 5200) * env(len(s), .01, .36), 0., .6)
    s = t(.5)
    u = s / s[-1]
    lay(out, voice(5200 + 2600 * np.sin(2.6 * np.pi * u) * (1 - .3 * u), [1, .1]) * env(len(s), .05, .12), .55, .30)
    return out


def horn(rng):
    s = t(.42)
    x = voice(np.full(len(s), 392.), [1, .8, .7, .5, .4, .3, .2]) + voice(np.full(len(s), 494.), [1, .8, .7, .5, .4, .3, .2])
    return band(x, 250, 4800) * env(len(s), .012, .05)


def hello(rng):
    """Somebody whistles to you."""
    out = np.zeros(int(.8 * RATE))
    for at, a, b, span in [(0., 1500, 2350, .22), (.30, 2300, 1550, .36)]:
        s = t(span)
        u = s / s[-1]
        lay(out, (voice(a + (b - a) * u ** 1.4, [1, .05]) + .05 * rng.standard_normal(len(s))) * env(len(s), .04, .1), at)
    return band(out, 700, 6000)


# ---- Beds that loop ----

def surf(rng, span=12.):
    n = int(span * RATE)
    s = np.arange(n) / RATE
    out = np.zeros(n)
    low, mid, high = (band(rng.standard_normal(n), a, b) for a, b in [(60, 420), (350, 1900), (1500, 7000)])
    for at, size in [(.6, 1.), (4.7, .72), (8.5, .9)]:
        u = np.mod(s - at, span)
        swell = np.where(u < 1.5, np.sin(np.clip(u / 1.5, 0, 1) * np.pi / 2) ** 2, np.exp(-(u - 1.5) * .85))
        hiss = np.where(u < 1.7, np.clip((u - .9) / .8, 0, 1) ** 2, np.exp(-(u - 1.7) * .62))
        out += size * (low * 1.1 * swell + mid * .75 * swell ** 1.5 + high * .55 * hiss)
    return out + .16 * mid + .2 * low


def crickets(rng, span=6.):
    n = int(span * RATE)
    s = np.arange(n) / RATE
    out = np.zeros(n)
    for f, rate, gain in [(4300, 2., 1.), (4680, 2.5, .6), (3950, 1.5, .5), (5200, 3., .35)]:
        f = round(f * span) / span
        beat = np.mod(s * rate + rng.random(), 1.)
        gate = np.clip(np.sin(2 * np.pi * beat * 9), 0, 1) ** .7 * (beat < .38)
        out += gain * np.sin(2 * np.pi * f * s) * gate
    steady = round(6100 * span) / span
    out += .10 * np.sin(2 * np.pi * steady * s) * (.6 + .4 * np.sin(2 * np.pi * round(38 * span) / span * s))
    return out


def frogs(rng, span=9.):
    out = np.zeros(int(span * RATE))
    for who in range(6):
        f0 = [310, 420, 540, 1900, 2300, 270][who]
        for k in range(rng.integers(5, 10)):
            s = t(.11 if f0 > 1000 else .24)
            u = s / s[-1]
            x = voice(f0 * (1 + .12 * u), [1, .7, .4, .2], .2, rng) * (1 + .9 * np.sin(2 * np.pi * (48 if f0 < 1000 else 20) * s))
            lay(out, far(x * env(len(s), .02, .06), .4, rng), rng.random() * span, rng.uniform(.25, .9) * (.35 if f0 > 1000 else 1.))
    return out


def chorus(rng, span=16.):
    """Songbirds near and far."""
    out = np.zeros(int(span * RATE))
    for k in range(20):
        distance = rng.uniform(.3, 1.)
        lay(out, far(songster(rng, k % 5), distance, rng), rng.random() * span, (1.15 - distance) * (.6 if k % 5 == 3 else 1.))
    return out


def breeze(rng, span=10.):
    """Wind in the leaves."""
    n = int(span * RATE)
    s = np.arange(n) / RATE
    gust = .6 + .25 * np.sin(2 * np.pi * s / span) + .15 * np.sin(2 * np.pi * 3 * s / span + 1.)
    return (band(rng.standard_normal(n), 500, 3600) * .6 + band(rng.standard_normal(n), 1800, 6500) * .35 * gust + band(rng.standard_normal(n), 90, 400) * .5) * gust


def jaguar(rng):
    """A rasping cough of a call: four low sawing growls."""
    out = np.zeros(int(2.6 * RATE))
    at = .05
    for k in range(4):
        s = t(rng.uniform(.40, .48))
        u = s / s[-1]
        f = 74 + 26 * np.sin(np.pi * u) - 8 * k
        x = voice(f, [1, .9, .9, .8, .75, .7, .6, .5, .45, .4, .35, .3, .25, .2, .18, .15], 2.2, rng) + .9 * rng.standard_normal(len(s))
        x = formants(x, [(340, 160, 1.), (820, 240, .7), (1700, 500, .22)])
        lay(out, x / np.abs(x).max() * env(len(s), .05, .20), at, [.8, 1., .85, .6][k])
        at += len(s) / RATE + .13
    return out


def crocodile(rng):
    """A low bellow that ends in a hiss."""
    s = t(2.2)
    u = s / s[-1]
    f = 44 + 16 * np.sin(np.pi * np.clip(u * 1.4, 0, 1))
    x = voice(f, [1, 1, .95, .9, .8, .7, .55, .45, .35, .3, .22, .16], 1.8, rng)
    low = formants(x, [(150, 90, 1.), (360, 160, .6), (780, 260, .2)])
    flutter = .7 + .3 * np.sin(2 * np.pi * 17 * s)
    hiss = band(rng.standard_normal(len(s)), 1300, 5600)
    return low / np.abs(low).max() * flutter * np.clip(1.5 - 1.9 * u, 0, 1) * np.clip(u * 9, 0, 1) + .11 * hiss / hiss.std() * np.sin(np.pi * np.clip((u - .35) / .65, 0, 1)) ** 1.5 * env(len(s), .01, .2)


def falls(rng, span=9.):
    """Water that drops a long way: a deep roar with a hiss over it, never quite even."""
    n = int(span * RATE)
    s = np.arange(n) / RATE
    roll = 1 + .16 * np.sin(2 * np.pi * 2 * s / span) + .10 * np.sin(2 * np.pi * 5 * s / span + 2.) + .07 * np.sin(2 * np.pi * 11 * s / span + 1.)
    deep, mid, high = (band(rng.standard_normal(n), a, b) for a, b in [(45, 260), (240, 1500), (1400, 7500)])
    return deep / deep.std() * 1. * roll + mid / mid.std() * .62 + high / high.std() * .34 * (2 - roll)


def bell(rng, span=6.5):
    """A large church bell, struck once."""
    s = t(span)
    out = np.zeros(len(s))
    for ratio, gain, fade in [(.5, .55, .42), (1., 1., .62), (1.19, .62, .95), (1.5, .34, 1.1), (2., .72, 1.2), (2.51, .30, 1.9), (2.67, .26, 2.1), (3.01, .24, 2.6), (4.02, .18, 3.6), (5.4, .10, 5.)]:
        for off in (-.0011, .0013):
            out += gain * .5 * np.sin(2 * np.pi * 196. * ratio * (1 + off) * s + rng.random() * 6.) * np.exp(-s * fade)
    knock = band(rng.standard_normal(len(s)), 900, 5200) * np.exp(-s * 42.)
    return (out + .6 * knock) * env(len(s), .002, 1.2)


def glass(rng, span=.85, pieces=26):
    """A pane breaks: a crack, then many small bright pieces that fall."""
    s = t(span)
    out = band(rng.standard_normal(len(s)), 1800, 9500) * np.exp(-s * 46.) * 1.6
    for k in range(pieces):
        start = 0. if k < 5 else rng.random() ** 1.7 * span * .72
        i = int(start * RATE)
        u = s[:len(s) - i]
        note = rng.uniform(2300, 8200)
        ring = sum(a * np.sin(2 * np.pi * note * m * u + rng.random() * 6) for m, a in [(1., 1.), (1.53, .5), (2.31, .25)] if note * m < RATE * .48)
        out[i:] += ring * np.exp(-u * rng.uniform(28, 80)) * rng.uniform(.10, .42) * (1 - start / span * .6)
    return out * env(len(s), .0008, .2)


def crunch(rng, span=.7):
    """Sheet metal that folds: a thud, a groan and loose parts that rattle."""
    s = t(span)
    thud = np.sin(2 * np.pi * (74 - 34 * s) * s) * np.exp(-s * 16.) * 1.1
    grit = band(rng.standard_normal(len(s)), 240, 3600) * np.exp(-s * 13.) * (.55 + .45 * np.sign(np.sin(2 * np.pi * 41 * s + 3 * np.sin(2 * np.pi * 7 * s))))
    out = thud + 1.3 * grit
    for note, gain, fade in [(311, .32, 11), (523, .26, 13), (797, .20, 15), (1290, .15, 19), (2210, .10, 24)]:
        out += gain * np.sin(2 * np.pi * note * s * (1 - .05 * s) + rng.random() * 6) * np.exp(-s * fade)
    for start in (.13, .21, .33, .42):
        i = int(start * RATE)
        out[i:] += band(rng.standard_normal(len(s) - i), 900, 6000) * np.exp(-s[:len(s) - i] * 70.) * .5 * (1 - start)
    return out * env(len(s), .001, .2)


def skid(rng, span=1.15):
    """Tyres that lock on a dry road: two rubber notes that bend and tear."""
    s = t(span)
    wob = .012 * np.sin(2 * np.pi * 23 * s) + .02 * np.cumsum(rng.standard_normal(len(s))) / np.sqrt(RATE)
    fall = 1 - .16 * s / span
    one = np.sin(2 * np.pi * np.cumsum(905 * fall * (1 + wob)) / RATE)
    two = np.sin(2 * np.pi * np.cumsum(1210 * fall * (1 - wob)) / RATE + 1.1)
    tear = band(rng.standard_normal(len(s)), 700, 3800)
    out = .55 * np.tanh(1.8 * one) + .34 * np.tanh(1.6 * two) + .62 * tear * (.7 + .3 * np.sin(2 * np.pi * 61 * s))
    return out * np.minimum(1., s * 16.) * np.exp(-np.maximum(0., s - .55) * 4.6) * env(len(s), .01, .3)


def rattle(rng, span=1.8):
    """Tyres on setts and stones, heard from the cab: a quick run of soft knocks over a low rumble. It loops."""
    n = int(RATE * span)
    out = np.zeros(n)
    beats = int(span * 21)
    for i in range(beats):
        at = int((i + rng.uniform(-.28, .28)) / beats * n)
        long = int(RATE * .07)
        s = np.arange(long) / RATE
        knock = np.sin(2 * np.pi * rng.uniform(74, 128) * s) * np.exp(-s * 62.) + .5 * np.sin(2 * np.pi * rng.uniform(210, 420) * s) * np.exp(-s * 120.)
        out[(np.arange(long) + at) % n] += knock * rng.uniform(.5, 1.)
    low = rng.standard_normal(n * 2)
    low = band(low, 45, 420)
    fade = np.linspace(0., 1., n)
    return out + .42 * (low[:n] * np.sqrt(fade) + low[n:] * np.sqrt(1. - fade)) / low.std() * .6


def flare(rng, span=2.6):
    """A signal pistol: a hollow pop, then a hiss that climbs away."""
    s = t(span)
    pop = (np.sin(2 * np.pi * (150 - 60 * s) * s) * np.exp(-s * 24.) + .8 * band(rng.standard_normal(len(s)), 300, 3000) * np.exp(-s * 34.)) * 1.7
    hiss = band(rng.standard_normal(len(s)), 1500, 7000) * np.exp(-s * 1.5) * (1 - np.exp(-s * 18.)) * .62
    climb = np.sin(2 * np.pi * np.cumsum(1100 + 620 * s / span + 24 * np.sin(2 * np.pi * 13 * s)) / RATE) * np.exp(-s * 1.9) * (1 - np.exp(-s * 12.)) * .16
    return (pop + hiss + climb) * env(len(s), .001, .7)


if __name__ == "__main__":
    for name, make, seed, peak in [
        ("gull_a", gull, 1, .8), ("gull_b", lambda r: gull(r, 2, 1.12), 2, .8), ("parrot_a", parrot, 3, .75), ("parrot_b", parrot, 8, .75),
        ("egret", croak, 5, .7), ("kite", kite, 6, .6), ("goat", goat, 7, .75), ("cow", cow, 9, .85),
        ("deer", deer, 10, .7), ("monkey", monkey, 11, .7), ("dolphin", dolphin, 12, .6), ("horn", horn, 13, .6), ("hello", hello, 14, .5),
        ("song_a", lambda r: songster(r, 0), 15, .6), ("song_b", lambda r: songster(r, 1), 16, .6), ("song_c", lambda r: songster(r, 2), 17, .6), ("song_d", lambda r: songster(r, 3), 18, .6),
        ("surf", surf, 19, .7), ("crickets", crickets, 20, .5), ("frogs", frogs, 22, .6), ("chorus", chorus, 23, .6), ("breeze", breeze, 24, .5), ("falls", falls, 25, .6), ("bell", bell, 26, .8), ("jaguar", jaguar, 27, .7), ("crocodile", crocodile, 28, .7),
        ("glass_a", glass, 29, .7), ("glass_b", lambda r: glass(r, .7, 18), 30, .7), ("crunch", crunch, 31, .8), ("flare", flare, 32, .75), ("skid", skid, 33, .6), ("rattle", rattle, 34, .7)]:
        save(name, make(np.random.default_rng(seed)), peak)
