"""敵の名前に使う 小さな字（10ドット）を作る。
M+ BITMAP FONTS（だれでも自由に使える字）の BDF から、敵の名前に出てくる字だけを抜き出して
assets/fonts/small.png と small.fnt にする。敵の名前を足したり変えたりしたら、もう一度動かす。
    python3 tools/art/small_font.py
"""
import glob, os, re
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(R, 'tools/art/umplus_j10r.bdf')
names = ''.join(re.findall(r'display_name = "([^"]*)"', ''.join(open(f, encoding='utf8').read() for f in glob.glob(R + '/scenes/enemies/*.tscn'))))
extra = '古強者ーぁぃぅぇぉっゃゅょ・0123456789/'      # 「・」と数字は 移動の画面で使う（敵の名前のならび、取った数／全部の数）
extra = extra + ''.join(chr(c) for c in range(0x3041, 0x3094)) + ''.join(chr(c) for c in range(0x30A1, 0x30F7))
# ワールドの画面と移動の画面の、手に入る物の名前・数・ステージの名前（0-9 は全角の「／」といっしょに使う）
extra += '0123456789/／？×第武器魔法宝箱石碑回復残火技取物' + ''.join(re.findall(r'"name": "([^"]*)"', open(R + '/resources/travel.json', encoding='utf8').read()))
want = sorted(set(names + extra) - {' '})

glyphs, cur = {}, None
for line in open(SRC, encoding='utf8', errors='replace'):
    p = line.split()
    if not p: continue
    if p[0] == 'ENCODING': cur = {'code': int(p[1]), 'rows': None}
    elif p[0] == 'DWIDTH': cur['adv'] = int(p[1])
    elif p[0] == 'BBX': cur['box'] = [int(v) for v in p[1:5]]
    elif p[0] == 'BITMAP': cur['rows'] = []
    elif p[0] == 'ENDCHAR': glyphs[cur['code']] = cur; cur = None
    elif cur is not None and cur.get('rows') is not None: cur['rows'].append(p[0])
def find(ch):
    return glyphs.get(ord(ch))
lost = [c for c in want if not find(c)]
if lost: print('字が ない：', ''.join(lost))
want = [c for c in want if find(c)]
COLS, CELL, BASE = 20, 14, 10      # 英数字は高さ13ドットなので、ますは14
im = Image.new('RGBA', (COLS * CELL, (len(want) + COLS - 1) // COLS * CELL), (255, 255, 255, 0))
out = [f'info face="small" size=10 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0',
       f'common lineHeight=12 base={BASE} scaleW={im.width} scaleH={im.height} pages=1 packed=0', 'page id=0 file="small.png"', f'chars count={len(want) + 1}',
       'char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance=4 page=0 chnl=15']
for i, ch in enumerate(want):
    g = find(ch); w, h, ox, oy = g['box']; x, y = i % COLS * CELL, i // COLS * CELL
    rows, top = g['rows'], 0
    if h > CELL:        # ます目より高い字（数字など）：上下の空いた行を けずる
        while rows and int(rows[0], 16) == 0: rows = rows[1:]; top += 1
        while rows and int(rows[-1], 16) == 0: rows = rows[:-1]
        oy += h - top - len(rows); h = len(rows)
    for j, row in enumerate(rows):
        bits = int(row, 16); n = len(row) * 4
        for k in range(w):
            if bits >> (n - 1 - k) & 1: im.putpixel((x + k, y + j), (255, 255, 255, 255))
    out.append(f'char id={ord(ch)} x={x} y={y} width={w} height={h} xoffset={ox} yoffset={BASE - h - oy} xadvance={g["adv"]} page=0 chnl=15')
im.save(R + '/assets/fonts/small.png'); open(R + '/assets/fonts/small.fnt', 'w').write('\n'.join(out) + '\n')
print(len(want), '字', im.size)
