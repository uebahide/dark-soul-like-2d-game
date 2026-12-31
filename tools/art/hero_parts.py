# 装備ごとの「形」を描く。主人公の絵（player.png）と、その装備を着けた絵をくらべて、
# ちがう所だけを assets/sprites/hero/<装備の名前>.png に書く（すきとおっていない所が「置きかえる所」）。コマごとの「変わる所の四角」は rects.json。
# ゲームは、これを主人公の絵に重ねて使う（scripts/core/game.gd の hero_texture）。
# 新しい形を足す：下の SHAPES に1行足して、 python3 tools/art/hero_parts.py
import os, sys, json
import numpy as np
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
from hero_pack import pack
src = open(os.path.join(here, 'chars.py')).read().split('\n')
g = {'__file__': os.path.join(here, 'chars.py')}
cut = next(i for i, l in enumerate(src) if l.startswith('nosword=dict(PL)')); end = next(i for i, l in enumerate(src) if '追加：新しい敵' in l)     # 主人公の分だけを読む（行の番号で決めない）
exec('\n'.join(src[:cut]), g); exec('\n'.join(l for l in src[cut:end] if l.startswith("pl['")), g)
PL, pl, sheet, knight = g['PL'], g['pl'], g['sheet'], g['knight']
OUT = os.path.join(here, '..', '..', 'assets', 'sprites', 'hero', '')
if not os.path.isdir(os.path.join(here, '..', '..', 'assets')): OUT = os.path.expanduser('~/dark-castle-game/assets/sprites/hero/')
os.makedirs(OUT, exist_ok=True)
HORN = ((150, 140, 110), (226, 218, 190), (255, 250, 230)); GEM = ((90, 40, 150), (168, 100, 236), (220, 180, 255)); GOLD = ((150, 110, 50), (220, 172, 70), (255, 232, 150))
# ---- かぶとの形 ----
def horned(c, h, s, p, R):          # 骨のかぶと：左右に角
    knight(c, h, s, p, R); x, y = h
    c.part([('poly', [(x - 2.6 * s, y - 2.6 * s), (x - 6.5 * s, y - 8.5 * s), (x - 1 * s, y - 4.2 * s)])], HORN)
    c.part([('poly', [(x + 1.2 * s, y - 3.6 * s), (x + 4.6 * s, y - 9 * s), (x + 3 * s, y - 2.8 * s)])], HORN)
def crested(c, h, s, p, R):         # 鋼のかぶと：大きな羽かざりと、ひさし
    x, y = h
    c.part([('poly', [(x + 1 * s, y - 4 * s), (x - 2 * s, y - 9 * s), (x - 7 * s, y - 8 * s), (x - 10 * s - p['cape'] * .06, y - 2 * s), (x - 6 * s, y - 2 * s), (x - 3 * s, y - 2.5 * s)])], R['plume'])
    knight(c, h, s, p, R)
    c.part([('limb', (x - 1 * s, y - 2.2 * s), (x + 4.6 * s, y - 1.6 * s), 1 * s, 1 * s)], R['trim'], False)
def crowned(c, h, s, p, R):         # 魔石のかんむり：王冠と宝石
    knight(c, h, s, p, R); x, y = h
    c.part([('poly', [(x - 3.6 * s, y - 2.6 * s), (x - 4.4 * s, y - 7.4 * s), (x - 2.2 * s, y - 5 * s), (x - .6 * s, y - 8.6 * s), (x + .8 * s, y - 5 * s), (x + 3.2 * s, y - 7.4 * s), (x + 3.4 * s, y - 2.6 * s)])], GOLD)
    c.part([('ell', (x - .4 * s, y - 4.4 * s), 1.1 * s, 1.1 * s)], GEM)
def hooded(c, h, s, p, R):          # 皮のずきん：とがった ずきん（羽かざりなし）
    x, y = h
    c.part([('ell', (x + .4 * s, y + .3 * s), 3 * s, 3.6 * s)], ((8, 6, 12),) * 3, False)
    c.part([('poly', [(x - 4.4 * s, y + 4 * s), (x - 4.6 * s, y - 1 * s), (x - 2.4 * s, y - 5.6 * s), (x + 1.6 * s, y - 5.2 * s), (x + 3.8 * s, y - 2.4 * s), (x + 1 * s, y - 2.2 * s), (x - .4 * s, y + 1 * s), (x + .6 * s, y + 4.4 * s)])], R['helm'])
    c.px(x + 2.2 * s, y - .2 * s, (255, 214, 140))
def flat(c, h, s, p, R):            # 鉄のかぶと：頭の平らな、がんじょうなかぶと
    x, y = h
    c.part([('poly', [(x - 3.8 * s, y + 4 * s), (x - 4 * s, y - 3.8 * s), (x - 1 * s, y - 5 * s), (x + 3.4 * s, y - 4.4 * s), (x + 4.4 * s, y + .4 * s), (x + 3.2 * s, y + 4 * s)])], R['helm'])
    c.part([('limb', (x + .4 * s, y - .6 * s), (x + 4 * s, y - .6 * s), .9 * s, .9 * s)], ((10, 8, 14),) * 3, False)
    c.part([('limb', (x + 2.2 * s, y - 3.8 * s), (x + 2.4 * s, y + 3 * s), .8 * s, .8 * s)], R['trim'], False)
    c.px(x + 3.2 * s, y - .6 * s, (255, 214, 140))
def masked(c, h, s, p, R):          # 霊の仮面：白い仮面と、うしろへ流れる羽
    x, y = h
    c.part([('poly', [(x - 1 * s, y - 3 * s), (x - 6 * s, y - 7 * s), (x - 10 * s - p['cape'] * .05, y - 4 * s), (x - 5 * s, y - 1 * s)])], R['plume'])
    c.part([('ell', (x, y - .3 * s), 3.9 * s, 4.2 * s), ('poly', [(x - 3 * s, y), (x + 3.6 * s, y), (x + 2.8 * s, y + 4 * s), (x - 2.4 * s, y + 4 * s)])], R['helm'])
    c.part([('ell', (x + 1.8 * s, y + .4 * s), 2.3 * s, 3.4 * s)], ((150, 160, 170), (226, 234, 240), (255, 255, 255)))
    c.px(x + 1.6 * s, y - .4 * s, (20, 16, 26)); c.px(x + 3.2 * s, y - .4 * s, (20, 16, 26))
def dragonhead(c, h, s, p, R):      # 竜のかぶと：うしろ向きの大きな角と、背びれ
    x, y = h
    c.part([('poly', [(x - 1 * s, y - 4 * s), (x - 4 * s, y - 8 * s), (x - 8 * s, y - 6 * s), (x - 9 * s, y - 1 * s), (x - 5 * s, y - 2 * s)])], R['plume'])
    knight(c, h, s, p, R)
    c.part([('poly', [(x - 2 * s, y - 3 * s), (x - 9 * s, y - 9.5 * s), (x - 3.6 * s, y - 1 * s)])], HORN)
    c.part([('poly', [(x + 1 * s, y - 3.8 * s), (x - 3 * s, y - 10.5 * s), (x + 3 * s, y - 3 * s)])], HORN)
def ch(**k):
    d = dict(PL); d.update(k); return d
# よろい・盾・くつ・マントと、ほかの かぶとは hero_gear.py、武器は hero_weapons.py。
# 名前は、装備の "form"（scripts/core/items.gd の EQUIPMENT）に書く名前。剣の len は、装備の reach と合わせる
SHAPES = {
    'steel_helm': ch(head=crested),
    'magic_crown': ch(head=crowned),
    'hide_hood': ch(head=hooded),
    'iron_helm': ch(head=flat),
    'spirit_mask': ch(head=masked),
    'dragon_helm': ch(head=dragonhead),
}
sys.path.insert(0, here)
import hero_weapons, hero_gear      # 武器と、よろい・盾・かぶと・くつ・マント（1つずつ描いた形）
for name, k in hero_gear.GEAR.items(): SHAPES[name] = ch(**k)
for name, (fn, L) in hero_weapons.WEAPONS.items(): SHAPES[name] = ch(weapon=dict(kind='custom', len=L, w=3, fn=fn))
for c in SHAPES.values():
    if c['head'] is not PL['head']: c['ownhead'] = 1
# ふったときの弧の色：(うすい色, 明るい色)
SLASH = {
    'bone_sword': ((170, 160, 130), (250, 244, 220)),
    'fang_dagger': ((180, 60, 60), (255, 220, 200)),
    'iron_sword': ((120, 126, 140), (225, 230, 238)),
    'steel_sword': ((90, 140, 230), (235, 246, 255)),
    'silk_rapier': ((170, 160, 200), (255, 250, 255)),
    'magic_sword': ((140, 70, 230), (235, 205, 255)),
    'spirit_blade': ((50, 170, 160), (210, 255, 240)),
    'knight_sword': ((110, 140, 190), (255, 250, 225)),
    'ember_sword': ((225, 70, 20), (255, 214, 110)),
    'dragon_sword': ((20, 150, 110), (170, 255, 200)),
    'pirate_cutlass': ((200, 140, 30), (255, 240, 160)),
    'shell_dagger': ((200, 150, 190), (255, 245, 250)),
    'coral_sword': ((230, 80, 100), (255, 205, 195)),
    'pearl_rapier': ((190, 180, 215), (255, 255, 255)),
    'anchor_blade': ((40, 70, 190), (170, 210, 255)),
    'abyss_blade': ((40, 40, 130), (130, 240, 255)),
    'sea_trident': ((30, 130, 210), (185, 245, 255)),
    'venom_dagger': ((90, 150, 30), (215, 250, 110)),
    'mist_dagger': ((140, 140, 200), (240, 242, 255)),
    'thorn_rapier': ((40, 120, 60), (180, 240, 160)),
    'petal_rapier': ((220, 70, 160), (255, 205, 235)),
    'amber_sword': ((225, 130, 20), (255, 235, 140)),
    'beetle_greatsword': ((30, 110, 80), (150, 240, 170)),
    'heartwood_sword': ((110, 170, 60), (225, 255, 170)),
}
for name, col in SLASH.items(): SHAPES[name]['slashcol'] = col
def poses(name):                    # 長い武器は、走る・防御・休む のコマで先が絵の外に切れるので、持つ角度を少し寝かせる
    L = hero_weapons.WEAPONS.get(name, (None, 0))[1]; out = {}
    for n, (fps, loop, ps) in pl.items():
        ps = [dict(p) for p in ps]
        for p in ps:
            if L >= 17 and n == 'run': p['wep'] -= 24 + (L - 17) * 1.2
            if L >= 17 and n in ('guard', 'guard_walk', 'rest'): p['wep'] = 62
        out[n] = (fps, loop, ps)
    return out
sheet(PL, pl, 128, 96, 88, '/tmp/hero_base.png'); base = np.array(Image.open('/tmp/hero_base.png').convert('RGBA'))
real = np.array(Image.open(os.path.join(OUT, '..', 'player.png')).convert('RGBA'))
assert (base == real).all(), 'player.png が chars.py と合っていない。先に chars.py で描き直す'
known = {tuple(q) for v in json.load(open(os.path.join(OUT, '..', 'player_parts.json'))).values() for q in v['colors']}
def make(name):
    f = '/tmp/hero_v_%s.png' % name
    sheet(SHAPES[name], poses(name), 128, 96, 88, f); v = np.array(Image.open(f).convert('RGBA')); os.remove(f)
    diff = (v != base).any(axis=2)
    out, rects = pack(v, diff)                  # 1枚にまとめる（hero_pack.py）。変わる所の四角は rects.json へ
    Image.fromarray(out, 'RGBA').save(OUT + name + '.png')
    return name, rects, int(diff.sum())
if __name__ == '__main__':
    from multiprocessing import Pool
    for n, c in vars(hero_gear).items():        # 決まった色が、装備で変わる色と ぶつかっていないか
        if n.isupper() and isinstance(c, tuple) and len(c) == 3: assert not {tuple(q) for q in c} & known, n
    rp = OUT + 'rects.json'; rects = json.load(open(rp)) if os.path.exists(rp) else {}
    with Pool(max(1, (os.cpu_count() or 2) - 1)) as pool:
        for name, rc, n in pool.imap_unordered(make, sys.argv[1:] or list(SHAPES)):
            rects[name] = rc; print('%s %d px' % (name, n), flush=True)
    json.dump({k: rects[k] for k in sorted(rects) if k in SHAPES}, open(rp, 'w'), separators=(',', ':'))
