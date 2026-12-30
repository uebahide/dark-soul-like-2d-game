"""主人公の声（男性・女性）を、人が演じた録音から作る。
使い方：python3 tools/art/hero_voice.py 録音のフォルダ
出る物：assets/audio/hero_male_場面番号.wav・hero_female_場面番号.wav（32000Hz・モノラル）
録音（くわしくは assets/audio/CREDITS.txt）は、下の2ページからダウンロードして1つのフォルダに入れる（zip は開いて、中の wav を入れる）：
  https://opengameart.org/content/voice-pack%E2%94%82universal-spurts （CC BY 4.0、男性。7z の中の wav）
  https://opengameart.org/content/female-warrior-grunts （CC BY 3.0）
女性はユーザーが聞きくらべて選んだ人（2026-12-30）。男性は、前の人（HaelDB）が「全部苦しんでる声に聞こえる」ので、かけ声の録音に変えた。
同じ女性の別の録音（female warrior cheer）は、笑い声や「yes」という言葉が入っているので使わない。
転がる・ジャンプには、苦しそうな声を使わない。
声の長さと高さを変えるのに pyworld を使う（pip install pyworld）。
"""
import os
import subprocess
import sys
import wave

import numpy as np
import pyworld

SR = 32000
OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'audio')
S = 'Grunts%20HD%20Deep.mp3'

# 場面：(録音, はじめの秒, 終わりの秒, 高さ)。高さ .95 が、選んでもらった見本と同じ
MALE = {
    'attack1': ('(attack)_12.wav', .01, .36, .97), 'attack2': ('(attack)_19.wav', .0, .44, .97), 'attack3': ('(attack)_06.wav', .03, .38, .97),
    'heavy1': ('(attack)_14.wav', .02, .70, .95), 'heavy2': ('(attack)_14.wav', .02, .70, .95),  # heavy1 と同じ声（(attack)_11 は、ユーザーが「いらない」）
    'jump1': ('(jumping)_05.wav', .04, .24, .97), 'jump2': ('(jumping)_03.wav', .03, .26, 1.0),
    'dodge1': ('(jumping)_06.wav', .02, .21, .97), 'dodge2': ('(jumping)_01.wav', .02, .19, .97),
    'cast1': ('Haa_01.wav', .03, .72, .97), 'cast2': ('(release)_14.wav', .02, .38, .92),
    'hurt1': ('(damage)_01.wav', .02, .36, .97), 'hurt2': ('(damage)_02.wav', .04, .44, .97), 'hurt3': ('(damage)_08.wav', .03, .48, .97),
    'death1': ('(death)_05.wav', .01, 1.14, .97),
}
# 女性は、6つの声から15個を作る。(録音, はじめ, 終わり, 高さ, 長さの倍率, 終わりの高さ)。後ろの2つがある物だけ、長さと高さを変える
FEMALE = {
    'attack1': (S, 1.04, 1.22, .95), 'attack2': (S, 2.65, 2.84, .95), 'attack3': (S, 1.74, 2.04, .95),
    'heavy1': (S, 3.46, 4.25, .95), 'heavy2': (S, 3.46, 4.25, .95),  # heavy1 と同じ声（途中から切った声は「途中から始まって聞こえる」ので、やめた）
    'jump1': (S, .29, .46, .97), 'jump2': (S, 1.04, 1.22, 1.02, .85, 1.0),
    'dodge1': (S, 1.04, 1.22, .92, .75, .92), 'dodge2': (S, 2.65, 2.84, .90, .75, .90),
    'cast1': (S, 1.74, 2.04, .92, 1.4, 1.0), 'cast2': (S, 2.65, 2.84, .86, 1.7, .92),
    'hurt1': (S, 4.50, 4.79, .94), 'hurt2': (S, 4.50, 4.79, 1.04, .7, 1.0), 'hurt3': (S, .29, .46, .90, 1.3, .80),
    'death1': (S, 4.50, 4.79, .96, 2.8, .66),
}
# 声の大きさ（いちばん大きい50ミリ秒の平均）。小さな動きは小さく
LEVEL = {'attack': .20, 'heavy': .25, 'jump': .13, 'dodge': .12, 'cast': .17, 'hurt': .22, 'death': .24}


def load(path):
    r = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 'f32le', '-ac', '1', '-ar', str(SR), '-'],
                       capture_output=True, check=True)
    return np.frombuffer(r.stdout, 'f4').astype(float)


def band(x):
    """低いゴロゴロと、高いシャーを落とす（前後に無音を足して、端の回りこみを防ぐ）"""
    n = len(x)
    X = np.fft.rfft(np.concatenate([x, np.zeros(SR // 2)]))
    f = np.fft.rfftfreq(n + SR // 2, 1 / SR)
    X *= 1 / np.sqrt(1 + (85 / np.maximum(f, 1)) ** 8) / np.sqrt(1 + (f / 11000) ** 8)
    return np.fft.irfft(X, n + SR // 2)[:n]


def bend(x, start, end):
    """速さ（＝高さ）を start から end へ変えながら読み直す"""
    pos, t = [], 0.0
    while t < len(x) - 1:
        pos.append(t)
        t += start + (end - start) * (t / len(x)) ** 1.5
    return np.interp(pos, np.arange(len(x)), x)


def reshape(x, dur, p0, p1):
    """声の太さはそのままで、長さを dur 倍、高さを p0 倍から p1 倍へ変える"""
    f0, t = pyworld.harvest(x, SR, f0_floor=70, f0_ceil=900, frame_period=2.5)
    sp, ap = pyworld.cheaptrick(x, f0, t, SR), pyworld.d4c(x, f0, t, SR)
    j = np.round(np.linspace(0, len(f0) - 1, int(len(f0) * dur))).astype(int)
    return pyworld.synthesize(f0[j] * np.linspace(p0, p1, len(j)), sp[j], ap[j], SR, 2.5)


def room(x):
    """石の部屋の、ごく小さなはね返り"""
    rng = np.random.default_rng(5)
    n = int(.22 * SR)
    ir = rng.normal(size=n) * np.exp(-np.arange(n) / (.05 * SR))
    ir[:int(.012 * SR)] = 0
    ir = np.convolve(ir, np.ones(6) / 6, 'same')
    ir /= np.sqrt((ir ** 2).sum())
    size = len(x) + n
    wet = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)
    return np.concatenate([x, np.zeros(n)]) + .10 * wet


def make(who, scene, src, folder, cache):
    name, a, b, p, *shape = src
    if name not in cache:
        cache[name] = load(os.path.join(folder, name))
    x = band(cache[name][int(a * SR):int(b * SR)])
    if shape:
        x = reshape(x, shape[0], p, shape[1])
    else:
        x = bend(x, p, p * (.84 if scene == 'death1' else 1))  # 倒れる声は、だんだん低く
    n_in, n_out = int(.004 * SR), int(min(.08, len(x) / SR * .25) * SR)
    x[:n_in] *= np.linspace(0, 1, n_in)
    x[-n_out:] *= np.cos(np.linspace(0, np.pi / 2, n_out)) ** 2
    x = room(x)
    loud = np.sqrt(np.convolve(x ** 2, np.ones(1600) / 1600, 'same').max())
    x *= LEVEL[scene.rstrip('0123456789')] / loud
    over = np.abs(x) > .6  # とがった所だけ、なめらかにおさえる
    x[over] = np.sign(x[over]) * (.6 + .3 * np.tanh((np.abs(x[over]) - .6) / .3))
    x[-160:] *= np.linspace(1, 0, 160)
    with wave.open(os.path.join(OUT, f'hero_{who}_{scene}.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())


if __name__ == '__main__':
    cache = {}
    for who, table in (('male', MALE), ('female', FEMALE)):
        for scene, src in table.items():
            make(who, scene, src, sys.argv[1], cache)
