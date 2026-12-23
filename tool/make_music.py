"""Generates the background music into assets/music/. Run: python3 tool/make_music.py

All melodies are in the public domain. A bar is "note:beats ..."; "-" is a rest.
"""
import math
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).parent.parent / "assets" / "music"
STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}

JINGLE = """G4:1 E5:1 D5:1 C5:1|G4:3 G4:.5 G4:.5|G4:1 E5:1 D5:1 C5:1|A4:4|A4:1 F5:1 E5:1 D5:1|B4:4|G5:1 G5:1 F5:1 D5:1|E5:4
G4:1 E5:1 D5:1 C5:1|G4:4|G4:1 E5:1 D5:1 C5:1|A4:4|A4:1 F5:1 E5:1 D5:1|G5:1 G5:1 G5:1 G5:1|A5:1 G5:1 F5:1 D5:1|C5:2 G5:2
E5:1 E5:1 E5:2|E5:1 E5:1 E5:2|E5:1 G5:1 C5:1.5 D5:.5|E5:4|F5:1 F5:1 F5:1.5 F5:.5|F5:1 E5:1 E5:1 E5:.5 E5:.5|E5:1 D5:1 D5:1 E5:1|D5:2 G5:2
E5:1 E5:1 E5:2|E5:1 E5:1 E5:2|E5:1 G5:1 C5:1.5 D5:.5|E5:4|F5:1 F5:1 F5:1.5 F5:.5|F5:1 E5:1 E5:1 E5:.5 E5:.5|G5:1 G5:1 F5:1 D5:1|C5:4"""
SILENT = """G4:1.5 A4:.5 G4:1|E4:3|G4:1.5 A4:.5 G4:1|E4:3|D5:2 D5:1|B4:3|C5:2 C5:1|G4:3
A4:2 A4:1|C5:1.5 B4:.5 A4:1|G4:1.5 A4:.5 G4:1|E4:3|A4:2 A4:1|C5:1.5 B4:.5 A4:1|G4:1.5 A4:.5 G4:1|E4:3
D5:2 D5:1|F5:1.5 D5:.5 B4:1|C5:3|E5:3|C5:1 G4:1 E4:1|G4:1.5 F4:.5 D4:1|C4:3|-:3"""
WISH_A = "C5:1 C5:.5 D5:.5 C5:.5 B4:.5|A4:1 A4:1 A4:1|D5:1 D5:.5 E5:.5 D5:.5 C5:.5|B4:1 G4:1 G4:1|E5:1 E5:.5 F5:.5 E5:.5 D5:.5|C5:1 A4:1 G4:.5 G4:.5|A4:1 D5:1 B4:1"
WISH = f"""-:2 G4:1|{WISH_A}|C5:2 G4:1
C5:1 C5:1 C5:1|B4:2 B4:1|C5:1 B4:1 A4:1|G4:2 D5:1|E5:1 D5:1 C5:1|G5:1 G4:1 G4:.5 G4:.5|A4:1 D5:1 B4:1|C5:2 G4:1|{WISH_A}|C5:3"""
TREE_A = "F4:.75 F4:.25 F4:1 G4:1|A4:.75 A4:.25 A4:1.5 A4:.5|G4:.5 A4:.5 Bb4:1 E4:1|G4:1 F4:1"
TREE = f"""-:2 C4:1|{TREE_A} C4:1|{TREE_A} -:.5 C5:.5
C5:.5 A4:.5 D5:1.5 C5:.5|C5:.5 Bb4:.5 Bb4:1.5 Bb4:.5|Bb4:.5 G4:.5 C5:1.5 Bb4:.5|Bb4:.5 A4:.5 A4:1 C4:1|{TREE_A} -:1"""

# name: (beats per bar, tempo, melody, one chord per bar)
SONGS = {
    "jingle_bells": (4, 126, JINGLE, "C C C F F G G C C C C F F G G C C C C C F C D G C C C C F C G C"),
    "silent_night": (3, 80, SILENT, "C C C C G G C C F F C C F F C C G G C C C G C C"),
    "we_wish_you": (3, 126, WISH, "C C F D G E Am G C C G D G C C G C C F D G E Am G C"),
    "o_tannenbaum": (3, 92, TREE, "F F F C F F F C F F Gm C F F F C F"),
}


def pitch(name):
    semitone = STEP[name[0]] + (-1 if "b" in name else 0) + 12 * (int(name[-1]) - 4)
    return 440 * 2 ** ((semitone - 9) / 12)


def add(mix, start, freq, length, volume):
    """Music-box tone with a soft start."""
    first = int(start * RATE)
    for i in range(int(length * RATE)):
        t = i / RATE
        fade = min(t / 0.012, 1) * math.exp(-4 * t / length) * min((length - t) / 0.03, 1)
        w = 2 * math.pi * freq * t
        mix[first + i] += volume * fade * (math.sin(w) + 0.2 * math.sin(2 * w))


def render(beats, tempo, melody, chords):
    bars, chords = melody.replace("\n", "|").split("|"), chords.split()
    assert len(bars) == len(chords), (len(bars), len(chords))
    beat = 60 / tempo
    mix = [0.0] * int(((len(bars) * beats) * beat + 3) * RATE)
    for n, (bar, chord) in enumerate(zip(bars, chords)):
        notes = [part.split(":") for part in bar.split()]
        assert sum(float(b) for _, b in notes) == beats, (n, bar)
        at = n * beats * beat
        root = pitch(chord[0] + "3")
        third = 3 if chord.endswith("m") else 4
        add(mix, at, root / 2, 1.8, 0.45)
        for b in range(1, beats):
            for interval in (third, 7):
                add(mix, at + b * beat, root * 2 ** (interval / 12), 0.9, 0.16)
        for name, length in notes:
            if name != "-":
                add(mix, at, pitch(name) * 2, max(float(length) * beat * 1.5, 0.7), 0.6)
            at += float(length) * beat
    return mix


OUT.mkdir(parents=True, exist_ok=True)
for name, song in SONGS.items():
    mix = render(*song)
    peak = max(map(abs, mix))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setparams((1, 2, RATE, 0, "NONE", ""))
        f.writeframes(b"".join(struct.pack("<h", int(v / peak * 14000)) for v in mix))
    print(name, f"{len(mix) / RATE:.0f} s")
