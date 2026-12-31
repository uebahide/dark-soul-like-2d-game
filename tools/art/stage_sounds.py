"""ステージを移る演出の音を作る【音楽担当のファイル】
使い方：python3 tools/art/stage_sounds.py（要る物は music_real.py と同じ）
  stage_leave.wav：門の光へ入り、画面が 0.8秒で閉じる（風が吸いこまれて、重い扉がしまる）
  stage_title.wav：黒い画面に行き先の札が 2.5秒出る（遠くの深いかねと、低い合唱のひと鳴り）
かね・合唱・太鼓は録音素材 MuseScore_General（assets/audio/CREDITS.txt）。風と扉のきしみは自作
"""
import os
import sys
import wave

import numpy as np

sys.argv = [sys.argv[0], '-']
import music_real as R

HZ, SR = R.HZ, 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'audio')
rs = np.random.RandomState(12)


def band(x, lo, hi):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / HZ)
    return np.fft.irfft(X / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6), len(x))


def inst(preset, notes, sec, shape=None):
    """録音の楽器を鳴らす。大きさは 1 にそろえる"""
    x = R.play(preset, notes, int(8 * HZ), shape=shape).mean(0)[:int(sec * HZ)]
    return x / np.abs(x).max()


def hall(x, sec, wet):
    k = int(sec * HZ)
    ir = band(rs.normal(0, 1, k), 90, 2600) * np.exp(-5.5 * np.arange(k) / k)
    ir[:int(.018 * HZ)] = 0
    n = len(x) + k
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)[:len(x)]
    return x + y / np.abs(y).max() * np.abs(x).max() * wet


def save(name, x, level, fade):
    """level＝いちばん大きい 0.1秒の平均"""
    n = int(len(x) * SR / HZ)
    x = np.fft.irfft(np.fft.rfft(x)[:n // 2 + 1], n) * n / len(x)
    x[:64] *= np.linspace(0, 1, 64)
    k = int(fade * SR)
    x[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    x *= level / np.sqrt(np.convolve(x ** 2, np.ones(3200) / 3200, 'same').max())
    x = np.where(np.abs(x) > .5, np.sign(x) * (.5 + .3 * np.tanh((np.abs(x) - .5) / .3)), x)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())


def leave():
    sec, shut = 1.35, .72
    n = int(sec * HZ)
    t = np.arange(n) / HZ
    noise = rs.normal(0, 1, n)
    rise = np.clip(t / shut, 0, 1)
    wind = np.zeros(n)                                              # 風：だんだん高く、強くなって、扉がしまると消える
    for i, (lo, hi) in enumerate(((180, 420), (350, 800), (650, 1500))):
        w = band(noise, lo, hi)
        wind += w / w.std() * np.exp(-((rise - (.45 + .27 * i)) / .3) ** 2) * (.9, .8, .5)[i]
    wind *= rise ** 1.3 * np.where(t < shut, 1, np.exp(-(t - shut) / .05))
    f = 78 + 34 * rise + 5 * np.sin(2 * np.pi * 6.3 * t)            # 扉のきしみ：つっかえながら動く、低いうなり
    ph = 2 * np.pi * np.cumsum(f) / HZ
    creak = sum(np.sin(ph * k + k) / k ** .7 for k in range(1, 9)) * (.55 + .45 * np.sign(np.sin(2 * np.pi * 17 * t + 2 * np.sin(9 * t))))
    creak = band(creak, 140, 1100) * np.clip(t / .25, 0, 1) * np.where(t < shut, 1, np.exp(-(t - shut) / .03))
    a = np.clip(t - shut, 0, None)                                  # しまる音：太鼓の録音と、石のぶつかる音
    on = t >= shut
    boom = np.zeros(n)
    d = inst((128, 48), [(0, 1.5, 35, 118), (0, 1.5, 41, 90)], sec - shut)
    boom[n - len(d):] = d
    stone = band(rs.normal(0, 1, n), 160, 1300)
    stone = stone / stone.std() * on * (np.exp(-a / .035) + .25 * np.exp(-a / .16))
    x = wind / np.abs(wind).max() * 1.0 + creak / np.abs(creak).max() * .3 + band(boom, 75, 5000) * .75 + stone / np.abs(stone).max() * .55
    save('stage_leave', hall(x, .9, .28), .16, .3)


def title():
    sec = 3.3
    n = int(sec * HZ)
    t = np.arange(n) / HZ
    bell = inst((0, 14), [(0, 6, 50, 96), (0, 6, 38, 100)], sec)     # かね：レの音を、1オクターブちがいで
    bell = band(bell, 60, 2300)                                      # 遠くで鳴っているように、高い音をけずる
    low = sum(g * np.sin(2 * np.pi * f * t + i) * np.exp(-t / r) for i, (f, g, r) in enumerate(((73.6, .5, 1.6), (147.4, .8, 1.3), (175.6, .6, 1.1), (221.2, .4, .8))))
    swell = [(i * .1, int(np.interp(i * .1, [0, .9, 1.7, 3.2], [18, 104, 100, 30]))) for i in range(33)]
    choir = inst((0, 52), [(0, 3.2, k, 92) for k in (38, 45, 50, 53)], sec, swell)   # 低い合唱：レ・ラ・レ・ファ（短い和音）
    chill = inst((0, 52), [(.7, 2.2, 51, 70)], sec, swell)           # うすく重なる、半音ちがいの声
    drum = inst((0, 47), [(0, 2, 38, 70)], sec)                      # かねといっしょに、低いティンパニ
    x = bell * .7 + low / np.abs(low).max() * .28 + choir * .62 + chill * .13 + drum * .35
    save('stage_title', hall(x, 2.0, .5), .16, 1.0)


leave()
title()
