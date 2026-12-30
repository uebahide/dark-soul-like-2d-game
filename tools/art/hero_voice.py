"""主人公の声（男性・女性）を、人が演じた録音から作る。
使い方：python3 tools/art/hero_voice.py 録音のフォルダ
出る物：assets/audio/hero_male_場面番号.wav・hero_female_場面番号.wav（32000Hz・モノラル）
録音（どれも CC BY-SA 4.0。くわしくは assets/audio/CREDITS.txt）は、下の3ページからダウンロードして1つのフォルダに入れる：
  https://opengameart.org/content/effort-sounds-male-audio-pack
  https://opengameart.org/content/damage-sounds-male-audio-pack
  https://opengameart.org/content/death-sounds-male-audio-pack
  https://opengameart.org/content/female-gruntwork-1
"""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'audio')
F = 'FEMALE_Gruntwork_1.mp3'


def e(n): return f'{n:02d}._effort_grunt_male.wav'
def d(n): return f'{n:02d}._damage_grunt_male.wav'
def k(n): return f'{n:02d}._death_groan_male.wav'


# 場面：(録音, はじめの秒, 終わりの秒)
MALE = {
    'attack1': (e(23), .10, .56), 'attack2': (e(38), .05, .46), 'attack3': (e(21), .10, .31),
    'heavy1': (e(18), .06, .83), 'heavy2': (e(15), .12, 1.12),
    'jump1': (e(30), .04, .40), 'jump2': (e(6), .07, .31),
    'dodge1': (e(22), .07, .24), 'dodge2': (e(3), .09, .26),
    'cast1': (e(16), .10, .62), 'cast2': (e(34), .10, 1.0),
    'hurt1': (d(10), .12, .60), 'hurt2': (d(17), .13, .58), 'hurt3': (d(6), .09, .50),
    'death1': (k(7), .04, .95),
}
FEMALE = {
    'attack1': (F, 29.46, 29.70), 'attack2': (F, 30.93, 31.16), 'attack3': (F, 31.56, 31.81),
    'heavy1': (F, 22.74, 23.30), 'heavy2': (F, 24.30, 25.00),
    'jump1': (F, 35.93, 36.14), 'jump2': (F, 36.65, 36.91),
    'dodge1': (F, 35.36, 35.53), 'dodge2': (F, 34.78, 35.00),
    'cast1': (F, 13.32, 13.86), 'cast2': (F, 9.55, 10.20),
    'hurt1': (F, .21, .60), 'hurt2': (F, 2.33, 2.60), 'hurt3': (F, 4.35, 4.76),
    'death1': (F, 25.90, 27.0),
}
# 声の大きさ（いちばん大きい50ミリ秒の平均）。小さな動きは小さく
LEVEL = {'attack': .20, 'heavy': .25, 'jump': .13, 'dodge': .12, 'cast': .17, 'hurt': .22, 'death': .24}
PITCH = {'male': .95, 'female': .97}  # 少しだけ低く、落ち着いた声に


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
    name, a, b = src
    if name not in cache:
        cache[name] = load(os.path.join(folder, name))
    x = band(cache[name][int(a * SR):int(b * SR)])
    p = PITCH[who]
    x = bend(x, p, p * (.80 if (who, scene) == ('female', 'death1') else 1))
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
