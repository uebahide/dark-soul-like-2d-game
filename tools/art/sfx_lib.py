"""録音を重ねて効果音を作る道具【音楽担当のファイル】armor_steps.py・heavy_sfx.py が使う"""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'audio')
rs = np.random.RandomState(21)
cache = {}


def load(name):
    if name not in cache:
        r = subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(sys.argv[1], name), '-f', 'f32le', '-ac', '1', '-ar', str(SR), '-'],
                           capture_output=True, check=True)
        x = np.frombuffer(r.stdout, 'f4').astype(float)
        on = np.flatnonzero(np.abs(x) > .04 * np.abs(x).max())        # 前後の無音を切る
        x = x[max(0, on[0] - 32):on[-1] + 320]
        cache[name] = x / np.sqrt(np.convolve(x ** 2, np.ones(960) / 960, 'same').max())     # いちばん大きい 0.03秒をそろえる
    return cache[name]


def band(x, lo, hi):
    X = np.fft.rfft(np.concatenate([x, np.zeros(SR // 4)]))
    f = np.fft.rfftfreq(len(x) + SR // 4, 1 / SR)
    return np.fft.irfft(X / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6), len(x) + SR // 4)[:len(x)]


def put(out, name, at, gain, rate=1.0, start=0.0, length=9.0, lo=60, hi=9500):
    """録音 name を at 秒に重ねる。rate＝高さ（小さいほど重い）、start・length＝録音のどこを使うか"""
    x = load(name)
    x = np.interp(np.arange(0, len(x) - 1, rate), np.arange(len(x)), x)
    x = band(x, lo, hi)[int(start * SR):int((start + length) * SR)]
    k = min(len(x) // 2, int(.05 * SR))
    x[:48] *= np.linspace(0, 1, 48)
    x[-k:] *= np.linspace(1, 0, k)
    i = int(at * SR)
    x = x[:len(out) - i]
    out[i:i + len(x)] += x * gain


def save(name, x, level, fade):
    """level＝いちばん大きい 0.05秒の平均"""
    k = int(.16 * SR)                                                # 石の床の、ごく小さなはね返り
    ir = rs.normal(0, 1, k) * np.exp(-6 * np.arange(k) / k)
    ir[:int(.008 * SR)] = 0
    wet = np.convolve(x, ir)[:len(x)]
    x = x + wet / np.sqrt((ir ** 2).sum()) * .10
    k = int(fade * SR)
    x[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    x *= level / np.sqrt(np.convolve(x ** 2, np.ones(1600) / 1600, 'same').max())
    top = min(level * 3.2, .66)                                      # とがった「カチッ」だけをおさえる（.93 より大きくならない）
    x = np.where(np.abs(x) > top, np.sign(x) * (top + top * .4 * np.tanh((np.abs(x) - top) / (top * .4))), x)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())
