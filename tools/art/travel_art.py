"""「かがり火へ移動」の画面の絵を作る。
  1) 敵とボスの小さな顔絵   assets/ui/foes/<敵の名前>.png（24×24。ボスは boss_id の名前）
  2) ステージの横長の景色     assets/ui/stages/<ステージのファイル名>.png（480×48）
敵の絵は、scenes/enemies/*.tscn が使っているコマ絵の「idle」の1コマ目を小さくしたもの。
景色は、ステージの背景3枚（sky・far・near）を重ねて、見どころの多い帯を切り出したもの。
敵の絵やステージの背景を変えたら、もう一度動かす（tools/web/make_web.sh も毎回動かす）。
    python3 tools/art/travel_art.py            # 全部
    python3 tools/art/travel_art.py preview    # 見本 /tmp/travel_art.png も作る
"""
import glob, os, re, sys
from PIL import Image, ImageFilter, ImageStat
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hd                                  # 2倍の細かさの絵（.ctex）を読む
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FACE = 24
BAND_H = 48


def res(path):
    return os.path.join(R, path.replace('res://', ''))


def idle_frame(scene):
    """敵のシーンから、立っているときの最初のコマを切り出す"""
    text = open(scene, encoding='utf8').read()
    m = re.search(r'path="(res://resources/\w+_frames\.tres)"', text)
    if not m:
        return None
    t = open(res(m.group(1)), encoding='utf8').read()
    ext = dict((i, p) for p, i in re.findall(r'\[ext_resource type="Texture2D"[^\]]*path="([^"]+)" id="([^"]+)"\]', t))
    atlas = {}
    for sid, body in re.findall(r'\[sub_resource type="AtlasTexture" id="([^"]+)"\]\n(.*?)\n\n', t, re.S):
        a = re.search(r'atlas = ExtResource\("([^"]+)"\)', body)
        r = re.search(r'region = Rect2\(([^)]+)\)', body)
        if a and r:
            atlas[sid] = (ext[a.group(1)], [int(float(v)) for v in r.group(1).split(',')])
    anims = t[t.index('animations = ['):]
    first = None
    pos = 0
    for n in re.finditer(r'"name": &"(\w+)"', anims):
        chunk = anims[pos:n.start()]
        pos = n.end()
        f = re.search(r'SubResource\("([^"]+)"\)', chunk[chunk.rfind('"frames": ['):])
        if f and (first is None or n.group(1) == 'idle'):
            first = f.group(1)
            if n.group(1) == 'idle':
                break
    if first is None or first not in atlas:
        return None
    path, (x, y, w, h) = atlas[first]
    return Image.open(res(path)).convert('RGBA').crop((x, y, x + w, y + h))


def face(im):
    """体ぜんぶを 24×24 に。小さな敵は そのまま、大きな敵は ちぢめる"""
    box = im.getchannel('A').point(lambda v: 255 if v > 40 else 0).getbbox()
    if box is None:
        return Image.new('RGBA', (FACE, FACE))
    im = im.crop(box)
    w, h = im.size
    k = min(1.0, (FACE - 2) / max(w, h))
    if k < 1.0:
        im = im.resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)
        a = im.getchannel('A').point(lambda v: 255 if v > 96 else 0)       # ふちを はっきりさせる
        im = im.filter(ImageFilter.UnsharpMask(1.0, 90, 2))
        im.putalpha(a)
    out = Image.new('RGBA', (FACE, FACE))
    # うすい黒のふち（暗い背景でも形が分かるように）
    a = Image.new('L', (FACE, FACE))
    a.paste(im.getchannel('A'), ((FACE - im.width) // 2, FACE - 1 - im.height))
    edge = a.filter(ImageFilter.MaxFilter(3))
    out.paste((8, 6, 12, 255), mask=edge)
    out.alpha_composite(im, ((FACE - im.width) // 2, FACE - 1 - im.height))
    return out


def foes():
    os.makedirs(res('assets/ui/foes'), exist_ok=True)
    made = []
    for scene in sorted(glob.glob(res('scenes/enemies/*.tscn'))):
        base = os.path.basename(scene)[:-5]
        text = open(scene, encoding='utf8').read()
        name = base
        if base.startswith('boss_'):
            m = re.search(r'^boss_id = "([^"]+)"', text, re.M)
            name = m.group(1) if m else 'ash_king'
        im = idle_frame(scene)
        if im is None:
            print('コマ絵が 見つからない：', base, file=sys.stderr)
            continue
        out = face(im)
        out.save(res('assets/ui/foes/%s.png' % name))
        made.append((name, out))
    return made


def band(level):
    text = open(level, encoding='utf8').read()
    m = re.search(r'res://assets/background/(\w+)_sky\.(?:png|tres)', text)
    if not m:
        return None
    key = m.group(1)
    full = Image.new('RGBA', (480, 270), (10, 9, 14, 255))
    for part in ['sky', 'far', 'near']:
        p = res('assets/background/%s_%s' % (key, part))
        if os.path.exists(p + '.ctex') or os.path.exists(p + '.png'):
            layer = hd.load('background/%s_%s' % (key, part)).convert('RGBA')
            if os.path.exists(p + '.ctex'):            # 2倍の細かさの絵（hd.py）は、半分に縮めて もとの大きさで使う
                layer = layer.resize((layer.width // 2, layer.height // 2), Image.LANCZOS)
            full.alpha_composite(layer.crop((0, 0, 480, min(270, layer.height))))
    # 見どころの多い帯（色のばらつきが大きく、暗すぎない所）をさがす
    best, at = -1.0, 60
    gray = full.convert('L')
    for y in range(20, 270 - BAND_H - 30, 4):
        st = ImageStat.Stat(gray.crop((0, y, 480, y + BAND_H)))
        score = st.stddev[0] + min(st.mean[0], 60) * 0.25
        if score > best:
            best, at = score, y
    return full.crop((0, at, 480, at + BAND_H)).convert('RGB')


def stages():
    os.makedirs(res('assets/ui/stages'), exist_ok=True)
    made = []
    for level in sorted(glob.glob(res('scenes/levels/*.tscn'))):
        name = os.path.basename(level)[:-5]
        im = None if name in ('dev_room', 'smith_room') else band(level)
        if im is None:
            continue
        im.save(res('assets/ui/stages/%s.png' % name))
        made.append((name, im))
    return made


def main():
    f, s = foes(), stages()
    print('顔絵 %d　景色 %d' % (len(f), len(s)))
    if 'preview' in sys.argv:
        sheet = Image.new('RGB', (480 * 2, 14 * 30 + len(s) * 50 + 20), (24, 22, 30))
        for i, (_n, im) in enumerate(f):
            big = im.resize((FACE * 2, FACE * 2), Image.NEAREST)
            sheet.paste(big, (8 + i % 18 * 52, 8 + i // 18 * 54), big)
        y0 = 8 + ((len(f) + 17) // 18) * 54 + 8
        for i, (_n, im) in enumerate(s):
            sheet.paste(im, (8 + i % 2 * 484, y0 + i // 2 * 50))
        sheet.save('/tmp/travel_art.png')


main()
