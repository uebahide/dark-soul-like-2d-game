"""墓守の大狼の、さびた弔いのかね（assets/audio/bell.wav）を作る。自作【音楽担当のファイル】
使い方：python3 tools/art/bell_sound.py
"""
import os, wave
import numpy as np
SR = 32000; D = 2.8; rs = np.random.RandomState(9); n = int(SR * D); t = np.arange(n) / SR; B = 165.0      # B＝かねの高さ
def band(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6), len(x))
x = np.zeros(n)
# かねの響き：（高さの倍率, 強さ, 消えるまでの秒）。2本ずつ少しずらして、うなりを出す
for m, g, r in ((.5, .4, 1.5), (1, .6, 1.1), (1.19, .95, 1.0), (1.52, .6, .8), (2.02, 1.1, .8), (2.71, .7, .5), (3.05, .55, .4), (4.17, .45, .28), (5.4, .3, .18), (6.8, .2, .11)):
    for k in (-1, 1): x += g * .5 * np.sin(2 * np.pi * B * m * (1 + k * rs.uniform(.002, .006)) * t + rs.uniform(0, 6)) * np.exp(-t / r)
rust = band(rs.uniform(-1, 1, n), 500, 2600); rust /= np.abs(rust).max()                                     # さび：ふるえるたびに、ざらっと鳴る
x += rust * np.clip(np.sin(2 * np.pi * B * .5 * t), 0, 1) ** 3 * np.exp(-t / .3) * .7
hit = band(rs.uniform(-1, 1, n), 150, 1800); x += hit / np.abs(hit).max() * np.exp(-t / .018) * 1.1           # 打った瞬間
k = int(SR * 1.2); ir = band(rs.normal(0, 1, k), 120, 1800) * np.exp(-5 * np.arange(k) / k); ir[:int(.02 * SR)] = 0; N = n + k   # 墓地に広がる響き
y = np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(ir, N), N)[:n]; x = x / np.abs(x).max() + y / np.abs(y).max() * .3
x = np.tanh(x * 1.6); x *= np.minimum(1, t / .002) * np.minimum(1, (D - t) / .5); x = x / np.abs(x).max() * .8
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'audio', 'bell.wav')
with wave.open(p, 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
