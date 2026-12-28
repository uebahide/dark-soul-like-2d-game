# 持ち物メニューのアイコン（24×24）を描く。  python3 tools/art/icons.py → assets/icons/*.png
import os
from PIL import Image, ImageDraw, ImageFilter, ImageChops
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'icons', '')
if not os.path.isdir(os.path.dirname(OUT[:-1])): OUT = os.path.expanduser('~/dark-castle-game/assets/icons/')
os.makedirs(OUT, exist_ok=True)
PAL = dict(bone=(226, 218, 190), steel=(150, 164, 190), dragon=(60, 178, 140), leather=(150, 98, 58), magic=(168, 100, 236), wolf=(128, 116, 104),
           wind=(110, 214, 226), ash=(120, 118, 128), ember=(240, 130, 50), gold=(244, 200, 70), wood=(120, 78, 44), red=(200, 60, 60), white=(240, 240, 232), iron=(130, 138, 150), fang=(246, 240, 214))
def sh(c, f): return tuple(max(0, min(255, int(v * f))) for v in c)
def layer(img, draw_fn, color):
    m = Image.new('L', (24, 24), 0); draw_fn(ImageDraw.Draw(m))
    edge = m.filter(ImageFilter.MaxFilter(3))
    img.paste(sh(color, .28) + (255,), (0, 0), edge)                       # ふち
    img.paste(color + (255,), (0, 0), m)
    hi = ImageChops.subtract(m, ImageChops.offset(m, 1, 1)); lo = ImageChops.subtract(m, ImageChops.offset(m, -1, -1))
    img.paste(sh(color, 1.3) + (255,), (0, 0), hi); img.paste(sh(color, .68) + (255,), (0, 0), lo)   # 光と影
def icon(name, *layers):
    img = Image.new('RGBA', (24, 24), (0, 0, 0, 0))
    for fn, col in layers: layer(img, fn, PAL[col] if isinstance(col, str) else col)
    img.save(OUT + name + '.png')
P = lambda pts: (lambda d: d.polygon(pts, fill=255))
R = lambda box: (lambda d: d.rectangle(box, fill=255))
E = lambda box: (lambda d: d.ellipse(box, fill=255))
Ln = lambda a, b, w: (lambda d: d.line([a, b], fill=255, width=w))
def sword(n, c, g): icon(n, (P([(20, 2), (22, 4), (11, 15), (9, 13)]), c), (Ln((6, 11), (13, 18), 2), g), (Ln((4, 20), (8, 16), 2), 'wood'), (E((2, 19, 5, 22)), g))
def armor(n, c, t): icon(n, (P([(6, 4), (10, 3), (12, 6), (14, 3), (18, 4), (21, 9), (18, 11), (18, 21), (6, 21), (6, 11), (3, 9)]), c), (R((7, 15, 17, 16)), t), (R((11, 8, 13, 13)), t))
def shield(n, c, t): icon(n, (P([(5, 3), (19, 3), (19, 12), (12, 21), (5, 12)]), c), (R((11, 6, 13, 16)), t), (R((8, 9, 16, 11)), t))
def helm(n, c, t): icon(n, (lambda d: (d.ellipse((5, 4, 19, 18), fill=255), d.rectangle((5, 11, 19, 19), fill=255)), c), (R((8, 12, 16, 13)), (30, 26, 34)), (P([(12, 1), (16, 2), (13, 6)]), t))
def shoes(n, c, t): icon(n, (P([(8, 3), (14, 3), (14, 13), (20, 16), (21, 20), (7, 20)]), c), (R((8, 5, 14, 6)), t), (R((7, 20, 21, 21)), sh(PAL[c], .5)))
sword('bone_sword', 'bone', 'wood'); sword('steel_sword', 'steel', 'gold'); sword('dragon_sword', 'dragon', 'red')
armor('leather_armor', 'leather', 'wood'); armor('steel_armor', 'steel', 'gold'); armor('dragon_armor', 'dragon', 'gold')
shield('bone_shield', 'bone', 'wood'); shield('steel_shield', 'steel', 'gold')
helm('bone_helm', 'bone', 'wood'); helm('steel_helm', 'steel', 'red')
icon('magic_crown', (P([(4, 7), (8, 13), (12, 5), (16, 13), (20, 7), (19, 19), (5, 19)]), 'gold'), (E((10, 13, 14, 17)), 'magic'))
shoes('wolf_shoes', 'wolf', 'bone'); shoes('wind_shoes', 'wind', 'white')
icon('ash_cape', (P([(8, 3), (16, 3), (20, 21), (15, 19), (12, 21), (9, 19), (4, 21)]), 'ash'), (E((10, 2, 14, 6)), 'gold'))
def ring(n, c, gem): icon(n, (lambda d: d.ellipse((5, 8, 19, 22), outline=255, width=3), c), (P([(12, 2), (16, 6), (12, 10), (8, 6)]), gem))
ring('ember_ring', 'iron', 'ember'); ring('gold_ring', 'gold', 'white')
icon('dragon_charm', (lambda d: d.arc((5, -6, 19, 12), 0, 180, fill=255, width=1), 'gold'), (P([(12, 9), (18, 15), (12, 22), (6, 15)]), 'dragon'), (E((10, 13, 14, 17)), 'red'))
# 素材・お金・残り火
icon('bone', (lambda d: (d.line([(6, 18), (18, 6)], fill=255, width=3), [d.ellipse(b, fill=255) for b in [(3, 16, 7, 20), (5, 19, 9, 23), (15, 1, 19, 5), (18, 4, 22, 8)]]), 'bone'))
icon('fang', (P([(7, 3), (17, 3), (16, 10), (11, 21), (9, 12)]), 'fang'), (R((7, 3, 17, 5)), 'red'))
icon('iron', (P([(7, 8), (19, 8), (22, 17), (4, 17)]), 'iron'), (P([(8, 9), (18, 9), (19, 11), (7, 11)]), 'steel'))
icon('magic', (P([(12, 2), (18, 9), (15, 21), (9, 21), (6, 9)]), 'magic'), (P([(12, 4), (14, 9), (12, 18), (11, 9)]), (214, 180, 255)))
icon('scale', (P([(12, 2), (20, 8), (18, 16), (12, 22), (6, 16), (4, 8)]), 'dragon'), (Ln((12, 5), (12, 19), 1), (30, 110, 90)), (Ln((7, 9), (17, 9), 1), (30, 110, 90)))
icon('gold', (E((3, 9, 14, 20)), 'gold'), (E((10, 4, 21, 15)), 'gold'), (R((15, 7, 16, 12)), sh(PAL['gold'], .6)))
icon('souls', (P([(12, 2), (17, 10), (19, 16), (15, 21), (9, 21), (5, 16), (8, 11), (9, 14)]), 'ember'), (P([(12, 11), (15, 17), (12, 20), (9, 17)]), 'gold'))
print(len(os.listdir(OUT)), 'icons')
