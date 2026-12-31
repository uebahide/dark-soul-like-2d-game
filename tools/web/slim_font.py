"""ブラウザ版のデータを小さくする：明朝の字のファイル（8.6MB）から、ゲームで使う字だけを残した物を作る。
残す字＝ゲームの文（scripts・scenes・resources・project.godot に出てくる字）＋英数字・かな・記号＋よく使う漢字（JIS 第1水準 約3000字）。
だから、あとで文を足しても、ふつうの漢字なら そのまま明朝で出る（めずらしい漢字だけ、足りなければ 点の字で出る → この道具が毎回 文から拾うので、作り直せば入る）。
使い方： python3 tools/web/slim_font.py <もとの.ttf> <出す.ttf>     （make_web.sh が呼ぶ。もとのファイルは書きかえない）"""
import glob, os, sys
from fontTools import subset
from fontTools.ttLib import TTFont


def used_chars():
    cs = set(chr(c) for c in range(0x20, 0x7F))
    for a, b in ((0x3000, 0x30FF), (0xFF00, 0xFFEF), (0x2010, 0x2027), (0x2030, 0x205E), (0x2190, 0x21FF), (0x2460, 0x24FF), (0x25A0, 0x26FF), (0x00A0, 0x00FF)):
        cs.update(chr(c) for c in range(a, b + 1))
    for hi in range(0xB0, 0xD0):                       # JIS 第1水準の漢字（EUC-JP の 16〜47 区）
        for lo in range(0xA1, 0xFF):
            try:
                cs.add(bytes([hi, lo]).decode('euc_jp'))
            except UnicodeDecodeError:
                pass
    files = ['project.godot']
    for d in ('scripts', 'scenes', 'resources'):
        for ext in ('gd', 'tscn', 'tres', 'json', 'txt', 'cfg'):
            files += glob.glob('%s/**/*.%s' % (d, ext), recursive=True)
    for f in files:
        try:
            cs.update(open(f, encoding='utf8').read())
        except (UnicodeDecodeError, OSError):
            pass
    return cs


if __name__ == '__main__':
    src, dst = sys.argv[1], sys.argv[2]
    cs = used_chars()
    opt = subset.Options(); opt.layout_features = ['*']; opt.name_IDs = ['*']; opt.notdef_outline = True; opt.glyph_names = False; opt.hinting = True
    font = TTFont(src); have = set(font.getBestCmap().keys())
    sub = subset.Subsetter(opt); sub.populate(unicodes=[ord(c) for c in cs if ord(c) in have]); sub.subset(font)
    font.save(dst)
    print('slim_font: %d字 %.1fMB → %.1fMB' % (len([c for c in cs if ord(c) in have]), os.path.getsize(src) / 1048576, os.path.getsize(dst) / 1048576))
