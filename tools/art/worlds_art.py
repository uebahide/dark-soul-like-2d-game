"""ワールドを選ぶ画面の「世界を閉じこめた水晶玉」の絵（96×96）を作る。
    python3 tools/art/worlds_art.py            # assets/ui/world_1〜3 と world_unknown（.tres と .ctex）
    python3 tools/art/worlds_art.py preview    # 見本 /tmp/worlds_art.png も作る
玉の中の景色は、そのワールドのステージの背景（assets/background の sky・far・near）を重ねて小さくした物。
ワールドを足すときは WORLDS に1行足す（背景の名前、切り出すまん中、切り出す大きさ、玉のまわりの光の色）。
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hd
from PIL import Image, ImageDraw, ImageFilter
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
A = os.path.join(ROOT, 'assets', '')
S = 96                 # 絵の大きさ
CX, CY, R = 48, 37, 33  # 玉のまん中と半径（下は台座。画面では台座の上に「クリア」の字が重なる）
BIG = 4                # 4倍の大きさで描いてから、ちぢめる（ふちが なめらかになる）

# 名前: (背景, 切り出すまん中 x・y, 切り出す一辺, 光の色)
WORLDS = {
    'world_1': ('castle', 118, 150, 170, (255, 150, 70)),
    'world_2': ('beach', 292, 165, 210, (90, 200, 230)),
    'world_3': ('canopy', 292, 118, 200, (140, 230, 120)),
}


def scene(key, cx, cy, side):      # 背景は2倍の細かさの絵（数字は もとの大きさの目もり）
    full = Image.new('RGBA', (960, 540), (10, 9, 14, 255))
    for part in ['sky', 'far', 'near']:
        full.alpha_composite(hd.load('background/%s_%s' % (key, part)).convert('RGBA').crop((0, 0, 960, 540)))
    x0 = max(0, min(480 - side, cx - side // 2))
    y0 = max(0, min(270 - side, cy - side // 2))
    return full.crop((x0 * 2, y0 * 2, (x0 + side) * 2, (y0 + side) * 2)).convert('RGB')


def mist():
    """まだ行けないワールド：暗いもやの玉"""
    rnd = random.Random(7)
    im = Image.new('RGB', (64, 64), (16, 14, 24))
    d = ImageDraw.Draw(im)
    for _ in range(60):
        x, y, r = rnd.randrange(64), rnd.randrange(64), rnd.randrange(5, 16)
        v = rnd.randrange(18, 52)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(v, v - 4, v + 14))
    return im.filter(ImageFilter.GaussianBlur(4))


def orb(inside, glow, locked=False):
    n = S * BIG
    cx, cy, r = CX * BIG, CY * BIG, R * BIG
    out = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    # まわりの光
    aura = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(aura).ellipse((cx - r - 22, cy - r - 22, cx + r + 22, cy + r + 22), fill=glow + (70 if not locked else 22,))
    out.alpha_composite(aura.filter(ImageFilter.GaussianBlur(26)))
    # 台座：鉄の足と金の帯
    d = ImageDraw.Draw(out)
    top, bot = cy + r - 6, 90 * BIG
    iron, iron_hi, iron_lo = (50, 46, 62, 255), (104, 98, 122, 255), (22, 20, 30, 255)
    d.polygon([(cx - 40, top), (cx + 40, top), (cx + 76, bot), (cx - 76, bot)], fill=iron)
    d.polygon([(cx - 40, top), (cx - 22, top), (cx - 50, bot), (cx - 76, bot)], fill=iron_hi)
    d.polygon([(cx + 18, top), (cx + 40, top), (cx + 76, bot), (cx + 44, bot)], fill=iron_lo)
    d.rectangle((cx - 88, bot - 12, cx + 88, bot), fill=iron_lo)
    d.rectangle((cx - 88, bot - 12, cx + 88, bot - 9), fill=iron_hi)
    gold, gold_hi, gold_lo = (196, 150, 70, 255), (255, 226, 140, 255), (110, 76, 36, 255)
    if locked:
        gold, gold_hi, gold_lo = (84, 80, 96, 255), (130, 124, 146, 255), (40, 38, 50, 255)
    d.rectangle((cx - 66, bot - 30, cx + 66, bot - 20), fill=gold)
    d.rectangle((cx - 66, bot - 30, cx + 66, bot - 27), fill=gold_hi)
    d.rectangle((cx - 66, bot - 23, cx + 66, bot - 20), fill=gold_lo)
    # 玉の中の景色
    pic = inside.resize((r * 2, r * 2), Image.LANCZOS).convert('RGBA')
    px = pic.load()
    for y in range(r * 2):
        for x in range(r * 2):
            dx, dy = (x - r) / r, (y - r) / r
            q = dx * dx + dy * dy
            if q > 1.0:
                px[x, y] = (0, 0, 0, 0)
                continue
            # 玉のかげ：ふちと右下を暗く、左上を少し明るく
            k = 1.0 - 0.62 * q ** 2.2
            k *= 1.0 + 0.22 * max(0.0, -(dx + dy) * 0.7) - 0.3 * max(0.0, (dx + dy) * 0.7)
            c = px[x, y]
            px[x, y] = (min(255, int(c[0] * k)), min(255, int(c[1] * k)), min(255, int(c[2] * k + 6 * q)), 255)
    out.alpha_composite(pic, (cx - r, cy - r))
    # ガラスの光：左上の三日月と、小さな点、右下の ふちの光
    shine = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shine)
    sd.ellipse((cx - r + 14, cy - r + 10, cx + 30, cy - 8), fill=(255, 255, 255, 62 if not locked else 30))
    sd.ellipse((cx - r + 34, cy - r + 40, cx + 60, cy + 30), fill=(0, 0, 0, 0))
    shine = shine.filter(ImageFilter.GaussianBlur(5))
    sd = ImageDraw.Draw(shine)
    sd.ellipse((cx - r + 40, cy - r + 30, cx - r + 58, cy - r + 44), fill=(255, 255, 255, 190 if not locked else 90))
    sd.arc((cx - r + 8, cy - r + 8, cx + r - 8, cy + r - 8), 20, 75, fill=glow + (120 if not locked else 40,), width=6)
    mask = Image.new('L', (n, n), 0)
    ImageDraw.Draw(mask).ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    out.paste(Image.alpha_composite(out, shine), mask=mask)
    # 金の輪（左上が明るく、右下が暗い）と、外の黒いふち
    d = ImageDraw.Draw(out)
    d.ellipse((cx - r - 12, cy - r - 12, cx + r + 12, cy + r + 12), outline=(14, 12, 20, 255), width=5)
    d.ellipse((cx - r - 8, cy - r - 8, cx + r + 8, cy + r + 8), outline=gold, width=9)
    d.arc((cx - r - 8, cy - r - 8, cx + r + 8, cy + r + 8), 170, 290, fill=gold_hi, width=4)
    d.arc((cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1), 350, 110, fill=gold_lo, width=4)
    d.ellipse((cx - r + 1, cy - r + 1, cx + r - 1, cy + r - 1), outline=(14, 12, 20, 255), width=3)
    # 輪の上と左右の かざりの石
    for ang in (-90, 180, 0):
        gx, gy = cx + math.cos(math.radians(ang)) * (r + 4), cy + math.sin(math.radians(ang)) * (r + 4)
        d.polygon([(gx, gy - 13), (gx + 11, gy), (gx, gy + 13), (gx - 11, gy)], fill=(14, 12, 20, 255))
        d.polygon([(gx, gy - 9), (gx + 7, gy), (gx, gy + 9), (gx - 7, gy)], fill=glow + (255,) if not locked else (70, 66, 84, 255))
        d.polygon([(gx, gy - 9), (gx - 7, gy), (gx, gy)], fill=(255, 255, 255, 150) if not locked else (120, 116, 136, 255))
    # 台座の つめ（玉を下から つかむ、曲がった鉄の うで）
    box = (cx - r - 16, cy - r - 16, cx + r + 16, cy + r + 16)
    for a0, a1 in ((38, 78), (102, 142)):
        d.arc(box, a0, a1, fill=(14, 12, 20, 255), width=24)
        d.arc((box[0] + 3, box[1] + 3, box[2] - 3, box[3] - 3), a0 + 2, a1 - 2, fill=iron, width=17)
        d.arc((box[0] + 3, box[1] + 3, box[2] - 3, box[3] - 3), a0 + 2, a1 - 2, fill=iron_hi if a0 > 90 else iron_lo, width=5)
    if locked:      # まん中に「？」
        d.arc((cx - 26, cy - 40, cx + 26, cy + 8), 190, 90, fill=(150, 144, 176, 255), width=11)
        d.line((cx, cy + 6, cx, cy + 22), fill=(150, 144, 176, 255), width=11)
        d.ellipse((cx - 7, cy + 36, cx + 7, cy + 50), fill=(150, 144, 176, 255))
    small = out.resize((S * 2, S * 2), Image.LANCZOS)      # 2倍の細かさ（ゲームの中では96×96）
    # ふちの半透明をへらす（点の絵らしく）。まわりの光は残す
    return small


def main():
    made = []
    for name, (key, x, y, side, glow) in WORLDS.items():
        im = orb(scene(key, x, y, side), glow)
        hd.save(im, 'ui/' + name)
        made.append(im)
    im = orb(mist(), (120, 110, 160), True)
    hd.save(im, 'ui/world_unknown')
    made.append(im)
    if 'preview' in sys.argv:
        sheet = Image.new('RGB', (len(made) * 300, 300), (14, 12, 26))
        for i, im in enumerate(made):
            big = im.resize((288, 288), Image.NEAREST)
            sheet.paste(big, (i * 300 + 6, 6), big)
        sheet.save('/tmp/worlds_art.png')
    print('worlds art ok')


main()
