"""Bright comic race cue for the story cutscenes ("The Sky Race", 28/11/2026). Synthesized, seeded, no samples.

    ~/.venvs/qshot/bin/python scripts/tools/make_cutscene_race.py [--out path.mp3]   (numpy + scipy, ffmpeg with libmp3lame)

Replaces cutscene_mystery.mp3 (a dark D minor ambient drone, kept on disk) under the slides. Same key and
tempo as the game track (G major, 129.995 BPM, docs/AUDIO_PASS.md), so the crossfade in and out of the
cutscene stays in key.

Form, 16 bars (29.54 s), loops:
  bars 1-8   A: G | D | Em | C | G | D | C | D. Oom-pah: bass on beats 1 and 3, plucked chord stabs on 2 and 4,
             a plucked eighth-note melody, the coin bell (make_arcade_sfx.coin_bell, the pickups' voice) on
             the first beat of bars 1 and 5, a comic slide whistle up into bar 9.
  bars 9-16  B: C | D | Bm | Em | C | D | Am7 | D. The whistle-like pulse lead (make_boss_audio.lead_note) takes
             the tune, the stabs go to eighths, a tom run ends bar 16 and lands on the loop top.
  Drums: light kick on 1 and 3, soft snare on 2 and 4, eighth hats, crash on bars 1 and 9.
Loop layout = the boss loops (make_boss_audio.py): 0.25 s pre-roll (the end of bar 16), 16 bars, 0.45 s tail
(the start of bar 1), rendered on a circular buffer, so AudioManager loops it with loop_offset 0.70 s and the
wrap is sample exact even with the MP3 encoder delay.

Mastering: DC removed, the band under 150 Hz turned down to at most 20% (rule 25%), the band balance moved part
of the way toward the game track body, then the level: the K-weighted loudness (ITU BS.1770 style) of the old
cue, but never louder on a phone than the game track (300 Hz high-pass RMS); peak under -0.9 dBFS.
Prints the measurements (level against the old cue and the game track, low-band share, key share, loop seam).
"""
import math
import os
import subprocess
import sys

import numpy as np
from scipy.signal import lfilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_boss_audio as bx                # noqa: E402  (DSP kit, drums, lead, bell, mastering, seam report)

SR = bx.SR
ROOT = bx.ROOT
OLD = os.path.join(bx.MUSIC, "cutscene_mystery.mp3")
OUT = os.path.join(bx.MUSIC, "cutscene_race.mp3")
BAR, BEAT, E8 = bx.BAR, bx.BEAT, bx.E8
PRE, POST = bx.PRE, bx.POST
BARS = bx.BARS
L = bx.L
LOOP_OFFSET = PRE + POST                    # AudioManager.CUTSCENE_LOOP_OFFSET_SEC
nm, place = bx.nm, bx.place

# chord per bar: (bass root, chord tones for the stabs)
CHORDS = {
    "G": ("G2", ["G4", "B4", "D5"]), "D": ("D2", ["F#4", "A4", "D5"]), "Em": ("E2", ["G4", "B4", "E5"]),
    "C": ("C3", ["G4", "C5", "E5"]), "Bm": ("B2", ["F#4", "B4", "D5"]), "Am7": ("A2", ["G4", "C5", "E5"]),
}
FIFTH = {"G": "D3", "D": "A2", "Em": "B2", "C": "G2", "Bm": "F#2", "Am7": "E2"}
PROG = ["G", "D", "Em", "C", "G", "D", "C", "D", "C", "D", "Bm", "Em", "C", "D", "Am7", "D"]
# melody: per bar a list of (start in eighths, note, length in eighths)
MEL_A = [
    [(0, "D5", 1), (1, "G5", 1), (2, "B5", 1), (3, "D6", 2), (6, "B5", 1), (7, "D6", 1)],
    [(0, "A5", 2), (2, "F#5", 1), (3, "A5", 1), (4, "D6", 3)],
    [(0, "E5", 1), (1, "G5", 1), (2, "B5", 1), (3, "E6", 2), (6, "D6", 1), (7, "B5", 1)],
    [(0, "C6", 3), (3, "B5", 1), (4, "A5", 1), (5, "G5", 1), (6, "E5", 2)],
    [(0, "D5", 1), (1, "G5", 1), (2, "B5", 1), (3, "D6", 2), (6, "B5", 1), (7, "D6", 1)],
    [(0, "A5", 1), (1, "B5", 1), (2, "A5", 1), (3, "F#5", 1), (4, "D5", 2), (6, "E5", 1), (7, "F#5", 1)],
    [(0, "G5", 1), (1, "E5", 1), (2, "G5", 1), (3, "C6", 2), (6, "B5", 1), (7, "A5", 1)],
    [(0, "A5", 2), (2, "B5", 1), (3, "C6", 1), (4, "D6", 3)],
]
MEL_B = [
    [(0, "E6", 2), (2, "D6", 2), (4, "C6", 2), (6, "D6", 2)],
    [(0, "D6", 3), (3, "A5", 1), (4, "F#5", 2), (6, "A5", 2)],
    [(0, "B5", 2), (2, "D6", 2), (4, "F#5", 2), (6, "B5", 2)],
    [(0, "G5", 3), (3, "B5", 1), (4, "E6", 4)],
    [(0, "E6", 2), (2, "D6", 1), (3, "C6", 1), (4, "G5", 2), (6, "C6", 2)],
    [(0, "D6", 2), (2, "C6", 1), (3, "B5", 1), (4, "A5", 4)],
    [(0, "C6", 2), (2, "B5", 2), (4, "A5", 2), (6, "G5", 2)],
    [(0, "A5", 1), (1, "B5", 1), (2, "C6", 1), (3, "D6", 4)],
]


def hz(name):
    return bx.midi_hz(nm(name))


def pluck(name, dur, bright=3200.0):
    """Plucked string-ish note: two detuned saws plus a sine, the filter closing as the note decays."""
    n = int(round(dur * SR))
    f = hz(name)
    raw = 0.5 * (bx.saw(bx.const(f * 1.003, n)) + bx.saw(bx.const(f * 0.997, n), 0.4)) + 0.6 * bx.sine(bx.const(f, n))
    hi = bx.lp(raw, bright)
    lo = bx.lp(raw, bright * 0.35)
    t = np.arange(n) / SR
    k = np.exp(-t * 10.0)                   # brightness falls with the note
    sig = hi * k + lo * (1 - k)
    return sig * bx.env(n, 0.002, 5.5, release=0.02)


def soft_bass(name, dur):
    """Round bass with an octave layer so it still speaks on a phone."""
    n = int(round(dur * SR))
    f = hz(name)
    body = 0.8 * bx.tri(bx.const(f, n)) + 0.35 * bx.sine(bx.const(2 * f, n)) + 0.18 * bx.lp(bx.saw(bx.const(2 * f, n)), 1600.0)
    body = bx.hp(body, 60.0)
    return body * bx.env(n, 0.004, 4.0, release=0.03)


def slide_whistle(f0, f1, dur):
    """Comic glide: a sine with a little breath, rising f0 -> f1 (Hz)."""
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    f = f0 * (f1 / f0) ** np.clip(t / (dur * 0.85), 0, 1)
    f = f * (1 + 0.006 * np.sin(2 * np.pi * 6.0 * t))
    tone = bx.sine(f) + 0.15 * bx.sine(2 * f)
    breath = bx.bp(np.random.default_rng(81).uniform(-1, 1, n), 1500.0, 4000.0) * 0.05
    e = np.minimum(1.0, t / 0.04) * np.minimum(1.0, (dur - t) / 0.06)
    return (tone + breath) * e


def render():
    stems = {s: np.zeros(L) for s in ("bass", "stab", "mel", "lead", "bell", "kick", "snare", "hat", "tom", "crash", "fx")}
    for b in range(BARS):
        t0 = b * BAR
        ch = PROG[b]
        root, tones = CHORDS[ch]
        # bass: root on 1, fifth on 3, a walk-up eighth into the next bar on every second bar
        place(stems["bass"], soft_bass(root, BEAT * 1.6), t0, 1.0, True)
        place(stems["bass"], soft_bass(FIFTH[ch], BEAT * 1.6), t0 + 2 * BEAT, 0.9, True)
        if b % 2 == 1:
            place(stems["bass"], soft_bass(root, E8 * 0.9), t0 + 3.5 * BEAT, 0.7, True)
        # stabs: beats 2 and 4 in A, every off-beat eighth in B
        offs = (1, 3) if b < 8 else (0.5, 1.5, 2.5, 3.5)
        for o in offs:
            for j, tn in enumerate(tones):
                place(stems["stab"], pluck(tn, BEAT * 0.45, 2600.0), t0 + o * BEAT + j * 0.004, 0.55 if b >= 8 else 0.8, True)
        # tune
        if b < 8:
            for (st, note, ln) in MEL_A[b]:
                place(stems["mel"], pluck(note, ln * E8 * 0.95, 4200.0), t0 + st * E8, 1.0, True)
        else:
            for (st, note, ln) in MEL_B[b - 8]:
                place(stems["lead"], bx.lead_note(nm(note), ln * E8 * 0.92, st % 2), t0 + st * E8, 1.0, True)
        if b in (0, 4):
            for j, name in enumerate(("G5", "D6", "G6")):
                place(stems["bell"], bx.bell(name, 0.6, 0.4), t0 + j * E8, 1.0, True)
        # drums
        for kb in (0, 2):
            place(stems["kick"], bx.kick(1 + b % 2), t0 + kb * BEAT, 1.0, True)
        for sb in (1, 3):
            place(stems["snare"], bx.snare(12 + b % 3, 0.8), t0 + sb * BEAT, 1.0, True)
        for h in range(8):
            place(stems["hat"], bx.hat(60 + h, h == 7 and b % 4 == 3), t0 + h * E8, 0.9 if h % 2 == 1 else 0.55, True)
        if b in (0, 8):
            place(stems["crash"], bx.crash(70 + b, 1.6), t0, 1.0, True)
        if b == 7:
            place(stems["fx"], slide_whistle(hz("D5"), hz("D6"), BEAT * 1.0), t0 + 3 * BEAT, 1.0, True)
        if b == 15:
            for j, tn in enumerate(("D4", "B3", "A3", "G3")):
                place(stems["tom"], bx.tom(nm(tn), 50 + j, 0.3), t0 + 3 * BEAT + j * BEAT / 4, 0.8, True)
    g = {"bass": 0.36, "stab": 0.12, "mel": 0.24, "lead": 0.17, "bell": 0.20, "kick": 0.30, "snare": 0.20,
         "hat": 0.07, "tom": 0.26, "crash": 0.10, "fx": 0.12}
    mel = bx.delay_fx(stems["mel"], BEAT * 0.75, fb=0.22, wet=0.18, circular=True)
    lead = bx.delay_fx(stems["lead"], BEAT * 0.75, fb=0.28, wet=0.25, circular=True)
    bells = bx.delay_fx(stems["bell"], BEAT * 0.75, fb=0.25, wet=0.25, circular=True)
    roomy = bx.room_fx(stems["snare"] * g["snare"] + stems["tom"] * g["tom"] + stems["stab"] * g["stab"], wet=0.2, circular=True)
    center = stems["bass"] * g["bass"] + stems["kick"] * g["kick"] + roomy + stems["fx"] * g["fx"]
    left = center + mel * g["mel"] * 1.05 + lead * g["lead"] * 0.95 + bells * g["bell"] * 1.1 + \
        stems["hat"] * g["hat"] * 0.8 + stems["crash"] * g["crash"] * 1.1
    right = center + mel * g["mel"] * 0.95 + lead * g["lead"] * 1.05 + bells * g["bell"] * 0.9 + \
        stems["hat"] * g["hat"] * 1.2 + stems["crash"] * g["crash"] * 0.9
    return np.stack([left, right], axis=1)


# -- measurement ------------------------------------------------------------------------------
def k_weight(x):
    """ITU-R BS.1770 K-weighting (shelf + RLB high-pass), coefficients for 44.1 kHz."""
    f0, gdb, q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    k = math.tan(math.pi * f0 / SR)
    vh = 10 ** (gdb / 20)
    vb = vh ** 0.4996667741545416
    a0 = 1 + k / q + k * k
    y = lfilter([(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0],
                [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], x, axis=0)
    f0, q = 38.13547087602444, 0.5003270373238773
    k = math.tan(math.pi * f0 / SR)
    a0 = 1 + k / q + k * k
    return lfilter([1, -2, 1], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], y, axis=0)


def loudness(x):
    """Ungated K-weighted loudness, LUFS-like (whole file)."""
    y = k_weight(x)
    return -0.691 + 10 * np.log10(np.mean(np.sum(y ** 2, axis=1)) + 1e-18)


def phone_rms(x):
    m = x.mean(1) if x.ndim > 1 else x
    return bx.rms_db(bx.hp(m, 300.0, 2))


def peak_db(x):
    return 20 * np.log10(np.max(np.abs(x)) + 1e-12)


def master(x, ref_prof, target_lufs, phone_cap):
    x = x - x.mean(0)
    x, cut1 = bx.tame_lows(x)
    x = bx.tonal_match(x, ref_prof)
    x, cut2 = bx.tame_lows(x)
    for _ in range(12):                     # the limiter costs a little level: converge on the target
        over = max(loudness(x) - target_lufs, phone_rms(x) - phone_cap)
        x = x * 10 ** (-over / 20)
        x = bx.limit(x, bx.PEAK * 0.93, circular=True)
    return x, cut1 + cut2


def main():
    out = OUT
    if "--out" in sys.argv:
        out = sys.argv[sys.argv.index("--out") + 1]
    old = bx.decode(OLD)
    game = bx.decode(bx.MAIN)
    body = game[int((bx.DOWNBEAT0 + 8 * BAR) * SR):int((bx.DOWNBEAT0 + 47 * BAR) * SR)]
    ref_prof = bx.band_profile(body)
    raw = render()
    loop, low_cut = master(raw, ref_prof, loudness(old), phone_rms(body))
    pre, post = int(round(PRE * SR)), int(round(POST * SR))
    full = np.concatenate([loop[-pre:], loop, loop[:post]])
    bx.encode_mp3(full, out)
    dec = bx.decode(out)
    diff, seam_lv, inner_lv, wrap_diff = bx.seam_report(dec, PRE)
    ks, fs, bb = bx.key_report(loop)
    print(f"wrote {out}: {len(full) / SR:.3f} s ({BARS} bars at {bx.BPM} BPM), first downbeat {PRE} s, loop_offset {LOOP_OFFSET:.2f} s")
    rows = [("old cue (cutscene_mystery)", old), ("game track body", body), ("new cue (decoded)", dec)]
    print("| file | K-loudness | RMS dB | phone RMS dB (300 Hz HP) | peak dBFS | <150 Hz share |")
    for name, x in rows:
        print(f"| {name} | {loudness(x):.1f} | {bx.rms_db(x):.1f} | {phone_rms(x):.1f} | {peak_db(x):.1f} | {bx.low_share(x) * 100:.0f}% |")
    print(f"low shelf cut {low_cut:.1f} dB; key: {ks * 100:.0f}% of tonal energy on G A B D E, F# {fs * 100:.0f}%, B-flat {bb * 100:.1f}%;"
          f" tuning {bx.tuning_cents(loop):+.1f} cents")
    print(f"seam: loop point vs one loop earlier {diff:.1f} dB (codec noise only); 50 ms levels across the seam"
          f" {seam_lv[0]:.1f} to {seam_lv[1]:.1f} dB, across inner bar lines {inner_lv[0]:.1f} to {inner_lv[1]:.1f} dB;"
          f" native wrap at loop_offset {wrap_diff:.1f} dB")


if __name__ == "__main__":
    main()
