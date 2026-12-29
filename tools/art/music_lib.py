# 曲づくりの道具箱（楽器の音・拍にならべる Song・和音）。music3.py と music4.py が使う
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
def lpw(x, k): return lp(np.concatenate([x[-64:], x, x[:64]]), k)[64:-64]   # 輪にしてかける lp（くり返しのつなぎ目で「プツッ」と鳴らない）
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
        b = lpw(b, tone); b = b / np.abs(b).max() * vol
        p = A + name + '.wav'; w = wave.open(p, 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((b * 32767).astype(np.int16).tobytes()); w.close()
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', p, '-c:a', 'libvorbis', '-q:a', '4', A + name + '.ogg'], check=True); os.remove(p)
        print(name, round(n / SR, 1), 's')
def chord(nm, low=2):
    m = re.match(r'([A-G][#b]?)(m|sus)?', nm); r = fq(m[1] + str(low)); third = {None: 4, 'm': 3, 'sus': 5}[m[2]]
    if r < 70: r *= 2
    return [r, r * 2 ** (7 / 12), r * 2 * 2 ** (third / 12), r * 4]            # 根音・5度・3度・上の根音
