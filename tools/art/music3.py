# 音楽を作る（壮大なファンタジー風：弦・ホルン・合唱・太鼓・笛・ハープ）。メロディはすべて自作。
# 使い方： python3 tools/art/music3.py   → assets/audio/music_*.ogg を作り直す
import numpy as np, wave, os, subprocess, re, sys
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'audio', '')
if not os.path.isdir(A): A = os.path.expanduser('~/dark-castle-game/assets/audio/')
SR = 32000
rs = np.random.RandomState(7)
SEMI = dict(C=-9, D=-7, E=-5, F=-4, G=-2, A=0, B=2)
def fq(name):
    m = re.match(r'([A-G])([#b]?)(\d)', name)
    s = SEMI[m[1]] + (1 if m[2] == '#' else -1 if m[2] == 'b' else 0) + 12 * (int(m[3]) - 4)
    return 440 * 2 ** (s / 12)
def tt(d): return np.arange(int(SR * d)) / SR
def ar(n, a, r):
    e = np.ones(n); ai = min(n, int(a * SR)); ri = min(n, int(r * SR))
    e[:ai] = np.linspace(0, 1, ai); e[n - ri:] *= np.linspace(1, 0, ri); return e
def lp(x, k):
    for _ in range(2): x = np.convolve(x, np.ones(k) / k, 'same')
    return x
def harm(f, t, amps, vib=0.0, vr=5.2, ph0=0.0):
    ph = 2 * np.pi * f * t + vib * f / 40 * np.sin(2 * np.pi * vr * t + ph0) * np.minimum(1, t / .4)
    return sum(a * np.sin(k * ph) for k, a in enumerate(amps, 1) if k * f < SR * .45)
# ---- 楽器 ----
def strings(f, d):
    t = tt(d + .3); am = [1 / k ** 1.25 for k in range(1, 9)]
    x = harm(f * 1.003, t, am, .12, 5.0, 1) + harm(f * .997, t, am, .12, 5.6, 3)
    return x * ar(len(t), .18, .35) * .5
def stacc(f, d):
    t = tt(max(d, .16)); x = harm(f, t, [1 / k for k in range(1, 11)])
    return x * ar(len(t), .008, .05) * np.exp(-t * 9) * .9
def horn(f, d):
    t = tt(d + .15); x = harm(f, t, [1, .62, .36, .2, .1, .05, .02], .1, 4.8)
    return x * ar(len(t), .09, .2) * (.8 + .2 * np.minimum(1, t / .5))
def brass(f, d):
    t = tt(d + .1); x = harm(f, t, [1 / k ** .9 for k in range(1, 13)], .05)
    return lp(x, 3) * ar(len(t), .04, .14) * .55
FORM = dict(ah=[(650, 90, 1), (1080, 110, .5), (2650, 170, .18)], oo=[(350, 70, 1), (750, 90, .35), (2400, 160, .05)])
def choir(f, d, vowel='ah'):
    t = tt(d + .5); out = 0
    for v in range(3):
        ff = f * (1 + rs.uniform(-.005, .005)); n = int(min(30, 4200 / ff))
        am = [sum(g * np.exp(-((k * ff - c) / w) ** 2 / 2) for c, w, g in FORM[vowel]) / k ** .5 + .04 / k for k in range(1, n + 1)]
        out = out + harm(ff, t, am, .22, rs.uniform(4.6, 5.6), rs.uniform(0, 6))
    return out * ar(len(t), .32, .5) * .5
def choir_oo(f, d): return choir(f, d, 'oo')
def flute(f, d):
    t = tt(d + .08); n = len(t)
    bend = 1 - .05 * np.exp(-t / .025)                    # 出だしに小さな装飾音
    ph = 2 * np.pi * np.cumsum(f * bend) / SR + .25 * f / 40 * np.sin(2 * np.pi * 5.4 * t) * np.minimum(1, t / .35)
    x = np.sin(ph) + .28 * np.sin(2 * ph) + .08 * np.sin(3 * ph) + lp(rs.uniform(-1, 1, n), 5) * .1
    return x * ar(n, .035, .1)
def harp(f, d):
    t = tt(max(d, 1.6)); return sum(np.sin(2 * np.pi * k * f * t) / k ** 1.4 * np.exp(-t * (1.6 + .7 * k)) for k in range(1, 7))
def bell(f, d):
    t = tt(max(d, 4)); return (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 2.76 * t) + .25 * np.sin(2 * np.pi * f * 5.4 * t)) * np.exp(-t * 1.1)
def taiko(g=1.0):
    t = tt(.9); return (np.sin(2 * np.pi * np.cumsum(46 + 60 * np.exp(-t * 14)) / SR) * np.exp(-t * 5) + lp(rs.uniform(-1, 1, len(t)), 12) * np.exp(-t * 22) * .6) * g
def timp(f):
    t = tt(1.8); return (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 1.5 * t) + .25 * np.sin(2 * np.pi * f * 2 * t) + lp(rs.uniform(-1, 1, len(t)), 8) * np.exp(-t * 30) * .5) * np.exp(-t * 2.6)
def anvil():
    t = tt(.5); return (np.sin(2 * np.pi * 1870 * t) + .6 * np.sin(2 * np.pi * 2930 * t) + .4 * np.sin(2 * np.pi * 4410 * t)) * np.exp(-t * 11)
# ---- 並べる道具 ----
class Song:
    def __init__(s, beats, bpm): s.q = 60 / bpm; s.b = np.zeros(int(beats * s.q * SR)); s.beats = beats
    def put(s, x, at, g=1.0):
        i = int(at * s.q * SR) % len(s.b); n = min(len(x), len(s.b) - i); s.b[i:i + n] += x[:n] * g
        if len(x) > n: m = min(len(x) - n, len(s.b)); s.b[:m] += x[n:n + m] * g      # ループの頭へ回す
    def line(s, fn, notes, at, g=1.0, octv=0, leg=1.0):
        for nm, d in notes:
            if nm != 'r': s.put(fn(fq(nm) * 2 ** octv, d * s.q * leg), at, g)
            at += d
        return at
    def pad(s, fn, chords, at, g=1.0, low=2, voices=(0, 1, 2, 3)):
        for nm, d in chords:
            for i, f in enumerate(chord(nm, low)):
                if i in voices: s.put(fn(f, d * s.q), at, g * [1, .7, .6, .5][i])
            at += d
        return at
    def save(s, name, vol=.55, wet=.3, bed=0.0, tone=2):
        b = s.b / np.abs(s.b).max(); n = len(b)
        ir = np.zeros(n); k = min(n, int(2.6 * SR)); ir[:k] = lp(rs.uniform(-1, 1, k), 3) * np.exp(-np.arange(k) / SR / .55); ir[:int(.012 * SR)] = 0
        rv = np.fft.irfft(np.fft.rfft(b) * np.fft.rfft(ir), n)               # 残響（ループがつながるよう輪にしてかける）
        b = b + rv / np.abs(rv).max() * wet
        if bed:
            w = lp(rs.uniform(-1, 1, n), 60) * (.5 + .5 * np.sin(2 * np.pi * np.arange(n) / n * 4)); w *= ar(n, 2, 2); b = b / np.abs(b).max() + w / np.abs(w).max() * bed
        b = lp(b, tone); b = b / np.abs(b).max() * vol
        p = A + name + '.wav'; w = wave.open(p, 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((b * 32767).astype(np.int16).tobytes()); w.close()
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', p, '-c:a', 'libvorbis', '-q:a', '4', A + name + '.ogg'], check=True); os.remove(p)
        print(name, round(n / SR, 1), 's')
def chord(nm, low=2):
    m = re.match(r'([A-G][#b]?)(m|sus)?', nm); r = fq(m[1] + str(low)); third = {None: 4, 'm': 3, 'sus': 5}[m[2]]
    if r < 70: r *= 2
    return [r, r * 2 ** (7 / 12), r * 2 * 2 ** (third / 12), r * 4]            # 根音・5度・3度・上の根音
only = sys.argv[1] if len(sys.argv) > 1 else ''
def want(n): return only in ('', n)

# ================= 主題（お城・タイトル）：ホルンの独奏 → 弦と合唱で大きく =================
THEME = [('D4', 2), ('A4', 2), ('G4', 1.5), ('F4', .5), ('E4', 2), ('F4', 1), ('G4', 1), ('A4', 1.5), ('C5', .5), ('A4', 4),
         ('D5', 2), ('C5', 1), ('A4', 1), ('Bb4', 1.5), ('A4', .5), ('G4', 2), ('F4', 1), ('E4', 1), ('D4', 1.5), ('E4', .5), ('D4', 4)]
TH_CH = [('Dm', 4), ('C', 4), ('F', 2), ('C', 2), ('Dm', 4), ('Bb', 4), ('Gm', 4), ('Dm', 2), ('A', 2), ('Dm', 4)]
if want('castle'):
    s = Song(64, 63)
    s.pad(strings, TH_CH, 0, .5); s.line(horn, THEME, 0, 1.0)
    s.pad(strings, TH_CH, 32, .7); s.pad(choir, TH_CH, 32, .45, 3, (0, 1, 2))
    s.line(strings, THEME, 32, .8, 1); s.line(horn, THEME, 32, .7); s.line(strings, THEME, 32, .5)
    for b in range(0, 64, 8): s.put(timp(fq('D2')), b, .7 if b < 32 else 1.0)
    for b in [30, 31, 31.5, 62, 63, 63.5]: s.put(timp(fq('A2')), b, .6)
    for b in range(32, 64, 4): s.line(harp, [('D3', .5), ('A3', .5), ('D4', .5), ('F4', .5)], b, .3)
    s.save('music_castle', .55, .32, .12)

# ================= 枯れ森：笛（ケルト風）とハープ、3拍子 =================
if want('forest'):
    FA = [('A4', 1), ('D5', 1.5), ('E5', .5), ('F5', 2), ('E5', 1), ('D5', 1), ('C5', 1), ('A4', 1), ('C5', 3),
          ('A4', 1), ('D5', 1.5), ('E5', .5), ('F5', 1), ('G5', 1), ('A5', 1), ('G5', 1), ('E5', 1), ('C5', 1), ('D5', 3)]
    FA2 = [('A4', 1), ('D5', 1.5), ('E5', .5), ('F5', 2), ('E5', 1), ('D5', 1), ('C5', 1), ('A4', 1), ('G4', 3),
           ('Bb4', 1), ('A4', 1), ('G4', 1), ('A4', 1.5), ('C5', .5), ('D5', 1), ('E5', 1.5), ('D5', .5), ('C5', 1), ('D5', 3)]
    FB = [('F5', 2), ('A5', 1), ('G5', 1.5), ('F5', .5), ('E5', 1), ('C5', 1), ('E5', 1), ('G5', 1), ('E5', 3),
          ('F5', 2), ('D5', 1), ('E5', 1.5), ('D5', .5), ('C5', 1), ('A4', 1), ('C5', 1), ('E5', 1), ('D5', 3)]
    CA = ['Dm', 'Dm', 'C', 'Am', 'Dm', 'F', 'C', 'Dm']; CA2 = ['Dm', 'Dm', 'C', 'Gm', 'Bb', 'F', 'C', 'Dm']; CB = ['F', 'C', 'C', 'Am', 'Bb', 'C', 'Am', 'Dm']
    s = Song(96, 92)
    for i, (mel, ch) in enumerate([(FA, CA), (FA2, CA2), (FB, CB), (FA2, CA2)]):
        at = i * 24
        s.line(flute, mel, at, .75 if i != 2 else .6)
        if i == 2: s.line(strings, mel, at, .5)
        for k, c in enumerate(ch):
            n = chord(c, 3)
            for j, f in enumerate([n[0], n[1], n[2]]): s.put(harp(f, 1.5), at + k * 3 + j, .5)
            if i >= 1: s.put(strings(n[0] / 2, 3 * s.q), at + k * 3, .35); s.put(strings(n[1] / 2 if i < 2 else n[2], 3 * s.q), at + k * 3, .25)
        if i == 3: s.pad(choir_oo, [(c, 3) for c in ch], at, .3, 3, (0, 2))
    s.save('music_forest', .55, .3, .2)

# ================= 地下牢：低い合唱と太鼓、主題のかけら =================
if want('dungeon'):
    s = Song(48, 52)
    s.pad(choir_oo, [('Dm', 12), ('Bb', 12), ('Gm', 12), ('A', 12)], 0, .7, 2, (0, 1))
    s.pad(strings, [('Dm', 12), ('Bb', 12), ('Gm', 12), ('A', 12)], 0, .4, 2, (0, 2))
    s.line(horn, [('D3', 2), ('A3', 2), ('G3', 1.5), ('F3', .5), ('E3', 4), ('r', 14), ('D3', 2), ('F3', 2), ('E3', 1.5), ('D3', .5), ('C#3', 4)], 2, .6)
    for b in [0, 5.5, 6, 12, 17.5, 18, 24, 29.5, 30, 36, 41.5, 42, 45, 46, 47]: s.put(taiko(), b, .9 if b % 12 == 0 else .5)
    for _ in range(9): s.put(harp(rs.choice([1175, 1568, 1760, 2093]), .5), rs.uniform(0, 47), .1)
    s.save('music_dungeon', .55, .4, .22)

# ================= 大聖堂：合唱の聖歌と鐘 =================
if want('cathedral'):
    CH = [('Dm', 4), ('Bb', 4), ('F', 4), ('C', 4), ('Gm', 4), ('Dm', 4), ('Asus', 2), ('A', 2), ('D', 4)]
    SOP = [('A4', 4), ('D5', 2), ('Bb4', 2), ('C5', 2), ('A4', 2), ('G4', 4), ('Bb4', 2), ('D5', 2), ('A4', 4), ('A4', 2), ('G4', 1), ('E4', 1), ('F#4', 4)]
    s = Song(64, 54)
    s.pad(choir, CH, 0, .7, 3, (0, 1, 2)); s.line(choir, SOP, 0, .8)
    s.pad(choir, CH, 32, .7, 3, (0, 1, 2)); s.line(choir, SOP, 32, .8); s.line(choir, SOP, 32, .45, 1)
    s.pad(strings, CH, 32, .5, 2); s.line(strings, SOP, 32, .4, 1)
    for b in [0, 16, 32, 40, 48, 56]: s.put(bell(fq('D4'), 5), b, .28)
    for b in [28, 60]: s.put(bell(fq('A4'), 5), b, .3)
    s.put(timp(fq('D2')), 32, .8); s.put(timp(fq('D2')), 60, .7)
    s.save('music_cathedral', .55, .45, .08)

# ================= 鍛冶場：金管の行進、太鼓、金床 =================
if want('forge'):
    s = Song(64, 88)
    MEL = [('D4', 1.5), ('D4', .5), ('F4', 1), ('A4', 1), ('G4', 2), ('F4', 1), ('E4', 1), ('D4', 1.5), ('D4', .5), ('F4', 1), ('A4', 1), ('Bb4', 2), ('A4', 2),
           ('C5', 1.5), ('C5', .5), ('Bb4', 1), ('A4', 1), ('G4', 2), ('E4', 1), ('C4', 1), ('F4', 1), ('E4', 1), ('D4', 1), ('C#4', 1), ('D4', 4)]
    RT = ['D', 'D', 'D', 'Bb', 'C', 'C', 'A', 'D'] * 2
    for bar, r in enumerate(RT):
        f = fq(r + '2'); at = bar * 4
        for k, m in [(0, 1), (1, 1), (1.5, 1), (2, 1), (3, 1.5), (3.5, 1)]: s.put(brass(f * (m if m == 1 else 1.5), s.q * .45), at + k, .55)
        for k, g in [(0, 1), (1.5, .5), (2, .9), (3, .6), (3.5, .6)]: s.put(taiko(), at + k, g * .9)
        s.put(anvil(), at + 1, .16); s.put(anvil(), at + 3, .22)
        n = chord(r + ('m' if r in 'DAG' and r != 'A' else ''), 3); s.put(strings(n[0], 4 * s.q), at, .3); s.put(strings(n[1], 4 * s.q), at, .25)
    s.line(horn, MEL, 0, .9); s.line(horn, MEL, 32, .8); s.line(brass, MEL, 32, .5, -1); s.line(strings, MEL, 32, .5, 1)
    s.pad(choir, [(('Dm' if r == 'D' else r), 4) for r in RT[8:]], 32, .35, 3, (0, 1, 2))
    s.save('music_forge', .55, .25, .15)

# ================= 凍った王墓：遠い歌声とハープ、高い弦 =================
if want('tomb'):
    s = Song(48, 50)
    CH = [('Em', 4), ('G', 4), ('Am', 4), ('Em', 4), ('C', 4), ('D', 4), ('Am', 4), ('Bm', 4), ('Em', 8), ('C', 4), ('Bm', 4)]
    MEL = [('E5', 3), ('B4', 1), ('D5', 2), ('C5', 1), ('B4', 1), ('A4', 2), ('G4', 2), ('B4', 4), ('E5', 3), ('G5', 1), ('F#5', 2), ('E5', 1), ('D5', 1), ('C5', 2), ('B4', 1), ('A4', 1), ('B4', 4)]
    s.pad(strings, CH, 0, .4, 3, (0, 1)); s.pad(strings, CH, 0, .22, 4, (2,))
    s.line(choir_oo, MEL, 0, .8); s.line(flute, [('E5', 2), ('D5', 1), ('B4', 1), ('G4', 2), ('A4', 1), ('B4', 5)], 34, .4)
    for b in range(0, 48, 4):
        n = chord(CH[min(b // 4, 8)][0] if b < 32 else ('Em' if b < 40 else 'C' if b < 44 else 'Bm'), 4)
        s.put(harp(n[0], 2), b, .35); s.put(harp(n[2], 2), b + 1.5, .28); s.put(harp(n[1] * 2, 2), b + 2.5, .22)
    for b in [3.5, 19.5, 39]: s.put(bell(fq('B5'), 3), b, .12)
    s.save('music_tomb', .55, .5, .25)

# ================= ボス戦：金管と太鼓、合唱 =================
if want('boss'):
    s = Song(96, 138)
    MA = [('D4', 3), ('F4', 1), ('E4', 4), ('D4', 3), ('A4', 1), ('G4', 2), ('F4', 2), ('Bb4', 3), ('A4', 1), ('G4', 2), ('E4', 2), ('F4', 2), ('E4', 2), ('D4', 4)]
    MB = [('A4', 2), ('D5', 2), ('C5', 3), ('A4', 1), ('Bb4', 2), ('G4', 2), ('A4', 4), ('D5', 2), ('F5', 2), ('E5', 3), ('C5', 1), ('D5', 2), ('C#5', 2), ('D5', 4)]
    RA = ['D', 'C', 'D', 'Bb', 'G', 'C', 'A', 'D']; RB = ['D', 'F', 'G', 'A', 'Bb', 'C', 'A', 'D']
    QA = ['Dm', 'C', 'Dm', 'Bb', 'Gm', 'C', 'A', 'Dm']; QB = ['Dm', 'F', 'Gm', 'A', 'Bb', 'C', 'A', 'Dm']
    for sec, (mel, rt, qs) in enumerate([(MA, RA, QA), (MB, RB, QB), (MA, RA, QA)]):
        a0 = sec * 32
        for bar in range(8):
            f = fq(rt[bar] + '2'); at = a0 + bar * 4
            if f < 80: f *= 1
            for k in range(4):                                   # タッタタ・タッタタ（馬が駆けるリズム）
                for o, g in [(0, 1), (.5, .6), (.75, .6)]: s.put(stacc(f * 2, .1), at + k + o, .5 * g); s.put(brass(f, .1), at + k + o, .32 * g)
            for k, g in [(0, 1.2), (1.5, .6), (2, 1), (2.75, .5), (3, .8), (3.5, .7)]: s.put(taiko(), at + k, g)
            n = chord(qs[bar], 3)
            for j in (0, 1, 2): s.put(choir(n[j], 4 * s.q) if sec else strings(n[j], 4 * s.q), at, .3)
        s.line(horn, mel, a0, 1.0); s.line(brass, mel, a0, .45)
        if sec: s.line(strings, mel, a0, .55, 1)
    for b in [30, 30.5, 31, 31.25, 31.5, 31.75, 62, 62.5, 63, 63.25, 63.5, 63.75, 94, 94.5, 95, 95.5]: s.put(timp(fq('A2')), b, .7)
    s.save('music_boss', .6, .2, 0, 2)
