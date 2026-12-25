"""Writes the game's music, assets/music/*.ogg. Original tunes, synthesised
from scratch. Needs numpy and ffmpeg. Run from the project root."""
import subprocess
import numpy as np

SR = 44100
rng = np.random.default_rng(7)
NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(name):
    return 440.0 * 2 ** ((NOTE[name[:-1]] + 12 * (int(name[-1]) + 1) - 69) / 12)


class Song:
    """A circular buffer, so tails that run past the end wrap to the start
    and the loop has no seam."""

    def __init__(self, bpm, bars):
        self.beat = 60.0 / bpm
        self.n = int(round(bars * 4 * self.beat * SR))
        self.buf = np.zeros((self.n, 2))

    def add(self, beat, snd, gain, pan=0.0):
        i = (int(beat * self.beat * SR) + np.arange(len(snd))) % self.n
        self.buf[i, 0] += snd * gain * np.sqrt((1 - pan) / 2)
        self.buf[i, 1] += snd * gain * np.sqrt((1 + pan) / 2)

    def write(self, path, level):
        x = self.buf / np.sqrt(np.mean(self.buf ** 2)) * level
        x = np.tanh(x * 1.1) / 1.1
        pcm = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "2", "-map_metadata", "-1", path], input=pcm, check=True)


def t_(sec):
    return np.arange(int(sec * SR)) / SR


def soft(x, width):
    return np.convolve(x, np.ones(width) / width, "same")


def twang(f, sec, bright=0.5):
    """Plucked string (Karplus-Strong), with a touch of vibrato arm."""
    period = int(SR / f)
    # The averaging adds half a sample; reading back at this rate puts the
    # note exactly in tune.
    rate = f * (period + 0.5) / SR
    line = soft(rng.uniform(-1, 1, period), 2 if bright > 0.6 else 5)
    out = np.empty(int(sec * SR * 1.05) + 99)
    for start in range(0, len(out), period):
        k = min(period, len(out) - start)
        out[start:start + k] = line[:k]
        line = 0.996 * (0.5 * line + 0.5 * np.roll(line, 1))
    t = np.arange(int(sec * SR))
    wob = np.interp(t * rate + 7 * np.sin(TAU * 5.5 * t / SR) * np.minimum(1, t / SR / 0.3), np.arange(len(out)), out)
    return wob * np.minimum(1, (len(t) - t) / 900)


TAU = 2 * np.pi


def bass(f, sec):
    t = t_(sec)
    s = np.sin(TAU * f * t) + 0.45 * np.sin(2 * TAU * f * t) + 0.2 * np.sin(3 * TAU * f * t)
    return s * np.minimum(1, t / 0.006) * np.exp(-t * 2.2) * np.minimum(1, (sec - t) / 0.02)


def pad(f, sec):
    t = t_(sec)
    s = sum(np.sin(TAU * f * d * k * t) / k ** 1.6 for d in (0.997, 1.003) for k in (1, 2, 3))
    return s * np.minimum(1, t / 0.4) * np.minimum(1, (sec - t) / 0.4)


def kick():
    t = t_(0.28)
    return np.sin(TAU * (48 * t + 5.5 * (1 - np.exp(-t * 32)))) * np.exp(-t * 13)


def snare():
    t = t_(0.2)
    return (rng.uniform(-1, 1, len(t)) * np.exp(-t * 24) + 0.6 * np.sin(TAU * 190 * t) * np.exp(-t * 30))


def shaker(d=60):
    t = t_(0.08)
    return np.diff(rng.uniform(-1, 1, len(t) + 1)) * np.exp(-t * d) * 0.5


def block(f=1150):
    t = t_(0.09)
    return (np.sin(TAU * f * t) + 0.5 * np.sin(TAU * f * 2.4 * t)) * np.exp(-t * 60)


CHORD = {"Em": "E G B", "G": "G B D", "D": "D F# A", "A": "A C# E", "C": "C E G", "B": "B D# F#",
         "Am": "A C E"}


def chords(song, seq, strum, gain):
    for bar, name in enumerate(seq):
        for at in strum:
            for k, n in enumerate(CHORD[name].split()):
                song.add(bar * 4 + at + k * 0.03, twang(hz(n + "3"), 0.5, 0.4), gain, 0.45)


def melody(song, bars, gain, pan=-0.2, pitch=1.0):
    for bar, line in bars.items():
        at = 0.0
        for word in line.split():
            name, length = word.split(":")
            length = float(length)
            if name != "-":
                song.add(bar * 4 + at, twang(hz(name) * pitch, min(2.2, length * song.beat + 0.5), 0.8), gain, pan)
            at += length


def scrap():
    """Fights: a galloping outlaw riff."""
    s = Song(144, 32)
    a = ["Em", "Em", "G", "D", "Em", "Em", "C", "B"]
    b = ["C", "G", "Am", "Em", "C", "G", "A", "B"]
    seq = a + a + b + a
    for bar, name in enumerate(seq):
        root = CHORD[name].split()[0]
        fifth = CHORD[name].split()[2]
        for at, n in [(0, root), (0.75, root), (1, root), (1.5, fifth), (2, root), (2.75, root), (3, root), (3.5, fifth)]:
            s.add(bar * 4 + at, bass(hz(n + "2") / (2 if NOTE[n] > 8 else 1), 0.3), 0.55)
        for at in (0, 1.5, 2):
            s.add(bar * 4 + at, kick(), 0.95)
        for at in (1, 3):
            s.add(bar * 4 + at, snare(), 0.32, 0.1)
        for i in range(16):
            s.add(bar * 4 + i / 4, shaker(), 0.22 if i % 4 == 0 else 0.11, 0.5)
        for at in ((0.5, 2.5, 3.25) if bar % 2 else (0.5, 2.5)):
            s.add(bar * 4 + at, block(), 0.12, -0.6)
        if bar % 8 == 7:
            for i in range(4):
                s.add(bar * 4 + 3 + i / 4, snare(), 0.16 + 0.06 * i)
    chords(s, seq, (0.5, 1.5, 2.5, 3.5), 0.16)
    riff = {0: "E4:.75 B4:.75 A4:.5 G4:.5 A4:.5 E4:1", 1: "-:.5 D4:.5 E4:1 G4:.5 F#4:.5 E4:1",
            2: "D4:.75 G4:.75 B4:.5 A4:1 G4:1", 3: "F#4:.75 A4:.75 D4:2.5",
            4: "E4:.75 B4:.75 D5:.5 B4:.5 A4:.5 G4:1", 5: "-:.5 A4:.5 G4:.5 E4:1.5 D4:1",
            6: "C4:.75 E4:.75 G4:.5 E4:1 C4:1", 7: "B3:.75 D#4:.75 F#4:.5 B4:2"}
    bridge = {16: "G4:1.5 E4:.5 C5:2", 17: "B4:1.5 G4:.5 D4:2", 18: "C5:1 B4:1 A4:1 E4:1", 19: "G4:3 -:1",
              20: "G4:1.5 E4:.5 C5:2", 21: "D5:1.5 B4:.5 G4:2", 22: "C#5:1 A4:1 E4:1 A4:1", 23: "B4:1 F#4:1 D#4:1 B3:1"}
    for start in (0, 8, 24):
        melody(s, {start + k: v for k, v in riff.items()}, 0.62)
    # Last time round, a second guitar an octave up.
    melody(s, {24 + k: v for k, v in riff.items()}, 0.2, 0.5, 2.0)
    melody(s, bridge, 0.6)
    s.write("assets/music/scrap.ogg", 0.16)


def dusk():
    """Menus: the same country after dark, slow and spacious."""
    s = Song(92, 16)
    seq = ["Em", "Em", "C", "G", "Am", "Em", "D", "B"] * 2
    for bar, name in enumerate(seq):
        notes = CHORD[name].split()
        s.add(bar * 4, bass(hz(notes[0] + "2") / (2 if NOTE[notes[0]] > 8 else 1), 1.4), 0.5)
        s.add(bar * 4 + 2.5, bass(hz(notes[2] + "2") / 2, 0.7), 0.35)
        for k, n in enumerate(notes):
            s.add(bar * 4, pad(hz(n + "3"), 4 * s.beat + 0.4), 0.045, (k - 1) * 0.5)
        for i, k in enumerate((0, 1, 2, 1, 0, 2, 1, 2)):
            s.add(bar * 4 + i / 2, twang(hz(notes[k] + "4"), 1.1, 0.4), 0.17, 0.4)
        s.add(bar * 4, kick(), 0.45)
        s.add(bar * 4 + 2, block(820), 0.10, -0.5)
        s.add(bar * 4 + 3.5, block(1040), 0.06, 0.5)
        for i in range(8):
            s.add(bar * 4 + i / 2, shaker(40), 0.05 if i % 2 else 0.09, -0.3)
    tune = {0: "-:1 B4:1.5 A4:.5 G4:1", 1: "E4:4", 2: "-:1 G4:1.5 E4:.5 C4:1", 3: "D4:4",
            4: "-:1 C5:1.5 B4:.5 A4:1", 5: "G4:2 E4:2", 6: "F#4:1.5 A4:.5 D4:2", 7: "B3:1 D#4:1 F#4:2",
            8: "-:1 E5:1.5 D5:.5 B4:1", 9: "G4:1 A4:1 B4:2", 10: "-:1 C5:1.5 G4:.5 E4:1", 11: "G4:1 D4:3",
            12: "-:1 A4:1.5 C5:.5 E5:1", 13: "B4:4", 14: "A4:1.5 F#4:.5 D4:2", 15: "D#4:1 F#4:1 B3:2"}
    melody(s, tune, 0.5)
    s.write("assets/music/dusk.ogg", 0.12)


if __name__ == "__main__":
    scrap()
    dusk()
