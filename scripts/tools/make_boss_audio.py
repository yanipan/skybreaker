"""Boss music and boss sound effects (27/11, reel bosses brief section 4). Synthesized, seeded, no samples.

    ~/.venvs/qshot/bin/python scripts/tools/make_boss_audio.py      (numpy + scipy, ffmpeg with libmp3lame)

Plan: docs/quality/REEL_BOSSES_BRIEF.md section 4. Rules: docs/AUDIO_PASS.md.

Music (assets/audio/music/), same key family and tempo as basic-bg-music.mp3 (G major, 129.995 BPM):
  boss_intro.wav     2 bars, stereo WAV, starts on its first downbeat (sample 0), ends exactly on the
                     bar line where boss_a's bar 1 starts. Tom fill + riser that lands on the roar.
  boss_a.mp3         16 bars, E-centred G major pentatonic, power chords E5 G5 A5 D5, half-time drums.
  boss_b.mp3         16 bars, enraged: same chords and bar grid, eighth hats, eighth bass, lead an
                     octave up, the coin-bell motif G5 D6 E6 once every 4 bars.
  boss_defeated.wav  jingle, about 2.8 s, stereo WAV: G4 B4 D5 G5 quarters, E5 G5 A5 B5 D6, G6 bell.
  Loop layout = bg_music_b.mp3: 0.25 s pre-roll, 16 bars, 0.45 s tail. The loops are rendered on a
  circular buffer (every tail wraps round), so the pre-roll is the end of bar 16 and the tail is the
  start of bar 1: content at file time t equals content at t + 16 bars. First downbeat 0.25 s.
  A bar line k is at PRE + k * BAR; boss_a and boss_b share it, so they swap on any bar line.
  Bar line k (in samples) = round(k * BAR * 44100), the same rounding the main track grid uses.

SFX (assets/audio/sfx/boss/), 16-bit mono 44.1 kHz WAV, each normalised to -10 dB phone level with the
peak capped at -0.9 dBFS (as make_ui_sfx.py); the class level is set by the volume the caller passes
(SUGGESTED_VOLUME_DB below, printed in the table and written to docs/audio_preview/boss/README.md).

Also writes docs/audio_preview/boss/: README.md (measurements), MP3 previews at the suggested level,
and boss_flow_demo.wav (main track, warning, steps, intro, roar, boss_a, boss_b, kill, jingle, main).
Existing files (part_break, boss_arrive, boss_phase, explosion_boss, the main track) are only read.
"""
import os
import subprocess
import sys
import wave

import numpy as np
from scipy.ndimage import maximum_filter1d, uniform_filter1d
from scipy.signal import butter, lfilter, sosfilt, sosfiltfilt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
_argv = sys.argv
sys.argv = [_argv[0], os.devnull]           # the kit reads argv[1] as its out dir; we do not run its main()
import make_arcade_sfx as k                 # noqa: E402  (coin_bell: the shared band voice)
sys.argv = _argv
import sfx_measure as ms                    # noqa: E402

SR = 44100
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
MUSIC = os.path.join(ROOT, "assets/audio/music")
SFX = os.path.join(ROOT, "assets/audio/sfx/boss")
PREVIEW = os.path.join(ROOT, "docs/audio_preview/boss")
MAIN = os.path.join(MUSIC, "basic-bg-music.mp3")
B_SECTION = os.path.join(MUSIC, "bg_music_b.mp3")
EXPLOSION_BOSS = os.path.join(ROOT, "assets/audio/sfx/arcade/explosion_boss.wav")

BPM = 129.995
BAR = 240.0 / BPM
BEAT = BAR / 4
E8 = BEAT / 2
DOWNBEAT0 = 0.0115                          # first downbeat of basic-bg-music.mp3
PRE, POST = 0.25, 0.45                      # same layout as bg_music_b.mp3
BARS = 16
TARGET_RMS_DB = -13.6                       # main track body (AUDIO_PASS)
LOW_SHARE_MAX = 0.20                        # rule is 25%, keep a margin
PEAK = 10 ** (-0.9 / 20)
FILE_PHONE_DB = -10.0
MUSIC_TARGET_DB = -8.0                      # AudioManager.MUSIC_TARGET_DB, for the demo mix
ROAR_CRASH_AT = 1.2                         # boss_roar: the crash starts here; start the file this early
ROAR_SHORT_CRASH_AT = 0.6


def bar_samp(kbar):
    return int(round(kbar * BAR * SR))


L = bar_samp(BARS)                          # samples in 16 bars


def midi_hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def nm(name):
    """'E3' -> MIDI number."""
    return 12 * (int(name[-1]) + 1) + NOTE[name[0]] + (1 if "#" in name else 0)


# ── small DSP kit (vectorised: lfilter, so long music renders fast) ───────────────────────
def lp1(x, fc):
    """One-pole low-pass, the same filter as make_arcade_sfx.lowpass, through lfilter."""
    a = 1.0 - np.exp(-2 * np.pi * fc / SR)
    return lfilter([a], [1.0, -(1.0 - a)], x)


def lp(x, fc, order=2):
    return sosfilt(butter(order, fc, "lowpass", fs=SR, output="sos"), x)


def hp(x, fc, order=2):
    return sosfilt(butter(order, fc, "highpass", fs=SR, output="sos"), x)


def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], "bandpass", fs=SR, output="sos"), x)


def t_axis(dur):
    return np.arange(int(round(SR * dur))) / SR


def env(n, attack=0.003, rate=8.0, release=0.0):
    t = np.arange(n) / SR
    e = np.minimum(1.0, t / max(attack, 1e-4)) * np.exp(-rate * t)
    if release > 0:
        r = min(n, int(SR * release))
        e[n - r:] *= np.linspace(1.0, 0.0, r) ** 2
    return e


def saw(freq, phase0=0.0):
    """Band-limited saw (polyBLEP); freq is an array (Hz per sample)."""
    dt = np.asarray(freq) / SR
    ph = (phase0 + np.cumsum(dt)) % 1.0
    y = 2.0 * ph - 1.0
    m = ph < dt
    t = ph[m] / dt[m]
    y[m] -= t + t - t * t - 1.0
    m = ph > 1.0 - dt
    t = (ph[m] - 1.0) / dt[m]
    y[m] -= t * t + t + t + 1.0
    return y


def sine(freq, phase0=0.0):
    return np.sin(phase0 + 2 * np.pi * np.cumsum(np.asarray(freq)) / SR)


def tri(freq):
    p = (np.cumsum(np.asarray(freq)) / SR) % 1.0
    return 4 * np.abs(p - 0.5) - 1.0


def const(f, n):
    return np.full(n, float(f))


def place(dst, sig, at_s, gain=1.0, circular=False):
    """Add sig into dst starting at at_s seconds (wraps round when circular)."""
    i = int(round(at_s * SR))
    if circular:
        idx = (i + np.arange(len(sig))) % len(dst)
        np.add.at(dst, idx, sig * gain)
    else:
        if i < 0:
            sig, i = sig[-i:], 0
        e = min(len(dst), i + len(sig))
        if e > i:
            dst[i:e] += sig[:e - i] * gain


def comb(x, d, fb):
    """y[n] = x[n] + fb * y[n - d], computed one block of d samples at a time (O(n))."""
    y = np.array(x, dtype=np.float64)
    for i in range(d, len(y), d):
        e = min(len(y), i + d)
        y[i:e] += fb * y[i - d:e - d]
    return y


def room_fx(x, wet=0.18, circular=False, damp=2600.0):
    """Four feedback combs (as the kit's room()) via lfilter; circular = steady state on a loop."""
    src = np.concatenate([x, x]) if circular else np.concatenate([x, np.zeros(int(0.5 * SR))])
    acc = np.zeros(len(src))
    for ms_, fb in ((29.7, 0.52), (37.1, 0.48), (41.1, 0.45), (43.7, 0.42)):
        d = int(SR * ms_ / 1000)
        acc += comb(src, d, fb)
    out = src + wet * lp1(acc / 4.0, damp)
    return out[len(x):] if circular else out


def delay_fx(x, sec, fb=0.35, wet=0.3, circular=False, damp=3000.0):
    d = int(round(sec * SR))
    src = np.concatenate([x, x]) if circular else np.concatenate([x, np.zeros(int(1.2 * SR))])
    shifted = np.concatenate([np.zeros(d), src[:-d]])
    echo = lp1(comb(shifted, d, fb), damp)
    out = src + wet * echo
    return out[len(x):] if circular else out


def fade(sig, a=0.002, b=0.006):
    out = sig.copy()
    na, nb = min(len(out), int(SR * a)), min(len(out), int(SR * b))
    if na:
        out[:na] *= np.linspace(0, 1, na)
    if nb:
        out[-nb:] *= np.linspace(1, 0, nb) ** 2
    return out


def bell(name, dur, gain_hi=0.5):
    return k.coin_bell(name, dur, gain_hi=gain_hi)


# ── instruments ──────────────────────────────────────────────────────────────────────────
def power_chord(root, dur, mute=False, take=0, drive=4.0):
    """Driven 'guitar': root, fifth and octave, two detuned saws each, distorted as one chord."""
    n = int(round(dur * SR))
    det = (0.0042, 0.0061)[take % 2]
    sig = np.zeros(n)
    for j, iv in enumerate((0, 7, 12)):
        f = midi_hz(root + iv)
        g = (1.0, 0.85, 0.6)[j]
        sig += g * 0.5 * (saw(const(f * (1 + det), n), 0.13 * j + 0.31 * take) +
                          saw(const(f * (1 - det), n), 0.57 * j + 0.11 * take))
    sig = hp(sig, 110.0)
    sig = np.tanh(drive * sig / 2.0)
    sig = lp(sig, 1700.0 if mute else 3300.0)
    sig = sig + 0.35 * bp(sig, 1100.0, 2400.0)                  # a little cabinet "bite"
    e = env(n, 0.002, 22.0 if mute else 1.1, release=0.012 if mute else 0.03)
    return sig * e


def bass(midi, dur, take=0):
    """Driven bass with an octave layer so it still speaks on a phone (E2 itself does not)."""
    n = int(round(dur * SR))
    f = midi_hz(midi)
    body = np.tanh(3.2 * saw(const(f, n), 0.2 * take))
    body = lp(body, 1400.0) + 0.55 * lp(np.tanh(2.0 * saw(const(2 * f, n), 0.4)), 2000.0)
    body = hp(body, 70.0)
    return body * env(n, 0.004, 2.5, release=0.02)


def kick(seed=1):
    n = int(0.32 * SR)
    t = np.arange(n) / SR
    f = 52.0 + 130.0 * np.exp(-t * 28.0)
    body = np.tanh(2.6 * sine(f)) * env(n, 0.001, 11.0)
    r = np.random.default_rng(seed)
    click = hp(r.uniform(-1, 1, n), 2500.0) * env(n, 0.0003, 260.0)
    knock = bp(r.uniform(-1, 1, n), 300.0, 1800.0) * env(n, 0.0005, 90.0)
    return body * 0.9 + click * 0.35 + knock * 0.5


def snare(seed=2, gain_noise=1.0):
    n = int(0.36 * SR)
    r = np.random.default_rng(seed)
    tone = (sine(const(midi_hz(nm("G3")), n)) * 0.8 + sine(const(midi_hz(nm("D4")), n)) * 0.35) * env(n, 0.001, 22.0)
    rattle = bp(r.uniform(-1, 1, n), 1500.0, 8000.0) * env(n, 0.0005, 13.0)
    crack = hp(r.uniform(-1, 1, n), 3000.0) * env(n, 0.0003, 80.0)
    return np.tanh(1.5 * (tone + rattle * 1.3 * gain_noise + crack * 0.6))


def tom(midi, seed=3, dur=0.42):
    """Pitched tom: falls onto its note, driven a little so the harmonics carry on a phone."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f0 = midi_hz(midi)
    f = f0 * (1.0 + 0.45 * np.exp(-t * 30.0))
    body = np.tanh(2.2 * sine(f)) * env(n, 0.001, 7.5)
    r = np.random.default_rng(seed)
    skin = bp(r.uniform(-1, 1, n), 250.0, 2000.0) * env(n, 0.0005, 45.0)
    return body + 0.45 * skin


def hat(seed=4, open_=False):
    n = int((0.32 if open_ else 0.07) * SR)
    r = np.random.default_rng(seed)
    x = hp(r.uniform(-1, 1, n), 7000.0, 4)
    return x * env(n, 0.0005, 9.0 if open_ else 70.0)


def crash(seed=5, dur=1.9):
    n = int(dur * SR)
    r = np.random.default_rng(seed)
    t = np.arange(n) / SR
    wash = lp(hp(r.uniform(-1, 1, n), 3200.0, 2), 11000.0) * env(n, 0.001, 2.4)
    metal = sum(np.sin(2 * np.pi * f * t + r.uniform(0, 6.28)) * env(n, 0.001, rr) * g
                for f, rr, g in ((3121, 5.0, 0.20), (4377, 6.0, 0.16), (5559, 7.0, 0.12), (6871, 8.0, 0.08)))
    return wash + metal


def lead_note(midi, dur, take=0):
    """Slow lead: two detuned pulses + triangle an octave down, delayed vibrato, soft attack."""
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    f0 = midi_hz(midi)
    vib = 1.0 + 0.0035 * np.sin(2 * np.pi * 5.4 * t) * np.clip((t - 0.25) / 0.3, 0, 1)
    f = f0 * vib
    pulse = lambda ff, p: saw(ff, p) - saw(ff, p + 0.3)          # noqa: E731 (pulse = saw - shifted saw)
    sig = 0.5 * (pulse(f * 1.004, 0.0) + pulse(f * 0.996, 0.5)) + 0.35 * tri(f * 0.5)
    sig = lp(np.tanh(1.3 * sig), 3800.0)
    e = np.minimum(1.0, t / 0.035) * np.exp(-0.6 * t)
    r = min(n, int(0.09 * SR))
    e[n - r:] *= np.linspace(1, 0, r) ** 2
    return sig * e


# ── boss loops ───────────────────────────────────────────────────────────────────────────
E5, G5, A5, D5 = nm("E3"), nm("G3"), nm("A3"), nm("D3")     # power chord roots (E3 G3 A3 D3)
PROG = [E5, E5, G5, A5] * 2 + [D5, E5, G5, E5] * 2
# riff rhythms: (start in eighths, length in eighths, muted?)
RIFF_A1 = [(0, 2.6, False), (3, 0.5, True), (3.5, 0.5, True), (4, 1.6, False), (6, 0.5, True), (7, 0.5, True), (7.5, 0.5, True)]
RIFF_A2 = [(0, 3.8, False), (4, 1.8, False), (6, 0.5, True), (7, 0.5, True), (7.5, 0.5, True)]
RIFF_B = [(0, 0.95, False)] + [(x, 0.5, True) for x in (1, 1.5, 2, 2.5, 3, 3.5)] + \
         [(4, 0.95, False)] + [(x, 0.5, True) for x in (5, 5.5, 6, 6.5, 7, 7.5)]
# boss_a lead, bars 9-16 (index 8-15), half notes: (bar, half, note)
LEAD_A = [("A5", "G5"), ("E5", None), ("G5", "A5"), ("B5", None), ("A5", "B5"), ("G5", "E5"), ("G5", "A5"), ("E5", None)]
LEAD_B = [("A6", "G6"), ("E6", None), ("G6", "A6"), ("A6", None), ("A6", "G6"), ("G6", "E6"), ("G6", "A6"), ("E6", None)]
MOTIF = ("G5", "D6", "E6")


def render_loop(enraged):
    """Returns stereo (L, 2) circular 16-bar loop."""
    stems = {s: np.zeros(L) for s in ("gtr_l", "gtr_r", "bass", "kick", "snare", "tom", "hat", "crash", "lead", "bell")}
    for b in range(BARS):
        t0 = b * BAR
        root = PROG[b]
        riff = RIFF_B if enraged else (RIFF_A1 if b < 8 else RIFF_A2)
        for (st, ln, mute) in riff:
            at = t0 + st * E8
            for take, stem, off in ((0, "gtr_l", 0.0), (1, "gtr_r", 0.007)):
                place(stems[stem], power_chord(root, ln * E8, mute, take), at + off, 1.0, True)
        # bass: boss_a root held, octave on beat 4; boss_b straight eighths, octave on the last two
        broot = root - 12
        if enraged:
            for e in range(8):
                place(stems["bass"], bass(broot + (12 if e >= 6 else 0), E8 * 0.92, e), t0 + e * E8, 1.0, True)
        else:
            place(stems["bass"], bass(broot, BEAT * 2.9), t0, 1.0, True)
            place(stems["bass"], bass(broot + 12, BEAT * 0.95, 1), t0 + 3 * BEAT, 1.0, True)
        # drums, half time: snare on beat 3
        kicks = (0, 1.5, 2.75, 3.5) if enraged else (0, 1.5)
        for kb in kicks:
            place(stems["kick"], kick(), t0 + kb * BEAT, 1.0, True)
        place(stems["snare"], snare(10 + b % 3), t0 + 2 * BEAT, 1.0, True)
        if enraged:
            place(stems["snare"], snare(20, 0.6), t0 + 3.75 * BEAT, 0.35, True)
        place(stems["tom"], tom(nm("E3"), 30 + b), t0, 1.0, True)              # footsteps on 1 and 3
        place(stems["tom"], tom(nm("B2"), 40 + b), t0 + 2 * BEAT, 0.9, True)
        if b % 8 == 7:                                                          # phrase-end fill
            for j, tn in enumerate(("G3", "E3", "D3", "B2")):
                place(stems["tom"], tom(nm(tn), 50 + j, 0.3), t0 + 3 * BEAT + j * BEAT / 4, 0.8, True)
        hats = range(8) if enraged else range(4)
        for h in hats:
            at = t0 + (h * E8 if enraged else h * BEAT)
            is_open = enraged and h == 7
            place(stems["hat"], hat(60 + h, is_open), at, (0.9 if h % 2 == 0 else 0.6) if enraged else 0.7, True)
        if b == 8 or (enraged and b == 0):
            place(stems["crash"], crash(70 + b), t0, 1.0, True)
        # lead, bars 9-16
        if b >= 8:
            pair = (LEAD_B if enraged else LEAD_A)[b - 8]
            if pair[1] is None:
                place(stems["lead"], lead_note(nm(pair[0]), BAR * 0.98), t0, 1.0, True)
            else:
                place(stems["lead"], lead_note(nm(pair[0]), BAR * 0.49), t0, 1.0, True)
                place(stems["lead"], lead_note(nm(pair[1]), BAR * 0.49, 1), t0 + 2 * BEAT, 1.0, True)
        # coin-bell motif: boss_b every 4 bars, boss_a every 8 (quieter)
        if (enraged and b % 4 == 3) or (not enraged and b % 8 == 7):
            for j, name in enumerate(MOTIF):
                place(stems["bell"], bell(name, 0.5, 0.45), t0 + (4 + j) * E8, 1.0 if enraged else 0.7, True)
    # stem levels (relative), measured once by ear-free balance: guitars carry, drums punch, lead on top
    g = {"gtr": 0.30, "bass": 0.34, "kick": 0.55, "snare": 0.42, "tom": 0.36, "hat": 0.10 if enraged else 0.08,
         "crash": 0.16, "lead": 0.20 if enraged else 0.22, "bell": 0.20}
    lead = delay_fx(stems["lead"], BEAT * 0.75, fb=0.3, wet=0.28, circular=True)
    bells = delay_fx(stems["bell"], BEAT * 0.75, fb=0.25, wet=0.25, circular=True)
    drums = room_fx(stems["snare"] * g["snare"] + stems["tom"] * g["tom"], wet=0.22, circular=True)
    center = stems["bass"] * g["bass"] + stems["kick"] * g["kick"] + drums
    left = center + stems["gtr_l"] * g["gtr"] + stems["gtr_r"] * g["gtr"] * 0.35 + stems["hat"] * g["hat"] * 0.8 + \
        stems["crash"] * g["crash"] * 1.1 + lead * g["lead"] + bells * g["bell"] * 1.1
    right = center + stems["gtr_r"] * g["gtr"] + stems["gtr_l"] * g["gtr"] * 0.35 + stems["hat"] * g["hat"] * 1.2 + \
        stems["crash"] * g["crash"] * 0.9 + lead * g["lead"] + bells * g["bell"] * 0.9
    return np.stack([left, right], axis=1)


# ── mastering: low band, tonal match, loudness, limiter ────────────────────────────────────
def fft_gain(x, gain_fn):
    """Zero-phase gain per frequency on the whole signal (circular for a loop)."""
    X = np.fft.rfft(x, axis=0)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X * gain_fn(f)[:, None], n=len(x), axis=0)


def low_share(x):
    m = x.mean(1) if x.ndim > 1 else x
    p = np.abs(np.fft.rfft(m - m.mean())) ** 2
    f = np.fft.rfftfreq(len(m), 1 / SR)
    return p[(f >= 20) & (f < 150)].sum() / (p[f >= 20].sum() + 1e-18)


def tame_lows(x, target=LOW_SHARE_MAX):
    """Turn the band under 150 Hz down (smooth shelf 110-190 Hz) until its share is at most target."""
    if low_share(x) <= target:
        return x, 0.0
    lo, hi = 0.0, 1.0
    for _ in range(30):
        g = (lo + hi) / 2

        def fn(f, g=g):
            w = np.clip((f - 110.0) / 80.0, 0, 1)
            return g + (1 - g) * (0.5 - 0.5 * np.cos(np.pi * w))
        y = fft_gain(x, fn)
        if low_share(y) > target:
            hi = g
        else:
            lo = g
    g = lo

    def fn(f, g=g):
        w = np.clip((f - 110.0) / 80.0, 0, 1)
        return g + (1 - g) * (0.5 - 0.5 * np.cos(np.pi * w))
    return fft_gain(x, fn), 20 * np.log10(max(g, 1e-6))


BANDS = [150, 300, 600, 1200, 2500, 5000, 10000, 20000]


def band_profile(x):
    """dB per octave-ish band above 150 Hz, normalised to the total above 150 Hz."""
    m = x.mean(1) if x.ndim > 1 else x
    p = np.abs(np.fft.rfft(m)) ** 2
    f = np.fft.rfftfreq(len(m), 1 / SR)
    tot = p[f >= 150].sum() + 1e-18
    return np.array([10 * np.log10(p[(f >= a) & (f < b)].sum() / tot + 1e-18) for a, b in zip(BANDS, BANDS[1:])])


def tonal_match(x, ref_prof, amount=0.6, limit=6.0):
    """Move the band balance above 150 Hz part of the way toward the main track body (same band)."""
    d = np.clip((ref_prof - band_profile(x)) * amount, -limit, limit)
    centres = np.sqrt(np.array(BANDS[:-1]) * np.array(BANDS[1:]))

    def fn(f):
        lf = np.log(np.clip(f, 150.0, 20000.0))
        return 10 ** (np.interp(lf, np.log(centres), d) / 20) * (f >= 0)
    return fft_gain(x, fn)


def rms_db(x):
    return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)


def limit(x, cap=PEAK, circular=False, look=0.004):
    w = int(look * SR) | 1
    mode = "wrap" if circular else "nearest"
    a = np.max(np.abs(x), axis=1) if x.ndim > 1 else np.abs(x)
    envp = maximum_filter1d(a, size=2 * w + 1, mode=mode)
    g = np.minimum(1.0, cap / np.maximum(envp, 1e-9))
    g = uniform_filter1d(g, size=w, mode=mode)
    y = x * (g[:, None] if x.ndim > 1 else g)
    return np.clip(y, -cap, cap)


def master(x, ref_prof, target_rms, circular):
    x = x - x.mean(0)
    x, low_cut = tame_lows(x)
    x = tonal_match(x, ref_prof)
    x, low_cut2 = tame_lows(x)
    for _ in range(10):                      # the limiter costs a little RMS; converge on the target
        x = x * 10 ** ((target_rms - rms_db(x)) / 20)
        x = limit(x, PEAK * 0.93, circular)
    return x, low_cut + low_cut2


# ── intro (2 bars) and defeated jingle ────────────────────────────────────────────────────
def render_intro():
    n = bar_samp(2)
    gl, gr, dr, rs = np.zeros(n), np.zeros(n), np.zeros(n), np.zeros(n)
    # bar 1: one held E5 chord and footsteps on every beat; bar 2: tom fill, snare roll, riser
    place(gl, power_chord(E5, BAR * 0.95, False, 0), 0.0)
    place(gr, power_chord(E5, BAR * 0.95, False, 1), 0.007)
    place(dr, kick(), 0.0, 0.55 / 0.36)
    place(dr, crash(71, 1.6), 0.0, 0.16 / 0.36)
    for bt in range(4):
        place(dr, tom(nm("E3") if bt % 2 == 0 else nm("B2"), 80 + bt), bt * BEAT, 1.0)
    fill = ["E3", "E3", "D3", "D3", "B2", "B2", "D3", "E3", "G3", "E3", "G3", "A3", "B3", "A3", "B3", "B3"]
    for j, tn in enumerate(fill):
        at = BAR + j * BEAT / 4
        gain = 0.55 + 0.45 * j / 15
        place(dr, tom(nm(tn), 90 + j, 0.28), at, gain)
    for j in range(16):
        place(dr, snare(100 + j, 0.8), BAR + 2 * BEAT + j * BEAT / 8, (0.15 + 0.5 * j / 15) * 0.42 / 0.36)
    # chugs on the last beat of bar 2 under the fill
    for j in range(4):
        for take, buf, off in ((0, gl, 0.0), (1, gr, 0.007)):
            place(buf, power_chord(E5, BEAT / 4 * 0.9, True, take), BAR + 3 * BEAT + j * BEAT / 4 + off)
    # riser: noise opening up plus a rising E (E3 to E4) over both bars, cut on the bar line
    t = np.arange(n) / SR
    r = np.random.default_rng(111)
    nz = r.uniform(-1, 1, n)
    rise = (t / t[-1]) ** 2.2
    nz = hp(nz, 1500.0) * rise
    f = midi_hz(nm("E3")) * 2 ** (np.clip(t / t[-1], 0, 1) ** 1.5)
    tone = np.tanh(1.8 * saw(f)) * rise
    rs = nz * 0.08 + lp(tone, 2500.0) * 0.07
    drums = room_fx(dr * 0.36, wet=0.22)[:n]
    left = drums + gl * 0.30 + gr * 0.105 + rs
    right = drums + gr * 0.30 + gl * 0.105 + rs * 0.95
    out = np.stack([left, right], axis=1)
    out[-int(0.004 * SR):] *= np.linspace(1, 0, int(0.004 * SR))[:, None]
    return out


def render_defeated():
    """G4 B4 D5 G5 (quarter notes at 130 BPM), E5 G5 A5 B5 D6 (sixteenths), G6 bell, about 2.8 s."""
    s16 = BEAT / 4
    seq = [("G4", BEAT), ("B4", BEAT), ("D5", BEAT), ("G5", BEAT)] + [(x, s16) for x in ("E5", "G5", "A5", "B5", "D6")]
    n = int(2.8 * SR)
    mel_b, mel_l, gl, gr, dr = (np.zeros(n) for _ in range(5))
    at = 0.0
    for name, d in seq:
        place(mel_b, bell(name, 0.5 if d > s16 else 0.3, 0.5), at)
        place(mel_l, lead_note(nm(name), d * 0.95), at)
        at += d
    res = at                                                         # G6 resolve
    place(mel_b, bell("G6", 2.8 - res, 0.45), res, 1.4)
    place(mel_b, bell("D6", 2.8 - res, 0.35), res + 0.012, 0.5)
    # the band under it: G5 power chord on 1, A5 on the run, G5 ringing under the bell
    for take, buf, off in ((0, gl, 0.0), (1, gr, 0.007)):
        place(buf, power_chord(G5, BEAT * 3.9, True, take) * 0.6, off)
        place(buf, power_chord(A5, s16 * 4.8, True, take), 4 * BEAT + off)
        place(buf, power_chord(G5, 2.8 - res, False, take), res + off)
    place(dr, kick(), 0.0)
    place(dr, crash(72, 1.6), 0.0, 0.4)
    place(dr, snare(120), 2 * BEAT, 0.8)
    place(dr, kick(), res)
    place(dr, crash(73, 2.8 - res), res, 0.5)
    mel = delay_fx(mel_b * 0.5 + mel_l * 0.16, BEAT * 0.75, fb=0.25, wet=0.22)[:n]
    drums = room_fx(dr * 0.4, wet=0.2)[:n]
    left = mel * 1.05 + gl * 0.22 + gr * 0.08 + drums
    right = mel * 0.95 + gr * 0.22 + gl * 0.08 + drums
    out = np.stack([left, right], axis=1)
    out[-int(0.25 * SR):] *= np.linspace(1, 0, int(0.25 * SR))[:, None] ** 2
    return out


# ── sound effects ────────────────────────────────────────────────────────────────────────
def growl(f_root, dur, seed):
    """Roar body: detuned driven saws on root + fifth, vowel formants, a rough 31 Hz flutter."""
    n = len(f_root)
    t = np.arange(n) / SR
    r = np.random.default_rng(seed)
    fifth = f_root * 2 ** (7 / 12)
    x = np.zeros(n)
    for d in (1.0, 1.007, 0.993):
        x += 0.8 * saw(f_root * d, r.uniform()) + 1.0 * saw(fifth * d, r.uniform())
    x = np.tanh(2.2 * x / 3.0)
    vowel = bp(x, 550, 900) * 1.2 + bp(x, 1100, 1500) * 0.6 + lp(x, 700) * 0.9
    flutter = 1.0 - 0.28 * (0.5 + 0.5 * np.sin(2 * np.pi * 31 * t))
    breath = bp(r.uniform(-1, 1, n), 400, 2600) * 0.35
    return (vowel + breath) * flutter


def roar(hold, slide, total, crash_at, seed):
    n = int(total * SR)
    t = np.arange(n) / SR
    span = np.clip((t - hold) / slide, 0, 1)
    span = 0.5 - 0.5 * np.cos(np.pi * span)
    f = midi_hz(nm("E3")) * 2 ** (-2 / 12 * span)                 # E3 down a whole step to D3
    body = growl(f, total, seed)
    e = np.minimum(1, t / 0.07) * np.exp(-0.25 * t)
    e[t > crash_at - 0.05] *= np.clip((crash_at - t[t > crash_at - 0.05]) / 0.05, 0, 1)
    out_n = int((crash_at + 0.8) * SR)
    out = np.zeros(out_n)
    place(out, body[:min(n, out_n)] * e[:min(n, out_n)], 0.0)
    place(out, crash(seed + 1, 0.8) * 0.55, crash_at)
    place(out, kick(seed + 2) * 0.7, crash_at)
    place(out, power_chord(E5, 0.75, False, 0) * 0.45, crash_at)
    return k.room(out, wet=0.2, tail=0.25) if False else room_fx(out, wet=0.2)[:out_n + int(0.2 * SR)]


S = {}          # name -> (signal, played class dB, intended test note, [(note, t0, t1)] segment checks)


def add(name, sig, played, test_note, segs=()):
    S[name] = (fade(sig), played, test_note, list(segs))


# warning siren: A4 / D5, 0.35 s each, 3 cycles, over an unpitched 150-400 Hz rumble
def _siren():
    tone_n = int(0.35 * SR)
    seq = []
    for c in range(3):
        for name, g in (("A4", 0.85), ("D5", 1.0)):
            f = const(midi_hz(nm(name)), tone_n)
            v = 0.55 * (saw(f * 1.003) + saw(f * 0.997)) * 0.5 + 0.6 * tri(f)
            v = lp(np.tanh(1.6 * v), 3000.0)
            seq.append(v * env(tone_n, 0.006, 0.6, release=0.012) * g)
    tones = np.concatenate(seq)
    n = len(tones)
    r = np.random.default_rng(201)
    rumble = bp(r.uniform(-1, 1, n), 150, 400, 3)
    tt = np.arange(n) / SR
    rumble *= np.minimum(1, tt / 0.15) * np.clip((tt[-1] - tt) / 0.3, 0, 1)
    return tones * 0.8 + rumble * 0.9


add("boss_warning", _siren(), -10.0, "D5", [("A4", 0.05, 0.30), ("D5", 0.40, 0.65)])


def _step(seed):
    n = int(0.25 * SR)
    t = np.arange(n) / SR
    g2 = midi_hz(nm("G2"))
    body = np.tanh(2.0 * sine(g2 * (1 + 0.5 * np.exp(-t * 35)))) * env(n, 0.001, 14.0) * 0.45
    h1 = sine(const(midi_hz(nm("G3")), n)) * env(n, 0.001, 13.0)
    h2 = sine(const(midi_hz(nm("D4")), n)) * env(n, 0.001, 18.0) * 0.5
    r = np.random.default_rng(seed)
    dust = bp(r.uniform(-1, 1, n), 1000, 4500) * env(n, 0.002, 25.0) * 0.25
    knock = bp(r.uniform(-1, 1, n), 200, 900) * env(n, 0.0005, 60.0) * 0.5
    return np.tanh(1.3 * (body + h1 + h2 + dust + knock))


add("boss_step", _step(211), -12.0, "G3", [("G3", 0.0, 0.2), ("D4", 0.0, 0.15)])
add("boss_roar", roar(0.45, 0.45, ROAR_CRASH_AT, ROAR_CRASH_AT, 221), -10.0, "B3",
    [("E3", 0.08, 0.42), ("B3", 0.08, 0.42), ("D3", 0.92, 1.12), ("A3", 0.92, 1.12)])
add("boss_roar_short", roar(0.30, 0.20, ROAR_SHORT_CRASH_AT, ROAR_SHORT_CRASH_AT, 231), -10.0, "B3",
    [("B3", 0.05, 0.30), ("A3", 0.50, 0.58)])


def _name():
    n = int(0.6 * SR)
    chord = np.zeros(n)
    for j, (nt, g) in enumerate((("G3", 0.5), ("D4", 0.45), ("G4", 1.0))):
        f = const(midi_hz(nm(nt)), n)
        chord += g * 0.5 * (saw(f * 1.004, 0.1 * j) + saw(f * 0.996, 0.4 * j))
    chord = lp(np.tanh(1.8 * hp(chord, 120)), 3000.0) * env(n, 0.002, 4.5, release=0.05)
    out = np.zeros(int(0.75 * SR))
    place(out, chord, 0.0, 0.75)
    place(out, hp(kick(241), 160.0), 0.0, 0.6)
    place(out, bell("G5", 0.6, 0.45), 0.0, 0.8)
    return room_fx(out, wet=0.2)[:int(0.75 * SR)]


add("boss_name", _name(), -10.0, "G5", [("G3", 0.02, 0.3), ("D4", 0.02, 0.3), ("G5", 0.02, 0.3)])


def _bar_fill():
    names = ("G4", "A4", "B4", "D5", "E5", "G5", "A5", "B5", "D6")
    out = np.zeros(int(1.62 * SR))
    for j, name in enumerate(names):
        nt = int(0.07 * SR)
        tick = bell(name, 0.07, 0.35)[:nt] + 0.4 * sine(const(midi_hz(nm(name)), nt)) * env(nt, 0.002, 40)
        place(out, fade(tick, 0.001, 0.01), j * 1.0 / len(names), 0.45 + 0.03 * j)
    place(out, bell("G6", 0.6, 0.4), 1.0, 1.0)
    place(out, bell("D6", 0.5, 0.3), 1.0, 0.3)
    return out


add("boss_bar_fill", _bar_fill(), -14.0, "G6", [("G4", 0.0, 0.06), ("E5", 0.45, 0.5), ("D6", 0.89, 0.95), ("G6", 1.02, 1.3)])


def _windup(target, seed):
    n = int(0.62 * SR)
    t = np.arange(n) / SR
    g = 0.5 - 0.5 * np.cos(np.pi * np.clip(t / 0.34, 0, 1))
    f = midi_hz(nm(target) - 12) * 2 ** g                     # an octave below, gliding up onto the note
    v = 0.7 * sine(f) + 0.35 * tri(f) + 0.12 * sine(2 * f)
    e = np.clip(t / 0.34, 0, 1) ** 1.5 * np.exp(-np.clip(t - 0.34, 0, None) * 7.0)
    r = np.random.default_rng(seed)
    air = bp(r.uniform(-1, 1, n), 1500, 5000) * np.clip(t / 0.34, 0, 1) ** 2 * np.exp(-np.clip(t - 0.34, 0, None) * 20) * 0.08
    return v * e + air


add("boss_windup", _windup("D5", 251), -17.0, "D5", [("D5", 0.36, 0.55)])
add("boss_windup_spiral", _windup("G5", 252), -17.0, "G5", [("G5", 0.36, 0.55)])


def _phase_enraged():
    r = np.random.default_rng(261)
    out = np.zeros(int(1.05 * SR))
    burst = bp(r.uniform(-1, 1, int(0.5 * SR)), 900, 6000) * env(int(0.5 * SR), 0.001, 9.0)
    place(out, burst, 0.0, 0.45)
    place(out, hp(kick(262), 160.0), 0.0, 0.45)

    def stab(names, dur, rate):
        nn = int(dur * SR)
        s = np.zeros(nn)
        for nt, gg in zip(names, (0.6, 0.5, 0.45)):
            f = const(midi_hz(nm(nt)), nn)
            s += gg * (0.5 * (saw(f * 1.004) - saw(f * 1.004, 0.5) + saw(f * 0.996) - saw(f * 0.996, 0.5)) * 0.5 + 0.3 * tri(f * 0.5))
        return lp(s, 4500.0) * env(nn, 0.002, rate)
    place(out, stab(("E4", "B4", "E5"), 0.3, 6.0), 0.0, 0.45)
    place(out, stab(("G4", "D5", "G5"), 0.6, 3.5), 0.23, 1.0)
    place(out, bell("G6", 0.55, 0.3), 0.23, 0.32)
    return room_fx(np.tanh(1.3 * out), wet=0.22)[:int(1.05 * SR)]


add("boss_phase_enraged", _phase_enraged(), -10.0, "G4", [("E4", 0.02, 0.2), ("G4", 0.3, 0.6), ("D5", 0.3, 0.6)])


def _tick(name, seed):
    """45 ms metallic tick: a short inharmonic metal body on the note and a click."""
    n = int(0.045 * SR)
    t = np.arange(n) / SR
    f0 = midi_hz(nm(name))
    body = sum(g * np.sin(2 * np.pi * f0 * m * t) * env(n, 0.0005, rr) for m, g, rr in
               ((1.0, 1.0, 70.0), (2.76, 0.35, 120.0), (5.40, 0.15, 180.0)))
    r = np.random.default_rng(seed)
    click = hp(r.uniform(-1, 1, n), 3000.0) * env(n, 0.0002, 600.0)
    return np.tanh(1.2 * (body + 0.3 * click))


for _i, _n in enumerate(("B5", "D6", "E6"), start=1):
    add("boss_hit_%d" % _i, _tick(_n, 270 + _i), -24.0, _n)


def _block():
    n = int(0.08 * SR)
    f = const(midi_hz(nm("A4")), n)
    r = np.random.default_rng(281)
    body = (0.9 * sine(f) + 0.4 * tri(f) + 0.2 * sine(f * 2)) * env(n, 0.001, 35.0)
    knock = lp(r.uniform(-1, 1, n), 900.0) * env(n, 0.0005, 120.0) * 0.5
    return lp(body + knock, 1200.0)


add("boss_block", _block(), -22.0, "A4")


def _ping(name, seed):
    n = int(0.12 * SR)
    r = np.random.default_rng(seed)
    p = bell(name, 0.12, 0.6)[:n]
    click = hp(r.uniform(-1, 1, n), 4000.0) * env(n, 0.0002, 500.0)
    return p + 0.2 * click


for _i, _n in enumerate(("D6", "E6", "G6"), start=1):
    add("boss_part_hit_%d" % _i, _ping(_n, 290 + _i), -20.0, _n)


def _loot():
    out = np.zeros(int(0.75 * SR))
    for j, name in enumerate(("D6", "E6", "G6")):
        place(out, bell(name, 0.16 if j < 2 else 0.6, 0.5)[:int((0.16 if j < 2 else 0.75) * SR)], j * 0.07, 0.45 if j < 2 else 1.3)
    r = np.random.default_rng(301)
    sp = hp(r.uniform(-1, 1, int(0.25 * SR)), 5000.0) * np.linspace(1, 0, int(0.25 * SR)) ** 3 * 0.05
    place(out, sp, 0.0)
    return delay_fx(out, E8 * 0.5, fb=0.2, wet=0.18)[:int(0.75 * SR)]


add("boss_loot", _loot(), -11.0, "G6", [("D6", 0.0, 0.06), ("E6", 0.07, 0.13), ("G6", 0.16, 0.4)])


# ── measurement ──────────────────────────────────────────────────────────────────────────
def strongest_midi(x):
    """SfxTest.gd _strongest_midi: loudest 8192 window, Hann, Goertzel 25-cent scan MIDI 54-99, 2-cent refine."""
    n = 8192
    if len(x) > n:
        starts = np.arange(0, len(x) - n + 1, 1024)
        sub = x[::64] ** 2
        c = np.concatenate([[0.0], np.cumsum(sub)])
        e = [c[(s + n + 63) // 64] - c[(s + 63) // 64] for s in starts]
        s0 = int(starts[int(np.argmax(e))])
    else:
        s0 = 0
    seg = np.zeros(n)
    part = x[s0:s0 + n]
    seg[:len(part)] = part
    seg *= 0.5 - 0.5 * np.cos(2 * np.pi * np.arange(n) / (n - 1))
    return refine(seg, np.arange(54.0, 99.0001, 0.25))


def goertzel_pow(seg, midis):
    f = 440.0 * 2 ** ((np.asarray(midis) - 69) / 12)
    ph = np.exp(-2j * np.pi * np.outer(f, np.arange(len(seg))) / SR)
    return np.abs(ph @ seg) ** 2


def refine(seg, grid):
    p = goertzel_pow(seg, grid)
    c = grid[int(np.argmax(p))]
    fine = np.arange(c - 0.3, c + 0.3001, 0.02)
    pf = goertzel_pow(seg, fine)
    return fine[int(np.argmax(pf))]


def seg_check(x, note, t0, t1):
    """Fine Goertzel scan of +-60 cents round the intended note inside [t0, t1]: cents off."""
    a, b = int(t0 * SR), min(len(x), int(t1 * SR))
    seg = x[a:b] * np.hanning(b - a)
    m = nm(note)
    grid = np.arange(m - 0.6, m + 0.6001, 0.01)
    return (grid[int(np.argmax(goertzel_pow(seg, grid)))] - m) * 100


def name_of(midi):
    names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    r = int(round(midi))
    return names[r % 12] + str(r // 12 - 1)


def level(sig):
    sig = sig - np.mean(sig)
    gain = 10 ** ((FILE_PHONE_DB - ms.phone_level(sig)) / 20)
    pk = np.max(np.abs(sig)) * gain
    if pk > PEAK:
        gain *= PEAK / pk
    return sig * gain


def write_wav(path, sig):
    ch = 1 if sig.ndim == 1 else sig.shape[1]
    pcm = (np.clip(sig, -1.0, 1.0) * 32767).round().astype("<i2").tobytes()
    with wave.open(path, "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm)


def read_wav_stereo(path):
    with wave.open(path, "rb") as w:
        ch, raw = w.getnchannels(), w.readframes(w.getnframes())
    x = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32768.0
    x = x.reshape(-1, ch)
    return np.repeat(x, 2, axis=1) if ch == 1 else x


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64).reshape(-1, 2)


def encode_mp3(sig, path):
    pcm = np.clip(sig, -1, 1).astype(np.float32).tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(sig.shape[1] if sig.ndim > 1 else 1),
                    "-i", "-", "-c:a", "libmp3lame", "-b:a", "192k", path], input=pcm, check=True)


def key_report(x):
    """Share of tonal energy (150 Hz-4 kHz) on G major pentatonic pitch classes, and on F# / A# (B-flat)."""
    m = x.mean(1) if x.ndim > 1 else x
    p = np.abs(np.fft.rfft(m)) ** 2
    f = np.fft.rfftfreq(len(m), 1 / SR)
    sel = (f > 150) & (f < 4000)
    pc = np.round(12 * np.log2(f[sel] / 440) + 69).astype(int) % 12
    chroma = np.zeros(12)
    np.add.at(chroma, pc, p[sel])
    chroma /= chroma.sum()
    return chroma[[7, 9, 11, 2, 4]].sum(), chroma[6], chroma[10]


def tuning_cents(x):
    m = x.mean(1) if x.ndim > 1 else x
    n = 16384
    cs, ws = [], []
    for s in range(0, len(m) - n, n):
        A = np.abs(np.fft.rfft(m[s:s + n] * np.hanning(n), n * 4))
        f = np.fft.rfftfreq(n * 4, 1 / SR)
        idx = np.where((f > 150) & (f < 2000) & (A > np.roll(A, 1)) & (A > np.roll(A, -1)))[0]
        idx = idx[np.argsort(A[idx])[-15:]]
        for kk in idx:
            mid = 69 + 12 * np.log2(f[kk] / 440)
            cs.append((mid - round(mid)) * 100)
            ws.append(A[kk])
    return np.angle(np.sum(np.array(ws) * np.exp(2j * np.pi * np.array(cs) / 100))) / (2 * np.pi) * 100


def seam_report(dec, first_db=PRE):
    """Decoded loop: difference between the audio just before/after the 16-bar point and the same
    audio one loop earlier (should be codec noise only), and 50 ms levels across the seam."""
    a = int(round(first_db * SR))
    w = int(0.2 * SR)
    seam = a + L
    x1 = dec[seam - w:seam + w]
    x0 = dec[a - w:a + w] if a >= w else None
    diff = rms_db(x1 - x0) - rms_db(x1) if x0 is not None else float("nan")
    lv = [rms_db(dec[i:i + int(0.05 * SR)]) for i in range(seam - int(0.15 * SR), seam + int(0.15 * SR), int(0.05 * SR))]
    inner = []
    for kb in range(1, 16):
        s = a + bar_samp(kb)
        inner += [rms_db(dec[i:i + int(0.05 * SR)]) for i in range(s - int(0.15 * SR), s + int(0.15 * SR), int(0.05 * SR))]
    # native loop wrap (loop_offset = PRE + POST): file end vs that offset
    off = int(round((PRE + POST) * SR))
    wrap = np.concatenate([dec[-w:], dec[off:off + w]])
    ref = dec[off + L - w - int(round(PRE * SR)) + int(round(PRE * SR)):][:0]
    del ref
    same = dec[off - w:off + w]
    wrap_diff = rms_db(wrap - same) - rms_db(same)
    return diff, (min(lv), max(lv)), (min(inner), max(inner)), wrap_diff


def main():
    os.makedirs(SFX, exist_ok=True)
    os.makedirs(PREVIEW, exist_ok=True)
    main_src = decode(MAIN)
    body = main_src[int((DOWNBEAT0 + 8 * BAR) * SR):int((DOWNBEAT0 + 47 * BAR) * SR)]
    sec_b = decode(B_SECTION)
    ref_prof = band_profile(body)
    report = {"music": [], "sfx": []}

    # ---- loops
    loops = {}
    for name, enraged in (("boss_a", False), ("boss_b", True)):
        raw = render_loop(enraged)
        mx, low_cut = master(raw, ref_prof, TARGET_RMS_DB, circular=True)
        loops[name] = mx
        pre, post = int(round(PRE * SR)), int(round(POST * SR))
        filed = np.concatenate([mx[-pre:], mx, mx[:post]])
        pcm_exact = bool(np.array_equal(filed[:pre + post], filed[L:L + pre + post]))
        path = os.path.join(MUSIC, name + ".mp3")
        encode_mp3(filed, path)
        dec = decode(path)
        sd, seam_lv, inner_lv, wrap_diff = seam_report(dec)
        cut = slice(pre, pre + L)
        halves = rms_db(dec[pre:pre + bar_samp(8)]), rms_db(dec[pre + bar_samp(8):pre + L])
        kr = key_report(dec[cut])
        report["music"].append(dict(name=name + ".mp3", dur=len(dec) / SR, n_dec=len(dec), n_file=len(filed),
                                    peak=20 * np.log10(np.max(np.abs(dec)) + 1e-12), rms=rms_db(dec[cut]), halves=halves,
                                    low=low_share(dec[cut]), low_cut=low_cut, prof=band_profile(dec[cut]),
                                    tune=tuning_cents(dec[cut]), key=kr, seam=sd, seam_lv=seam_lv, inner_lv=inner_lv,
                                    wrap=wrap_diff, pcm_exact=pcm_exact, phone=ms.phone_level(dec[cut].mean(1))))
    # ---- intro and jingle (stereo WAV)
    intro, _ = master(render_intro(), ref_prof, TARGET_RMS_DB - 1.5, circular=False)
    intro = intro[:bar_samp(2)]
    intro[-int(0.004 * SR):] *= np.linspace(1, 0, int(0.004 * SR))[:, None]
    write_wav(os.path.join(MUSIC, "boss_intro.wav"), intro)
    defeated = render_defeated()
    defeated = defeated - defeated.mean(0)
    defeated, _ = tame_lows(defeated)
    g = 10 ** ((FILE_PHONE_DB - ms.phone_level(defeated.mean(1))) / 20)
    defeated = limit(defeated * g, PEAK)
    write_wav(os.path.join(MUSIC, "boss_defeated.wav"), defeated)
    for nm_, x in (("boss_intro.wav", intro), ("boss_defeated.wav", defeated)):
        mono = x.mean(1)
        sm = strongest_midi(mono)
        report["music"].append(dict(name=nm_, dur=len(x) / SR, n_file=len(x), peak=20 * np.log10(np.max(np.abs(x))),
                                    rms=rms_db(x), low=low_share(x), prof=band_profile(x), phone=ms.phone_level(mono),
                                    note=name_of(sm), cents=(sm - round(sm)) * 100, key=key_report(x)))
    jseg = [(n_, t0, t1) for n_, t0, t1 in (("G4", 0.05, 0.42), ("B4", 0.51, 0.88), ("D5", 0.97, 1.34), ("G5", 1.43, 1.80),
                                             ("G6", 2.45, 2.75))]
    report["jingle_segs"] = [(n_, seg_check(defeated.mean(1), n_, t0, t1)) for n_, t0, t1 in jseg]

    # ---- sfx
    final = {}
    for name, (sig, played, test_note, segs) in S.items():
        x = level(sig)
        final[name] = x
        ms.write_wav(os.path.join(SFX, name + ".wav"), x)
        d = ms.describe(x)
        sm = strongest_midi(x)
        cents = (sm - nm(test_note)) * 100
        segr = [(n_, seg_check(x, n_, t0, t1)) for n_, t0, t1 in segs]
        vol = played - d["phone_db"]
        report["sfx"].append(dict(name=name, played=played, vol=vol, test=test_note, got=name_of(sm), cents=cents,
                                  ok=abs(cents) <= 12 and d["lt150"] < 0.25 and d["peak_db"] <= -0.85,
                                  segs=segr, **d))
    # ---- previews + demo
    for name, x in final.items():
        r_ = [s for s in report["sfx"] if s["name"] == name][0]
        encode_mp3(np.stack([x, x], 1) * 10 ** (r_["vol"] / 20), os.path.join(PREVIEW, name + ".mp3"))
    for name in ("boss_a", "boss_b"):
        src = os.path.join(MUSIC, name + ".mp3")
        dec = decode(src)
        pre = int(round(PRE * SR))
        twice = np.concatenate([dec[pre:pre + L], dec[pre:pre + L]])          # two loops: hear the seam
        encode_mp3(twice, os.path.join(PREVIEW, name + "_twice.mp3"))
    encode_mp3(intro, os.path.join(PREVIEW, "boss_intro.mp3"))
    encode_mp3(defeated, os.path.join(PREVIEW, "boss_defeated.mp3"))
    demo, cues = flow_demo(main_src, final, report)
    write_wav(os.path.join(PREVIEW, "boss_flow_demo.wav"), demo)
    report["demo"] = dict(dur=len(demo) / SR, peak=20 * np.log10(np.max(np.abs(demo))), cues=cues,
                          over=int(np.sum(np.abs(demo) >= 0.999)))
    report["ref"] = dict(body_prof=ref_prof, b_prof=band_profile(sec_b), body_low=low_share(body), b_low=low_share(sec_b),
                         body_rms=rms_db(body), body_tune=tuning_cents(body), body_key=key_report(body),
                         body_phone=ms.phone_level(body.mean(1)))
    write_readme(report)
    print_report(report)
    bad = sum(0 if s["ok"] else 1 for s in report["sfx"])
    bad += sum(1 for m in report["music"] if m["low"] >= 0.25 or m["peak"] > -0.5)
    print(f"{len(S)} sfx + 4 music files, {bad} problems")
    return bad


def flow_demo(main_src, sfx, report):
    """Main body 4 bars -> warning + steps -> intro -> roar -> boss_a 8 bars -> boss_b 4 bars -> kill ->
    explosion_boss -> boss_defeated -> main body. Music at MUSIC_TARGET_DB, effects at the suggested volumes."""
    vol = {s["name"]: s["vol"] for s in report["sfx"]}
    mus = 10 ** (MUSIC_TARGET_DB / 20)
    total = 27 * BAR + 1.0
    out = np.zeros((int(total * SR), 2))
    cues = []

    def put(sig, at, gain_db=0.0, label=None):
        if sig.ndim == 1:
            sig = np.stack([sig, sig], 1)
        i = int(round(at * SR))
        e = min(len(out), i + len(sig))
        out[i:e] += sig[:e - i] * 10 ** (gain_db / 20)
        if label:
            cues.append((at, label))

    def gain_curve(n, pts):
        """pts: [(t, dB)] linear ramps in dB."""
        t = np.arange(n) / SR
        return 10 ** (np.interp(t, [p[0] for p in pts], [p[1] for p in pts]) / 20)

    body0 = int(round((DOWNBEAT0 + 8 * BAR) * SR))
    lead_in = 0.2
    bl = lambda b: lead_in + b * BAR             # noqa: E731 demo bar line b
    # main: bars 0-3 (+ 0.3 s fade into the intro), duck -5 dB under the warning
    seg = main_src[body0:body0 + int((4 * BAR + 0.3) * SR)].copy()
    t_warn = bl(2) + BEAT
    gc = gain_curve(len(seg), [(0, 0), (t_warn - lead_in, 0), (t_warn - lead_in + 0.1, -5), (4 * BAR, -5), (4 * BAR + 0.3, -60)])
    put(seg * gc[:, None] * mus, lead_in, label="main track body (bar 8)")
    put(sfx["boss_warning"], t_warn, vol["boss_warning"], "boss_warning")
    for j in range(4):
        put(sfx["boss_step"], bl(3) + j * BEAT, vol["boss_step"], "boss_step x4" if j == 0 else None)
    intro = read_wav_stereo(os.path.join(MUSIC, "boss_intro.wav"))
    put(intro * mus, bl(4), label="boss_intro (2 bars)")
    put(sfx["boss_roar"], bl(6) - ROAR_CRASH_AT, vol["boss_roar"], "boss_roar (crash on the downbeat)")
    a = decode(os.path.join(MUSIC, "boss_a.mp3"))
    b = decode(os.path.join(MUSIC, "boss_b.mp3"))
    pre = int(round(PRE * SR))
    # boss_a bars 1-8, boss_b from its bar 9 for 4 bars; equal-power hand-over starting 0.15 s early
    xa = a[pre:pre + bar_samp(8) + int(0.3 * SR)].copy()
    na = len(xa)
    ta = np.arange(na) / SR
    fa = np.where(ta < 8 * BAR - 0.15, 1.0, np.cos(np.pi / 2 * np.clip((ta - (8 * BAR - 0.15)) / 0.3, 0, 1)))
    duck = gain_curve(na, [(0, 0), (7 * BAR + 2 * BEAT, 0), (7 * BAR + 2 * BEAT + 0.05, -3), (8 * BAR, -3)])
    put(xa * (fa * duck)[:, None] * mus, bl(6), label="boss_a bars 1-8")
    sb = pre + bar_samp(8) - int(0.15 * SR)
    xb = b[sb:sb + int(0.15 * SR) + bar_samp(4) + int(0.3 * SR)].copy()
    nb = len(xb)
    tb = np.arange(nb) / SR
    fb_in = np.sin(np.pi / 2 * np.clip(tb / 0.3, 0, 1))
    kill_t = 0.15 + 4 * BAR
    fb_out = np.clip(1 - (tb - kill_t) / 0.3, 0, 1)
    put(xb * (fb_in * fb_out)[:, None] * mus, bl(14) - 0.15, label="boss_b from its bar 9 (4 bars)")
    put(sfx["boss_name"], bl(7), vol["boss_name"], "boss_name")
    put(sfx["boss_bar_fill"], bl(7) + 2 * BEAT, vol["boss_bar_fill"], "boss_bar_fill")
    r = np.random.default_rng(999)
    hit_i = 0
    for bar_ in (8, 9, 11, 12):
        tt = bl(bar_)
        while tt < bl(bar_) + 1.2:
            put(sfx["boss_hit_%d" % (hit_i % 3 + 1)], tt, vol["boss_hit_1"])
            hit_i += 1
            tt += 0.09 + r.uniform(0, 0.05)
    cues.append((bl(8), "boss_hit ticks (bursts, bars 3-7)"))
    put(sfx["boss_windup"], bl(10) - 0.5, vol["boss_windup"], "boss_windup")
    for j in range(3):
        put(sfx["boss_block"], bl(10) + 0.3 + j * 0.12, vol["boss_block"], "boss_block x3" if j == 0 else None)
    for j in range(4):
        put(sfx["boss_part_hit_%d" % (j % 3 + 1)], bl(11) + 0.2 + j * 0.13, vol["boss_part_hit_1"], "boss_part_hit x4" if j == 0 else None)
    put(sfx["boss_phase_enraged"], bl(13) + 2 * BEAT, vol["boss_phase_enraged"], "boss_phase_enraged")
    put(sfx["boss_roar_short"], bl(14) - ROAR_SHORT_CRASH_AT, vol["boss_roar_short"], "boss_roar_short, switch to boss_b")
    put(sfx["boss_windup_spiral"], bl(15) + BEAT, vol["boss_windup_spiral"], "boss_windup_spiral")
    kill = bl(18)
    put(read_wav_stereo(EXPLOSION_BOSS), kill, 0.0, "kill: boss track out 0.3 s, explosion_boss")
    put(sfx["boss_loot"], kill + 1.0, vol["boss_loot"], "boss_loot")
    dj = read_wav_stereo(os.path.join(MUSIC, "boss_defeated.wav"))
    put(dj, kill + 1.6, 0.0, "boss_defeated (played as a sting, 0 dB)")
    end_j = kill + 1.6 + len(dj) / SR
    nxt = lead_in + np.ceil((end_j - lead_in) / BAR) * BAR
    seg2 = main_src[body0 - int(0.15 * SR):body0 + int(4 * BAR * SR)].copy()
    n2 = len(seg2)
    g2 = gain_curve(n2, [(0, -60), (0.3, 0), (3 * BAR + 0.15, 0), (4 * BAR + 0.15, -60)])
    put(seg2 * g2[:, None] * mus, nxt - 0.15, label="main track body (bar 8) again")
    out = out[:int((nxt + 4 * BAR + 0.5) * SR)]
    pk = np.max(np.abs(out))
    if pk > PEAK:
        out = limit(out, PEAK)
    return out, sorted(cues)


def fmt_prof(p):
    return " ".join("%+.0f" % v for v in p)


def write_readme(r):
    L_ = []
    w = L_.append
    w("# Boss audio previews (27/11)")
    w("")
    w("Made by `scripts/tools/make_boss_audio.py` (numpy + scipy, ffmpeg libmp3lame, every random source seeded). "
      "Plan: `docs/quality/REEL_BOSSES_BRIEF.md` section 4. Rules: `docs/AUDIO_PASS.md`. "
      "**No person has listened to any of this.** Everything below is measured, not heard.")
    w("")
    w("## Files")
    w("")
    w("- Music, `assets/audio/music/`: `boss_intro.wav` (2 bars, stereo), `boss_a.mp3`, `boss_b.mp3` (16 bars each, stereo 192k, "
      "same layout as `bg_music_b.mp3`: 0.25 s pre-roll, 16 bars, 0.45 s tail, first downbeat 0.25 s), `boss_defeated.wav` (jingle, stereo).")
    w("- Effects, `assets/audio/sfx/boss/` (mono 16-bit 44.1 kHz WAV, normalised to -10 dB phone level, peak at most -0.9 dBFS).")
    w(f"- Bar = 240 / 129.995 = {BAR:.6f} s. Bar line k at round(k x {BAR * SR:.3f}) samples; 16 bars = {L} samples, 2 bars = {bar_samp(2)}.")
    w("")
    w("## Hand-over and loop settings (for whoever wires them)")
    w("")
    w("- `.import` files for the MP3s match `bg_music_b.mp3.import`: `loop=false`, `loop_offset=0`, `bpm=0`, `beat_count=0`, `bar_beats=4`. "
      "AudioManager sets looping at runtime, as it does for bg_music_b.")
    w(f"- First downbeat of boss_a / boss_b: {PRE} s (like `BG_B_FIRST_DOWNBEAT_SEC`). End bar line: {PRE + L / SR:.4f} s.")
    w(f"- Runtime safety-net loop: `loop = true`, `loop_offset = {PRE + POST:.2f}` (= pre-roll + tail). The loops are rendered on a circular buffer, "
      f"so the file end ({PRE + L / SR + POST:.4f} s) continues exactly at {PRE + POST:.2f} s; a bar-line hand-over between decks is still the main path.")
    w("- boss_a and boss_b share the bar grid: swap at bar line k by starting the other deck at `0.25 + k x bar` (0.15 s early, equal power, as the main track).")
    w("- `boss_intro.wav` starts on its downbeat (sample 0) and is exactly 2 bars; boss_a's first downbeat follows it on the next bar line.")
    w(f"- `boss_roar`: the crash lands {ROAR_CRASH_AT} s into the file, start it {ROAR_CRASH_AT} s before boss_a's downbeat. "
      f"`boss_roar_short`: crash at {ROAR_SHORT_CRASH_AT} s, start it {ROAR_SHORT_CRASH_AT} s before the boss_b bar line.")
    w("- `boss_phase_enraged` is the stab only; the brief pairs it with `boss_roar_short`, play both.")
    w("- `boss_windup` ends on D5 (rings, fans), `boss_windup_spiral` on G5 (spirals).")
    w("")
    w("## Music measurements")
    w("")
    ref = r["ref"]
    w(f"Main track body (bars 8-46): RMS {ref['body_rms']:.1f} dB, below 150 Hz {ref['body_low'] * 100:.0f}% (the main track itself breaks the phone rule), "
      f"tuning {ref['body_tune']:+.0f} cents, pentatonic share {ref['body_key'][0] * 100:.0f}%. Section B below 150 Hz {ref['b_low'] * 100:.0f}%.")
    w("")
    w("| File | Dur s | Peak dBFS | RMS dB | Phone dB | <150 Hz | Pentatonic / F# / Bb | Tuning | Notes |")
    w("|---|---:|---:|---:|---:|---:|---|---:|---|")
    for m in r["music"]:
        kp = m["key"]
        if "seam" in m:
            extra = (f"bars 1-8 {m['halves'][0]:.1f} / 9-16 {m['halves'][1]:.1f} dB; low band cut {m['low_cut']:.1f} dB; "
                     f"seam vs one loop earlier {m['seam']:.0f} dB (codec noise); 50 ms levels at seam {m['seam_lv'][0]:.1f} to {m['seam_lv'][1]:.1f} "
                     f"(other bar lines {m['inner_lv'][0]:.1f} to {m['inner_lv'][1]:.1f}); native wrap at {PRE + POST:.2f} s {m['wrap']:.0f} dB; "
                     f"decoded {m['n_dec']} = file {m['n_file']} samples; PCM before encoding repeats exactly across the seam: {m['pcm_exact']}")
            tune = f"{m['tune']:+.0f} c"
        else:
            extra = f"strongest note {m['note']} {m['cents']:+.0f} c; {m['n_file']} samples"
            tune = ""
        w(f"| {m['name']} | {m['dur']:.3f} | {m['peak']:.1f} | {m['rms']:.1f} | {m['phone']:.1f} | {m['low'] * 100:.0f}% | "
          f"{kp[0] * 100:.0f}% / {kp[1] * 100:.1f}% / {kp[2] * 100:.1f}% | {tune} | {extra} |")
    w("")
    w("Jingle notes (fine Goertzel, cents off): " + ", ".join(f"{n_} {c:+.0f}" for n_, c in r["jingle_segs"]) + ".")
    w("")
    w("Band balance above 150 Hz (dB of the energy above 150 Hz in 150-300 / 300-600 / 600-1.2k / 1.2-2.5k / 2.5-5k / 5-10k / 10-20k Hz):")
    w("")
    w(f"- main body: {fmt_prof(ref['body_prof'])}")
    w(f"- section B: {fmt_prof(ref['b_prof'])}")
    for m in r["music"]:
        w(f"- {m['name']}: {fmt_prof(m['prof'])}")
    w("")
    w("## Effects measurements")
    w("")
    w("Played dB = phone level + suggested volume (the class level of AUDIO_PASS). Strongest note = SfxTest's Goertzel scan "
      "(loudest 8192 samples, MIDI 54-99), cents off the intended note; segments = fine Goertzel inside each note's time window.")
    w("")
    w("| Name | Dur s | Peak dBFS | RMS dB | Phone dB | Volume dB | Played dB | <150 | 2-5 kHz | >6 kHz | Intended | Strongest | Cents | Segments | OK |")
    w("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|---|---:|---|---|")
    for s in r["sfx"]:
        segs = ", ".join(f"{n_} {c:+.0f}" for n_, c in s["segs"]) or "-"
        w(f"| {s['name']} | {s['dur']:.3f} | {s['peak_db']:.1f} | {s['rms_db']:.1f} | {s['phone_db']:.1f} | {s['vol']:+.1f} | {s['played']:.1f} | "
          f"{s['lt150'] * 100:.0f}% | {s['b2_5k'] * 100:.0f}% | {s['gt6k'] * 100:.0f}% | {s['test']} | {s['got']} | {s['cents']:+.1f} | {segs} | "
          f"{'yes' if s['ok'] else 'NO'} |")
    w("")
    w("Classes: stings -10 (warning, roar, roar_short, name, phase_enraged), warnings -12 (step), answers -14 (bar fill), "
      "rewards -11 (loot), soft -17 (wind-ups, ten a minute), ticks far lower: part hit -20, block -22, core hit -24 "
      "(rock tick is -27). Cooldowns from the brief: hit 70 ms, part hit 70 ms, block 90 ms, low priority.")
    w("")
    w("## Previews here")
    w("")
    w("- `<sfx name>.mp3`: each effect alone at its suggested played level.")
    w("- `boss_a_twice.mp3`, `boss_b_twice.mp3`: the 16 bars twice, to hear the loop seam. `boss_intro.mp3`, `boss_defeated.mp3`.")
    d = r["demo"]
    w(f"- `boss_flow_demo.wav` ({d['dur']:.1f} s, peak {d['peak']:.1f} dBFS, music at {MUSIC_TARGET_DB:.0f} dB as in AudioManager): ")
    for at, label in d["cues"]:
        w(f"  - {at:6.2f} s {label}")
    w("")
    w("## Only ears can judge")
    w("")
    w("- Whether boss_a / boss_b sound low, heavy and menacing and still like the same band as the main track "
      "(the shared parts are the key, tempo, bar grid, the coin bell motif and a band balance pulled toward the main body; "
      "the instruments themselves are new synth voices, not the main track's).")
    w("- Whether the roar reads as a creature on a phone speaker, and whether the boss_hit tick is audible at all over gunfire.")
    w("- MP3 decoder delay in Godot (about 25 ms, see AUDIO_PASS): the hand-over constants may need the same adjustment as bg_music_b.")
    open(os.path.join(PREVIEW, "README.md"), "w").write("\n".join(L_) + "\n")


def print_report(r):
    for m in r["music"]:
        print(m["name"], f"dur {m['dur']:.3f} peak {m['peak']:.1f} rms {m['rms']:.1f} low {m['low'] * 100:.0f}% key {m['key'][0] * 100:.0f}%",
              f"seam {m.get('seam', float('nan')):.0f} wrap {m.get('wrap', float('nan')):.0f}" if "seam" in m else f"{m['note']} {m['cents']:+.0f}c")
    for s in r["sfx"]:
        print(f"{s['name']:20s} {s['dur']:.3f}s pk {s['peak_db']:5.1f} rms {s['rms_db']:6.1f} ph {s['phone_db']:6.1f} vol {s['vol']:+5.1f} "
              f"<150 {s['lt150'] * 100:3.0f}% {s['test']}->{s['got']} {s['cents']:+5.1f}c {s['segs']} {'ok' if s['ok'] else 'BAD'}")
    print("jingle", r["jingle_segs"])
    print("demo", r["demo"]["dur"], r["demo"]["peak"])


if __name__ == "__main__":
    sys.exit(1 if main() else 0)
