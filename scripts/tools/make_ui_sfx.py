"""Interface, moment and weapon sounds for the 27/11 sound pass, synthesized with the arcade kit.

    python3 scripts/tools/make_ui_sfx.py            (needs numpy; scipy optional)

Writes 16-bit mono 44.1 kHz WAV into
    assets/audio/sfx/ui/       AudioManager.ui(name)      (ui_click.wav is also SbKit's button click)
    assets/audio/sfx/events/   AudioManager.event(name)
    assets/audio/sfx/weapons/  replacements mapped in AudioManager (missile_launch.wav)
and prints a measurement table (duration, peak, RMS, phone level, energy < 150 Hz / 2-5 kHz / > 6 kHz,
strongest note and cents). Seeded: a re-run gives the same bytes.

Rules (CLAUDE.md, docs/AUDIO_PASS.md):
  - every pitched note is in G major pentatonic (G A B D E), the key of basic-bg-music.mp3
  - anything that climbs moves in whole semitones (countdown G4 B4 D5 then G5)
  - UI taps under 120 ms; nothing harsh: no fundamental above D7, 2-5 kHz share kept low
  - phone speakers: under about 25% of the energy below 150 Hz
  - LEVELS: each file is normalised to the same phone level (FILE_PHONE_DB, peak capped at -0.9 dBFS);
    the class level is then set by the volume in AudioManager's tables, so a class stays within 3 dB
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
_argv = sys.argv
sys.argv = [_argv[0], os.devnull]           # the kit reads argv[1] as its out dir; we do not run its main()
import make_arcade_sfx as k                 # noqa: E402  (the synth kit: coin_bell, lead, warm, space, ...)
sys.argv = _argv
import sfx_measure as ms                    # noqa: E402

SR = k.SR
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = {"ui": os.path.join(ROOT, "assets/audio/sfx/ui"),
       "events": os.path.join(ROOT, "assets/audio/sfx/events"),
       "weapons": os.path.join(ROOT, "assets/audio/sfx/weapons")}
FILE_PHONE_DB = -10.0
PEAK = 10 ** (-0.9 / 20)

coin_bell, lead, warm, space, riser, mix, run = k.coin_bell, k.lead, k.warm, k.space, k.riser, k.mix, k.run
lowpass, held_noise, thump, finish, sine, triangle, t_axis, decay, hz = (
    k.lowpass, k.held_noise, k.thump, k.finish, k.sine, k.triangle, k.t_axis, k.decay, k.hz)


def hipass(sig, cutoff):
    return sig - lowpass(sig, cutoff)


def band(sig, lo, hi):
    return lowpass(sig, hi) - lowpass(sig, lo)


def env_ad(n, attack, rate):
    t = np.arange(n) / SR
    return np.minimum(1.0, t / max(attack, 1e-4)) * np.exp(-rate * t)


def soft(name, dur, rate=30.0):
    """Gentle UI voice: triangle + a quiet bell on top, short and round. No square edges."""
    return mix((k.note(name, dur, wave_fn=triangle, rate=rate), 0.0, 0.8),
               (coin_bell(name, dur, gain_hi=0.25), 0.0, 0.45))


def tail(sig, ms=8):
    n = min(len(sig), int(SR * ms / 1000))
    out = sig.copy()
    out[-n:] *= np.linspace(1.0, 0.0, n) ** 2
    return out


def trim_to(sig, secs):
    return tail(sig[:int(SR * secs)])


def dc_free(sig):
    return sig - np.mean(sig)


def level(sig, target=FILE_PHONE_DB):
    """Scale to the phone-level target, never past the peak cap."""
    sig = dc_free(sig)
    gain = 10 ** ((target - ms.phone_level(sig)) / 20)
    peak = np.max(np.abs(sig)) * gain
    if peak > PEAK:
        gain *= PEAK / peak
    return sig * gain


S = {}      # (folder, name) -> signal

# ── UI (all taps under 120 ms) ─────────────────────────────────────────────────────────────
S["ui", "ui_click"] = trim_to(finish(mix((soft("D6", 0.09, rate=48.0), 0.0, 1.0),
                                         (hipass(held_noise(0.006, 1, 2, np.random.default_rng(31)), 3000), 0.0, 0.10)), drive=1.0), 0.09)
S["ui", "ui_back"] = trim_to(finish(run(soft, [("D6", 0.045), ("A5", 0.07)], ring=0.07, rate=40.0), drive=1.0), 0.115)
S["ui", "ui_open"] = trim_to(finish(run(soft, [("G5", 0.045), ("D6", 0.07)], ring=0.07, rate=40.0), drive=1.0), 0.115)
S["ui", "ui_close"] = trim_to(finish(run(soft, [("B5", 0.045), ("E5", 0.07)], ring=0.07, rate=42.0), drive=1.0), 0.115)
S["ui", "ui_toggle_on"] = trim_to(finish(run(soft, [("B5", 0.04), ("E6", 0.075)], ring=0.075, rate=40.0), drive=1.0), 0.115)
S["ui", "ui_toggle_off"] = trim_to(finish(run(soft, [("E6", 0.04), ("B5", 0.075)], ring=0.075, rate=46.0), drive=1.0), 0.115)
S["ui", "ui_count_tick"] = trim_to(finish(coin_bell("G5", 0.06, gain_hi=0.35), drive=1.0), 0.06)


def bonk(name, dur):
    """Round, low 'nope' note: triangle under a lowpassed pulse, a little pitch dip. Not a buzzer."""
    t = t_axis(dur)
    f = np.full(len(t), hz(name))
    body = triangle(f) * 0.8 + lowpass(k.square(f, 0.5), 1400) * 0.35
    return body * env_ad(len(t), 0.004, 14.0)


S["ui", "ui_error"] = finish(space(mix((bonk("A4", 0.09), 0.0, 1.0), (bonk("A4", 0.12), 0.10, 0.9)),
                                   taps=((0.05, 0.12),)), drive=1.0)
S["ui", "ui_cannot_afford"] = finish(space(mix((bonk("E5", 0.10), 0.0, 0.9), (bonk("B4", 0.16), 0.09, 1.0)),
                                           taps=((0.05, 0.12),)), drive=1.0)
S["ui", "ui_maxed"] = finish(space(run(coin_bell, [("E6", 0.05), ("G6", 0.05), ("B6", 0.22)], ring=0.24, gain_hi=0.35),
                                   taps=((0.07, 0.18), (0.14, 0.08))), drive=1.0)
S["ui", "ui_reward"] = finish(space(mix(
    (run(coin_bell, [("G5", 0.06), ("B5", 0.06), ("D6", 0.06), ("G6", 0.40)], ring=0.42, gain_hi=0.6), 0.0, 1.0),
    (run(lead, [("G5", 0.06), ("B5", 0.06), ("D6", 0.06), ("G6", 0.30)], rate=8.0, duty=0.5), 0.0, 0.28),
    (warm("G4", 0.6, rate=4.0), 0.0, 0.35), (warm("D5", 0.6, rate=4.0), 0.0, 0.25))), drive=1.0)
S["ui", "ui_new_badge"] = finish(space(mix(
    (riser(0.16, 41), 0.0, 0.07),
    (run(coin_bell, [("D6", 0.07), ("G6", 0.07), ("B6", 0.07), ("D7", 0.36)], ring=0.38, gain_hi=0.35), 0.12, 1.0),
    (warm("G5", 0.5, rate=5.0), 0.12, 0.3)), taps=((0.09, 0.2), (0.18, 0.1))), drive=1.0)
S["ui", "ui_coach_show"] = finish(space(mix((warm("B5", 0.22, rate=12.0), 0.0, 0.8),
                                            (coin_bell("E6", 0.22, gain_hi=0.3), 0.05, 0.55))), drive=1.0)

# ── hits (must cut through gunfire) ──────────────────────────────────────────────────────
_r = np.random.default_rng(51)
_spark = band(held_noise(0.08, 1, 2, _r), 2500, 7000) * env_ad(int(SR * 0.08), 0.0005, 45.0)
S["events", "shield_hit"] = finish(space(mix(
    (coin_bell("B5", 0.26, gain_hi=0.55), 0.0, 1.0), (coin_bell("E6", 0.20, gain_hi=0.4), 0.012, 0.55),
    (_spark, 0.0, 0.35), (sine(np.full(int(SR * 0.12), hz("B4"))) * env_ad(int(SR * 0.12), 0.002, 30.0), 0.0, 0.4)),
    taps=((0.05, 0.16),)), drive=1.2)

_shards = []
_r = np.random.default_rng(52)
for i in range(9):
    b = band(_r.uniform(-1, 1, int(SR * _r.uniform(0.015, 0.04))), 2200, 6000)
    _shards.append((b * env_ad(len(b), 0.0005, 70.0), _r.uniform(0.0, 0.22), _r.uniform(0.25, 0.5)))
S["events", "shield_break"] = finish(space(mix(
    (band(_r.uniform(-1, 1, int(SR * 0.05)), 1500, 6500) * env_ad(int(SR * 0.05), 0.0005, 50.0), 0.0, 0.9),
    *_shards,
    (run(coin_bell, [("D6", 0.07), ("B5", 0.07), ("G5", 0.34)], ring=0.34, gain_hi=0.5), 0.02, 1.0),
    (run(warm, [("D5", 0.07), ("B4", 0.07), ("G4", 0.30)], ring=0.3), 0.02, 0.35)),
    taps=((0.07, 0.2), (0.15, 0.1))), drive=1.25)

_r = np.random.default_rng(53)
_crunch = band(held_noise(0.22, 2, 9, _r), 700, 3200) * env_ad(int(SR * 0.22), 0.001, 16.0)
_clang = sum(k.note(f, 0.2, wave_fn=sine, rate=r) * g for f, r, g in ((610, 22.0, 1.0), (1371, 28.0, 0.5), (2093, 34.0, 0.3)))
S["events", "hull_hit"] = finish(mix((_crunch, 0.0, 1.4), (thump(0.16, 520, 180, 22.0), 0.0, 0.9),
                                     (_clang, 0.004, 0.35), (hipass(_r.uniform(-1, 1, int(SR * 0.01)), 2500) *
                                                             np.linspace(1, 0, int(SR * 0.01)), 0.0, 0.8)), drive=1.8)
S["events", "low_hull_on"] = finish(space(mix((soft("D5", 0.13, rate=16.0), 0.0, 1.0), (soft("D5", 0.16, rate=14.0), 0.19, 0.85),
                                              (soft("A4", 0.13, rate=16.0), 0.0, 0.35), (soft("A4", 0.16, rate=14.0), 0.19, 0.3))), drive=1.0)

# ── countdown: G4 B4 D5, then GO on G5 (whole-semitone steps 4, 3, 5) ──────────────────────
def count_blip(name):
    return finish(space(mix((lead(name, 0.16, rate=14.0, duty=0.5), 0.0, 0.5), (coin_bell(name, 0.18, gain_hi=0.4), 0.0, 1.0),
                            (warm(name, 0.18, rate=12.0), 0.0, 0.5)), taps=((0.06, 0.14),)), drive=1.0)


S["events", "countdown_3"] = count_blip("G4")
S["events", "countdown_2"] = count_blip("B4")
S["events", "countdown_1"] = count_blip("D5")
S["events", "countdown_go"] = finish(space(mix(
    (coin_bell("G5", 0.45, gain_hi=0.5), 0.0, 1.0), (coin_bell("B5", 0.40, gain_hi=0.4), 0.0, 0.45),
    (coin_bell("D6", 0.40, gain_hi=0.35), 0.0, 0.4), (lead("G5", 0.30, rate=8.0, duty=0.5), 0.0, 0.4),
    (warm("G5", 0.45, rate=6.0), 0.0, 0.5), (riser(0.08, 61), 0.0, 0.05)), taps=((0.08, 0.2), (0.16, 0.1))), drive=1.0)

# ── big moments ─────────────────────────────────────────────────────────────────────────
_bt = t_axis(1.5)
_glide = hz("D4") * (hz("G4") / hz("D4")) ** np.clip((_bt - 0.9) / 0.5, 0, 1)      # holds D4, slides up to G4
_r = np.random.default_rng(71)
_swell = band(_r.uniform(-1, 1, len(_bt)), 500, 4000) * (np.linspace(0, 1, len(_bt)) ** 2.5)
_power = sum(lead(n, 0.9, rate=2.5, duty=0.5) * g for n, g in (("G3", 0.6), ("D4", 0.5), ("G4", 0.45)))
S["events", "boss_arrive"] = finish(k.room(mix(
    (np.tanh(2.0 * sum(triangle(_glide * d) for d in (1.0, 1.006, 0.994)) / 3) * np.minimum(1, _bt / 0.4), 0.0, 0.45),
    (_swell, 0.0, 0.35),
    (_power, 1.45, 0.55), (thump(0.4, 260, 90, 7.0), 1.45, 0.7),
    (coin_bell("G5", 0.6, gain_hi=0.4), 1.45, 0.35), (coin_bell("D6", 0.5, gain_hi=0.3), 1.5, 0.25)), wet=0.25, tail=0.35), drive=1.3)

_r = np.random.default_rng(72)
S["events", "boss_phase"] = finish(k.room(mix(
    (band(_r.uniform(-1, 1, int(SR * 0.5)), 900, 6000) * env_ad(int(SR * 0.5), 0.001, 9.0), 0.0, 0.5),
    (thump(0.3, 300, 110, 10.0), 0.0, 0.8),
    (sum(lead(n, 0.55, rate=5.0, duty=0.5) * g for n, g in (("D4", 0.6), ("A4", 0.5), ("D5", 0.45))), 0.0, 0.6),
    (sum(lead(n, 0.5, rate=4.0, duty=0.5) * g for n, g in (("E4", 0.6), ("B4", 0.5), ("E5", 0.45))), 0.23, 0.65),
    (coin_bell("E6", 0.4, gain_hi=0.3), 0.23, 0.3)), wet=0.22, tail=0.3), drive=1.4)

BEAT = 60.0 / 129.995                       # the music's tempo; jingles land on its eighth notes
E8 = BEAT / 2
_sc = [("G5", E8), ("B5", E8), ("D6", E8), ("G6", E8 * 1.5), ("E6", E8 * 0.5), ("G6", E8 * 4)]
S["events", "sector_clear"] = finish(space(mix(
    (run(coin_bell, _sc, ring=0.45, gain_hi=0.5), 0.0, 1.0),
    (run(lead, _sc, rate=6.0, duty=0.5), 0.0, 0.35),
    (warm("G4", 1.2, rate=2.5), 0.0, 0.35), (warm("D5", 1.2, rate=2.5), E8 * 2, 0.25))), drive=1.0)

_wt = t_axis(1.1)
_wf = hz("G4") * 4.0 ** np.clip(_wt / 0.85, 0, 1)                  # G4 -> G6 over 0.85 s, then rings on G6
_r = np.random.default_rng(73)
_wn = _r.uniform(-1, 1, len(_wt))
_wn = band(_wn, 700, 5000) * np.sin(np.pi * np.clip(_wt / 1.0, 0, 1)) ** 2
S["events", "warp"] = finish(space(mix(
    (sum(triangle(_wf * d) for d in (1.0, 1.007, 0.993)) / 3 * np.minimum(1, _wt / 0.05) * np.exp(-_wt * 1.2), 0.0, 0.5),
    (_wn, 0.0, 0.4),
    (coin_bell("G6", 0.5, gain_hi=0.3), 0.85, 0.5), (coin_bell("D6", 0.5, gain_hi=0.3), 0.85, 0.4)),
    taps=((0.09, 0.2), (0.18, 0.1))), drive=1.0)

S["events", "death"] = finish(space(mix(
    (run(warm, [("D5", 0.16), ("B4", 0.16), ("A4", 0.16), ("G4", 0.55)], ring=0.6, rate=3.5), 0.0, 1.0),
    (run(coin_bell, [("D6", 0.16), ("B5", 0.16), ("A5", 0.16), ("G5", 0.5)], ring=0.5, gain_hi=0.3), 0.0, 0.35)),
    taps=((0.12, 0.22), (0.24, 0.1))), drive=1.0)

_go = [("D5", BEAT), ("B4", BEAT), ("G4", BEAT), ("A4", E8 * 3), ("B4", E8), ("G4", BEAT * 3)]
S["events", "game_over"] = finish(space(mix(
    (run(warm, _go, ring=0.9, rate=2.6), 0.0, 1.0),
    (run(coin_bell, [(n.replace("4", "5"), d) for n, d in _go], ring=0.6, gain_hi=0.25), 0.0, 0.3),
    (warm("G3", BEAT * 6, rate=0.9), 0.0, 0.3), (warm("D4", BEAT * 6, rate=0.9), 0.0, 0.2)),
    taps=((0.14, 0.22), (0.28, 0.1))), drive=1.0)

_nb = [("G5", E8 * 0.5), ("G5", E8 * 0.5), ("B5", E8), ("D6", E8), ("G6", E8 * 1.5), ("E6", E8 * 0.5), ("G6", E8 * 4)]
S["events", "new_best"] = finish(space(mix(
    (run(coin_bell, _nb, ring=0.5, gain_hi=0.5), 0.0, 1.0),
    (run(lead, _nb, rate=5.0, duty=0.5), 0.0, 0.45),
    (run(lead, [(n.replace("5", "4").replace("6", "5"), d) for n, d in _nb], rate=5.0, duty=0.25), 0.0, 0.25),
    (warm("G4", 1.6, rate=2.0), E8 * 3, 0.35), (riser(0.2, 81), 0.0, 0.05)), taps=((0.09, 0.22), (0.18, 0.11))), drive=1.0)

_vi = [("G4", E8), ("B4", E8), ("D5", E8), ("G5", E8 * 2), ("D5", E8), ("G5", E8), ("B5", E8 * 2),
       ("A5", E8), ("B5", E8), ("D6", E8 * 2), ("E6", E8), ("D6", E8), ("G6", E8 * 6)]
_r = np.random.default_rng(91)
_glit = [(coin_bell(("G6", "B6", "D7", "E6")[_r.integers(0, 4)], 0.3, gain_hi=0.3), 2.0 + _r.uniform(0, 0.8), _r.uniform(0.06, 0.12)) for _ in range(7)]
S["events", "victory"] = finish(space(mix(
    (run(coin_bell, _vi, ring=0.5, gain_hi=0.45), 0.0, 1.0),
    (run(lead, _vi, rate=4.0, duty=0.5), 0.0, 0.4),
    (warm("G3", 3.2, rate=0.8), 0.0, 0.3), (warm("D4", 3.2, rate=0.8), 0.0, 0.22), (warm("B4", 1.6, rate=1.2), E8 * 13, 0.2),
    *_glit), taps=((0.11, 0.22), (0.22, 0.12))), drive=1.0)

# ── weapons ─────────────────────────────────────────────────────────────────────────────
# Missile launch (replaces missilelaunch.mp3: 3 s at full scale, 2.8-5.2 times a second): a 0.3 s
# whoosh. Noise through a falling band, a soft low "fft" and a tiny ignition click. No pitch.
_r = np.random.default_rng(101)
_mt = t_axis(0.3)
_mn = _r.uniform(-1, 1, len(_mt))
_hiwoosh = k.sweep_lowpass(_mn, 6500, 1200, 9.0) - lowpass(_mn, 500)
S["weapons", "missile_launch"] = trim_to(finish(mix(
    (_hiwoosh * env_ad(len(_mt), 0.012, 9.0), 0.0, 1.6),
    (thump(0.12, 380, 160, 26.0), 0.0, 0.35),
    (hipass(_r.uniform(-1, 1, int(SR * 0.004)), 3000), 0.0, 0.25)), drive=1.2), 0.3)

# Which files are pitched (checked by SfxTest) and the class of each, for the table below.
PITCHED = {"ui_click", "ui_back", "ui_open", "ui_close", "ui_toggle_on", "ui_toggle_off", "ui_count_tick", "ui_error",
           "ui_cannot_afford", "ui_maxed", "ui_reward", "ui_new_badge", "ui_coach_show", "shield_hit", "shield_break",
           "low_hull_on", "countdown_3", "countdown_2", "countdown_1", "countdown_go", "boss_arrive", "boss_phase",
           "sector_clear", "warp", "death", "game_over", "new_best", "victory"}


def main():
    for d in OUT.values():
        os.makedirs(d, exist_ok=True)
    print(f"{'file':28s} {'dur s':>6s} {'peak':>6s} {'rms':>6s} {'phone':>6s} {'<150':>5s} {'2-5k':>5s} {'>6k':>5s}  note")
    bad = 0
    for (folder, name), sig in sorted(S.items()):
        sig = level(sig)
        S[folder, name] = sig
        ms.write_wav(os.path.join(OUT[folder], name + ".wav"), sig)
        d = ms.describe(sig)
        note = ""
        if name in PITCHED:
            f, nm, cents, pc = ms.pitch(sig)
            ok = pc in ms.G_PENTA and abs(cents) <= 20
            bad += 0 if ok else 1
            note = f"{nm} {cents:+.0f}c {'ok' if ok else 'OUT OF KEY'}"
        if d["lt150"] > 0.25:
            bad += 1
            note += "  TOO MUCH BASS"
        print(f"{folder + '/' + name:28s} {d['dur']:6.3f} {d['peak_db']:6.1f} {d['rms_db']:6.1f} {d['phone_db']:6.1f} "
              f"{d['lt150'] * 100:4.0f}% {d['b2_5k'] * 100:4.0f}% {d['gt6k'] * 100:4.0f}%  {note}")
    print(f"{len(S)} files, {bad} problems")
    return bad


if __name__ == "__main__":
    sys.exit(1 if main() else 0)
