"""Generates the game's sound effects into assets/. Run: python3 tool/make_sounds.py"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).parent.parent / "assets"


def note(freq, length, bend=0.0):
    """Soft bell: a sine with two quiet overtones and a fading tail."""
    samples, phase = [], 0.0
    for i in range(int(RATE * length)):
        t = i / RATE
        phase += 2 * math.pi * freq * (1 + bend * t / length) / RATE
        tone = math.sin(phase) + 0.3 * math.sin(2 * phase) + 0.12 * math.sin(3 * phase)
        fade = min(t / 0.006, 1) * math.exp(-4.5 * t / length) * min((length - t) / 0.02, 1)
        samples.append(tone * fade)
    return samples


def puff(length):
    """A soft puff of steam: noise without its sharp and its rumbling part."""
    rng, samples = random.Random(1), []
    sharp = soft = rumble = 0.0
    for i in range(int(RATE * length)):
        t = i / RATE
        sharp += 0.12 * (rng.uniform(-1, 1) - sharp)
        soft += 0.12 * (sharp - soft)
        rumble += 0.03 * (soft - rumble)
        fade = min(t / 0.012, 1) * math.exp(-5 * t / length) * min((length - t) / 0.02, 1)
        samples.append((soft - rumble) * fade)
    return samples


def whistle(length):
    """A steam whistle: three pipes held together, rising a little at the start."""
    samples, phases = [], [0.0, 0.0, 0.0]
    for i in range(int(RATE * length)):
        t = i / RATE
        rise = 1 - 0.06 * math.exp(-t / 0.03)
        for j, freq in enumerate((587, 740, 880)):
            phases[j] += 2 * math.pi * freq * rise / RATE
        tone = sum(math.sin(p) + 0.2 * math.sin(2 * p) for p in phases)
        samples.append(tone * min(t / 0.03, 1) * min((length - t) / 0.1, 1))
    return samples


def save(name, notes, loudness=14000):
    """notes: (start time, samples)"""
    end = max(int(s * RATE) + len(n) for s, n in notes)
    mix = [0.0] * end
    for start, samples in notes:
        for i, v in enumerate(samples):
            mix[int(start * RATE) + i] += v
    peak = max(map(abs, mix))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setparams((1, 2, RATE, 0, "NONE", ""))
        f.writeframes(b"".join(struct.pack("<h", int(v / peak * loudness)) for v in mix))


OUT.mkdir(exist_ok=True)
save("pop", [(0, note(420, 0.14, bend=0.8))])
save("boop", [(0, note(260, 0.3, bend=-0.25))])
save("chime", [(0, note(784, 0.5)), (0.09, note(1047, 0.7))])
save("puff", [(0, puff(0.2))])
# Held notes sound louder than fading ones, hence the lower level.
save("whistle", [(0, whistle(0.2)), (0.27, whistle(0.6))], loudness=9000)
C, D, E, G, C2 = 523, 587, 659, 784, 1047
save("win", [(i * 0.16, note(f, 0.7)) for i, f in enumerate([C, E, G, C2, G])] + [(0.8, note(C2, 1.4)), (0.8, note(E * 2, 1.4))])
