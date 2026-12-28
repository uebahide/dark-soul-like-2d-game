# 装備ごとの「形」を描く。主人公の絵（player.png）と、その装備を着けた絵をくらべて、
# ちがう所だけを assets/sprites/hero/<装備の名前>.png（絵）と <名前>_m.png（どこを置きかえるか）に書く。
# ゲームは、これを主人公の絵に重ねて使う（scripts/core/game.gd の hero_texture）。
# 新しい形を足す：下の SHAPES に1行足して、 python3 tools/art/hero_parts.py
import os, sys
import numpy as np
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(here, 'chars.py')).read().split('\n')
g = {'__file__': os.path.join(here, 'chars.py')}
exec('\n'.join(src[:67]), g); exec('\n'.join(l for l in src[67:140] if l.startswith("pl['")), g)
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
def ch(**k):
    d = dict(PL); d.update(k); return d
SHAPES = {
    'bone_sword': ch(weapon=dict(kind='sword', len=18, w=3.4, guard=2.0)),
    'steel_sword': ch(weapon=dict(kind='sword', len=21, w=3.0, guard=3.6)),
    'dragon_sword': ch(weapon=dict(kind='sword', len=24, w=4.2, guard=3.8), fuller=1, fullercol=(120, 255, 210)),
    'leather_armor': ch(pauldron=1.9, bulk=.92, skirt=1.35),
    'steel_armor': ch(pauldron=3.5, bulk=1.08),
    'dragon_armor': ch(pauldron=4.2, bulk=1.14, skirt=1.2),
    'bone_shield': ch(shield=1.2),
    'steel_shield': ch(shield=1.55),
    'bone_helm': ch(head=horned),
    'steel_helm': ch(head=crested),
    'magic_crown': ch(head=crowned),
    'ash_cape': ch(capeL=23, capeW=9),
}
sheet(PL, pl, 96, 72, 66, '/tmp/hero_base.png'); base = np.array(Image.open('/tmp/hero_base.png').convert('RGBA'))
real = np.array(Image.open(os.path.join(OUT, '..', 'player.png')).convert('RGBA'))
assert (base == real).all(), 'player.png が chars.py と合っていない。先に chars.py で描き直す'
only = sys.argv[1:]
for name, c in SHAPES.items():
    if only and name not in only: continue
    sheet(c, pl, 96, 72, 66, '/tmp/hero_v.png'); v = np.array(Image.open('/tmp/hero_v.png').convert('RGBA'))
    diff = (v != base).any(axis=2)
    patch = np.zeros_like(v); patch[diff] = v[diff]
    mask = np.zeros_like(v); mask[diff] = (255, 255, 255, 255)
    Image.fromarray(patch, 'RGBA').save(OUT + name + '.png'); Image.fromarray(mask, 'RGBA').save(OUT + name + '_m.png')
    print(name, int(diff.sum()), 'px')
