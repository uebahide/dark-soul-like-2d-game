# 画面の部品の絵（メニューの枠・バーの枠・回復びん・印）を描く。
#   python3 tools/art/ui_art.py  →  assets/ui/*.png と assets/props/flask_item.png
# 小さな絵は、下の「文字の地図」をそのまま点にしている。文字を書きかえれば形が変わる。
import os, math, sys
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hd, ui_hd
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'ui', '')
PROPS = os.path.join(HERE, '..', '..', 'assets', 'props', '')
os.makedirs(OUT, exist_ok=True)

INK = (10, 7, 14, 255)             # いちばん外のふち
GOLD_HI = (246, 214, 138, 255)
GOLD = (198, 158, 92, 255)
GOLD_MID = (146, 112, 64, 255)
GOLD_LO = (92, 70, 44, 255)
FILL = (15, 12, 27, 242)           # 枠の中の色


def new(w, h, c=(0, 0, 0, 0)):
    return Image.new('RGBA', (w, h), c)


def from_map(rows, pal):
    w = len(rows[0])
    for r in rows:
        assert len(r) == w, (r, len(r), w)
    img = new(w, len(rows))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != '.':
                img.putpixel((x, y), pal[ch])
    return img


# 2倍の細かさの絵の作り方（ui_hd.py）。ここに無い名前は smooth（なめらかに2倍）だけ
FRAMES = ('panel', 'plate', 'bar_frame', 'boss_frame', 'slot', 'slot_sel', 'slot_on', 'tool_slot', 'band', 'emblem')    # 枠：細い光と影を足す
BARS = ('bar_hp', 'bar_lag', 'bar_st', 'bar_mp')                                                                  # バーの中身：なめらかな ぼかし


def save(img, name, folder=None, big=None):           # big：2倍の絵を自分で描いたとき（無ければ img から作る）
    img.save((folder or OUT) + name + '.png')         # もとの細かさの絵も残す（.png を じかに読む所のため）
    if folder is None:                                # ゲームは、あれば 2倍の絵（.tres／.ctex）を使う（scripts/ui/ui_skin.gd の tex → Art.tex）
        if big is None:
            big = ui_hd.grade(img) if name in BARS else ui_hd.soft(img) if name == 'menu_back' else ui_hd.smooth(img)
            if name in FRAMES:
                big = ui_hd.bevel(big)
        hd.save(big, 'ui/' + name)


# ---------- メニューの枠（9つに切って のばす。はしの12ドットは のびない）----------
def panel(size=48, fill=FILL):
    s = size
    img = new(s, s)
    px = img.load()
    for y in range(s):
        for x in range(s):
            d = min(x, y, s - 1 - x, s - 1 - y)          # ふちからの距離
            cx, cy = min(x, s - 1 - x), min(y, s - 1 - y)
            if cx + cy < 3:                                # 角を少し落とす
                continue
            edge = cx + cy == 3
            if d == 0 or edge:
                px[x, y] = INK
            elif d == 1 or cx + cy == 4:
                px[x, y] = GOLD if (x + y) < s else GOLD_MID   # 左上は明るく、右下は暗く
            elif d == 2 or cx + cy == 5:
                px[x, y] = GOLD_LO
            elif d == 4 and cx + cy > 9:
                px[x, y] = (92, 74, 50, 150)               # 内がわの細い線
            else:
                px[x, y] = fill
    # 角のかざり（小さなひし形）
    gem = ["..a..", ".aba.", "abcba", ".aba.", "..a.."]
    pal = {'a': GOLD_MID, 'b': GOLD, 'c': GOLD_HI}
    for ox, oy in [(2, 2), (s - 7, 2), (2, s - 7), (s - 7, s - 7)]:
        for y, r in enumerate(gem):
            for x, ch in enumerate(r):
                if ch != '.':
                    px[ox + x, oy + y] = pal[ch]
    return img


# ---------- 全画面のメニューの背景 ----------
def backdrop():
    w, h = 480, 270
    img = new(w, h)
    px = img.load()
    for y in range(h):
        for x in range(w):
            dx, dy = (x - w / 2) / (w / 2), (y - h / 2) / (h / 2)
            v = max(0.0, 1.0 - (dx * dx * 0.55 + dy * dy * 0.75))     # まん中が少し明るい
            n = ((x * 7 + y * 13) % 5 == 0) * 2                         # ごく弱いざらつき
            px[x, y] = (int(9 + 13 * v) + n, int(8 + 9 * v) + n, int(17 + 19 * v) + n, 246)
    for i in range(w):
        for yy, c in [(1, GOLD_LO), (h - 2, GOLD_LO)]:
            px[i, yy] = c
    for i in range(h):
        for xx, c in [(1, GOLD_LO), (w - 2, GOLD_LO)]:
            px[xx, i] = c
    for i in range(w):
        px[i, 0] = px[i, h - 1] = INK
    for i in range(h):
        px[0, i] = px[w - 1, i] = INK
    gem = ["...a...", "..aba..", ".abcba.", "abcccba", ".abcba.", "..aba..", "...a..."]
    pal = {'a': GOLD_LO, 'b': GOLD_MID, 'c': GOLD}
    for ox, oy in [(0, 0), (w - 7, 0), (0, h - 7), (w - 7, h - 7)]:
        for y, r in enumerate(gem):
            for x, ch in enumerate(r):
                if ch != '.':
                    px[ox + x, oy + y] = pal[ch]
    return img


# ---------- 小さな札（案内の文字の下じき）----------
def plate():
    w, h = 32, 20
    img = new(w, h)
    px = img.load()
    for y in range(h):
        for x in range(w):
            cx, cy = min(x, w - 1 - x), min(y, h - 1 - y)
            if cx + cy < 3:
                continue
            if cy == 0 or cx == 0 or cx + cy == 3:
                px[x, y] = (10, 7, 14, 230)
            elif cy == 1 and cx > 3:
                px[x, y] = (146, 112, 64, 200)
            else:
                px[x, y] = (15, 12, 27, 214)
    return img


def fade_plate():
    """右下の お金・残り火の下じき。左へ行くほど うすくなる。"""
    w, h = 84, 40
    img = new(w, h)
    px = img.load()
    for y in range(h):
        for x in range(w):
            a = min(1.0, x / 30.0)
            edge = 1.0 if 2 <= y < h - 2 else 0.0
            if y in (0, h - 1):
                px[x, y] = (146, 112, 64, int(170 * a))
            elif y in (1, h - 2):
                px[x, y] = (10, 7, 14, int(200 * a))
            else:
                px[x, y] = (12, 9, 22, int(178 * a * edge))
    return img


# ---------- バー ----------
def bar_frame():
    """HP・スタミナ・MPの わく。左右4・上下2は のびない。"""
    w, h = 20, 12
    img = new(w, h)
    px = img.load()
    for y in range(h):
        for x in range(w):
            cx, cy = min(x, w - 1 - x), min(y, h - 1 - y)
            if cx + cy < 1:
                continue
            if cy == 0 or cx == 0:
                px[x, y] = INK
            elif cy == 1 or cx == 1:
                px[x, y] = (176, 150, 112, 255) if y < h / 2 else (96, 80, 62, 255)
            else:
                px[x, y] = (14, 9, 16, 236)
    return img


def boss_frame():
    """ボスのHPの わく（36×13）。左右10・上下3は のびない。両はしに ひし形。"""
    w, h = 36, 13
    img = new(w, h)
    px = img.load()
    for y in range(h):
        for x in range(w):
            cx = min(x, w - 1 - x)
            if cx < 7:
                continue
            if y in (0, h - 1):
                px[x, y] = INK
            elif y == 1:
                px[x, y] = GOLD
            elif y == h - 2:
                px[x, y] = GOLD_LO
            elif y == 2 or y == h - 3:
                px[x, y] = INK
            else:
                px[x, y] = (14, 9, 16, 236)
    gem = ["......a......", ".....aba.....", "....abcba....", "...abcccba...", "..abccdccba..", ".abccdddccba.", "abccdddddccba",
           ".abccdddccba.", "..abccdccba..", "...abcccba...", "....abcba....", ".....aba.....", "......a......"]
    pal = {'a': INK, 'b': GOLD_MID, 'c': GOLD, 'd': (200, 44, 50, 255)}
    for ox in (0, w - 13):
        for y, r in enumerate(gem):
            for x, ch in enumerate(r):
                if ch != '.':
                    px[ox + x, y] = pal[ch]
    return img


def bar_fill(hi, light, base, dark, darker):
    img = new(4, 8)
    cols = [hi, light, base, base, base, dark, dark, darker]
    for y, c in enumerate(cols):
        for x in range(4):
            img.putpixel((x, y), c + (255,))
    return img


# ---------- しるし ----------
def emblem():
    """バーの左の丸いかざり（28×33）。まん中にレベルの数字が入り、下の札に LV と書いてある。"""
    w, h = 28, 33
    img = new(w, h)
    px = img.load()
    c = 13.5
    for y in range(28):
        for x in range(w):
            r = math.hypot(x - c, y - c)
            if r > 14.0:
                continue
            if r > 13.0 or 9.6 < r <= 10.6:
                px[x, y] = INK
            elif r > 10.6:
                k = ((c - x) + (c - y)) / 20.0                 # 左上が明るい金、右下が暗い金
                px[x, y] = (232, 200, 132, 255) if k > 0.45 else (176, 138, 82, 255) if k > -0.35 else (104, 80, 50, 255)
            else:
                v = 1.0 - r / 12.0
                px[x, y] = (int(22 + 16 * v), int(15 + 10 * v), int(28 + 18 * v), 255)
    tag = ["..oooooooooooooo..",
           ".oAAAAAAAAAAAAAAo.",
           "oAnnnnnnnnnnnnnnbo",
           "oAnnnLnnnnLnnnLnbo",
           "oAnnnLnnnnLnnnLnbo",
           "oAnnnLnnnnnLnLnnbo",
           "oAnnnLnnnnnLnLnnbo",
           "oAnnnLLLnnnnLnnnbo",
           ".obbbbbbbbbbbbbbo.",
           "..oooooooooooooo.."]
    pal = {'o': INK, 'A': (176, 138, 82, 255), 'b': (104, 80, 50, 255), 'n': (34, 24, 36, 255), 'L': GOLD_HI}
    for y, r in enumerate(tag):
        for x, ch in enumerate(r):
            if ch != '.':
                px[5 + x, 23 + y] = pal[ch]
    return img


FLASK = [                                   # 回復びん（16×20）
    "......oooo......",
    ".....occCCo.....",
    ".....ocCCCo.....",
    "....oBbbbbBo....",
    "....oBbBBbBo....",
    ".....ogG.Go.....",
    ".....og..Go.....",
    "....oog..Goo....",
    "...og.......Go..",
    "..og.w.......Go.",
    ".og.w...1111..Go",
    ".og11122222211Go",
    ".og2w222223333Go",
    ".og2w222333333Go",
    ".og22223333344Go",
    ".og22233333444Go",
    "..og233334444Go.",
    "...og3344444Go..",
    "....ooGGGGGoo...",
    "......ooooo.....",
]
FLASK_PAL = {'o': INK, 'c': (190, 142, 92, 255), 'C': (126, 86, 52, 255), 'b': (224, 184, 108, 255), 'B': (140, 104, 56, 255),
             'g': (206, 226, 236, 255), 'G': (104, 128, 150, 255), 'w': (255, 255, 244, 255),
             '1': (255, 242, 170, 255), '2': (255, 190, 72, 255), '3': (240, 128, 40, 255), '4': (186, 74, 30, 255)}
FLASK_EMPTY_PAL = dict(FLASK_PAL, **{'1': (58, 62, 78, 255), '2': (44, 46, 62, 255), '3': (36, 36, 52, 255), '4': (28, 26, 40, 255),
                                     'w': (150, 160, 176, 255), 'g': (140, 152, 166, 255), 'G': (78, 90, 108, 255),
                                     'b': (150, 126, 86, 255), 'B': (100, 80, 52, 255), 'c': (130, 104, 76, 255), 'C': (92, 70, 50, 255)})

EMBER = [                                   # 残り火のしるし（12×14）
    ".....o......",
    "....o1o.....",
    "....o1o..o..",
    "...o121oo1o.",
    "...o1221o1o.",
    "..o12221121o",
    ".o122322221o",
    ".o123332321o",
    "o1233433321o",
    "o1234443321o",
    "o1234443321o",
    ".o12344321o.",
    "..o123321o..",
    "...oooooo...",
]
EMBER_PAL = {'o': INK, '1': (196, 70, 30, 255), '2': (244, 130, 40, 255), '3': (255, 196, 80, 255), '4': (255, 246, 204, 255)}

COIN = [                                    # お金のしるし（11×11）
    "...ooooo...",
    "..oAAAAAo..",
    ".oAaaaaabo.",
    "oAaaAAaaabo",
    "oAaAabbaabo",
    "oAaAabbaabo",
    "oAaAabbaabo",
    "oAaabbaaabo",
    ".oaaaaabbo.",
    "..obbbbbo..",
    "...ooooo...",
]
COIN_PAL = {'o': INK, 'A': (255, 232, 150, 255), 'a': (232, 186, 84, 255), 'b': (160, 112, 44, 255)}

CURSOR = [                                  # えらんでいる行のしるし（11×9）
    "..oo.......",
    ".oAAoo.....",
    ".oAaAAoo...",
    "oAaaaaAAoo.",
    "oAaaaaaabbo",
    "oabbbbbboo.",
    ".oabbboo...",
    ".oabbo.....",
    "..oo.......",
]
CURSOR_PAL = {'o': INK, 'A': GOLD_HI, 'a': GOLD, 'b': GOLD_MID}


def band():
    """えらんでいる行の下じき。右へ行くほど消える。"""
    w, h = 96, 18
    img = new(w, h)
    px = img.load()
    for y in range(h):
        for x in range(w):
            a = max(0.0, 1.0 - x / (w - 1.0)) ** 1.3
            if y in (0, h - 1):
                px[x, y] = (246, 214, 138, int(150 * a))
            else:
                k = 1.0 - abs(y - h / 2) / (h / 2) * 0.35
                px[x, y] = (214, 166, 84, int(74 * a * k))
    return img


def slot(sel, on=False):
    """持ち物のマス（26×26）。sel＝えらんでいるマスの わく。on＝いま着けている物のマス。"""
    s = 26
    img = new(s, s)
    px = img.load()
    for y in range(s):
        for x in range(s):
            d = min(x, y, s - 1 - x, s - 1 - y)
            if sel:
                c = min(x, s - 1 - x) + min(y, s - 1 - y)
                if d == 0:
                    px[x, y] = INK if c > 0 else (0, 0, 0, 0)
                elif d == 1:
                    px[x, y] = GOLD_HI if c < 9 else GOLD
                elif d == 2 and c < 7:
                    px[x, y] = GOLD
            else:
                if d == 0:
                    px[x, y] = (8, 6, 12, 255)
                elif d == 1 and on:
                    px[x, y] = (120, 92, 50, 255) if (x + y) >= s else (176, 138, 78, 255)
                elif d == 1:
                    px[x, y] = (44, 38, 58, 255) if (x + y) >= s else (72, 64, 90, 255)
                else:
                    v = 1.0 - (y / s) * 0.35
                    px[x, y] = (int(54 * v), int(40 * v), int(24 * v), 255) if on else (int(27 * v), int(23 * v), int(38 * v), 255)
    return img


def tool_slot():
    s = 22
    img = new(s, s)
    px = img.load()
    for y in range(s):
        for x in range(s):
            cx, cy = min(x, s - 1 - x), min(y, s - 1 - y)
            d = min(cx, cy)
            if cx + cy < 2:
                continue
            if d == 0 or cx + cy == 2:
                px[x, y] = INK
            elif d == 1 or cx + cy == 3:
                px[x, y] = (150, 124, 86, 255) if (x + y) < s else (88, 70, 50, 255)
            else:
                px[x, y] = (16, 12, 24, 214)
    return img


def flask_item():
    """ステージに落ちている回復びん（画面の左上のびんと同じ絵）。"""
    return from_map(FLASK, FLASK_PAL)


# かがり火の「強くなる」画面の、5つの数字のしるし（12×10。X の所に色がつく）
STAT_ICONS = {
    'vitality': (["..XX...XX...", ".XXXX.XXXX..", "XXXXXXXXXXX.", "XXXXXXXXXXX.", "XXXXXXXXXXX.", ".XXXXXXXXX..", "..XXXXXXX...", "...XXXXX....", "....XXX.....", ".....X......"], (214, 78, 70)),
    'endurance': ([".....XXX....", "....XXX.....", "...XXX......", "..XXXXXXX...", "..XXXXXXX...", ".....XXX....", "....XXX.....", "...XXX......", "..XXX.......", "..X........."], (116, 198, 100)),
    'strength': (["........XX..", ".......XXX..", "......XXX...", ".....XXX....", "....XXX.....", "X..XXX......", "XXXXX.......", ".XXX........", "XXXXX.......", "X...X......."], (236, 156, 74)),
    'defense': (["XXXXXXXXXX..", "XXXXXXXXXX..", "XXXX..XXXX..", "XXXX..XXXX..", "XX......XX..", "XXXX..XXXX..", ".XXX..XXX...", ".XXXXXXXX...", "..XXXXXX....", "...XXXX....."], (100, 156, 228)),
    'magic': ([".....X......", ".....X......", "....XXX.....", "X...XXX...X.", ".XXXXXXXXX..", "..XXXXXXX...", "..XXXXXXX...", ".XXXX.XXXX..", ".XX.....XX..", "X.........X."], (178, 118, 236)),
}


def stat_icon(rows, color):
    """しるし1つ（14×12）。上が明るく下が暗い色、右下に黒いかげ"""
    img = new(14, 12)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch == 'X':
                img.putpixel((x + 1, y + 1), INK)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch == 'X':
                k = 1.25 if y < 3 else (1.0 if y < 7 else 0.78)
                img.putpixel((x, y), tuple(min(255, int(v * k)) for v in color) + (255,))
    return img


# ---------- 手に入る物のしるし（移動の画面・ワールドの画面。中身の形が分からない絵にする）----------
def find_sub():
    """まだ取っていないサブ武器：布で包んで ひもでしばった長い物（24×24、ななめ）"""
    big = Image.new('RGBA', (192, 192), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    ax, ay, bx, by = 40, 156, 150, 38                      # 下はし→上はし
    n = 60
    for ring, grow in ((INK, 9), (None, 0)):
        for i in range(n + 1):
            u = i / n
            x, y = ax + (bx - ax) * u, ay + (by - ay) * u
            r = 19 + 9 * math.sin(u * math.pi) + 2.5 * math.sin(u * 23) + grow
            if ring:
                d.ellipse([x - r, y - r, x + r, y + r], fill=ring)
                continue
            for k, c in ((1.0, (92, 70, 58)), (0.78, (134, 106, 82)), (0.5, (176, 146, 110)), (0.22, (208, 182, 142))):
                ox, oy = -r * (1 - k) * 0.55, -r * (1 - k) * 0.55     # 左上から光
                d.ellipse([x + ox - r * k, y + oy - r * k, x + ox + r * k, y + oy + r * k], fill=c + (255,))
    for u in (0.2, 0.36, 0.52, 0.68, 0.84):                # 布のしわ（ななめの影）
        x, y = ax + (bx - ax) * u, ay + (by - ay) * u
        d.line([x - 14, y - 22, x + 20, y + 14], fill=(112, 86, 68, 255), width=5)
    for u in (0.28, 0.72):                                  # ひも
        x, y = ax + (bx - ax) * u, ay + (by - ay) * u
        d.line([x - 24, y - 22, x + 24, y + 22], fill=(74, 22, 26, 255), width=15)
        d.line([x - 24, y - 24, x + 22, y + 18], fill=(196, 62, 54, 255), width=7)
    x, y = ax + (bx - ax) * 0.72, ay + (by - ay) * 0.72     # 結び目と たれたひも
    d.line([x + 22, y + 20, x + 34, y + 58], fill=(74, 22, 26, 255), width=13)
    d.line([x + 21, y + 20, x + 33, y + 54], fill=(196, 62, 54, 255), width=6)
    small = big.resize((24, 24), Image.BOX)
    px = small.load()
    for yy in range(24):
        for xx in range(24):
            r_, g_, b_, a_ = px[xx, yy]
            px[xx, yy] = (r_, g_, b_, 255) if a_ > 120 else (0, 0, 0, 0)
    return small


def find_mini(src, S=16):
    """16×16（S=32 なら 2倍の細かさ）に小さくする。ふちはにじませない"""
    src = src.convert('RGBA')
    src = src.crop(src.getbbox())
    k = min(S / src.width, S / src.height, 1.0)
    src = src.resize((max(1, round(src.width * k)), max(1, round(src.height * k))), Image.LANCZOS) if k < 1.0 else src
    px = src.load()
    for y in range(src.height):
        for x in range(src.width):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a > 110 else (0, 0, 0, 0)
    img = new(S, S)
    img.alpha_composite(src, ((S - src.width) // 2, S - src.height))
    return img


CHECK = [                          # 取ったしるし
    '.........oo',
    '........oGo',
    '.......oGgo',
    '.oo...oGgo.',
    'oGGo.oGgo..',
    'ogGGoGgo...',
    '.ogGGgo....',
    '..oggo.....',
    '...oo......',
]
CHECK_PAL = {'o': INK, 'G': (150, 245, 140, 255), 'g': (72, 178, 84, 255)}


def find_stone(S=24):
    """技の石碑（24×24。S=48 なら 2倍の細かさ）。assets/props/skill_stone を小さくした物"""
    src = hd.load('props/skill_stone').convert('RGBA')
    src = src.crop(src.getbbox())
    k = min((S - 2) / src.width, (S - 1) / src.height, 1.0)
    src = src.resize((round(src.width * k), round(src.height * k)), Image.LANCZOS)
    img = new(S, S)
    img.alpha_composite(src, ((S - src.width) // 2, S - src.height))
    return img


if __name__ == '__main__':
    save(find_sub(), 'find_sub_big')
    save(from_map(CHECK, CHECK_PAL), 'find_check')
    save(find_stone(), 'find_stone_big', big=find_stone(48))
    _chest = Image.open(OUT + '../icons/chest.png'); _book = Image.open(OUT + '../icons/book.png')
    _up = ui_hd.smooth
    save(find_mini(find_sub()), 'find_sub', big=find_mini(_up(find_sub()), 32))                # 16×16（かがり火へ移動の画面の、上の1行に ならべる）
    save(find_mini(find_stone()), 'find_stone', big=find_mini(find_stone(48), 32))
    save(find_mini(_chest), 'find_chest', big=find_mini(_chest, 32))
    save(find_mini(_book), 'find_spell', big=find_mini(_book, 32))
    save(find_mini(from_map(FLASK, FLASK_PAL)), 'find_flask', big=find_mini(_up(from_map(FLASK, FLASK_PAL)), 32))
    save(find_mini(from_map(EMBER, EMBER_PAL)), 'find_souls', big=find_mini(_up(from_map(EMBER, EMBER_PAL)), 32))
    for _name, (_rows, _color) in STAT_ICONS.items():
        save(stat_icon(_rows, _color), 'stat_' + _name)
    save(panel(), 'panel')
    save(backdrop(), 'menu_back')
    save(plate(), 'plate')
    save(fade_plate(), 'fade_plate')
    save(bar_frame(), 'bar_frame')
    save(boss_frame(), 'boss_frame')
    save(bar_fill((255, 140, 120), (232, 66, 62), (198, 38, 46), (150, 24, 38), (102, 14, 30)), 'bar_hp')
    save(bar_fill((255, 244, 190), (250, 222, 130), (236, 196, 100), (196, 150, 70), (150, 108, 50)), 'bar_lag')
    save(bar_fill((178, 240, 160), (116, 208, 112), (80, 176, 88), (52, 132, 70), (34, 96, 56)), 'bar_st')
    save(bar_fill((170, 212, 255), (104, 166, 250), (66, 130, 232), (44, 92, 186), (30, 62, 140)), 'bar_mp')
    save(emblem(), 'emblem')
    save(from_map(FLASK, FLASK_PAL), 'flask')
    save(from_map(FLASK, FLASK_EMPTY_PAL), 'flask_empty')
    save(from_map(EMBER, EMBER_PAL), 'ember')
    save(from_map(COIN, COIN_PAL), 'coin')
    save(from_map(CURSOR, CURSOR_PAL), 'cursor')
    save(band(), 'band')
    save(slot(False), 'slot')
    save(slot(True), 'slot_sel')
    save(slot(False, True), 'slot_on')
    save(tool_slot(), 'tool_slot')
    if os.path.isdir(PROPS) and not os.path.exists(PROPS + 'flask_item.ctex'):      # 置いてある回復びんは、ステージ担当が2倍の絵（.ctex）にした → そちらがあれば書かない
        save(flask_item(), 'flask_item', PROPS)
    print('ui art ok')
