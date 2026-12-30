# 残り火・魔法・宝箱・本のアイコン（装備とサブ武器は gear_art.py、素材とお金は loot_art.py）。もとは 持ち物メニューのアイコン（24×24）を描く。  python3 tools/art/icons.py → assets/icons/*.png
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
PAL.update(hide=(150, 98, 58), silk=(206, 198, 226), spirit=(120, 220, 200), coral=(236, 100, 110), pearl=(232, 224, 236), sea=(50, 160, 200), deep=(60, 70, 170), toad=(130, 160, 60), thorn=(50, 116, 70), leaf=(100, 200, 90), heart=(170, 90, 50), petal=(220, 80, 170), amber=(240, 160, 40), mist=(180, 180, 230))
# 残り火（お金と素材の絵は loot_art.py で描く）
icon('souls', (P([(12, 2), (17, 10), (19, 16), (15, 21), (9, 21), (5, 16), (8, 11), (9, 14)]), 'ember'), (P([(12, 11), (15, 17), (12, 20), (9, 17)]), 'gold'))
print(len(os.listdir(OUT)), 'icons')

# ---- 魔法（spell_◯◯）、宝箱と魔法の本 ----
PAL.update(blue=(90, 150, 240), ice=(150, 220, 255), green=(120, 220, 150), dark=(52, 50, 66), yellow=(255, 230, 110))
A = lambda box, a0, a1, w: (lambda d: d.arc(box, a0, a1, fill=255, width=w))
icon('spell_light_blade', (P([(3, 12), (16, 8), (22, 12), (16, 16)]), 'yellow'), (Ln((6, 12), (18, 12), 1), 'white'))
icon('spell_fire_ball', (E((6, 7, 20, 21)), 'ember'), (P([(8, 10), (6, 2), (12, 7), (15, 3), (17, 9)]), 'ember'), (E((10, 12, 16, 18)), 'yellow'))
icon('spell_ice_spear', (P([(3, 21), (14, 6), (21, 3), (18, 10)]), 'ice'), (Ln((6, 18), (18, 6), 1), 'white'))
icon('spell_thunder', (P([(13, 1), (6, 13), (11, 13), (8, 23), (18, 9), (13, 9), (16, 1)]), 'yellow'))
icon('spell_heal', (R((9, 4, 14, 20)), 'green'), (R((4, 9, 19, 14)), 'green'), (R((11, 6, 12, 18)), 'white'))
icon('spell_barrier', (lambda d: d.ellipse((3, 3, 21, 21), outline=255, width=3), 'blue'), (E((9, 9, 15, 15)), 'ice'))
icon('spell_wind_blade', (A((0, 2, 18, 22), -70, 70, 3), 'green'), (A((6, 5, 22, 19), -60, 60, 2), 'white'))
icon('chest', (R((3, 10, 20, 20)), 'wood'), (P([(3, 10), (5, 5), (18, 5), (20, 10)]), 'leather'), (R((3, 10, 20, 11)), 'gold'), (R((10, 9, 13, 14)), 'gold'))
icon('chest_open', (R((3, 12, 20, 20)), 'wood'), (P([(4, 4), (19, 4), (20, 8), (3, 8)]), 'leather'), (R((4, 9, 19, 11)), 'dark'), (R((3, 12, 20, 13)), 'gold'))
icon('book', (P([(4, 5), (12, 7), (20, 5), (20, 19), (12, 21), (4, 19)]), 'magic'), (Ln((12, 7), (12, 21), 1), 'gold'), (E((14, 10, 18, 14)), 'yellow'))
