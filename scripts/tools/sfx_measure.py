"""Shared measurements for the Skybreaker sound tools (27/11, sound pass). Needs numpy.

The same rules are re-measured in GDScript by scripts/tools/SfxTest.gd, so keep the two in step:
  phone_level()  loudest 100 ms (10 ms hop) RMS after a 2nd-order 300 Hz high-pass, in dB.
                 A rough phone speaker. "Played level" = this + the volume_db the code passes.
  band_shares()  share of energy below 150 Hz and above 6 kHz, and in 2-5 kHz (the band a child's
                 ear is most sensitive to, where a sound turns harsh), DC and < 20 Hz excluded.
  pitch()        strongest spectral peak in the loudest 186 ms, nearest equal-tempered note, cents off.
"""
import math
import wave

import numpy as np

SR = 44100
NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
G_PENTA = {7, 9, 11, 2, 4}


def read_wav(path):
    with wave.open(path, "rb") as w:
        n, ch, sw, sr = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(n)
    assert sw == 2, path
    x = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32768.0
    if ch > 1:
        x = x.reshape(-1, ch).mean(1)
    assert sr == SR, (path, sr)
    return x


def write_wav(path, sig, channels=1):
    pcm = (np.clip(sig, -1.0, 1.0) * 32767).astype("<i2").tobytes()
    with wave.open(path, "wb") as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm)
    return len(pcm)


def biquad_hp(x, fc=300.0, q=0.70710678):
    """RBJ high-pass, direct form I. SfxTest.gd uses the same coefficients."""
    w0 = 2 * math.pi * fc / SR
    alpha = math.sin(w0) / (2 * q)
    cw = math.cos(w0)
    b0, b1, b2 = (1 + cw) / 2, -(1 + cw), (1 + cw) / 2
    a0, a1, a2 = 1 + alpha, -2 * cw, 1 - alpha
    b0, b1, b2, a1, a2 = b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0
    try:
        from scipy.signal import lfilter
        return lfilter([b0, b1, b2], [1.0, a1, a2], x)
    except ImportError:
        y = np.zeros_like(x)
        x1 = x2 = y1 = y2 = 0.0
        for i, v in enumerate(x):
            o = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
            x2, x1, y2, y1 = x1, v, y1, o
            y[i] = o
        return y


def db(v):
    return 20 * math.log10(max(float(v), 1e-12))


def phone_level(x):
    y = biquad_hp(np.asarray(x, dtype=np.float64))
    win, hop = int(0.1 * SR), int(0.01 * SR)
    if len(y) < win:
        y = np.concatenate([y, np.zeros(win - len(y))])
    c = np.concatenate([[0.0], np.cumsum(y * y)])
    best = 0.0
    for i in range(0, len(y) - win + 1, hop):
        best = max(best, c[i + win] - c[i])
    return db(math.sqrt(best / win))


def band_shares(x):
    x = np.asarray(x) - np.mean(x)
    p = np.abs(np.fft.rfft(x)) ** 2
    f = np.fft.rfftfreq(len(x), 1 / SR)
    tot = p[f >= 20].sum() + 1e-18
    return {"lt150": p[(f >= 20) & (f < 150)].sum() / tot,
            "b2_5k": p[(f >= 2000) & (f < 5000)].sum() / tot,
            "gt6k": p[f >= 6000].sum() / tot}


def note_of(freq):
    midi = 69 + 12 * math.log2(freq / 440.0)
    m = int(round(midi))
    return NAMES[m % 12] + str(m // 12 - 1), (midi - m) * 100.0, m % 12


def pitch(x, fmin=150.0, fmax=4200.0):
    """Strongest peak (parabolic interpolation on a zero-padded FFT) in the loudest 8192-sample window."""
    x = np.asarray(x)
    n = 8192
    if len(x) < n:
        x = np.concatenate([x, np.zeros(n - len(x))])
    c = np.concatenate([[0.0], np.cumsum(x * x)])
    starts = range(0, len(x) - n + 1, 512)
    s = max(starts, key=lambda i: c[i + n] - c[i])
    seg = x[s:s + n] * np.hanning(n)
    pad = 8 * n
    A = np.abs(np.fft.rfft(seg, pad))
    f = np.fft.rfftfreq(pad, 1 / SR)
    m = (f >= fmin) & (f <= fmax)
    k = np.argmax(np.where(m, A, 0))
    if 0 < k < len(A) - 1:
        a, b, g = np.log(A[k - 1] + 1e-12), np.log(A[k] + 1e-12), np.log(A[k + 1] + 1e-12)
        k = k + 0.5 * (a - g) / (a - 2 * b + g)
    freq = k * SR / pad
    name, cents, pc = note_of(freq)
    return freq, name, cents, pc


def describe(x):
    sh = band_shares(x)
    return {"dur": len(x) / SR, "peak_db": db(np.max(np.abs(x))), "rms_db": db(np.sqrt(np.mean(x * x))),
            "phone_db": phone_level(x), **sh}
