"""Writes the music of Tidehawk with the band in band.py.

 python3 tools/music/compose.py OUT_FOLDER [PIECE ...]

Needs ffmpeg, numpy and scipy. The four loops (bed, drums, guitar, fury) have the same
length to the sample, so the game can play them together and fade each one on its own.
"""
import sys
from pathlib import Path
import numpy as np
import band
from band import SR, Tape, bass, brass, drum, electric, midi, nylon, press, room, save

CHORDS = {
    "Am": "A2 E3 A3 C4 E4 A4", "G": "G2 D3 G3 B3 D4 G4", "F": "F2 C3 F3 A3 B3 E4", "E": "E2 B2 E3 G#3 B3 E4",
    "E7": "E2 B2 D3 G#3 D4 E4", "Dm": "A2 D3 A3 D4 F4 A4", "C": "C3 G3 C4 E4 G4", "Fmaj": "F2 C3 F3 A3 E4 G4",
    "A": "A2 E3 A3 C#4 E4 A4", "Em": "E2 B2 E3 G3 B3 E4", "D": "D3 A3 D4 F#4 A4", "Bm": "B2 F#3 B3 D4 F#4",
    "Am9": "A2 E3 B3 C4 E4 B4", "C9": "C3 G3 D4 E4 G4 D5", "G6": "G2 D3 G3 B3 E4 B4"}


def notes(text):
    return [midi(n) for n in text.split()]


class Score:
    """Places sounds on a grid of sixteenths with a little human drift."""

    def __init__(self, tempo, bars, loop=True, tail=0., seed=1, swing=0.):
        self.step = SR * 60 / tempo / 4
        size = round(self.step * 16 * bars + tail * SR)
        self.tape = Tape(size, loop)
        self.rng = np.random.default_rng(seed)
        self.swing = swing
        self.hits = {}

    def at(self, bar, step, drift=.0035):
        late = self.swing * self.step if int(step) % 2 == 1 else 0
        return (bar * 16 + step) * self.step + late + self.rng.normal(0, drift) * SR

    def hit(self, bar, step, name, gain=1., pan=0., wet=.16, drift=.0035):
        take = self.hits.get(name, 0)
        self.hits[name] = take + 1
        self.tape.put(self.at(bar, step, drift), drum(name, take % 4), gain * self.rng.uniform(.88, 1.06), pan, wet)

    def beat(self, bar, name, pattern, gain=1., pan=0., wet=.16):
        """One character per sixteenth: . is silent, 1 to 9 is how hard."""
        for i, mark in enumerate(pattern.replace(" ", "")):
            if mark != ".":
                self.hit(bar, i, name, gain * (int(mark) / 9) ** 1.2, pan, wet)

    def strum(self, bar, step, chord, up=False, hold=.3, gain=.5, pan=0., wet=.2, hard=.6, tone=nylon, spread=.011, skip=0):
        keys = notes(CHORDS[chord])[skip:]
        if up:
            keys = keys[::-1][:4]
        start = self.at(bar, step, .002)
        for i, key in enumerate(keys):
            level = gain * (1 - .07 * i if up else .8 + .05 * i) * self.rng.uniform(.9, 1.05)
            self.tape.put(start + i * spread * (.6 if up else 1) * SR, tone(key, hold, hard), level * .55, pan, wet)

    def slap(self, bar, step, gain=.5, pan=0.):
        """The hand lands flat on the strings."""
        for key in (45, 52, 57):
            self.tape.put(self.at(bar, step, .002), nylon(key, .018, .8), gain * .5, pan, .12)
        self.hit(bar, step, "box_high", gain * .35, pan, .12)

    def tune(self, bar, line, tone, gain=.6, pan=0., wet=.25, hard=.7, double=0):
        """line: 'note length' pairs in sixteenths, - for a rest."""
        step = 0.
        for word in line.split():
            name, size = word.split(":")
            size = float(size)
            if name != "-":
                for key in name.split("+"):
                    key = midi(key)
                    y = tone(key, size * self.step / SR * .94, hard)
                    at = self.at(bar, step, .0025)
                    self.tape.put(at, y, gain * self.rng.uniform(.9, 1.05), pan, wet)
                    if double:
                        self.tape.put(at + .009 * SR, tone(key + double, size * self.step / SR * .94, hard), gain * .5, -pan, wet)
            step += size

    def quiver(self, bar, step, key, size, gain=.5, pan=0., hard=.7, tone=electric, wet=.35):
        """The same note picked over and over, as surf guitars do."""
        for i in range(int(size * 2)):
            self.tape.put(self.at(bar, step + i * .5, .001), tone(key, self.step * .5 / SR, hard), gain * (1. if i % 2 == 0 else .74), pan, wet)


TEMPO, BARS = 126, 16
ROUTE = ["Am", "G", "F", "E", "Am", "G", "F", "E7", "Dm", "Am", "E7", "Am", "Dm", "F", "E", "E7"]
ROOT = {"Am": "A1", "G": "G1", "F": "F1", "E": "E1", "E7": "E1", "Dm": "D2", "C": "C2", "A": "A1", "Em": "E1", "D": "D2", "Bm": "B1", "Fmaj": "F1", "Am9": "A1", "C9": "C2", "G6": "G1"}


def hum(chord, seconds, seed=1, gain=.1, high=1300):
    """A soft held chord that breathes."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(seed)
    out = np.zeros(n)
    for key in chord:
        for off in (-.05, .04):
            f = band.hertz(key + off)
            phase = rng.uniform(0, 6.28)
            out += sum(np.sin(2 * np.pi * f * h * t + phase * h) / h ** 1.5 for h in range(1, 8)) * (1 + .2 * np.sin(2 * np.pi * rng.uniform(.1, .3) * t + phase))
    shape = np.sin(np.clip(t / seconds, 0, 1) * np.pi) ** .6
    return band.cut(out, 70, high) * shape * gain


def bed():
    """Somebody may be listening: a pulse, a held low chord and now and then a string."""
    s = Score(TEMPO, BARS, seed=11)
    bar = s.step * 16
    for i, chord in enumerate([["A2", "E3"], ["A2", "F3"], ["G2", "D3"], ["A2", "E3"]]):
        s.tape.put((i * 4 - .5) * bar, hum([midi(k) for k in chord], 5 * bar / SR, i + 3, .11, 900), 1., -.2 + .13 * i, .3)
    low = ["A1"] * 4 + ["F1"] * 4 + ["G1"] * 4 + ["A1", "A1", "E1", "E1"]
    for b in range(BARS):
        for i in range(8):
            key = midi(low[b]) + (12 if i in (3, 6) else 0)
            s.tape.put(s.at(b, i * 2), bass(key, .15, .8), (.62 if i == 0 else .4 if i % 2 == 0 else .28) * (.8 + .2 * np.sin(b * .8)), 0, .1)
        s.beat(b, "tumba", "7..4 .... .... ...." if b % 2 == 0 else "7..4 .... ..3. ..2.", .55, -.25, .3)
        s.beat(b, "shake", "1.2.3.2.1.2.3.2.", .55, .45, .2)
        if b % 4 == 3:
            s.beat(b, "bongo", ".... .... .3.2 4...", .5, .4, .5)
    for b, line in ((1, "-:4 E5:6 F5:6"), (3, "-:8 E5:2 D5:2 C5:4"), (6, "-:2 A4:3 C5:3 B4:8"), (9, "-:6 D5:4 E5:6"), (11, "-:4 G#4:4 A4:8"), (14, "-:0 F5:3 E5:3 D5:3 B4:7")):
        s.tune(b, line, nylon, .5, .3, .7, .4)
    return s.tape.mix(room(2.2, 3600), .9), .62


def drums():
    """A patrol has seen you: box drum, congas and shaker."""
    s = Score(TEMPO, BARS, seed=21, swing=.06)
    for b in range(BARS):
        last = b % 4 == 3
        s.beat(b, "box_low", "9..5 ..8. .7.. ...." if b % 2 == 0 else "9... ..8. 5.8. ..3.", .95, 0, .1)
        s.beat(b, "box_high", ".... 8..2 .... 8..3" if not last else ".... 8..2 ..4. 8356", .62, .08, .14)
        s.beat(b, "mute", "4.3. ..3. 4.3. ....", .7, -.45, .14)
        s.beat(b, "slap", ".... 7... .... ....", .62, -.45, .2)
        s.beat(b, "conga", ".... .... .... 7.8." if b % 2 == 0 else ".... ...5 .... 7.8.", .72, -.45, .2)
        s.beat(b, "tumba", ".... .... .... ...." if b % 2 == 0 else ".... ..6. 7... ....", .72, -.6, .2)
        s.beat(b, "shake", "6354 6354 6354 6354", .62, .5, .1)
        s.beat(b, "stick", "7..7 ..7. ..7. 7..." if b % 2 == 0 else "..7. 7... 7..7 ..7.", .2, .6, .3)
        if last:
            s.beat(b, "bongo", ".... .... .566 7.78", .62, .42, .22)
        if b % 8 == 7:
            s.beat(b, "tom", ".... .... 6.6. 7788", .6, -.2, .2)
    return s.tape.mix(room(.9, 5200), .8), .84


def guitar():
    """Strummed nylon guitar and bass."""
    s = Score(TEMPO, BARS, seed=31, swing=.06)
    for b, chord in enumerate(ROUTE):
        for step, up, gain in ((0, False, .95), (3, True, .6), (6, True, .78), (7, False, .42), (8, False, .72), (10, True, .55), (11, True, .48), (14, True, .74), (15, True, .36)):
            s.strum(b, step, chord, up, .17 if step in (3, 7, 11) else .24, gain * .62, .28, .18, .5 + gain * .4)
        for step in (4, 12):
            s.slap(b, step, .62, .28)
        if b % 4 == 3:  # Fingers thrown across the strings one by one.
            for i in range(5):
                s.strum(b, 12 + i * .66, chord, i % 2 == 1, .12, .32 + .07 * i, .28, .2, .9, spread=.006)
        root = midi(ROOT[chord])
        for step, key, size, gain in ((0, root, 2.6, 1.), (3, root, 2, .7), (6, root + 7, 3, .9), (10, root + 12, 1.6, .7), (12, root + 7, 1.8, .8), (14, root + (12 if b % 2 else 10), 1.6, .75)):
            s.tape.put(s.at(b, step, .002), bass(key, size * s.step / SR, .9), gain * .6, -.05, .05)
    return s.tape.mix(room(1.1, 4800), .8), .8


def fury():
    """The alarm is ringing: low drums, rolls, claps, brass and a fast guitar."""
    s = Score(TEMPO, BARS, seed=41)
    for b, chord in enumerate(ROUTE):
        last = b % 4 == 3
        s.beat(b, "surdo", "9..6 ..8. 9..6 ..8." if not last else "9..6 ..8. 9.7. 8.9.", .82, 0, .14)
        s.beat(b, "tom", ".... ..5. .... 6..5" if not last else ".... 6.6. 7.77 8899", .66, -.3, .18)
        s.beat(b, "bongo", "8365 8365 8365 8365" if b % 2 == 0 else "8365 8366 5368 8576", .44, .5, .16)
        s.beat(b, "bongo_low", ".... ..4. .... ..4.", .5, .4, .16)
        s.beat(b, "clap", "..7. 8..7 ..7. 8.7.", .74, -.5, .26)
        s.beat(b, "shake_hard", "..7. ..7. ..7. ..7.", .4, .6, .1)
        if b in (0, 8):
            s.hit(b, 0, "crash", .62, .2, .2)
        triad = {"Am": "A3+C4+E4+A4", "G": "G3+B3+D4+G4", "F": "F3+A3+C4+F4", "E": "E3+G#3+B3+E4", "E7": "E3+G#3+D4+E4", "Dm": "F3+A3+D4+F4"}[chord]
        if b < 4:
            s.tune(b, "%s:1.6 -:1.4 %s:1.6 -:11.4" % (triad, triad), brass, .3, -.1, .3, .95)
        elif b in (7, 15):
            s.tune(b, "%s:10 -:2 %s:1 -:1 %s:1 -:1" % (triad, triad, triad), brass, .3, -.1, .3, .95)
    # The horns sing the answer in the second half.
    for b, line in ((8, "D4+D5:3 F4+F5:3 E4+E5:2 D4+D5:4 A4:4"), (9, "C4+C5:3 E4+E5:3 D4+D5:2 C4+C5:4 A4:4"), (10, "B3+B4:3 D4+D5:3 C4+C5:2 B3+B4:4 G#4:4"), (11, "A3+A4:10 -:6"),
                    (12, "D4+D5:3 F4+F5:3 E4+E5:2 D4+D5:8"), (13, "F4+F5:3 A4+A5:3 G4+G5:2 F4+F5:8"), (14, "E4+E5:12 -:4")):
        s.tune(b, line, brass, .32, -.1, .32, .9)
    # And the fast guitar leads the first.
    for b, line in ((4, "A4:1 B4:1 C5:1 D5:1 E5:2 C5:1 D5:1 E5:1 F5:1 E5:1 D5:1 C5:1 B4:1 A4:2"), (5, "G4:1 A4:1 B4:1 C5:1 D5:2 B4:1 C5:1 D5:1 E5:1 D5:1 C5:1 B4:1 A4:1 G4:2"),
                    (6, "F5:1 E5:1 D5:1 C5:1 B4:1 A4:1 G#4:1 A4:1 B4:1 C5:1 D5:1 E5:1 F5:2 A5:2"), (7, "G#5:3 F5:1 E5:3 D5:1 C5:1 B4:1 A4:1 G#4:1 E4:4"),
                    (2, "-:8 C5:1 B4:1 A4:1 B4:1 C5:1 D5:1 E5:1 F5:1"), (3, "E5:6 -:2 G#5:1 F5:1 E5:1 D5:1 C5:1 B4:1 A4:1 G#4:1"),
                    (15, "E5:1 F5:1 G#5:1 F5:1 E5:1 D5:1 C5:1 B4:1 E5:1 D5:1 C5:1 B4:1 C5:1 B4:1 A4:1 G#4:1")):
        s.tune(b, line, nylon, .86, .42, .3, 1., 12 if b == 7 else 0)
    return s.tape.mix(room(1.4, 5200), .8), .84


def calm(chords, line, tempo, seed):
    """A short quiet moment between long silences."""
    s = Score(tempo, len(chords), False, 5., seed)
    size = s.step * 16
    for b, chord in enumerate(chords):
        keys = notes(CHORDS[chord])
        s.tape.put(b * size - size * .3, hum([k for k in keys[1:4]], 1.7 * size / SR, seed + b, .075, 1500), 1., 0, .3)
        for i, k in enumerate((0, 2, 3, 4, 2, 3, 5, 3)):
            s.tape.put(s.at(b, i * 2, .006), nylon(keys[min(k, len(keys) - 1)], 1.3, .4), (.62 if i == 0 else .42), -.25, .5)
        s.tape.put(s.at(b, 0), bass(midi(ROOT[chord]), 2., .6), .34, 0, .2)
        if b > 1:
            s.beat(b, "shake", "..1. ..2. ..1. ..2.", .5, .5, .3)
    for b, text in line:
        s.tune(b, text, nylon, .66, .3, .6, .6)
    out = s.tape.mix(room(2.4, 3800), 1.)
    n = out.shape[1]
    out *= np.clip(np.arange(n) / (1.5 * SR), 0, 1) * np.clip((n - np.arange(n)) / (4.5 * SR), 0, 1)
    return out, .6


def swell():
    return calm(["Am9", "Fmaj", "C9", "G6", "Am9", "Fmaj", "G6", "Am9"],
                [(2, "-:4 G4:4 E5:6 D5:2"), (3, "B4:12 -:4"), (4, "-:4 C5:4 B4:4 A4:4"), (5, "G4:10 A4:6"), (6, "B4:6 D5:6 B4:4"), (7, "A4:16")], 84, 7)


def dusk():
    return calm(["Dm", "Am9", "E7", "Am9", "Dm", "Am9", "E7", "Am9"],
                [(1, "-:6 E5:4 C5:6"), (2, "B4:8 G#4:8"), (3, "A4:14 -:2"), (5, "-:4 C5:4 E5:8"), (6, "D5:5 B4:5 G#4:6"), (7, "A4:16")], 72, 17)


def win():
    """A job done."""
    s = Score(132, 2, False, 2.2, 61)
    for i in range(8):
        s.hit(0, i * .5, "tom" if i < 4 else "bongo_low", .4 + .07 * i, -.3 + .08 * i, .2)
    for step, chord, size in ((4, "F", 3), (7, "G", 3), (10, "A", 2), (14, "A", 14)):
        triad = {"F": "F3+C4+F4+A4", "G": "G3+D4+G4+B4", "A": "A3+E4+A4+C#5"}[chord]
        for name in triad.split("+"):
            s.tape.put(s.at(0, step, .001), brass(midi(name), size * s.step / SR * .8, 1.), .34, -.1, .35)
        for i in range(3 if size > 5 else 1):
            s.strum(0, step + i * 2, chord, i % 2 == 1, 1.4 if i == 2 or size > 5 else .25, .62, .3, .25, .9)
        s.tape.put(s.at(0, step, .001), bass(midi(ROOT[chord]) + 12, size * s.step / SR * .9, 1.), .6, 0, .1)
        s.hit(0, step, "surdo", .9, 0, .2)
        s.hit(0, step, "clap", .7, -.4, .3)
    s.hit(0, 14, "crash", .7, .2, .2)
    s.tune(0, "-:14 E5:2 A5:10", brass, .3, .2, .4, .9)
    s.beat(1, "bongo", "..56 78.. .... ....", .5, .45, .25)
    out = s.tape.mix(room(1.6, 5200), .9)
    n = out.shape[1]
    return out * np.clip((n - np.arange(n)) / (1.1 * SR), 0, 1), .84


def rumba():
    """Rumba for the ammo shed."""
    plan = ["Am", "G", "F", "E"] + ["Am", "G", "F", "E"] * 2 + ["F", "G", "C", "Am", "F", "G", "E", "E7"] + ["Am", "G", "F", "E"] + ["Dm", "E7", "Am"]
    s = Score(106, len(plan), False, 2.5, 71, .1)
    for b, chord in enumerate(plan):
        end, intro = b == len(plan) - 1, b < 2
        if end:
            s.strum(b, 0, chord, False, 2.2, .8, .2, .3, .8, spread=.03)
            s.tape.put(s.at(b, 0), bass(midi(ROOT[chord]), 1.6, .9), .7)
            s.hit(b, 0, "box_low", .9)
            continue
        for step, up, gain in ((0, False, .9), (3, True, .55), (6, True, .75), (8, False, .6), (10, True, .6), (14, True, .7)):
            s.strum(b, step, chord, up, .2, gain * .6, .25, .2, .5 + gain * .3)
        s.slap(b, 4, .6, .25)
        s.slap(b, 12, .6, .25)
        s.beat(b, "clap", "..6. 7... ..6. 7.6.", .55, -.5, .3)
        if intro:
            continue
        root = midi(ROOT[chord])
        for step, key, size in ((0, root, 4), (6, root + 7, 3), (12, root + 12, 3)):
            s.tape.put(s.at(b, step, .002), bass(key, size * s.step / SR, .9), .72, -.05, .05)
        s.beat(b, "box_low", "9... ..7. .7.. ....", .85)
        s.beat(b, "mute", "4.3. 4.3. 4.3. ....", .6, -.4)
        s.beat(b, "conga", ".... .... .... 7.7.", .66, -.4)
        s.beat(b, "shake", "5354 5354 5354 5354", .55, .5)
        if b % 4 == 3:
            s.beat(b, "bongo", ".... .... .567 8.8.", .6, .4, .25)
    melody = ["E5:3 D5:1 C5:2 B4:2 A4:4 -:4", "B4:3 C5:1 D5:2 B4:2 G4:4 -:4", "A4:3 B4:1 C5:2 A4:2 F4:2 A4:2 C5:4", "B4:6 G#4:2 E4:4 -:4",
              "E5:3 F5:1 E5:2 C5:2 A5:6 -:2", "G5:3 F5:1 D5:2 B4:2 G5:6 -:2", "F5:2 E5:2 D5:2 C5:2 A4:2 C5:2 F5:4", "E5:1 F5:1 E5:1 D5:1 C5:1 B4:1 A4:1 G#4:1 E4:6 -:2"]
    horns = ["A4+C5:6 -:2 C5+F5:6 -:2", "B4+D5:6 -:2 D5+G5:6 -:2", "E5+G5:8 D5+F5:4 C5+E5:4", "C5+E5:12 -:4", "A4+C5:6 -:2 C5+F5:6 -:2", "B4+D5:6 -:2 G4+B4:6 -:2", "G#4+B4:14 -:2", "-:16"]
    for i, line in enumerate(melody):
        s.tune(4 + i, line, nylon, .82, -.15, .3, .9)
    for i, line in enumerate(horns):
        s.tune(12 + i, line, brass, .2, .1, .35, .75)
    for i, line in enumerate(melody[4:]):
        s.tune(20 + i, line, nylon, .82, -.15, .3, 1., -12)
    return s.tape.mix(room(1.1, 4800), .8), .84


def surf():
    """Surf the flak."""
    plan = ["Em"] * 4 + ["Em", "Em", "Am", "Em", "C", "G", "E7", "E7"] * 1 + ["Am", "Am", "Em", "Em", "C", "D", "Em", "Em"] + ["Em", "Em", "Am", "Em", "C", "G", "E7", "Em"] + ["Am", "Am", "Em", "Em", "C", "D", "Em", "Em"] + ["Em"]
    s = Score(164, len(plan), False, 2.5, 81)
    for b, chord in enumerate(plan):
        root = midi(ROOT[chord])
        if b == len(plan) - 1:
            s.strum(b, 0, chord, False, 2.3, .7, .2, .5, .9, electric, .02)
            s.hit(b, 0, "crash", .7)
            s.hit(b, 0, "kick", .9)
            s.tape.put(s.at(b, 0), bass(root, 1.8, 1.), .7)
            continue
        if b >= 2:
            s.beat(b, "kick", "9... ..8. 9... ....", .8, 0, .06)
            s.beat(b, "snare", ".... 9... .... 9..." if b % 4 != 3 else ".... 9... 5.67 8899", .62, .05, .2)
            s.beat(b, "ride", "7.4. 7.4. 7.4. 7.4.", .8, .4, .1)
        else:
            s.beat(b, "tom", "9.6. 9.6. 9.6. 9.9.", .8, -.2, .25)
        for i in range(8):
            s.tape.put(s.at(b, i * 2, .002), bass(root + (0, 0, 7, 0, 12, 0, 7, 5)[i], 1.7 * s.step / SR, .95), .66, -.05, .03)
        if b >= 4:
            for step in (4, 12):
                s.strum(b, step, chord, False, .09, .5, .45, .4, .7, electric, .004, 2)
        if b in (0, 4, 12, 20, 28):
            s.hit(b, 0, "crash", .5, .3)
    lead = [(4, "E4:4 G4:2 A4:2 B4:6 A4:2"), (5, "G4:4 F#4:2 G4:2 E4:8"), (6, "A4:4 C5:2 B4:2 A4:6 G4:2"), (7, "E4:12 D4:4"), (8, "C4:4 E4:4 G4:8"), (9, "B4:4 A4:4 G4:8"), (10, "G#4:4 B4:4 D5:8"), (11, "E5:12 -:4")]
    for shift, high in ((0, 0), (16, 12)):
        for b, line in lead:
            step = 0
            for word in line.split():
                name, size = word.split(":")
                if name != "-":
                    s.quiver(b + shift, step, midi(name) + high, int(size), .46, -.3, .85)
                step += int(size)
    for shift in (12, 28):
        for b, line in ((0, "A4:6 C5:2 E5:8"), (1, "D5:4 C5:4 A4:8"), (2, "G4:6 B4:2 E5:8"), (3, "D5:4 B4:4 G4:8"), (4, "C5:6 E5:2 G5:8"), (5, "F#5:6 D5:2 A4:8"), (6, "E5:16"), (7, "-:8 E5:2 D5:2 B4:2 G4:2")):
            s.tune(b + shift, line, electric, .55, -.2, .5, .9)
    return s.tape.mix(room(1.9, 5600), 1.1), .84


def boat():
    """Slow boat to Silt Basin."""
    plan = ["Am", "Am"] + ["Am", "G", "F", "G"] * 2 + ["C", "G", "Am", "F", "C", "G", "E7", "Am"] + ["Am", "G", "Am"]
    s = Score(78, len(plan), False, 3., 91, .16)
    for b, chord in enumerate(plan):
        if b == len(plan) - 1:
            s.strum(b, 0, chord, False, 2.3, .7, .2, .5, .6, spread=.04)
            s.tape.put(s.at(b, 0), bass(midi(ROOT[chord]), 2., .9), .8)
            s.hit(b, 0, "kick", .8)
            continue
        for step in (4, 12):  # The guitar only ever plays between the beats.
            s.strum(b, step, chord, False, .11, .62, .35, .25, .7, spread=.005, skip=2)
            s.strum(b, step + 2, chord, True, .07, .34, .35, .25, .6, spread=.004, skip=2)
        s.beat(b, "shake", "4.3. 5.3. 4.3. 5.3.", .6, .5)
        s.beat(b, "mute", "..4. ..4. ..4. .44.", .55, -.45, .25)
        s.beat(b, "bongo", ".... .... .... 5.4." if b % 2 else ".... ..4. .... ....", .5, -.3, .4)
        if b < 2:
            continue
        s.beat(b, "kick", ".... .... 9... ....", .85, 0, .1)
        s.beat(b, "stick", ".... .... 9... ...." if b % 4 != 3 else ".... .... 9..6 .66.", .5, .1, .5)
        s.beat(b, "hat", "6.35 6.35 6.35 6.35", .5, .25, .05)
        root = midi(ROOT[chord])
        for step, key, size in ((0, root, 3), (3, root + 7, 2.5), (6, root + 12, 1.5), (8, root, 3.5), (13, root + 7, 1.5), (15, root + 10, 1)):
            s.tape.put(s.at(b, step, .003), bass(key, size * s.step / SR, 1.), .62, 0, .04)
    for b, line in ((2, "-:2 E5:4 D5:2 C5:4 A4:4"), (3, "-:2 D5:4 C5:2 B4:8"), (4, "-:2 C5:4 A4:2 F4:4 A4:4"), (5, "B4:12 -:4"), (6, "-:2 E5:4 G5:2 E5:4 C5:4"), (7, "-:2 D5:4 E5:2 D5:8"), (8, "C5:6 A4:6 C5:4"), (9, "B4:6 G4:10")):
        s.tune(b, line, nylon, .8, -.2, .5, .7)
    for b, line in ((10, "E4+G4:6 -:2 G4+C5:8"), (11, "D4+G4:6 -:2 G4+B4:8"), (12, "C5+E5:6 B4+D5:4 A4+C5:6"), (13, "A4+C5:12 -:4"), (14, "E4+G4:6 -:2 C5+E5:8"), (15, "B4+D5:8 G4+B4:8"), (16, "G#4+D5:12 B4:4"), (17, "A4+C5:14 -:2")):
        s.tune(b, line, brass, .2, .1, .5, .65)
    return s.tape.mix(room(1.7, 4200), .9), .84


PIECES = {f.__name__: f for f in (bed, drums, guitar, fury, swell, dusk, win, rumba, surf, boat)}


def main():
    out = Path(sys.argv[1])
    out.mkdir(exist_ok=True)
    for name in sys.argv[2:] or PIECES:
        sound, peak = PIECES[name]()
        sound = np.array([band.cut(side, 32) for side in sound])
        on_air = name in ("rumba", "surf", "boat")
        sound = press(sound, 1.5 if on_air or name == "fury" else 1.15, peak, *((-4., -3.) if on_air else (-6., 1.5)))
        if on_air:  # A small studio with a tin roof: no deep bass, no fine top.
            sound = np.array([band.cut(side, 90, 7000, 1) for side in sound])
            sound *= peak / np.abs(sound).max()
        save(sound, out / (name + ".ogg"), 2 if on_air or name in ("swell", "dusk") else 3)
        print(name, "%.3f s" % (sound.shape[1] / SR), sound.shape[1], "rms %.3f" % np.sqrt(np.mean(sound ** 2)))


if __name__ == "__main__":
    main()
