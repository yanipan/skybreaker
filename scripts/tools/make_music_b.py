"""Section B for the game track (27/11 sound pass). Needs numpy + scipy and ffmpeg (libmp3lame).

    python3 scripts/tools/make_music_b.py

basic-bg-music.mp3 is the only game track: 90 s, G major, 129.995 bpm, first downbeat 0.0115 s,
an 8-bar intro, a body of bars 8-46 (a 4-bar cycle Am7 | G | G | G) and a fade. AudioManager loops the
body and alternates it with this file, so a 50-minute run is not one 72 s phrase forty times.

Section B = 16 bars, same key and tempo, built from the track itself so it sounds like the same band:
  bars 0-7    a breakdown: original bars 16-23 behind a 750 Hz low-pass (zero phase), a little quieter,
              with a bell arpeggio on top (the coin bell from make_arcade_sfx.py, so music and pickups
              share a voice). Arpeggio notes are G, A, D, E only: the track borrows B-flat from 15 s on,
              so B is left out (sound_review.md finding 11).
  bars 8-15   original bars 24-31; the filter opens back up (dry/filtered crossfade, both zero phase,
              so no comb filtering) and a soft riser leads into the drop at the body's bar 8.
File layout: 0.25 s pre-roll (the end of original bar 15), the 16 bars, 0.45 s tail for the fade-out.
The first downbeat is at 0.25 s (AudioManager.BG_B_FIRST_DOWNBEAT_SEC). The original file is untouched.
"""
import os
import subprocess
import sys

import numpy as np
from scipy.signal import butter, sosfiltfilt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
_argv = sys.argv
sys.argv = [_argv[0], os.devnull]
import make_arcade_sfx as k     # noqa: E402
sys.argv = _argv

SR = 44100
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(ROOT, "assets/audio/music/basic-bg-music.mp3")
OUT = os.path.join(ROOT, "assets/audio/music/bg_music_b.mp3")
BPM = 129.995
BAR = 240.0 / BPM
BEAT = BAR / 4
DOWNBEAT0 = 0.0115
PRE, POST = 0.25, 0.45
BARS = 16
SRC_FIRST_BAR = 16


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64).reshape(-1, 2)


def encode(sig, path):
    pcm = np.clip(sig, -1, 1).astype(np.float32).tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libmp3lame", "-b:a", "192k", path], input=pcm, check=True)


def smooth(x):
    x = np.clip(x, 0.0, 1.0)
    return 0.5 - 0.5 * np.cos(np.pi * x)


def rms_db(x):
    return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)


def build():
    src = decode(SRC)
    t0 = DOWNBEAT0 + SRC_FIRST_BAR * BAR - PRE
    n = int(round((PRE + BARS * BAR + POST) * SR))
    i0 = int(round(t0 * SR))
    dry = src[i0:i0 + n].copy()
    body_ref = src[int((DOWNBEAT0 + 8 * BAR) * SR):int((DOWNBEAT0 + 47 * BAR) * SR)]
    sos = butter(4, 750, "lowpass", fs=SR, output="sos")
    wet = np.stack([sosfiltfilt(sos, dry[:, c]) for c in range(2)], axis=1)
    t = np.arange(n) / SR - PRE             # 0 = first downbeat of B
    b = t / BAR                             # position in bars
    # 1 = dry, 0 = filtered: dry pre-roll, into the breakdown over one beat, open again over bars 8-15.5
    m = np.where(b < 0, 1.0, 1.0 - smooth(b * 4.0))
    m = np.where(b >= 8, smooth((b - 8) / 7.5), m)
    # the filtered part gets back half of what the filter took, so the breakdown sits ~3 dB under the body
    lost = rms_db(dry[(b >= 0) & (b < 8)]) - rms_db(wet[(b >= 0) & (b < 8)])
    wet *= 10 ** ((lost - 3.0) / 20)
    mixd = wet * (1 - m)[:, None] + dry * m[:, None]
    # bell arpeggio, eighth notes; cycle per bar like the track: Am7 | G | G | G
    am = ["A5", "E5", "G5", "E5", "A5", "E6", "D6", "E5"]
    gg = ["G5", "D5", "E5", "D5", "G5", "D6", "E6", "D5"]
    arp = np.zeros(n)
    for bar in range(BARS):
        if bar == 0 or bar >= 15:
            continue
        pat = am if bar % 4 == 0 else gg
        vel = 0.55 if bar < 4 else (0.8 if bar < 12 else 0.8 * (15 - bar) / 3)
        for j, name in enumerate(pat):
            at = PRE + (bar * 8 + j) * BEAT / 2
            note = k.coin_bell(name, 0.32, gain_hi=0.4) * vel * (1.0 if j % 2 == 0 else 0.7)
            s = int(round(at * SR))
            e = min(n, s + len(note))
            arp[s:e] += note[:e - s]
    arp = k.room(arp, wet=0.25, tail=0.0)[:n]
    # soft riser over the last two bars, cut at the downbeat of the next section
    r = np.zeros(n)
    rs, re = int((PRE + 14 * BAR) * SR), int((PRE + 16 * BAR) * SR)
    noise = np.random.default_rng(7).uniform(-1, 1, re - rs)
    noise = noise - k.lowpass(noise, 2500)
    r[rs:re] = noise * np.linspace(0, 1, re - rs) ** 3
    arp_gain = 10 ** ((rms_db(body_ref) - 15.0) / 20) / (np.sqrt(np.mean(arp[int(PRE * SR):] ** 2)) + 1e-9)
    riser_gain = 10 ** ((rms_db(body_ref) - 22.0) / 20) / (np.sqrt(np.mean(r[rs:re] ** 2)) + 1e-9)
    add = arp * arp_gain + r * riser_gain
    out = mixd + np.stack([add * 0.95, add * 1.0], axis=1)     # a hair wider than mono
    peak = np.max(np.abs(out))
    if peak > 0.98:
        out *= 0.98 / peak
    out[-int(0.02 * SR):] *= np.linspace(1, 0, int(0.02 * SR))[:, None]
    return out, body_ref, b


def main():
    out, body_ref, b = build()
    encode(out, OUT)
    print(f"wrote {OUT}: {len(out) / SR:.3f} s, first downbeat {PRE} s, end bar line {PRE + BARS * BAR:.4f} s")
    print(f"body RMS {rms_db(body_ref):.1f} dB | B bars 0-7 {rms_db(out[(b >= 0) & (b < 8)]):.1f} dB, "
          f"bars 8-15 {rms_db(out[(b >= 8) & (b < 16)]):.1f} dB, peak {20 * np.log10(np.max(np.abs(out))):.1f} dBFS")


if __name__ == "__main__":
    main()
