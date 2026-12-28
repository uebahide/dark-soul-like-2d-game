# 第2・第3ワールドの絵。いまある景色とアイコンの色を変えて作る（python3 tools/art/worlds_art.py）
import os, colorsys
from PIL import Image, ImageDraw
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
if not os.path.isdir(os.path.join(ROOT, 'assets')): ROOT = '/root/dark-castle-game'
A = os.path.join(ROOT, 'assets', '')

def recolor(src, dst, hue, sat=1.0, val=1.0, mix=1.0):
    """色あいを hue（0〜1）に寄せる。mix=どのくらい寄せるか、sat・val=あざやかさ・明るさの倍率"""
    im = Image.open(src).convert('RGBA'); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0: continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            dh = ((hue - h + .5) % 1) - .5
            h = (h + dh * mix) % 1
            s = min(1, s * sat + (0.12 * mix if s < .08 else 0)); v = min(1, v * val)
            r, g, b = colorsys.hsv_to_rgb(h, s, v)
            px[x, y] = (int(r * 255), int(g * 255), int(b * 255), a)
    im.save(dst)

# 景色：名前 → [もとの景色, 色あい, あざやかさ, 明るさ]
THEMES = {
    # 第2ワールド：沈んだ海の都
    'beach': ['forest', .53, 1.25, 1.2], 'coral': ['dungeon', .93, 1.5, 1.15], 'town': ['castle', .50, 1.4, 1.0],
    'temple': ['cathedral', .56, 1.3, 1.05], 'abyss': ['tomb', .66, 1.5, .8], 'seathrone': ['castle', .60, 1.6, 1.1],
    # 第3ワールド：毒の沼と大樹の森
    'swamp': ['forest', .25, 1.5, .95], 'roots': ['dungeon', .08, 1.3, .95], 'canopy': ['forest', .33, 1.7, 1.15],
    'hollow': ['cathedral', .09, 1.5, 1.0], 'mush': ['tomb', .80, 1.6, 1.0], 'crown': ['cathedral', .30, 1.4, 1.1],
}
for name, (src, hue, sat, val) in THEMES.items():
    recolor(A + 'tiles/%s_tiles.png' % src, A + 'tiles/%s_tiles.png' % name, hue, sat, val, .85)
    for part in ('sky', 'far', 'near'):
        recolor(A + 'background/%s_%s.png' % (src, part), A + 'background/%s_%s.png' % (name, part), hue, sat, val, .8)

# 素材のアイコン：名前 → [もとのアイコン, 色あい, あざやかさ, 明るさ]
MATS = {
    'shell': ['fang', .08, 2.5, 1.0], 'seaweed': ['silk', .36, 4.0, .8], 'crabshell': ['hide', .02, 1.6, 1.2], 'jelly': ['spirit', .58, 1.0, 1.1], 'coral': ['ember', .95, 1.2, 1.1],
    'doubloon': ['steel', .13, 4.0, 1.3], 'pearl': ['magic', .55, .3, 1.5], 'mermaid': ['scale', .50, 1.2, 1.2], 'deeplight': ['spirit', .15, 1.5, 1.2], 'seaking': ['magic', .62, 1.3, 1.2],
    'toadskin': ['hide', .28, 1.5, .9], 'venom': ['fang', .78, 3.0, .9], 'spore': ['silk', .85, 3.0, 1.0], 'thorn': ['bone', .30, 3.0, .8], 'amber': ['ember', .10, 1.3, 1.2],
    'beetle': ['steel', .40, 3.0, .9], 'petal': ['ember', .90, 1.0, 1.3], 'mist': ['spirit', .70, .8, 1.2], 'leaf': ['scale', .25, 1.3, 1.2], 'heartwood': ['magic', .05, 1.4, 1.1],
}
for name, (src, hue, sat, val) in MATS.items():
    recolor(A + 'icons/%s.png' % src, A + 'icons/%s.png' % name, hue, sat, val, 1.0)

# ワールドを選ぶ画面の「小さな世界」（96×96）
def k(c, dim): return tuple(v // 3 for v in c) if dim else c
def castle(d, cx, cy):
    d.ellipse((cx - 34, cy + 8, cx + 34, cy + 24), fill=(44, 40, 56))
    d.polygon([(cx - 34, cy + 16), (cx + 34, cy + 16), (cx + 14, cy + 40), (cx - 6, cy + 46), (cx - 20, cy + 34)], fill=(30, 27, 40))
    d.ellipse((cx - 32, cy + 6, cx + 32, cy + 18), fill=(52, 78, 60))
    for x, h, w in [(-20, 22, 8), (-6, 34, 12), (12, 26, 9)]:
        d.rectangle((cx + x, cy + 12 - h, cx + x + w, cy + 12), fill=(92, 96, 118)); d.rectangle((cx + x, cy + 12 - h, cx + x + 2, cy + 12), fill=(60, 62, 82))
        d.polygon([(cx + x - 2, cy + 12 - h), (cx + x + w + 2, cy + 12 - h), (cx + x + w / 2, cy - h)], fill=(150, 50, 56))
        d.rectangle((cx + x + w // 2 - 1, cy + 16 - h, cx + x + w // 2, cy + 20 - h), fill=(255, 200, 90))
    for x in (-28, 24): d.polygon([(cx + x, cy + 12), (cx + x + 4, cy), (cx + x + 8, cy + 12)], fill=(30, 50, 40))
def sea(d, cx, cy):
    d.ellipse((cx - 36, cy - 26, cx + 36, cy + 40), fill=(16, 44, 78)); d.pieslice((cx - 36, cy - 26, cx + 36, cy + 40), 180, 360, fill=(30, 84, 130))
    d.rectangle((cx - 36, cy + 6, cx + 36, cy + 8), fill=(120, 200, 230))
    d.polygon([(cx - 24, cy + 5), (cx - 4, cy + 5), (cx - 8, cy + 12), (cx - 20, cy + 12)], fill=(110, 70, 44))
    d.line((cx - 14, cy + 5, cx - 10, cy - 14), fill=(110, 70, 44), width=2); d.polygon([(cx - 10, cy - 14), (cx, cy - 6), (cx - 11, cy - 2)], fill=(210, 200, 180))
    for x, h in [(4, 14), (12, 20), (22, 12)]:
        d.rectangle((cx + x, cy + 34 - h, cx + x + 6, cy + 34), fill=(70, 120, 130)); d.polygon([(cx + x - 1, cy + 34 - h), (cx + x + 7, cy + 34 - h), (cx + x + 3, cy + 28 - h)], fill=(100, 170, 170))
    for x, y in [(-18, 24), (-10, 30), (-22, 32)]: d.line((cx + x, cy + y + 6, cx + x, cy + y), fill=(230, 110, 130), width=2)
def swamp(d, cx, cy):
    d.ellipse((cx - 36, cy + 10, cx + 36, cy + 30), fill=(40, 60, 36)); d.polygon([(cx - 34, cy + 20), (cx + 34, cy + 20), (cx + 10, cy + 44), (cx - 14, cy + 42)], fill=(34, 30, 26))
    d.ellipse((cx - 30, cy + 12, cx + 30, cy + 24), fill=(86, 70, 120))                       # 毒の沼
    d.polygon([(cx - 7, cy + 18), (cx - 4, cy - 14), (cx + 4, cy - 14), (cx + 8, cy + 18)], fill=(96, 66, 44))   # 大樹
    d.line((cx - 5, cy + 14, cx - 16, cy + 22), fill=(96, 66, 44), width=3); d.line((cx + 6, cy + 14, cx + 18, cy + 22), fill=(96, 66, 44), width=3)
    for x, y, r, c in [(0, -24, 22, (40, 110, 56)), (-14, -14, 14, (52, 130, 64)), (14, -16, 15, (46, 120, 60)), (2, -32, 12, (80, 160, 80))]:
        d.ellipse((cx + x - r, cy + y - r * .7, cx + x + r, cy + y + r * .7), fill=c)
    for x, y in [(-20, 14), (22, 12)]: d.rectangle((cx + x, cy + y, cx + x + 1, cy + y + 4), fill=(230, 220, 200)); d.ellipse((cx + x - 3, cy + y - 3, cx + x + 4, cy + y + 1), fill=(200, 70, 90))
def unknown(d, cx, cy):
    d.ellipse((cx - 30, cy - 20, cx + 30, cy + 36), fill=(22, 20, 30), outline=(50, 46, 66))
    d.arc((cx - 6, cy - 2, cx + 6, cy + 10), 200, 90, fill=(90, 84, 110), width=2); d.line((cx, cy + 10, cx, cy + 14), fill=(90, 84, 110), width=2); d.rectangle((cx - 1, cy + 17, cx, cy + 18), fill=(90, 84, 110))
os.makedirs(A + 'ui', exist_ok=True)
for name, fn in [('world_1', castle), ('world_2', sea), ('world_3', swamp), ('world_unknown', unknown)]:
    im = Image.new('RGBA', (96, 96), (0, 0, 0, 0)); fn(ImageDraw.Draw(im), 48, 40); im.save(A + 'ui/%s.png' % name)
print('worlds art ok')
