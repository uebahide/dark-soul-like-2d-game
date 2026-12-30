"""主人公の声（男性・女性）を、人が演じた録音から作る。
使い方：python3 tools/art/hero_voice.py 録音のフォルダ
出る物：assets/audio/hero_male_場面番号.wav・hero_female_場面番号.wav（32000Hz・モノラル）
録音（くわしくは assets/audio/CREDITS.txt）は、下の3ページからダウンロードして1つのフォルダに入れる（zip は開いて、中の wav を入れる）：
  https://opengameart.org/content/male-gruntyelling-sounds （CC0。名前が 3yell・3grunt で始まる人の声）
  https://opengameart.org/content/female-warrior-grunts （CC BY 3.0）
  https://opengameart.org/content/female-warrior-cheer （CC0 も選べる）
ユーザーが聞きくらべて選んだ2人（2026-12-30）。3yell14 の叫び声は「よくない」ので使わない。
"""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'audio')
S = 'Grunts%20HD%20Deep.mp3'
W = 'weirdwarriornosieslol.mp3'

# 場面：(録音, はじめの秒, 終わりの秒, 高さ)。高さ .95 が、選んでもらった見本と同じ
MALE = {
    'attack1': ('3grunt4.wav', .26, .50, .95), 'attack2': ('3yell3.wav', .25, .58, .95), 'attack3': ('3grunt1.wav', .52, .88, .95),
    'heavy1': ('3yell5.wav', .55, 1.24, .95), 'heavy2': ('3yell8.wav', .18, .97, .95),
    'jump1': ('3grunt3.wav', .08, .46, .97), 'jump2': ('3grunt4.wav', .26, .50, 1.02),
    'dodge1': ('3yell3.wav', .25, .47, .90), 'dodge2': ('3grunt5.wav', .18, .38, .92),
    'cast1': ('3grunt2.wav', .45, .92, .95), 'cast2': ('3yell7.wav', .12, .94, .95),
    'hurt1': ('3grunt5.wav', .14, .53, .95), 'hurt2': ('3yell4.wav', .22, .65, .95), 'hurt3': ('3yell11.wav', .60, 1.20, .95),
    'death1': ('3yell12.wav', .09, .92, .93),
}
FEMALE = {
    'attack1': (S, 1.04, 1.22, .95), 'attack2': (S, 2.65, 2.84, .95), 'attack3': (S, 1.74, 2.04, .95),
    'heavy1': (S, 3.46, 4.25, .95), 'heavy2': (W, 3.24, 3.80, .95),
    'jump1': (S, .29, .46, .97), 'jump2': (W, 5.29, 5.43, .95),
    'dodge1': (S, 4.50, 4.72, 1.0), 'dodge2': (S, .29, .46, .90),
    'cast1': (W, 1.71, 2.01, .95), 'cast2': (W, 1.98, 2.55, .95),
    'hurt1': (S, 4.50, 4.79, .94), 'hurt2': (W, 5.98, 6.20, .95), 'hurt3': (W, 6.24, 6.52, .95),
    'death1': (W, .37, 1.36, .94),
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
    name, a, b, p = src
    if name not in cache:
        cache[name] = load(os.path.join(folder, name))
    x = band(cache[name][int(a * SR):int(b * SR)])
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
