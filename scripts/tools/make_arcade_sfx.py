"""Arcade-style pickup and explosion sounds, synthesized (no samples, no licences to track).

    python3 scripts/tools/make_arcade_sfx.py [out_dir]      (needs numpy)

Writes 16-bit mono 44.1 kHz WAV files into assets/audio/sfx/arcade/. WAV, not MP3: these are
short one-shots, and MP3 adds about 25 ms of silence at the start, which makes a pickup feel late.
The file names are the contract with AudioManager.gd (PICKUP_SFX and EXPLOSION_SFX there).
Every sound is seeded, so a re-run gives the same bytes.

Style rules, so new sounds fit the set:
  - pickups are pitched square/triangle notes, bright, under half a second, always rising
  - explosions are layered (crack, falling boom, noise that darkens, debris, a short room);
    see explosion(). Not the stepped "console" noise of the first version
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


def sweep_lowpass(sig, c_start, c_end, k):
    """Low-pass whose cutoff falls from c_start to c_end (Hz) at rate k: bright, then dark."""
    t = np.arange(len(sig)) / SR
    a = 1.0 - np.exp(-2 * np.pi * (c_end + (c_start - c_end) * np.exp(-k * t)) / SR)
    out = np.empty_like(sig)
    acc = acc2 = 0.0
    for i in range(len(sig)):
        acc += a[i] * (sig[i] - acc)
        acc2 += a[i] * (acc - acc2)          # second pass: a steeper, smoother filter
        out[i] = acc2
    return out


def room(sig, wet=0.22, tail=0.32, damp=2200):
    """A small room: four feedback echoes of unrelated lengths, darkened, mixed under the sound."""
    n = len(sig) + int(SR * tail)
    dry = np.zeros(n)
    dry[:len(sig)] = sig
    acc = np.zeros(n)
    for ms, fb in ((29.7, 0.52), (37.1, 0.48), (41.1, 0.45), (43.7, 0.42)):
        d = int(SR * ms / 1000)
        buf = dry.copy()
        for i in range(d, n):
            buf[i] += fb * buf[i - d]
        acc += buf
    return dry + wet * lowpass(acc / 4.0, damp)


def explosion(seed, dur, boom_hz=(170, 45), boom=1.0, bright=9000, dark=350, darken=9.0, noise=1.0,
              crack=0.8, zap=0.0, crackles=3, sparkle=0, double=0.0, wet=0.22, drive=1.7):
    """Modern arcade blast (20/11, second pass; the first used stepped "console" noise and
    sounded cheap next to the bell coin). Layers, in the order you hear them:
      crack    a few milliseconds of bright noise: the hit
      zap      optional falling tone: the arcade "pew" inside small pops
      boom     a sine that drops in pitch, pushed into saturation for weight
      noise    white noise through a filter that closes: fire that starts bright and goes dark
      crackles short mid-range bursts at random moments: debris
      sparkle  a few very quiet bell notes from the music's key: glitter on the big ones
      double   a second, lower boom a moment later: ka-BOOM
      room     a short echo so it sits in a space
    """
    rng = np.random.default_rng(seed)
    n = int(SR * dur)
    t = np.arange(n) / SR
    parts = []
    hit = rng.uniform(-1, 1, int(SR * 0.012))
    hit = (hit - lowpass(hit, 2500)) * np.linspace(1.0, 0.0, len(hit)) ** 2
    parts.append((hit, 0.0, crack * 2.2))
    if zap > 0.0:
        zt = t_axis(0.13)
        parts.append((triangle(1300.0 * np.exp(-zt * 22.0) + 110.0) * decay(len(zt), 20.0, attack=0.001), 0.0, zap))
    # PHONE SPEAKERS play almost nothing under 200 Hz. The first version of this function put
    # 65 to 85% of its energy down there: huge on headphones, a soft puff on a phone. So the
    # boom starts high (about 2.4x its nominal pitch) and falls through the audible range, it
    # is driven hard so it has overtones, and it sits UNDER the noise, not on top of it.
    bt = t_axis(min(dur, 0.55))
    boom_sig = np.tanh(4.0 * sine(boom_hz[1] * 1.6 + (boom_hz[0] * 2.4 - boom_hz[1] * 1.6) * np.exp(-bt * 13.0))) * decay(len(bt), 9.0, attack=0.001)
    parts.append((boom_sig, 0.0, boom * 0.5))
    if double > 0.0:
        dt = t_axis(min(dur, 0.6))
        second = np.tanh(4.0 * sine(boom_hz[1] * 1.3 + (boom_hz[0] * 1.7 - boom_hz[1] * 1.3) * np.exp(-dt * 10.0))) * decay(len(dt), 6.0, attack=0.003)
        parts.append((second, 0.09 + rng.uniform(0.0, 0.03), double * 0.5))
    fire = sweep_lowpass(rng.uniform(-1, 1, n), bright, dark, darken) * np.minimum(1.0, t / 0.001) * np.exp(-t * (4.2 / dur))
    parts.append((fire, 0.0, noise * 4.0))
    # The body: noise kept to 250..1800 Hz, where a phone is loudest and a blast has its "chest"
    raw = rng.uniform(-1, 1, n)
    body = (lowpass(raw, 1800) - lowpass(raw, 250)) * np.minimum(1.0, t / 0.001) * np.exp(-t * (5.5 / dur))
    parts.append((body, 0.0, noise * 3.2))
    for _ in range(crackles):
        start = rng.uniform(0.04, dur * 0.6)
        length = rng.uniform(0.02, 0.06)
        burst = rng.uniform(-1, 1, int(SR * length))
        burst = (lowpass(burst, rng.uniform(2500, 5500)) - lowpass(burst, 700)) * decay(len(burst), 60.0, attack=0.0005)
        parts.append((burst, start, rng.uniform(0.5, 1.0)))
    for _ in range(sparkle):
        name = ("G6", "A6", "B6", "D7", "E7")[rng.integers(0, 5)]
        parts.append((coin_bell(name, 0.22, gain_hi=0.6), rng.uniform(0.08, dur * 0.7), rng.uniform(0.05, 0.09)))
    sig = np.tanh(mix(*parts) * drive)
    return finish(room(sig, wet=wet, tail=min(0.4, dur * 0.6)), drive=1.0)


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

# ── the rest of the pickups, rebuilt rich (20/11, after the bell coin landed) ────────────
# Same recipe that made the coin work: more than one layer per note, every layer doubled a
# hair out of tune, a bright attack, and a little echo. Three voices cover everything:
#   coin_bell()  the metal bell (above): sparkle and "you got something"
#   lead()       a fat synth lead: two detuned pulse waves over a triangle an octave down
#   warm()       sine and soft bell together: repairs, anything gentle
def lead(name, dur, rate=7.0, duty=0.25, detune=0.006):
    f0 = hz(name) if isinstance(name, str) else float(name)
    n = len(t_axis(dur))
    up, down, sub = np.full(n, f0 * (1 + detune)), np.full(n, f0 * (1 - detune)), np.full(n, f0 * 0.5)
    body = 0.5 * (square(up, duty) + square(down, duty)) + 0.4 * triangle(sub)
    return lowpass(body, 5200) * decay(n, rate)


def warm(name, dur, rate=6.0):
    return mix((note(name, dur, wave_fn=sine, rate=rate, vibrato=0.003), 0.0, 1.0),
               (coin_bell(name, dur, gain_hi=0.45), 0.0, 0.5))


def run(voice, notes, ring=None, **kw):
    """notes: [(name, gap_to_next), ...]. Each note starts when the one before it has had its
    gap and rings for `ring` seconds (default: its own gap), so bells overlap like real ones."""
    parts, at = [], 0.0
    for name, gap in notes:
        parts.append((voice(name, ring if ring else gap, **kw), at, 1.0))
        at += gap
    return mix(*parts)


def space(sig, taps=((0.072, 0.20), (0.150, 0.09))):
    return mix((sig, 0.0, 1.0), *[(sig, d, g) for d, g in taps])


def riser(dur, rng_seed):
    """Bright hiss that swells: the breath before a power-up lands."""
    n = held_noise(dur, 1, 2, np.random.default_rng(rng_seed))
    n = n - lowpass(n, 4000)
    return n * np.linspace(0.0, 1.0, len(n)) ** 2


# Weapon power-ups: one identity per weapon, all rising.
_ph = [("D5", 0.045), ("G5", 0.045), ("B5", 0.045), ("D6", 0.045), ("G6", 0.045), ("B6", 0.26)]
SOUNDS["power_phaser"] = finish(space(mix(
    (run(lead, _ph, rate=7.0), 0.0, 1.0),
    (run(coin_bell, [("G6", 0.045), ("B6", 0.30)], ring=0.34, gain_hi=0.8), 0.18, 0.55),
    (sine(np.linspace(900, 2600, int(SR * 0.16))) * decay(int(SR * 0.16), 12.0), 0.24, 0.22),
    (riser(0.2, 21), 0.0, 0.10))))
_beam_t = t_axis(0.48)
_beam_f = hz("G4") * (4.0 ** (_beam_t / 0.48))          # G4 sliding up two octaves to G6
_beam = sum(triangle(_beam_f * d * (1 + 0.03 * np.sin(2 * np.pi * 28 * _beam_t))) for d in (1.0, 1.007, 0.993)) / 3.0
SOUNDS["power_beam"] = finish(space(mix(
    (_beam * decay(len(_beam_t), 3.5), 0.0, 1.0),
    (sine(_beam_f * 2) * decay(len(_beam_t), 5.0), 0.0, 0.35),
    (riser(0.44, 22), 0.0, 0.16),
    (coin_bell("G6", 0.40, gain_hi=0.8), 0.40, 0.7), (coin_bell("D7", 0.34, gain_hi=0.6), 0.44, 0.4)),
    taps=((0.09, 0.22), (0.18, 0.11))), drive=1.1)
SOUNDS["power_missile"] = finish(space(mix(
    (thump(0.14, 200, 70, 22.0), 0.0, 1.0),
    (held_noise(0.06, 2, 8, np.random.default_rng(7)) * decay(int(SR * 0.06), 40.0, attack=0.001), 0.0, 0.5),
    (run(lead, [("G4", 0.08), ("D5", 0.08), ("G5", 0.26)], rate=6.0, duty=0.5), 0.09, 0.85),
    (run(lead, [("D5", 0.08), ("G5", 0.08), ("D6", 0.26)], rate=7.0, duty=0.25), 0.09, 0.4),
    (coin_bell("G5", 0.36, gain_hi=0.7), 0.25, 0.5))))
_gen = [(n, 0.035) for n in ("G4", "A4", "B4", "D5", "E5", "G5", "A5", "B5", "D6", "E6")] + [("G6", 0.24)]
SOUNDS["power_generic"] = finish(space(mix(
    (run(lead, _gen, rate=6.0, duty=0.5), 0.0, 1.0),
    (run(coin_bell, [("G5", 0.07), ("B5", 0.07), ("D6", 0.07), ("G6", 0.30)], ring=0.34, gain_hi=0.8), 0.14, 0.5))))

SOUNDS["weapon_change"] = finish(space(mix(
    (coin_bell("E5", 0.12, gain_hi=0.8), 0.0, 0.9),
    (coin_bell("A5", 0.22, gain_hi=0.8), 0.055, 1.0),
    (held_noise(0.012, 1, 2, np.random.default_rng(3)), 0.0, 0.2)), taps=((0.06, 0.14),)), drive=1.0)

# Health: the warm voice, longer echoes, so "repair" never reads as "weapon".
_heal_space = ((0.11, 0.25), (0.22, 0.12))
SOUNDS["health_small"] = finish(space(run(warm, [("D5", 0.08), ("G5", 0.26)], ring=0.34), taps=_heal_space), drive=1.0)
SOUNDS["health_medium"] = finish(space(run(warm, [("B4", 0.07), ("D5", 0.07), ("G5", 0.30)], ring=0.36), taps=_heal_space), drive=1.0)
SOUNDS["health_full"] = finish(space(mix(
    (run(warm, [("G4", 0.07), ("B4", 0.07), ("D5", 0.07), ("G5", 0.46)], ring=0.5, rate=4.5), 0.0, 1.0),
    (run(coin_bell, [("G5", 0.07), ("B5", 0.07), ("D6", 0.07), ("G6", 0.40)], ring=0.42, gain_hi=0.6), 0.0, 0.4),
    (coin_bell("D7", 0.36, gain_hi=0.4), 0.30, 0.22)), taps=_heal_space), drive=1.0)

SOUNDS["torpedo_ammo"] = finish(space(mix(
    (thump(0.12, 240, 90, 26.0), 0.0, 1.0),
    (lowpass(held_noise(0.07, 2, 10, np.random.default_rng(11)), 2400) * decay(int(SR * 0.07), 34.0, attack=0.001), 0.0, 0.7),
    (thump(0.10, 300, 130, 30.0), 0.10, 0.8),
    (coin_bell("D6", 0.30, gain_hi=0.8), 0.14, 0.6))))

_life = [("B4", 0.075), ("D5", 0.075), ("B5", 0.075), ("G5", 0.075), ("A5", 0.075), ("D6", 0.36)]
SOUNDS["extra_life"] = finish(space(mix(
    (run(coin_bell, _life, ring=0.36), 0.0, 1.0),
    (run(lead, _life, rate=7.0, duty=0.5), 0.0, 0.45))))
SOUNDS["sidekick_join"] = finish(space(mix(
    (run(lead, [("G4", 0.09), ("B4", 0.09), ("D5", 0.09), ("G5", 0.38)], rate=5.0, duty=0.25), 0.0, 1.0),
    (run(lead, [("B4", 0.09), ("D5", 0.09), ("G5", 0.09), ("B5", 0.38)], rate=5.0, duty=0.5), 0.0, 0.7),
    (seq([("G3", 0.27), ("G3", 0.38)], wave_fn=triangle, rate=3.0), 0.0, 0.6),
    (coin_bell("D6", 0.42), 0.27, 0.5), (coin_bell("G6", 0.42, gain_hi=0.7), 0.31, 0.4))))

SOUNDS["shop_buy"] = finish(space(mix(
    (held_noise(0.03, 1, 3, np.random.default_rng(5)) * decay(int(SR * 0.03), 60.0, attack=0.001), 0.0, 0.45),
    (coin_bell("G6", 0.20), 0.02, 0.9),
    (coin_bell("D7", 0.46, gain_hi=0.8), 0.10, 1.0),
    (coin_bell("B6", 0.40, gain_hi=0.8), 0.10, 0.5),
    (coin_bell("G5", 0.40, gain_hi=0.5), 0.10, 0.35),
    (run(coin_bell, [("D7", 0.05), ("G7", 0.05), ("D7", 0.05), ("G7", 0.12)], ring=0.12, gain_hi=0.5), 0.24, 0.16))), drive=1.0)

# Kill combo callouts. combo_up is a G major climb; AudioManager plays it on G, then up a fourth
# (C major), then up a fifth (D major): I, IV, V of the key. combo_max is the return home to G.
_cu = [("G5", 0.045), ("B5", 0.045), ("D6", 0.22)]
SOUNDS["combo_up"] = finish(space(mix((run(coin_bell, _cu, ring=0.26), 0.0, 1.0), (run(lead, _cu, rate=10.0), 0.0, 0.5))), drive=1.0)
_cm = [("G5", 0.05), ("B5", 0.05), ("D6", 0.05), ("G6", 0.05), ("B6", 0.05), ("D7", 0.36)]
SOUNDS["combo_max"] = finish(space(mix(
    (run(coin_bell, _cm, ring=0.40), 0.0, 1.0),
    (run(lead, _cm, rate=6.0), 0.0, 0.6),
    (seq([("G4", 0.10), ("D5", 0.10), ("G5", 0.38)], wave_fn=triangle, rate=5.0), 0.0, 0.55),
    (riser(0.25, 23), 0.0, 0.14),
    (sine(np.linspace(1200, 3136, int(SR * 0.2))) * decay(int(SR * 0.2), 10.0), 0.26, 0.18)), taps=((0.09, 0.22), (0.18, 0.11))))

# ── explosions ───────────────────────────────────────────────────────────────────────────
# Small: a tight pop with the arcade zap in it. Medium: a real blast. Large: ka-BOOM with glitter.
SOUNDS["explosion_small_1"] = explosion(101, 0.26, boom_hz=(210, 70), boom=0.8, bright=9000, darken=16.0, zap=0.35, crackles=1, wet=0.16)
SOUNDS["explosion_small_2"] = explosion(102, 0.30, boom_hz=(180, 60), boom=0.9, bright=7000, darken=13.0, zap=0.25, crackles=2, wet=0.16)
SOUNDS["explosion_small_3"] = explosion(103, 0.24, boom_hz=(240, 80), boom=0.7, bright=11000, darken=18.0, zap=0.45, crackles=1, wet=0.14)
SOUNDS["explosion_small_4"] = explosion(104, 0.32, boom_hz=(170, 55), boom=1.0, bright=8000, darken=12.0, zap=0.2, crackles=3, wet=0.18)
SOUNDS["explosion_medium_1"] = explosion(201, 0.50, boom_hz=(150, 45), boom=1.1, bright=9000, darken=9.0, zap=0.15, crackles=4, sparkle=1, wet=0.22)
SOUNDS["explosion_medium_2"] = explosion(202, 0.56, boom_hz=(130, 40), boom=1.2, bright=7500, darken=8.0, crackles=5, sparkle=2, double=0.5, wet=0.24)
SOUNDS["explosion_medium_3"] = explosion(203, 0.46, boom_hz=(165, 50), boom=1.0, bright=10000, darken=10.0, zap=0.2, crackles=5, sparkle=1, wet=0.2)
SOUNDS["explosion_large_1"] = explosion(301, 0.85, boom_hz=(120, 34), boom=1.3, bright=8500, darken=5.5, crackles=7, sparkle=3, double=0.8, wet=0.28)
SOUNDS["explosion_large_2"] = explosion(302, 0.95, boom_hz=(105, 30), boom=1.4, bright=7000, darken=4.8, crackles=8, sparkle=4, double=0.9, wet=0.3)
SOUNDS["explosion_large_3"] = explosion(303, 0.80, boom_hz=(135, 38), boom=1.2, bright=10000, darken=6.2, crackles=7, sparkle=3, double=0.7, wet=0.26)

# Asteroids crack rather than boom: dry, bright, full of debris, hardly any bass, no glitter.
SOUNDS["rock_break_1"] = explosion(401, 0.20, boom_hz=(260, 120), boom=0.3, bright=6000, dark=900, darken=20.0, crack=1.1, crackles=5, wet=0.1)
SOUNDS["rock_break_2"] = explosion(402, 0.24, boom_hz=(230, 100), boom=0.35, bright=5200, dark=800, darken=17.0, crack=1.1, crackles=6, wet=0.1)
SOUNDS["rock_break_3"] = explosion(403, 0.18, boom_hz=(300, 140), boom=0.25, bright=7000, dark=1000, darken=24.0, crack=1.2, crackles=4, wet=0.08)

# A boss part tearing off: metal ring over a medium blast.
_clang = sum(note(f, 0.5, wave_fn=sine, rate=r) * g for f, r, g in ((420, 7.0, 1.0), (987, 9.0, 0.6), (1543, 12.0, 0.45), (2310, 16.0, 0.3)))
SOUNDS["part_break"] = finish(mix((explosion(501, 0.5, boom_hz=(150, 44), boom=1.0, crackles=5, double=0.4), 0.0, 1.0),
                                  (space(_clang, taps=((0.06, 0.3), (0.13, 0.15))), 0.0, 0.45)))

# Boss death: a chain of big blasts, a deep falling rumble, then glitter raining down.
_rng = np.random.default_rng(601)
_boss_parts = [(explosion(610 + i, 0.8, boom_hz=(125, 32), boom=1.3, crackles=6, sparkle=2, double=0.7, wet=0.2), start, gain)
               for i, (start, gain) in enumerate(((0.0, 1.0), (0.22, 0.8), (0.47, 0.9), (0.80, 0.85), (1.10, 1.0)))]
_tail = sweep_lowpass(_rng.uniform(-1, 1, int(SR * 1.5)), 3200, 400, 2.2) * decay(int(SR * 1.5), 2.4, attack=0.02)
_fall_t = t_axis(1.4)
_fall = np.tanh(3.5 * sine(60 + 200 * np.exp(-_fall_t * 1.6))) * decay(len(_fall_t), 2.2, attack=0.01)   # audible on a phone, see explosion()
_glitter = [(coin_bell(("G6", "A6", "B6", "D7", "E7")[_rng.integers(0, 5)], 0.3, gain_hi=0.6), _rng.uniform(1.2, 2.3), _rng.uniform(0.05, 0.1)) for _ in range(9)]
SOUNDS["explosion_boss"] = finish(room(mix(*_boss_parts, (_tail, 1.0, 3.2), (_fall, 1.05, 0.55), *_glitter), wet=0.25, tail=0.4), drive=1.15)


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
