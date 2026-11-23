"""Generate placeholder ambience and SFX for TraitDeck (pure stdlib, deterministic).

Run: python tools/gen_placeholder_sounds.py
Writes sounds/ambience/{wind,rain,birds,chatter}.wav (seamless loops) and
sounds/sfx/{footstep,pickup}.wav. Replace any file with a real recording of the
same name to upgrade it; the game code only knows the paths.
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "sounds")
rng = random.Random(912)


def lowpass(xs, cutoff):
    a = 1 - math.exp(-2 * math.pi * cutoff / RATE)
    y, out = 0.0, []
    for x in xs:
        y += a * (x - y)
        out.append(y)
    return out


def highpass(xs, cutoff):
    return [x - l for x, l in zip(xs, lowpass(xs, cutoff))]


def normalize(xs, peak):
    m = max(abs(x) for x in xs) or 1.0
    return [x * peak / m for x in xs]


def loop(xs, fade):
    """Crossfade the tail into the head so the clip loops without a seam."""
    n = len(xs) - fade
    out = xs[:n]
    for i in range(fade):
        t = i / fade
        out[i] = xs[i] * t + xs[n + i] * (1 - t)
    return out


def write(path, xs):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, x)) * 32767)) for x in xs))
    print("wrote", os.path.normpath(path), f"{len(xs) / RATE:.1f}s")


def noise(n):
    return [rng.uniform(-1, 1) for _ in range(n)]


def wind(sec=12):
    n = int(sec * RATE)
    base = lowpass(lowpass(noise(n), 350), 350)
    gust = [0.55 + 0.45 * math.sin(2 * math.pi * 2 * i / n) * math.sin(2 * math.pi * 3 * i / n + 1) for i in range(n)]
    return normalize([b * g for b, g in zip(base, gust)], 0.5)


def rain(sec=10):
    n = int(sec * RATE)
    hiss = lowpass(highpass(noise(n), 900), 6000)
    drops = [0.0] * n
    for _ in range(int(sec * 40)):
        start, amp = rng.randrange(n - 400), rng.uniform(0.3, 1.0)
        for k in range(400):
            drops[start + k] += amp * math.exp(-k / 40) * rng.uniform(-1, 1)
    return normalize([h * 0.8 + d * 0.25 for h, d in zip(hiss, drops)], 0.55)


def birds(sec=14):
    n = int(sec * RATE)
    out = [0.0] * n
    t = rng.uniform(0.3, 1.0)
    while t < sec - 1.5:  # keep chirps clear of the loop crossfade
        f0 = rng.uniform(2400, 3800)
        for _ in range(rng.randint(2, 5)):
            dur, sweep = rng.uniform(0.05, 0.12), rng.uniform(-1500, 1500)
            s0, phase = int(t * RATE), 0.0
            for k in range(int(dur * RATE)):
                p = k / (dur * RATE)
                phase += 2 * math.pi * (f0 + sweep * p) / RATE
                env = math.sin(math.pi * p) * (0.7 + 0.3 * math.sin(2 * math.pi * 35 * k / RATE))
                out[s0 + k] += 0.6 * env * math.sin(phase)
            t += dur + rng.uniform(0.03, 0.09)
        t += rng.uniform(0.6, 2.2)
    return normalize(out, 0.45)


VOWELS = [(700, 1200), (400, 2000), (300, 900), (500, 1500), (600, 1700)]


def chatter(sec=10, voices=6):
    """Unintelligible crowd murmur: additive voiced syllables shaped by vowel formants."""
    n = int(sec * RATE)
    out = [0.0] * n
    for _ in range(voices):
        f0_base, i = rng.uniform(100, 230), rng.randrange(int(0.5 * RATE))
        while i < n:
            dur = int(rng.uniform(0.11, 0.26) * RATE)
            f1, f2 = rng.choice(VOWELS)
            f0 = f0_base * rng.uniform(0.9, 1.15)
            harmonics = [(h, math.exp(-((h * f0 - f1) / 250) ** 2) + 0.6 * math.exp(-((h * f0 - f2) / 350) ** 2))
                         for h in range(1, int(2500 / f0))]
            harmonics = [(h, g) for h, g in harmonics if g > 0.05]
            for k in range(min(dur, n - i)):
                env = math.sin(math.pi * k / dur)
                s = sum(g * math.sin(2 * math.pi * h * f0 * k / RATE) for h, g in harmonics)
                out[i + k] += env * s
            i += dur + (int(rng.uniform(0.25, 0.9) * RATE) if rng.random() < 0.25 else int(0.02 * RATE))
    bed = lowpass(noise(n), 500)
    return normalize([o + 0.8 * b for o, b in zip(lowpass(out, 1800), normalize(bed, max(abs(x) for x in out) * 0.15))], 0.45)


def footstep():
    n = int(0.16 * RATE)
    burst = lowpass(noise(n), 900)
    return normalize([burst[k] * math.exp(-k / (0.025 * RATE)) + 0.6 * math.sin(2 * math.pi * 85 * k / RATE) * math.exp(-k / (0.03 * RATE))
                      for k in range(n)], 0.6)


def pickup():
    n = int(0.55 * RATE)
    out = []
    for k in range(n):
        t = k / RATE
        f = 1046.5 if t < 0.11 else 1568.0
        env = math.exp(-(t if t < 0.11 else t - 0.11) * 9)
        out.append(env * (math.sin(2 * math.pi * f * t) + 0.25 * math.sin(4 * math.pi * f * t)))
    return normalize(out, 0.5)


if __name__ == "__main__":
    fade = int(1.0 * RATE)
    for name, fn in [("wind", wind), ("rain", rain), ("birds", birds), ("chatter", chatter)]:
        clip = loop(fn(), fade)
        assert len(clip) > RATE * 5, name
        write(os.path.join(OUT, "ambience", name + ".wav"), clip)
    write(os.path.join(OUT, "sfx", "footstep.wav"), footstep())
    write(os.path.join(OUT, "sfx", "pickup.wav"), pickup())
