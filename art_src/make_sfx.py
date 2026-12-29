"""Writes the game's sound effects, assets/sfx/*.wav, synthesised from
scratch. Needs numpy. Run from the project root. Every attack has a _miss
and a _hit; src/audio/sfx.gd decides which plays."""
import os
import wave
import numpy as np

SR = 32000
TAU = 2 * np.pi
OUT = "assets/sfx"
rng = np.random.default_rng(11)


def t_(sec):
    return np.arange(int(sec * SR)) / SR


def noise(sec):
    return rng.uniform(-1, 1, int(sec * SR))


def glide(sec, *points):
    """Values spread evenly over the sound, eased between in pitch."""
    n = int(sec * SR)
    return np.exp(np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(points)), np.log(points)))


def band(x, freq, q=1.5):
    """Band-pass whose centre can move (state-variable filter)."""
    f = 2 * np.sin(np.pi * np.minimum(np.broadcast_to(freq, len(x)), SR / 7) / SR)
    low = mid = 0.0
    out = np.empty(len(x))
    for i in range(len(x)):
        low += f[i] * mid
        mid += f[i] * (x[i] - low - mid / q)
        out[i] = mid
    return out


def hump(sec, peak=0.4, sharp=2.0):
    """Rises to `peak` of the way through, then falls."""
    x = np.linspace(0, 1, int(sec * SR))
    return np.where(x < peak, x / peak, (1 - x) / (1 - peak)) ** sharp


def tone(freq, decay):
    return np.sin(TAU * np.cumsum(freq) / SR) * np.exp(-np.arange(len(freq)) / SR * decay)


def thump(top, bottom, sec=0.22, decay=16):
    t = t_(sec)
    return tone(bottom + (top - bottom) * np.exp(-t * 38), decay)


def crack(sec, freq, decay, q=1.0):
    return band(noise(sec), freq, q) * np.exp(-t_(sec) * decay)


def whoosh(sec, *freqs, q=2.2, peak=0.4):
    return band(noise(sec), glide(sec, *freqs), q) * hump(sec, peak)


def ring(freqs, decay, sec=0.12):
    t = t_(sec)
    return sum(np.sin(TAU * f * t + i) / (i + 1) for i, f in enumerate(freqs)) * np.exp(-t * decay)


def crumble(sec, count, lo, hi):
    """Lots of tiny snaps close together: crunching, gravel."""
    out = np.zeros(int(sec * SR))
    for k in range(count):
        at = int((k + rng.uniform(0, 0.8)) / count * len(out) * 0.8)
        c = crack(0.025, rng.uniform(lo, hi), 190, 2.0) * rng.uniform(0.5, 1) * (1 - 0.6 * k / count)
        c = c[:len(out) - at]
        out[at:at + len(c)] += c
    return out


def squelch(sec, lo, hi, wobble):
    t = t_(sec)
    f = lo + (hi - lo) * (0.5 + 0.5 * np.sin(TAU * wobble * t)) * np.exp(-t * 6)
    return band(noise(sec), f, 5.0) * np.exp(-t * 13)


def mix(*layers):
    """(sound, gain, delay seconds) triples."""
    n = max(len(s) + int(d * SR) for s, _, d in layers)
    out = np.zeros(n)
    for s, g, d in layers:
        i = int(d * SR)
        out[i:i + len(s)] += s / np.max(np.abs(s)) * g
    return out


def save(name, x, peak):
    fade = min(len(x) // 4, 200)
    x = x.copy()
    x[-fade:] *= np.linspace(1, 0, fade)
    x[:16] *= np.linspace(0, 1, 16)
    # Pushed hard, so the deep thuds have overtones small speakers can play.
    x = np.tanh(x / np.max(np.abs(x)) * 2.2)
    x = x / np.max(np.abs(x)) * peak
    with wave.open(f"{OUT}/{name}.wav", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def clack(pitch):
    return mix((ring([1500 * pitch, 2350 * pitch, 3900 * pitch], 75), 1.0, 0), (crack(0.03, 3200, 160), 0.6, 0))


os.makedirs(OUT, exist_ok=True)

# --- attacks: miss, then hit ---
# Teeth snapping shut on nothing; teeth going in.
save("bite_miss", mix((whoosh(0.09, 700, 1500), 0.35, 0), (clack(1.0), 1.0, 0.05)), 0.5)
save("bite_hit", mix((crumble(0.2, 9, 900, 3000), 1.0, 0), (thump(210, 75, 0.18), 0.9, 0), (squelch(0.16, 300, 900, 17), 0.4, 0.03)), 0.85)
# Short jab; padded glove on fur.
save("punch_miss", whoosh(0.12, 900, 2200, 1100, q=1.8, peak=0.3), 0.42)
save("punch_hit", mix((thump(260, 95, 0.15, 24), 1.0, 0), (crack(0.05, 1300, 75), 0.75, 0)), 0.8)
# A leg swinging; a boot landing.
save("kick_miss", whoosh(0.2, 380, 1250, 500), 0.5)
save("kick_hit", mix((thump(190, 58, 0.26, 14), 1.0, 0), (crack(0.07, 850, 50), 0.8, 0), (crack(0.02, 3000, 200), 0.35, 0)), 0.92)
# Leaping kick.
save("leap_miss", whoosh(0.34, 300, 800, 1700, 900, peak=0.55), 0.5)
save("leap_hit", mix((thump(230, 62, 0.3, 12), 1.0, 0), (crack(0.09, 1100, 42), 0.85, 0)), 0.92)
# Heavy tail: slow and low; a wet slap.
save("tail_miss", whoosh(0.28, 220, 750, 300, q=1.8), 0.55)
save("tail_hit", mix((crack(0.1, 1900, 48, 0.8), 1.0, 0), (crack(0.03, 4000, 140), 0.5, 0), (thump(150, 60, 0.24, 15), 0.9, 0.005)), 0.9)
# Claws: thin and quick; ripping.
save("claw_miss", mix((whoosh(0.13, 2200, 4200, 2600, q=3), 1.0, 0), (whoosh(0.12, 2800, 4400, 3000, q=4), 0.6, 0.025)), 0.4)
rip = band(noise(0.2), glide(0.2, 3800, 1500), 1.3) * (0.4 + 0.6 * (np.sin(TAU * 75 * t_(0.2)) > 0)) * np.exp(-t_(0.2) * 13)
save("claw_hit", mix((rip, 1.0, 0), (thump(200, 85, 0.14, 24), 0.7, 0)), 0.82)
# Venom spur, a stab: a blade-like flick; a puncture and a squelch.
save("stab_miss", mix((whoosh(0.16, 1600, 3900, q=4, peak=0.6), 1.0, 0), (ring([3100, 4700], 55, 0.1), 0.25, 0.08)), 0.42)
save("stab_hit", mix((crack(0.03, 3600, 150), 0.9, 0), (thump(240, 90, 0.12, 28), 0.8, 0.01), (squelch(0.3, 350, 1500, 13), 0.9, 0.03)), 0.85)
# Barrel roll: rumbling along; a solid lump of wombat.
t = t_(0.42)
rumble = band(noise(0.42), 170, 1.2) * (0.55 + 0.45 * np.sin(TAU * 13 * t)) * hump(0.42, 0.2, 0.7)
save("roll_miss", mix((rumble, 1.0, 0), (crumble(0.42, 16, 500, 1500), 0.25, 0)), 0.6)
save("roll_hit", mix((thump(150, 48, 0.32, 11), 1.0, 0), (crack(0.08, 600, 40), 0.7, 0), (crumble(0.16, 6, 600, 1600), 0.35, 0.03)), 0.95)
# Death roll: churning; a crunch every time it comes round.
t = t_(0.5)
churn = band(noise(0.5), 420 + 260 * np.sin(TAU * 7.5 * t), 2.0) * (0.5 + 0.5 * np.sin(TAU * 7.5 * t)) * hump(0.5, 0.25, 0.7)
save("thrash_miss", churn, 0.55)
save("thrash_hit", mix((crumble(0.14, 7, 700, 2400), 1.0, 0), (thump(170, 65, 0.16, 20), 0.9, 0)), 0.8)
# Sky drop: scrabbling up, whistling down, and either the ground or a head.
climb = np.zeros(int(0.42 * SR))
for k in range(6):
    c = crack(0.05, 1900 + 260 * k, 70)
    i = int(k * 0.06 * SR)
    climb[i:i + len(c)] += c
save("sky_climb", climb, 0.4)
fall = glide(0.4, 1500, 420)
save("sky_miss", mix((tone(fall, 0.5) * hump(0.4, 0.7, 1.0), 0.5, 0), (whoosh(0.4, 1800, 500, peak=0.7), 1.0, 0)), 0.42)
save("sky_hit", mix((thump(170, 40, 0.42, 8), 1.0, 0), (crack(0.12, 900, 30), 0.9, 0), (crumble(0.25, 9, 800, 2500), 0.5, 0.02)), 0.98)
save("sky_land", mix((thump(120, 36, 0.4, 9), 1.0, 0), (crumble(0.35, 15, 300, 1200), 0.6, 0.02)), 0.85)

# --- being hit ---
save("block", mix((ring([310, 520, 870], 26, 0.18), 1.0, 0), (crack(0.04, 1500, 110), 0.8, 0), (thump(170, 90, 0.12, 26), 0.6, 0)), 0.7)
save("shield_break", mix((crumble(0.45, 18, 1400, 4200), 1.0, 0), (ring([740, 1130, 1690], 12, 0.4), 0.5, 0), (thump(200, 50, 0.3, 12), 0.8, 0)), 0.85)
save("crit", mix((ring([1320, 1980, 2640], 11, 0.4), 0.7, 0), (crack(0.05, 4000, 90), 1.0, 0)), 0.5)
save("ko", mix((thump(130, 34, 0.7, 5), 1.0, 0), (tone(glide(0.6, 520, 95), 4.5), 0.45, 0.04), (crack(0.2, 500, 18), 0.6, 0)), 0.98)

# --- ground and walls ---
save("step", mix((crack(0.05, 420, 85), 1.0, 0), (crumble(0.05, 3, 900, 2200), 0.3, 0)), 0.3)
save("jump", mix((whoosh(0.16, 350, 1000, peak=0.25), 1.0, 0), (crack(0.05, 500, 80), 0.7, 0)), 0.42)
save("land", mix((thump(125, 58, 0.14, 26), 1.0, 0), (crumble(0.12, 6, 400, 1500), 0.5, 0)), 0.5)
save("body_fall", mix((thump(110, 42, 0.3, 13), 1.0, 0), (crack(0.1, 380, 38), 0.7, 0), (thump(90, 45, 0.18, 20), 0.5, 0.13), (crumble(0.25, 9, 350, 1300), 0.4, 0.02)), 0.8)
save("wall", mix((thump(145, 46, 0.36, 10), 1.0, 0), (ring([190, 283, 415], 15, 0.3), 0.55, 0), (crumble(0.3, 11, 500, 1900), 0.55, 0.03)), 0.92)

# --- added later: at the end, so the random numbers above stay the same ---
# Elbow: a short rush of sleeve; bone on bone.
save("elbow_miss", whoosh(0.13, 500, 1500, 700, q=1.6, peak=0.35), 0.45)
save("elbow_hit", mix((thump(230, 80, 0.17, 20), 1.0, 0), (crack(0.04, 1700, 95), 0.9, 0), (ring([620, 940], 60, 0.08), 0.35, 0)), 0.85)
# Boomerang: whup-whup-whup; a wooden knock; and a slap back into the hand.
t = t_(1.1)
whup = band(noise(1.1), 620 + 420 * np.sin(TAU * 8.5 * t), 2.6) * (0.5 + 0.5 * np.sin(TAU * 8.5 * t)) ** 2
save("boomerang_miss", whup * hump(1.1, 0.12, 0.8), 0.5)
save("boomerang_hit", mix((ring([540, 880, 1450], 34, 0.16), 1.0, 0), (crack(0.03, 2400, 130), 0.8, 0), (thump(200, 85, 0.14, 24), 0.7, 0)), 0.85)
save("catch", mix((crack(0.04, 1100, 95), 1.0, 0), (ring([700, 1120], 70, 0.08), 0.5, 0)), 0.45)
# Pressing attack with nothing left in the tank.
save("tired", mix((whoosh(0.22, 900, 420, q=1.2, peak=0.25), 1.0, 0)), 0.32)
# Doug. Hair: a long swish; a stinging lash.
save("whip_miss", mix((whoosh(0.26, 700, 2600, 1200, q=1.5, peak=0.55), 1.0, 0), (whoosh(0.2, 1800, 3900, q=3, peak=0.6), 0.4, 0.05)), 0.48)
save("whip_hit", mix((crack(0.05, 3300, 85, 0.8), 1.0, 0), (crack(0.14, 1300, 34), 0.6, 0.004), (thump(210, 75, 0.18, 20), 0.75, 0)), 0.88)
# Discombobulate: one big clap; the same around someone's head, ears ringing.
save("clap_miss", mix((whoosh(0.1, 600, 1500), 0.4, 0), (crack(0.07, 1500, 60, 0.7), 1.0, 0.07)), 0.6)
t = t_(0.75)
ears = np.sin(TAU * 2350 * t + 2.2 * np.sin(TAU * 6 * t)) * np.exp(-t * 4.5)
save("clap_hit", mix((crack(0.09, 1700, 45, 0.7), 1.0, 0), (thump(190, 65, 0.22, 16), 0.9, 0), (ears, 0.28, 0.05)), 0.92)
# Parry: a bright ping, unlike anything else.
save("parry", mix((ring([1760, 2640, 3520, 4700], 9, 0.5), 1.0, 0), (crack(0.02, 4200, 180), 0.8, 0), (thump(320, 140, 0.1, 34), 0.5, 0)), 0.8)
