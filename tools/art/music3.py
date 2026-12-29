# 音楽を作る（壮大なファンタジー風：弦・ホルン・合唱・太鼓・笛・ハープ）。メロディはすべて自作。
# 使い方： python3 tools/art/music3.py   → assets/audio/music_*.ogg を作り直す
import sys
from music_lib import *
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
