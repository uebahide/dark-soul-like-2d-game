"""飛んでくる物を、剣で壊す・はじく音【音楽担当のファイル】
使い方：python3 tools/art/break_sounds.py 録音のフォルダ（real_magic.py と同じ録音）
ユーザー「敵が投げてくるもののうち、魔法ではないものはタイミングのいい剣の振りで破壊したり防いだりできる。防いだ時はその音を出して欲しい」（2027-01-02）
  break_bone ：頭蓋骨が砕ける      break_arrow：矢の木が折れる     break_web：くもの糸が切れる
  break_stone：墓石・石が割れる    parry_metal：いかり・鎌・飛ぶ刃など、壊れない物をはじく
  break_feather：カラスの羽が切れて散る（やわらかく軽い音。金属の音は入れない）
ほかは「刃が当たる短い金属の音 ＋ 壊れる物の音」。0dB で鳴らす大きさ。録音はどれも CC0（assets/audio/CREDITS.txt）
"""
from sfx_lib import SR, np, save
from real_magic import lay

CLASH = 'sword-knife-clash-0%d.wav'
T = {
    'break_bone': (.50, .24, [(CLASH % 3, .0, .30, .8, dict(lo=900, hi=9000, length=.14, z=.1)), ('Wet_Break_9.wav', .0, .55, .9, dict(lo=150, length=.22)), ('mw_wood_cracking_04.ogg', .0, .60, .7, dict(lo=120, hi=6500)),
                              ('bfh1_wood_hit_01.ogg', .0, .55, 1.1, dict(lo=130, hi=4000)), ('bfh1_breaking_02.ogg', .01, .55, .85, dict(hi=8000)), ('stones_01.ogg', .12, .28, 1.15, dict(hi=7000, z=.15))]),
    'break_arrow': (.38, .20, [(CLASH % 1, .0, .30, .9, dict(lo=900, hi=9000, length=.12, z=.09)), ('mw_wood_breaking_01.ogg', .0, .75, .95, dict(hi=8000, z=.15)), ('mw_wood_cracking_03.ogg', .0, .40, .9, dict(hi=8000)),
                               ('bfh1_wood_hit_01.ogg', .0, .45, 1.3, dict(lo=150, hi=3500))]),
    'break_web': (.36, .17, [('swish-10.wav', .0, .40, .9, dict(hi=5000)), ('s1_paper_01.ogg', .0, .60, .8, dict(lo=300, hi=7000, length=.20, z=.1)), ('Wet_Break_5.wav', .02, .50, 1.0, dict(lo=180, hi=6000, length=.16)),
                             ('mw_wood_cracking_01.ogg', .01, .40, .8, dict(hi=7000)), (CLASH % 3, .0, .12, .9, dict(lo=1500, hi=9000, length=.08, z=.06))]),
    'break_feather': (.40, .13, [('swish-10.wav', .0, .45, 1.0, dict(hi=5000)), ('cloth3.ogg', .0, .55, 1.15, dict(start=.04, lo=180, hi=5000, length=.22, z=.12)), ('s1_paper_03.ogg', .01, .30, .8, dict(lo=400, hi=6000, length=.16, z=.1)),
                                 ('cloth4.ogg', .12, .40, 1.3, dict(lo=250, hi=5000, z=.15))]),
    'break_stone': (.55, .26, [(CLASH % 7, .0, .35, .75, dict(lo=800, hi=8000, length=.16, z=.12)), ('s1_slam_04.ogg', .0, .70, .9, dict(lo=90, hi=5000)), ('bfh1_wood_hit_03.ogg', .0, .40, .8, dict(lo=120, hi=3000)),
                               ('stones_03.ogg', .02, .55, .7, dict(start=.08, hi=7000, length=.45, z=.25)), ('bfh1_breaking_03.ogg', .01, .40, .75, dict(hi=6500))]),
    'parry_metal': (.55, .25, [(CLASH % 7, .0, .70, .85, dict(lo=500, hi=9000, z=.35, length=.5)), (CLASH % 4, .0, .45, .75, dict(lo=500, hi=8000, z=.35, length=.5)),
                               ('mw_metal_hit_05.ogg', .0, .45, .9, dict(lo=150)), ('bang_08.ogg', .0, .35, 1.1, dict(lo=160, hi=1800))]),
}

if __name__ == '__main__':
    for name, (sec, level, layers) in T.items():
        x = np.zeros(int(sec * SR))
        for r, at, g, rate, more in layers:
            lay(x, r, at, g, rate, **more)
        save(name, x, level, sec * .4)
