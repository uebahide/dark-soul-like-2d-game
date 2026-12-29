"""敵の声を作る（全部自作。録音やネットの素材は使わない）【音楽担当のファイル】
使い方：python3 tools/art/voice_sounds.py          → assets/audio/voice_種類_場面.wav を全部作り直す
        python3 tools/art/voice_sounds.py wolf      → 1種類だけ
場面：alert（気づいた）attack（攻撃の直前）hurt（斬られた）death（倒れた）。32000Hz・モノラル・16bit
しくみ：のどの音（voc の f0＝声の高さ、rough＝がらがら、breath＝息）に、口の形（V の母音）のフィルタをかける
"""
import os, sys, wave
import numpy as np
SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'audio', '')
rs = np.random.RandomState(1)
def T(d): return np.arange(int(SR * d)) / SR
def nz(n): return rs.uniform(-1, 1, n)
def smooth(n, hz):                                                # ゆっくりゆれる乱数（-1〜1くらい）
    k = max(2, int(n / SR * hz) + 3); return np.interp(np.linspace(0, k - 1, n), np.arange(k), rs.normal(0, .5, k))
def curve(pts, n): x, y = zip(*pts); return np.interp(np.linspace(0, 1, n), x, y)
def fade(x, a=.01, r=.05):
    n = len(x); e = np.ones(n); i, j = min(n, max(1, int(a * SR))), min(n, max(1, int(r * SR))); e[:i] = np.linspace(0, 1, i); e[n - j:] *= np.linspace(1, 0, j) ** 1.5; return x * e
V = dict(a=[(750, 120, 1), (1150, 150, .7), (2500, 260, .3)], o=[(450, 90, 1), (820, 110, .6), (2400, 250, .12)], u=[(330, 80, 1), (700, 110, .35), (2200, 250, .07)],
         e=[(520, 90, 1), (1750, 180, .55), (2500, 250, .35)], i=[(300, 70, 1), (2200, 200, .5), (2900, 260, .35)], g=[(380, 160, 1), (1000, 260, .35), (2000, 400, .12)])
def mouth(x, vowels, scale=1.0, floor=.015):                      # 口の形を時間で動かすフィルタ
    N, H = 1024, 256; w = np.hanning(N + 1)[:N]; f = np.fft.rfftfreq(N, 1 / SR); y = np.zeros(len(x) + 2 * N); p = np.concatenate([np.zeros(N), x, np.zeros(N)])
    shp = [sum(g * np.exp(-((f - c * scale) / (b * scale)) ** 2 / 2) for c, b, g in V[v]) + floor * (f < 6500) for v in vowels]; m = (len(p) - N) // H
    for k in range(m):
        u = np.clip((k * H - N / 2) / max(1, len(x)), 0, 1) * (len(shp) - 1); i = min(int(u), len(shp) - 2) if len(shp) > 1 else 0
        s = shp[0] if len(shp) == 1 else shp[i] * (1 - (u - i)) + shp[i + 1] * (u - i)
        y[k * H:k * H + N] += np.fft.irfft(np.fft.rfft(p[k * H:k * H + N] * w) * s, N) * w
    return y[N:N + len(x)]
def voc(d, f0, vowels='a', scale=1.0, rough=.4, breath=.25, sub=.0, vib=0.0, vr=6.0, env=((0, 0), (.08, 1), (.7, .8), (1, 0)), jit=.03, drive=1.5):
    n = int(SR * d); f = curve(f0, n) * (1 + jit * smooth(n, 22) + jit * .5 * smooth(n, 90)) * (1 + vib * np.sin(2 * np.pi * vr * T(d)[:n])); ph = np.cumsum(f) / SR
    src = np.zeros(n); fm = f.max()
    for k in range(1, int(min(60, 7000 / fm)) + 1): src += np.sin(2 * np.pi * k * ph) / k ** .75
    src /= np.abs(src).max()
    if sub: src = src * (1 - sub * (.5 + .5 * np.sin(np.pi * ph)))                       # 2回に1回弱い → だみ声
    if rough: src = src * (1 - rough * np.clip(.5 + .9 * smooth(n, 70), 0, 1))           # がらがら
    air = nz(n) * (.5 + .5 * np.abs(np.sin(np.pi * ph))); x = src * (1 - breath) + air * breath * 1.3
    x = mouth(x, vowels, scale); x = x / np.abs(x).max() * curve(env, n); return np.tanh(x * drive) / np.tanh(drive)
def mix(*ps):
    b = np.zeros(max(int(a * SR) + len(x) for a, x in ps))
    for a, x in ps: i = int(a * SR); b[i:i + len(x)] += x
    return b
def band(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6), len(x))
def hiss(d, lo=1500, hi=5000, env=((0, 0), (.15, 1), (1, 0))): x = band(nz(int(SR * d)), lo, hi); return x / np.abs(x).max() * curve(env, len(x))
def click(f=900, r=.012): t = T(r * 6); return (np.sin(2 * np.pi * f * t) + .6 * np.sin(2 * np.pi * f * 1.73 * t) + .3 * np.sin(2 * np.pi * f * 2.9 * t)) * np.exp(-t / r)
def clicks(d, n, lo, hi, r=.01, rate=None):                       # カタカタ・キチキチ
    at = np.sort(rs.uniform(0, max(.01, d - r * 6), n)) if rate is None else np.cumsum(1 / np.interp(np.linspace(0, 1, n), [0, 1], rate))
    return mix(*[(a, click(rs.uniform(lo, hi), r) * rs.uniform(.5, 1)) for a in at if a < d])
def bub(f, d=.08): t = T(d); return np.sin(2 * np.pi * np.cumsum(f * (1 + 1.3 * t / d)) / SR) * np.sin(np.pi * t / d) ** .7
def bubbles(d, n, lo=140, hi=480): return mix(*[(rs.uniform(0, max(.01, d - .1)), bub(rs.uniform(lo, hi), rs.uniform(.04, .1)) * rs.uniform(.4, 1)) for _ in range(n)])
def creak(d, r0, r1, res=(310, 720, 1350)):                       # 木がきしむ：小さなひっかかりの連続を、木の響きに通す
    n = int(SR * d); ph = np.cumsum(curve([(0, r0), (.6, r1), (1, r0 * .8)], n) * (1 + .25 * smooth(n, 14))) / SR; x = np.zeros(n); x[1:] = (np.diff(np.floor(ph)) > 0) * rs.uniform(.5, 1, n - 1); t = T(.05)
    ir = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * (55 + f * .05)) for f in res); return np.convolve(x, ir)[:n]
def ring(x, fs, r=.05, g=.4): t = T(.25); ir = sum(np.sin(2 * np.pi * f * t) * np.exp(-t / r) for f in fs); y = np.convolve(x, ir)[:len(x)]; return x + y / max(1e-9, np.abs(y).max()) * g
UP, DOWN, HIT = ((0, 0), (.35, .8), (.75, 1), (1, 0)), ((0, 0), (.06, 1), (.4, .75), (1, 0)), ((0, 0), (.04, 1), (.35, .6), (1, 0))

def man(scene, b, scale, rough, breath, sub, vow=('uo', 'oa', 'e', 'aou'), da=1.0):  # 人に近い敵の、もとになる声
    if scene == 'alert': return voc(.6 * da, [(0, b), (.45, b * 1.25), (1, b * .85)], vow[0], scale, rough, breath, sub, env=UP)
    if scene == 'attack': return voc(.42, [(0, b * 1.15), (.35, b * 1.7), (1, b * 1.15)], vow[1], scale, rough, breath, sub, env=((0, 0), (.12, .8), (.4, 1), (1, 0)))
    if scene == 'hurt': return voc(.3, [(0, b * 1.8), (.3, b * 1.6), (1, b * 1.05)], vow[2], scale, rough, breath, sub, env=HIT)
    return voc(1.05 * min(da, 1.1), [(0, b * 1.6), (.25, b * 1.45), (.7, b * .85), (1, b * .5)], vow[3], scale, rough, min(.7, breath + .1), sub, env=DOWN)

def wolf(s):
    if s == 'howl': return voc(1.1, [(0, 260), (.18, 430), (.6, 470), (.85, 430), (1, 330)], 'uou', 1.25, .08, .14, 0, .012, 5.5, ((0, 0), (.15, .8), (.6, 1), (1, 0)), .008, 1.2)
    if s == 'alert': return voc(.7, [(0, 72), (.6, 88), (1, 78)], 'gog', 1.1, .8, .35, .6, env=UP, jit=.08)
    if s == 'attack': return mix((0, voc(.4, [(0, 110), (.3, 210), (1, 120)], 'ga', 1.15, .7, .35, .5, env=((0, 0), (.15, .7), (.4, 1), (1, 0)), jit=.07)), (.28, click(700) * .4))
    if s == 'hurt': return voc(.28, [(0, 620), (.25, 1050), (1, 520)], 'ie', 1.3, .1, .12, 0, env=HIT, jit=.02)
    return mix((0, voc(.45, [(0, 700), (.2, 980), (1, 420)], 'ieu', 1.3, .15, .15, 0, env=DOWN, jit=.03)), (.42, voc(.6, [(0, 330), (1, 170)], 'uo', 1.2, .4, .45, .2, env=DOWN) * .55))
def skeleton(s):
    br = lambda d, e, g=.5: voc(d, [(0, 95), (1, 80)], 'ae', 1.0, .9, .85, .3, env=e) * g
    if s == 'alert': return mix((0, clicks(.6, 13, 700, 1700)), (.1, br(.5, UP)))
    if s == 'attack': return mix((0, br(.42, UP, .9)), (0, clicks(.4, 9, 800, 1900) * .7))
    if s == 'hurt': return mix((0, click(420, .03)), (.01, clicks(.26, 9, 600, 1800)), (.02, br(.25, HIT, .6)))
    return mix((0, br(.8, DOWN, .8)), (.1, clicks(1.0, 26, 450, 1700, .014)), (.75, click(300, .03) * .7), (.95, click(260, .03) * .5))
def fiend(s):                                                     # 2人の声が、ずれて重なる
    a = man(s, 118, 1.0, .6, .3, .4, ('uai', 'ae', 'ie', 'iaou'), 1.15); b = man(s, 171, .8, .5, .35, .5, ('iau', 'ia', 'ea', 'aiou'), 1.15); t = np.arange(len(b)) / SR
    return mix((0, a), (.025, b * .75 * (1 + .5 * np.sin(2 * np.pi * 43 * t))))
def spider(s):
    if s == 'alert': return mix((0, clicks(.6, 22, 1300, 2600, .005)), (.15, hiss(.45, 1800, 4800) * .45))
    if s == 'attack': return mix((0, hiss(.42, 1500, 5200, ((0, 0), (.3, 1), (1, 0)))), (0, clicks(.3, 9, 1200, 2400, .006) * .6))
    if s == 'hurt': return mix((0, voc(.26, [(0, 900), (.2, 1300), (1, 700)], 'i', 1.3, .8, .45, .4, env=HIT) * .8), (0, clicks(.25, 7, 1300, 2500, .006) * .5))
    return mix((0, voc(.6, [(0, 1050), (.4, 700), (1, 380)], 'ie', 1.3, .8, .5, .4, env=DOWN) * .7), (.1, clicks(.95, 26, 1000, 2300, .006, (45, 9)) * .8), (.3, hiss(.7, 1400, 4200, DOWN) * .4))
def undead(s): return man(s, 88, .95, .75, .5, .35, ('uo', 'oa', 'e', 'aou'), 1.1)
def zombie(s): w = man(s, 66, .88, .7, .4, .6, ('gu', 'go', 'ge', 'goug'), 1.15); return mix((0, w), (.03, bubbles(len(w) / SR - .05, int(len(w) / SR * 22), 110, 300) * .35))
def bird(s):
    caw = lambda d, b: voc(d, [(0, b * .9), (.25, b * 1.1), (1, b * .8)], 'ae', 1.45, .65, .35, .5, env=((0, 0), (.1, 1), (.7, .8), (1, 0)), jit=.05)
    if s == 'alert': return mix((0, caw(.26, 430)), (.33, caw(.3, 410) * .9))
    if s == 'attack': return caw(.36, 500)
    if s == 'hurt': return voc(.24, [(0, 750), (.3, 900), (1, 560)], 'e', 1.5, .5, .3, .4, env=HIT)
    return mix((0, caw(.3, 560)), (.3, voc(.55, [(0, 430), (1, 220)], 'aeo', 1.4, .8, .5, .5, env=DOWN) * .7))
def brute(s): return man(s, 74, .78, .55, .22, .45, ('uoa', 'oa', 'a', 'aou'), 1.2)
def knight(s): w = man(s, 98, .92, .35, .25, .2, ('uo', 'oa', 'o', 'oou')); return ring(band(w, 110, 1500), (430, 790, 1270), .03, .35)
def fish(s): w = man(s, 125, .9, .6, .35, .5, ('oe', 'oe', 'e', 'eou')); t = np.arange(len(w)) / SR; w *= 1 - .6 * np.abs(np.sin(2 * np.pi * (13 + 5 * np.sin(9 * t)) * t)); return mix((0, w), (0, bubbles(len(w) / SR, int(len(w) / SR * 20), 180, 520) * .4))
def witch(s):
    wh = lambda d, e: voc(d, [(0, 220), (1, 200)], 'iaeui', 1.12, .3, .95, 0, env=e) * (.45 + .55 * np.abs(np.sin(np.arange(int(SR * d)) / SR * 19)))
    if s == 'alert': return mix((0, wh(.7, UP)), (.12, wh(.55, UP) * .6))
    if s == 'attack': return mix((0, voc(.42, [(0, 330), (.4, 560), (1, 420)], 'ea', 1.15, .3, .3, .1, .02, 8, env=UP)), (0, wh(.4, UP) * .4))
    if s == 'hurt': return voc(.3, [(0, 640), (.2, 780), (1, 480)], 'ea', 1.18, .3, .25, .1, env=HIT)
    return mix((0, voc(1.0, [(0, 640), (.2, 860), (.6, 600), (1, 240)], 'eaou', 1.18, .35, .3, .15, .03, 7, env=DOWN)), (.35, wh(.7, DOWN) * .5))
def ghost(s):
    g = lambda d, f, e, v='uou': mix((0, voc(d, f, v, 1.0, .1, .5, 0, .035, 5, e, .015, 1.1)), (.04, voc(d - .04, [(x, y * 1.49) for x, y in f], v, 1.1, .1, .6, 0, .04, 4.2, e, .015, 1.1) * .45))
    if s == 'alert': return g(.8, [(0, 190), (.6, 270), (1, 230)], UP)
    if s == 'attack': return g(.48, [(0, 230), (.7, 420), (1, 380)], ((0, 0), (.7, 1), (1, 0)), 'uoa')
    if s == 'hurt': return g(.36, [(0, 420), (1, 260)], HIT, 'ou')
    return g(1.2, [(0, 430), (.3, 380), (1, 110)], DOWN, 'aou')
def insect(s):
    bz = lambda d, f, e: voc(d, f, 'gi', 1.5, .55, .2, .5, env=e, jit=.04)
    if s == 'alert': return mix((0, clicks(.5, 14, 1000, 2100, .006, (18, 40))), (.1, bz(.45, [(0, 150), (1, 190)], UP) * .5))
    if s == 'attack': return bz(.4, [(0, 170), (.5, 290), (1, 210)], UP)
    if s == 'hurt': return mix((0, click(520, .02) * .7), (.01, bz(.26, [(0, 420), (1, 230)], HIT)))
    return mix((0, bz(.8, [(0, 380), (.4, 220), (1, 70)], DOWN)), (.35, clicks(.7, 14, 800, 1700, .008, (30, 7)) * .6))
def plant(s):
    if s == 'alert': return creak(.7, 16, 42)
    if s == 'attack': return mix((0, creak(.42, 40, 95)), (.05, hiss(.35, 900, 3600, UP) * .35))
    if s == 'hurt': return mix((0, click(260, .03)), (.015, creak(.3, 70, 45) * .9), (0, hiss(.2, 1200, 4200, HIT) * .3))
    return mix((0, creak(1.0, 60, 14, (210, 480, 980))), (.1, clicks(.9, 16, 300, 1100, .015) * .6), (.3, hiss(.8, 700, 3000, DOWN) * .3), (.8, click(150, .06) * .9))
def dragon(s):
    f = lambda d, p, v, e: mix((0, voc(d, p, v, .7, .65, .35, .6, env=e, jit=.06, drive=2.2)), (0, hiss(d, 700, 3200, e) * .3))
    if s == 'alert': return f(.9, [(0, 58), (.5, 82), (1, 60)], 'goa', UP)
    if s == 'attack': return f(.5, [(0, 80), (.4, 145), (1, 90)], 'oa', UP)
    if s == 'hurt': return f(.38, [(0, 190), (1, 105)], 'ae', HIT)
    return f(1.2, [(0, 165), (.3, 130), (1, 42)], 'aoug', DOWN)
def giant(s):
    k = dict(alert=(1.0, [(0, 46), (.5, 66), (1, 48)], 'uoa', UP), attack=(.5, [(0, 62), (.4, 98), (1, 66)], 'oa', UP), hurt=(.4, [(0, 118), (1, 72)], 'ao', HIT), death=(1.2, [(0, 108), (.3, 92), (1, 34)], 'aoug', DOWN))[s]
    return mix((0, voc(k[0], k[1], k[2], .62, .5, .25, .5, env=k[3], jit=.05, drive=2.4)), (.015, voc(k[0] - .02, [(x, y * 1.51) for x, y in k[1]], k[2], .7, .6, .35, .3, env=k[3]) * .4))
def bat(s):
    q = lambda f, d=.07: voc(d, [(0, f * .8), (.3, f * 1.05), (1, f * .8)], 'i', .95, .1, .15, 0, env=HIT, jit=.02)
    if s == 'alert': return mix(*[(a, q(f)) for a, f in ((0, 1500), (.11, 1700), (.2, 1600), (.36, 1800))])
    if s == 'attack': return mix((0, q(1600, .16)), (.15, q(1850, .2)))
    if s == 'hurt': return q(1900, .24)
    return mix((0, q(1950, .25)), (.27, q(1500, .22) * .8), (.52, q(1050, .28) * .6))
def slime(s):
    if s == 'alert': return mix((0, bubbles(.6, 16, 110, 380)), (.05, voc(.5, [(0, 60), (1, 75)], 'gu', .8, .8, .5, .5, env=UP) * .4))
    if s == 'attack': return mix((0, voc(.42, [(0, 80), (.6, 150), (1, 100)], 'uog', .85, .6, .55, .5, env=UP) * .8), (0, bubbles(.42, 12, 140, 460) * .7))
    if s == 'hurt': return mix((0, hiss(.18, 300, 1700, HIT)), (.02, bubbles(.3, 9, 200, 600) * .8))
    return mix((0, bubbles(1.05, 34, 90, 420)), (0, hiss(.9, 200, 1300, DOWN) * .5), (.2, voc(.7, [(0, 95), (1, 40)], 'oug', .8, .7, .5, .5, env=DOWN) * .4))
KINDS = dict(wolf=wolf, skeleton=skeleton, fiend=fiend, spider=spider, undead=undead, zombie=zombie, bird=bird, brute=brute, knight=knight, fish=fish, witch=witch, ghost=ghost, insect=insect, plant=plant, dragon=dragon, giant=giant, bat=bat, slime=slime)
RMS = dict(alert=.11, attack=.15, hurt=.14, death=.14)            # 大きさ（場面ごとにそろえる）
def save(name, x, rms):
    x = fade(band(x, 45, 6500), .004, .04); a = np.abs(x); act = x[a > a.max() * .08]; g = rms / np.sqrt((act ** 2).mean())
    x = np.tanh(x * g / .6) * .6; w = wave.open(OUT + name + '.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
if __name__ == '__main__':
    for i, (k, fn) in enumerate(KINDS.items()):
        if sys.argv[1:] and k not in sys.argv[1:]: continue
        for j, s in enumerate(['alert', 'attack', 'hurt', 'death'] + (['howl'] if k == 'wolf' else [])):
            rs.seed(100 * i + j + 1); save(f'voice_{k}_{s}', fn(s), RMS.get(s, .12))
