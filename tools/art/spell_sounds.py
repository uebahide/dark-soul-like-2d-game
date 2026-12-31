"""魔法の音を作る。【装備・錬成担当のファイル】
使い方：python3 tools/art/spell_sounds.py  →  assets/audio/spell_<id>_<cast・hit など>.wav（32000Hz・モノラル・16bit）
録音は使わず、本物の音の「しくみ」をまねして計算する：
炎＝低いうなり＋ゆれ＋はぜる音／雷＝いなずまの各部分から届く時間差の破裂音／氷・ガラス＝かけら1つ1つの響きを何百も重ねる／風＝通り道の高さが動く風切り音。
"""
import os, sys, wave
import numpy as np
SR = 32000; rs = np.random.RandomState(4)
def t(d): return np.arange(int(SR * d)) / SR
def nz(d): return rs.normal(0, 1, int(SR * d))
def band(x, lo, hi, slope=2.):
    """lo〜hi の高さだけを通す（なめらかに）"""
    n = len(x); F = np.fft.rfft(x, n * 2); f = np.fft.rfftfreq(n * 2, 1 / SR) + 1e-3; return np.fft.irfft(F / np.sqrt((1 + (lo / f) ** (2 * slope)) * (1 + (f / hi) ** (2 * slope))))[:n]
def brown(d, tilt=1.): x = np.fft.rfft(nz(d)); f = np.fft.rfftfreq(int(SR * d), 1 / SR); f[0] = 1; y = np.fft.irfft(x / np.maximum(f, 25) ** tilt, int(SR * d)); return y / y.std()
def curve(d, rate, lo=0., hi=1.):
    """なめらかに ふらつく数（1秒に rate 回くらい変わる）"""
    n = int(d * rate) + 4; p = rs.rand(n); x = t(d) * rate; i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f); return lo + (hi - lo) * (p[i] * (1 - f) + p[i + 1] * f)
def moving(x, gain):
    """時間とともに変わる通り道。gain(f, 時刻) → 大きさ"""
    N, H = 1024, 256; w = np.hanning(N); y = np.zeros(len(x) + N); X = np.pad(x, (0, N)); f = np.fft.rfftfreq(N, 1 / SR) + 1
    for i in range(0, len(x), H): y[i:i + N] += np.fft.irfft(np.fft.rfft(X[i:i + N] * w) * gain(f, i / SR)) * w
    return y[:len(x)] / 1.5
def mix(*p):
    b = np.zeros(max(int(a * SR) + len(x) for a, x in p))
    for a, x in p: i = int(a * SR); b[i:i + len(x)] += x
    return b
def dec(d, r, a=.002): x = t(d); return np.minimum(1, x / a) * np.exp(-x / r)
def swell(d, a, b): x = t(d) / d; return np.sin(np.clip(x / a, 0, 1) * np.pi / 2) ** 2 * np.clip((1 - x) / b, 0, 1) ** 1.5
def unit(x): return x / max(1e-9, np.abs(x).max())
def modes(fs, rr, d, g=None): x = t(d); return sum((g[i] if g is not None else 1 / (1 + i * .6)) * np.sin(6.2832 * f * x + rs.rand() * 6) * np.exp(-x / r) for i, (f, r) in enumerate(zip(fs, rr))) * np.minimum(1, x / .0006)
def grains(n, when, lo, hi, rr=(.004, .03), amp=1.6, m=4):
    """かけら：1つずつ、でたらめな高さの響き。when() ＝ 鳴る時刻。amp が大きいほど、小さい音が多い"""
    out = []
    for _ in range(n):
        f0 = np.exp(rs.uniform(np.log(lo), np.log(hi))); r = rs.uniform(*rr); fs = [f for f in f0 * np.array([1, *rs.uniform(1.3, 3.4, m - 1)]) if f < 15000]; out.append((max(0, when()), modes(fs, [r / (1 + .7 * i) for i in range(len(fs))], r * 5) * rs.rand() ** amp))
    return mix(*out)
def crackle(d, rate, lo=900, hi=7000):
    """まきが はぜる音：短い破裂。ときどき大きい"""
    out = [(0, np.zeros(int(d * SR)))]
    for _ in range(int(d * rate)): L = rs.uniform(.0015, .007); out.append((rs.uniform(0, d - .05), band(rs.normal(0, 1, 640), rs.uniform(lo, hi) * .5, hi) * dec(.02, L, .0002) * min(7, rs.pareto(1.8)) * .35))
    return mix(*out)[:int(d * SR)]
def room(x, d=1.1, wet=.3, dark=3500, early=6):
    """響き：近いかべの はね返りと、高い音から先に消える残響"""
    n = int(SR * d); h = sum(band(nz(d), lo, hi) * np.exp(-t(d) / r) for lo, hi, r in ((60, 500, d * .30), (500, 2000, d * .22), (2000, dark * 2, d * .11))); h *= np.minimum(1, t(d) / .02)
    for _ in range(early): h[int(rs.uniform(.006, .05) * SR)] += rs.choice([-1, 1]) * rs.uniform(1.5, 4) * np.sqrt((h ** 2).mean()) * 8
    h /= np.sqrt((h ** 2).sum()); L = len(x) + n; w = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(h, L), L); b = w * wet * 1.0; b[:len(x)] += x; return b
def squash(x, g): return np.tanh(unit(x) * g)
def nwave(ms): n = max(4, int(SR * ms / 1000)); return np.linspace(1, -1, n)
def voices(fs, d, form=((620, 90, 1), (1080, 120, .5), (2600, 200, .22))):
    """人の合唱「あー」：のどの音に、口の形の響きをかける"""
    x = np.zeros(int(SR * d))
    for f in fs:
        for _ in range(4): v = f * (1 + rs.normal(0, .004)) * (1 + .006 * np.sin(6.2832 * (rs.uniform(4.6, 5.8) * t(d) + rs.rand())) * np.clip(t(d) * 3, 0, 1) + .004 * (curve(d, 5) - .5)); p = np.cumsum(v) / SR + rs.rand(); x += 2 * (p % 1) - 1
    F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR); return unit(np.fft.irfft(F * sum(g * np.exp(-((q - c) / b / 1.6) ** 2) for c, b, g in form), len(x)) + .10 * band(nz(d), 1500, 6000) * x.std() * .3)

def fire_cast():     # ぼうっ と火がつき、うなりながら飛んでいく
    d = 1.25; e = swell(d, .10, .85); flut = curve(d, 13, .45, 1.) * curve(d, 31, .7, 1.); roar = brown(d, .7); roar = moving(roar, lambda f, s: 1 / np.sqrt(1 + (110 / f) ** 4) / np.sqrt(1 + (f / (350 + 1500 * np.exp(-((s - .12) / .16) ** 2))) ** 4)); puff = band(nz(.3), 40, 260) * dec(.3, .07, .012)
    return room(mix((0, unit(puff) * .6), (0, unit(roar * flut) * e * 1.1), (.02, unit(band(nz(d - .02), 1800, 7500) * curve(d - .02, 18, .1, 1)) * swell(d - .02, .1, .9) * .22), (.05, crackle(d - .05, 34) * .22)), .8, .22, 2500)
def fire_hit():      # 爆発：破裂 → 重い空気のかたまり → 燃えるうなりと、降ってくる火の粉
    d = 2.0; x = nz(d); body = moving(x, lambda f, s: 1 / np.sqrt(1 + (f / (180 + 6500 * np.exp(-s / .05) + 900 * np.exp(-s / .35))) ** 5) / np.sqrt(1 + (38 / f) ** 4)); sub = np.sin(6.2832 * np.cumsum(34 + 62 * np.exp(-t(d) / .06)) / SR) * dec(d, .20, .003)
    b = squash(mix((0, nwave(3.) * 1.4), (0, unit(body) * dec(d, .30, .001) * 1.5), (0, sub * .5)), 2.8); roar = unit(band(brown(d, .6), 110, 2600) * curve(d, 14, .3, 1)) * swell(d, .15, .85) * .5
    return room(mix((0, b), (.04, roar[:-int(.04 * SR)]), (.12, crackle(d - .15, 44) * .26 * np.exp(-t(d - .15) / .7))), 1.4, .34, 1800, 9)
def flame_cast():    # 剣に火がつく：鋼をなでる音 → ぼっ と つき、うなりが ふくらむ
    d = .75; scrape = moving(nz(.26), lambda f, s: sum(np.exp(-((f - q * (1 + .7 * s)) / 150) ** 2) for q in (1900, 3100, 5200, 7600))); x = t(d) / d; roar = moving(brown(d, .65), lambda f, s: 1 / np.sqrt(1 + (90 / f) ** 4) / np.sqrt(1 + (f / (260 + 2600 * (s / d) ** 1.6)) ** 4))
    return room(mix((0, unit(scrape) * swell(.26, .3, .6) * .38), (.05, unit(band(nz(.3), 45, 320)) * dec(.3, .06, .008) * .7), (.03, unit(roar * curve(d, 24, .5, 1)) * np.clip(x * 1.5, 0, 1) ** .8 * np.clip((1 - x) / .35, 0, 1) * 1.0), (.08, crackle(d - .08, 46) * .2)), .7, .22, 3000)
def flame_swing():   # 燃える剣が、重く空気をさく。通りすぎる炎の うなり
    d = 1.15; pas = lambda s: np.exp(-((s - .13) / .10) ** 2); air = moving(nz(d), lambda f, s: np.exp(-((np.log(f / (240 + 2600 * pas(s)))) / .55) ** 2)); roar = moving(brown(d, .55), lambda f, s: 1 / np.sqrt(1 + (60 / f) ** 4) / np.sqrt(1 + (f / (420 + 3600 * pas(s) + 500 * np.exp(-s / .5))) ** 4)); e = np.minimum(1, t(d) / .09) * np.exp(-np.maximum(0, t(d) - .15) / .26)
    return room(mix((0, unit(air) * swell(d, .13, .85) ** 1.5 * .75), (0, unit(roar * curve(d, 21, .4, 1)) * e * 1.2), (.06, np.sin(6.2832 * np.cumsum(48 + 60 * np.exp(-t(.5) / .08)) / SR) * dec(.5, .13, .03) * .5), (.1, crackle(d - .12, 60) * .3 * np.exp(-t(d - .12) / .4))), 1.0, .28, 2600)
def flame_hit():     # 重い刃が食いこむ音と、炎が はじける音。鋼の低い響きが残る
    d = 1.5; cut = squash(mix((0, unit(band(nz(.1), 900, 9000)) * dec(.1, .010, .0003) * 1.2), (0, unit(band(nz(.4), 45, 260)) * dec(.4, .075, .001) * 1.3), (.004, nwave(4.) * 1.0)), 2.2); body = moving(nz(d), lambda f, s: 1 / np.sqrt(1 + (f / (260 + 5200 * np.exp(-s / .07))) ** 5) / np.sqrt(1 + (45 / f) ** 4)); ring = modes([311, 313.4, 857, 1680, 2777], [.5, .46, .26, .14, .08], d, [.7, .6, .4, .25, .15])
    return room(mix((0, cut), (.01, unit(body) * dec(d, .20, .002)[:len(body)] * .9), (.05, unit(band(brown(d - .06, .6), 130, 2400) * curve(d - .06, 17, .3, 1)) * swell(d - .06, .1, .9) ** 1.6 * .55), (0, unit(ring) * .2), (.08, crackle(d - .1, 52) * .28 * np.exp(-t(d - .1) / .5))), 1.2, .32, 2200, 8)
def ice_cast():      # 空気がこおる ぴきぴき音が細かくなり、氷のやりが風を切って3本出る
    freeze = grains(170, lambda: .42 * rs.rand() ** .6, 2600, 9500, (.0015, .010), 1.8, 3); air = unit(band(nz(.7), 3000, 11000) * curve(.7, 25, .3, 1)) * swell(.7, .35, .6) * .13; out = [(0, unit(freeze) * .55), (0, air)]
    for i in range(3): a = nz(.3); c = 1500 + 500 * i; out += [(.05 + i * .06, unit(moving(a, lambda f, s: np.exp(-((np.log(f / (c * (1.5 - 2.2 * s)))) / .42) ** 2))) * swell(.3, .22, .75) * .42), (.05 + i * .06, modes([2310 * 1.09 ** i, 5120 * 1.05 ** i, 8230], [.06, .04, .02], .3) * .14)]
    return room(mix(*out), .9, .28, 5000)
def ice_hit():       # 大きな氷に ひびが走る → 柱が つき出る
    def pew(f, d): x = t(d); return np.sin(6.2832 * np.cumsum(f * (.16 + .84 * np.exp(-x / .010))) / SR) * dec(d, d / 4, .0003)      # 氷がわれるときの、高い音から先に届く音
    b = [(0, unit(band(nz(.12), 900, 9000)) * dec(.12, .010, .0003) * 1.0), (0, unit(band(nz(.3), 70, 420)) * dec(.3, .05, .001) * .8)] + [(rs.uniform(0, .16) ** 1.0, pew(rs.uniform(3500, 9000), .12) * rs.uniform(.15, .5)) for _ in range(9)]
    return room(mix(*b, (0, unit(grains(230, lambda: abs(rs.normal(0, .10)), 1500, 8500, (.003, .022), 2.0)) * .8), (.12, unit(grains(60, lambda: rs.exponential(.22), 2800, 9500, (.004, .028), 1.8)) * .28), (.02, unit(band(brown(.5, .6), 200, 2200) * curve(.5, 40, 0, 1) ** 3) * dec(.5, .13) * .5)), 1.1, .3, 5000)
def ice_brk():       # 氷づけが とけて、ばらばらに くだける
    return room(mix((0, unit(band(nz(.1), 500, 7000)) * dec(.1, .012, .0003) * .8), (0, unit(grains(200, lambda: rs.exponential(.07), 1300, 8000, (.004, .03), 1.9)) * .9), (.15, unit(grains(46, lambda: rs.exponential(.17), 2200, 8800, (.005, .035), 1.5)) * .4), (0, unit(band(nz(.2), 90, 500)) * dec(.2, .035) * .5)), .8, .25, 5000)
def thunder_cast():  # 空気が ぱちぱち帯電していく
    d = .55; x = np.zeros(int(d * SR)); s = 0.
    while s < d - .02: i = int(s * SR); g = band(rs.normal(0, 1, 400), 1800, 12000) * dec(.0125, rs.uniform(.0006, .0025), .0001); x[i:i + len(g)] += g[:len(x) - i] * rs.uniform(.2, 1) * (.3 + s / d); s += rs.exponential(.022 - .019 * s / d) + .0008
    hum = unit(band(np.sign(np.sin(6.2832 * 100 * t(d))) * curve(d, 45, 0, 1) ** 2 + .3 * nz(d) * (np.sin(6.2832 * 100 * t(d)) > .6), 300, 6000)) * (t(d) / d) ** 1.6 * np.clip((d - t(d)) / .02, 0, 1) * .5; return room(mix((0, unit(x) * .9), (0, hum)), .5, .18, 6000)
def thunder_hit():   # 近くに落ちた雷：裂ける音 → どーん → 遠くの空がごろごろ鳴る
    d = 2.6; b = np.zeros(int(SR * (d + .3))); pts = np.cumsum(rs.normal(0, 1, (420, 2)) * [7, 0] + [0, 0], 0); hgt = np.linspace(0, 760, 420); dist = np.hypot(pts[:, 0] + 26, hgt); arr = (dist - dist.min()) / 340.
    for a, r in zip(arr, dist):          # いなずまの下から上まで、420か所の破裂音が 順に届く
        if a < d: w = nwave(.35 + r * .013) * rs.normal(0, 1) * (26 / r) ** .62; i = int(a * SR); b[i:i + len(w)] += w
    rip = unit(band(nz(.24), 1200, 12000) * curve(.24, 160, 0, 1) ** 2) * dec(.24, .055, .0004); b = b[:int(d * SR)]; crack = squash(mix((0, nwave(.9) * 1.6), (0, unit(band(b, 160, 9000)) * 1.1), (0, rip * 1.1), (.055, rip * .8), (.13, rip * .55), (.21, rip * .3)), 3.2)
    low = unit(band(brown(d, 1.), 28, 170) * curve(d, 7, .1, 1) ** 1.5) * np.minimum(1, t(d) / .05) * np.exp(-t(d) / .95) * .42 + unit(band(brown(d, .5), 150, 1100) * curve(d, 9, 0, 1) ** 2) * np.minimum(1, t(d) / .08) * np.exp(-t(d) / .8) * .38; boom = np.sin(6.2832 * np.cumsum(30 + 45 * np.exp(-t(.9) / .09)) / SR) * dec(.9, .2, .004) * .38
    return room(mix((0, crack), (.03, low[:-1000]), (.02, boom)), 1.8, .42, 1400, 10)
def heal_cast():     # おわん形の かねを そっと鳴らし、遠くで合唱。木の葉と水の気配
    d = 2.1
    def bowl(f, g): return modes([f, f * 1.003, f * 2.71, f * 2.715, f * 5.15, f * 8.2], [1.1, 1.0, .5, .45, .16, .06], d, [1, .8, .38, .3, .12, .05]) * np.minimum(1, t(d) / .008) * g
    ch = voices((196, 293.7, 392, 587.3), d) * swell(d, .45, .55) * .55; leaf = unit(band(nz(d), 2500, 9000) * curve(d, 11, 0, 1) ** 3) * swell(d, .4, .6) * .10
    def drop(f): x = t(.09); return np.sin(6.2832 * np.cumsum(f * (1 + 6 * x)) / SR) * dec(.09, .02, .002)
    return room(mix((0, bowl(392, .5)), (.16, bowl(587.3, .3)[:-6000]), (.34, bowl(784, .2)[:-12000]), (0, ch), (0, leaf), *[(rs.uniform(.2, 1.3), drop(rs.uniform(900, 2100)) * rs.uniform(.03, .10)) for _ in range(9)]), 1.8, .5, 3500)
def heal_hit(): return room(mix((0, modes([1174, 1177, 3180, 6050], [.6, .55, .2, .07], 1.2) * .5), (.10, modes([1568, 1573, 4240], [.5, .45, .15], 1.1) * .35), (0, voices((587.3, 784), 1.1) * swell(1.1, .25, .7) * .3)), 1.5, .5, 4000)
def barrier_cast():  # ガラスのふちを こするような音が ふくらみ、ぴんと張る
    d = 1.3
    def rub(f): v = f * (1 + .0025 * np.sin(6.2832 * 5.3 * t(d) + f)); p = 6.2832 * np.cumsum(v) / SR; return (np.sin(p) + .22 * np.sin(2.32 * p) + .10 * np.sin(4.25 * p)) * curve(d, 24, .75, 1) * swell(d, .42, .55)
    hum = unit(band(brown(d, .8), 60, 260)) * swell(d, .3, .6) * .5; air = moving(nz(d), lambda f, s: np.exp(-((np.log(f / (700 + 3800 * min(1, s / .4)))) / .5) ** 2)); return room(mix((0, hum), (0, unit(rub(523.3) + .7 * rub(784) + .45 * rub(1174.7)) * .5), (0, unit(air) * swell(d, .32, .4) * .3), (.36, modes([2093, 4850, 8900], [.22, .09, .03], .9) * .22)), 1.1, .35, 4500)
def barrier_hit():   # 厚いガラスが割れる：にぶい当たり → いっせいに割れる → 床に落ちて散る
    fall = grains(110, lambda: .20 + rs.gamma(2.2, .13), 1900, 10500, (.006, .05), 2.0, 5); main = grains(330, lambda: rs.exponential(.045), 1100, 9500, (.003, .03), 1.8, 4)
    return room(squash(mix((0, unit(band(nz(.3), 60, 350)) * dec(.3, .045, .001) * 1.0), (0, unit(band(nz(.15), 1500, 12000)) * dec(.15, .018, .0003) * .9), (0, unit(main) * 1.0), (0, unit(fall) * .45), (0, unit(band(nz(.5), 90, 900)) * dec(.5, .09) * .35)), 1.5), 1.2, .28, 5500)
def wind_cast():     # 風のうなり：通り道の高さが うねる。砂と葉がこすれる
    d = 2.2; c1, c2 = curve(d, 3.2), curve(d, 4.5); at = lambda c, s: c[min(len(c) - 1, int(s * SR))]; x = nz(d); spin = .62 + .38 * np.sin(6.2832 * np.cumsum(2.6 + 1.2 * curve(d, 2)) / SR)
    howl = moving(x, lambda f, s: np.exp(-((np.log(f / (260 + 520 * at(c1, s)))) / .20) ** 2) + .55 * np.exp(-((np.log(f / (700 + 1100 * at(c2, s)))) / .16) ** 2) + .16 / np.sqrt(1 + (f / 1600) ** 3) / np.sqrt(1 + (120 / f) ** 4)); low = unit(band(brown(d, .9), 35, 190) * curve(d, 9, .3, 1)); sand = unit(band(nz(d), 3500, 11000) * curve(d, 22, 0, 1) ** 2)
    return room((unit(howl * spin) * 1.0 + low * .45 + sand * spin * .12) * swell(d, .22, .5), .9, .22, 3000)
def wind_hit():      # 体を ばさっと なぎはらう風
    a = nz(.4); w = moving(a, lambda f, s: np.exp(-((np.log(f / (2600 * np.exp(-s / .13) + 280))) / .6) ** 2)); flap = sum(np.pad(unit(band(nz(.05), 150, 1500)) * dec(.05, .012), (int(k * .034 * SR), 12800))[:12800] * .5 * .75 ** k for k in range(5)); return room(unit(w) * swell(.4, .12, .85) + flap[:len(w)] * .6 + mix((0, unit(band(nz(.4), 60, 300)) * dec(.4, .04) * .6)), .6, .22, 3000)
STEEL = np.array([1, 2.756, 5.404, 8.93]); 
def light_cast():    # 剣をぬく鋼の響きと、光が走る風切り音
    d = 1.5; scrape = moving(nz(.32), lambda f, s: sum(np.exp(-((f - q * (1 + .5 * s)) / 170) ** 2) for q in (2350, 3900, 6100, 8800))); ring = modes([1318, 1322, 2637, 3633, 7123, 9800], [.55, .5, .30, .30, .14, .07], d, [.8, .6, .35, .4, .25, .12]); sw = moving(nz(.5), lambda f, s: np.exp(-((np.log(f / (900 + 5200 * np.exp(-((s - .15) / .09) ** 2)))) / .5) ** 2))
    return room(mix((0, unit(scrape) * swell(.32, .55, .3) * .55), (.14, unit(ring) * .42 * np.minimum(1, t(d) / .01)), (.05, unit(sw) * swell(.5, .32, .65) * .8), (.05, voices((659.3, 987.8), 1.2) * swell(1.2, .3, .7) * .18)), 1.3, .36, 5000)
def light_hit():     # 重い一太刀と、かねのような長い響き
    d = 1.7; ring = modes([659, 661.5, 1318, 1816, 2090, 3561, 5886], [.9, .85, .5, .42, .36, .2, .09], d, [.7, .6, .5, .5, .35, .3, .2]); return room(squash(mix((0, unit(band(nz(.12), 1200, 11000)) * dec(.12, .012, .0003) * 1.1), (0, unit(band(nz(.4), 50, 300)) * dec(.4, .07, .001) * 1.0), (0, unit(ring) * .62), (.01, unit(moving(nz(.7), lambda f, s: 1 / np.sqrt(1 + (f / (400 + 7000 * np.exp(-s / .09))) ** 4))) * dec(.7, .14) * .5), (.03, voices((659.3, 987.8, 1318.5), 1.4) * swell(1.4, .12, .85) * .22)), 1.4), 1.6, .4, 4500)

# 名前 → [(部分, 作る関数, 長さの上限, 大きさ)]
C = {
'light_blade': [('cast', light_cast, 1.5, .5), ('hit', light_hit, 1.7, .85)],
'fire_ball': [('cast', fire_cast, 1.3, .55), ('hit', fire_hit, 2.1, .9)],
'flame_sword': [('cast', flame_cast, .9, .5), ('swing', flame_swing, 1.4, .8), ('hit', flame_hit, 1.6, .9)],
'ice_spear': [('cast', ice_cast, 1.1, .5), ('hit', ice_hit, 1.4, .85), ('break', ice_brk, 1.1, .8)],
'thunder': [('cast', thunder_cast, .7, .5), ('hit', thunder_hit, 2.8, .92)],
'heal': [('cast', heal_cast, 2.4, .5), ('hit', heal_hit, 1.6, .7)],
'barrier': [('cast', barrier_cast, 1.5, .5), ('hit', barrier_hit, 1.6, .88)],
'wind_blade': [('cast', wind_cast, 2.3, .55), ('hit', wind_hit, .6, .8)],
}
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/audio')
if __name__ == '__main__':
    for k, parts in C.items():
        if sys.argv[1:] and k not in sys.argv[1:]: continue
        for part, f, d, v in parts:
            x = band(f(), 28, 14000)[:int(SR * d)].copy(); n = int(len(x) * .35); x[-n:] *= np.linspace(1, 0, n) ** 2; x = unit(x) * v
            w = wave.open(os.path.join(OUT, f'spell_{k}_{part}.wav'), 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
