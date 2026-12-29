# 第2・第3ワールドの曲（12曲）と、ボス戦の曲（9曲）を作る。メロディはすべて自作。
# 使い方： python3 tools/art/music4.py          → 全部作り直す
#          python3 tools/art/music4.py boss_rush → 1曲だけ（名前は下の @song の文字）
# メロディの書き方： 'E4:2 G4 B4:.5' ＝ 音の名前:長さ（拍）。長さを書かないと1拍。r は休み。| は見やすくする線
import sys
from music_lib import *
rs.seed(11)

def N(txt):
    out = []
    for w in txt.replace('|', ' ').split():
        a, _, b = w.partition(':'); out.append((a, float(b) if b else 1.0))
    return out
def C(txt, d): return [(c, d) for c in txt.split()]

# ---- 足した楽器 ----
def reed(f, d):                                                   # 手風琴のような音
    t = tt(d + .08); x = harm(f * 1.004, t, [1, .3, .6, .2, .35, .1, .2], .04) + harm(f * .996, t, [1, .3, .6, .2, .35, .1, .2], .04)
    return x * ar(len(t), .05, .08) * .42
def organ(f, d):
    t = tt(d + .12); x = sum(g * np.sin(2 * np.pi * f * m * t) for m, g in [(.5, .5), (1, 1), (2, .6), (3, .3), (4, .3), (6, .12), (8, .12)] if f * m < SR * .45)
    return x * ar(len(t), .03, .12) * .55
def celesta(f, d): t = tt(1.8); return (np.sin(2 * np.pi * f * t) + .35 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 5)) * np.exp(-t * 2.6)
def glass(f, d): t = tt(3); return (np.sin(2 * np.pi * f * t + .8 * np.sin(2 * np.pi * f * 3.5 * t) * np.exp(-t * 4)) + .5 * np.sin(2 * np.pi * f * 1.006 * t)) * ar(len(t), .01, .2) * np.exp(-t * 1.5) * .7
def marimba(f, d): t = tt(.7); return (np.sin(2 * np.pi * f * t) + .3 * np.sin(2 * np.pi * f * 3.9 * t) * np.exp(-t * 18)) * np.exp(-t * 7)
def kalimba(f, d): t = tt(1.2); return (np.sin(2 * np.pi * f * t) + .25 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 25) + .2 * np.sin(2 * np.pi * f * 2 * t)) * np.exp(-t * 4)
def pizz(f, d): t = tt(.5); return harm(f, t, [1 / k ** 1.3 for k in range(1, 8)]) * ar(len(t), .003, .05) * np.exp(-t * 9)
def harpsi(f, d): t = tt(max(d, .9)); return harm(f, t, [.6, .8, .7, .6, .5, .4, .35, .3, .2, .15]) * ar(len(t), .002, .05) * np.exp(-t * 4.5) * .55
def cello(f, d):                                                  # ひとりで弾く弦
    t = tt(d + .12); x = harm(f, t, [1, .75, .5, .42, .25, .2, .12, .1, .06], .3, 5.3)
    return x * ar(len(t), .07, .12) * (.75 + .25 * np.sin(np.pi * np.minimum(1, t / d))) * .55
def bassoon(f, d): t = tt(d * .85 + .05); return harm(f, t, [.6, 1, .8, .45, .3, .2, .1, .05], .05) * ar(len(t), .03, .06) * .5
def trem(f, d): t = tt(d); return harm(f, t, [1 / k for k in range(1, 9)]) * (.35 + .65 * np.abs(np.sin(2 * np.pi * 6.5 * t))) * ar(len(t), .1, .1) * .45
def slide(f0, f1, d, amps=(1, .7, .5, .4, .3, .2)):
    t = tt(d); p = 2 * np.pi * np.cumsum(f0 * (f1 / f0) ** (t / d)) / SR; return sum(a * np.sin((k + 1) * p) for k, a in enumerate(amps)) * ar(len(t), .02 + d * .2, d * .3) * .4
def shriek(f, d=.5): return slide(f, f * 1.5, d) + slide(f * 1.06, f * 1.6, d)
def whale(f, d): return slide(f, f * .62, d, (1, .25, .08))
def bubble(): f = rs.uniform(350, 900); return slide(f, f * 2.1, .09, (1,)) * .7
def croak(f=95): t = tt(.32); return harm(f, t, [1 / k ** .6 for k in range(1, 14)]) * (np.sin(2 * np.pi * 26 * t) > 0) * ar(len(t), .02, .1) * .35
def wood(f=420): t = tt(.18); return (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 2.7 * t)) * np.exp(-t * 32)
def tom(f=95): t = tt(.5); return np.sin(2 * np.pi * np.cumsum(f * (1 + .5 * np.exp(-t * 20))) / SR) * np.exp(-t * 8) + lp(rs.uniform(-1, 1, len(t)), 4) * np.exp(-t * 60) * .4
def snare(): t = tt(.22); n = rs.uniform(-1, 1, len(t)); return (n - lp(n, 6)) * np.exp(-t * 22) * .5 + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 28) * .5
def cym(): t = tt(2.2); n = rs.uniform(-1, 1, len(t)); return (n - lp(n, 3)) * np.exp(-t * 2.2) * .5
def surf(d): n = int(SR * d); return lp(rs.uniform(-1, 1, n), 9) * np.sin(np.pi * np.arange(n) / n) ** 2 * 2.5

# ---- ならべる道具 ----
class S4(Song):
    k = 1.0                                                       # 転調（1＝そのまま）
    def mel(s, fn, notes, at, g=1.0, octv=0, leg=1.0): return s.line(fn, notes, at, g, octv + np.log2(s.k), leg)
    def ch(s, fn, chords, at, g=1.0, low=2, voices=(0, 1, 2, 3)):
        for nm, d in chords:
            for i, f in enumerate(chord(nm, low)):
                if i in voices: s.put(fn(f * s.k, d * s.q), at, g * [1, .7, .6, .5][i])
            at += d
    def arp(s, fn, chords, at, order, step=.5, g=.4, low=3):       # 和音をばらして鳴らす
        for nm, d in chords:
            n = chord(nm, low); n = n + [2 * x for x in n[1:]]
            for i in range(int(round(d / step))): s.put(fn(n[order[i % len(order)]] * s.k, step * s.q), at + i * step, g)
            at += d
    def beat(s, fn, pat, at, bars, bar=4, g=1.0):                  # pat ＝ [(拍, 強さ), …] をくり返す
        for b in range(bars):
            for o, v in pat: s.put(fn(), at + b * bar + o, v * g)
    def riff(s, roots, at, pat, g=.5, fns=(stacc, brass), bar=4, octv=2): # 低い音のきざみ
        for b, r in enumerate(roots.split()):
            f = fq(r + str(octv)) * s.k
            for o, v in pat:
                for fn, w in zip(fns, (1, .6)): s.put(fn(f, .1), at + b * bar + o, g * v * w)
    def out(s, name, lufs, wet=.3, tail=.55):                      # 残響 → 音の大きさをそろえる → ogg
        n = len(s.b); b = s.b / np.abs(s.b).max()
        ir = np.zeros(n); k = min(n, int(3 * SR)); ir[:k] = lp(rs.uniform(-1, 1, k), 3) * np.exp(-np.arange(k) / SR / tail); ir[:int(.012 * SR)] = 0
        rv = np.fft.irfft(np.fft.rfft(b) * np.fft.rfft(ir), n); b = b + rv / np.abs(rv).max() * wet
        F = np.fft.rfft(b); F[:int(28 * n / SR)] = 0; b = lpw(np.fft.irfft(F, n), 2); b /= np.abs(b).max()
        p = A + name + '.wav'; g = 1.0
        for _ in range(5):
            y = np.tanh(b * g) * .85; w = wave.open(p, 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype(np.int16).tobytes()); w.close()
            r = subprocess.run(['ffmpeg', '-nostdin', '-i', p, '-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr
            now = float(re.findall(r'I:\s+(-?[\d.]+) LUFS', r)[-1])
            if abs(now - lufs) < .3: break
            g *= 10 ** ((lufs - now) / 20)
        subprocess.run(['ffmpeg', '-nostdin', '-y', '-loglevel', 'error', '-i', p, '-c:a', 'libvorbis', '-q:a', '4', A + name + '.ogg'], check=True); os.remove(p)
        print(name, round(n / SR, 1), 's', now, 'LUFS  drive', round(g, 2), flush=True)
SONGS = {}
def song(name):
    def reg(fn): SONGS[name] = fn; return fn
    return reg
STAGE, BOSS = -19.0, -17.5

# ================= 第2ワールド「沈んだ海の都」：海の主題（ホ短調）を何曲かで使い回す =================
SEA1 = N('E4:2 G4 | B4:3 | A4:2 G4 | F#4:3 | G4:2 A4 | B4:2 D5 | B4:1.5 A4:.5 F#4 | E4:3'); SEA1C = 'Em Em Am D C G Bm Em'
SEA2 = N('E5:2 D5 | B4:3 | C5:2 B4 | A4:3 | G4:2 B4 | A4:2 F#4 | F#4:1.5 G4:.5 D#4 | E4:3'); SEA2C = 'Em G Am D C D B Em'
SEB1 = N('E4:3 G4 | B4:4 | A4:3 G4 | F#4:4 | G4:2 A4:2 | B4:2 D5:2 | B4:2 A4 F#4 | E4:4')
SEB2 = N('E5:3 D5 | B4:4 | C5:3 B4 | A4:4 | G4:2 C5:2 | A4:2 F#4:2 | F#4:2 G4 D#4 | E4:4')

@song('w2_beach')                                                  # 難破船の浜：波の音と手風琴
def _():
    s = S4(96, 108)
    for i, (m, c) in enumerate([(SEA1, SEA1C), (SEA2, SEA2C)] * 2):
        at = i * 24; s.arp(harp, C(c, 3), at, [0, 2, 3], 1, .45); s.mel(reed, m, at, .75 if i < 3 else .5)
        if i: s.ch(strings, C(c, 3), at, .28, 2, (0, 1, 2))
        if i == 2: s.mel(flute, m, at, .4, 1)
        if i == 3: s.mel(horn, m, at, .7); s.mel(strings, m, at, .35)
    for b in range(0, 96, 12): s.put(surf(12 * s.q), b, .3)
    s.out('music_w2_beach', STAGE, .3)

@song('w2_coral')                                                  # さんごの洞くつ：きらきらした水の中
def _():
    s = S4(64, 80); c = C('D D E E Bm G A D', 4)
    s.arp(marimba, c, 0, [0, 1, 3, 2, 4, 3, 2, 1], .5, .4); s.arp(marimba, c, 32, [0, 1, 3, 2, 4, 3, 5, 3], .5, .4)
    s.mel(celesta, N('F#5:1.5 A5:.5 E5:2 | D5 E5 F#5:2 | G#5:1.5 B5:.5 E5:2 | B4:4 | D5 F#5 B5:2 | A5 G5 D5:2 | E5:1.5 F#5:.5 C#5:2 | D5:4'), 0, .7)
    s.mel(flute, N('A4:3 F#4 | D5:4 | B4:3 G#4 | E5:4 | F#5:2 D5:2 | B4:2 G4:2 | A4 C#5 E5:2 | D5:4'), 32, .5)
    s.ch(choir_oo, c, 0, .22, 3, (0, 1, 2)); s.ch(choir_oo, c, 32, .32, 3, (0, 1, 2)); s.ch(strings, c, 32, .25, 2, (0, 1))
    for _ in range(46): s.put(bubble(), rs.uniform(0, 63), rs.uniform(.08, .2))
    s.out('music_w2_coral', STAGE, .45)

@song('w2_town')                                                   # 沈んだ町：止まりかけのオルゴールのワルツ
def _():
    M1 = N('D5:2 Bb4 | G4:3 | A4 C5 A4 | F4:3 | G4 Bb4 Eb5 | D5:2 Bb4 | A4:1.5 Bb4:.5 F#4 | G4:3'); C1 = 'Gm Gm F F Eb Gm D Gm'
    M2 = N('G4 Bb4 D5 | F5:2 D5 | Eb5:2 C5 | D5:3 | C5 D5 Eb5 | D5:2 Bb4 | C5 Bb4 A4 | G4:3'); C2 = 'Gm Bb Cm Gm Cm Gm F Gm'
    s = S4(72, 84)
    for i, (m, c) in enumerate([(M1, C1), (M2, C2), (M1, C1)]):
        at = i * 24; s.mel(celesta, m, at, .8 if i < 2 else .45, 1); s.arp(harp, C(c, 3), at, [0, 2, 1], 1, .32)
        s.ch(choir_oo, C(c, 3), at, .2 + .12 * i, 3, (0, 2))
        if i: s.ch(strings, C(c, 3), at, .25, 2, (0, 1, 2))
        if i == 2: s.mel(cello, m, at, .8, -1)
    for b in (0, 24, 48): s.put(bell(fq('G3'), 5), b, .3)
    for _ in range(14): s.put(bubble(), rs.uniform(0, 71), .1)
    s.out('music_w2_town', STAGE, .45)

@song('w2_temple')                                                 # 海底の神殿：オルガンと祈りの合唱
def _():
    s = S4(64, 60); c = C('Am Bb Gm Am F Gm E Am', 4)
    m = N('E4:2 A4:2 | Bb4:3 A4 | G4:2 Bb4:2 | A4:4 | C5:2 A4:2 | Bb4 A4 G4:2 | G#4:2 B4:2 | A4:4')
    for at in (0, 32): s.ch(organ, c, at, .33, 2, (0, 1, 2)); s.mel(choir, m, at, 1.1)
    s.ch(choir, c, 32, .4, 3, (0, 1, 2)); s.mel(choir_oo, m, 32, .4, 1); s.mel(strings, m, 32, .4)
    s.arp(harp, c, 32, [0, 1, 2, 3, 4, 3, 2, 1], .5, .22)
    for b in (0, 16, 32, 48): s.put(bell(fq('A3'), 5), b, .35); s.put(timp(fq('A2')), b, .5)
    s.out('music_w2_temple', STAGE - .5, .5, .8)

@song('w2_abyss')                                                  # 深海のさけ目：暗やみ、遠いクジラ、水の圧力
def _():
    s = S4(48, 48)
    s.ch(strings, [('Em', 12), ('F', 12), ('Em', 12), ('C', 6), ('B', 6)], 0, .45, 2, (0, 1)); s.ch(choir_oo, [('Em', 12), ('F', 12), ('Em', 12), ('C', 6), ('B', 6)], 0, .35, 2, (0, 2))
    s.mel(cello, N('E3:3 G3 | B3:4 | A3:3 G3 | F3:8 | r:4 | E3:3 G3 | B3:4 | C4:3 B3 | G3:4 | F#3:4 | D#3:4 | r:4'), 0, .6)
    for b, f, d in [(6, 330, 3.5), (20, 262, 4), (33, 392, 3), (43, 294, 3.5)]: s.put(whale(f, d), b, .35); s.put(whale(f, d), b + 1.2, .13)
    for b in range(0, 48, 6):
        for e in range(3): s.put(celesta(fq('B5'), 1), b + 3 + e * .75, .2 * .45 ** e)
    for b in range(0, 48, 4): s.put(taiko(), b, .5); s.put(taiko(), b + .5, .28)
    s.out('music_w2_abyss', STAGE - 1.5, .55, .9)

@song('w2_seathrone')                                              # 海の王の玉座：海の主題を堂々と
def _():
    s = S4(64, 74); c1, c2 = C(SEA1C, 4), C(SEA2C, 4)
    s.ch(strings, c1, 0, .5); s.mel(horn, SEB1, 0, 1); s.arp(harp, c1, 0, [0, 1, 2, 3, 4, 3, 2, 1], .5, .25)
    s.ch(strings, c2, 32, .55); s.ch(choir, c2, 32, .45, 3, (0, 1, 2)); s.mel(strings, SEB2, 32, .7); s.mel(horn, SEB2, 32, .8, -1); s.mel(brass, SEB2, 32, .35, -1)
    s.arp(harp, c2, 32, [0, 1, 2, 3, 4, 3, 2, 1], .5, .25)
    for b in range(0, 64, 8): s.put(timp(fq('E2')), b, .8); s.put(timp(fq('B2')), b + 6, .5)
    for b in (30, 30.5, 31, 31.5, 62, 62.5, 63, 63.5): s.put(timp(fq('B2')), b, .6)
    s.put(cym(), 32, .35); s.out('music_w2_seathrone', STAGE, .38)

# ================= 第3ワールド「毒の沼と大樹の森」：大樹の主題（イ短調） =================
TR1 = N('A4 B4 C5:2 | E5:3 D5 | C5 B4 G4:2 | A4:4 | F4 G4 A4:2 | C5:3 B4 | A4 B4 G#4:2 | A4:4'); TR1C = 'Am Am C Am F C E Am'
TR2 = N('E5:2 A5:2 | G5:3 E5 | F5 E5 D5:2 | E5:4 | D5 E5 F5:2 | E5 D5 C5:2 | B4:2 C5 B4 | A4:4'); TR2C = 'Am C Dm Am Dm Am E Am'

@song('w3_swamp')                                                  # 毒の沼：のそのそ歩く低い笛、カエル、あぶく
def _():
    s = S4(64, 84); c1, c2 = 'Cm Cm Ab Cm Fm G Cm Cm', 'Cm Cm G Cm Ab Cm G Cm'
    m1 = N('C3 Eb3 Gb3 F3 | Eb3:1.5 D3:.5 C3:2 | C3 Eb3 G3 Ab3 | G3:4 | Ab3 G3 F3 Eb3 | D3:1.5 F3:.5 B2:2 | C3 D3 Eb3 D3 | C3:4')
    m2 = N('G4:2 Ab4:2 | G4:3 Eb4 | F4:2 D4:2 | Eb4:4 | C5:2 Ab4:2 | G4:3 Eb4 | D4:2 B3:2 | C4:4')
    s.mel(bassoon, m1, 0, 1); s.mel(flute, m2, 32, .5);
    for at, c in ((0, c1), (32, c2)): s.arp(pizz, C(c, 4), at, [0, 2, 1, 2], 1, .5, 2); s.ch(choir_oo, C(c, 4), at, .2 if at == 0 else .32, 3, (0, 2))
    s.ch(trem, C(c2, 4), 32, .2, 3, (0, 1))
    s.beat(wood, [(1.5, .5), (3, .7), (3.5, .4)], 0, 16, 4, .3)
    for b in (7, 7.5, 15, 23.5, 30, 39, 47.5, 48, 55, 62): s.put(croak(rs.choice([82, 95, 110])), b, .5)
    for _ in range(40): s.put(bubble(), rs.uniform(0, 63), rs.uniform(.08, .22))
    s.out('music_w3_swamp', STAGE, .3)

@song('w3_roots')                                                  # 大樹の根の国：土の下の太鼓と親指ピアノ
def _():
    s = S4(64, 88); c = C('Dm Dm Gm C Dm F Am Dm', 4)
    m = N('D4:2 F4 G4 | A4:4 | G4 F4 D4:2 | C4:4 | D4:2 F4 G4 | A4:2 C5:2 | A4 G4 F4 E4 | D4:4')
    for at in (0, 32):
        s.arp(kalimba, c, at, [0, 3, 1, 2, 3, 1, 4, 2], .5, .45); s.beat(tom, [(0, 1), (.75, .5), (1.5, .8), (2.5, .5), (3, .7), (3.5, .4)], at, 8, 4, .55)
        s.beat(lambda: wood(560), [(1, .6), (2.25, .4), (3.25, .4)], at, 8, 4, .3); s.beat(taiko, [(0, 1)], at, 8, 4, .7)
    s.mel(horn, m, 0, .7, -1); s.mel(choir, m, 32, .8); s.mel(choir, m, 32, .6, -1); s.ch(strings, c, 32, .35, 2, (0, 1, 2)); s.mel(flute, m, 32, .3, 1)
    s.out('music_w3_roots', STAGE, .3)

@song('w3_canopy')                                                 # こずえの道：風と光、軽い笛
def _():
    A1 = N('D5 G5:2 | B5:2 A5 | G5 E5 D5 | B4:3 | C5 E5 G5 | F#5:2 D5 | E5 C5 A4 | D5:3'); K1 = 'G G Em G C D Am D'
    A2 = N('D5 G5:2 | B5:2 A5 | G5 E5 D5 | E5:3 | C5 E5 G5 | A5:2 F#5 | D5 E5 F#5 | G5:3'); K2 = 'G G Em Em C D D G'
    B = N('E5:2 G5 | B5:3 | A5:2 F#5 | D5:3 | C5:2 E5 | G5:2 E5 | F#5 E5 D5 | D5:3'); K3 = 'Em Em D D C C D D'
    s = S4(96, 128)
    for i, (m, c) in enumerate([(A1, K1), (A2, K2), (B, K3), (A2, K2)]):
        at = i * 24; s.mel(flute, m, at, .6); s.arp(harp, C(c, 3), at, [0, 1, 2, 3, 2, 1], .5, .3); s.arp(pizz, C(c, 3), at, [0, 2, 2], 1, .4, 2)
        if i: s.ch(strings, C(c, 3), at, .3, 3, (0, 1, 2))
        if i == 2: s.mel(strings, m, at, .5)
        if i == 3: s.mel(horn, m, at, .45, -1)
    for b in (0, 24, 48, 72): s.put(surf(10 * s.q), b + 6, .12)
    s.out('music_w3_canopy', STAGE, .32)

@song('w3_hollow')                                                 # 大樹のうろ：がらんとした木の中、ひとりのチェロ
def _():
    s = S4(48, 56); c = C('Fm Fm Db Ab Fm Ab C Fm Fm Ab C Fm', 4)
    s.mel(cello, N('F3:2 Ab3 G3 | F3 C3:3 | Db3:2 F3 Eb3 | C3:4 | F3:2 Ab3 Bb3 | C4:3 Ab3 | G3:2 Bb3 E3 | F3:4 | C4:2 Eb4:2 | C4 Bb3 Ab3:2 | Bb3:2 G3:2 | F3:4'), 0, 1)
    s.ch(strings, c, 0, .22, 2, (0, 1)); s.ch(choir_oo, c[4:], 16, .25, 3, (0, 2)); s.arp(harp, c, 0, [0, 1, 2, 3], 1, .25)
    for b in (3, 3.5, 11, 19, 19.5, 27, 35, 35.5, 43): s.put(wood(240), b, .3); s.put(wood(240), b + .8, .1)
    s.out('music_w3_hollow', STAGE - .5, .5, .8)

@song('w3_mush')                                                   # 光るきのこの谷：ふしぎな音階のワルツ
def _():
    s = S4(72, 94); c = C('C D C D E F#m Am B', 3)
    m = N('G5 E5 C5 | F#5:2 D5 | E5 G5 C6 | A5:3 | G#5 E5 B4 | F#5:2 C#5 | A5 E5 C5 | B4:2 D#5')
    for i, at in enumerate((0, 24, 48)):
        s.mel(glass, m, at, .6); s.arp(kalimba, c, at, [0, 2, 3, 2, 4, 3], .5, .28); s.ch(choir_oo, c, at, .15 + .12 * i, 3, (0, 1, 2))
        if i: s.arp(pizz, c, at, [0, 2, 2], 1, .4, 2)
        if i == 2: s.mel(flute, m, at, .35); s.ch(strings, c, at, .25, 2, (0, 1))
    for _ in range(26): s.put(celesta(rs.choice([1568, 1760, 2093, 2349, 2637]), 1), rs.uniform(0, 71), .07)
    s.out('music_w3_mush', STAGE, .5)

@song('w3_crown')                                                  # 大樹のいただき：大樹の主題をいっぱいに
def _():
    s = S4(64, 74); c1, c2 = C(TR1C, 4), C(TR2C, 4)
    s.arp(kalimba, c1, 0, [0, 1, 2, 3, 4, 3, 2, 1], .5, .35); s.ch(strings, c1, 0, .4); s.mel(horn, TR1, 0, .9)
    s.arp(harp, c2, 32, [0, 1, 2, 3, 4, 3, 2, 1], .5, .3); s.ch(strings, c2, 32, .5); s.ch(choir, c2, 32, .45, 3, (0, 1, 2)); s.mel(strings, TR2, 32, .7); s.mel(horn, TR2, 32, .8, -1); s.mel(flute, TR2, 32, .3)
    for b in range(0, 64, 8): s.put(timp(fq('A2')), b, .7)
    for b in (30, 30.5, 31, 31.5, 62, 63): s.put(timp(fq('E2')), b, .7)
    s.put(cym(), 32, .35); s.out('music_w3_crown', STAGE, .38)

# ================= ボス戦 =================
GAL = [(k + o, g) for k in range(4) for o, g in ((0, 1), (.5, .6), (.75, .6))]      # 馬が駆けるきざみ
EIG = [(k * .5, 1 if k % 2 == 0 else .6) for k in range(8)]
def fill(s, at, f='A2'):
    for o in (-2, -1.5, -1, -.75, -.5, -.25): s.put(timp(fq(f)), at + o, .7)

@song('boss_fear')                                                 # こわい：心臓の音、半音のうなり、弦の悲鳴
def _():
    s = S4(96, 108); bass = 'C C# G F C D C# G'
    low = N('C3:3 Db3 | C3:4 | Eb3:2 D3 Db3 | C3:4 | C3:3 Db3 | F#3:4 | F3:2 Eb3 Db3 | C3:4')
    hi = N('C5:4 | Db5:4 | B4:2 C5:2 | Ab4:4 | G4:4 | Ab4:2 F#4:2 | F4:2 Ab4 F4 | G4:4')
    s.beat(taiko, [(0, 1), (.5, .6), (2, .9), (2.5, .5)], 0, 8); s.mel(brass, low, 0, .7); s.mel(cello, low, 0, .6)
    for b in range(0, 32, 4): s.put(trem(fq('C5'), 4 * s.q), b, .2); s.put(trem(fq('Db5'), 4 * s.q), b, .14 + b * .004)
    for at in (32, 64):
        s.riff(bass, at, EIG, .5); s.mel(choir, hi, at, .8); s.mel(choir, hi, at, .5, -1); s.beat(taiko, [(0, 1.2), (.5, .6), (1.5, .7), (2, 1), (3, .8), (3.5, .7)], at, 8)
        for b in range(8): s.put(trem(fq(bass.split()[b] + '4'), 4 * s.q), at + b * 4, .25)
    s.mel(brass, low, 64, .6); s.mel(horn, low, 64, .7); s.beat(snare, [(1, .8), (3, 1), (3.75, .5)], 64, 8, 4, .5)
    for b, f in [(7, 700), (15, 830), (23, 740), (30, 930), (31, 990), (47, 830), (62, 930), (63, 990), (79, 880), (94, 990), (95, 1050)]: s.put(shriek(f), b, .4)
    for b in (0, 16, 32, 64): s.put(bell(fq('C3') * 1.03, 5), b, .4)
    s.out('music_boss_fear', BOSS, .35)

@song('boss_rush')                                                 # 疾走感：駆けるきざみと、のびる旋律
def _():
    a = N('B4:2 E5:2 | G5:3 F#5 | E5:2 D5:2 | B4:4 | C5:2 E5:2 | G5:2 E5:2 | F#5:2 E5 D#5 | B4:4'); ca = 'Em Em G G C C B B'
    b_ = N('G5:3 A5 | B5:4 | A5:3 F#5 | A5:4 | G5:2 E5:2 | F#5:2 D5:2 | F#5:2 E5 D#5 | E5:4'); cb = 'Em G D Am C D B Em'
    s = S4(128, 174)
    for i, (m, c) in enumerate([(a, ca), (a, ca), (b_, cb), (b_, cb)]):
        at = i * 32; r = ' '.join(x.rstrip('m') for x in c.split()); s.riff(r, at, GAL, .5)
        s.arp(stacc, C(c, 4), at, [3, 4, 5, 4], .5, .28, 3); s.beat(taiko, [(0, 1), (1.5, .6), (2, .8), (3.5, .5)], at, 8, 4, .9); s.beat(snare, [(1, 1), (3, 1)], at, 8, 4, .55)
        s.mel(horn, m, at, .8, -1); s.mel(strings, m, at, .6 if i else .3)
        if i in (1, 3): s.ch(choir, C(c, 4), at, .35, 3, (0, 1, 2)); s.mel(brass, m, at, .4, -1)
        s.put(cym(), at, .5); fill(s, at + 32, 'B2')
    s.out('music_boss_rush', BOSS, .22)

@song('boss_might')                                                # 強そう：地ひびきのような重い行進
def _():
    m = N('D3:1.5 D3:.5 F3 D3 | Ab3 G3:3 | F3:1.5 F3:.5 E3 C#3 | D3:4 | D3:1.5 D3:.5 F3 A3 | Bb3:2 F3:2 | G3 F3 E3 C#3 | D3:4'); c = 'Dm Gm A Dm Dm Bb A Dm'
    s = S4(64, 86)
    for at in (0, 32):
        s.riff('D G A D D Bb A D', at, [(0, 1.2), (1, .8), (1.5, .8), (2, 1), (3, .8), (3.5, .8)], .7); s.mel(brass, m, at, 1); s.mel(horn, m, at, .8)
        s.beat(taiko, [(0, 1.5), (.25, .6), (2, 1.3), (3, .8), (3.5, .9)], at, 8, 4, 1.1); s.beat(anvil, [(1, 1), (3, 1)], at, 8, 4, .22)
    s.mel(horn, m, 32, .9, 1); s.mel(brass, m, 32, .5, 1); s.ch(choir, C(c, 4), 32, .5, 3, (0, 1, 2)); s.beat(snare, [(0, .6), (1, 1), (2.5, .5), (2.75, .5), (3, 1)], 32, 8, 4, .5)
    for at in (32, 64): fill(s, at)
    s.put(cym(), 0, .4); s.put(cym(), 32, .5); s.out('music_boss_might', BOSS, .28)

@song('boss_witch')                                                # あやしい：くるくる回る魔女のワルツ
def _():
    w1 = N('G4 Bb4 D5 | F#5:2 G5 | D5 C#5 D5 | Bb4:3 | C5 Eb5 G5 | F#5:2 D5 | C5 Bb4 A4 | G4:3'); c1 = 'Gm D Gm Gm Cm D D Gm'
    w2 = N('Bb4 D5 F5 | Ab5:2 F5 | Eb5 D5 C5 | G5:3 | Eb5 D5 C#5 | D5:2 F#5 | A5 F#5 Eb5 | D5:3'); c2 = 'Bb Bb Cm Cm Cm D D D'
    s = S4(144, 178)
    for i, (m, c) in enumerate([(w1, c1), (w2, c2), (w1, c1)] * 2):
        at = i * 24; ch = C(c, 3); s.mel(harpsi, m, at, 1.4); s.arp(pizz, ch, at, [0, 2, 3], 1, .55, 2); s.riff(' '.join(x.rstrip('m') for x in c.split()), at, [(0, 1)], .5, bar=3)
        s.beat(taiko, [(0, 1), (2, .4)], at, 8, 3, .8)
        if i >= 1: s.ch(strings, ch, at, .28, 3, (0, 1, 2))
        if i >= 3: s.mel(flute, m, at, .45, 1); s.ch(choir, ch, at, .4, 3, (0, 1, 2)); s.beat(snare, [(1, .5), (2, .7)], at, 8, 3, .45); s.mel(strings, m, at, .5)
        if i in (2, 5): s.arp(harpsi, ch, at, [5, 4, 3, 4, 3, 2], .5, .22, 3)
    for b in (0, 72): s.put(bell(fq('G3'), 5), b, .4)
    for b in (71, 143): s.put(shriek(780), b, .25)
    s.out('music_boss_witch', BOSS, .3)

@song('boss_holy')                                                 # おごそか：オルガンと大合唱、鐘
def _():
    v1 = N('E4:4 | G4:4 | F#4:2 A4:2 | B4:4 | C5:4 | B4:2 D5:2 | G4:2 E4:2 | D#4:4'); c1 = 'Em C D G Am G Em B'
    v2 = N('E5:4 | D5:4 | C5:4 | B4:4 | A4:2 C5:2 | B4:2 G4:2 | F#4:2 D#4:2 | E4:4'); c2 = 'Em G Am Em Am Em B Em'
    s = S4(96, 128)
    for i, (m, c) in enumerate([(v1, c1), (v2, c2), (v2, c2)]):
        at = i * 32; ch = C(c, 4); s.arp(organ, ch, at, [0, 1, 2, 3, 4, 3, 2, 1], .5, .3, 3); s.ch(organ, ch, at, .3, 2, (0, 1)); s.mel(choir, m, at, 1); s.mel(choir, m, at, .7, -1)
        s.beat(taiko, [(0, 1.1), (1.5, .6), (2, .9), (3, .7)], at, 8, 4, .9); s.riff(' '.join(x.rstrip('m') for x in c.split()), at, EIG, .32)
        if i: s.ch(choir, ch, at, .4, 3, (0, 1, 2)); s.mel(brass, m, at, .45, -1)
        if i == 2: s.mel(strings, m, at, .5, 1); s.beat(snare, [(1, .8), (3, 1)], at, 8, 4, .4)
        for b in range(0, 32, 8): s.put(bell(fq('E4'), 5), at + b, .35)
        fill(s, at + 32, 'B2')
    s.out('music_boss_holy', BOSS, .4)

@song('boss_duel')                                                 # 一騎うち：かなしい弦のひとり旋律
def _():
    d1 = N('F#4 B4 C#5 D5 | F#5:3 E5 | D5 C#5 B4:2 | C#5:4 | G4 B4 D5:2 | F#5:2 E5:2 | D5 C#5 A#4:2 | B4:4'); c1 = 'Bm Bm G F# G D F# Bm'
    d2 = N('B5:3 A5 | F#5:4 | G5:3 F#5 | E5:4 | D5 E5 F#5:2 | G5:2 E5:2 | C#5 D5 E5 A#4 | B4:4'); c2 = 'Bm D G Em Bm Em F# Bm'
    s = S4(96, 138)
    for i, (m, c) in enumerate([(d1, c1), (d2, c2), (d1, c1)]):
        at = i * 32; ch = C(c, 4); s.mel(cello, m, at, 1.1); s.riff(' '.join(x.rstrip('m') for x in c.split()), at, GAL if i == 2 else EIG, .42); s.ch(strings, ch, at, .3, 3, (0, 1, 2))
        s.arp(harp, ch, at, [0, 1, 2, 3, 4, 3, 2, 1], .5, .22); s.beat(taiko, [(0, 1), (1.5, .5), (2.5, .7), (3.5, .4)], at, 8, 4, .8)
        if i: s.mel(horn, m, at, .5, -1); s.beat(snare, [(1, .7), (3, .9)], at, 8, 4, .4)
        if i == 2: s.mel(strings, m, at, .6, 1); s.ch(choir, ch, at, .35, 3, (0, 1, 2))
        fill(s, at + 32, 'F#2')
    s.out('music_boss_duel', BOSS, .3)

def final(name, bpm, secs, cad):                                   # 各ワールドの最後の敵：そのワールドの主題を激しくする
    s = S4(32 * len(secs), bpm)
    for i, (m, c, k) in enumerate(secs):
        at = i * 32; ch = C(c, 4); s.k = 2 ** (k / 12); last = i >= len(secs) - 1
        s.riff(' '.join(x.rstrip('m') for x in c.split()), at, GAL, .48); s.mel(horn, m, at, 1); s.mel(brass, m, at, .45)
        s.beat(taiko, [(0, 1.2), (1.5, .6), (2, 1), (2.75, .5), (3, .8), (3.5, .7)], at, 8, 4, .95); s.arp(stacc, ch, at, [3, 4, 5, 4], .5, .22, 3)
        if i: s.ch(choir, ch, at, .42, 3, (0, 1, 2)); s.beat(snare, [(1, .8), (3, 1)], at, 8, 4, .4); s.mel(strings, m, at, .5, 1 if m[0][0][-1] == '4' else 0)
        if last: s.mel(choir, m, at, .6)
        s.put(cym(), at, .45); fill(s, at + 32, cad)
    s.out('music_' + name, BOSS + .3, .28)
KING = N('D4:2 A4:2 | G4:1.5 F4:.5 E4:2 | F4 G4 A4:1.5 C5:.5 | A4:4 | D5:2 C5 A4 | Bb4:1.5 A4:.5 G4:2 | F4 E4 D4:1.5 E4:.5 | D4:4'); KC = 'Dm C F Dm Dm Gm Dm Dm'
KING2 = N('A4:2 D5:2 | F5:3 E5 | D5:2 C5:2 | A4:4 | Bb4:2 D5:2 | C5:2 A4:2 | G4 F4 E4 C#4 | D4:4'); KC2 = 'Dm Bb F Dm Bb F A Dm'
@song('boss_king')                                                 # 最初の王：お城の主題の最後のすがた
def _(): final('boss_king', 126, [(KING, KC, 0), (KING2, KC2, 0), (KING, KC, 0)], 'A2')
@song('boss_sea')                                                  # 沈んだ都の王
def _(): final('boss_sea', 146, [(SEB1, SEA1C, 0), (SEB2, SEA2C, 0), (SEB1, SEA1C, 2), (SEB2, SEA2C, 2)], 'B2')
@song('boss_tree')                                                 # 大樹の心臓
def _(): final('boss_tree', 154, [(TR1, TR1C, 0), (TR2, TR2C, 0), (TR1, TR1C, 2), (TR2, TR2C, 2)], 'E2')

if __name__ == '__main__':
    for n in sys.argv[1:] or SONGS: SONGS[n]()
