# 主人公の絵を全部作り直す。
#   python3 tools/art/hero.py          … player.png、色の表（player_parts.json）、装備の重ね絵（assets/sprites/hero/）
#   python3 tools/art/hero.py base     … player.png と色の表だけ（速い。重ね絵は古いままになるので、最後は必ず全部で）
# 体つきは chars.py の PL（s・leg・torso・arm・bulk・headS）、ポーズは chars.py の pl、描き方は hero_rig.py。
# そのあと：godot --headless --path . --import と、godot --headless --path . res://tools/builder.tscn -- assets
import os, sys, json, subprocess
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
root = os.path.join(here, '..', '..')
src = open(os.path.join(here, 'chars.py')).read().split('\n')
g = {'__file__': os.path.join(here, 'chars.py')}
cut = next(i for i, l in enumerate(src) if l.startswith('nosword=dict(PL)')); end = next(i for i, l in enumerate(src) if '追加：新しい敵' in l)     # 主人公の分だけを読む（行の番号で決めない）
exec('\n'.join(src[:cut]), g); exec('\n'.join(l for l in src[cut:end] if l.startswith("pl['")), g)
PL, pl, sheet = g['PL'], g['pl'], g['sheet']
W, H, GROUND = 128, 96, 88          # 1コマの大きさと、足もとの高さ（parts.py・hero_parts.py・build_project.gd の build_player と合わせる）
meta = sheet(PL, pl, W, H, GROUND, os.path.join(root, 'assets', 'sprites', 'player.png'))
mp = os.path.join(root, 'tools', 'sprite_meta.json')
m = json.load(open(mp)); m['player'] = meta; json.dump(m, open(mp, 'w'))
print('player.png', meta['w'], meta['h'], sum(a['n'] for a in meta['anims'].values()), 'frames')
subprocess.check_call([sys.executable, os.path.join(here, 'parts.py')])
if sys.argv[1:2] != ['base']:
    subprocess.check_call([sys.executable, os.path.join(here, 'hero_parts.py')])
