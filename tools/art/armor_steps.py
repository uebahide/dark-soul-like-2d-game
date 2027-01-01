"""主人公の足音（鎧のガシャン）を、録音から作る【音楽担当のファイル】
使い方：python3 tools/art/armor_steps.py 録音のフォルダ
  step_armor1〜6.wav：走る1歩（かたい足の「ガ」＋少しおくれて鎧がゆれる「シャン」）
  step_dash1〜4.wav ：ダッシュの1歩（重く、短く）
  land_armor1〜2.wav：高い所からの着地（鎧ぜんぶが鳴る）
  armor_move1〜3.wav：足音なしの、鎧がこすれる音（よじ登る・転がる など）
音量は 0dB で鳴らしてちょうどよいように、ファイルの側で決めてある
録音はどれも CC0（くわしくは assets/audio/CREDITS.txt）。下からダウンロードして開き、wav を全部1つのフォルダに入れる：
  https://opengameart.org/content/metal-footsteps-on-concrete （metal_steps_*.wav）
  https://opengameart.org/content/rpg-sound-pack （inventory の chainmail・armor-light・metal-small）
  https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library （boots-leather-*.wav）
"""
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
    top = level * 3.2                                                # とがった「カチッ」だけをおさえる
    x = np.where(np.abs(x) > top, np.sign(x) * (top + top * .4 * np.tanh((np.abs(x) - top) / (top * .4))), x)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())


def foot(n): return f'metal_steps_{n:02d}.wav'
def boot(n): return f'boots-leather-step-{n:02d}.wav'


CHAIN = ('chainmail1.wav', 'chainmail2.wav', 'armor-light.wav')
SMALL = ('metal-small1.wav', 'metal-small2.wav', 'metal-small3.wav')

for i, (f, b, c, s) in enumerate(((1, 1, 0, 0), (12, 2, 1, 1), (16, 3, 2, 2), (22, 1, 0, 1), (4, 2, 1, 0), (13, 3, 2, 1))):
    x = np.zeros(int(.42 * SR))                                      # 走る：右足と左足で、高さを少し変える
    r = (.86, .80)[i % 2] + rs.uniform(-.02, .02)
    put(x, foot(f), .0, .80, r)
    put(x, boot(b), .0, .55, 1.0, length=.16, hi=1200)
    put(x, CHAIN[c], .045, .85, r + .12, (.05, .0, .03)[c], .26)
    put(x, SMALL[s], .085, .16, r + .05, length=.18, hi=7000)
    save(f'step_armor{i + 1}', x, .058, .14)

for i, (f, b, c) in enumerate(((25, 1, 1), (24, 2, 0), (11, 3, 1), (18, 1, 2))):
    x = np.zeros(int(.36 * SR))                                      # ダッシュ：足は重く、鎧はすぐ鳴る
    r = (.76, .70)[i % 2]
    put(x, foot(f), .0, .95, r)
    put(x, boot(b), .0, .80, .9, length=.16, hi=1200)
    put(x, CHAIN[c], .025, .95, r + .18, (.05, .0, .03)[c], .22)
    put(x, SMALL[i % 3], .06, .18, r + .1, length=.14, hi=7000)
    save(f'step_dash{i + 1}', x, .078, .12)

for i in range(2):
    x = np.zeros(int(.75 * SR))                                      # 着地：両足がつづけて着いて、鎧ぜんぶが落ちる
    put(x, foot((9, 10)[i]), .0, 1.0, .62)
    put(x, foot((23, 7)[i]), .035, .7, .70)
    put(x, f'boots-leather-jump-{(1, 3)[i]:02d}.wav', .0, 1.0, .85, length=.3, hi=1200)
    put(x, 'chainmail2.wav', .03, 1.0, .78)
    put(x, 'armor-light.wav', .07, .7, .85)
    put(x, SMALL[i], .13, .2, .8, hi=7000)
    save(f'land_armor{i + 1}', x, .13, .25)

for i, c in enumerate(CHAIN):
    x = np.zeros(int(.5 * SR))                                       # 足音なし：鎧がこすれる
    put(x, c, .0, .9, .92)
    put(x, CHAIN[(i + 1) % 3], .12, .45, 1.0, length=.3)
    save(f'armor_move{i + 1}', x, .05, .2)
