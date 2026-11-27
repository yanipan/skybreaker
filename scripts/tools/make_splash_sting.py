#!/usr/bin/env python3
"""Opening splash sting for Skybreaker (scripts/SplashTitle.gd plays it). Composed FIRST: the picture follows it.

    ~/.venvs/qshot/bin/python -I scripts/tools/make_splash_sting.py [--preview-dir docs/quality/after/splash]

Needs numpy, fluidsynth and ffmpeg. SoundFont: env SPLASH_SF (default the MuseScore General sf3 already on this
Mac, MIT licence). Writes assets/audio/music/splash_sting.wav (44.1 kHz, 16 bit, stereo) and, with
--preview-dir, splash_sting.m4a + splash_sting.mp3 for the owner. Prints the measurements and asserts them.

Key G major (the menu music, basic-bg-music.mp3, measured G major), 120 BPM, one beat = 0.5 s:
  0.00-1.50  rise: saw riser G3 -> G4 (pitch bend), noise whoosh, harp run up the G major scale, timpani roll
  1.50 HIT 1 Bm  (bass B,  top D5)  low tom    -> enemy 1 slides in
  2.00 HIT 2 C   (bass C,  top E5)  mid tom    -> enemy 2
  2.50 HIT 3 D   (bass D,  top F#5) high tom   -> enemy 3
  3.00 CHORD G major, glockenspiel run, choir, crash, electric crackle (the sky cracks) -> the title lands
  4.00 RADIO CHIRP: squelch + "bip-bip" D6 G6 (Kai taps her headset: the wink)
  4.50-6.00  the chord rings and fades to silence; the menu music starts on its own after the hand-over
The top line climbs by step D E F# to the home note G. The beat times are the constants in SplashTitle.gd
(HIT_SEC, CHORD_SEC, KAI_SEC); this file is the source of truth for them.
"""
import math, os, random, shutil, struct, subprocess, sys, tempfile, wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent.parent
OUT = ROOT / 'assets/audio/music/splash_sting.wav'
SF = Path(os.environ.get('SPLASH_SF', str(Path.home() / 'FleetDuel/tools/soundfont/MuseScore_General.sf3')))
RATE, PPQ, BPM = 44100, 480, 120
BEAT = 60.0 / BPM
LENGTH_SEC = 6.0
FADE_FROM_SEC = 4.9
TARGET_LUFS, MAX_TP = -14.0, -1.0
HIT_SEC = (1.5, 2.0, 2.5)
CHORD_SEC = 3.0
KAI_SEC = 4.0
G_MAJOR = {7, 9, 11, 0, 2, 4, 6}
NAMES = ['C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B']

for cmd in ('fluidsynth', 'ffmpeg'):
    if not shutil.which(cmd):
        raise SystemExit('Missing executable: ' + cmd)
if not SF.is_file():
    raise SystemExit('Missing SoundFont: %s (set SPLASH_SF)' % SF)


def run(args):
    p = subprocess.run([str(x) for x in args], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if p.returncode:
        raise RuntimeError('Command failed: ' + ' '.join(map(str, args)) + '\n' + p.stderr.decode(errors='replace')[-2000:])
    return p.stderr.decode(errors='replace')


def vlq(n):
    b = [n & 127]
    n >>= 7
    while n:
        b.insert(0, 128 | (n & 127))
        n >>= 7
    return bytes(b)


def note_name(p):
    return NAMES[p % 12] + str(p // 12 - 1)


# ---------------------------------------------------------------- score
class Score:
    def __init__(self):
        self.parts, self.notes, self.extra = {}, [], []
        self.rnd = random.Random(1907)

    def part(self, ch, program, vol, pan=64, rev=40, cho=0):
        self.parts[ch] = (program, vol, pan, rev, cho)

    def n(self, ch, pitch, beat, dur, vel, h=3):
        assert ch in self.parts and 0 <= pitch <= 127
        if ch != 9:
            assert pitch % 12 in G_MAJOR, ('outside G major', ch, note_name(pitch), beat)
        on = max(0, round(beat * PPQ) + self.rnd.randint(-h, h))
        off = max(on + 20, round((beat + dur) * PPQ))
        self.notes.append([ch, pitch, on, off, max(1, min(127, round(vel) + self.rnd.randint(-3, 3)))])

    def d(self, pitch, beat, vel):
        self.n(9, pitch, beat, 0.2, vel, h=0)

    def cc(self, ch, beat, num, val):
        self.extra.append((round(beat * PPQ), 0, bytes([0xB0 + ch, num, max(0, min(127, round(val)))])))

    def bend(self, ch, beat, val):
        x = max(0, min(16383, round(8192 + val * 8191)))
        self.extra.append((round(beat * PPQ), 0, bytes([0xE0 + ch, x & 127, x >> 7])))

    def pitch_share(self):
        w = [0.0] * 12
        for ch, p, on, off, v in self.notes:
            if ch != 9:
                w[p % 12] += (off - on) * v
        t = sum(w) or 1.0
        return [x / t for x in w]

    def write(self, path):
        ev = [(0, 0, b'\xff\x51\x03' + round(60e6 / BPM).to_bytes(3, 'big'))]
        for ch, (prog, vol, pan, rev, cho) in self.parts.items():
            ev += [(0, 0, bytes([0xC0 + ch, prog])), (0, 0, bytes([0xB0 + ch, 7, vol])), (0, 0, bytes([0xB0 + ch, 10, pan])),
                   (0, 0, bytes([0xB0 + ch, 91, rev])), (0, 0, bytes([0xB0 + ch, 93, cho]))]
        ev += self.extra
        notes = sorted(self.notes, key=lambda x: (x[0], x[1], x[2]))
        keep = []
        for nt in notes:   # the same pitch on one channel may not overlap itself
            if keep and keep[-1][0] == nt[0] and keep[-1][1] == nt[1] and keep[-1][3] >= nt[2]:
                keep[-1][3] = nt[2] - 5
            keep.append(nt)
        for ch, p, on, off, v in keep:
            ev += [(on, 2, bytes([0x90 + ch, p, v])), (off, 1, bytes([0x80 + ch, p, 0]))]
        ev.sort(key=lambda x: (x[0], x[1]))
        data, last = bytearray(), 0
        for t, _, msg in ev:
            data += vlq(t - last) + msg
            last = t
        end = round((LENGTH_SEC / BEAT + 2) * PPQ)
        data += vlq(max(0, end - last)) + b'\xff\x2f\x00'
        Path(path).write_bytes(b'MThd' + struct.pack('>IHHH', 6, 0, 1, PPQ) + b'MTrk' + struct.pack('>I', len(data)) + data)


def chord_tones(pcs, lo, count):
    out, p = [], lo
    while len(out) < count:
        if p % 12 in pcs:
            out.append(p)
        p += 1
    return out


HITS = (  # (beat, pitch classes, bass note, top note, tom)
    (HIT_SEC[0] / BEAT, (11, 2, 6), 35, 74, 45),   # Bm, B1, D5, low tom
    (HIT_SEC[1] / BEAT, (0, 4, 7), 36, 76, 47),    # C,  C2, E5, mid tom
    (HIT_SEC[2] / BEAT, (2, 6, 9), 38, 78, 50),    # D,  D2, F#5, high tom
)
CHORD_TOP = 79   # G5


def score():
    s = Score()
    s.part(0, 81, 100, 64, 50)        # saw lead: the riser
    s.part(1, 46, 96, 44, 60)         # harp run
    s.part(2, 61, 118, 64, 45)        # brass section
    s.part(3, 62, 100, 70, 40, 30)    # synth brass (arcade edge)
    s.part(4, 38, 112, 64, 5)         # synth bass
    s.part(5, 47, 120, 64, 40)        # timpani
    s.part(6, 48, 100, 58, 60)        # strings
    s.part(7, 9, 100, 80, 60)         # glockenspiel
    s.part(8, 80, 92, 64, 20)         # square lead: arrival blips + the radio "bip-bip"
    s.part(10, 52, 84, 64, 70)        # choir aahs
    s.part(11, 44, 84, 64, 60)        # tremolo strings under the rise
    s.part(9, 16, 120, 64, 25)        # drums (power kit)
    # Rise (beats 0-3): saw bent up an octave, its level swelling; harp run; tremolo swell; timpani roll.
    for num, val in ((101, 0), (100, 0), (6, 12), (38, 0)):
        s.cc(0, 0, num, val)
    for k in range(49):
        t = k / 16.0
        s.bend(0, t, -1 + (t / 3.0) ** 1.4)
        s.cc(0, t, 11, 24 + 90 * (t / 3.0))
    s.n(0, 67, 0, 2.95, 92, h=0)
    s.bend(0, 3.02, 0)
    scale = [p for p in range(55, 87) if p % 12 in G_MAJOR]
    for k, p in enumerate(scale):
        s.n(1, p, 1.2 + k * (1.7 / len(scale)), 0.5, 54 + 2.2 * k, h=1)
    for k in range(25):
        s.cc(11, k / 8.0, 11, 20 + 100 * (k / 24.0))
    for p in (55, 62, 67):
        s.n(11, p, 0, 2.95, 80, h=0)
    b = 1.5
    while b < 2.95:
        s.n(5, 43, b, 0.12, 40 + 70 * (b - 1.5) / 1.5, h=0)
        b += 0.125
    # Three hits climbing by step: Bm (D5), C (E5), D (F#5).
    for beat, pcs, bass, top, tom in HITS:
        under = [p for p in chord_tones(pcs, 55, 5) if p < top]
        hold = 0.75 if beat < 5 else 0.5     # a breath before the chord
        for p in under[-3:] + [top]:
            s.n(2, p, beat, hold, 116)
        for p in chord_tones(pcs, 60, 4):
            s.n(3, p, beat, 0.55, 104)
        for p in (top - 12, top):
            s.n(6, p, beat, hold, 108)
        s.n(4, bass + 12, beat, hold, 118)
        s.n(4, bass, beat, hold, 96)
        s.n(5, bass + 12 if bass + 12 <= 50 else bass, beat, hold, 118)
        s.n(8, top + 12, beat, 0.18, 92, h=0)
        for dp, v in ((36, 124), (38, 112), (tom, 118)):
            s.d(dp, beat, v)
        if beat != HITS[1][0]:
            s.d(49, beat, 104)
    # The chord: G major, held and ringing.
    cb = CHORD_SEC / BEAT
    for p in (43, 55, 59, 62, 67, 71, 79):
        s.n(2, p, cb, 4.2, 120)
    for p in (67, 71, 79):
        s.n(3, p, cb, 3.2, 104)
    for p in (67, 71, 79, 83):
        s.n(6, p, cb, 4.4, 104)
    for p in (67, 71, 79):
        s.n(10, p, cb + 0.05, 4.0, 96)
    s.n(4, 43, cb, 3.4, 120)
    s.n(4, 31, cb, 3.0, 92)
    s.n(5, 43, cb, 1.2, 124)
    s.n(5, 43, cb + 2.0, 1.0, 70)
    for k, p in enumerate((91, 95, 98, 103, 98, 103, 107)):
        s.n(7, p, cb + k * 0.25, 0.8, 100 + k, h=1)
    for dp, v in ((36, 127), (38, 118), (49, 124), (57, 110), (41, 100)):
        s.d(dp, cb, v)
    # Kai's radio chirp: "bip-bip" D6 G6 on the square lead, doubled by the glockenspiel.
    kb = KAI_SEC / BEAT
    for p, t, v in ((86, kb, 104), (91, kb + 0.25, 112)):
        s.n(8, p, t, 0.16, v, h=0)
        s.n(7, p + 12, t, 0.3, 92, h=0)
    return s


# ---------------------------------------------------------------- synthesised layers (numpy)
def band_noise(n, f0, f1, q, seed):
    """Noise through a resonant state-variable band-pass sweeping f0 -> f1 (exponential)."""
    rnd = np.random.default_rng(seed)
    x = rnd.uniform(-1, 1, n)
    out = np.empty(n)
    lo = bp = 0.0
    freqs = f0 * (f1 / f0) ** (np.arange(n) / max(1, n - 1))
    fs = 2 * np.sin(np.pi * np.minimum(freqs, 12000) / RATE)
    damp = 1.0 / q
    for i in range(n):
        f = fs[i]
        hi = x[i] - lo - damp * bp
        bp += f * hi
        lo += f * bp
        out[i] = bp
    return out


def layers(n):
    """Whoosh under the rise, the electric crackle of the sky cracking on the chord, the radio squelch."""
    mix = np.zeros((n, 2))
    # whoosh 0.05 -> 1.5 s, rising, cut on the first hit
    a, b = int(0.05 * RATE), int(HIT_SEC[0] * RATE)
    w = band_noise(b - a, 260, 7000, 2.2, 5)
    x = np.linspace(0, 1, b - a)
    env = x ** 2.0 * np.minimum(1.0, (1 - x) * 40)
    w = w * env
    w /= np.abs(w).max() + 1e-9
    mix[a:b, 0] += w * 0.30
    mix[a:b, 1] += np.roll(w, 90) * 0.30
    # crackle on the chord: sparse sharp clicks through a high band, decaying over 0.6 s
    a = int(CHORD_SEC * RATE)
    m = int(0.65 * RATE)
    rnd = np.random.default_rng(11)
    clicks = np.zeros(m)
    t = 0
    while t < m:
        clicks[t] = rnd.uniform(0.4, 1.0) * rnd.choice((-1, 1))
        t += int(rnd.uniform(0.004, 0.03) * RATE * (1 + 3 * t / m))
    sizzle = band_noise(m, 5200, 2600, 4.0, 12)
    crack = np.convolve(clicks, np.exp(-np.arange(200) / 18.0), mode='same') + sizzle * 1.6
    crack *= np.exp(-np.arange(m) / (0.18 * RATE))
    crack /= np.abs(crack).max() + 1e-9
    mix[a:a + m, 0] += crack * 0.16
    mix[a:a + m, 1] += np.roll(crack, 140) * 0.16
    # radio squelch just before the chirp: a short band of noise, opening and closing
    a = int((KAI_SEC - 0.07) * RATE)
    m = int(0.07 * RATE)
    sq = band_noise(m, 1800, 2400, 3.0, 13) * np.sin(np.linspace(0, np.pi, m)) ** 0.5
    sq /= np.abs(sq).max() + 1e-9
    mix[a:a + m, :] += (sq * 0.12)[:, None]
    return mix


# ---------------------------------------------------------------- audio helpers
def read_wav_f32(path):
    p = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(path), '-f', 'f32le', '-ac', '2', '-ar', str(RATE), '-'],
                       stdout=subprocess.PIPE, check=True)
    return np.frombuffer(p.stdout, dtype='<f4').reshape(-1, 2).astype(np.float64)


def write_f32(path, a):
    raw = Path(str(path) + '.f32')
    raw.write_bytes(a.astype('<f4').tobytes())
    run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', RATE, '-ac', 2, '-i', raw, '-c:a', 'pcm_f32le', path])
    raw.unlink()


def measure(path):
    err = run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-filter_complex', 'ebur128=peak=true', '-f', 'null', '-'])
    out = {}
    for line in err.split('Summary:')[-1].splitlines():
        z = line.strip().split()
        if len(z) >= 2 and z[0] in ('I:', 'Peak:'):
            out[z[0][:-1]] = float(z[1])
    return out['I'], out['Peak']


def chain(pre, limit):
    return ('volume=%.3fdB,highpass=f=40,equalizer=f=180:t=q:w=1:g=-2,treble=g=1.5:f=6000,'
            'acompressor=threshold=0.12:ratio=2.5:attack=10:release=160:makeup=1.4:knee=4,'
            'alimiter=limit=%.4f:attack=3:release=80:level=0' % (pre, limit))


def strongest_note(a, t0, t1, lo=150, hi=2200):
    """Loudest pitch (by spectrum peak, lo - hi Hz) in [t0, t1) s; name and cents off."""
    seg = a[int(t0 * RATE):int(t1 * RATE)].mean(axis=1)
    seg = seg * np.hanning(len(seg))
    spec = np.abs(np.fft.rfft(seg, 1 << 17))
    f = np.fft.rfftfreq(1 << 17, 1 / RATE)
    band = (f > lo) & (f < hi)
    fpk = f[band][np.argmax(spec[band])]
    midi = 69 + 12 * math.log2(fpk / 440.0)
    p = int(round(midi))
    return note_name(p), round((midi - p) * 100), p


def chroma(a):
    seg = a.mean(axis=1)
    w = [0.0] * 12
    hop = 8192
    win = np.hanning(hop)
    f = np.fft.rfftfreq(hop, 1 / RATE)
    ok = (f > 80) & (f < 4000)
    pcs = (np.round(69 + 12 * np.log2(f[ok] / 440.0)).astype(int)) % 12
    for i in range(0, len(seg) - hop, hop // 2):
        sp = np.abs(np.fft.rfft(seg[i:i + hop] * win))[ok] ** 2
        for k in range(12):
            w[k] += sp[pcs == k].sum()
    t = sum(w) or 1.0
    return [x / t for x in w]


def key_of(share):
    """Krumhansl major/minor profiles; returns the best key name."""
    major = [6.35, 2.23, 3.48, 2.33, 4.38, 4.09, 2.52, 5.19, 2.39, 3.66, 2.29, 2.88]
    minor = [6.33, 2.68, 3.52, 5.38, 2.60, 3.53, 2.54, 4.75, 3.98, 2.69, 3.34, 3.17]
    best = None
    for r in range(12):
        for prof, kind in ((major, 'major'), (minor, 'minor')):
            rot = [prof[(i - r) % 12] for i in range(12)]
            c = float(np.corrcoef(rot, share)[0, 1])
            if best is None or c > best[0]:
                best = (c, NAMES[r] + ' ' + kind)
    return best[1], best[0]


def band_share(a, lo, hi):
    seg = a.mean(axis=1)
    sp = np.abs(np.fft.rfft(seg)) ** 2
    f = np.fft.rfftfreq(len(seg), 1 / RATE)
    return float(sp[(f >= lo) & (f < hi)].sum() / sp.sum())


def onset(a, t_hint, win=0.04):
    """Where the attack is heard: the first 2 ms block after t_hint - win whose RMS is 6 dB over the RMS of
    the 30 ms before it. Returns seconds (nan if there is no such jump)."""
    seg = a.mean(axis=1)
    blk = int(0.002 * RATE)
    i0 = int((t_hint - win - 0.03) * RATE)
    r = np.array([np.sqrt((seg[i0 + k * blk:i0 + (k + 1) * blk] ** 2).mean()) for k in range(int((2 * win + 0.03) / 0.002))])
    for k in range(15, len(r)):
        if r[k] > 2.0 * np.sqrt((r[k - 15:k] ** 2).mean()):
            return (i0 + k * blk) / RATE
    return float('nan')


def main():
    preview = None
    if '--preview-dir' in sys.argv:
        preview = Path(sys.argv[sys.argv.index('--preview-dir') + 1])
        if not preview.is_absolute():
            preview = ROOT / preview
    tmp = Path(tempfile.mkdtemp(prefix='sb_sting_'))
    try:
        s = score()
        mid, raw = tmp / 'sting.mid', tmp / 'raw.wav'
        s.write(mid)
        run(['fluidsynth', '-ni', '-F', raw, '-r', RATE, '-O', 'float', '-g', '0.5', SF, mid])
        a = read_wav_f32(raw)
        n = int(LENGTH_SEC * RATE)
        a = np.pad(a, ((0, max(0, n - len(a))), (0, 0)))[:n]
        a = a / (np.abs(a).max() + 1e-9) * 0.5 + layers(n) * 0.5
        mixed = tmp / 'mix.wav'
        write_f32(mixed, a)
        loud0, _ = measure(mixed)
        pre, limit_db = TARGET_LUFS - loud0, -1.6
        cut = tmp / 'cut.wav'
        for _ in range(8):
            mast = tmp / 'mast.wav'
            run(['ffmpeg', '-v', 'error', '-y', '-i', mixed, '-af', chain(pre, 10 ** (limit_db / 20)), '-c:a', 'pcm_f32le', mast])
            b = read_wav_f32(mast)[:n]
            fade = np.ones(n)
            f0 = int(FADE_FROM_SEC * RATE)
            fade[f0:] = np.cos(np.linspace(0, np.pi / 2, n - f0)) ** 2
            fade[:64] = np.linspace(0, 1, 64)
            b = b * fade[:, None]
            write_f32(cut, b)
            loud, peak = measure(cut)
            if peak > MAX_TP - 0.2:
                limit_db -= max(0.3, peak - (MAX_TP - 0.4))
                continue
            if abs(loud - TARGET_LUFS) < 0.2:
                break
            pre += TARGET_LUFS - loud
        OUT.parent.mkdir(parents=True, exist_ok=True)
        run(['ffmpeg', '-v', 'error', '-y', '-i', cut, '-c:a', 'pcm_s16le', '-ar', RATE, OUT])
        if preview is not None:
            preview.mkdir(parents=True, exist_ok=True)
            run(['ffmpeg', '-v', 'error', '-y', '-i', OUT, '-c:a', 'aac', '-b:a', '192k', preview / 'splash_sting.m4a'])
            run(['ffmpeg', '-v', 'error', '-y', '-i', OUT, '-c:a', 'libmp3lame', '-b:a', '192k', preview / 'splash_sting.mp3'])
        report(s)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def report(s):
    a = read_wav_f32(OUT)
    loud, peak = measure(OUT)
    sample_peak = float(np.abs(a).max())
    clipped = int((np.abs(a) >= 0.999).sum())
    print('splash_sting.wav | %.3f s | %d KB | I %.1f LUFS | TP %.1f dBTP | sample peak %.2f dBFS | clipped %d'
          % (len(a) / RATE, OUT.stat().st_size // 1024, loud, peak, 20 * math.log10(sample_peak), clipped))
    score_key = key_of(s.pitch_share())
    audio_key = key_of(chroma(a[int(HIT_SEC[0] * RATE):]))   # from the first hit (the riser glides through every pitch)
    print('key: score %s (r=%.2f), audio chroma %s (r=%.2f)' % (score_key[0], score_key[1], audio_key[0], audio_key[1]))
    ok_hits = True
    for i, (beat, pcs, bass, top, tom) in enumerate(HITS):
        t = beat * BEAT
        name, cents, p = strongest_note(a, t + 0.03, t + 0.33)
        on = onset(a, t)
        print('hit %d at %.2f s: written %s chord, top %s; strongest heard %s %+d c; onset %.3f s'
              % (i + 1, t, ['Bm', 'C', 'D'][i], note_name(top), name, cents, on))
        ok_hits = ok_hits and p % 12 in pcs and abs(on - t) < 0.03
    name, cents, p = strongest_note(a, CHORD_SEC + 0.05, CHORD_SEC + 0.6)
    on = onset(a, CHORD_SEC)
    print('chord at %.2f s: G major, top %s; strongest heard %s %+d c; onset %.3f s' % (CHORD_SEC, note_name(CHORD_TOP), name, cents, on))
    ok_chord = p % 12 in (7, 11, 2) and abs(on - CHORD_SEC) < 0.03
    name, cents, p = strongest_note(a, KAI_SEC, KAI_SEC + 0.3, 1000, 2200)
    print('radio chirp at %.2f s: D6 G6 written; strongest heard above 1 kHz %s %+d c' % (KAI_SEC, name, cents))
    ok_chord = ok_chord and p % 12 in (2, 7)
    lows = band_share(a, 20, 150)
    phone = band_share(a, 300, 20000)
    print('energy below 150 Hz (lost on a phone speaker): %.0f%%; 300 Hz and up (what a phone plays): %.0f%%' % (lows * 100, phone * 100))
    tail = 20 * math.log10(np.sqrt((a[-int(0.2 * RATE):] ** 2).mean()) + 1e-12)
    print('last 200 ms RMS %.1f dB (the menu music starts after it)' % tail)
    assert clipped == 0 and peak < MAX_TP, 'clipping or true peak'
    assert abs(loud - TARGET_LUFS) < 1.0, 'loudness'
    assert score_key[0] == 'G major' and audio_key[0] == 'G major', 'key'
    assert ok_hits and ok_chord, 'hit notes / onsets'
    assert lows < 0.35, 'too much low end for phone speakers'
    assert tail < -45, 'the end must be (near) silent'
    print('PASS: key, hits, chord, level, true peak, low end, silent end')


if __name__ == '__main__':
    main()
