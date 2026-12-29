# 本物の楽器の録音で曲を鳴らす。楽譜（メロディ・和音・リズム）は music3.py と music4.py のものをそのまま使う
# 使い方： python3 tools/art/music_real.py            → 28曲ぜんぶ
#          python3 tools/art/music_real.py boss_rush   → 1曲だけ（music_ のあとの名前）
# 要る物： numpy、ffmpeg、fluidsynth（libfluidsynth3）、音の素材 MuseScore_General（MITライセンス。assets/audio/CREDITS.txt）
#          Ubuntu なら： apt install fluidsynth musescore-general-soundfont-lossless
import sys, os, ctypes as ct, ctypes.util
WANT = sys.argv[1:]
sys.argv = [sys.argv[0], '-']                                     # music3 が読みこまれた時に勝手に作り始めないように
import music_lib as L
import music4 as M
from music_lib import np, re, wave, subprocess, SR
HZ = 44100
SF2 = os.environ.get('SF2', '/usr/share/sounds/sf2/MuseScore_General_Full.sf2')
rnd = np.random.RandomState(3)

# ---------------------------------------------------------------- 録音を鳴らす機械（fluidsynth）
F = ct.CDLL(ctypes.util.find_library('fluidsynth') or 'libfluidsynth.so.3')
for n in ('new_fluid_settings', 'new_fluid_synth'): getattr(F, n).restype = ct.c_void_p
F.new_fluid_synth.argtypes = [ct.c_void_p]; F.fluid_settings_setnum.argtypes = [ct.c_void_p, ct.c_char_p, ct.c_double]; F.fluid_settings_setint.argtypes = [ct.c_void_p, ct.c_char_p, ct.c_int]
F.fluid_synth_sfload.argtypes = [ct.c_void_p, ct.c_char_p, ct.c_int]; F.fluid_synth_program_select.argtypes = [ct.c_void_p] + [ct.c_int] * 4
F.fluid_synth_noteon.argtypes = [ct.c_void_p] + [ct.c_int] * 3; F.fluid_synth_cc.argtypes = [ct.c_void_p] + [ct.c_int] * 3
F.fluid_synth_noteoff.argtypes = [ct.c_void_p] + [ct.c_int] * 2; F.fluid_synth_pitch_bend.argtypes = [ct.c_void_p] + [ct.c_int] * 2
F.fluid_synth_system_reset.argtypes = [ct.c_void_p]
F.fluid_synth_write_float.argtypes = [ct.c_void_p, ct.c_int, ct.c_void_p, ct.c_int, ct.c_int, ct.c_void_p, ct.c_int, ct.c_int]
_st = F.new_fluid_settings()
F.fluid_settings_setnum(_st, b'synth.sample-rate', float(HZ)); F.fluid_settings_setnum(_st, b'synth.gain', .5)
for k, v in ((b'synth.reverb.active', 0), (b'synth.chorus.active', 0), (b'synth.polyphony', 1024), (b'synth.dynamic-sample-loading', 1)): F.fluid_settings_setint(_st, k, v)
SY = F.new_fluid_synth(_st); SF = F.fluid_synth_sfload(SY, SF2.encode(), 1)
assert SF >= 0, 'サウンドフォントが読めません: ' + SF2

def play(preset, notes, n, cents=0, shape=None):
    """notes = [(秒, 長さ, 鍵盤, 強さ)]。2周ぶん鳴らして2周目を返す（余韻がくり返しの頭につながる）"""
    F.fluid_synth_system_reset(SY); F.fluid_synth_program_select(SY, 0, SF, *preset); F.fluid_synth_pitch_bend(SY, 0, int(8192 + cents * 40.96))
    ev = []; by = {}
    T = n / HZ
    for t, d, k, v in notes: by.setdefault(k, []).append([t % T, d, v])
    for k, xs in by.items():
        xs.sort()
        for i, (t, d, v) in enumerate(xs):
            nx = xs[i + 1][0] if i + 1 < len(xs) else xs[0][0] + T
            off = min(t + d, max(t + .02, nx - .006))
            for p in (0, T, 2 * T): ev.append((t + p, 1, k, v)); ev.append((off + p, 0, k, 0))
    if shape: ev += [(t % T + p, 2, 11, c) for t, c in shape for p in (0, T, 2 * T)]
    ev.sort(key=lambda e: (e[0], e[1])); x = int(.08 * HZ); end = 2 * n + x; out = np.zeros((2, end), np.float32); pos = 0
    def run(to):
        nonlocal pos
        to = min(to, end)
        if to > pos:
            a, b = out[0, pos:to], out[1, pos:to]; F.fluid_synth_write_float(SY, to - pos, a.ctypes.data, 0, 1, b.ctypes.data, 0, 1); pos = to
    for t, kind, a, b in ev:
        run(int(t * HZ))
        if kind == 1: F.fluid_synth_noteon(SY, 0, a, b)
        elif kind == 0: F.fluid_synth_noteoff(SY, 0, a)
        else: F.fluid_synth_cc(SY, 0, a, b)
    run(end); w = out[:, n:2 * n].astype(float); u = np.linspace(0, 1, x)
    w[:, :x] = out[:, 2 * n:] * (1 - u) + w[:, :x] * u; return w                 # つなぎ目は、終わりの続きから少しずつ頭へ移す

# ---------------------------------------------------------------- 楽器の割り当て
class Ev:                                                         # 「この楽器で、この音を」という指示（波のかわりに Song へわたす）
    def __init__(s, name, f, d, g=1.0, preset=None, key=None, cents=0, old=None): s.name, s.f, s.d, s.g, s.preset, s.key, s.cents, s.old = name, f, d, g, preset, key, cents, old
    def __mul__(s, k): return Ev(s.name, s.f, s.d, s.g * k, s.preset, s.key, s.cents, s.old)
    __rmul__ = __mul__
SECT = [(50, 105), (40, 215), (30, 390), (20, 1e9)]               # コントラバス・チェロ・ビオラ・バイオリン（この高さまで）
def sect(f): return next(b for b, top in SECT if f < top)
OLD = {}
#  名前: (音色の選び方, いちばん短い長さ, 左右の位置, 持続する楽器か, 早めに弾き始める秒)
INS = {
    'strings': (lambda f, d: (sect(f), 49 if d > .5 else 48), 0, None, 1, .05), 'stacc': (lambda f, d: (sect(f), 48), .13, None, 0, .02), 'trem': (lambda f, d: (sect(f), 44), 0, None, 1, .02),
    'pizz': (lambda f, d: (sect(f), 45), .4, None, 0, 0), 'cello': (lambda f, d: (0, 42 if f < 420 else 40), 0, .25, 1, .04), 'fiddle': (lambda f, d: (0, 110), 0, -.15, 1, .01),
    'horn': (lambda f, d: (0, 60), 0, -.3, 1, .03), 'brass': (lambda f, d: (0, 58 if f < 75 else 57 if f < 330 else 56), .14, .35, 1, .02), 'choir': (lambda f, d: (0, 52), 0, 0, 1, .07), 'choir_oo': (lambda f, d: (0, 53), 0, 0, 1, .06),
    'flute': (lambda f, d: (0, 73), 0, -.12, 1, .02), 'reed': (lambda f, d: (8, 21), 0, .1, 1, .02), 'organ': (lambda f, d: (0, 19), 0, 0, 1, 0), 'bassoon': (lambda f, d: (0, 70), 0, .15, 1, .02),
    'harp': (lambda f, d: (0, 46), 2.2, -.45, 0, 0), 'bell': (lambda f, d: (0, 14), 5, .3, 0, 0), 'celesta': (lambda f, d: (0, 8), 1.5, -.25, 0, 0), 'glass': (lambda f, d: (0, 92), .3, .15, 0, .03), 'marimba': (lambda f, d: (0, 12), .6, .2, 0, 0),
    'kalimba': (lambda f, d: (0, 108), 1, .25, 0, 0), 'harpsi': (lambda f, d: (0, 6), .25, -.1, 0, 0), 'timp': (lambda f, d: (0, 47), 1.6, .15, 0, 0), 'box': (lambda f, d: (0, 10), 1.5, .2, 0, 0),
    'taiko': (None, 1.2, 0, 0, 0), 'tom': (None, .8, .2, 0, 0), 'frame': (None, .5, .1, 0, 0), 'odaiko': (None, 1.5, 0, 0, 0), 'shime': (None, .3, -.35, 0, 0), 'wood': (None, .4, -.3, 0, 0), 'snare': (None, .5, -.1, 0, 0), 'cym': (None, 3, .2, 0, 0), 'clap': (None, .4, .25, 0, 0),
}
PAN = {50: .45, 40: .35, 30: .1, 20: -.4}
def midi(f): return 69 + 12 * np.log2(f / 440)
def tuned(name):
    old = OLD[name]
    def fn(f, d=1.0): return Ev(name, f, max(d, INS[name][1]), old=lambda: old(f, max(d, .15)))
    return fn
def drum(name, preset, key):                                      # 高さを選ばない打楽器
    old = OLD[name]
    def fn(*a):
        g = 1.0
        if name == 'taiko' and a: g, a = a[0], ()
        if name == 'cym': g = 2.0
        if name == 'frame': g, a = a[1], (a[0], 1.0)
        f = a[0] if a else 100.0; return Ev(name, f, INS[name][1], g, preset, key(f) if callable(key) else key, old=lambda: old(*a))
    return fn
def install():
    for name in INS:
        for mod in (L, M):
            if hasattr(mod, name): OLD.setdefault(name, getattr(mod, name))
    new = {n: tuned(n) for n in INS if INS[n][0]}
    new['timp'] = lambda f: Ev('timp', f, 1.6, old=lambda: OLD['timp'](f))
    new['box'] = lambda f, d: [Ev('box', f, 1.5, .7, cents=9, old=lambda: OLD['box'](f, d)), Ev('box', f, 1.5, .45, cents=-13, old=lambda: OLD['box'](f, d))]
    new.update(taiko=drum('taiko', (0, 116), 45), tom=drum('tom', (0, 117), lambda f: int(np.clip(round(midi(f)) + 5, 40, 60))), frame=drum('frame', (8, 117), lambda f: int(np.clip(round(midi(f)) + 6, 45, 66))),
               shime=drum('shime', (0, 116), 76), wood=drum('wood', (0, 115), lambda f: int(np.clip(round(midi(f)), 55, 84))), snare=drum('snare', (128, 48), 38), cym=drum('cym', (128, 48), 49), clap=drum('clap', (128, 0), 39))
    od, tk = OLD['odaiko'], new['taiko']
    new['odaiko'] = lambda: [Ev('odaiko', 60., 1.5, .75, (8, 116), 40, old=od), Ev('odaiko', 61., 1.2, .75, (0, 116), 41, old=od)]
    ho, ha, om = M.ho, M.ha, M.om
    def shout(k, d, g, old): return [Ev('shout', 440 * 2 ** ((k + i - 69) / 12), d, g * w, (0, 52), k + i, old=old) for i, w in ((0, .8), (7, .45), (-5, .5))] + [old() * .45]
    new['ho'] = lambda: shout(45, .3, 1, ho); new['ha'] = lambda: shout(50, .24, 1, ha)
    new['om'] = lambda d: [Ev('drone', 73.4, d, .8, (0, 53), 38, old=lambda: om(d)), Ev('drone', 146.8, d, .3, (0, 52), 45, old=lambda: om(d)), om(d) * .3]
    new['cluster'] = lambda f, d: [Ev('cluster', f * m, d, .9, (sect(f * m), 44), old=lambda: OLD['trem'](f, d)) for m in (.5, .53, 1, 1.06, 1.125, 1.19, 1.42)]
    for mod in (L, M):
        for n, fn in new.items():
            if hasattr(mod, n): setattr(mod, n, fn)
INS['shout'] = (None, 0, 0, 0, .06); INS['drone'] = (None, 0, 0, 1, .05); INS['cluster'] = (None, 0, -.1, 2, 0)

# ---------------------------------------------------------------- Song をさしかえる
_put, _line = L.Song.put, L.Song.line
def put(s, x, at, g=1.0):
    for e in x if isinstance(x, list) else [x]:
        if not isinstance(e, Ev): _put(s, e, at, g); continue
        pre = e.preset or getattr(s, 'force', None) or INS[e.name][0](e.f, e.d)
        s.__dict__.setdefault('parts', {}).setdefault((e.name, pre, e.cents, getattr(s, 'tag', '')), []).append((at * s.q, e, g * e.g))
def line(s, fn, notes, at, g=1.0, octv=0, leg=1.0):               # 1本の旋律は、とちゅうで楽器を持ちかえない
    fs = [L.fq(n) * 2 ** octv for n, _ in notes if n != 'r']; ds = [d * s.q for n, d in notes if n != 'r']
    name = next((k for k in INS if getattr(M, k, None) is fn or getattr(L, k, None) is fn), None)
    s.lines = getattr(s, 'lines', 0) + 1; s.tag = f'line{s.lines}'
    if name and INS[name][0]: s.force = INS[name][0](float(np.exp(np.mean(np.log(fs)))), float(np.median(ds)))
    try: return _line(s, fn, notes, at, g, octv, leg)
    finally: s.tag = ''; s.force = None
def original(fn):                                                 # もとの合成音を、さしかえる前の楽器で作る（大きさをくらべるため）
    now = [(mod, n, getattr(mod, n)) for mod in (L, M) for n in OLD if hasattr(mod, n)]
    for mod, n, _ in now: setattr(mod, n, OLD[n])
    try: return fn()
    finally:
        for mod, n, f in now: setattr(mod, n, f)
_cal = {}
def level(name, pre, e):                                          # 前の音づくりと同じバランスになるように、楽器ごとの大きさを測る
    k = (name, pre)
    if k not in _cal:
        n = int(HZ * 1.2); key = e.key if e.key is not None else int(round(midi(e.f))); w = original(e.old); m = min(len(w), int(.5 * SR))
        a = play(pre, [(.0, max(.3, min(e.d, 1.0)), key, 96)], n * 2)[:, :int(.5 * HZ)]
        _cal[k] = np.sqrt((w[:m] ** 2).mean()) / max(1e-5, np.sqrt((a ** 2).sum(0).mean()))
    return _cal[k]
def mix(s):
    n = int(round(s.beats * s.q * HZ)); out = np.zeros((2, n))
    for (name, pre, cents, tag), xs in s.parts.items():
        hold, pan, sus, early = INS[name][1:]; top = max(g for _, _, g in xs); cal = level(name, pre, xs[0][1]); notes, shape = [], []
        jit = .004 if INS[name][0] is None else .009 if tag else .012
        for t, e, g in xs:
            key = e.key if e.key is not None else int(round(midi(e.f))); d = e.d + (.05 if sus == 1 and tag else 0)
            v = int(np.clip(98 * np.sqrt(g / top) * rnd.normal(1, .045), 18, 122)); t0 = t - early + np.clip(rnd.normal(0, jit), -2 * jit, 2 * jit)
            notes.append((t0, d, key, v))
            if sus == 1:                                          # 息づかい・弓づかい：長い音はふくらんで、おさまる
                if d > 1: shape += [(t0 + d * u, int(c)) for u, c in ((0, 88), (.12, 98), (.25, 108), (.4, 118), (.55, 122), (.7, 114), (.85, 102))]
                else: shape.append((t0, 112))
            if sus == 2: shape += [(t0 + d * u / 24, int(20 + 107 * (u / 24) ** 1.6)) for u in range(24)]
        w = play(pre, notes, n, cents, shape); p = pan if pan is not None else PAN[pre[0]]
        l, r = np.cos((p + 1) * np.pi / 4), np.sin((p + 1) * np.pi / 4); mid = w.mean(0); side = (w[0] - w[1]) / 2
        if os.environ.get('DBG'): print('  ', name, pre, tag, 'cal %.2f' % cal, '音量 %.1f dB' % (20 * np.log10(w.std() * cal * top + 1e-9)), 'n', len(xs), flush=True)
        out += np.stack([mid * l * 1.414 + side * .6, mid * r * 1.414 - side * .6]) * cal * top
    if np.abs(s.b).max() > 0:                                     # 録音の無い音（泡・クジラ・ささやきなど）は前のまま足す
        X = np.fft.rfft(s.b); Y = np.zeros(n // 2 + 1, complex); m = min(len(X), len(Y)); Y[:m] = X[:m]; out += np.fft.irfft(Y, n) * n / len(s.b)
    return out
def finish(s, name, lufs, wet=.3, tail=.55, bed=0.0):
    b = mix(s); n = b.shape[1]; q = np.random.RandomState(1); f = np.fft.rfftfreq(n, 1 / HZ); rt = 1.1 + tail * 1.8   # rt ＝ 残響の長さ（秒）
    B = np.fft.rfft(b); mono = np.fft.rfft(b.mean(0)); wetb = np.zeros_like(b); k = min(n, int(HZ * rt * 1.3)); t = np.arange(k) / HZ
    for c in (0, 1):                                              # ホールの響き：左右で別の反射。高い音ほど早く消える
        ir = np.zeros(n)
        for lo, hi, m in ((0, 400, 1.1), (400, 2500, 1.0), (2500, 7000, .6), (7000, 20000, .3)):
            z = np.fft.rfft(q.normal(0, 1, k)); zf = np.fft.rfftfreq(k, 1 / HZ); z[(zf < lo) | (zf >= hi)] = 0; ir[:k] += np.fft.irfft(z, k) * np.exp(-6.9 * t / (rt * m))
        ir[:int(.022 * HZ)] = 0
        for _ in range(9): ir[int(q.uniform(.009, .07) * HZ)] += q.uniform(3, 9) * q.choice([-1, 1])
        wetb[c] = np.fft.irfft((.6 * B[c] + .4 * mono) * np.fft.rfft(ir), n)
    b = b + wetb / wetb.std() * b.std() * wet * 1.25
    if bed:
        w = np.fft.irfft(np.fft.rfft(q.normal(0, 1, n)) / (1 + (f / 350) ** 2), n) * (.55 + .45 * np.sin(2 * np.pi * np.arange(n) / n * 4)); b = b + w / w.std() * b.std() * bed * .5
    X = np.fft.rfft(b); X *= 1 / np.sqrt(1 + (30 / np.maximum(f, 1)) ** 8); b = np.fft.irfft(X, n); b /= np.abs(b).max(); g = 1.0
    p = os.path.join('/tmp', name + '.wav')
    for _ in range(6):
        y = np.tanh(b * g) * .85; w = wave.open(p, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(HZ); w.writeframes((y.T * 32767).astype('<i2').tobytes()); w.close()
        r = subprocess.run(['ffmpeg', '-nostdin', '-i', p, '-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr; now = float(re.findall(r'I:\s+(-?[\d.]+) LUFS', r)[-1])
        if abs(now - lufs) < .3: break
        g *= 10 ** ((lufs - now) / 20)
    o = os.path.join(os.environ.get('OUT', L.A), name + '.ogg')
    subprocess.run(['ffmpeg', '-nostdin', '-y', '-loglevel', 'error', '-i', p, '-c:a', 'libvorbis', '-q:a', '2.5', o], check=True); os.remove(p)
    print(name, round(n / HZ, 1), 's', now, 'LUFS  drive', round(g, 2), 'parts', len(s.parts), os.path.getsize(o) // 1024, 'KB', flush=True)
OLD3 = ['castle', 'forest', 'dungeon', 'cathedral', 'forge', 'tomb', 'boss']
def main():
    install(); L.Song.put = put; L.Song.line = line
    L.Song.save = lambda s, name, vol=.55, wet=.3, bed=0.0, tone=2: finish(s, name, -17.5 if name == 'music_boss' else -19.0, wet, .6, bed)
    M.S4.out = lambda s, name, lufs, wet=.3, tail=.55: finish(s, name, lufs, wet, tail)
    src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'music3.py'), encoding='utf8').read()
    for n in WANT or OLD3 + list(M.SONGS):
        L.rs.seed(7)
        if n in OLD3: sys.argv = ['music3.py', n]; exec(compile(src, 'music3.py', 'exec'), {'__name__': 'music3', '__file__': __file__})
        else: M.SONGS[n]()
if __name__ == '__main__': main()
