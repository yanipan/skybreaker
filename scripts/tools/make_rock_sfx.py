"""Rock feel sounds (27/11, rock feel pass), synthesized with the arcade kit.

    ~/.venvs/qshot/bin/python scripts/tools/make_rock_sfx.py      (needs numpy; scipy optional)

Writes 16-bit mono 44.1 kHz WAV into assets/audio/sfx/rocks/, played by AudioManager:
    rock_tick_1..3    play_rock_tick()       a very quiet dry "tok" on a rock hit (rate-limited)
    rock_crunch_1..3  play_rock_crunch()     a crack stage is crossed (MEDIUM / LARGE rocks)
    rock_step_0..8    play_rock_last_hit()   last hit on a MEDIUM / LARGE rock, a step higher per
                                             rock in a quick streak: G4 A4 B4 D5 E5 G5 A5 B5 D6
and prints the measurement table of make_ui_sfx.py. Seeded: a re-run gives the same bytes.

Rules (CLAUDE.md, docs/AUDIO_PASS.md):
  - pitched notes in G major pentatonic (G A B D E), the key of basic-bg-music.mp3; the streak
    climbs in whole semitones (separate files, not one file sped up, so the top keeps its body)
  - the crunch is unpitched (noise grains), the tick's short stone body sits on a key note
  - phone speakers: under about 25% of the energy below 150 Hz
  - every file normalised to -10 dB phone level (peak capped at -0.9 dBFS); AudioManager's
    ROCK_*_DB volumes set the played level
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
_argv = sys.argv
sys.argv = [_argv[0], os.devnull]           # the kit reads argv[1] as its out dir; we do not run its main()
import make_arcade_sfx as k                 # noqa: E402
sys.argv = _argv
import sfx_measure as ms                    # noqa: E402

SR = k.SR
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "assets/audio/sfx/rocks")
FILE_PHONE_DB = -10.0
PEAK = 10 ** (-0.9 / 20)

coin_bell, mix, lowpass, held_noise, thump, finish, sine, t_axis, hz = (
    k.coin_bell, k.mix, k.lowpass, k.held_noise, k.thump, k.finish, k.sine, k.t_axis, k.hz)


def hipass(sig, cutoff):
    return sig - lowpass(sig, cutoff)


def band(sig, lo, hi):
    return lowpass(sig, hi) - lowpass(sig, lo)


def env_ad(n, attack, rate):
    t = np.arange(n) / SR
    return np.minimum(1.0, t / max(attack, 1e-4)) * np.exp(-rate * t)


def tail(sig, ms_=6):
    n = min(len(sig), int(SR * ms_ / 1000))
    out = sig.copy()
    out[-n:] *= np.linspace(1.0, 0.0, n) ** 2
    return out


def level(sig, target=FILE_PHONE_DB):
    sig = sig - np.mean(sig)
    gain = 10 ** ((target - ms.phone_level(sig)) / 20)
    peak = np.max(np.abs(sig)) * gain
    if peak > PEAK:
        gain *= PEAK / peak
    return sig * gain


def stone(f0, dur, rate):
    """A short stone body: fundamental plus two inharmonic partials that die fast (rock, not bell)."""
    t = t_axis(dur)
    out = np.zeros(len(t))
    for mult, g, r in ((1.0, 1.0, rate), (2.29, 0.35, rate * 1.6), (3.87, 0.15, rate * 2.2)):
        out += g * np.sin(2 * np.pi * f0 * mult * t) * env_ad(len(t), 0.0006, r)
    return out


S = {}

# ── tick: 45 ms, a click and a damped stone "tok" on B5 / D6 / E6 ──────────────────────────
for i, (name, seed) in enumerate((("B5", 11), ("D6", 12), ("E6", 13)), start=1):
    r = np.random.default_rng(seed)
    click = hipass(r.uniform(-1, 1, int(SR * 0.004)), 2500) * np.linspace(1, 0, int(SR * 0.004)) ** 2
    knock = band(r.uniform(-1, 1, int(SR * 0.03)), 700, 2600) * env_ad(int(SR * 0.03), 0.0005, 160.0)
    sig = mix((stone(hz(name), 0.045, 95.0), 0.0, 1.0), (knock, 0.0, 0.55), (click, 0.0, 0.35))
    S["rock_tick_%d" % i] = tail(finish(sig, drive=1.3)[:int(SR * 0.045)])

# ── crunch: 0.2 s of grit, a low knock, a few grains; no pitch ─────────────────────────────
for i, seed in enumerate((21, 22, 23), start=1):
    r = np.random.default_rng(seed)
    dur = (0.19, 0.21, 0.18)[i - 1]
    n = int(SR * dur)
    grit = band(held_noise(dur, 3, 10, r), 450, 2600) * env_ad(n, 0.0008, 19.0)
    grains = []
    for _ in range(6):
        g = band(r.uniform(-1, 1, int(SR * r.uniform(0.006, 0.018))), 800, r.uniform(2400, 3600))
        grains.append((g * env_ad(len(g), 0.0004, 120.0), r.uniform(0.0, 0.11), r.uniform(0.35, 0.8)))
    crack = hipass(r.uniform(-1, 1, int(SR * 0.006)), 2200) * np.linspace(1, 0, int(SR * 0.006))
    S["rock_crunch_%d" % i] = tail(finish(mix((grit, 0.0, 1.3), (thump(0.09, 460, 210, 34.0), 0.0, 0.55),
                                              (crack, 0.0, 0.7), *grains), drive=1.6))

# ── last hit: a hard clack and a stone-marimba note, one file per step of the climb ───────
ROCK_STEPS = ("G4", "A4", "B4", "D5", "E5", "G5", "A5", "B5", "D6")
for i, name in enumerate(ROCK_STEPS):
    r = np.random.default_rng(40 + i)
    f0 = hz(name)
    t = t_axis(0.40)
    tone = (np.sin(2 * np.pi * f0 * t) * env_ad(len(t), 0.001, 11.0)
            + 0.28 * np.sin(2 * np.pi * f0 * 4.0 * t) * env_ad(len(t), 0.0008, 30.0)
            + 0.10 * np.sin(2 * np.pi * f0 * 9.97 * t) * env_ad(len(t), 0.0005, 60.0))
    clack = band(r.uniform(-1, 1, int(SR * 0.025)), 1200, 5000) * env_ad(int(SR * 0.025), 0.0003, 140.0)
    click = hipass(r.uniform(-1, 1, int(SR * 0.004)), 3000) * np.linspace(1, 0, int(SR * 0.004)) ** 2
    sig = mix((tone, 0.0, 1.0), (clack, 0.0, 0.7), (click, 0.0, 0.4),
              (coin_bell(name, 0.3, gain_hi=0.25), 0.0, 0.12))
    sig = mix((sig, 0.0, 1.0), (sig, 0.06, 0.14))      # one short echo
    S["rock_step_%d" % i] = tail(finish(sig, drive=1.1), 12)

PITCHED = {"rock_tick_1": "B5", "rock_tick_2": "D6", "rock_tick_3": "E6",
           **{"rock_step_%d" % i: n for i, n in enumerate(ROCK_STEPS)}}


def main():
    os.makedirs(OUT, exist_ok=True)
    print(f"{'file':24s} {'dur s':>6s} {'peak':>6s} {'rms':>6s} {'phone':>6s} {'<150':>5s} {'2-5k':>5s} {'>6k':>5s}  note")
    bad = 0
    for name, sig in sorted(S.items()):
        sig = level(sig)
        ms.write_wav(os.path.join(OUT, name + ".wav"), sig)
        d = ms.describe(sig)
        note = "unpitched"
        if name in PITCHED:
            f, nm, cents, pc = ms.pitch(sig)
            ok = pc in ms.G_PENTA and abs(cents) <= 20 and nm[:-1] == PITCHED[name][:-1]
            bad += 0 if ok else 1
            note = f"{nm} {cents:+.0f}c {'ok' if ok else 'WRONG NOTE (want ' + PITCHED[name] + ')'}"
        if d["lt150"] > 0.25:
            bad += 1
            note += "  TOO MUCH BASS"
        print(f"{'rocks/' + name:24s} {d['dur']:6.3f} {d['peak_db']:6.1f} {d['rms_db']:6.1f} {d['phone_db']:6.1f} "
              f"{d['lt150'] * 100:4.0f}% {d['b2_5k'] * 100:4.0f}% {d['gt6k'] * 100:4.0f}%  {note}")
    print(f"{len(S)} files, {bad} problems")
    return bad


if __name__ == "__main__":
    sys.exit(1 if main() else 0)
