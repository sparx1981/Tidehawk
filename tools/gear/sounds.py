# The sounds of the pilot's guns, made from nothing: a crack, a body and a tail for each shot, and
# struck metal for the working parts.
# python tools/gear/sounds.py sounds/guns
import sys, wave
import numpy as np
RATE = 32000
R = np.random.default_rng(84)


def t(span): return np.arange(int(span * RATE)) / RATE


def hiss(span): return R.standard_normal(int(span * RATE))


def band(x, low, high, soft=1.6):
    """Keep what lies between two pitches, with gentle sides."""
    f = np.fft.rfftfreq(len(x), 1 / RATE) + 1e-6
    return np.fft.irfft(np.fft.rfft(x) / (1 + (low / f) ** (2 * soft)) ** .5 / (1 + (f / high) ** (2 * soft)) ** .5, len(x))


def fade(span, half, rise=.0004):
    s = t(span)
    return np.minimum(1, s / rise) * np.exp(-s * np.log(2) / half)


def lay(total, *parts):
    out = np.zeros(int(total * RATE))
    for at, x in parts:
        i = int(at * RATE)
        n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n]
    return out


def boom(start, end, half, span):
    """A thump that falls in pitch."""
    s = t(span)
    pitch = end + (start - end) * np.exp(-s * 38)
    return np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * fade(span, half, .0008)


def roll(span, low, high, half, ripples):
    """The shot coming back from hills and walls."""
    out = band(hiss(span), low, high) * fade(span, half, .012)
    for at, loud in ripples:
        n = int(at * RATE)
        out[n:] += band(hiss(span), low * .8, high * .7)[:len(out) - n] * fade(span, half * .7, .02)[:len(out) - n] * loud
    return out


def ring(pitches, half, span):
    """Struck metal: a few pitches that do not agree."""
    s = t(span)
    return sum(a * np.sin(2 * np.pi * p * s + R.random() * 6.3) * np.exp(-s * np.log(2) / (half * h)) for p, a, h in pitches) * np.minimum(1, s / .0003)


def tick(pitch, half=.006, grit=.6, body=.5):
    """One part meeting another."""
    span = .09
    return ring([(pitch, body, 1), (pitch * 1.63, body * .6, .7), (pitch * 2.41, body * .4, .5), (pitch * .47, body * .7, 1.1)], half, span) + band(hiss(span), pitch * .5, pitch * 3) * fade(span, half * .55) * grit * 2.2


def scrape(span, low, high):
    s = np.linspace(0, 1, int(span * RATE))
    return band(hiss(span), low, high) * np.sin(np.pi * s) ** .7 * (.75 + .25 * np.sign(np.sin(s * 190)))


def save(name, x, peak):
    x = x - x.mean()
    n = int(.006 * RATE)
    x[-n:] *= np.linspace(1, 0, n)
    x = np.tanh(x / np.abs(x).max() * 1.5) / np.tanh(1.5) * peak
    with wave.open(f"{sys.argv[1]}/{name}.wav", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())


# ---- shots ----
save("rifle", lay(.62,
                  (0, band(hiss(.05), 1400, 11000) * fade(.05, .0045) * 1.5),
                  (.0006, band(hiss(.16), 260, 3400) * fade(.16, .017) * 1.25),
                  (0, boom(210, 74, .024, .2) * .95),
                  (.016, roll(.58, 180, 1900, .085, [(.07, .5), (.13, .35)]) * .30),
                  (.030, tick(2300, .010) * .10), (.058, tick(1700, .008) * .09)), .86)
save("pistol", lay(.34,
                   (0, band(hiss(.10), 380, 3000) * fade(.10, .011) * .9),
                   (0, boom(150, 92, .016, .12) * .8),
                   (.004, band(hiss(.30), 500, 5200) * fade(.30, .034, .006) * .28),
                   (.018, tick(2600, .009) * .34), (.052, tick(1900, .011) * .42)), .72)
save("shotgun", lay(1.05,
                    (0, band(hiss(.06), 900, 8500) * fade(.06, .007) * 1.3),
                    (.0005, band(hiss(.30), 120, 2000) * fade(.30, .034) * 1.5),
                    (0, boom(165, 44, .052, .4) * 1.5),
                    (.020, roll(1.0, 110, 1300, .15, [(.09, .55), (.19, .40)]) * .46)), .94)
save("longshot", lay(1.7,
                     (0, band(hiss(.05), 1800, 13000) * fade(.05, .0035) * 1.9),
                     (.0005, band(hiss(.22), 190, 2900) * fade(.22, .024) * 1.35),
                     (0, boom(190, 52, .042, .35) * 1.3),
                     (.030, roll(1.65, 130, 1500, .27, [(.16, .55), (.34, .42), (.58, .28)]) * .44)), .95)
# ---- working parts ----
save("mag_out", lay(.24, (0, tick(1500, .007) * .8), (.03, scrape(.13, 900, 4200) * .30), (.05, tick(820, .012, .5) * .35)), .55)
save("mag_in", lay(.26, (0, scrape(.07, 1100, 4800) * .26), (.066, tick(900, .014, .8) * .9), (.082, tick(2100, .009) * .6)), .68)
save("action", lay(.24, (0, scrape(.05, 1500, 6000) * .25), (.044, tick(1250, .016, .9) * 1.), (.052, tick(3100, .012, .4) * .5)), .70)
save("bolt_open", lay(.30, (0, tick(1900, .008) * .6), (.07, scrape(.13, 1300, 5200) * .36), (.185, tick(1100, .012, .7) * .8)), .60)
save("bolt_close", lay(.28, (0, scrape(.10, 1300, 5600) * .36), (.10, tick(1350, .010, .7) * .7), (.165, tick(980, .016, .8) * .9)), .62)
save("pump", lay(.44, (0, scrape(.10, 700, 3800) * .42), (.095, tick(700, .018, 1.) * 1.), (.215, scrape(.09, 800, 4300) * .42), (.300, tick(840, .020, 1.) * 1.1), (.309, tick(2000, .012) * .5)), .78)
save("shell", lay(.22, (0, scrape(.07, 900, 3600) * .24), (.062, tick(1050, .010, .6) * .8), (.088, tick(1700, .008) * .4)), .55)
save("draw", lay(.34, (0, band(hiss(.3), 300, 2600) * np.sin(np.pi * np.linspace(0, 1, int(.3 * RATE))) ** 1.5 * .5), (.21, tick(1300, .010, .6) * .5)), .42)
save("dry", lay(.10, (0, tick(2400, .005, .5) * 1.)), .45)
