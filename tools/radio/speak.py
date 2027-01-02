"""Records every radio line in chatter.gd with a free computer voice and a radio effect.

Needs ffmpeg, plus kokoro-onnx, numpy and scipy from PyPI, and the two Kokoro 1.0
model files (Apache 2.0 licence) in one folder. Nothing here runs in the game.

 godot --headless --path . -s tools/radio/lines.gd -- lines.json
 python3 tools/radio/speak.py lines.json MODEL_FOLDER radio [PART PARTS]

Lines that already have a file are skipped. Files that no line uses are listed, not deleted.
"""
import json, subprocess, sys, zlib
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt, resample_poly

RATE = 24000
# Voices, pace, language of the sounds, band in Hz, drive, hiss.
CAST = {
    "hq": (["bf_emma"], .93, "en-gb", (260, 4200), 1.5, .0035),
    "pilot": (["bm_lewis"], 1.0, "en-gb", (180, 5200), 1.3, .002),
    "enemy": (["em_alex", "em_santa", "pm_alex"], 1.14, "en-us", (420, 3000), 3.2, .009),
    "varga": (["bf_isabella"], 1.0, "en-gb", (240, 4400), 1.7, .005),
    "renk": (["bm_george"], .92, "en-gb", (200, 4200), 1.7, .006),
    "krow": (["if_sara"], 1.04, "en-gb", (260, 4800), 1.5, .004),
    "architect": (["am_onyx"], .86, "en-us", (150, 5200), 1.3, .002),
    "moreno": (["pm_santa"], 1.02, "en-us", (220, 4200), 2.0, .005),
    "pirate": (["am_puck"], 1.1, "en-us", (140, 6000), 1.8, .004),
}


def band(x, low, high):
    return sosfilt(butter(3, [low, high], "band", fs=RATE, output="sos"), x)


def trim(x):
    loud = np.flatnonzero(np.abs(x) > .012)
    return x[max(0, loud[0] - 600):loud[-1] + 1800] if len(loud) else x


def radio(x, channel, seed):
    """Band limits, a little overdrive, hiss, and the click of the button at each end."""
    _, _, _, (low, high), drive, hiss = CAST[channel]
    rng = np.random.default_rng(seed)
    x = band(trim(x), low, high)
    x = np.tanh(x / (np.sqrt(np.mean(x ** 2)) + 1e-6) * .16 * drive * 1.6) / 1.15
    lead, tail = int(.07 * RATE), int(.11 * RATE)
    y = np.concatenate([np.zeros(lead), x, np.zeros(tail)])
    noise = band(rng.standard_normal(len(y)), low, high)
    y += noise * hiss * 2.5
    click = noise[:lead] * np.exp(-np.arange(lead) / (RATE * .012)) * .16
    y[:lead] += click
    if channel != "pirate":
        burst = noise[-tail:] * np.exp(-np.arange(tail) / (RATE * .03)) * .13
        y[-tail:] += burst
    if channel == "enemy":  # The signal fades in and out a little.
        t = np.arange(len(y)) / RATE
        y *= 1 - .16 * (.5 + .5 * np.sin(t * 9.1 + seed % 7))
    y[:80] *= np.linspace(0, 1, 80)
    y[-200:] *= np.linspace(1, 0, 200)
    return y / np.abs(y).max() * .82


def save(y, path):
    data = (np.clip(y, -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "1", "-map_metadata", "-1", "-fflags", "+bitexact",
                    "-flags:a", "+bitexact", str(path)], input=data, check=True)


def main():
    lines, model, out = json.load(open(sys.argv[1])), Path(sys.argv[2]), Path(sys.argv[3])
    part, parts = (int(sys.argv[4]), int(sys.argv[5])) if len(sys.argv) > 5 else (0, 1)
    out.mkdir(exist_ok=True)
    wanted = {line["file"] for line in lines}
    for old in sorted(p.name for p in out.glob("*.ogg") if p.name not in wanted):
        print("not used any more:", old)
    from kokoro_onnx import Kokoro
    voice = Kokoro(str(model / "kokoro.onnx"), str(model / "voices.bin"))
    made = 0
    for i, line in enumerate(lines):
        path = out / line["file"]
        if i % parts != part or path.exists():
            continue
        seed = zlib.crc32(line["file"].encode())
        voices, pace, tongue = CAST[line["channel"]][:3]
        speech, rate = voice.create(line["text"], voice=voices[seed % len(voices)], speed=pace, lang=tongue)
        assert rate == RATE
        save(radio(np.asarray(speech, dtype=float), line["channel"], seed), path)
        made += 1
    print("made", made)


main()
