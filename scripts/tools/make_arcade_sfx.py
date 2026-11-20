"""Arcade-style pickup and explosion sounds, synthesized (no samples, no licences to track).

    python3 scripts/tools/make_arcade_sfx.py [out_dir]      (needs numpy)

Writes 16-bit mono 44.1 kHz WAV files into assets/audio/sfx/arcade/. WAV, not MP3: these are
short one-shots, and MP3 adds about 25 ms of silence at the start, which makes a pickup feel late.
The file names are the contract with AudioManager.gd (PICKUP_SFX and EXPLOSION_SFX there).
Every sound is seeded, so a re-run gives the same bytes.

Style rules, so new sounds fit the set:
  - pickups are pitched square/triangle notes, bright, under half a second, always rising
  - explosions are "held" noise (each random value is repeated for a growing number of
    samples, the classic console explosion) over a falling sine thump
  - nothing is longer than it needs to be: small 0.3 s, medium 0.55 s, large 0.9 s, boss 2.4 s
"""
import os
import sys
import wave

import numpy as np

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/audio/sfx/arcade"

NOTE = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def hz(name):
    """'E6' -> frequency."""
    pitch, octave = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((NOTE[pitch] - 9) / 12 + (octave - 4))


def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def phase(freq):
    return 2 * np.pi * np.cumsum(freq) / SR


def square(freq, duty=0.5):
    p = (phase(freq) / (2 * np.pi)) % 1.0
    return np.where(p < duty, 1.0, -1.0)


def triangle(freq):
    p = (phase(freq) / (2 * np.pi)) % 1.0
    return 4 * np.abs(p - 0.5) - 1.0


def sine(freq):
    return np.sin(phase(freq))


def decay(n, rate, attack=0.004):
    t = np.arange(n) / SR
    return np.minimum(1.0, t / attack) * np.exp(-rate * t)


def fade_out(sig, secs=0.012):
    n = min(len(sig), int(SR * secs))
    out = sig.copy()
    out[-n:] *= np.linspace(1.0, 0.0, n)
    return out


def note(name_or_hz, dur, wave_fn=square, rate=9.0, duty=0.5, vibrato=0.0):
    f0 = hz(name_or_hz) if isinstance(name_or_hz, str) else float(name_or_hz)
    t = t_axis(dur)
    freq = f0 * (1.0 + vibrato * np.sin(2 * np.pi * 14 * t))
    body = wave_fn(freq, duty) if wave_fn is square else wave_fn(freq)
    return body * decay(len(t), rate)


def seq(notes, **kw):
    """notes: [(name, dur), ...] played one after another."""
    return np.concatenate([note(n, d, **kw) for n, d in notes])


def mix(*parts):
    """parts: (signal, start_seconds, gain)."""
    n = max(int(SR * start) + len(sig) for sig, start, _ in parts)
    out = np.zeros(n)
    for sig, start, gain in parts:
        i = int(SR * start)
        out[i:i + len(sig)] += sig * gain
    return out


def lowpass(sig, cutoff):
    a = 1.0 - np.exp(-2 * np.pi * cutoff / SR)
    out = np.empty_like(sig)
    acc = 0.0
    for i, x in enumerate(sig):
        acc += a * (x - acc)
        out[i] = acc
    return out


def held_noise(dur, hold_start, hold_end, rng):
    """Random values, each repeated for a number of samples that grows from hold_start to hold_end.
    Short holds sound bright and hissy, long holds sound low and crunchy."""
    n = int(SR * dur)
    out = np.empty(n)
    i = 0
    while i < n:
        hold = int(round(hold_start + (hold_end - hold_start) * (i / n) ** 0.7))
        hold = max(1, hold)
        out[i:i + hold] = rng.uniform(-1.0, 1.0)
        i += hold
    return out


def thump(dur, f_start, f_end, rate):
    t = t_axis(dur)
    freq = f_end + (f_start - f_end) * np.exp(-t * 18.0)
    return sine(freq) * decay(len(t), rate, attack=0.002)


def finish(sig, peak=0.9, drive=1.4):
    sig = np.tanh(sig * drive)
    sig = fade_out(sig)
    return sig / (np.max(np.abs(sig)) + 1e-9) * peak


def explosion(seed, dur, hold=(2, 22), thump_hz=(170, 48), noise_rate=9.0, bass=0.9, crackles=0, cutoff=None):
    rng = np.random.default_rng(seed)
    n = held_noise(dur, hold[0], hold[1], rng) * decay(int(SR * dur), noise_rate, attack=0.001)
    parts = [(n, 0.0, 1.0), (thump(min(dur, 0.45), thump_hz[0], thump_hz[1], 11.0), 0.0, bass)]
    for _ in range(crackles):
        start = rng.uniform(0.06, dur * 0.55)
        length = rng.uniform(0.05, 0.12)
        parts.append((held_noise(length, 1, 6, rng) * decay(int(SR * length), 30.0, attack=0.001), start, rng.uniform(0.35, 0.6)))
    sig = mix(*parts)
    if cutoff:
        sig = lowpass(sig, cutoff)
    return finish(sig)


SOUNDS = {}

# ── pickups ──────────────────────────────────────────────────────────────────────────────
# KEY: every pitched sound here is in G major (mostly its pentatonic: G A B D E), because the
# game track (assets/audio/music/basic-bg-music.mp3) is in G major. Anything may overlap anything
# and still sit in the music. The first version was in E major with C major jingles and it
# sounded off against the music. If the music changes key, change the notes here to match.
#
# Coins (20/11, third pass, after Yaniv's "think Subway Surfers"): ONE sound for every coin,
# the first included, and a rich one. coin_bell() is a small metal bell: a fundamental with
# overtones that are deliberately not whole multiples (that is what makes a bell ring like
# metal and not like an organ), every partial doubled a hair out of tune for shimmer, a tiny
# bright click on the attack, and two quiet echoes for a sense of space.
# The streak is nine separate files, coin_step_0 .. coin_step_8, one per note of the climb
# (G5 A5 B5 D6 E6 G6 A6 B6 D7, the pentatonic of the music's key). Separate files, not one
# file sped up: speeding a sample up also shortens it, so high coins would turn into clicks.
BELL_PARTIALS = ((1.0, 1.0, 8.0), (2.0, 0.55, 11.0), (3.01, 0.30, 15.0), (4.17, 0.24, 19.0), (5.43, 0.15, 25.0), (6.79, 0.09, 31.0))


def coin_bell(name_or_hz, dur=0.42, gain_hi=1.0):
    f0 = hz(name_or_hz) if isinstance(name_or_hz, str) else float(name_or_hz)
    t = t_axis(dur)
    body = np.zeros(len(t))
    for mult, gain, rate in BELL_PARTIALS:
        f = f0 * mult
        if f > 15000:
            continue
        g = gain * (gain_hi if mult > 1.5 else 1.0)
        env = np.minimum(1.0, t / 0.002) * np.exp(-rate * t)
        body += g * 0.5 * (np.sin(2 * np.pi * f * 1.0022 * t) + np.sin(2 * np.pi * f * 0.9978 * t)) * env
    rng = np.random.default_rng(int(f0))
    click = rng.uniform(-1, 1, int(SR * 0.007))
    click = (click - lowpass(click, 3500)) * np.linspace(1.0, 0.0, len(click))      # keep only the bright part
    out = mix((body, 0.0, 1.0), (click, 0.0, 0.32))
    # two soft echoes: the "room" that makes it sound expensive
    return mix((out, 0.0, 1.0), (out, 0.072, 0.20), (out, 0.150, 0.09))


COIN_STEPS = ("G5", "A5", "B5", "D6", "E6", "G6", "A6", "B6", "D7")
for _i, _n in enumerate(COIN_STEPS):
    # the higher the note, the less of the very top it needs
    SOUNDS["coin_step_%d" % _i] = finish(coin_bell(_n, gain_hi=1.0 - 0.045 * _i), drive=1.0)
# Big coin: the same bell rolling up a G major chord and ringing on the top note.
SOUNDS["coin_big"] = finish(mix(
    (coin_bell("G5", 0.30), 0.0, 0.8), (coin_bell("B5", 0.30), 0.055, 0.8), (coin_bell("D6", 0.30), 0.11, 0.85),
    (coin_bell("G6", 0.55), 0.165, 1.0), (coin_bell("D7", 0.40, 0.7), 0.22, 0.35)), drive=1.0)

# Weapon power-ups: one identity per weapon, all rising.
SOUNDS["power_phaser"] = finish(mix(
    (seq([("D5", 0.045), ("G5", 0.045), ("B5", 0.045), ("D6", 0.045), ("G6", 0.045), ("B6", 0.20)], rate=7.0, duty=0.25), 0.0, 1.0),
    (sine(np.linspace(900, 2600, int(SR * 0.16))) * decay(int(SR * 0.16), 12.0), 0.24, 0.3)))
_beam_t = t_axis(0.48)
_beam_f = hz("G4") * (4.0 ** (_beam_t / 0.48))          # G4 sliding up two octaves to G6
SOUNDS["power_beam"] = finish(mix(
    (triangle(_beam_f * (1 + 0.03 * np.sin(2 * np.pi * 28 * _beam_t))) * decay(len(_beam_t), 3.5), 0.0, 1.0),
    (sine(_beam_f * 2) * decay(len(_beam_t), 5.0), 0.0, 0.4),
    (note("D7", 0.16, wave_fn=sine, rate=16.0), 0.36, 0.5)), drive=1.1)
SOUNDS["power_missile"] = finish(mix(
    (thump(0.14, 200, 70, 22.0), 0.0, 1.0),
    (held_noise(0.06, 2, 8, np.random.default_rng(7)) * decay(int(SR * 0.06), 40.0, attack=0.001), 0.0, 0.5),
    (seq([("G4", 0.08), ("D5", 0.08), ("G5", 0.24)], rate=6.0, duty=0.5), 0.09, 0.85)))
SOUNDS["power_generic"] = finish(seq(
    [(n, 0.035) for n in ("G4", "A4", "B4", "D5", "E5", "G5", "A5", "B5", "D6", "E6")] + [("G6", 0.18)], rate=6.0, duty=0.5))

SOUNDS["weapon_change"] = finish(mix(
    (note("E5", 0.05, wave_fn=triangle, rate=30.0), 0.0, 1.0),
    (note("A5", 0.11, wave_fn=triangle, rate=18.0), 0.055, 1.0),
    (held_noise(0.012, 1, 2, np.random.default_rng(3)), 0.0, 0.25)), drive=1.0)

# Health: softer voices (sine + triangle), so "repair" never reads as "weapon".
SOUNDS["health_small"] = finish(mix((seq([("D5", 0.08), ("G5", 0.22)], wave_fn=sine, rate=8.0), 0.0, 1.0),
                                    (seq([("D6", 0.08), ("G6", 0.22)], wave_fn=triangle, rate=12.0), 0.0, 0.2)), drive=1.0)
SOUNDS["health_medium"] = finish(mix((seq([("B4", 0.07), ("D5", 0.07), ("G5", 0.26)], wave_fn=sine, rate=7.0), 0.0, 1.0),
                                     (seq([("B5", 0.07), ("D6", 0.07), ("G6", 0.26)], wave_fn=triangle, rate=11.0), 0.0, 0.2)), drive=1.0)
SOUNDS["health_full"] = finish(mix(
    (seq([("G4", 0.07), ("B4", 0.07), ("D5", 0.07), ("G5", 0.42)], wave_fn=sine, rate=4.5, vibrato=0.004), 0.0, 1.0),
    (seq([("G5", 0.07), ("B5", 0.07), ("D6", 0.07), ("G6", 0.42)], wave_fn=triangle, rate=7.0), 0.0, 0.25),
    (note("D6", 0.30, wave_fn=sine, rate=7.0), 0.21, 0.3)), drive=1.0)

SOUNDS["torpedo_ammo"] = finish(mix(
    (thump(0.12, 240, 90, 26.0), 0.0, 1.0),
    (lowpass(held_noise(0.07, 2, 10, np.random.default_rng(11)), 2400) * decay(int(SR * 0.07), 34.0, attack=0.001), 0.0, 0.7),
    (thump(0.10, 300, 130, 30.0), 0.10, 0.8),
    (note("D6", 0.18, wave_fn=sine, rate=16.0), 0.14, 0.45)))

SOUNDS["extra_life"] = finish(seq(
    [("B4", 0.075), ("D5", 0.075), ("B5", 0.075), ("G5", 0.075), ("A5", 0.075), ("D6", 0.30)], rate=6.0, duty=0.5))
SOUNDS["sidekick_join"] = finish(mix(
    (seq([("G4", 0.09), ("B4", 0.09), ("D5", 0.09), ("G5", 0.34)], rate=5.0, duty=0.25), 0.0, 1.0),
    (seq([("B4", 0.09), ("D5", 0.09), ("G5", 0.09), ("B5", 0.34)], rate=5.0, duty=0.5), 0.0, 0.7),
    (seq([("G3", 0.27), ("G3", 0.34)], wave_fn=triangle, rate=3.0), 0.0, 0.6)))

SOUNDS["shop_buy"] = finish(mix(
    (held_noise(0.03, 1, 3, np.random.default_rng(5)) * decay(int(SR * 0.03), 60.0, attack=0.001), 0.0, 0.5),
    (note("G6", 0.09, wave_fn=sine, rate=18.0), 0.02, 0.9),
    (note(hz("G6") * 2.76, 0.09, wave_fn=sine, rate=24.0), 0.02, 0.25),
    (note("D7", 0.40, wave_fn=sine, rate=7.0), 0.10, 1.0),
    (note(hz("D7") * 2.76, 0.30, wave_fn=sine, rate=11.0), 0.10, 0.22),
    (note("G5", 0.30, wave_fn=triangle, rate=9.0), 0.10, 0.3)), drive=1.0)

# Kill combo callouts. combo_up is a G major climb; AudioManager plays it on G, then up a fourth
# (C major), then up a fifth (D major): I, IV, V of the key. combo_max is the return home to G.
SOUNDS["combo_up"] = finish(seq([("G5", 0.045), ("B5", 0.045), ("D6", 0.16)], rate=10.0, duty=0.25), drive=1.0)
SOUNDS["combo_max"] = finish(mix(
    (seq([("G5", 0.05), ("B5", 0.05), ("D6", 0.05), ("G6", 0.05), ("B6", 0.05), ("D7", 0.30)], rate=6.0, duty=0.25), 0.0, 1.0),
    (seq([("G4", 0.10), ("D5", 0.10), ("G5", 0.35)], wave_fn=triangle, rate=5.0), 0.0, 0.6),
    (sine(np.linspace(1200, 3136, int(SR * 0.2))) * decay(int(SR * 0.2), 10.0), 0.26, 0.25)))

# ── explosions ───────────────────────────────────────────────────────────────────────────
SOUNDS["explosion_small_1"] = explosion(101, 0.28, hold=(2, 18), thump_hz=(190, 60), noise_rate=13.0, bass=0.7)
SOUNDS["explosion_small_2"] = explosion(102, 0.32, hold=(3, 26), thump_hz=(160, 52), noise_rate=11.0, bass=0.8)
SOUNDS["explosion_small_3"] = explosion(103, 0.26, hold=(1, 14), thump_hz=(220, 70), noise_rate=15.0, bass=0.6)
SOUNDS["explosion_small_4"] = explosion(104, 0.34, hold=(4, 30), thump_hz=(150, 48), noise_rate=10.0, bass=0.85, crackles=1)
SOUNDS["explosion_medium_1"] = explosion(201, 0.52, hold=(3, 40), thump_hz=(140, 42), noise_rate=7.0, bass=1.0, crackles=1)
SOUNDS["explosion_medium_2"] = explosion(202, 0.58, hold=(4, 52), thump_hz=(120, 38), noise_rate=6.0, bass=1.1, crackles=2)
SOUNDS["explosion_medium_3"] = explosion(203, 0.48, hold=(2, 34), thump_hz=(160, 46), noise_rate=8.0, bass=0.9, crackles=2)
SOUNDS["explosion_large_1"] = explosion(301, 0.90, hold=(4, 70), thump_hz=(110, 32), noise_rate=4.2, bass=1.3, crackles=3)
SOUNDS["explosion_large_2"] = explosion(302, 1.00, hold=(6, 90), thump_hz=(95, 28), noise_rate=3.8, bass=1.4, crackles=4)
SOUNDS["explosion_large_3"] = explosion(303, 0.84, hold=(3, 60), thump_hz=(125, 36), noise_rate=4.8, bass=1.2, crackles=3)

# Asteroids crack rather than boom: dry, short, little bass.
SOUNDS["rock_break_1"] = explosion(401, 0.20, hold=(5, 16), thump_hz=(260, 120), noise_rate=20.0, bass=0.35, crackles=1, cutoff=5200)
SOUNDS["rock_break_2"] = explosion(402, 0.24, hold=(7, 22), thump_hz=(230, 100), noise_rate=17.0, bass=0.4, crackles=2, cutoff=4600)
SOUNDS["rock_break_3"] = explosion(403, 0.18, hold=(4, 12), thump_hz=(300, 140), noise_rate=24.0, bass=0.3, crackles=1, cutoff=6000)

# A boss part tearing off: metal ring over a medium blast.
_clang = sum(note(f, 0.5, wave_fn=sine, rate=r) * g for f, r, g in ((420, 7.0, 1.0), (987, 9.0, 0.6), (1543, 12.0, 0.45), (2310, 16.0, 0.3)))
SOUNDS["part_break"] = finish(mix((explosion(501, 0.5, hold=(3, 36), thump_hz=(150, 44), noise_rate=8.0, bass=0.9), 0.0, 1.0), (_clang, 0.0, 0.45)))

# Boss death: a chain of blasts, then a long falling rumble. One file, played once per boss.
_rng = np.random.default_rng(601)
_boss_parts = [(explosion(610 + i, 0.8, hold=(4, 64), thump_hz=(120, 32), noise_rate=4.6, bass=1.2, crackles=2), start, gain)
               for i, (start, gain) in enumerate(((0.0, 1.0), (0.22, 0.8), (0.47, 0.9), (0.80, 0.85), (1.10, 1.0)))]
_tail = lowpass(held_noise(1.5, 20, 160, _rng), 700) * decay(int(SR * 1.5), 2.6, attack=0.02)
_fall_t = t_axis(1.4)
_fall = sine(90 * np.exp(-_fall_t * 1.1)) * decay(len(_fall_t), 2.2, attack=0.01)
SOUNDS["explosion_boss"] = finish(mix(*_boss_parts, (_tail, 1.0, 1.2), (_fall, 1.05, 0.9)), drive=1.2)


def main():
    os.makedirs(OUT, exist_ok=True)
    total = 0
    for name, sig in sorted(SOUNDS.items()):
        path = os.path.join(OUT, name + ".wav")
        pcm = (np.clip(sig, -1.0, 1.0) * 32767).astype("<i2").tobytes()
        with wave.open(path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm)
        total += len(pcm)
        print(f"{name:20s} {len(sig) / SR:5.2f} s  {len(pcm) // 1024:4d} KB")
    print(f"{len(SOUNDS)} sounds, {total // 1024} KB in {OUT}")


if __name__ == "__main__":
    main()
