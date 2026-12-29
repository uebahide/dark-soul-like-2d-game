"""敵の声を作る（全部自作。録音やネットの素材は使わない）【音楽担当のファイル】
使い方：python3 tools/art/voice_sounds.py          → assets/audio/voice_種類_場面.wav を全部作り直す
        python3 tools/art/voice_sounds.py wolf      → 1種類だけ
場面：alert（気づいた）attack（攻撃の直前）hurt（斬られた）death（倒れた）。32000Hz・モノラル・16bit
しくみ：声帯の震えを1回ずつ作り（voc の f0＝声の高さ、rough＝がらがら、breath＝息）、口の形（V）で響かせ、beast で低い影の声、cave で石の部屋の響きを足す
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
# 口の形：5つの響き（高さ, 幅）。a＝大きく開けた口 / g＝のどの奥 / x＝歯をむいた口
V = dict(a=[(820, 110), (1250, 130), (2650, 200), (3500, 280), (4600, 400)], o=[(520, 90), (900, 110), (2450, 200), (3300, 280), (4300, 400)], u=[(350, 80), (720, 110), (2300, 200), (3200, 300), (4200, 400)],
         e=[(560, 90), (1750, 150), (2550, 200), (3500, 280), (4600, 400)], i=[(320, 70), (2150, 150), (2950, 220), (3600, 300), (4700, 400)], g=[(480, 160), (1050, 220), (2100, 320), (3000, 400), (4000, 500)], x=[(720, 120), (1550, 170), (2350, 220), (3400, 300), (4700, 400)])
def mouth(x, vowels, scale=1.0):                                  # 息の通り道の響きを、5つ直列のフィルタで作る。形は時間で動く
    n = len(x); H = 48; m = n // H + 1; u = np.linspace(0, len(vowels) - 1, m) if len(vowels) > 1 else np.zeros(m); i = np.minimum(u.astype(int), max(0, len(vowels) - 2)); w = (u - i)[:, None]
    tab = np.array([V[v] for v in vowels] + [V[vowels[-1]]], float); f = (tab[i, :, 0] * (1 - w) + tab[i + 1, :, 0] * w) * scale; b = (tab[i, :, 1] * (1 - w) + tab[i + 1, :, 1] * w) * scale ** .5
    f = f * (1 + .02 * smooth(m * 200, 9)[::200][:m, None]); y = x.tolist()
    for k in range(5):
        if f[:, k].min() > 7500: continue
        fk = np.minimum(f[:, k], 7500); r = np.exp(-np.pi * b[:, k] / SR); A1 = (2 * r * np.cos(2 * np.pi * fk / SR)).tolist(); A2 = (-r * r).tolist(); G = (1 - 2 * r * np.cos(2 * np.pi * fk / SR) + r * r).tolist(); p = q = 0.0
        for c in range(m):
            a1, a2, g = A1[c], A2[c], G[c]
            for t in range(c * H, min(n, c * H + H)): z = g * y[t] + a1 * p + a2 * q; q = p; p = z; y[t] = z
    return np.array(y)
_u = np.linspace(0, 1, 512, endpoint=False)
_flow = np.where(_u < .62, np.exp(2.6 * _u) * np.sin(np.pi * _u / .45), 0); _k = np.exp(2.6 * .62) * np.sin(np.pi * .62 / .45); _flow = np.where(_u >= .62, _k * np.exp(-(_u - .62) * 28), _flow); _flow -= _flow.mean(); _flow /= np.abs(_flow).max()
def voc(d, f0, vowels='a', scale=1.0, rough=.4, breath=.25, sub=.0, vib=0.0, vr=6.0, env=((0, 0), (.08, 1), (.7, .8), (1, 0)), jit=.03, drive=1.5):
    """声帯が1回ふるえるごとに、長さ・強さ・形を少しずつ変える（rough が大きいほど乱れて、がらがら・ひび割れ声になる）"""
    n = int(SR * d); f = curve(f0, n) * (1 + jit * smooth(n, 18)) * (1 + vib * np.sin(2 * np.pi * vr * np.arange(n) / SR)); src = np.zeros(n); op = np.zeros(n); at, c, chaos = 0.0, 0, smooth(n, 9)
    while at < n - 2:
        i = int(at); wild = rough * np.clip(.65 + .7 * chaos[i], 0, 1.2); P = SR / max(25, f[i]) * (1 + rs.normal(0, .012 + .11 * wild)); P = max(6, P)
        a = max(.05, 1 + rs.normal(0, .06 + .42 * wild)) * (1 - sub * (c % 2)) * (1 - .55 * wild * (c % 3 == 2)); L = min(n - i, int(P) + 1); u = np.arange(L) / P
        src[i:i + L] += a * np.interp(u, _u, _flow); op[i:i + L] = np.where(u < .62, 1, .25); at += P; c += 1
    fc = curve(f0, n) / 2.7 * (1 + .25 * smooth(n, 25)); fc = np.clip(fc, 22, 75); false = .5 + .5 * np.sin(2 * np.pi * np.cumsum(fc) / SR)          # のどの奥のひだも震える → うなり
    src *= 1 - .75 * rough * false ** 2
    air = band(nz(n), 500, 7000); air = air / air.std() * .32 * op * (1 - .5 * rough * false)
    x = mouth(np.tanh((src * (1 - breath * .8) + air * breath * 2.2) * 1.6), vowels, scale); x = x + .5 * np.diff(x, prepend=0) * 3
    x = x / np.abs(x).max() * curve(env, n); return np.tanh(x * drive * (1 + rough)) / np.tanh(drive * (1 + rough))
def low(x, k): return np.interp(np.arange(int(len(x) * 1.0)) * k, np.arange(len(x)), x)                                      # 低くした影の声（k<1）
def beast(x, k=.6, g=.5, late=.012):                              # 声の下に、もっと大きな体の影を重ねる
    y = low(x, k)[:len(x)]; y = band(y, 40, 1400); y = y / max(1e-9, np.abs(y).max()) * curve(((0, 0), (.1, 1), (.75, 1), (1, 0)), len(y)); return mix((0, x), (late, y * g))
def rasp(d, env, lo=600, hi=3200, r=38):                          # ぜいぜいする息（吸う息・最後の息）
    n = int(SR * d); x = band(nz(n), lo, hi); x *= .35 + .65 * np.clip(np.sin(2 * np.pi * np.cumsum(r * (1 + .35 * smooth(n, 12))) / SR), 0, 1) ** 2; x = mouth(x, 'ga', 1.0); return x / np.abs(x).max() * curve(env, n)
def cave(x, wet=.22, tail=.32):                                   # 石の部屋の短い響き
    k = int(SR * tail); q = np.random.RandomState(4); ir = band(q.normal(0, 1, k), 150, 3200) * np.exp(-6 * np.arange(k) / k); ir[:int(.011 * SR)] = 0
    for t, g in ((.013, 9), (.021, -7), (.034, 6), (.051, -4)): ir[int(t * SR)] += g
    N = len(x) + k; y = np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(ir, N), N); z = np.zeros(N); z[:len(x)] = x; return z + y / np.abs(y).max() * np.abs(x).max() * wet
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

def man(scene, b, scale, rough, breath, sub, vow=('ugo', 'oax', 'ax', 'aoug'), da=1.0, hi=2.9, body=.6):
    """人に近い敵。b＝ふだんの声の高さ、hi＝叫んだ時に何倍まで裏返るか、body＝下に重ねる影の声"""
    if scene == 'alert': return beast(mix((0, rasp(.22, UP) * .4), (.14, voc(.62 * da, [(0, b * .8), (.5, b * 1.15), (1, b * .75)], vow[0], scale, rough, breath, sub, env=UP, jit=.06))), .62, body)
    if scene == 'attack': return beast(voc(.46, [(0, b * 1.3), (.3, b * hi * .85), (.65, b * hi * .7), (1, b * 1.2)], vow[1], scale, rough, breath, sub, env=((0, 0), (.1, .8), (.35, 1), (.75, .8), (1, 0)), jit=.06, drive=2.2), .6, body)
    if scene == 'hurt': return beast(voc(.36, [(0, b * hi), (.2, b * hi * 1.1), (1, b * 1.3)], vow[2], scale, rough, breath, sub, env=HIT, jit=.07, drive=2.2), .6, body * .8)
    k = min(da, 1.1); return mix((0, beast(voc(.95 * k, [(0, b * hi * .95), (.2, b * hi * 1.15), (.5, b * hi * .8), (.75, b * 1.3), (1, b * .6)], vow[3], scale, rough, breath, sub, env=((0, 0), (.05, 1), (.5, .85), (.8, .5), (1, 0)), jit=.08, drive=2.2), .58, body)), (.8 * k, rasp(.5, DOWN, 400, 2400, 24) * .45))

def wolf(s):
    if s == 'howl':
        h = lambda k, d: voc(d, [(0, 210 * k), (.1, 300 * k), (.16, 440 * k), (.55, 465 * k), (.8, 420 * k), (1, 250 * k)], 'uoou', 1.2, .12, .2, 0, .012, 5.2, ((0, 0), (.15, .8), (.55, 1), (.85, .6), (1, 0)), .012, 1.2)
        return mix((0, h(1, 1.1)), (.22, h(.79, .95) * .28))
    if s == 'alert': return mix((0, beast(voc(.85, [(0, 62), (.5, 84), (1, 66)], 'ggxg', 1.05, .95, .4, .6, env=UP, jit=.09, drive=2.4), .55, .7)), (.1, rasp(.6, UP, 900, 4200, 30) * .25))
    if s == 'attack': return mix((0, beast(voc(.46, [(0, 105), (.3, 270), (.6, 190), (1, 95)], 'gxa', 1.1, .9, .4, .5, env=((0, 0), (.12, .7), (.35, 1), (1, 0)), jit=.09, drive=2.6), .58, .7)), (.34, click(620, .014) * .6), (.36, click(880, .01) * .4))
    if s == 'hurt': return voc(.34, [(0, 560), (.15, 1080), (.4, 900), (1, 430)], 'aei', 1.2, .35, .2, 0, env=HIT, jit=.03, drive=1.8)
    return mix((0, voc(.5, [(0, 620), (.15, 1020), (.6, 640), (1, 330)], 'aeu', 1.2, .45, .2, .1, env=DOWN, jit=.04, drive=1.8)), (.45, beast(voc(.7, [(0, 210), (1, 70)], 'og', 1.1, .85, .5, .4, env=DOWN, jit=.08), .6, .5) * .6), (.8, rasp(.5, DOWN, 500, 2800, 20) * .35))
def skeleton(s):                                                  # のどが無い：骨のあごと、骨の中を通る息
    br = lambda d, e, k=1.0: beast(voc(d, [(0, 74 * k), (.4, 96 * k), (1, 60 * k)], 'xgx', .95, 1.0, .9, .5, env=e, jit=.1, drive=2), .6, .5)
    jaw = lambda d, n, r: ring(clicks(d, n, 380, 1300, .012, r), (330, 610, 980), .02, .5)
    if s == 'alert': return mix((0, jaw(.7, 17, (12, 34))), (.12, br(.65, UP) * .75))
    if s == 'attack': return mix((0, br(.46, UP, 1.5)), (0, jaw(.4, 9, (16, 34)) * .6), (.38, click(260, .03) * .8))
    if s == 'hurt': return mix((0, click(210, .04)), (.01, jaw(.32, 13, (60, 26))), (.02, br(.3, HIT, 1.8) * .7))
    return mix((0, br(.9, DOWN, 1.7) * .9), (.1, jaw(1.1, 26, (40, 12))), (.62, click(190, .05)), (.86, click(160, .05) * .8), (1.02, click(230, .03) * .6), (.7, rasp(.5, DOWN) * .4))
def fiend(s):                                                     # 3人の声が、少しずつずれて同時に叫ぶ
    v = [man(s, b, k, r, .35, .4, w, 1.15, h, .5) for b, k, r, w, h in ((96, 1.0, .85, ('ugx', 'xa', 'ax', 'xaog'), 3.4), (143, .84, .7, ('iga', 'ax', 'xe', 'axou'), 3.9), (71, .8, .95, ('ggo', 'oa', 'oa', 'aoug'), 2.4))]
    t = np.arange(len(v[1])) / SR; return mix((0, v[0]), (.03, v[1] * .7 * (1 + .6 * np.sin(2 * np.pi * 47 * t))), (.055, v[2] * .7))
def spider(s):
    if s == 'alert': return mix((0, clicks(.75, 30, 1000, 2300, .006, (14, 60))), (.12, rasp(.65, UP, 1500, 5000, 52) * .55), (.1, voc(.6, [(0, 48), (1, 60)], 'gx', 1.1, 1, .6, .5, env=UP) * .3))
    if s == 'attack': return mix((0, rasp(.46, ((0, 0), (.25, 1), (.6, .8), (1, 0)), 1200, 5200, 60)), (0, voc(.44, [(0, 340), (.4, 820), (1, 460)], 'xi', 1.25, .95, .5, .5, env=UP, jit=.09, drive=2.4) * .55), (0, clicks(.3, 11, 1000, 2200, .007) * .5))
    if s == 'hurt': return mix((0, voc(.32, [(0, 780), (.2, 1240), (1, 520)], 'xe', 1.25, .9, .4, .5, env=HIT, jit=.08, drive=2.6) * .9), (0, clicks(.3, 9, 1000, 2200, .007) * .5))
    return mix((0, voc(.75, [(0, 980), (.25, 1180), (.6, 620), (1, 210)], 'xeg', 1.25, .95, .45, .5, env=DOWN, jit=.1, drive=2.6) * .85), (.15, clicks(1.1, 30, 800, 2100, .007, (50, 7)) * .8), (.45, rasp(.8, DOWN, 900, 4000, 30) * .5))
def undead(s): return man(s, 78, .93, .85, .55, .4, ('ugog', 'oax', 'ax', 'aoug'), 1.15, 3.0, .6)
def zombie(s):
    w = man(s, 58, .86, .95, .5, .6, ('ggog', 'gox', 'gx', 'goug'), 1.2, 2.4, .8); d = len(w) / SR; n = np.arange(len(w)); w = w * (1 - .45 * np.clip(smooth(len(w), 26) + .4, 0, 1)); return mix((0, w), (.03, bubbles(d - .05, int(d * 26), 90, 280) * .45))
def bird(s):
    caw = lambda d, b, k=1.0: beast(voc(d, [(0, b * .8), (.2, b * 1.12), (.7, b), (1, b * .7)], 'xax', 1.35 * k, .9, .4, .6, env=((0, 0), (.08, 1), (.7, .85), (1, 0)), jit=.07, drive=2.6), .6, .35)
    if s == 'alert': return mix((0, caw(.32, 390)), (.38, caw(.38, 360) * .95))
    if s == 'attack': return caw(.44, 470)
    if s == 'hurt': return caw(.3, 690)
    return mix((0, caw(.4, 640)), (.4, voc(.7, [(0, 400), (.5, 260), (1, 90)], 'aog', 1.3, .95, .55, .6, env=DOWN, jit=.1, drive=2.4) * .75))
def brute(s): return man(s, 62, .74, .8, .3, .5, ('ugoa', 'oax', 'ao', 'aoug'), 1.25, 2.5, .8)
def knight(s): w = man(s, 84, .9, .6, .35, .3, ('ugo', 'oa', 'ao', 'aoou'), 1.05, 2.4, .6); w = ring(band(w, 90, 1700), (390, 640, 1130, 1720), .045, .55); return mix((0, w), (.018, w * .3))
def fish(s):
    w = man(s, 92, .86, .85, .45, .6, ('gox', 'oxe', 'xe', 'xeog'), 1.1, 3.1, .6); t = np.arange(len(w)) / SR; w = w * (1 - .7 * np.abs(np.sin(2 * np.pi * np.cumsum(14 + 8 * smooth(len(w), 5)) / SR))); d = len(w) / SR
    return mix((0, w), (0, bubbles(d, int(d * 26), 130, 480) * .5))
def witch(s):
    def wh(d, e, k=1.0): x = voc(d, [(0, 200), (1, 180)], 'xieiuxa', 1.1 * k, .5, 1.0, 0, env=e); return x * (.25 + .75 * np.clip(.5 + 1.1 * smooth(len(x), 11), 0, 1))
    if s == 'alert': return mix((0, wh(.8, UP)), (.09, wh(.75, UP, .86) * .7), (.2, wh(.6, UP, 1.2) * .5))
    if s == 'attack': return mix((0, beast(voc(.46, [(0, 260), (.35, 760), (.7, 690), (1, 380)], 'xa', 1.12, .6, .35, .3, .02, 9, env=UP, jit=.06, drive=2.4), .5, .5)), (0, wh(.44, UP) * .4))
    if s == 'hurt': return beast(voc(.36, [(0, 820), (.2, 1050), (1, 480)], 'axe', 1.15, .6, .3, .3, env=HIT, jit=.06, drive=2.4), .5, .35)
    return mix((0, beast(voc(1.1, [(0, 760), (.15, 1120), (.5, 880), (.75, 520), (1, 130)], 'axaoug', 1.15, .7, .35, .3, .03, 7, env=DOWN, jit=.07, drive=2.4), .5, .5)), (.45, wh(.9, DOWN) * .55))
def ghost(s):
    def g(d, f, e, v='uou'):
        return mix((0, voc(d, f, v, 1.0, .3, .65, 0, .04, 4.6, e, .025, 1.3)), (.05, voc(d - .05, [(x, y * 1.06) for x, y in f], v, .88, .35, .7, 0, .05, 3.7, e, .03, 1.3) * .7), (.09, voc(d - .09, [(x, y * .5) for x, y in f], 'gug', .8, .8, .7, .3, env=e, jit=.05) * .5))
    if s == 'alert':
        x = g(.8, [(0, 330), (.5, 240), (1, 170)], DOWN, 'aou')[::-1]; return mix((0, x), (.3, rasp(.6, DOWN, 700, 3000, 20) * .35))                        # 逆さに流した、吸いこまれる声
    if s == 'attack': return g(.5, [(0, 250), (.6, 640), (1, 560)], ((0, 0), (.6, 1), (.85, .9), (1, 0)), 'uoa')
    if s == 'hurt': return g(.42, [(0, 640), (.3, 560), (1, 260)], HIT, 'ao')
    return g(1.3, [(0, 520), (.2, 680), (.6, 380), (1, 85)], DOWN, 'aoug')
def insect(s):
    def bz(d, f, e, k=.6): x = voc(d, f, 'xg', 1.35, .85, .35, .6, env=e, jit=.07, drive=2.4); return beast(x, .5, k)
    if s == 'alert': return mix((0, clicks(.65, 22, 700, 1700, .008, (14, 55))), (.1, bz(.6, [(0, 92), (1, 130)], UP) * .6))
    if s == 'attack': return mix((0, bz(.46, [(0, 130), (.4, 330), (1, 180)], UP)), (.34, click(480, .02) * .7))
    if s == 'hurt': return mix((0, click(300, .035) * .9), (.01, bz(.32, [(0, 620), (.2, 760), (1, 260)], HIT, .4)))
    return mix((0, bz(1.0, [(0, 560), (.25, 640), (.6, 260), (1, 48)], DOWN)), (.3, clicks(1.0, 20, 500, 1500, .012, (36, 6)) * .7), (.7, bubbles(.5, 9, 120, 300) * .4))
def plant(s):                                                     # 木のきしみの奥に、うめく人の声がまじる
    m = lambda d, f, e: voc(d, f, 'gog', .72, .9, .6, .5, env=e, jit=.08)
    if s == 'alert': return mix((0, creak(.85, 11, 40, (190, 430, 880))), (.1, m(.75, [(0, 48), (.5, 62), (1, 50)], UP) * .55))
    if s == 'attack': return mix((0, creak(.46, 36, 105, (240, 560, 1100))), (0, m(.46, [(0, 80), (.4, 190), (1, 100)], UP) * .7), (.05, hiss(.38, 700, 3400, UP) * .35))
    if s == 'hurt': return mix((0, click(170, .05)), (.01, clicks(.2, 7, 260, 900, .018)), (.015, m(.34, [(0, 240), (1, 100)], HIT) * .7), (0, creak(.3, 80, 40)))
    return mix((0, creak(1.25, 70, 9, (150, 340, 760))), (0, m(1.1, [(0, 260), (.2, 230), (1, 45)], DOWN) * .75), (.15, clicks(1.0, 18, 180, 800, .022) * .7), (1.0, click(95, .1)), (1.0, hiss(.3, 200, 1800, HIT) * .4))
def dragon(s):
    def f(d, p, v, e): return mix((0, beast(voc(d, p, v, .66, .95, .4, .6, env=e, jit=.08, drive=3), .5, .9)), (.02, voc(d - .02, [(x, y * 2.03) for x, y in p], v, .85, .9, .4, .5, env=e, jit=.09, drive=2.6) * .45), (0, rasp(d, e, 500, 3400, 27) * .4))
    if s == 'alert': return f(1.0, [(0, 46), (.5, 74), (1, 48)], 'ggog', UP)
    if s == 'attack': return f(.55, [(0, 90), (.35, 235), (.7, 190), (1, 90)], 'oax', UP)
    if s == 'hurt': return f(.45, [(0, 330), (.2, 380), (1, 130)], 'axo', HIT)
    return f(1.4, [(0, 290), (.15, 360), (.5, 210), (.8, 90), (1, 34)], 'axoug', DOWN)
def giant(s):
    k = dict(alert=(1.15, [(0, 38), (.5, 62), (1, 40)], 'ugoa', UP), attack=(.55, [(0, 66), (.35, 150), (.7, 120), (1, 62)], 'oax', UP), hurt=(.48, [(0, 190), (.2, 215), (1, 84)], 'ao', HIT), death=(1.4, [(0, 175), (.2, 210), (.6, 110), (1, 30)], 'aoaug', DOWN))[s]
    return mix((0, beast(voc(k[0], k[1], k[2], .6, .85, .3, .55, env=k[3], jit=.07, drive=3), .52, .9)), (.02, voc(k[0] - .02, [(x, y * 1.49) for x, y in k[1]], k[2], .72, .85, .4, .4, env=k[3], jit=.08, drive=2.6) * .5), (.1, rasp(k[0] - .1, k[3], 300, 2200, 22) * .35))
def bat(s):
    q = lambda f, d=.09: voc(d, [(0, f * .75), (.3, f), (1, f * .55)], 'xe', 1.0, .7, .3, .4, env=HIT, jit=.05, drive=2.4)
    if s == 'alert': return mix(*[(a, q(f)) for a, f in ((0, 1250), (.12, 1450), (.21, 1300), (.29, 1500), (.45, 1550))])
    if s == 'attack': return mix((0, q(1350, .18)), (.14, q(1600, .28)))
    if s == 'hurt': return q(1650, .3)
    return mix((0, q(1700, .32)), (.3, q(1250, .3) * .85), (.58, q(760, .4) * .7))
def slime(s):
    m = lambda d, f, e: beast(voc(d, f, 'gug', .78, .95, .6, .6, env=e, jit=.1, drive=2.2), .55, .7)
    if s == 'alert': return mix((0, bubbles(.8, 24, 70, 300)), (.05, m(.75, [(0, 44), (.5, 60), (1, 46)], UP) * .65))
    if s == 'attack': return mix((0, m(.48, [(0, 70), (.4, 200), (1, 90)], UP)), (0, bubbles(.46, 16, 100, 420) * .7), (.3, hiss(.16, 250, 1600, HIT) * .5))
    if s == 'hurt': return mix((0, hiss(.2, 220, 1700, HIT)), (.01, bubbles(.35, 12, 140, 520) * .8), (.02, m(.34, [(0, 230), (1, 90)], HIT) * .6))
    return mix((0, bubbles(1.35, 46, 60, 380)), (0, hiss(.9, 160, 1300, DOWN) * .5), (.05, m(1.1, [(0, 210), (.3, 160), (1, 32)], DOWN) * .75))
KINDS = dict(wolf=wolf, skeleton=skeleton, fiend=fiend, spider=spider, undead=undead, zombie=zombie, bird=bird, brute=brute, knight=knight, fish=fish, witch=witch, ghost=ghost, insect=insect, plant=plant, dragon=dragon, giant=giant, bat=bat, slime=slime)
RMS = dict(alert=.12, attack=.16, hurt=.15, death=.15)            # 大きさ（場面ごとにそろえる）
def save(name, x, rms):
    x = x + band(x, 1500, 5000) * 1.1                             # 叫びの生々しさ（高い成分）を少し前に出す
    x = cave(fade(band(x, 45, 6200), .004, .05)); x = fade(x, .002, .12); a = np.abs(x); act = x[a > a.max() * .08]; g = rms / np.sqrt((act ** 2).mean())
    x = np.tanh(x * g / .6) * .6; x = fade(x[:np.flatnonzero(np.abs(x) > .004)[-1] + 1], .001, .06); w = wave.open(OUT + name + '.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
if __name__ == '__main__':
    for i, (k, fn) in enumerate(KINDS.items()):
        if sys.argv[1:] and k not in sys.argv[1:]: continue
        for j, s in enumerate(['alert', 'attack', 'hurt', 'death'] + (['howl'] if k == 'wolf' else [])):
            rs.seed(100 * i + j + 1); save(f'voice_{k}_{s}', fn(s), RMS.get(s, .12))
