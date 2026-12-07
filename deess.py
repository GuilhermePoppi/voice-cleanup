#!/usr/bin/env python3
"""Spectral de-esser: tames sibilance above a split frequency, frame by frame.

usage: deess.py IN.wav OUT.wav [--limit-db -12] [--passes 1]
       deess.py            (runs a self-test)
"""
import argparse
import sys

import numpy as np
import soundfile as sf


def deess(x, sr, lo=3500, limit_db=-12, ratio=8, max_cut_db=18, n=1024):
    hop = n // 4
    w = np.hanning(n)
    pad = np.concatenate([np.zeros(n), x, np.zeros(n)])
    frames = np.lib.stride_tricks.sliding_window_view(pad, n)[::hop] * w
    X = np.fft.rfft(frames, axis=1)
    f = np.fft.rfftfreq(n, 1 / sr)
    band = f >= lo
    p = np.abs(X) ** 2
    hf = p[:, band].sum(1) + 1e-12
    k = max(1, int(0.3 * sr / hop))
    ref = np.convolve(p.sum(1), np.ones(k) / k, mode="same") + 1e-12
    over_db = 10 * np.log10(hf / ref) - limit_db
    cut_db = np.clip(over_db * (1 - 1 / ratio), 0, max_cut_db)
    cut_db = np.maximum(cut_db, np.convolve(cut_db, np.ones(3) / 3, mode="same"))
    ramp = np.clip((f - lo * 0.8) / (lo * 0.2), 0, 1)
    gain = 10 ** (-cut_db[:, None] * ramp[None, :] / 20)
    y = np.fft.irfft(X * gain, n=n, axis=1) * w
    out = np.zeros(len(pad))
    norm = np.zeros(len(pad))
    for i, fr in enumerate(y):
        out[i * hop:i * hop + n] += fr
        norm[i * hop:i * hop + n] += w ** 2
    return (out / np.maximum(norm, 1e-8))[n:n + len(x)]


def selftest():
    sr = 48000
    t = np.arange(sr) / sr
    voice = 0.3 * np.sin(2 * np.pi * 200 * t)
    s = np.random.default_rng(0).normal(0, 0.3, sr) * (t > 0.5)
    y = deess(voice + s, sr)
    assert np.abs(y[: sr // 4] - voice[: sr // 4]).max() < 0.02
    assert np.std(y[3 * sr // 4:]) < np.std((voice + s)[3 * sr // 4:])
    print("ok")


def main():
    if len(sys.argv) == 1:
        return selftest()
    ap = argparse.ArgumentParser()
    ap.add_argument("inp")
    ap.add_argument("out")
    ap.add_argument("--limit-db", type=float, default=-12)
    ap.add_argument("--split", type=float, default=3500, help="Hz above which sibilance is detected")
    ap.add_argument("--passes", type=int, default=1)
    a = ap.parse_args()
    x, sr = sf.read(a.inp)
    x = x.mean(1) if x.ndim > 1 else x
    for _ in range(a.passes):
        x = deess(x, sr, lo=a.split, limit_db=a.limit_db)
    sf.write(a.out, x, sr, subtype="PCM_24")


if __name__ == "__main__":
    main()
